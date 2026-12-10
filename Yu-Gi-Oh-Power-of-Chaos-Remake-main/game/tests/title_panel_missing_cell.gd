extends Node
## Cell: the title screen's menu panel with its frame PRESENT but unloadable.
##
## SITE UNDER TEST: scenes/title/title_screen.gd `_input()` -
##   :888  `var over_panel := Rect2(_panel.position, _panel.texture.get_size()).has_point(event.position)`
## reached with `_menu` non-empty and `_modal` null. That line has no texture test. Its sibling
## path at :929-930 has exactly that test plus a comment about an incomplete pack falling back to
## the viewport, so the case is known and one of the two paths was guarded.
##
## THE ARM SHAPE is 0-byte, not deleted: `Assets.exists()` must stay true so the screen reaches
## :888 instead of skipping the menu. --shape=absent (file removed) is the control that proves the
## deleted-frame arm cannot reach the line.
##
##   xvfb-run -a -s "-screen 0 1300x900x24" godot --path game \
##     res://tests/title_panel_missing_cell.tscn -- --data=<pack> --shape=corrupt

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


func _click(at: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	await _frames(3)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(6)


func _ready() -> void:
	Assets.set_language("e")
	Assets.lang = "e"
	get_window().size = Vector2i(800, 600)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata_tpanel")
	var shape := _arg("shape", "corrupt")
	Paths.data_dir = data
	print("PACK data=%s shape=%s" % [data, shape])
	var g := _arg("game", "yugi")
	var rel := "%s/title/menu_?_duel.bmp" % g
	print("PROBE exists=%s texture_null=%s" % [str(Assets.exists(rel)), str(Assets.texture(rel) == null)])
	print("GAME %s (yugi runs the retail input path, kaiba and joey do not)" % g)
	var title: Node = load("res://scenes/title/title_screen.gd").new(g, "duel")
	add_child(title)
	await _frames(8)
	title.set("_phase", "menu")
	(title.get("_menu_root") as Node2D).visible = true
	title.call("_open_menu", "duel")
	await _frames(6)
	var panel: Sprite2D = title.get("_panel")
	print("PANEL texture_null=%s menu=[%s] modal_null=%s splash_null=%s" % [
		str(panel.texture == null), str(title.get("_menu")),
		str(title.get("_modal") == null), str(title.get("_splash") == null)])
	_check(panel.texture == null, "the menu panel carries no texture, so :888 would deref null")
	_check(str(title.get("_menu")) != "", "a menu is open, so _input does not return at its first line")
	if _arg("force_options_null", "0") == "1":
		title.set("_options", null)
		print("FORCED _options=null (the only condition that lets _unhandled_input reach :888)")
	print("GATE retail=%s options_null=%s overlay=%s phase=[%s]" % [
		str(title.get("_retail")), str(title.get("_options") == null),
		str(title.call("_offline_overlay_open")), str(title.get("_phase"))])
	await _click(Vector2(100, 8))
	print("AFTER-CLICK pending=[%s] menu=[%s] phase=[%s]" % [
		str(title.get("_pending_action")), str(title.get("_menu")), str(title.get("_phase"))])
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
