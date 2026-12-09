extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Fenrir (3085) under Necrovalley (2846) - when the two WATER banishes are refused, does the Special
## Summon still happen?
##
## Printed text (3085): "This card cannot be Normal Summoned or Set. This card can only be Special Summoned by
## removing 2 WATER monsters in your Graveyard from play." The two banishes are the whole summon, not a separate
## effect that follows it.
## Printed text (2846): "Negate any card effect that would move a card in the GY to a different place."
##
## MODES - the mode name says which tree you are on (NV_FENRIR_EXPECT, default fixed):
##   pristine     no Necrovalley guard anywhere: the banishes land and Fenrir is summoned. PASS = no hole yet.
##   guard-only   the guard without the cost aborts: both banishes are refused and Fenrir is summoned anyway.
##                PASS means the player got the summon without paying it - this is the red the abort closes.
##   fixed        the guard and the aborts: the banishes are refused and Fenrir stays in the hand.
##                PASS means the refused price stopped the summon.
## The variable is read from the environment because the harness rejects flags it does not read itself.
##
## ONE DUEL, TWO ARMS, TWO COPIES OF FENRIR. The control arm runs FIRST and must pay the price and summon, on every
## tree: without it, "Fenrir stayed in the hand" in fixed mode is also green on a card whose summon never ran at
## all. The second arm needs a Fenrir in hand again, and it uses the SECOND copy rather than bouncing the first one
## back. That is the fix to the previous cut of this probe:
##   CustomDuelOps.bounce_zone calls duel.f54e420, which for a card id outside the engine's native range (3085 is)
##   does not move the card: it QUEUES command 0x81 (duel_port_g.gd:619, mapped to f548280 in duel_cmds.gd:105) and
##   returns. The old probe read the board in the next statement, before the queue was pumped, so the card was in
##   neither pile and _to_hand returned -1 after bounce_zone had returned true. That was a bug in this probe, not
##   in bounce_zone, and a second copy removes the dependency on a queued move entirely.
##
## Exactly two WATER monsters sit in the Graveyard for each arm, so _fenrir_finish runs straight from the collected
## indices and no pile window opens: this cell answers nothing, so nothing can be auto-answered for it.
## Frames are capped low on purpose: the ship lane has a 60s cap per run and this cell does not need thousands of
## idle frames, only enough for each phase to settle.
##
## RUN (guard-only tree, to see the hole):
##   NV_FENRIR_EXPECT=guard-only godot --headless --path game \
##     res://tests/duel_harness/necrovalley_fenrir_cost_3085_probe.tscn -- --data=<pack>
## RUN (patched tree):
##   NV_FENRIR_EXPECT=fixed godot --headless --path game \
##     res://tests/duel_harness/necrovalley_fenrir_cost_3085_probe.tscn -- --data=<pack>

const NECROVALLEY := 2846
const FENRIR := 3085
const WATER_1 := 2851   # Kabazauls, WATER 1700/1500, no custom effect
const WATER_2 := 3033   # Gagagigo, WATER 1850/1000, no custom effect
const WATER_3 := 2946   # Oppressed People, WATER 400/2000, no custom effect
const WATER_4 := 3270   # Elemental HERO Ice Edge, WATER 800/900: battle-damage trigger only, inert in a Graveyard
const FIELD_ZONE := 10
const MODES := ["pristine", "guard-only", "fixed"]
const SETTLE := 1500

var failed := 0
var mode := "fixed"


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


func _locate(duel, p: int, cid: int) -> Array:
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p, loc, cid)
		if i >= 0:
			return [loc, i]
	return [-1, -1]


func _to_gy(duel, cid: int) -> bool:
	var li: Array = _locate(duel, 0, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) == CustomDuelOps.LOC_GRAVE:
		return true
	return CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_GRAVE) > 0


func _to_hand(duel, cid: int) -> int:
	var li: Array = _locate(duel, 0, cid)
	if int(li[0]) < 0:
		return -1
	if int(li[0]) == CustomDuelOps.LOC_HAND:
		return CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
	if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_HAND) <= 0:
		return -1
	return CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)


func _gy_water(duel) -> int:
	var n := 0
	var c: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)
	for i in c:
		var idx: int = CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.monster_attr(duel, idx) == 3:
			n += 1
	return n


func _necrovalley_up(duel) -> bool:
	var li: Array = _locate(duel, 0, NECROVALLEY)
	if int(li[0]) < 0:
		return false
	if int(li[0]) != CustomDuelOps.LOC_HAND:
		if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_HAND) <= 0:
			return false
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, NECROVALLEY)
	if hi < 0:
		return false
	if CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true) < 0:
		return false
	CustomDuelOps.refresh_field_terrain(duel)
	return CustomDuelOps.is_necrovalley_active(duel)


func _run() -> void:
	await get_tree().process_frame
	mode = OS.get_environment("NV_FENRIR_EXPECT").strip_edges().to_lower()
	if mode == "":
		mode = "fixed"
	if not (mode in MODES):
		print("  UNVERIFIED NV_FENRIR_EXPECT must be one of %s, got '%s'" % [str(MODES), mode])
		get_tree().quit(2)
		return
	print("  PRINT mode=%s (pristine = no guard yet | guard-only = guard without the aborts | fixed = guard + aborts)" % mode)
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	# TWO copies of Fenrir: one for each arm, so the second arm never depends on a queued return-to-hand.
	for c in [NECROVALLEY, FENRIR, FENRIR, WATER_1, WATER_2, WATER_3, WATER_4]:
		mainc.append(c)
	var oppc := _filler()
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)

	# ---- Control arm: no Necrovalley. The price must be paid and Fenrir must arrive, on every tree.
	if not _to_gy(duel, WATER_1) or not _to_gy(duel, WATER_2):
		print("  UNVERIFIED could not seed two WATER monsters in the Graveyard")
		get_tree().quit(2)
		return
	var slot: int = _to_hand(duel, FENRIR)
	if slot < 0:
		print("  UNVERIFIED could not place Fenrir in the hand")
		get_tree().quit(2)
		return
	if CustomDuelOps.is_necrovalley_active(duel):
		print("  UNVERIFIED Necrovalley is active before the control arm; the control would measure the wrong thing")
		get_tree().quit(2)
		return
	var gy_c: int = _gy_water(duel)
	var r_c: int = CustomEffectsMonsters2.special_summon(duel, 0, FENRIR, CustomDuelOps.LOC_HAND, slot)
	duel.run_until_idle(SETTLE)
	var gy_c_after: int = _gy_water(duel)
	var fz: int = CustomDuelOps.find_zone_of_id(duel, 0, FENRIR, true)
	print("  PRINT control ret=%d gy_water %d->%d | fenrir_zone=%d | banish_pile=%d" % [
		r_c, gy_c, gy_c_after, fz, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH)])
	_check("control (no Necrovalley): both WATER monsters paid, Fenrir summoned",
		gy_c_after == gy_c - 2 and fz >= 0,
		"gy_water %d->%d, fenrir_zone=%d" % [gy_c, gy_c_after, fz])
	if fz < 0:
		print("  UNVERIFIED the control arm did not summon, so the second arm cannot be set up")
		get_tree().quit(2)
		return

	# ---- Necrovalley arm: the SECOND Fenrir copy, a second pair of WATER monsters, then the field spell.
	if not _to_gy(duel, WATER_3) or not _to_gy(duel, WATER_4):
		print("  UNVERIFIED could not seed the second pair of WATER monsters")
		get_tree().quit(2)
		return
	var slot2: int = _to_hand(duel, FENRIR)
	if slot2 < 0:
		print("  UNVERIFIED no second Fenrir copy was left to put in the hand")
		get_tree().quit(2)
		return
	if not _necrovalley_up(duel):
		print("  UNVERIFIED Necrovalley could not be put face up in the field zone")
		get_tree().quit(2)
		return
	print("  PRINT necrovalley face_up=%s zone%d=%d is_necrovalley_active=%s | second copy hand_slot=%d" % [
		str(CustomDuelOps.is_face_up(duel, 0, FIELD_ZONE)), FIELD_ZONE,
		CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), str(CustomDuelOps.is_necrovalley_active(duel)), slot2])
	var gy_n: int = _gy_water(duel)
	var r_n: int = CustomEffectsMonsters2.special_summon(duel, 0, FENRIR, CustomDuelOps.LOC_HAND, slot2)
	duel.run_until_idle(SETTLE)
	var gy_n_after: int = _gy_water(duel)
	var fz_n: int = CustomDuelOps.find_zone_of_id(duel, 0, FENRIR, true)
	var hand_n: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, FENRIR)
	print("  PRINT necrovalley arm ret=%d gy_water %d->%d | fenrir_zone=%d | fenrir_in_hand=%d | banish_pile=%d" % [
		r_n, gy_n, gy_n_after, fz_n, hand_n, CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH)])
	# The control arm's Fenrir is still on the field in every mode, so what the second arm measures is the SECOND
	# copy: it either left the hand (summoned) or stayed in it (refused).
	if mode == "pristine":
		_check("pristine: the price was paid with Necrovalley face up",
			gy_n_after == gy_n - 2, "gy_water %d->%d" % [gy_n, gy_n_after])
		_check("pristine: the second copy was summoned, so there is no free summon on this tree",
			hand_n < 0, "fenrir_in_hand=%d" % hand_n)
	elif mode == "guard-only":
		_check("guard-only: the banishes were refused, so the price was not paid",
			gy_n_after == gy_n, "gy_water %d->%d" % [gy_n, gy_n_after])
		_check("guard-only: the second copy was summoned anyway - the summon went through without its price",
			hand_n < 0, "fenrir_in_hand=%d" % hand_n)
	else:
		_check("fixed: the banishes were refused, so the price was not paid",
			gy_n_after == gy_n, "gy_water %d->%d" % [gy_n, gy_n_after])
		_check("fixed: the second copy stayed in the hand",
			hand_n >= 0, "fenrir_in_hand=%d" % hand_n)
		_check("fixed: the summon returned -1 rather than a zone", r_n < 0, "ret=%d" % r_n)

	print("== FENRIR COST 3085 [mode=%s] %s" % [mode, "PASS" if failed == 0 else "FAIL"])
	get_tree().quit(0 if failed == 0 else 1)
