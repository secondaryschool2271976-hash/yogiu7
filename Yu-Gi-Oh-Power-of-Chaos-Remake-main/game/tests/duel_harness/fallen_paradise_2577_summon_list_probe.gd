extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Fallen Paradise of the Sacred Beasts (2577) - does the Special Summon clause reach the three Sacred Beast
## monsters whose own text says a "Sacred Beast" card summons them, or only the three originals?
##
## Printed text (2577): "then you can Special Summon 1 'Sacred Beast' monster from your hand, Deck, GY, or banishment".
## The three originals are Uria 2677, Hamon 2589 and Raviel 2624. Three more monsters carry "Sacred Beasts" in their
## name and say what summons them: 2525 Calamity of the Sacred Beasts - Hamon, 2594 Inferno of the Sacred Beasts -
## Uria, 2595 Infinity of the Sacred Beasts - Raviel, each "Must be Special Summoned with the effect of a 'Sacred
## Beast' card". Before the patch the predicate listed only the originals.
##
## MODES (NV_2577_SUMMON_EXPECT, default fixed):
##   pristine   the summoned monster is never one of the three new cards. PASS means the hole reproduced.
##   fixed      the summoned monster is the new card when it is the first one reachable. PASS means the fix works.
##
## ARM 1 IS THE CONTROL AND IT RUNS IN BOTH MODES: only an original is reachable, the cost is paid, and the original
## arrives. Without it, arm 2 could not tell "the new card was summoned" from "nothing was summoned at all".
##
## WHY THE ARMS DIFFER IN WHICH CARD IS WHERE, and not in whether anything is summoned: the search walks hand, then
## Deck, then GY, then banishment, so an original parked in the GY is still found once the Deck holds no match. The
## discriminating reading therefore has to be WHICH monster arrived, not whether one did.
##   arm 1: original in the Deck, new card in the GY  -> both trees summon the original.
##   arm 2: new card in the Deck, original in the GY  -> the Deck is searched first, so a tree that knows the new
##          card summons it and a tree that does not falls through to the original in the GY.
##
## WHAT THIS CELL DOES NOT MEASURE: the send-3 cost itself (that is fallen_paradise_2577_cost_faceup_probe.gd), and
## the immunity grant on the summoned monster.
##
## RUN (tree without the summon-list patch):
##   NV_2577_SUMMON_EXPECT=pristine godot --headless --path game \
##     res://tests/duel_harness/fallen_paradise_2577_summon_list_probe.tscn -- --data=<pack>
## RUN (tree with the summon-list patch):
##   NV_2577_SUMMON_EXPECT=fixed godot --headless --path game \
##     res://tests/duel_harness/fallen_paradise_2577_summon_list_probe.tscn -- --data=<pack>

const PARADISE := 2577
const FIELD_ZONE := 10
const SPELL := 2598       # Lightning Vortex: a Normal Spell, the cost
const ORIGINAL := 2677    # Uria, Lord of Searing Flames: in the predicate before and after the patch
const NEWCARD := 2525     # Calamity of the Sacred Beasts - Hamon: only in the predicate after the patch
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


## Move one copy of cid to loc, from wherever it is. Used to park the two Sacred Beasts deliberately.
func _move_to(duel, cid: int, loc: int) -> bool:
	var li: Array = _locate(duel, 0, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) == loc:
		return true
	return CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, loc) > 0


func _add_to_hand(duel, cid: int) -> bool:
	for loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, 0, loc, cid)
		if i >= 0:
			return CustomDuelOps.move_pile_card(duel, 0, loc, i, 0, CustomDuelOps.LOC_HAND) > 0
	return false


func _empty_hand(duel) -> bool:
	var guard := 0
	while CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND) > 0 and guard < 30:
		if CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_HAND, 0, 0, CustomDuelOps.LOC_DECK) <= 0:
			return false
		guard += 1
	return CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND) == 0


## Ids of the face-up monsters on p's field, in zone order.
func _field_ids(duel, p: int) -> Array:
	var out: Array = []
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz):
			out.append(CustomDuelOps.zone_id(duel, p, zz))
	return out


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


## Pay the cost with three Spells from the hand and resolve effect 1 once.
func _pay_and_resolve(duel) -> bool:
	if not _empty_hand(duel):
		return false
	for i in 3:
		if not _add_to_hand(duel, SPELL):
			return false
	CustomEffectsSpells.resolve(duel, 0, PARADISE, CustomDuelOps.LOC_FIELD_SPELL, FIELD_ZONE, {})
	duel.run_until_idle(SETTLE)
	return true


func _run() -> void:
	await get_tree().process_frame
	mode = OS.get_environment("NV_2577_SUMMON_EXPECT").strip_edges().to_lower()
	if mode == "":
		mode = "fixed"
	if not (mode in MODES):
		print("  UNVERIFIED NV_2577_SUMMON_EXPECT must be one of %s, got '%s'" % [str(MODES), mode])
		get_tree().quit(2)
		return
	print("  PRINT mode=%s (pristine = originals only | fixed = the three named Sacred Beasts too)" % mode)
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	for c in [PARADISE, SPELL, SPELL, SPELL, ORIGINAL, NEWCARD]:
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

	# ---- ARM 1, the control: the original is the only Sacred Beast in the Deck, the new card is parked in the GY.
	if not _move_to(duel, ORIGINAL, CustomDuelOps.LOC_DECK):
		print("  UNVERIFIED %d could not be put in the Deck" % ORIGINAL)
		get_tree().quit(2)
		return
	if not _move_to(duel, NEWCARD, CustomDuelOps.LOC_GRAVE):
		print("  UNVERIFIED %d could not be put in the Graveyard" % NEWCARD)
		get_tree().quit(2)
		return
	if not _pay_and_resolve(duel):
		print("  UNVERIFIED the control arm could not pay the cost with three Spells from the hand")
		get_tree().quit(2)
		return
	var ids1: Array = _field_ids(duel, 0)
	print("  PRINT arm1 field ids=%s (expected [%d])" % [str(ids1), ORIGINAL])
	if ids1.is_empty():
		print("  UNVERIFIED the control arm summoned nothing, so arm 2 could not tell which card was chosen")
		get_tree().quit(2)
		return
	_check("control: the original Sacred Beast was summoned", ids1.has(ORIGINAL), "field ids=%s" % str(ids1))

	# ---- ARM 2, the discriminating arm: the new card is the only Sacred Beast in the Deck and the original sits in
	# the GY, so a tree that knows the new card summons it and a tree that does not falls through to the original.
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, 0, zz) != 0:
			CustomDuelOps.send_zone_to_gy(duel, 0, zz)
	duel.run_until_idle(SETTLE)
	if not _move_to(duel, NEWCARD, CustomDuelOps.LOC_DECK):
		print("  UNVERIFIED %d could not be put in the Deck for arm 2" % NEWCARD)
		get_tree().quit(2)
		return
	if not _move_to(duel, ORIGINAL, CustomDuelOps.LOC_GRAVE):
		print("  UNVERIFIED %d could not be put in the Graveyard for arm 2" % ORIGINAL)
		get_tree().quit(2)
		return
	if not _pay_and_resolve(duel):
		print("  UNVERIFIED arm 2 could not pay the cost with three Spells from the hand")
		get_tree().quit(2)
		return
	var ids2: Array = _field_ids(duel, 0)
	print("  PRINT arm2 field ids=%s (the new card is %d, the original is %d)" % [str(ids2), NEWCARD, ORIGINAL])
	if ids2.is_empty():
		print("  UNVERIFIED arm 2 summoned nothing at all, so it measures the summon path rather than the card list")
		get_tree().quit(2)
		return

	if mode == "pristine":
		_check("pristine: the new Sacred Beast was NOT summoned, the original in the GY was",
			not ids2.has(NEWCARD) and ids2.has(ORIGINAL), "field ids=%s" % str(ids2))
	else:
		_check("fixed: the new Sacred Beast was summoned from the Deck",
			ids2.has(NEWCARD), "field ids=%s" % str(ids2))

	print("== 2577 SUMMON LIST [mode=%s] %s" % [mode, "PASS" if failed == 0 else "FAIL"])
	get_tree().quit(0 if failed == 0 else 1)
