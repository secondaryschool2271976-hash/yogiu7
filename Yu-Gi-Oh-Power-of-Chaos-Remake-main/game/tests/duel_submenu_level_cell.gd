extends Node
## Cell: the duel submenu's level band sits inside the panel, prints the same number the in-duel
## badge prints, and the رجوع band stays inside the screen.
##
##   xvfb-run -a godot --path game res://tests/duel_submenu_level_cell.tscn -- --storage=/tmp/poc11 --size=800x600

var _fails := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	Assets.set_language("a")
	Assets.lang = "a"
	var size_arg := _arg("size", "800x600")
	var wh := size_arg.split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var screen := Vector2(get_window().size)
	print("SCREEN ", screen)
	for g in ["yugi", "kaiba", "joey"]:
		var title: Node = load("res://scenes/title/title_screen.gd").new(g, "duel")
		add_child(title)
		await _frames(6)
		title.set("_phase", "menu")
		var root: Node2D = title.get("_menu_root")
		root.visible = true
		title.call("_open_menu", "duel")
		await _frames(4)

		var m: Dictionary = title.get("_menus")["duel"]
		var base_pos: Vector2 = m["base_pos"]
		var base_size: Vector2 = (m["base"] as Texture2D).get_size()
		var panel := Rect2(base_pos, base_size)
		var first: Rect2 = title.call("_row_rect", 0)
		var strip: Node2D = title.get("_level_strip")
		var band := Rect2(strip.position, strip.get("box"))
		var back: Node2D = title.get("_back_row")
		var back_rect := Rect2(back.position, back.get("box") if back.get("box") != null else Vector2.ZERO)
		var label := str(strip.call("board_line"))
		var badge: Node2D = load("res://scenes/duel/duel_level_badge.gd").new()
		badge.set("game", g)
		var badge_label := str(badge.call("board_line"))
		badge.queue_free()

		print("GEO %s panel=%s first_row=%s band=%s back=%s" % [g, str(panel), str(first), str(band), str(back_rect)])
		print("LABEL %s band=%s badge=%s" % [g, label, badge_label])

		_check(strip.visible, "%s the level band is shown on the duel submenu" % g)
		_check(band.position.y >= panel.position.y - 0.5 and band.position.x >= panel.position.x - 0.5
				and band.position.y + band.size.y <= panel.position.y + panel.size.y + 0.5
				and band.position.x + band.size.x <= panel.position.x + panel.size.x + 0.5,
				"%s the band is inside the panel rect" % g)
		_check(band.position.y + band.size.y <= first.position.y - 2.5,
				"%s the band clears the first row by 3 px (band bottom %.1f, row top %.1f)" % [g, band.position.y + band.size.y, first.position.y])
		_check(label == badge_label, "%s the band prints what the in-duel badge prints" % g)
		_check(back_rect.position.y + back_rect.size.y <= screen.y - 4.0,
				"%s رجوع stays inside the screen (bottom %.1f of %.0f)" % [g, back_rect.position.y + back_rect.size.y, screen.y])
		title.queue_free()
		await _frames(2)

	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
