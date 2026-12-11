extends Node
## Direct probe of the chain-link add choke point (duel_port_b.gd f53b960).
## Measured, not simulated: every number below is read out of engine memory after a real call.
## RUN: godot --headless --path game res://tests/duel_harness/zz_chain_guard_probe.tscn -- --data=/tmp/data

var _fails := 0

func _code(p: int, z: int, idx: int) -> int:
	return (p << 31) | (z << 16) | (idx & 0xffff)

func _ready() -> void:
	var datap := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="): datap = str(a).substr(7)
	if datap == "":
		print("== CHAIN GUARD PROBE REFUSED: no --data=")
		get_tree().quit(2)
		return
	var duel = Duel.create(datap, "yugi")
	if duel == null:
		print("== CHAIN GUARD PROBE REFUSED: Duel.create failed")
		get_tree().quit(2)
		return
	var m = duel.m
	print("== CHAIN GUARD PROBE on Duel.create(%s)" % datap)
	print("   start: pending(0xa15fc2)=%d active(0xa15fc0)=%d" % [m.u16(0xa15fc2), m.u16(0xa15fc0)])

	# CELL 1 - the same card, same player, same zone, twice in one chain: the second must add nothing.
	var c1: int = _code(0, 0, 1)
	var n0: int = m.u16(0xa15fc2)
	var r1a: int = duel.f53b960(0, c1, 0)
	var n1: int = m.u16(0xa15fc2)
	var r1b: int = duel.f53b960(0, c1, 0)
	var n2: int = m.u16(0xa15fc2)
	print("CELL1 same (p0,z0) twice: first ret=0x%x d=%d | second ret=%d d=%d" % [r1a, n1 - n0, r1b, n2 - n1])
	if (n1 - n0) == 1 and r1b == 0 and (n2 - n1) == 0:
		print("  CELL1 GREEN: the duplicate was refused, one link")
	else:
		print("  CELL1 RED: the duplicate was added, delta=%d on the second call" % (n2 - n1))
		_fails += 1

	# CELL 2 - CONTROL: a different zone of the same player is still a legal second link.
	var c2: int = _code(0, 1, 1)
	var b2: int = m.u16(0xa15fc2)
	var r2: int = duel.f53b960(0, c2, 0)
	var a2: int = m.u16(0xa15fc2)
	print("CELL2 different zone (p0,z1): ret=0x%x delta=%d" % [r2, a2 - b2])
	if (a2 - b2) == 1 and r2 != 0:
		print("  CELL2 GREEN: the guard did not over-fire")
	else:
		print("  CELL2 RED: a legal second link was refused")
		_fails += 1

	# CELL 3 - CONTROL: an activation that packs a pile location (z=11) is outside the field-zone scope.
	var c3: int = _code(0, 11, 1)
	var b3: int = m.u16(0xa15fc2)
	var r3: int = duel.f53b960(0, c3, 0)
	var a3: int = m.u16(0xa15fc2)
	print("CELL3 pile-scoped (p0,z11): ret=0x%x delta=%d" % [r3, a3 - b3])
	if (a3 - b3) == 1:
		print("  CELL3 GREEN: a pile activation is not refused by a zone number")
	else:
		print("  CELL3 RED: the scope leaked into a pile activation")
		_fails += 1

	# CELL 4 - CONTROL: the same zone index for the OTHER player is not the same link.
	var c4: int = _code(1, 0, 1)
	var b4: int = m.u16(0xa15fc2)
	var r4: int = duel.f53b960(0, c4, 0)
	var a4: int = m.u16(0xa15fc2)
	print("CELL4 other player (p1,z0): ret=0x%x delta=%d" % [r4, a4 - b4])
	if (a4 - b4) == 1 and r4 != 0:
		print("  CELL4 GREEN: player is part of the identity")
	else:
		print("  CELL4 RED: another player's link was refused")
		_fails += 1

	print("== CHAIN GUARD PROBE DONE fails=%d" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
