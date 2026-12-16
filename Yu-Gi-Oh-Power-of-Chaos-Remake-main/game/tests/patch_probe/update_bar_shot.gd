extends Node
## Instrumento del aviso de parche: arranca el juego real (boot.tscn, la misma escena que el APK)
## y fotografia el aviso mientras el parche baja, con una linea de log por evento de progreso.
##
##   xvfb-run -a godot --path game --resolution 1280x720 \
##     res://tests/patch_probe/update_bar_shot.tscn -- \
##     --patch-platform=android --patch-dir=/tmp/rig/real --shots=/tmp/shots
##
## Lo que imprime es lo que la PANTALLA dice (los textos del propio dialogo), no lo que el fetch
## cree: un evento de progreso y una barra que se mueve son dos hechos distintos.

var _dir := "/tmp/shots"
var _shots := 0
var _next_at := 10
var _busy := false
var _events := 0
var _press_at := -1.0
var _quit_after := 0.0
var _panel_at := -1.0
var _panel_done := false
var _pressed := false


func _ready() -> void:
	_dir = _arg("--shots=", _dir)
	_press_at = float(_arg("--press=", "-1"))
	_quit_after = float(_arg("--quit-after=", "0"))
	_panel_at = float(_arg("--panel=", "-1"))
	var want_lang := _arg("--lang=", "")
	if want_lang != "":
		Assets.set_language(want_lang)
		print("PROBE lang=%s" % Assets.lang)
	DirAccess.make_dir_recursive_absolute(_dir)
	PatchFetch.offered.connect(_on_offered)
	PatchFetch.progress.connect(_on_progress)
	PatchFetch.finished.connect(_on_finished)
	add_child(load("res://scenes/boot/boot.tscn").instantiate())
	if _quit_after > 0.0:
		await get_tree().create_timer(_quit_after).timeout
		_shots += 1
		await _shot("late")
		get_tree().quit(0)
		return
	await get_tree().process_frame
	await get_tree().process_frame
	print("PROBE start state=%s feed_state=%s dialogs=%s" % [PatchFetch.state, UpdateFeed.state, _dialogs()])
	_shot("00_start")


func _arg(prefix: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.substr(prefix.length())
	return fallback


## El pie del launcher, el que recibe la pulsacion del jugador.
func _footer() -> Node:
	for node in get_tree().root.find_children("*", "Control", true, false):
		var script: Script = node.get_script()
		if script != null and str(script.resource_path).ends_with("release_footer.gd"):
			return node
	return null


## Abre el panel de estado como lo abre una pulsacion del jugador y fotografia lo que dice.
func _open_panel() -> void:
	await get_tree().process_frame
	var foot := _footer()
	print("PROBE panel footer=%s" % str(foot != null))
	if foot != null:
		foot.call("_on_status_pressed")
	await get_tree().create_timer(1.5).timeout
	await _shot("panel")
	var panel: Variant = foot.get("_status_panel") if foot != null else null
	if panel != null:
		print("PROBE panel title=%s" % panel.title)
		for node in panel.find_children("*", "Label", true, false):
			print("PROBE panel line=%s" % node.text)
		print("PROBE panel button=%s" % panel.get_ok_button().text)
	get_tree().quit(0)


func _process(_delta: float) -> void:
	if _panel_at >= 0.0 and not _panel_done and Time.get_ticks_msec() / 1000.0 >= _panel_at:
		_panel_done = true
		_open_panel()
		return
	if _pressed or _press_at < 0.0:
		return
	if Time.get_ticks_msec() / 1000.0 < _press_at:
		return
	_pressed = true
	var foot := _footer()
	print("PROBE press footer=%s state=%s" % [str(foot != null), PatchFetch.state])
	if foot != null:
		foot.call("open_update")
	_shot("after_press")


func _dialog() -> Control:
	return PatchBoot.get("_dialog") as Control


func _label_text(control: Control, field: String) -> String:
	if control == null:
		return "<none>"
	var node: Variant = control.get(field)
	if node is Label:
		return (node as Label).text
	if node is Button:
		return (node as Button).text
	return "<none>"


## Todos los dialogos visibles del arbol: el aviso del APK es un ConfirmationDialog, y el del
## parche es un Control. Se listan por titulo para poder decir cual de los dos esta en pantalla.
func _dialogs() -> String:
	var out: PackedStringArray = []
	for node in get_tree().root.find_children("*", "Window", true, false):
		var w := node as Window
		if w != null and w.visible:
			out.append("%s(%s)" % [w.get_class(), w.title])
	for node in get_tree().root.find_children("*", "ConfirmationDialog", true, false):
		var w := node as Window
		if w != null and w.visible:
			out.append("CONFIRM(%s)" % w.title)
	return ",".join(out) if not out.is_empty() else "-"


func _state_line(tag: String) -> void:
	var d := _dialog()
	var shown := d != null and d.visible
	var bar: ProgressBar = d.get("_bar") if d != null else null
	print("PROBE %s visible=%s feed=%s bar=%s title=%s bytes=%s status=%s button=%s dialogs=%s" % [
		tag, str(shown), UpdateFeed.state,
		("%.1f" % bar.value) if bar != null else "<none>",
		_label_text(d, "_title"), _label_text(d, "_bytes"), _label_text(d, "_status"),
		_label_text(d, "_skip"), _dialogs()])


func _shot(tag: String) -> void:
	if _busy:
		return
	_busy = true
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_dir, tag]
	img.save_png(path)
	_state_line("shot " + tag)
	_busy = false


func _on_offered(total: int) -> void:
	print("PROBE offered total=%d" % total)
	_state_line("offered")


func _on_progress(done: int, total: int) -> void:
	_events += 1
	var pct := int(100.0 * float(done) / float(total)) if total > 0 else 0
	print("PROBE progress n=%d done=%d total=%d pct=%d dialogs=%s" % [_events, done, total, pct, _dialogs()])
	if pct >= _next_at and _shots < 6:
		_next_at = pct + 20
		_shots += 1
		_shot("bar_%02d" % pct)


func _on_finished(ok: bool, reason: String) -> void:
	print("PROBE finished ok=%s reason=%s events=%d" % [str(ok), reason, _events])
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_shots += 1
	await _shot("final_%s" % ("ok" if ok else "fail"))
	await get_tree().create_timer(1.5).timeout
	_state_line("end")
	get_tree().quit(0)
