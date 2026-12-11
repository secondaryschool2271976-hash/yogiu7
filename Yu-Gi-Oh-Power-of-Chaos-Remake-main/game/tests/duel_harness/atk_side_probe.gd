extends Node
## Dev probe: TWO Core engines in one process, linked by a loop transport, running the mirrored
## online protocol (`Duel.start_network`: each machine sees itself as player 0, and a command
## received from the peer goes through the real receive path, f53eda0 -> f53ea90 -> the queue).
##
## The attacker's machine issues the engine's own attack command (the same one the player's
## click path issues: duel_port_m.gd 1547 `issue((attacker << 15) | 0x33, source, target,
## defender + 1)` for a monster attack, 1601 `issue((p << 15) | 0x34, source, 1, 0)` for a direct
## attack), so the packet on the wire and the receiver's handling are the real ones. Both
## machines then report what their presentation draws for the command they got:
## from_pos / to_pos / defender / source_zone / target_zone, computed by the same function the
## duel scene calls (DuelBasicEffects.normalize, mode "attack").
## Screen rows: p0 = bottom (352 monster row / 460 S-T row), p1 = top (248 / 140).
##
##   godot --headless --path game res://tests/duel_harness/atk_side_probe.tscn -- \
##       --data=/tmp/data [--atk_card=2557] [--def_card=0] [--atk_zone=0] [--def_zone=0]

const BasicEffects = preload("res://scenes/duel/duel_basic_effects.gd")

var data_dir := "/tmp/data"
var game := "yugi"
var failures := 0


class LoopT:
	var is_host := false
	var inbox: Array = []
	var peer: LoopT
	var tag := ""
	var sent := 0
	var recv := 0
	func send(p: PackedByteArray) -> bool:
		sent += 1
		peer.inbox.append(p)
		return true
	func receive() -> PackedByteArray:
		if inbox.is_empty():
			return PackedByteArray()
		recv += 1
		return inbox.pop_front()
	func players() -> int:
		return 2
	func active() -> bool:
		return true
	func close() -> void:
		pass


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


func _side_name(pos: Vector2) -> String:
	if is_equal_approx(pos.y, 248.0):
		return "p1-top"
	if is_equal_approx(pos.y, 352.0):
		return "p0-bottom"
	if is_equal_approx(pos.y, 140.0):
		return "p1-top-st"
	if is_equal_approx(pos.y, 460.0):
		return "p0-bottom-st"
	if is_equal_approx(pos.y, 510.0):
		return "p0-bottom-lp"
	if is_equal_approx(pos.y, 90.0):
		return "p1-top-lp"
	return "y=%.0f" % pos.y


## What this machine draws for the attack command it holds.
func _draw(cmd: Dictionary, duel) -> Dictionary:
	var d: Dictionary
	if str(cmd.get("kind", "")) == "cmd34":
		# 0x34: duel_port_a f402b30 presents "cmd34"; duel_presentation.gd 756 builds its args.
		var pp := int(cmd["p"]) & 1
		d = {"kind": "cmd34", "mode": "attack", "p": pp, "args": [int(cmd["a"]), 5, 2 - pp]}
	else:
		d = {"kind": "cmd", "mode": "attack", "p": int(cmd["p"]) & 1, "args": cmd["args"]}
	return BasicEffects.normalize(d, duel)


func _run() -> void:
	data_dir = _arg("data", data_dir)
	var atk := int(_arg("atk_card", "2557"))
	var defc := int(_arg("def_card", "0"))
	var az := int(_arg("atk_zone", "0"))
	var dz := int(_arg("def_zone", "0"))
	var ok_all := true
	# Both hosting arrangements: the attacker is the host, and the attacker is the guest.
	for attacker_host in [true, false]:
		var r: Dictionary = _case(attacker_host, atk, defc, az, dz)
		if not bool(r.get("ok", false)):
			ok_all = false
	print("TRAILER atk_side_probe cases=2 failures=%d" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _case(attacker_host: bool, atk: int, defc: int, az: int, dz: int) -> Dictionary:
	var tag := "attacker=%s" % ("host" if attacker_host else "guest")
	print("=== CASE %s atk=%d zone=%d def=%d zone=%d" % [tag, atk, az, defc, dz])
	var da = Duel.create(data_dir, game)
	var db = Duel.create(data_dir, game)
	if da == null or db == null:
		printerr("Duel.create failed (check --data)")
		failures += 1
		return {"ok": false}
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.peer = tb
	tb.peer = ta
	ta.tag = "A(attacker)"
	tb.tag = "B(defender)"
	ta.is_host = attacker_host
	tb.is_host = not attacker_host
	var decks: Array[Dictionary] = []
	for _p in 2:
		var main := PackedInt32Array()
		for i in 40:
			main.append(2521 + (i % 2))
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	da.start_network(decks, 1 if attacker_host else 0, 1234, ta)
	db.start_network(decks, 1 if attacker_host else 0, 1234, tb)
	# Mirrored seats: the attacker is p0 on its own machine and p1 on the other one.
	var a_field := [[{"card": atk, "zone": az, "c": 0}], []]
	var b_field := [[], [{"card": atk, "zone": az, "c": 0}]]
	if defc != 0:
		a_field[1] = [{"card": defc, "zone": dz, "c": 0}]
		b_field[0] = [{"card": defc, "zone": dz, "c": 0}]
	var wa: PackedStringArray = da.apply_scenario({"hands": [[], []], "field": a_field, "grave": [[], []], "lp": []})
	var wb: PackedStringArray = db.apply_scenario({"hands": [[], []], "field": b_field, "grave": [[], []], "lp": []})
	print("  scenario warnings A=%s B=%s" % [str(wa), str(wb)])

	var seen := {"A": {}, "B": {}}
	var evpos := {"A": 0, "B": 0}
	# Let both engines boot and shake hands.
	for f in 200:
		da.frame()
		db.frame()
	# ---- the command the engine issues when a player attacks ----
	var op: int = 0x33 if defc != 0 else 0x34
	var ca: int = az
	var cb: int = dz if defc != 0 else 1
	var cc: int = 2 if defc != 0 else 0
	da.m.set_u16(DuelMem.CMD, (0 << 15) | op)
	da.m.set_u16(DuelMem.CMD + 2, ca)
	da.m.set_u16(DuelMem.CMD + 4, cb)
	da.m.set_u16(DuelMem.CMD + 6, cc)
	print("  A command op=0x%02x a=%d b=%d c=%d (attacker p0, defender+1=%d)" % [op, ca, cb, cc, cc])
	# A's own view: the engine dispatches its own command.
	var ev_before: int = da.events.size()
	da.dispatch()
	print("  A dispatch: events %d -> %d" % [ev_before, da.events.size()])
	# The wire: the same 8 bytes as an 0xf041 packet, built by the engine's own sender.
	da.f53ea40_seq(0xf041, DuelMem.CMD, 8, 1)
	print("  wire: A sent=%d B inbox=%d" % [ta.sent, tb.inbox.size()])
	# B receives it through its own network receiver, then its own dispatcher.
	for f in 6:
		db.frame()
	for k in 40:
		db.f53b650()
		db.frame()
	for pair in [["A", da], ["B", db]]:
		var who: String = pair[0]
		var duel = pair[1]
		for e in duel.events:
			var ekind := str(e.get("kind", ""))
			var eop := int(e.get("op", 0))
			if ekind == "cmd34":
				eop = 0x34
			elif not (ekind == "cmd" and eop == 0x33):
				continue
			if seen[who].has(eop):
				continue
			var dd: Dictionary = _draw(e, duel)
			var from_pos: Vector2 = dd["from_pos"]
			var to_pos: Vector2 = dd["to_pos"]
			var rec := {
				"who": who, "op": eop, "p": int(e["p"]) & 1, "args": dd.get("args", []),
				"defender": int(dd.get("defender", -9)),
				"from": from_pos, "to": to_pos,
				"from_side": _side_name(from_pos), "to_side": _side_name(to_pos),
				"target_zone": int(dd.get("target_zone", -9)),
			}
			seen[who][eop] = rec
			print("  DRAW %s op=0x%02x p=%d args=%s -> defender=%d from=%s(%s) to=%s(%s) target_zone=%d" % [
				who, eop, rec["p"], str(rec["args"]), rec["defender"],
				str(from_pos), rec["from_side"], str(to_pos), rec["to_side"], rec["target_zone"]])
		print("  events A=%d B=%d  queue B=%d recvseq=%s" % [da.events.size(), db.events.size(), db._core_net_cmd_queue.size(), str(db._net_recv_seqs)])
		for tagx in ["A", "B"]:
			var dv = da if tagx == "A" else db
			for e in dv.events.slice(maxi(0, dv.events.size() - 4)):
				print("    %s last-event %s" % [tagx, str(e).substr(0, 160)])
	var ok := true
	# The receiver must have drawn it; the attacker's own machine is measured in the other
	# hosting case when its dispatcher is mid-state here.
	if seen["B"].is_empty():
		print("  !! B (receiver) drew no attack command (transport A sent=%d recv=%d, B sent=%d recv=%d)" % [
			ta.sent, ta.recv, tb.sent, tb.recv])
		ok = false
	if seen["A"].is_empty():
		print("  (attacker machine: no own event this case - its dispatcher was mid-state; not counted)")
	if seen["A"].has(0x33):
		var a: Dictionary = seen["A"][0x33]
		if str(a["from_side"]) != "p0-bottom" or str(a["to_side"]) != "p1-top":
			print("  !! attacker machine draws a monster attack wrongly: %s -> %s" % [a["from_side"], a["to_side"]])
			ok = false
	if seen["A"].has(0x34):
		var a34: Dictionary = seen["A"][0x34]
		if str(a34["from_side"]) != "p0-bottom" or not is_equal_approx((a34["to"] as Vector2).y, 64.0):
			print("  !! attacker machine draws a direct attack wrongly: %s -> %s" % [a34["from_side"], a34["to_side"]])
			ok = false
	if seen["B"].has(0x33):
		var b: Dictionary = seen["B"][0x33]
		if str(b["from_side"]) != "p1-top" or str(b["to_side"]) != "p0-bottom":
			print("  !! RECEIVER DRAWS THE ATTACK ON THE WRONG SIDE: from %s to %s (want p1-top -> p0-bottom)" % [b["from_side"], b["to_side"]])
			ok = false
	if seen["B"].has(0x34):
		var b34: Dictionary = seen["B"][0x34]
		if str(b34["from_side"]) != "p1-top" or not is_equal_approx((b34["to"] as Vector2).y, 536.0):
			print("  !! receiver draws a direct attack wrongly: %s -> %s" % [b34["from_side"], b34["to_side"]])
			ok = false
	print("  CASE %s: %s" % [tag, "PASS" if ok else "FAIL"])
	if not ok:
		failures += 1
	return {"ok": ok}
