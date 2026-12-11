extends Node
## 0xf0c4 request packet: the optional "cancelable" trailer. No game data needed:
##   godot --headless --path game res://tests/net_req_cancel_flag_test.tscn (needs the autoloads, so a scene)
## Checks (1) not cancelable = byte-identical to the old format, (2) cancelable appends exactly one 0x01 byte after the options,
## (3) the NEW receiver reads the flag, (4) the NEW receiver reads an OLD packet (no trailer) as not cancelable,
## (5) an OLD receiver (reference copy of the pre-trailer parser below) reads the NEW cancelable packet exactly as it read before.
var failures := 0
var sent: Array = []

class FakeNet extends RefCounted:
	var sent: Array = []
	func send(pk) -> bool:
		sent.append(pk)
		return true

class FakeDuel extends RefCounted:
	var m = null
	var net = FakeNet.new()

func _check(name: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print("%s %s" % ["ok  " if ok else "FAIL", name])

## The parser of the build WITHOUT the trailer (copy of net_req_receive at base 97959c2).
func _old_parse(packet: PackedByteArray) -> Dictionary:
	var mode_i: int = packet.decode_u8(4)
	var n: int = packet.decode_u8(5)
	var tl: int = packet.decode_u16(6)
	var at: int = 8
	var text: String = packet.slice(at, at + tl).get_string_from_utf8()
	at += tl
	var opts: Array = []
	for k in n:
		if at + 2 > packet.size():
			break
		var ol: int = packet.decode_u16(at)
		at += 2
		opts.append(packet.slice(at, at + ol).get_string_from_utf8())
		at += ol
	return {"mode_i": mode_i, "text": text, "opts": opts}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var d := FakeDuel.new()
	var extra := {"declare_mode": "list", "declare_options": ["A (opponent's)", "Face-down Spell/Trap 1"]}
	CustomDuelOps.net_send_request(d, 7, "Choose the target", extra)
	var plain: PackedByteArray = d.net.sent[0]
	extra["declare_cancel"] = true
	CustomDuelOps.net_send_request(d, 7, "Choose the target", extra)
	var canc: PackedByteArray = d.net.sent[1]
	_check("not cancelable: no trailer (same bytes as old format)", canc.size() == plain.size() + 1 and canc.slice(0, plain.size()) == plain and canc[canc.size() - 1] == 1)
	# New receiver
	CustomDuelOps.net_req_receive(d, plain)
	CustomDuelOps.net_req_receive(d, canc)
	var q: Array = CustomDuelOps.state(d)["net_req_in"]
	_check("new receiver: plain packet -> cancel false", q[0]["cancel"] == false)
	_check("new receiver: trailer packet -> cancel true", q[1]["cancel"] == true)
	# Old sender packet = the plain one: identical to what the base build emitted (header 8 + text + 2 options).
	var expect_len := 8 + "Choose the target".to_utf8_buffer().size() + 2 + "A (opponent's)".to_utf8_buffer().size() + 2 + "Face-down Spell/Trap 1".to_utf8_buffer().size()
	_check("plain packet length is the old format length", plain.size() == expect_len)
	# Old receiver reads both packets identically
	var o1 := _old_parse(plain)
	var o2 := _old_parse(canc)
	_check("old receiver reads the cancelable packet exactly like the plain one", str(o1) == str(o2) and o2["opts"].size() == 2 and o2["mode_i"] == 3)
	# Non-list modes never carry the trailer
	CustomDuelOps.net_send_request(d, 8, "Pick a name", {"declare_mode": "name", "declare_cancel": true})
	_check("name mode ignores declare_cancel", d.net.sent[2].size() == 8 + "Pick a name".to_utf8_buffer().size())
	print("net_req_cancel_flag_test: ", "OK" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)
