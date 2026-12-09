extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Fallen Paradise of the Sacred Beasts (2577), effect 1 - can a face-up MONSTER on your field pay the
## "send 3 other cards of the same type" cost, or can only the hand pay it?
##
## Printed text (2577): "Up to thrice per turn, during your Main Phase: You can send 3 other cards of the same type
## (Monster, Spell, or Trap) from your hand and/or face-up field to the GY, then you can Special Summon 1 'Sacred
## Beast' monster from your hand, Deck, GY, or banishment, and if you do, it is unaffected by your opponent's
## activated Spell/Trap effects."
##
## The clause names two places, hand AND face-up field. Before the patch both candidate loops walked range(5, 11),
## the Spell/Trap zones only, so for the Monster type the code could only ever count cards in the hand.
##
## MODES (NV_2577_COST_EXPECT, default fixed):
##   pristine   the card is not offered with three face-up monsters on the field and no monsters in hand, and a
##              forced resolve moves nothing. PASS means the hole reproduced.
##   fixed      the card is offered and the same resolve sends the three field monsters. PASS means the widening
##              works.
##
## ARM 1 IS THE CONTROL AND IT RUNS IN BOTH MODES: three Spells in hand, nothing on the field, the cost paid from
## the hand. If the hand-only cost stops working on the patched tree, the widening broke the ordinary case, and this
## arm is what catches that. Arm 1 also proves the cell can read a paid cost at all: without it, "nothing moved" in
## arm 2 would also be green on a tree where the effect never ran.
##
## WHAT THIS CELL DOES NOT MEASURE: the Special Summon target. Whether a Sacred Beast arrives depends on
## special_summon_from_pile honouring that monster's own summoning condition, which is a different question from
## the cost, so no assertion depends on it and the print shows whether one arrived. The activated-Spell/Trap
## immunity grant is not measured here either.
##
## The card is a Field Spell, so it is placed face up in the field zone before either arm and the resolver is
## called with the zone it actually occupies, which is what makes the "the card itself is never a candidate"
## exclusion (zz == z) a real exclusion rather than a coincidence.
##
## RUN (tree without the cost patch):
##   NV_2577_COST_EXPECT=pristine godot --headless --path game \
##     res://tests/duel_harness/fallen_paradise_2577_cost_faceup_probe.tscn -- --data=<pack>
## RUN (tree with the cost patch):
##   NV_2577_COST_EXPECT=fixed godot --headless --path game \
##     res://tests/duel_harness/fallen_paradise_2577_cost_faceup_probe.tscn -- --data=<pack>

const PARADISE := 2577
const FIELD_ZONE := 10
const SPELL := 2598          # Lightning Vortex: a Normal Spell row in extra_cards.json
const MON_A := 2686          # X-Head Cannon: Level 4 vanilla, not a Sacred Beast
const MON_B := 2708          # Opticlops
const MON_C := 2740          # Robotic Knight
const SACRED_1 := 2677       # Uria, Lord of Searing Flames: a "Sacred Beast" monster, the obvious summon target
const SACRED_2 := 2525       # Calamity of the Sacred Beasts - Hamon: must be Special Summoned by a Sacred Beast card
const MODES := ["pristine", "fixed"]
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


## Move one copy of cid into the hand from a pile, never from the hand: asking three times for the same id has to
## yield three copies, and a helper that answers "already in hand" would leave one.
func _add_to_hand(duel, cid: int) -> bool:
	for loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, 0, loc, cid)
		if i >= 0:
			return CustomDuelOps.move_pile_card(duel, 0, loc, i, 0, CustomDuelOps.LOC_HAND) > 0
	return false


## The filler deck is 40 Traps, so a starting hand of five is five Traps: three of a type in hand would offer the
## Trap type and an arm would measure the wrong cost. Every arm starts from an empty hand.
func _empty_hand(duel) -> bool:
	var guard := 0
	while CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND) > 0 and guard < 30:
		if CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_HAND, 0, 0, CustomDuelOps.LOC_DECK) <= 0:
			return false
		guard += 1
	return CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND) == 0


func _field_monsters(duel, p: int) -> Array:
	var out: Array = []
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz):
			out.append(zz)
	return out


func _sacred_on_field(duel, p: int) -> Array:
	var out: Array = []
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) \
				and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.SACRED_BEAST_IDS:
			out.append(CustomDuelOps.zone_id(duel, p, zz))
	return out


func _on_field(duel, p: int, cid: int) -> bool:
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.zone_id(duel, p, zz) == cid:
			return true
	return false


func _in_gy(duel, p: int, cid: int) -> bool:
	return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid) >= 0


func _hand_spells(duel, p: int) -> int:
	var n := 0
	for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)):
			n += 1
	return n


func _place_paradise(duel) -> bool:
	var li: Array = _locate(duel, 0, PARADISE)
	if int(li[0]) < 0:
		return false
	if int(li[0]) != CustomDuelOps.LOC_HAND:
		if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_HAND) <= 0:
			return false
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, PARADISE)
	if hi < 0:
		return false
	if CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true) < 0:
		return false
	CustomDuelOps.refresh_field_terrain(duel)
	var zi: int = CustomDuelOps.zone_idx(duel, 0, FIELD_ZONE)
	return zi != 0 and CustomDuelOps.raw_id(duel, zi) == PARADISE and CustomDuelOps.is_face_up(duel, 0, FIELD_ZONE)


func _run() -> void:
	await get_tree().process_frame
	mode = OS.get_environment("NV_2577_COST_EXPECT").strip_edges().to_lower()
	if mode == "":
		mode = "fixed"
	if not (mode in MODES):
		print("  UNVERIFIED NV_2577_COST_EXPECT must be one of %s, got '%s'" % [str(MODES), mode])
		get_tree().quit(2)
		return
	print("  PRINT mode=%s (pristine = cost from the hand only | fixed = face-up field monsters can pay)" % mode)
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	for c in [PARADISE, SPELL, SPELL, SPELL, MON_A, MON_B, MON_C, SACRED_1, SACRED_2]:
		mainc.append(c)
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)

	if not _place_paradise(duel):
		print("  UNVERIFIED %d could not be put face up in the field zone; nothing measured" % PARADISE)
		get_tree().quit(2)
		return
	if not _empty_hand(duel):
		print("  UNVERIFIED the hand could not be emptied before arm 1")
		get_tree().quit(2)
		return
	print("  PRINT paradise zone%d id=%d face_up=%s | hand=%d | field monsters=%d" % [
		FIELD_ZONE, CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), str(CustomDuelOps.is_face_up(duel, 0, FIELD_ZONE)),
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND), _field_monsters(duel, 0).size()])

	# ---- ARM 1, the control: the cost is paid from the hand. Must pass in BOTH modes.
	for i in 3:
		if not _add_to_hand(duel, SPELL):
			print("  UNVERIFIED only %d of 3 Spell copies could be put in the hand" % i)
			get_tree().quit(2)
			return
	var hand_before: int = _hand_spells(duel, 0)
	var gy_before: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)
	var offered_hand: bool = CustomCardEffects.can_activate(duel, 0, PARADISE, CustomDuelOps.LOC_FIELD_SPELL, FIELD_ZONE)
	print("  PRINT arm1 hand spells=%d | offered=%s | gy=%d" % [hand_before, str(offered_hand), gy_before])
	_check("control: the card is offered with three Spells in hand and an empty field",
		offered_hand, "can_activate=%s" % str(offered_hand))
	CustomEffectsSpells.resolve(duel, 0, PARADISE, CustomDuelOps.LOC_FIELD_SPELL, FIELD_ZONE, {})
	duel.run_until_idle(SETTLE)
	var hand_after: int = _hand_spells(duel, 0)
	var gy_after: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)
	print("  PRINT arm1 after: hand spells=%d | gy %d->%d | sacred on field=%s" % [
		hand_after, gy_before, gy_after, str(_sacred_on_field(duel, 0))])
	_check("control: three Spells left the hand for the Graveyard",
		hand_before - hand_after == 3 and gy_after - gy_before == 3,
		"hand spells %d->%d, gy %d->%d" % [hand_before, hand_after, gy_before, gy_after])

	# ---- ARM 2, the discriminating arm: the cost must be paid from three face-up monsters on the field, with no
	# monster in hand at all. Any Sacred Beast left on the field from arm 1 would make the draw clause's own
	# condition true and can_activate would say yes for the wrong reason, so the field is cleared of them first.
	for zz in _field_monsters(duel, 0):
		CustomDuelOps.send_zone_to_gy(duel, 0, int(zz))
	duel.run_until_idle(SETTLE)
	if not _empty_hand(duel):
		print("  UNVERIFIED the hand could not be emptied before arm 2")
		get_tree().quit(2)
		return
	for c in [MON_A, MON_B, MON_C]:
		if not _add_to_hand(duel, c):
			print("  UNVERIFIED %d could not be put in the hand for arm 2" % c)
			get_tree().quit(2)
			return
	for i in 3:
		if CustomDuelOps.special_summon_from_pile(duel, 0, CustomDuelOps.LOC_HAND, 0, 0) < 0:
			print("  UNVERIFIED a field monster for arm 2 could not be Special Summoned")
			get_tree().quit(2)
			return
	duel.run_until_idle(SETTLE)
	if not _empty_hand(duel):
		print("  UNVERIFIED the hand still holds cards after placing the field monsters")
		get_tree().quit(2)
		return
	var fz: Array = _field_monsters(duel, 0)
	var sacred_pre: Array = _sacred_on_field(duel, 0)
	print("  PRINT arm2 field monsters=%d zones=%s | sacred on field=%s | hand=%d | gy=%d" % [
		fz.size(), str(fz), str(sacred_pre), CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND),
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)])
	if fz.size() != 3 or not sacred_pre.is_empty():
		print("  UNVERIFIED arm 2 needs three face-up monsters and no Sacred Beast on the field; it has %d and %s" % [
			fz.size(), str(sacred_pre)])
		get_tree().quit(2)
		return
	var offered_field: bool = CustomCardEffects.can_activate(duel, 0, PARADISE, CustomDuelOps.LOC_FIELD_SPELL, FIELD_ZONE)
	print("  PRINT arm2 offered=%s" % str(offered_field))
	CustomEffectsSpells.resolve(duel, 0, PARADISE, CustomDuelOps.LOC_FIELD_SPELL, FIELD_ZONE, {})
	duel.run_until_idle(SETTLE)
	var fz_after: Array = _field_monsters(duel, 0)
	var sacred_post: Array = _sacred_on_field(duel, 0)
	var paid_all: bool = not _on_field(duel, 0, MON_A) and not _on_field(duel, 0, MON_B) and not _on_field(duel, 0, MON_C) \
		and _in_gy(duel, 0, MON_A) and _in_gy(duel, 0, MON_B) and _in_gy(duel, 0, MON_C)
	print("  PRINT arm2 after: field monsters %d->%d | sacred on field=%s | the three paid=%s" % [
		fz.size(), fz_after.size(), str(sacred_post), str(paid_all)])

	if mode == "pristine":
		_check("pristine: the card is NOT offered when only the field can pay the cost",
			not offered_field, "can_activate=%s" % str(offered_field))
		_check("pristine: a forced resolve moves nothing, because no type has three candidates",
			fz_after.size() == 3 and not paid_all,
			"field monsters %d->%d, the three paid=%s" % [fz.size(), fz_after.size(), str(paid_all)])
	else:
		_check("fixed: the card IS offered when only the field can pay the cost",
			offered_field, "can_activate=%s" % str(offered_field))
		_check("fixed: the picker resolved what it offered - all three face-up monsters are in the Graveyard and off the field",
			paid_all, "the three paid=%s, field monsters %d->%d" % [str(paid_all), fz.size(), fz_after.size()])

	print("== 2577 SEND-3 COST, FACE-UP FIELD [mode=%s] %s" % [mode, "PASS" if failed == 0 else "FAIL"])
	get_tree().quit(0 if failed == 0 else 1)
