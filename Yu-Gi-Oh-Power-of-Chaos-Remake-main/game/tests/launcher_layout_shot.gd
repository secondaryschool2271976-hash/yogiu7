extends Node
## Photographs the real first-run launcher (content_setup.gd with no data pack) at one window
## size and prints the rect of every control in its bands, so a layout claim can be checked
## against pixels instead of against the source. Also reports which control the mouse actually
## reaches over the data-file button, and whether the bundled font has a glyph for each dock label.

var _shot := ""
var _size := Vector2i.ZERO
var _wait := 2.5
var _t := 0.0
var _done := false
var _lang := "a"
var _menu: Node
var _hits := 0
var _with_convert := false
var _relayout := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--size="):
			var parts: PackedStringArray = arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--lang="):
			_lang = arg.trim_prefix("--lang=")
		elif arg == "--relayout":
			# Runs the launcher layout a second time, which is what a window resize or a
			# language change does, and the state that made the ONLINE hero grow.
			_relayout = true
		elif arg == "--with-convert":
			# Shows the Convert button, which only appears once a source file is picked, so the
			# widest state of the row can be measured too.
			_with_convert = true
	Assets.lang = _lang
	Online.startup_prompt_dismissed = true
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	_menu = load("res://scenes/launcher/content_setup.gd").new()
	add_child(_menu)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	await get_tree().process_frame
	# The update notice is a dialog over the whole screen; it is closed here so the shot shows
	# the launcher itself (the same way tests/menu_launcher_shot.gd does it).
	var footer: Node = _menu.get("_release_footer")
	var dialog: Window = footer.get("_dialog")
	if dialog != null and dialog.visible:
		dialog.hide()
		await get_tree().process_frame
	if _relayout:
		_menu._layout()
		await get_tree().process_frame
	if _with_convert:
		var convert: Control = _menu.get("_convert")
		convert.visible = true
		_menu._layout()
		await get_tree().process_frame
	await get_tree().process_frame
	await _report()
	await RenderingServer.frame_post_draw
	if _shot != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot)
		print("SHOT %s %dx%d" % [_shot, img.get_width(), img.get_height()])
	get_tree().quit()


func _report() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	print("LAYOUT screen=%s data=%s lang=%s" % [str(screen), str(Paths.has_data()), _lang])
	for name: String in ["_language", "_setup_button", "_online_button", "_online_mode_button",
			"_wheel_button", "_special_wheel_button", "_code_button", "_card_back_button",
			"_ydc_button", "_ydc_export_button", "_admin_code_button", "_card_test_button",
			"_avatar", "_bell", "_bell_label",
			"_first_run_dock", "_data_download", "_import_pck", "_convert", "_telegram", "_how_to_run"]:
		var node: Node = _menu.get(name)
		if node == null:
			print("LAYOUT %s MISSING" % name)
			continue
		var c := node as Control
		var r: Rect2 = c.get_global_rect()
		print("LAYOUT %s visible=%s rect=%.0f,%.0f %.0fx%.0f" % [name,
				str(c.is_visible_in_tree()), r.position.x, r.position.y, r.size.x, r.size.y])
	var footer: Node = _menu.get("_release_footer")
	var row: Control = footer.get("_row")
	var status: Control = footer.get("_status")
	var rr: Rect2 = row.get_global_rect()
	var sr: Rect2 = status.get_global_rect()
	print("LAYOUT footer_row visible=%s rect=%.0f,%.0f %.0fx%.0f" % [str(row.is_visible_in_tree()), rr.position.x, rr.position.y, rr.size.x, rr.size.y])
	print("LAYOUT footer_status visible=%s rect=%.0f,%.0f %.0fx%.0f" % [str(status.is_visible_in_tree()), sr.position.x, sr.position.y, sr.size.x, sr.size.y])
	var dock_bottom := 0.0
	for name: String in ["_wheel_button", "_special_wheel_button", "_code_button", "_card_back_button",
			"_ydc_button", "_ydc_export_button", "_admin_code_button", "_card_test_button"]:
		var b: Control = _menu.get(name)
		if b.is_visible_in_tree():
			dock_bottom = maxf(dock_bottom, b.get_global_rect().end.y)
	var hero: Control = _menu.get("_online_mode_button")
	var hero_r: Rect2 = hero.get_global_rect()
	var dock: Control = _menu.get("_first_run_dock")
	var dock_r: Rect2 = dock.get_global_rect()
	print("LAYOUT dock_bottom=%.0f hero=%.0f,%.0f %.0fx%.0f footer_row_top=%.0f footer_status_top=%.0f" % [
			dock_bottom, hero_r.position.x, hero_r.position.y, hero_r.size.x, hero_r.size.y, rr.position.y, sr.position.y])
	print("LAYOUT overlap dock_vs_footer_row=%.0f dock_vs_footer_status=%.0f hero_vs_dock=%.0f" % [
			_overlap(dock_r, rr), _overlap(dock_r, sr), _overlap(hero_r, dock_r)])
	var controls: Node = _menu.get("_controls")
	var check: Rect2 = controls._check_rect()
	print("LAYOUT check_rect=%.0f,%.0f %.0fx%.0f hero_vs_check=%.0f dock_vs_check=%.0f" % [check.position.x,
			check.position.y, check.size.x, check.size.y, _overlap(hero_r, check), _overlap(dock_r, check)])
	_font_report()
	await _hit_report()


## Height of the vertical overlap between two rects (0 when they do not share a band).
func _overlap(a: Rect2, b: Rect2) -> float:
	var top := maxf(a.position.y, b.position.y)
	var bottom := minf(a.end.y, b.end.y)
	var left := maxf(a.position.x, b.position.x)
	var right := minf(a.end.x, b.end.x)
	if bottom <= top or right <= left:
		return 0.0
	return bottom - top


## Which characters of each dock label the shipped font cannot draw (they render as boxes).
func _font_report() -> void:
	var font: Font = _menu.get("_font")
	for name: String in ["_wheel_button", "_special_wheel_button", "_code_button", "_card_back_button",
			"_ydc_button", "_ydc_export_button", "_admin_code_button", "_card_test_button"]:
		var b: Button = _menu.get(name)
		var missing := ""
		for i in b.text.length():
			var code: int = b.text.unicode_at(i)
			if not font.has_char(code):
				missing += "U+%04X " % code
		print("LAYOUT font %s size=%d text_w=%.0f box_w=%.0f missing=[%s] text=%s" % [name,
				b.get_theme_font_size("font_size"),
				font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x,
				b.size.x, missing.strip_edges(), b.text])


## Is the data-file button the thing the mouse reaches, and does a click land on it?
func _hit_report() -> void:
	var btn: Button = _menu.get("_data_download")
	var center: Vector2 = btn.get_global_rect().get_center()
	# push_input takes window coordinates: a 1280x720 window shows a 1066x600 canvas, so the
	# canvas point has to go through the viewport's final transform first.
	var window_point: Vector2 = get_viewport().get_final_transform() * center
	var ev := InputEventMouseMotion.new()
	ev.position = window_point
	ev.global_position = window_point
	get_viewport().push_input(ev)
	await get_tree().process_frame
	var hovered: Control = get_viewport().gui_get_hovered_control()
	print("LAYOUT hover at=%.0f,%.0f control=%s is_data_button=%s filter=%d disabled=%s" % [center.x, center.y,
			("none" if hovered == null else str(hovered.name)), str(hovered == btn), btn.mouse_filter, str(btn.disabled)])
	# Every control whose rect contains the point, in tree order: the last one drawn is on top.
	for node in _menu.find_children("*", "Control", true, false):
		var c := node as Control
		if c == null or not c.is_visible_in_tree():
			continue
		if c.get_global_rect().has_point(center):
			print("LAYOUT cover %s rect=%.0f,%.0f %.0fx%.0f filter=%d" % [c.get_path(), c.get_global_rect().position.x,
					c.get_global_rect().position.y, c.size.x, c.size.y, c.mouse_filter])
	for conn: Dictionary in btn.pressed.get_connections():
		btn.pressed.disconnect(conn["callable"])
	btn.pressed.connect(func() -> void: _hits += 1)
	for point: Vector2 in [center, btn.get_global_rect().position + Vector2(30, 17)]:
		var at: Vector2 = get_viewport().get_final_transform() * point
		for pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = at
			click.global_position = at
			get_viewport().push_input(click)
		await get_tree().process_frame
	print("LAYOUT data_button_clicks=%d" % _hits)
