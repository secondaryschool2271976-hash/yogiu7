extends Node
## A message that the transport keeps refusing must end in a visible refusal, not in silence.
##
## The panel queues a message when Lan.send_chat refuses it, and _flush_pending retries it every
## frame. When the refusal is the 2000 ms interval the retry succeeds by itself (chat_flush_cell).
## When the transport refuses with the session still open - relay websocket not up, peer gone but
## state not yet CLOSED - the retry used to go on forever: the "Queued" toast faded after 4 s and
## the player was left with nothing on screen and no message sent. The panel now stops after
## PENDING_GIVE_UP_MS, puts the words back in the box and shows the same notice as the
## not-connected branch.
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_retry_cell.tscn
## Exit code 1 on any failed check.

const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")
const TEXT := "the words that must not vanish"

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

func _wait_ms(ms: int) -> void:
	var deadline := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < deadline:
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
	return _panel.get("_toast").visible and _notice() != ""

func _box() -> String:
	return str(_panel.get("_edit").text)

func _pending() -> int:
	return int(_panel.get("_pending").size())

func _conversation() -> String:
	var list: RichTextLabel = _panel.get("_list")
	return list.get_parsed_text() if list != null else ""

## The session looks open and the interval is over, but the transport refuses every packet
## (lan.gd:550, no remote peer) - the shape of a relay that is not up yet.
func _transport_refusing() -> void:
	Lan.state = Lan.State.CONNECTED
	Lan._remote_peer = 0
	Lan._peer = null
	Lan._chat_last_send_msec = Time.get_ticks_msec() - 3000

func _run() -> void:
	await _frames(5)
	_panel = ChatPanel.new()
	add_child(_panel)
	await _frames(4)
	_panel._toggle()
	await _frames(2)

	_transport_refusing()
	_panel.get("_edit").text = TEXT
	_panel._send()
	await _frames(4)
	_check("the refused message is queued and the player is told", _pending() == 1 and _notice_shown(),
			"pending=%d notice=%s" % [_pending(), _notice()])
	_check("send_chat really was refused with the session open", Lan.send_chat(TEXT) == false,
			"state=%d" % Lan.state)

	# It keeps trying: three seconds in, the message is still queued and not dropped.
	await _wait_ms(3000)
	_check("it is still retrying three seconds in", _pending() == 1, "pending=%d" % _pending())
	_check("the words are not in the conversation, because they never left",
			not _conversation().contains(TEXT), "conversation=%s" % _conversation().replace("\n", " | "))

	# By now the give-up must have happened, and the player must be able to see it.
	await _wait_ms(5500)
	_check("the retry stops instead of going on forever", _pending() == 0, "pending=%d" % _pending())
	_check("the words are back in the box", _box() == TEXT, "box=%s" % _box())
	_check("the player is told it was not sent", _notice_shown() and _notice().contains("Not sent"),
			"notice=%s shown=%s" % [_notice(), str(_notice_shown())])
	_check("the notice names the way out", _notice().contains("Tap send again"), "notice=%s" % _notice())
	_check("the failed message is not shown as delivered", not _conversation().contains(TEXT),
			"conversation=%s" % _conversation().replace("\n", " | "))
	_check("the toast is on screen at the end, not faded away", _panel.get("_toast").visible, "")
	if _shots != "":
		await _frames(2)
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(_shots.path_join("retry_given_up.png"))

	# Nothing is left behind: a fresh queue starts a fresh clock.
	_check("the queue clock is cleared", _panel.get("_pending_since_msec") != null and int(_panel.get("_pending_since_msec")) == 0,
			"since=%s" % str(_panel.get("_pending_since_msec")))

	Lan.state = Lan.State.IDLE
	print("CHATRETRY %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
