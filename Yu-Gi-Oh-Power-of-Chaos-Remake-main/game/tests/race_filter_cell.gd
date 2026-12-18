extends Node
## Cell: the monster-type filter list on a phone, in BOTH screens that expose it, plus one
## dropdown that already fits, so a fix cannot move a panel that was never broken.
##
## THE REPORT: «مش بتنزل مفيش اسكرول» - the type list does not go down and there is no scroll, so
## «زعيم» (race id 24, the last option) cannot be reached. The dropdown is a plain
## PanelContainer + VBox + GridContainer in both screens (deck_editor.gd:1392-1417,
## card_list.gd:918-943): there is NO ScrollContainer anywhere in it, so nothing can be scrolled
## by construction. Whether the last row is also CLIPPED is the other half.
##
##   xvfb-run -a -s "-screen 0 2500x1200x24" godot --path game \
##     res://tests/race_filter_cell.tscn --quit-after 2600 -- --mobile-controls=true \
##     --data=<pack> [--screen=deck|card] [--mode=race|type] [--frame-shot=<path>]

var _fails := 0
var _checks := 0
var _ed: Node
var _host: Node


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s  %s" % ["PASS" if ok else "FAIL", label, detail])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


func _touch(window_point: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.pressed = pressed
		ev.position = window_point
		Input.parse_input_event(ev)
		await _frames(3)
	await _frames(4)


func _window_point(duel_point: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * _host.duel_transform() * duel_point


func _pixel_at(window_point: Vector2) -> Color:
	var img: Image = get_tree().root.get_texture().get_image()
	var p := Vector2i(window_point.round())
	if img == null or p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height():
		return Color(0, 0, 0, 0)
	return img.get_pixel(p.x, p.y)


func _shot(path: String, points: Array) -> void:
	if path == "":
		return
	await RenderingServer.frame_post_draw
	var shot: Image = get_tree().root.get_texture().get_image()
	var img := Image.create(shot.get_width(), shot.get_height(), false, Image.FORMAT_RGBA8)
	img.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i.ZERO)
	for i in points.size():
		var at: Vector2i = (points[i] as Vector2).round()
		var colour := Color(0, 1, 0) if i == 0 else Color(1, 0, 0)
		for dy in range(-20, 21):
			for dx in range(-20, 21):
				var d := Vector2(dx, dy).length()
				if absf(d - 16.0) > 2.0:
					continue
				var p := at + Vector2i(dx, dy)
				if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
					img.set_pixel(p.x, p.y, colour)
	print("SHOT %s" % path)
	print("SHOTB64 " + Marshalls.raw_to_base64(img.save_png_to_buffer()))


func _all_of_type(view: Array) -> bool:
	for card: Dictionary in view:
		if str(card.get("category", "")) != "monster":
			return false
		if int(card.get("type_id", 0)) != 24 and not bool(card.get("divine", false)):
			return false
	return true


func _run() -> void:
	await _frames(6)
	var which := _arg("screen", "deck")
	var mode := _arg("mode", "race")
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	get_window().size = Vector2i(2400, 1080)
	Assets.set_language("a")
	Assets.lang = "a"
	await _frames(4)
	Game.current_game = "yugi"
	SaveData.ensure_game("yugi")
	var seeded := 0
	for card: Dictionary in CardDB.cards:
		if int(card.get("type_id", 0)) == 24 or bool(card.get("divine", false)):
			SaveData.add_card(int(card.get("internal_id", 0)), 3)
			seeded += 1
	print("SEED divine_cards=%d  screen=%s mode=%s" % [seeded, which, mode])
	if which == "card":
		Game.open_card_list("yugi")
	else:
		Game.open_deck_editor("yugi")
	await _frames(140)
	_ed = Game._screen
	var want := "card_list.gd" if which == "card" else "deck_editor.gd"
	var is_screen: bool = _ed != null and _ed.get_script() != null \
			and str(_ed.get_script().resource_path).ends_with(want)
	_check("set-up: %s is open" % want, is_screen)
	if not is_screen:
		print("== CELL RESULT: FAIL (%d failed)" % _fails)
		get_tree().quit(1)
		return
	_host = Game._screen_host
	_check("set-up: the screen is hosted the way a phone hosts it (800x600 SubViewport)",
			_ed.get_viewport() != get_tree().root and _host != null and _host.has_method("duel_transform"))

	var canvas: Rect2 = _ed.get_viewport().get_visible_rect()
	var window_rect := Rect2(Vector2.ZERO, Vector2(get_window().size))
	_ed.call("_toggle_search_popup")
	await _frames(6)
	_ed.call("_open_filter_dropdown", mode)
	await _frames(8)
	var panel: Control = _ed.get("_filter_dropdown_panel")
	var popup: Control = _ed.get("_search_popup")
	var btns: Array = _ed.get("_filter_option_buttons")
	var opts: Array = CardDB.race_filter_options(Assets.lang) if mode == "race" else CardDB.type_filter_options(Assets.lang)
	var last_idx: int = opts.size() - 1
	_check("set-up: the %s dropdown is open with every option" % mode,
			panel.visible and btns.size() >= opts.size(),
			"panel=%s buttons=%d options=%d" % [panel.get_global_rect(), btns.size(), opts.size()])
	var expect_y: float = popup.position.y + popup.size.y + 4.0
	print("PANEL %s  bottom=%.1f canvas_bottom=%.1f over=%.1f" % [panel.get_global_rect(),
			panel.get_global_rect().end.y, canvas.end.y, panel.get_global_rect().end.y - canvas.end.y])
	print("PLACEMENT rule_y=%.1f actual_y=%.1f moved_by=%.1f" % [expect_y, panel.position.y, panel.position.y - expect_y])

	var outside_canvas: Array = []
	var outside_window: Array = []
	for i in opts.size():
		var btn: Button = btns[i]
		var r: Rect2 = btn.get_global_rect()
		if not canvas.encloses(r):
			outside_canvas.append("%s(y=%.0f..%.0f)" % [btn.text, r.position.y, r.end.y])
		var win := _window_point(r.get_center())
		if not window_rect.has_point(win):
			outside_window.append("%s(win_y=%.0f)" % [btn.text, win.y])
	var last: Button = btns[last_idx]
	print("LAST %s  rect=%s" % [last.text, last.get_global_rect()])
	_check("A: every option is drawn inside the 800x600 canvas", outside_canvas.is_empty(), "outside=%s" % [outside_canvas])
	_check("B: every option has a point a finger can reach on screen", outside_window.is_empty(), "outside=%s" % [outside_window])

	var panel_px := _pixel_at(_window_point(panel.get_global_rect().position + Vector2(6, 6)))
	var last_px := _pixel_at(_window_point(last.get_global_rect().get_center()))
	print("PIXELS last(%s)=%s panel_bg=%s" % [last.text, last_px, panel_px])
	_check("C: the last option is painted, not left as bare panel background",
			last_px.a > 0.5 and absf(last_px.r - panel_px.r) + absf(last_px.g - panel_px.g) + absf(last_px.b - panel_px.b) > 0.03,
			"last=%s bg=%s" % [last_px, panel_px])

	# Only a point the window can deliver counts as reachability: the cell can inject a touch
	# anywhere, a finger cannot.
	var last_win := _window_point(last.get_global_rect().get_center())
	await _shot(_arg("frame-shot"), [_window_point(btns[1].get_global_rect().get_center()), last_win])
	await _touch(last_win)
	await _frames(10)
	if mode != "race":
		# D/E/F ask about the race filter by name; in another mode this arm only claims geometry.
		print("SKIP D/E/F (race-specific; this arm is the geometry and no-movement one)")
		var fits := panel.get_global_rect().end.y <= canvas.end.y - 4.0
		_check("G: the panel fits and did not move", fits and absf(panel.position.y - expect_y) <= 0.5,
				"bottom=%.1f rule_y=%.1f actual_y=%.1f" % [panel.get_global_rect().end.y, expect_y, panel.position.y])
		print("== CELL RESULT: %s (%d failed of %d)" % ["PASS" if _fails == 0 else "FAIL", _fails, _checks])
		get_tree().quit(1 if _fails > 0 else 0)
		return
	var chosen := str(_ed.get("_filter_race"))
	_check("D: a touch on the last option selects it, from a point that is on screen",
			chosen == "24" and window_rect.has_point(last_win),
			"filter_race=%s point=%s on_screen=%s" % [chosen, last_win, str(window_rect.has_point(last_win))])
	var listed: Array = _ed.get("_view") if which == "deck" else _ed.get("_cards")
	_check("E: the list answers with that type and only that type",
			listed.size() > 0 and _all_of_type(listed), "listed=%d" % listed.size())
	var race_btn: Button = _ed.get("_filter_race_btn")
	_check("F: the filter button now names the chosen type",
			race_btn != null and race_btn.text.contains(str(opts[last_idx].get("label", ""))),
			"button=%s" % [race_btn.text if race_btn != null else "none"])
	# The panel may only move when it would not have fitted; a list that fits stays exactly where
	# the placement rule puts it.
	var moved := absf(panel.position.y - expect_y) > 0.5
	var had_to_move := (expect_y + panel.size.y) > canvas.end.y - 4.0
	_check("G: the panel moved only when it had to", moved == had_to_move,
			"moved_by=%.1f had_to_move=%s" % [panel.position.y - expect_y, str(had_to_move)])

	print("== CELL RESULT: %s (%d failed of %d)" % ["PASS" if _fails == 0 else "FAIL", _fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
