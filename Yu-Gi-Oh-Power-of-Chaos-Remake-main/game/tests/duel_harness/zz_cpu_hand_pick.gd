extends Node2D
## PROBE, not a harness cell: drives the CPU's own first main phase and prints the card it plays from
## hand, with the hand order it started from. The human seat (0) does nothing but end its turn; the CPU
## seat (1) is the only seat that acts, so what is printed is the engine's own policy.

func _arg(k: String, dflt: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.substr(k.length() + 3)
	return dflt

func _ids(s: String) -> Array:
	var out := []
	for part in s.split(",", false):
		if part.strip_edges() != "":
			out.append(int(part.strip_edges()))
	return out

func _pile(duel, p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i)))
	return out

func _st(duel, p: int) -> Array:
	var out := []
	for z in range(5, 11):
		var id: int = CustomDuelOps.zone_id(duel, p, z)
		if id != 0:
			out.append("%d@%d%s" % [id, z, "" if CustomDuelOps.is_face_up(duel, p, z) else "fd"])
	return out

func _mon(duel, p: int) -> Array:
	var out := []
	for z in range(0, 5):
		var id: int = CustomDuelOps.zone_id(duel, p, z)
		if id != 0:
			out.append("%d@%d%s atk=%d" % [id, z, "" if CustomDuelOps.is_face_up(duel, p, z) else "fd", CustomDuelOps.eff_atk(duel, p, z)])
	return out

func _turn_p(duel) -> int:
	return duel.m.u16(0xa133f2) & 1

func _phase(duel) -> int:
	return (duel.m.u16(0xa133f2) >> 7) & 0xff

func _trim_hand(duel, p: int, want_ids: Array) -> void:
	var want := want_ids.duplicate()
	var slot := 0
	while slot < CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var rid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, slot))
		if want.has(rid):
			want.erase(rid)
			slot += 1
		else:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, slot, p, CustomDuelOps.LOC_DECK, true)

func _ready() -> void:
	var data := _arg("data", "/tmp/data/data")
	var cpu_hand := _ids(_arg("cpu-hand", "2521,2520"))
	var cpu_st := _ids(_arg("cpu-st", "2521,2521,2521,2521"))
	var opp_mon := _ids(_arg("opp-mon", "81"))
	var opp_st := _ids(_arg("opp-st", "1033"))
	var draw_id := int(_arg("cpu-draw", "2522"))
	var cpu_lp := int(_arg("cpu-lp", "8000"))
	var all_sets := _arg("all-sets", "0") == "1"
	var frames := int(_arg("frames", "4000"))
	var auto_ans := int(_arg("auto-answer", "0"))

	var duel = Duel.create(data, "yugi")
	if duel == null:
		printerr("!! Duel.create failed")
		get_tree().quit(2)
		return
	var main0 := PackedInt32Array()
	var main1 := PackedInt32Array()
	for i in 40:
		main0.append(2521)
		main1.append(2521)
	for id in cpu_hand:
		main1.append(int(id))
	main1.append(draw_id)
	var decks: Array[Dictionary] = []
	decks.append({"main": main0, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	decks.append({"main": main1, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	# Seat map: hands[0] is the human (seat 0), hands[1] is the CPU (seat 1). first=0 keeps the CPU from
	# acting until the human ends its turn, which is the moment the hand can still be fixed.
	duel.start_normal(decks, 0, 1234)
	var field := [[], []]
	var z := 5
	for id in opp_st:
		field[0].append({"card": int(id), "zone": z, "c": 0})
		z += 1
	z = 0
	for id in opp_mon:
		field[0].append({"card": int(id), "zone": z, "c": 0})
		z += 1
	z = 5
	for id in cpu_st:
		field[1].append({"card": int(id), "zone": z, "c": 1})
		z += 1
	duel.apply_scenario({"hands": [[], cpu_hand], "field": field, "grave": [[], []], "lp": [8000, cpu_lp]})
	for i in 800:
		duel.run_until_idle(1)
	duel.auto_answer = auto_ans
	_trim_hand(duel, 1, cpu_hand)
	for i in 60:
		duel.run_until_idle(1)
	print("PROBE-BOARD cpu_hand=%s cpu_st=%s opp_mon=%s opp_st=%s cpu_lp=%d opp_lp=%d turn_p=%d phase=%d" % [
		str(_pile(duel, 1, CustomDuelOps.LOC_HAND)), str(_st(duel, 1)), str(_mon(duel, 0)), str(_st(duel, 0)),
		duel.m.u16(0xa12698), duel.m.u16(0xa11944), _turn_p(duel), _phase(duel)])
	var t1 := []
	for i in 0x37:
		t1.append(duel.m.s16(0x59e448 + i * 2))
	var t2 := []
	for i in 0x25:
		t2.append(duel.m.s16(0x59e4b8 + i * 2))
	print("PROBE-ACT-TABLE1 n=%d ids=%s" % [t1.size(), str(t1)])
	print("PROBE-ACT-TABLE2 n=%d ids=%s" % [t2.size(), str(t2)])
	var hand_at_cpu_turn := []
	var seen_cpu_turn := false
	var st_before := _st(duel, 1)
	var played := -1
	var played_zone := -1
	var sets_done := 0
	for i in frames:
		duel.set_frame_input(0, 0, {}, -1)
		if _turn_p(duel) == 0 and i % 40 == 20:
			duel.ui_phase_hover = 5
			duel.ui_mouse_click = true
		duel.frame()
		if not duel.dialog_open.is_empty():
			duel.ui_answer(auto_ans)
		if not seen_cpu_turn and _turn_p(duel) == 1:
			seen_cpu_turn = true
			hand_at_cpu_turn = _pile(duel, 1, CustomDuelOps.LOC_HAND)
			print("PROBE-CPUTURN f=%d hand=%s st=%s" % [i, str(hand_at_cpu_turn), str(_st(duel, 1))])
		var st_now := _st(duel, 1)
		if str(st_now) != str(st_before):
			for zz in range(5, 11):
				var id: int = CustomDuelOps.zone_id(duel, 1, zz)
				if id != 0 and not str(st_before).contains("%d@%d" % [id, zz]):
					played = id
					played_zone = zz
					sets_done += 1
			print("PROBE-SET f=%d new_zone=%d card=%d cpu_st=%s cpu_hand=%s" % [i, played_zone, played, str(st_now), str(_pile(duel, 1, CustomDuelOps.LOC_HAND))])
			st_before = st_now
			if played >= 0 and not all_sets:
				break
		if i % 400 == 0:
			print("PROBE-T f=%d turn_p=%d phase=%d cpu_hand=%s cpu_st=%s" % [i, _turn_p(duel), _phase(duel), str(_pile(duel, 1, CustomDuelOps.LOC_HAND)), str(_st(duel, 1))])
	print("PROBE-END turn_p=%d phase=%d cpu_st=%s cpu_hand=%s hand_at_cpu_turn=%s" % [
		_turn_p(duel), _phase(duel), str(_st(duel, 1)), str(_pile(duel, 1, CustomDuelOps.LOC_HAND)), str(hand_at_cpu_turn)])
	print("PROBE-PLAYED card=%d zone=%d sets=%d" % [played, played_zone, sets_done])
	get_tree().quit(0)
