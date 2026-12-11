extends SceneTree
## Ranked tab: the rank card texts, tier names, leaderboard rows, own-row handling, the top-100 cut,
## the fallback for a relay without points, and that every file the feature touches still compiles.
## Headless, no network:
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

	# Tier names: seven, distinct, never empty, and the Arabic drafts are in the source.
	var ids := ["bronze", "silver", "gold", "platinum", "diamond", "legend", "king"]
	var seen := {}
	for id: String in ids:
		var lbl: String = T.tier_label(id)
		_check("tier %s has a name" % id, lbl.strip_edges() != "" and not seen.has(lbl), lbl)
		seen[lbl] = true
		_check("tier %s has a colour" % id, T.tier_color(id) is Color)
	var src: String = FileAccess.get_file_as_string("res://scenes/launcher/ranked_tab.gd")
	for ar_name: String in ["مبتدئ", "صاعد", "نخبة", "خبير", "أستاذ", "أسطورة", "ملك الألعاب"]:
		_check("Arabic tier name in source: " + ar_name, src.contains(ar_name))

	# Rank card texts
	_check("points to the next tier", T.next_tier_text(95).contains("5") and T.next_tier_text(95).contains(T.tier_label("silver")), T.next_tier_text(95))
	_check("top tier has no next tier line", T.next_tier_text(2000) == T._text("top_tier"), T.next_tier_text(2000))
	_check("win rate text", T.win_rate_text(3, 1, 0) == "75%" and T.win_rate_text(0, 0, 0) == "0%", T.win_rate_text(3, 1, 0))
	var rec := {"points": 110, "wins": 3, "losses": 1, "draws": 0, "streak": 2, "best_streak": 4}
	var line: String = T.record_line(rec)
	_check("record line carries the numbers and the rate", line.contains("3") and line.contains("4") and line.contains("75%"), line)

	# Leaderboard rows (the relay's own shape: points and record at the top level)
	var entries := [
		{"playerId": "11", "displayName": "Ali", "points": 1300, "r_wins": 9, "r_losses": 2, "r_draws": 1, "streak": 3, "best_streak": 5},
		{"playerId": "22", "displayName": "Me", "points": 5, "r_wins": 0, "r_losses": 0, "r_draws": 0, "streak": 0, "best_streak": 0},
		{"playerId": "33", "displayName": "Zed", "points": 260, "r_wins": 1, "r_losses": 1, "r_draws": 0, "streak": 1, "best_streak": 1},
	]
	var lrows: Array = T.rows_from_leaderboard(entries, "22", "Me", rec)
	_check("leaderboard: ordered, own record wins over the relay's stale row",
			lrows.size() == 3 and lrows[0]["id"] == "11" and lrows[1]["id"] == "33" and lrows[2]["id"] == "22", str(lrows))
	_check("leaderboard: tiers from points",
			lrows[0]["tier"] == "legend" and lrows[1]["tier"] == "gold" and lrows[2]["tier"] == "silver",
			"%s/%s/%s" % [lrows[0]["tier"], lrows[1]["tier"], lrows[2]["tier"]])
	_check("leaderboard: own row shows the local record",
			int(lrows[2]["points"]) == 110 and int(lrows[2]["wins"]) == 3 and int(lrows[2]["best_streak"]) == 4,
			str(lrows[2]))
	_check("leaderboard: other rows keep the relay record",
			int(lrows[0]["wins"]) == 9 and int(lrows[0]["streak"]) == 3 and is_equal_approx(float(lrows[0]["win_rate"]), 0.75), str(lrows[0]))
	var lrows2: Array = T.rows_from_leaderboard(entries, "99", "New", {"points": 0})
	_check("leaderboard: own row added when outside the list", lrows2.size() == 4 and RankedPoints.rank_of(lrows2, "99") == 4, str(lrows2))

	# Top 100 cut, own row still visible
	var many: Array = []
	for i in 150:
		many.append({"id": str(i + 1), "name": "P%d" % (i + 1), "points": 1000 - i, "rank": i + 1})
	var cut: Array = T.visible_rows(many, "1")
	_check("top 100 only", cut.size() == 100 and str(cut[99]["id"]) == "100", str(cut.size()))
	var outside: Array = T.visible_rows(many, "150")
	_check("own row appended when past the top 100", outside.size() == 101 and str(outside[100]["id"]) == "150", str(outside.size()))
	var few: Array = T.visible_rows(many.slice(0, 20), "5")
	_check("short list kept whole", few.size() == 20)

	# The two boards
	_check("board names", T.pool_label("competitive") != T.pool_label("sandbox")
			and T.pool_label("competitive") == "Ranked" and T.pool_label("sandbox") == "Sandbox",
			"%s / %s" % [T.pool_label("competitive"), T.pool_label("sandbox")])
	_check("board names tolerate garbage", T.pool_label("junk") == T.pool_label("competitive")
			and T.pool_label("") == T.pool_label("competitive"))
	for ar_board: String in ["مبارزات", "ساندبوكس"]:
		_check("Arabic board name in source: " + ar_board, src.contains(ar_board))
	# The board switch: the current board is the lit button, pressing the other one moves the tab.
	var tab: RefCounted = T.new()
	var bar := HBoxContainer.new()
	root.add_child(bar)
	var buttons := {}
	for pool: String in RankedPoints.POOLS:
		var b := Button.new()
		b.toggle_mode = true
		bar.add_child(b)
		buttons[pool] = b
	tab._pool_buttons = buttons
	tab._pool = RankedPoints.POOL_COMPETITIVE
	tab._sync_pool_buttons()
	_check("board switch lights the current board only",
			(buttons["competitive"] as Button).button_pressed
			and not (buttons["sandbox"] as Button).button_pressed)
	tab._list = VBoxContainer.new()
	tab._footer = Label.new()
	tab._card = VBoxContainer.new()
	tab._set_status = func(_t: String, _c: Color) -> void: pass
	tab._entries = {"sandbox": [{"playerId": "33", "displayName": "Zed", "points": 40, "r_wins": 1,
			"r_losses": 1, "r_draws": 0, "streak": 1, "best_streak": 1}]}
	tab._select_pool("sandbox")
	_check("pressing the other board switches the tab", tab._pool == RankedPoints.POOL_SANDBOX, str(tab._pool))
	_check("the switched board lights its own button",
			(buttons["sandbox"] as Button).button_pressed
			and not (buttons["competitive"] as Button).button_pressed)
	_check("the footer names the board", tab._footer.text.contains(T.pool_label("sandbox")), tab._footer.text)
	tab._select_pool("sandbox")
	_check("pressing the current board again is a no-op", tab._pool == RankedPoints.POOL_SANDBOX)
	bar.queue_free()

	_check("Arabic labels", T.tab_label() == "Ranked" or T.tab_label() == "التصنيف")
	var ar := "التصنيف"; var pts := "النقط"; var rk := "مركزك"
	_check("Arabic strings present in source", src.contains(ar) and src.contains(pts) and src.contains(rk))
	for path: String in ["res://scenes/launcher/online_hub.gd", "res://scenes/duel/normal_duel.gd",
			"res://autoload/online_service.gd", "res://core/ranked_duel.gd", "res://core/ranked_store.gd",
			"res://core/ranked_points.gd", "res://scenes/launcher/ranked_tab.gd"]:
		var scr: Variant = load(path)
		_check("compiles: " + path.get_file(), scr is GDScript and (scr as GDScript).can_instantiate() or path.ends_with("online_service.gd") and scr is GDScript)
	print("ranked tab: %s" % ("ok" if _fail == 0 else "%d FAIL" % _fail))
	quit(1 if _fail > 0 else 0)
