# MEASURED ON release/1.4.1 at 8c304d17, windowed (xvfb-run, no --headless, no --resolution), two arms on the same storage.
# Run 1 with the startup flag cleared: CELL 1 online_centre=(202.0, 31.0) hovered=Button(@Button@714) and press_at_online: presses=1 (hub_mode=login hub_built=true).
# Run 2 on the same storage with the flag set: hub_built=false, hovered=Button, presses=1 - the bar is live with no prompt up.
# The two lines above were CenterContainer and presses=0 before this fix.
extends Node
## Dev tool (not part of any patch): the startup login cell.
## Run 1 on a storage with no saved flag, then run 2 on the same storage.
## Proves: the prompt opens at launch and its backdrop swallows the Online press; dismissing it
## saves the flag to the settings file; the next launch opens with no prompt and Online working
## on the first press.

var _launcher: Node = null
var _presses := [0]
var _dir := "/downloads/ui/startup_cell"

func _shot(name: String) -> void:
	await _frames(4)
	var img: Image = get_tree().root.get_texture().get_image()
	var path: String = "%s/%s.png" % [_dir, name]
	img.save_png(path)
	print("CELL saved %s %dx%d" % [path, img.get_width(), img.get_height()])

func _hovered_at(pos: Vector2) -> String:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev)
	await _frames(2)
	var c: Control = get_viewport().gui_get_hovered_control()
	if c == null:
		return "<none>"
	return "%s(%s)" % [c.get_class(), c.name]

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _saved_flag() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(Paths.settings_path()) != OK:
		return "<no settings file>"
	return str(cfg.get_value("online", "startup_prompt_dismissed", "<absent>"))

func _press_at(pos: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	get_viewport().push_input(down)
	await _frames(2)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	get_viewport().push_input(up)
	await _frames(4)

func _run() -> void:
	var run: String = _arg("run", "1")
	print("CELL %s settings_path=%s" % [run, Paths.settings_path()])
	print("CELL %s boot: LauncherSettings=%s Online=%s logged_in=%s saved_file=%s" % [
		run, str(LauncherSettings.startup_prompt_dismissed),
		str(Online.startup_prompt_dismissed), str(Online.is_logged_in()), _saved_flag()])
	_dir = _arg("dir", "/downloads/ui/startup_cell")
	DirAccess.make_dir_recursive_absolute(_dir)
	get_window().size = Vector2i(800, 1422)
	await _frames(3)
	var scr: Script = load("res://scenes/launcher/launcher_android.gd")
	_launcher = scr.new()
	add_child(_launcher)
	# the launcher waits 0.35s before it decides to open the prompt
	await get_tree().create_timer(1.0).timeout
	await _frames(6)
	var hub: Node = _launcher.get("_online_hub")
	var btn: Button = _launcher.get("_online_button")
	print("CELL %s after_launch: hub_built=%s hub_mode=%s backdrop_visible=%s online_btn_visible=%s" % [
		run, str(hub != null and is_instance_valid(hub)),
		str(hub.get("_mode")) if hub != null else "-",
		str(hub.get("_backdrop").visible) if hub != null and hub.get("_backdrop") != null else "-",
		str(btn.visible) if btn != null else "no button"])
	if btn == null:
		print("CELL %s no Online button; stopping" % run)
		get_tree().quit(0)
		return
	btn.pressed.connect(func() -> void: _presses[0] += 1)
	var centre: Vector2 = btn.get_global_rect().get_center()
	print("CELL %s online_centre=%s hovered=%s" % [run, str(centre), await _hovered_at(centre)])
	await _shot("bar_live_prompt_up")
	await _press_at(centre)
	print("CELL %s press_at_online: presses=%d hub_mode=%s hub_built=%s" % [
		run, _presses[0],
		str(hub.get("_mode")) if hub != null and is_instance_valid(hub) else "-",
		str(hub != null and is_instance_valid(hub))])
	if run == "1":
		await _shot("after_online_press")
		var lang: Button = _launcher.get("_language")
		if lang != null:
			await _press_at(lang.get_global_rect().get_center())
			await _shot("after_language_press")
			print("CELL 1 language_press: hub_mode=%s hub_open=%s" % [
				str(_launcher.get("_online_hub").get("_mode")) if is_instance_valid(_launcher.get("_online_hub")) else "-",
				str(_launcher.get("_online_hub").call("is_open")) if is_instance_valid(_launcher.get("_online_hub")) else "-"])
		if hub != null and is_instance_valid(hub):
			hub.call("close_all")
			await _frames(4)
		print("CELL 1 after_dismiss: Online=%s saved_file=%s" % [
			str(Online.startup_prompt_dismissed), _saved_flag()])
		await _press_at(centre)
		hub = _launcher.get("_online_hub")
		print("CELL 1 press_after_dismiss: presses=%d hub_mode=%s" % [
			_presses[0], str(hub.get("_mode")) if hub != null and is_instance_valid(hub) else "-"])
	print("CELL %s done" % run)
	get_tree().quit(0)
