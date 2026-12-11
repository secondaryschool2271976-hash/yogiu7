extends Node
## Push ONE card's re-fire past nine links and print, per link, everything that separates the three
## candidate causes: the link count, the badge commands the engine emits, whether the add call returned,
## and whether the engine still runs a frame afterwards.
## RUN: godot --headless --path game res://tests/duel_harness/zz_chain_nine_probe.tscn -- --data=/tmp/data

var _fails := 0

func _ready() -> void:
	var datap := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="): datap = str(a).substr(7)
	if datap == "":
		print("== NINE PROBE REFUSED: no --data=")
		get_tree().quit(2)
		return
	var duel = Duel.create(datap, "yugi")
	if duel == null:
		print("== NINE PROBE REFUSED: Duel.create failed")
		get_tree().quit(2)
		return
	var m = duel.m
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		for i in 44:
			main.append(2521)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	duel.start_normal(decks, 0, 1234)
	duel.run_until_idle(4000)
	print("== NINE PROBE on %s | chain active starts at %d" % [datap, m.u16(0xa15fc0)])
	var idx := 1435           # a real card index (2820), the same card every time
	var code: int = (0 << 31) | (11 << 16) | (idx & 0xffff)   # the hand/pile location, the hole
	for i in 18:
		var before: int = m.u16(0xa15fc0)
		var ret: int = duel.f53b960(1, code, 0)
		var after: int = m.u16(0xa15fc0)
		# Badges for the chain as it stands now: the engine's own emit, then count its 0x0a commands.
		duel.recorded.clear()
		duel.f403010(0xa15e80, 0)
		var badges := 0
		var nums := []
		for r in duel.recorded:
			if (int(r[0]) & 0xfff) == 0x0a:
				badges += 1
				nums.append(int(r[2]))
		var ran: bool = duel.frame()
		print("LINK %2d: ret=0x%x chain %d->%d | badges=%d nums=%s | frame_ok=%s executed=%d input_byte=%02x" % [
				i + 1, ret, before, after, badges, str(nums), str(ran), duel.executed, m.u8(0xa13413)])
		if after == 0 or after < before:
			print("  !! the chain counter did not advance - the add was refused or the counter wrapped")
			break
		if i + 1 == 9:
			print("  -- nine links reached --")
	var n: int = m.u16(0xa15fc0)
	var dump := ""
	for i in mini(n, 20):
		var e := 0xa15e80 + i * 0x14
		var w: int = m.u16(e + 2)
		dump += " [%d]=idx%d p%d z%d" % [i, int(m.u16(e)), w & 1, (w >> 4) & 0x3f]
	print("CHAIN final (%d entries):%s" % [n, dump])
	if n >= 16:
		print("  !! the counter is at or past 16: the next entry is written at 0xa15fc0, which IS the counter")
	print("== NINE PROBE DONE fails=%d" % _fails)
	get_tree().quit(0)
