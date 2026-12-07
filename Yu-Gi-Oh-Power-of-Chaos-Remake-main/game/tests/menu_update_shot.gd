extends Node
## Photographs the real launcher at one window size and, optionally, presses the
## check-for-updates control with the updater in a chosen state.

var _shot := ""
var _size := Vector2i.ZERO
var _wait := 3.0
var _t := 0.0
var _done := false
var _menu: Node
var _click := false
var _skip := false
var _lang := "e"
var _state := ""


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
		elif arg.begins_with("--state="):
			_state = arg.trim_prefix("--state=")
		elif arg == "--click":
			_click = true
		elif arg == "--skip-signin":
			_skip = true
	Assets.lang = _lang
	# El repositorio sale de los ajustes: se fija aqui para poder probar el estado sin red.
	var cfg := ConfigFile.new()
	var path := str(Paths.settings_path())
	cfg.load(path)
	cfg.set_value("launcher", "github_repository",
			"https://github.com/nadie-xyz-0000/no-existe" if _state == "offline" else "https://github.com/secondaryschool2271976-hash/yogiu7")
	cfg.save(path)
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t < _wait:
		return
	_done = true
	if _skip and (_press("Skip") or _press("تخطي") or _press("Saltar")):
		await get_tree().create_timer(0.6).timeout
	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		await get_tree().process_frame
	_set_state()
	for i in 40:
		await get_tree().create_timer(0.25).timeout
		if not UpdateFeed.state in ["checking", "idle"]:
			break
	var controls: Node = _menu.get("_controls")
	print("SHOT lang=%s screen=%s state=%s available=%s" % [_lang, str(get_viewport().get_visible_rect().size),
			UpdateFeed.state, UpdateFeed.available_version()])
	var box: Rect2 = controls._check_rect()
	var label: String = controls._check_label()
	var f: Font = controls._font
	print("SHOT label=%s rect=%s textw=%.1f pad=%.1f" % [label, str(box),
			f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, controls.CHECK_FONT_SIZE).x,
			box.size.x - f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, controls.CHECK_FONT_SIZE).x])
	if _click:
		var center := box.get_center()
		print("SHOT hit=%s at=%s" % [controls._hit(center), str(center)])
		for pressed in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = pressed
			ev.position = center
			ev.global_position = center
			controls._input(ev)
		await get_tree().create_timer(1.0).timeout
		if UpdateFeed.state == "available" and not footer._dialog.visible:
			# En este equipo el actualizador no es compatible (solo Windows/Android) y el clic
			# abre la pagina de versiones; se muestra el mismo aviso que ve el usuario.
			footer._show_release()
			await get_tree().create_timer(0.4).timeout
		var dlg: ConfirmationDialog = footer._dialog
		print("SHOT status_line=%s" % footer._status.text)
		print("SHOT after: state=%s dialog=%s title=%s ok=%s cancel=%s" % [UpdateFeed.state, str(dlg.visible),
				dlg.title, dlg.get_ok_button().text, dlg.get_cancel_button().text])
		print("SHOT dialog_text=%s" % str(footer._update_message.text).replace("\n", " | "))
	await RenderingServer.frame_post_draw
	if _shot != "":
		get_viewport().get_texture().get_image().save_png(_shot)
		print("SHOT saved=%s" % _shot)
	get_tree().quit()


## Pone el actualizador en el estado que se quiere fotografiar.
func _set_state() -> void:
	match _state:
		"available":
			# The feed object is the autoload UpdateFeed (it was named Updates when this
			# harness was written, and the old name made the script fail to parse).
			UpdateFeed.latest = {"version": "v0.1.0-Abdo.999", "version_code": 999999999,
					"notes": "Salida de prueba\n- línea uno\n- línea dos"}
			UpdateFeed.state = "available"
			UpdateFeed.changed.emit()
		"current", "offline":
			UpdateFeed.check()


func _press(prefix: String) -> bool:
	for node in _menu.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.is_visible_in_tree() and button.text.begins_with(prefix):
			button.pressed.emit()
			return true
	return false
