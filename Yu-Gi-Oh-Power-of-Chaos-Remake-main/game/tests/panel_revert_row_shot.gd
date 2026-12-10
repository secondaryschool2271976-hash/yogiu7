extends Node
## Photographs the launcher settings panel with the revert row present, on a 540x960 canvas, so the
## row can be judged as a player sees it: the whole screen at viewing distance, dim included.
##
##   godot --path game --resolution 1080x1920 res://tests/panel_revert_row_shot.tscn -- \
##       --png=/downloads/press_neighbour/panel_540x960_ar.png --lang=a --mobile=true
##
## The canvas is forced with content_scale_size, not the window: a window resize alone leaves the
## canvas at 800x600 and the measurement is of the wrong shape.

var _png := ""
var _lang := "a"
var _mobile := false
var _wait := 3.0
var _t := 0.0
var _done := false
var _menu: Node


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--png="):
			_png = arg.trim_prefix("--png=")
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
		elif arg == "--mobile=true":
			_mobile = true
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
	Assets.lang = _lang
	Online.server_url = "http://127.0.0.1:9"
	Online.startup_prompt_dismissed = true
	get_tree().root.content_scale_size = Vector2i(540, 960)
	SaveData.data["pre_unlock"] = {}
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		await get_tree().process_frame
	var controls: Node = _menu.get("_controls")
	if controls == null:
		print("SHOT controls MISSING")
		get_tree().quit()
		return
	controls._open_panel(true)
	await get_tree().process_frame
	await get_tree().process_frame
	print("SHOT canvas=%s mobile=%s lang=%s snapshot=%s" % [str(get_viewport().get_visible_rect().size),
			str(controls._mobile_controls()), _lang, str(SaveData.has_unlock_snapshot())])
	var panel: Rect2 = controls._panel_rect()
	var rev: Rect2 = controls._revert_rect()
	print("SHOT panel=%.0f,%.0f %.0fx%.0f revert=%.0f,%.0f %.0fx%.0f" % [panel.position.x, panel.position.y,
			panel.size.x, panel.size.y, rev.position.x, rev.position.y, rev.size.x, rev.size.y])
	await RenderingServer.frame_post_draw
	if _png != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(_png)
		print("SHOT saved=%s %dx%d" % [_png, img.get_width(), img.get_height()])
	get_tree().quit()
