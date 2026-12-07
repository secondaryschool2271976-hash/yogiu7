extends Node
## The quick-chat buttons (Good luck, Good game, Nice move, Thanks, Wait, Sorry) must end in the
## same visible state as a typed message, never in a silent drop.
##
## They go through _send_quick (duel_chat_panel.gd:299), which queues into the same _pending as a
## typed message, so the retry cap covers them. This cell drives the real chip buttons with real
## clicks: on a real session the opponent receives the preset; with the transport refusing, the
## message ends as a visible "Not sent" with the words in the box; with no session, the player is
## told at once and nothing is left pending.
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_quick_cell.tscn [--shots=DIR]
## Exit code 1 on any failed check.

const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")
const LanScript := preload("res://autoload/lan.gd")

var _fails := 0
var _checks := 0
var _panel: CanvasLayer
var _peer: Node
var _received: Array[String] = []
var _shots := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.substr(8)
	_run.call_deferred()

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])

func _pump(frames: int) -> void:
	for i in frames:
		Lan._poll()
		if _peer != null:
			_peer._poll()
		await get_tree().process_frame

func _wait_ms(ms: int) -> void:
	var deadline := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame

func _notice() -> String:
	var label: Label = _panel.get("_toast_label")
	return label.text if label != null else ""

func _notice_shown() -> bool:
	return _panel.get("_toast").visible and _notice() != ""

func _box() -> String:
	return str(_panel.get("_edit").text)

func _pending() -> int:
	return int(_panel.get("_pending").size())

func _conversation() -> String:
	var list: RichTextLabel = _panel.get("_list")
	return list.get_parsed_text() if list != null else ""

## The chip with this label, found the way the player finds it: it is on screen.
func _chip(label: String) -> Button:
	var stack: Array[Node] = [_panel]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Button and (node as Button).text == label:
			return node
		for child in node.get_children():
			stack.append(child)
	return null

func _click(button: Button) -> void:
	# Window pixels, not canvas: the window is 1200x900 by default and the canvas is stretched to
	# 800x600, so a raw rect centre misses the button on any box that is not forced to 800x600.
	var at: Vector2 = get_viewport().get_final_transform() * button.get_global_rect().get_center()
	print("CLICK chip=%s canvas_rect=%s window_at=%s window=%s" % [button.text, button.get_global_rect(), at, get_viewport().get_visible_rect().size])
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		get_viewport().push_input(e)
		await _frames(2)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _open_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
		await _frames(3)
	_panel = ChatPanel.new()
	add_child(_panel)
	await _frames(4)
	_panel._toggle()
	await _frames(3)

func _transport_refusing() -> void:
	Lan.state = Lan.State.CONNECTED
	Lan._remote_peer = 0
	Lan._peer = null
	Lan._chat_last_send_msec = Time.get_ticks_msec() - 3000

func _run() -> void:
	await _frames(5)

	# A. Real session: a chip reaches the opponent.
	var err := Lan.host("host", "yugi")
	_peer = LanScript.new()
	add_child(_peer)
	_peer.local_name = "guest"
	_peer.game = "yugi"
	_peer.join("127.0.0.1", Lan.game_port)
	_peer.chat_received.connect(func(_s: String, text: String) -> void: _received.append(text))
	var deadline := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < deadline and (Lan.state != Lan.State.CONNECTED or _peer.state != _peer.State.CONNECTED):
		await _pump(1)
	_check("both ends are CONNECTED", Lan.state == Lan.State.CONNECTED and _peer.state == _peer.State.CONNECTED,
			"host=%d guest=%d err=%d" % [Lan.state, _peer.state, err])
	await _open_panel()
	var thanks := _chip("Thanks")
	_check("the chip is on screen", thanks != null, "chip=%s" % thanks)
	await _click(thanks)
	await _pump(6)
	_check("a chip reaches the opponent", "Thanks" in _received, "received=%s" % [_received])

	# B. Session open, transport refusing: the chip ends in the visible refusal, words in the box.
	await _open_panel()
	_transport_refusing()
	await _click(_chip("Good luck"))
	await _frames(4)
	_check("a refused chip is queued and the player is told", _pending() == 1 and _notice_shown(),
			"pending=%d notice=%s" % [_pending(), _notice()])
	await _wait_ms(3000)
	_check("the chip is still retrying three seconds in", _pending() == 1, "pending=%d" % _pending())
	await _wait_ms(5500)
	_check("the chip retry stops instead of going on forever", _pending() == 0, "pending=%d" % _pending())
	_check("the chip words are back in the box", _box() == "Good luck", "box=%s" % _box())
	_check("the player is told the chip was not sent", _notice_shown() and _notice().contains("Not sent"),
			"notice=%s" % _notice())
	_check("the refused chip is not shown as delivered", not _conversation().contains("Good luck"),
			"conversation=%s" % _conversation().replace("\n", " | "))
	if _shots != "":
		await _frames(2)
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(_shots.path_join("quick_given_up.png"))

	# C. No session: told at once, nothing left pending, nothing invented in the box.
	await _open_panel()
	Lan.state = Lan.State.IDLE
	await _click(_chip("Sorry"))
	await _frames(4)
	_check("with no session a chip shows a notice at once", _notice_shown() and _notice().contains("Not sent"),
			"notice=%s" % _notice())
	_check("with no session nothing is left pending", _pending() == 0, "pending=%d" % _pending())
	_check("with no session the box is not filled with the chip text", _box() == "", "box=%s" % _box())
	_check("with no session the chip is not shown as delivered", not _conversation().contains("Sorry"),
			"conversation=%s" % _conversation().replace("\n", " | "))

	Lan.close()
	await _pump(3)
	print("CHATQUICK %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
