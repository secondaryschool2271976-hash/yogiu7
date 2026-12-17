extends Node
## A queued chat message must leave for the opponent by itself.
##
## duel_chat_panel._send queues the text when Lan.send_chat refuses it for the 2000 ms interval
## (duel_chat_panel.gd:329) and shows "Queued: <text>". _flush_pending (duel_chat_panel.gd:364),
## called from _process every frame, is what puts it on the wire once the window opens. This cell
## measures that end to end on a real transport: the real panel on a real Lan session, with a
## second Lan instance as the opponent, and no third send after the queued one.
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_flush_cell.tscn
## Exit code 1 on any failed check.

const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")
const LanScript := preload("res://autoload/lan.gd")
const WINDOW_MS := 2000

var _fails := 0
var _checks := 0
var _panel: CanvasLayer
var _peer: Node
var _received: Array[String] = []

func _ready() -> void:
	_run.call_deferred()

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])

## Both ends of the session advance: the duel scene pumps Lan._poll() once a frame, this does the same.
func _pump(frames: int) -> void:
	for i in frames:
		Lan._poll()
		if _peer != null:
			_peer._poll()
		await get_tree().process_frame

func _pump_ms(ms: int) -> void:
	var deadline := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < deadline:
		await _pump(1)

func _notice() -> String:
	var label: Label = _panel.get("_toast_label")
	return label.text if label != null else ""

func _conversation() -> String:
	var list: RichTextLabel = _panel.get("_list")
	return list.get_parsed_text() if list != null else ""

func _run() -> void:
	await _pump(5)

	# Real session: the singleton hosts, a second Lan instance joins it over 127.0.0.1.
	var err := Lan.host("host", "yugi")
	_check("the host session starts", err == OK, "err=%d" % err)
	_peer = LanScript.new()
	add_child(_peer)
	_peer.local_name = "guest"
	_peer.game = "yugi"
	var jerr: int = _peer.join("127.0.0.1", Lan.game_port)
	_check("the opponent joins", jerr == OK, "err=%d port=%d" % [jerr, Lan.game_port])
	_peer.chat_received.connect(func(sender: String, text: String) -> void:
		_received.append(text)
		print("FLUSH peer_received=%s from=%s" % [text, sender]))

	var deadline := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < deadline and (Lan.state != Lan.State.CONNECTED or _peer.state != _peer.State.CONNECTED):
		await _pump(1)
	_check("both ends are CONNECTED", Lan.state == Lan.State.CONNECTED and _peer.state == _peer.State.CONNECTED,
			"host=%d guest=%d" % [Lan.state, _peer.state])

	_panel = ChatPanel.new()
	add_child(_panel)
	await _pump(4)
	_panel._toggle()
	await _pump(2)

	# First message: accepted, goes out at once.
	_panel.get("_edit").text = "first"
	_panel._send()
	await _pump(4)
	_check("the first message reaches the opponent", "first" in _received, "received=%s" % [_received])

	# Second message inside the 2000 ms window: refused by the throttle, queued, and the player is told.
	_panel.get("_edit").text = "second"
	_panel._send()
	await _pump(3)
	_check("the second message is queued, not sent", _panel.get("_pending").size() == 1,
			"pending=%d notice=%s" % [_panel.get("_pending").size(), _notice()])
	_check("the player is told it is queued", _notice().contains("second"), "notice=%s" % _notice())
	_check("the queued message has not reached the opponent yet", not ("second" in _received), "received=%s" % [_received])

	# Nothing else is typed or sent: the queue must drain on its own once the window opens.
	await _pump_ms(WINDOW_MS + 900)
	_check("the queued message leaves by itself, with no third send", "second" in _received, "received=%s" % [_received])
	_check("the queue is empty after the flush", _panel.get("_pending").size() == 0,
			"pending=%d" % _panel.get("_pending").size())
	await _pump(2)
	_check("the flushed message shows in the conversation", _conversation().contains("second"),
			"conversation=%s" % _conversation().replace("\n", " | "))

	# Order is kept: a third message after the window still arrives (the flush itself consumed the
	# window, so this one waits for the next one).
	await _pump_ms(WINDOW_MS + 300)
	_panel.get("_edit").text = "third"
	_panel._send()
	await _pump(6)
	_check("a later message still reaches the opponent", "third" in _received, "received=%s" % [_received])
	# BOTH INDICES ARE ASSERTED PRESENT BEFORE THE ORDER IS COMPARED (2026-12-17). find() answers -1 for a
	# missing entry, and -1 is less than every real index, so the bare comparison reads TRUE when "second"
	# never reached the peer and "third" did. The check above (:98) already charges a missing "second", so
	# this was latent rather than a live false green - but the check should stand on its own facts, not on
	# a sibling having run first. Same shape as the 6c check in online_deck_cell (81eb204e).
	var _i_second: int = _received.find("second")
	var _i_third: int = _received.find("third")
	_check("both messages arrived in order",
			_i_second >= 0 and _i_third >= 0 and _i_second < _i_third,
			"received=%s (second@%d third@%d)" % [_received, _i_second, _i_third])

	Lan.close()
	await _pump(3)
	print("CHATFLUSH %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
