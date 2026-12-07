extends Node
## A chat message that is not sent must not look delivered.
##
## Lan.send_chat (autoload/lan.gd:580) returns false when the session is not CONNECTED or when the
## last send was less than CHAT_MIN_INTERVAL_MS (2000 ms) ago. The panel is the only thing that
## tells the player, so this cell asserts what the PLAYER SEES after a refused send: the notice is
## on screen and the words are not lost. It drives the real panel and the real send sites - the
## Send button and the Enter key - through real input events.
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_refusal_cell.tscn [--shots=DIR]
## Exit code 1 on any failed check.

const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")

var _fails := 0
var _checks := 0
var _panel: CanvasLayer
var _shots := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.substr(8)
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])

func _notice() -> String:
	var label: Label = _panel.get("_toast_label")
	return label.text if label != null else ""

func _notice_shown() -> bool:
	return _panel.get("_toast") != null and _panel.get("_toast").visible and _notice() != ""

func _box() -> String:
	return str(_panel.get("_edit").text)

func _queued() -> int:
	return int(_panel.get("_pending").size())

## What the conversation panel shows: a refused message must not appear there as delivered.
func _conversation() -> String:
	var list: RichTextLabel = _panel.get("_list")
	return list.get_parsed_text() if list != null else ""

## Fresh panel with the panel open, as a player has it while typing.
func _open_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
		await _frames(3)
	_panel = ChatPanel.new()
	add_child(_panel)
	await _frames(4)
	_panel._toggle()
	await _frames(3)

## The throttle window is open right now, so the next send is refused by CHAT_MIN_INTERVAL_MS.
func _just_sent() -> void:
	Lan.state = Lan.State.CONNECTED
	Lan._chat_last_send_msec = Time.get_ticks_msec()

func _click_send() -> void:
	var button: Button = _panel.get("_edit").get_parent().get_child(1)
	_check("the Send button is where the cell expects it", button is Button and button.text != "",
			"node=%s" % button)
	# The window is not the 800x600 canvas on every box (project.godot overrides the window to
	# 1200x900 and stretches with aspect keep), so the click is placed in window pixels: the same
	# conversion tests/lan_gate_test.gd uses. push_input, not parse_input_event, so the click does
	# not depend on the window having focus.
	var at: Vector2 = get_viewport().get_final_transform() * button.get_global_rect().get_center()
	print("CLICK send_button canvas_rect=%s window_at=%s window=%s" % [button.get_global_rect(), at, get_viewport().get_visible_rect().size])
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		get_viewport().push_input(e)
		await _frames(2)

func _type_enter() -> void:
	var edit: LineEdit = _panel.get("_edit")
	edit.grab_focus()
	await _frames(2)
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.physical_keycode = KEY_ENTER
		e.pressed = pressed
		Input.parse_input_event(e)
		await _frames(2)

func _shot(name: String) -> void:
	if _shots == "":
		return
	await _frames(2)
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_shots.path_join(name))

func _run() -> void:
	await _frames(5)
	DirAccess.make_dir_recursive_absolute(_shots) if _shots != "" else null

	# 1. SEND BUTTON, refused by the 2000 ms interval: the player must see that it did not go.
	await _open_panel()
	_just_sent()
	_panel.get("_edit").text = "first message"
	await _click_send()
	_check("button: a refused send shows a notice", _notice_shown(), "notice=%s" % _notice())
	_check("button: the refused message is not shown as delivered",
			not _conversation().contains("first message"), "conversation=%s" % _conversation())
	await _shot("button_throttled.png")

	# 2. SEND BUTTON, a second time inside the same window: still visible, words not lost.
	_just_sent()
	_panel.get("_edit").text = "second message"
	await _click_send()
	var held := _box().contains("second message") or _queued() > 0
	_check("button: a second refused send inside the window is still visible", _notice_shown(), "notice=%s" % _notice())
	_check("button: the second message is not silently dropped", held,
			"box=%s queued=%d" % [_box(), _queued()])

	# 3. ENTER KEY, refused by the same window: the same notice, or the complaint returns for
	#    anyone who presses Enter instead of the button.
	await _open_panel()
	_just_sent()
	_panel.get("_edit").text = "typed and entered"
	await _type_enter()
	_check("enter: a refused send shows a notice", _notice_shown(), "notice=%s" % _notice())
	_check("enter: the entered message is not silently dropped",
			_box().contains("typed and entered") or _queued() > 0,
			"box=%s queued=%d" % [_box(), _queued()])
	await _shot("enter_throttled.png")

	# 4. NOT CONNECTED, Enter key: the words stay in the box so the player can retry.
	await _open_panel()
	Lan.state = Lan.State.IDLE
	_panel.get("_edit").text = "no session"
	await _type_enter()
	_check("enter, no session: a notice is shown", _notice_shown(), "notice=%s" % _notice())
	_check("enter, no session: the text is still in the box", _box() == "no session", "box=%s" % _box())

	# 5. NOT CONNECTED, Send button: same, so the button and the key agree.
	await _open_panel()
	Lan.state = Lan.State.IDLE
	_panel.get("_edit").text = "no session either"
	await _click_send()
	_check("button, no session: a notice is shown", _notice_shown(), "notice=%s" % _notice())
	_check("button, no session: the text is still in the box", _box() == "no session either", "box=%s" % _box())
	await _shot("button_offline.png")

	# 6. The notice is trilingual at that spot: an English-only string here would be a fresh
	#    defect in a game that speaks three languages.
	var english := _notice()
	for code in ["a", "s"]:
		Assets.lang = code
		await _open_panel()
		Lan.state = Lan.State.IDLE
		_panel.get("_edit").text = "no session"
		await _type_enter()
		_check("notice is translated (%s)" % code, _notice_shown() and _notice() != english and _notice() != "",
				"notice=%s" % _notice())
	Assets.lang = "e"

	Lan.state = Lan.State.IDLE
	print("CHATREFUSAL %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
