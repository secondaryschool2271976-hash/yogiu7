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
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if _shot != "":
		image.save_png(_shot)
		print("SHOT saved=%s size=%s" % [_shot, str(image.get_size())])
	get_tree().quit()


## Pulsa el primer boton visible cuyo texto empiece por `prefix`.
func _press(prefix: String) -> bool:
	for node in _menu.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.is_visible_in_tree() and button.text.begins_with(prefix):
			button.pressed.emit()
			return true
	return false
