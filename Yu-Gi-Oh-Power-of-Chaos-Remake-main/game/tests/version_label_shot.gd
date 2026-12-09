extends Node
## Throwaway: renders the real BuildInfo / release_footer code at phone aspect and saves a PNG.

var _mode := "badge"
var _out := "/tmp/version_label.png"
var _w := 720
var _h := 1280

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_mode = a.substr(7)
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--size="):
			var p: PackedStringArray = a.substr(7).split("x")
			_w = int(p[0]); _h = int(p[1])
	var root := get_tree().root
	root.content_scale_size = Vector2i(800, 600)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(_w, _h))
	await get_tree().process_frame
	root.size = Vector2i(_w, _h)
	await get_tree().process_frame
	await get_tree().process_frame
	print("STAMP=", FileAccess.file_exists("res://build_version.txt"), " text=", BuildInfo.text(), " display=", BuildInfo.display(), " window=", DisplayServer.window_get_size(), " root=", root.size)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.09)
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	if _mode == "badge":
		add_child(BuildInfo.make_badge())
		var corner := BuildInfo.make_label(false)
		corner.position = Vector2(8, 578)
		add_child(corner)
		var f: Font = null
		var badge := BuildInfo.make_badge()
		var lbl: Label = badge.get_child(0)
		f = lbl.get_theme_font("font")
		print("BADGE_FONT=", f.resource_path if f != null else "<null>", " size=", lbl.get_theme_font_size("font_size"))
	else:
		var footer: Control = preload("res://scenes/launcher/release_footer.gd").new()
		footer.size = Vector2(800, 600)
		add_child(footer)
		footer.refresh()
		await get_tree().process_frame
		var vl = footer.get("_version")
		if vl != null:
			var f2: Font = vl.get_theme_font("font")
			print("FOOTER_VERSION_FONT=", f2.resource_path if f2 != null else "<null>", " text=", vl.text)
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(_out)
	print("SHOT ", _out, " ", img.get_width(), "x", img.get_height())
	get_tree().quit(0)
