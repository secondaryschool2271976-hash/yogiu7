extends Node
## Photographs the add-your-games (pack import) screen at one window size. The launcher shot
## harness does the same for the main menu; this one exists because the screen is not reachable
## from the launcher while the app has no content pack mounted.

var _shot := ""
var _size := Vector2i.ZERO
var _wait := 1.5
var _t := 0.0
var _done := false
var _replace := false
var _lang := "a"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		elif arg == "--replace":
			_replace = true
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
	Assets.lang = _lang
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	var screen: Control = load("res://scenes/launcher/android_content_setup.gd").new()
	screen.replace = _replace
	add_child(screen)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	await RenderingServer.frame_post_draw
	if _shot != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot)
		print("SHOT %s %dx%d" % [_shot, img.get_width(), img.get_height()])
	get_tree().quit()
