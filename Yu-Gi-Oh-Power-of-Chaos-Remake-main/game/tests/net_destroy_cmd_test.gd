extends Node
## 0xf0c4 "resolve your destroyed card" command: the wire shape, and what a CURRENT client does with it.
##   godot --headless --path game res://tests/net_destroy_cmd_test.tscn (needs the autoloads, so a scene)
## Checks
##  (1) the command is byte-identical to an old-format request for the same text, with the command trailer appended;
##  (2) an OLD receiver (reference copy of the pre-command parser below) reads the command packet as a plain, not
##      cancelable request with the same text and no options: it stops after the text and ignores the trailer;
##  (3) the NEW receiver reads owner, card id, by_battle and zone out of the trailer;
##  (4) a plain old request carries no command (nothing is invented);
##  (5) a cancelable list request carries no command (the 0x01 cancel byte is not mistaken for the 0xC4 marker);
##  (6) an unknown zone travels as 0xff;
##  (7) a truncated trailer carries no command instead of reading past the end.
## NOT covered here: the dedupe (owner + card + zone + turn) runs inside _net_run_destroy_cmd, which needs a live
## engine (turn_number reads duel.m); it is exercised by the two harness cells, not by this scene.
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

## The parser of the build BEFORE the command (copy of net_req_receive's body at a421a69, which stops after the
## options and the optional cancel byte). This is the "current client" the change has to keep working.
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
	var cancelable: bool = mode_i == 3 and at < packet.size() and packet.decode_u8(at) == 1
	return {"mode_i": mode_i, "text": text, "opts": opts, "cancel": cancelable, "stopped_at": at}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var d := FakeDuel.new()
	var txt: String = CustomDuelOps.effect_prompt(d, 2870)
	var tl: int = txt.to_utf8_buffer().size()
	CustomDuelOps.net_send_destroy_resolve(d, 1, 2870, true, 0)
	var cmd_pk: PackedByteArray = d.net.sent[0]
	CustomDuelOps.net_send_request(d, 0, txt, {})
	var plain_pk: PackedByteArray = d.net.sent[1]
	var trailer := 7
	_check("kind is the request kind 0xf0c4", cmd_pk.decode_u16(0) == CustomDuelOps.NET_REQUEST_KIND)
	_check("length = old request for the same text + 7 trailer bytes", cmd_pk.size() == plain_pk.size() + trailer)
	_check("the old request is a byte-identical prefix", cmd_pk.slice(0, plain_pk.size()) == plain_pk)
	# (2) what a current client does with it
	var old := _old_parse(cmd_pk)
	var old_plain := _old_parse(plain_pk)
	_check("old receiver: same text as the plain request", old["text"] == old_plain["text"] and old["text"] == txt)
	_check("old receiver: mode 0, no options, not cancelable", int(old["mode_i"]) == 0 and (old["opts"] as Array).is_empty() and bool(old["cancel"]) == false)
	_check("old receiver: stops after the text, so the trailer is never read", int(old["stopped_at"]) == 8 + tl)
	_check("old receiver reads command and plain identically", str(old) == str(old_plain))
	# (3) the new receiver
	CustomDuelOps.net_req_receive(d, cmd_pk)
	var q: Array = CustomDuelOps.state(d)["net_req_in"]
	var c: Dictionary = q[0]["cmd"]
	_check("new receiver: command parsed", not c.is_empty())
	_check("new receiver: owner=1 (sender frame), card=2870, by_battle=true, zone=0",
			int(c.get("owner", -1)) == 1 and int(c.get("cid", 0)) == 2870 and bool(c.get("by_battle", false)) == true and int(c.get("z", -1)) == 0)
	_check("new receiver: no answer is registered for it (no seq, empty mode)",
			int(q[0]["seq"]) == 0 and str(q[0]["mode"]) == "" and bool(q[0]["cancel"]) == false)
	# (4) a plain request invents nothing
	CustomDuelOps.net_req_receive(d, plain_pk)
	_check("plain old request: no command", (CustomDuelOps.state(d)["net_req_in"][1]["cmd"] as Dictionary).is_empty())
	# (5) a cancelable list request is not a command
	CustomDuelOps.net_send_request(d, 9, "Pick one", {"declare_mode": "list", "declare_options": ["A", "B"], "declare_cancel": true})
	CustomDuelOps.net_req_receive(d, d.net.sent[2])
	var q2: Array = CustomDuelOps.state(d)["net_req_in"]
	_check("cancelable list request: cancel true and no command", bool(q2[2]["cancel"]) == true and (q2[2]["cmd"] as Dictionary).is_empty())
	# (6) unknown zone
	CustomDuelOps.net_send_destroy_resolve(d, 0, 2903, false, -1)
	CustomDuelOps.net_req_receive(d, d.net.sent[3])
	var c6: Dictionary = CustomDuelOps.state(d)["net_req_in"][3]["cmd"]
	_check("unknown zone travels as 0xff, by_battle false", int(c6.get("z", -1)) == 255 and bool(c6.get("by_battle", true)) == false and int(c6.get("owner", -1)) == 0)
	# (7) truncated trailer
	var cut: PackedByteArray = cmd_pk.slice(0, cmd_pk.size() - 4)
	CustomDuelOps.net_req_receive(d, cut)
	_check("truncated trailer: no command, no read past the end", (CustomDuelOps.state(d)["net_req_in"][4]["cmd"] as Dictionary).is_empty())
	print("net_destroy_cmd_test: ", "OK" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)
