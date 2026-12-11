extends Node
## The chain re-fire, ONLINE: the rival's response link arrives as a real 0xf072 packet on the wire
## and the turn machine adds it through the net branch of the chain add. Per link it prints both
## chain counters, both dialog states, both engines' frame() answers, and the packets each way -
## because an online stall will not look like the offline one.
## RUN: godot --headless --path game res://tests/duel_harness/zz_chain_nine_net_probe.tscn -- --data=/tmp/data

var _fno := 0

class Wire extends RefCounted:
	var is_host := false
	var inbox: Array = []
	var peer: Wire = null
	var sent := 0
	func send(pkt: PackedByteArray) -> bool:
		sent += 1
		peer.inbox.append(pkt)
		return true
	func receive() -> PackedByteArray:
		if inbox.is_empty():
			return PackedByteArray()
		return inbox.pop_front()
	func players() -> int:
		return 2
	func active() -> bool:
		return true
	func close() -> void:
		pass

var a_duel = null
var b_duel = null
var _wa: Wire = null
var _wb: Wire = null

func _pump(n: int) -> void:
	for i in n:
		_fno += 1
		a_duel.frame()
		b_duel.frame()

func _ready() -> void:
	var datap := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="): datap = str(a).substr(7)
	if datap == "":
		print("== NINE NET PROBE REFUSED: no --data=")
		get_tree().quit(2)
		return
	a_duel = Duel.create(datap, "yugi")
	b_duel = Duel.create(datap, "yugi")
	_wa = Wire.new()
	_wb = Wire.new()
	_wa.is_host = true
	_wa.peer = _wb
	_wb.peer = _wa
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		for i in 44:
			main.append(2521)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	a_duel.start_network(decks, 0, 1234, _wa)
	b_duel.start_network(decks, 0, 1234, _wb)
	_pump(200)
	var ma = a_duel.m
	var mb = b_duel.m
	print("== NINE NET PROBE | boot: A chain=%d B chain=%d | A exec=%d B exec=%d | wire A=%d B=%d | net_flag A=%02x B=%02x" % [
			ma.u16(0xa15fc0), mb.u16(0xa15fc0), a_duel.executed, b_duel.executed, _wa.sent, _wb.sent,
			ma.u8(0xa16181), mb.u8(0xa16181)])

	var idx := 1435
	var code: int = (0 << 31) | (11 << 16) | (idx & 0xffff)
	for i in 18:
		var a_before: int = ma.u16(0xa15fc0)
		var b_before: int = mb.u16(0xa15fc0)
		var a_exec0: int = a_duel.executed
		var b_exec0: int = b_duel.executed
		var sa0: int = _wa.sent
		var sb0: int = _wb.sent
		# B, the rival, sends its response link exactly as the engine does: fields in its packet buffer,
		# then the 0xf072 send. A receives it, dispatches, and the net branch adds the link.
		mb.set_u16(0xa15742, 1)
		mb.set_u16(0xa15744, code & 0xffff)
		mb.set_u16(0xa15746, (code >> 16) & 0xffff)
		mb.set_u16(0xa15748, 0)
		mb.set_u16(0xa1574a, 0)
		b_duel.f53ea40(0xf072, 0xa15742, 0x28)
		_pump(20)
		var a_after: int = ma.u16(0xa15fc0)
		var b_after: int = mb.u16(0xa15fc0)
		print("LINK %2d: A chain %d->%d exec +%d | B chain %d->%d exec +%d | dlgA=%d dlgB=%d | pkts A+%d B+%d | fault=%s%s" % [
				i + 1, a_before, a_after, a_duel.executed - a_exec0, b_before, b_after,
				b_duel.executed - b_exec0, a_duel.dialog_open.size(), b_duel.dialog_open.size(),
				_wa.sent - sa0, _wb.sent - sb0, str(a_duel.net_fault), str(b_duel.net_fault)])
		if i + 1 == 9:
			print("  -- nine links reached online --")
		if a_after == a_before:
			print("  !! the turn machine did not add the rival's link at link %d - the online add stalled" % (i + 1))
			break
		if a_after == 0 or a_after < a_before:
			print("  !! the chain counter went backwards at link %d" % (i + 1))
			break
	print("== NINE NET PROBE DONE: A chain=%d B chain=%d | A exec=%d B exec=%d | wire A=%d B=%d | faults A=%s B=%s" % [
			ma.u16(0xa15fc0), mb.u16(0xa15fc0), a_duel.executed, b_duel.executed, _wa.sent, _wb.sent,
			str(a_duel.net_fault), str(b_duel.net_fault)])
	var n: int = ma.u16(0xa15fc0)
	var dump := ""
	for i in mini(n, 20):
		var e := 0xa15e80 + i * 0x14
		var w: int = ma.u16(e + 2)
		dump += " [%d]=idx%d p%d z%d" % [i, int(ma.u16(e)), w & 1, (w >> 4) & 0x3f]
	print("  A chain dump:" + dump)
	get_tree().quit(0)
