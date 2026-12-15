extends Node
## Photographs the ANDROID launcher (launcher_android.gd) at one window size.
##
## WHY THIS EXISTS: menu_update_shot.gd loads launcher.gd, which is the PC menu. A phone runs
## launcher_android.gd (game.gd:786, Paths.android_platform) and that is a different scene with its own
## dock - so a picture of launcher.gd is not a picture of what a player sees on a phone. Measured
## 2026-12-15: the reports button was added to launcher.gd only, and a shot of launcher.gd showed it
## while the phone's menu did not have it at all.

var _shot := ""
var _size := Vector2i.ZERO
var _wait := 6.0
var _t := 0.0
var _done := false
var _menu: Node
var _lang := "a"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--png="):
			_shot = arg.trim_prefix("--png=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
	Assets.lang = _lang
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	_menu = load("res://scenes/launcher/launcher_android.gd").new()
	add_child(_menu)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	# Las etiquetas del dock, en el orden en que el dock las coloca, para no leerlas de una foto.
	var labels: Array = []
	if is_instance_valid(_menu) and _menu.has_method("_dock_visible"):
		for btn in _menu.call("_dock_visible"):
			labels.append(str(btn.text))
	print("SHOT_ANDROID lang=%s dock_count=%d dock=%s" % [_lang, labels.size(), str(labels)])
	await RenderingServer.frame_post_draw
	if _shot != "":
		get_viewport().get_texture().get_image().save_png(_shot)
		print("SHOT_ANDROID saved=%s" % _shot)
	get_tree().quit()
