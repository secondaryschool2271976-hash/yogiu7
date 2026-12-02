extends SceneTree
## Ranked tab: list rows, own-row handling, relay-without-points fallback, and that every file the
## feature touches still compiles. Headless, no network:
##   godot --headless --path game --script res://tests/ranked_tab_test.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _run() -> void:
	var T: GDScript = load("res://scenes/launcher/ranked_tab.gd")
	var players := [
		{"playerId": "11", "displayName": "Ali", "stats": {"points": 1200}},
		{"playerId": "22", "displayName": "Me", "stats": {"points": 1}},   # stale value on the relay
		{"playerId": "33", "displayName": "Zed", "stats": {"points": 900}},
	]
	var rows: Array = T.rows_for(players, "22", "Me", 1000)
	_check("own row uses the local points, not the relay's", rows[1]["id"] == "22" and rows[1]["points"] == 1000, str(rows))
	_check("ordered by points descending", rows[0]["id"] == "11" and rows[2]["id"] == "33")
	_check("own position", RankedPoints.rank_of(rows, "22") == 2)
	var rows2: Array = T.rows_for(players, "99", "New", 1000)
	_check("own row added when the list lacks it", rows2.size() == 4 and RankedPoints.rank_of(rows2, "99") == 2, str(rows2))
	var solo: Array = T.rows_for([], "99", "New", RankedPoints.START_POINTS)
	_check("local-only fallback: one row at START_POINTS, rank 1", solo.size() == 1 and solo[0]["points"] == RankedPoints.START_POINTS and solo[0]["rank"] == 1)
	_check("relay with points detected", T._has_points(players))
	_check("old relay (no points) detected", not T._has_points([{"playerId": "1", "stats": {"wins": 5}}]))
	_check("empty / junk list is not 'has points'", not T._has_points([]) and not T._has_points(["x", {"stats": 3}]))
	_check("Arabic labels", T.tab_label() == "Ranked" or T.tab_label() == "التصنيف")
	var ar := "التصنيف"; var pts := "النقط"; var rk := "مركزك"
	_check("Arabic strings present in source", FileAccess.get_file_as_string("res://scenes/launcher/ranked_tab.gd").contains(ar) \
			and FileAccess.get_file_as_string("res://scenes/launcher/ranked_tab.gd").contains(pts) \
			and FileAccess.get_file_as_string("res://scenes/launcher/ranked_tab.gd").contains(rk))
	for path: String in ["res://scenes/launcher/online_hub.gd", "res://scenes/duel/normal_duel.gd",
			"res://autoload/online_service.gd", "res://core/ranked_duel.gd", "res://core/ranked_store.gd",
			"res://core/ranked_points.gd", "res://scenes/launcher/ranked_tab.gd"]:
		var scr: Variant = load(path)
		_check("compiles: " + path.get_file(), scr is GDScript and (scr as GDScript).can_instantiate() or path.ends_with("online_service.gd") and scr is GDScript)
	print("ranked tab: %s" % ("ok" if _fail == 0 else "%d FAIL" % _fail))
	quit(1 if _fail > 0 else 0)
