extends SceneTree
## Ranked points: maths, ordering, matchmaking window, local store and restart round trip.
## Headless, no relay and no real save file is touched (the round trip uses a temp path):
##   godot --headless --path game --script res://tests/ranked_points_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _sd() -> Node:
	return root.get_node("/root/SaveData")


func _run() -> void:
	var R: GDScript = load("res://core/ranked_points.gd")
	var S: GDScript = load("res://core/ranked_store.gd")
	# Maths with the named constants (so changing them does not break the test).
	_check("win adds WIN_POINTS", R.apply(1000, R.WIN) == 1000 + R.WIN_POINTS)
	_check("loss takes LOSS_POINTS", R.apply(1000, R.LOSS) == 1000 - R.LOSS_POINTS)
	_check("draw adds DRAW_POINTS", R.apply(1000, R.DRAW) == 1000 + R.DRAW_POINTS)
	_check("unknown outcome changes nothing", R.apply(1000, 0) == 1000 and R.apply(1000, 99) == 1000)
	_check("floor at MIN_POINTS", R.apply(3, R.LOSS) == R.MIN_POINTS and R.apply(0, R.LOSS) == R.MIN_POINTS)
	_check("duelorigins numbers are +10 / +5 / -5 / start 0 / floor 0", R.WIN_POINTS == 10 and R.DRAW_POINTS == 5 and R.LOSS_POINTS == 5 and R.START_POINTS == 0 and R.MIN_POINTS == 0)
	_check("new player: losses stay at 0, first win gives WIN_POINTS", R.apply(R.apply(R.START_POINTS, R.LOSS), R.LOSS) == 0 and R.apply(R.apply(R.START_POINTS, R.LOSS), R.WIN) == R.WIN_POINTS)
	# normalize
	_check("missing -> START", R.normalize(null) == R.START_POINTS)
	_check("negative -> START", R.normalize(-5) == R.START_POINTS)
	_check("garbage string -> START", R.normalize("abc") == R.START_POINTS)
	_check("numeric string ok", R.normalize("1234") == 1234)
	_check("float ok / NaN rejected", R.normalize(1500.0) == 1500 and R.normalize(NAN) == R.START_POINTS)
	_check("is_points rejects missing/negative", not R.is_points(null) and not R.is_points(-1) and R.is_points(0))
	# window
	_check("window starts at MATCH_WINDOW_START", R.window_for(0.0) == R.MATCH_WINDOW_START and R.MATCH_WINDOW_START == 50)
	_check("window widens each tick", R.window_for(R.MATCH_WINDOW_TICK_SEC) == R.MATCH_WINDOW_START + R.MATCH_WINDOW_STEP)
	_check("window never shrinks / negative wait safe", R.window_for(-4.0) == R.MATCH_WINDOW_START)
	_check("near players pair at once", R.can_pair(1000, 0, 1000 + R.MATCH_WINDOW_START, 0))
	_check("far players do not pair at once", not R.can_pair(1000, 0, 1000 + R.MATCH_WINDOW_START + 1, 0))
	var far: int = 1000 + 50 * R.MATCH_WINDOW_STEP
	_check("a long wait reaches anyone (queue never hangs)", R.can_pair(1000, 50.0 * R.MATCH_WINDOW_TICK_SEC, far, 0))
	_check("the longer waiter's window counts", R.can_pair(1000, 0, far, 50.0 * R.MATCH_WINDOW_TICK_SEC))
	# ordering
	var players := [
		{"playerId": "3", "displayName": "C", "stats": {"points": 900}},
		{"playerId": "1", "displayName": "A", "stats": {"points": 1100}},
		{"playerId": "2", "displayName": "B", "stats": {"points": 1100}},
		{"playerId": "4", "displayName": "D", "stats": {"wins": 99}},
		"junk",
	]
	var rows: Array = R.ordered(players)
	_check("junk entries skipped", rows.size() == 4)
	_check("sorted by points descending (not wins)", rows[0]["points"] == 1100 and rows[2]["points"] == 900, str(rows))
	_check("tie broken by name, stable", rows[0]["id"] == "1" and rows[1]["id"] == "2")
	_check("ties share a position", rows[0]["rank"] == 1 and rows[1]["rank"] == 1 and rows[2]["rank"] == 3 and rows[3]["rank"] == 4, str(rows))
	_check("no points -> START in the list", rows[3]["id"] == "4" and rows[3]["points"] == R.START_POINTS)
	_check("rank_of", R.rank_of(rows, "3") == 3 and R.rank_of(rows, "nope") == 0)
	# store
	var keep: Dictionary = _sd().data
	_sd().data = {"version": 2, "collection": {}, "decks": {}, "stats": {}, "seen": {}}
	_check("no record -> START_POINTS", S.points() == R.START_POINTS and not S.has_record())
	_check("win stored", S.apply_outcome(R.WIN, R.POOL_COMPETITIVE, false) == R.START_POINTS + R.WIN_POINTS and S.has_record())
	_check("loss stored", S.apply_outcome(R.LOSS, R.POOL_COMPETITIVE, false) == R.START_POINTS + R.WIN_POINTS - R.LOSS_POINTS)
	var expect: int = S.points()
	# restart: write through the real save store to a temp file, then read it back into _sd().data
	var tmp := OS.get_temp_dir().path_join("ranked_points_test_save.json")
	var Store: GDScript = load("res://core/save_store.gd")
	_check("save written", Store.write_save(tmp, _sd().data) == OK)
	var loaded: Dictionary = Store.load_save(tmp)
	_check("save loads", str(loaded.get("error", "x")) == "" and loaded.get("data") is Dictionary, str(loaded.get("error")))
	_sd().data = loaded["data"]
	_check("points survive a restart", S.points() == expect, "%d vs %d" % [S.points(), expect])
	DirAccess.remove_absolute(tmp)
	DirAccess.remove_absolute(tmp + ".bak")
	# damaged record falls back instead of crashing
	_sd().data = {"ranked": {"points": "oops"}}
	_check("corrupt stored points -> START", S.points() == R.START_POINTS)
	_sd().data = {"ranked": "not a dict"}
	_check("corrupt block -> START", S.points() == R.START_POINTS)
	_sd().data = keep
	print("ranked points: %s" % ("ok" if _fail == 0 else "%d FAIL" % _fail))
	quit(1 if _fail > 0 else 0)
