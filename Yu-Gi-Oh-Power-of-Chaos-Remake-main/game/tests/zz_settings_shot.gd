extends Node2D
## Frames the launcher settings panel at a chosen zoom so the hint band under the aspect row can be
## LOOKED AT, not inferred. Prints the geometry the frame shows.
##   xvfb-run godot --path . res://tests/zz_settings_shot.tscn -- --lang=a --scale=4 --mobile=0

var _controls: Node2D
var _lang := "a"
var _scale := 4
var _mobile := false

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--lang="): _lang = a.split("=")[1]
		elif a.begins_with("--scale="): _scale = int(a.split("=")[1])
		elif a.begins_with("--mobile="): _mobile = a.split("=")[1] == "1"
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _run() -> void:
	var root := get_tree().root
	var assets: Node = root.get_node("/root/Assets")
	assets.set("lang", _lang)
	_controls = load("res://scenes/launcher/launcher_controls.gd").new()
	root.add_child(_controls)
	await _frames(2)
	_controls._open_panel(true)
	root.size = Vector2i(540 * _scale, 600 * _scale)
	root.content_scale_size = Vector2i(540, 600)
	await _frames(6)
	var line: Rect2 = _controls._row_rect(_controls.SLIDERS)
	var next: Rect2 = _controls._row_rect(_controls.SLIDERS + 1)
	var th: float = _controls._font.get_ascent(16) + _controls._font.get_descent(16)
	print("GEOM lang=%s mobile=%s canvas=%s scale=%d" % [_lang, str(_mobile), str(_controls._screen()), _scale])
	print("GEOM row%d=%s next%d=%s" % [_controls.SLIDERS, str(line), _controls.SLIDERS + 1, str(next)])
	print("GEOM hint_center_y=%.1f text_h=%.1f hint_top=%.1f hint_bottom=%.1f row_end=%.1f next_top=%.1f" % [
		line.end.y + 10.0, th, line.end.y + 10.0 - th / 2.0, line.end.y + 10.0 + th / 2.0, line.end.y, next.position.y])
	print("GEOM hint_text=%s" % _controls._aspect_hint())
	for l in ["a", "s", "e"]:
		assets.set("lang", l)
		await _frames(2)
		var widest := 0.0
		for asp in root.get_node("/root/LauncherSettings").ASPECTS:
			root.get_node("/root/LauncherSettings").aspect = asp
			widest = maxf(widest, _controls._font.get_string_size(_controls._aspect_hint(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
		print("WIDTH lang=%s widest=%.1f room=%.1f" % [l, widest, _controls._panel_rect().size.x - 36.0 - _controls.PANEL_INSET])
		print("FONT lang=%s font=%s asc16=%.1f desc16=%.1f box=%.1f hint=%s" % [l, str(_controls._font.resource_path if _controls._font != null else "null"),
			_controls._font.get_ascent(16), _controls._font.get_descent(16),
			_controls._font.get_ascent(16) + _controls._font.get_descent(16), _controls._aspect_hint()])
	assets.set("lang", _lang)
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/zz_settings_%s_x%d.png" % [_lang, _scale])
	print("SHOT /tmp/zz_settings_%s_x%d.png size=%s" % [_lang, _scale, str(img.get_size())])
	get_tree().quit()
