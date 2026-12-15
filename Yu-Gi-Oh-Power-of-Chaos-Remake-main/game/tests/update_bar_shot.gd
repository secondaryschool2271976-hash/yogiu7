extends Node
## Photographs the update notice and prints what it SAYS, so the numbers are not read off a photo.
##
## WHY: the patch used to download invisibly (patch_boot presented only on the first progress event
## and only when the manifest carried a note) and the APK notice showed a bare percentage, so 130 MB
## and 25 KB looked identical. This scene opens the launcher a phone opens, waits, prints the
## notice's title, byte line, bar value and status, and saves the frame.

var _shot := ""
var _size := Vector2i(640, 360)
var _wait := 9.0
var _t := 0.0
var _done := false
var _menu: Node
var _lang := "a"
## Pulsa «تحديث الآن» en el aviso del APK, para fotografiar la descarga en marcha y no solo el aviso.
var _press := false
var _pressed := false
## El menu de PC es OTRO archivo (launcher.gd): la leccion de esta noche es que una foto de uno no
## es una foto del otro.
var _pc := false
## Pulsa la linea de "comprobar actualizaciones" como la pulsa el jugador, para ver si dibuja algo.
var _press_check := false
var _checked := false
var _press_status := false
## Deja el aviso de "juegas online?" como lo deja un arranque de verdad. Es un CanvasLayer en la
## capa 110: si esta arriba, tapa cualquier Control anadido al root, y el aviso del parche lo es.
var _keep_prompt := false
## Cierra el aviso con finish(false) para fotografiar la cara de una descarga FALLIDA. No es una
## caida de red de verdad: es la rama del dialogo, que es donde viven las dos frases.
var _finish_fail := false
var _failed := false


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
		elif arg == "--press-update":
			_press = true
		elif arg == "--pc":
			_pc = true
		elif arg == "--press-check":
			_press_check = true
		elif arg == "--press-status":
			_press_status = true
		elif arg == "--keep-prompt":
			_keep_prompt = true
		elif arg == "--finish-fail":
			_finish_fail = true
	Assets.lang = _lang
	# El launcher pregunta «هل تلعب أونلاين؟» en el primer arranque y tapa el aviso que queremos
	# fotografiar. Se apaga por la MISMA compuerta que usa el juego, no escondiendo el nodo.
	Online.startup_prompt_dismissed = not _keep_prompt
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	_menu = load("res://scenes/launcher/launcher.gd" if _pc else "res://scenes/launcher/launcher_android.gd").new()
	add_child(_menu)


func _find_by_script(node: Node, suffix: String) -> Node:
	var script: Script = node.get_script()
	if script != null and str(script.resource_path).ends_with(suffix):
		return node
	for child in node.get_children():
		var found := _find_by_script(child, suffix)
		if found != null:
			return found
	return null


func _find_dialog(node: Node) -> Node:
	var script: Script = node.get_script()
	if script != null and str(script.resource_path).ends_with("update_dialog.gd"):
		return node
	for child in node.get_children():
		var found := _find_dialog(child)
		if found != null:
			return found
	return null


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _finish_fail and not _failed and _t >= _wait * 0.45:
		var dlg0 := _find_dialog(get_tree().root)
		if dlg0 == null:
			dlg0 = load("res://scenes/launcher/update_dialog.gd").new()
			get_tree().root.add_child(dlg0)
			print("SHOT_UPDATE built the dialog for the failed-face check (no feed in this run)")
		_failed = true
		dlg0.call("present", "تحديث جاهز للتنزيل — 3.2 ميجا", "", 3312132, 1240000)
		# patch_boot es quien enciende el aviso (_present_patch); present() no lo hace solo.
		dlg0.set("visible", true)
		dlg0.call("finish", false)
		var s0: Label = dlg0.get("_status")
		var b0: Button = dlg0.get("_skip")
		print("SHOT_FAIL status=%s button=%s" % [s0.text, b0.text])
	if _press and not _pressed and _t >= _wait * 0.4:
		var footer := _find_by_script(get_tree().root, "release_footer.gd")
		if footer != null and footer.has_method("_open_download"):
			_pressed = true
			footer.call("_open_download")
			print("SHOT_UPDATE pressed update_now")
	if _press_status and not _checked and _t >= _wait * 0.5:
		var f2 := _find_by_script(get_tree().root, "release_footer.gd")
		if f2 != null:
			_checked = true
			f2.call("_on_status_pressed")
			print("SHOT_UPDATE pressed the footer status LINE")
	if _press_check and not _checked and _t >= _wait * 0.5:
		var f := _find_by_script(get_tree().root, "release_footer.gd")
		if f != null:
			_checked = true
			f.call("open_update")
			print("SHOT_UPDATE pressed check_for_updates")
	if _t < _wait:
		return
	_done = true
	var footer := _find_by_script(get_tree().root, "release_footer.gd")
	if footer != null:
		var dlg: Node = footer.get("_dialog")
		var msg: Label = footer.get("_update_message")
		var st: Button = footer.get("_status")
		print("SHOT_PANEL dialog_visible=%s title=%s body=%s status_line=%s" % [
			str(dlg.visible) if dlg != null else "no-dialog",
			str(dlg.title) if dlg != null else "-",
			msg.text.replace("\n", " | ") if msg != null else "-",
			st.text if st != null else "-"])
	print("SHOT_STATE feed=%s version=%s patch=%s pending=%s" % [
		UpdateFeed.state, UpdateFeed.available_version(), PatchFetch.state,
		str(PatchFetch.patch_pending())])
	var dlg := _find_dialog(get_tree().root)
	if dlg == null:
		print("SHOT_UPDATE dialog=none")
	else:
		var title: Label = dlg.get("_title")
		var bytes_label: Label = dlg.get("_bytes")
		var bar: ProgressBar = dlg.get("_bar")
		var status: Label = dlg.get("_status")
		var notes: Label = dlg.get("_notes")
		print("SHOT_UPDATE visible=%s title=%s bytes=%s bar=%.1f status=%s notes=%s" % [
			str(dlg.get("visible")), title.text, bytes_label.text, bar.value, status.text,
			notes.text if notes.visible else "(hidden)"])
	await RenderingServer.frame_post_draw
	if _shot != "":
		get_viewport().get_texture().get_image().save_png(_shot)
		print("SHOT_UPDATE saved=%s" % _shot)
	get_tree().quit()
