extends Node
## Does an online duel challenge take input while a launcher panel is open?
## Run:  xvfb-run -a godot --path game res://tests/invite_over_panel_probe.tscn -- --panel=settings --size=1152x648
##       --panel=none  is the control.
## The probe boots the REAL launcher (scenes/launcher/launcher.gd), opens the REAL settings panel the way the gear
## button does, shows the REAL challenge toast (Online._show_global_invite_toast), and presses Accept with real
## InputEventMouseButton events through Input.parse_input_event - the same pipeline OS input takes, so _input
## handlers and GUI dispatch see exactly what a player's click produces.
## It measures whether the button received the press, not whether a room join succeeded: the button's real handler
## is disconnected first so a fake room code cannot start a network attempt, and the probe's own handler prints
## ACCEPT_PRESSED.

var _menu: Node
var _panel := "settings"
var _size := Vector2i(1152, 648)
var _accept_fired := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--panel="):
			_panel = arg.trim_prefix("--panel=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)
	# The product puts the launcher in Game._screen, and Game.has_active_root_dialog() reads the panel state through
	# it. Without this the probe's launcher is an orphan child and the service cannot see its open panel - which is
	# what the first after-run showed (toast shown with the panel open, deferral never armed).
	Game._screen = _menu
	_run.call_deferred()


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _press_at(pos: Vector2) -> void:
	var pr := InputEventMouseButton.new()
	pr.button_index = MOUSE_BUTTON_LEFT
	pr.pressed = true
	pr.position = pos
	pr.global_position = pos
	Input.parse_input_event(pr)
	await _frames(2)
	var rl := InputEventMouseButton.new()
	rl.button_index = MOUSE_BUTTON_LEFT
	rl.pressed = false
	rl.position = pos
	rl.global_position = pos
	Input.parse_input_event(rl)
	await _frames(3)


func _toast_visible() -> bool:
	return is_instance_valid(Online._global_invite_panel) and Online._global_invite_panel.visible


func _accept_center() -> Vector2:
	return Online._global_invite_accept_btn.get_global_rect().get_center()


func _run() -> void:
	await get_tree().create_timer(2.5).timeout
	var controls: Variant = _menu.get("_controls")
	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		await _frames(2)
	if controls == null:
		print("PROBE !! no launcher controls - the launcher did not build, nothing below measures anything")
		get_tree().quit(1)
		return
	if _panel == "settings":
		controls._open_panel(true)
		await _frames(3)
	print("PROBE panel=%s panel_open=%s" % [_panel, str(bool(controls.get("panel_open")))])

	var acc: Button = Online._global_invite_accept_btn
	for c in acc.pressed.get_connections():
		acc.pressed.disconnect(c["callable"])
	acc.pressed.connect(func() -> void:
		_accept_fired = true
		print("PROBE ACCEPT_PRESSED")
		Online.hide_global_invite_toast())

	Online._show_global_invite_toast("42", "Probe Tester", "ROOM1", "yugi", "competitive")
	await _frames(4)
	print("PROBE after_invite toast_visible=%s invite_data_empty=%s panel_open=%s" % [
		str(_toast_visible()), str(Online._global_invite_data.is_empty()), str(bool(controls.get("panel_open")))])

	if _toast_visible():
		print("PROBE pressing accept at %s (panel still open)" % str(_accept_center()))
		await _press_at(_accept_center())
		print("PROBE WHILE_PANEL accept_fired=%s toast_visible=%s panel_open=%s" % [
			str(_accept_fired), str(_toast_visible()), str(bool(controls.get("panel_open")))])

	if _panel == "settings":
		print("PROBE waiting 12.5s with the panel open to see whether the challenge survives the countdown")
		await get_tree().create_timer(12.5).timeout
		print("PROBE AFTER_COUNTDOWN toast_visible=%s invite_data_empty=%s decline_label=%s" % [
			str(_toast_visible()), str(Online._global_invite_data.is_empty()), str(Online._global_invite_decline_btn.text)])
		print("PROBE closing the panel the way its Close button does")
		controls._open_panel(false)
		await _frames(6)
		await get_tree().create_timer(0.6).timeout
		await _frames(4)
		print("PROBE AFTER_CLOSE toast_visible=%s panel_open=%s" % [str(_toast_visible()), str(bool(controls.get("panel_open")))])
		if _toast_visible():
			print("PROBE pressing accept at %s (panel closed)" % str(_accept_center()))
			await _press_at(_accept_center())
			print("PROBE AFTER_CLOSE accept_fired=%s toast_visible=%s" % [str(_accept_fired), str(_toast_visible())])
	await _frames(3)
	get_tree().quit(0)
