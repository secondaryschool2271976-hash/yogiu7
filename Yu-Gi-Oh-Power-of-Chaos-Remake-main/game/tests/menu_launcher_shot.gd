extends Node
## Photographs the real launcher (main menu) at one window size, optionally clicking the
## check-updates button first so the result dialog is the one it opened.

var _shot := ""
var _size := Vector2i.ZERO
var _wait := 3.0
var _t := 0.0
var _done := false
var _menu: Node
var _click := false
var _skip_signin := false
var _current_code := -1
var _dump := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		elif arg == "--click":
			_click = true
		elif arg == "--skip-signin":
			_skip_signin = true
		elif arg.begins_with("--lang="):
			Assets.lang = arg.trim_prefix("--lang=")
		elif arg == "--dump":
			_dump = true
		elif arg.begins_with("--current-code="):
			_current_code = int(arg.trim_prefix("--current-code="))
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	if _current_code >= 0:
		UpdateFeed.current_code = _current_code
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	if _skip_signin and (_press("Skip") or _press("تخطي") or _press("Saltar")):
		print("SHOT pressed skip")
		await get_tree().create_timer(0.8).timeout
	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		print("SHOT hid notice dialog")
		await get_tree().process_frame
		await get_tree().process_frame
	if _click:
		var controls: Node = _menu.get("_controls")
		var center: Vector2 = controls._check_rect().get_center()
		print("SHOT click hit=%s at=%s" % [controls._hit(center), str(center)])
		for pressed in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = pressed
			ev.position = center
			ev.global_position = center
			controls._input(ev)
		await get_tree().create_timer(0.8).timeout
		print("SHOT dialog_visible=%s title=%s" % [str(footer._dialog.visible), footer._dialog.title])
	if _dump:
		_dump_layout()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if _shot != "":
		image.save_png(_shot)
		print("SHOT saved=%s size=%s" % [_shot, str(image.get_size())])
	get_tree().quit()


## Medidas reales de la fila de botones, del boton ONLINE y del pie.
func _dump_layout() -> void:
	print("DUMP lang=%s screen=%s" % [Assets.lang, str(get_viewport().get_visible_rect().size)])
	for key in ["_wheel_button", "_special_wheel_button", "_code_button", "_card_back_button", "_ydc_button", "_ydc_export_button", "_admin_code_button", "_card_test_button"]:
		var btn: Button = _menu.get(key)
		if btn != null and btn.visible:
			var f: Font = btn.get_theme_font("font")
			var fs: int = btn.get_theme_font_size("font_size")
			var tw: float = f.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			print("DUMP btn %s min=%.1f tw=%.1f fs=%d size=%s pos=%s clip=%s" % [key,
					btn.get_combined_minimum_size().x, tw, fs, str(btn.size), str(btn.position), str(btn.clip_text)])
	var hero: Button = _menu.get("_online_mode_button")
	if hero != null:
		print("DUMP hero pos=%s size=%s" % [str(hero.position), str(hero.size)])
	var footer: Variant = _menu.get("_release_footer")
	var row: HBoxContainer = footer._row
	print("DUMP row pos=%s size=%s sep=%d" % [str(row.position), str(row.size), row.get_theme_constant("separation")])
	for child in row.get_children():
		if child is Control and (child as Control).visible:
			var c := child as Control
			print("DUMP rowitem %s pos=%s size=%s min=%.1f" % [c.get_class(), str(c.position), str(c.size), c.get_combined_minimum_size().x])
	print("DUMP status pos=%s size=%s" % [str(footer._status.position), str(footer._status.size)])


## Pulsa el primer boton visible cuyo texto empiece por `prefix`.
func _press(prefix: String) -> bool:
	for node in _menu.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.is_visible_in_tree() and button.text.begins_with(prefix):
			button.pressed.emit()
			return true
	return false
