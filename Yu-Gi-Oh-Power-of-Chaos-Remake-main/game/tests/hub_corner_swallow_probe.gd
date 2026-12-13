extends Node
## The chat composer's "إرسال" button sits in the launcher's bottom-right corner, where the launcher's
## Google Drive circle and exit circle live. launcher_controls._input runs before the hub layer's
## controls, so a tap on the part of the button under a circle is taken by the launcher.
##
## Measured, not assumed: taps through the phone's touch path at the button's lower-left corner (the
## point inside the Drive circle), with the hub open and again with it closed.
##
##   godot --path . --resolution 540x960 res://tests/hub_corner_swallow_probe.tscn -- --physical=540x960

var _physical := Vector2i(540, 960)
var _menu: Node = null
var _hub: Node = null
var _controls: Node = null
var _send_fired := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--physical="):
			var p: PackedStringArray = arg.trim_prefix("--physical=").split("x")
			_physical = Vector2i(int(p[0]), int(p[1]))
	Assets.lang = "a"
	Online.startup_prompt_dismissed = true
	get_tree().root.content_scale_size = Vector2i(800, 600)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	DisplayServer.window_set_size(_physical)
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap_logical(point: Vector2) -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var scale: float = float(DisplayServer.window_get_size().x) / maxf(vp.x, 1.0)
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = point * scale
	Input.parse_input_event(down)
	await _frames(3)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = point * scale
	Input.parse_input_event(up)
	await _frames(10)


func _cloud_open() -> bool:
	var dlg: Variant = _controls.get("_cloud_dialog")
	return dlg != null and is_instance_valid(dlg) and dlg.visible


func _run() -> void:
	await _frames(40)
	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		await _frames(2)
	Online.token = "probe-fake-session"
	Online.player_id = "000000000"
	Online.display_name = "PROBE"
	_hub = _menu.get("_online_hub")
	_controls = _menu.get("_controls")
	_hub.call("open_hub", "chat")
	await _frames(14)

	var send: Button = _hub.get("_global_chat_send_btn")
	var rect: Rect2 = send.get_global_rect()
	var corner := Vector2(rect.position.x + 1.0, rect.position.y + rect.size.y - 1.0)
	send.pressed.connect(func() -> void: _send_fired += 1)
	print("GEOMETRY send_rect=%s corner=%s cloud_center=%s exit_center=%s" % [
		str(rect), str(corner), str(_controls._cloud_center()), str(_controls._exit_center())])
	print("GATE hub_open=%s corner_hit=[%s] exit_hit=[%s] cloud_dialog_open=%s" % [
		str(_controls.get("hub_open")), str(_controls._hit(corner)),
		str(_controls._hit(_controls._exit_center())), str(_cloud_open())])

	_send_fired = 0
	await _tap_logical(corner)
	print("HUB_OPEN corner_tap: send_fired=%d cloud_dialog_open=%s" % [_send_fired, str(_cloud_open())])
	if _cloud_open():
		var dlg: Variant = _controls.get("_cloud_dialog")
		dlg.hide()
		await _frames(2)

	# Control arm: the same point with the hub closed, where the launcher's bar is the only thing there.
	_hub.call("close_all")
	await _frames(6)
	_send_fired = 0
	print("HUB_CLOSED corner_hit=[%s] cloud_dialog_open=%s" % [str(_controls._hit(corner)), str(_cloud_open())])
	await _tap_logical(corner)
	print("HUB_CLOSED corner_tap: send_fired=%d cloud_dialog_open=%s" % [_send_fired, str(_cloud_open())])
	get_tree().quit(0)
