extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Elemental HERO Flash (3269) under Necrovalley (2846) - when the banishes cannot be paid, does the
## Normal Spell still come to the hand?
##
## Printed text (3269): "When this card is destroyed by battle and sent to the Graveyard: You can banish this
## card and 3 'Elemental HERO' Monster Cards with different names from your Graveyard to target 1 Normal Spell
## Card in your Graveyard; add that target to your hand."
## Printed text (2846): "Negate any card effect that would move a card in the GY to a different place."
##
## MODES (NV_FLASH_EXPECT, default fixed):
##   pristine   no guard: the four banishes land and the spell is added. PASS = no hole yet.
##   fixed      guard and aborts: the self-banish is refused, so nothing is banished and no spell is added.
## There is no separate guard-only mode because the self-banish abort shipped in the same change as the guard
## (36b3f086); on a guard-only tree this cell reads exactly like fixed.
##
## WHAT THIS CELL DOES NOT MEASURE: the second abort, in _flash_banish, on the three names. Under Necrovalley the
## self-banish refuses the whole effect before that loop runs, so this cell cannot reach it. The names loop is
## reachable only through a refused pile entry, so that half of the patch is defensive and this cell says so
## rather than implying it measured it.
##
## The effect opens an optional window and then three pile picks. On a harness that auto-answers, the option
## takes Yes and the picks are the engine's: every assertion below is a count (cards leaving the Graveyard, a
## card in the hand), which a pick cannot fake. If the control arm shows nothing moved at all, the cell exits
## UNVERIFIED rather than calling the tree clean, because that is a window it failed to drive, not a fixed card.
##
## RE-CUT against harness a8caddc1 / tip 54da0fa1. The previous cut did not parse: it defined _gy_ids(duel), and
## the harness now has its own _gy_ids(eng, p), so the override had a signature the parent never had. The helper is
## _gy_card_ids here, and every other helper name in this file was checked against the harness's function list.
## Frames are capped low on purpose: the ship lane has a 60s cap per run and this cell only needs each phase to
## settle.
##
## RUN (pristine tree, to see the hole):
##   NV_FLASH_EXPECT=pristine godot --headless --path game \
##     res://tests/duel_harness/necrovalley_flash_cost_3269_probe.tscn -- --data=<pack>
## RUN (patched tree):
##   NV_FLASH_EXPECT=fixed godot --headless --path game \
##     res://tests/duel_harness/necrovalley_flash_cost_3269_probe.tscn -- --data=<pack>

const NECROVALLEY := 2846
const FLASH := 3269
const EH_1 := 2555   # Elemental HERO Avian
const EH_2 := 2557   # Elemental HERO Burstinatrix
const EH_3 := 2558   # Elemental HERO Clayman
const SPELL := 2598  # Lightning Vortex: a Normal Spell row in extra_cards.json (category spell, subcategory normal)
const FIELD_ZONE := 10
const MODES := ["pristine", "fixed"]
const SETTLE := 1500
const GY_SET := [FLASH, EH_1, EH_2, EH_3, SPELL]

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


func _gy_card_ids(duel) -> Array:
	var out: Array = []
	var c: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)
	for i in c:
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_GRAVE, i)))
	return out


func _fire(duel) -> void:
	CustomEffectsMonsters2.on_destroyed(duel, 0, FLASH, true, false, -1)
	duel.run_until_idle(SETTLE)


func _run() -> void:
	await get_tree().process_frame
	mode = OS.get_environment("NV_FLASH_EXPECT").strip_edges().to_lower()
	if mode == "":
		mode = "fixed"
	if not (mode in MODES):
		print("  UNVERIFIED NV_FLASH_EXPECT must be one of %s, got '%s'" % [str(MODES), mode])
		get_tree().quit(2)
		return
	print("  PRINT mode=%s (pristine = no guard yet | fixed = guard + aborts)" % mode)
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	for c in [NECROVALLEY, FLASH, EH_1, EH_2, EH_3, SPELL]:
		mainc.append(c)
	var oppc := _filler()
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)

	for c in GY_SET:
		if not _to_gy(duel, c):
			print("  UNVERIFIED could not seed %d into the Graveyard" % c)
			get_tree().quit(2)
			return
	var gy0: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_GRAVE)
	if CustomDuelOps.is_necrovalley_active(duel):
		print("  UNVERIFIED Necrovalley is active before the control arm")
		get_tree().quit(2)
		return

	# ---- Control arm: no Necrovalley. Flash, the three HEROes and the spell must all leave the Graveyard.
	_fire(duel)
	var gy_c: Array = _gy_card_ids(duel)
	var spell_hand_c: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, SPELL)
	print("  PRINT control gy %d->%d | flash_in_gy=%s | spell_in_hand=%s | banish_pile=%d" % [
		gy0, gy_c.size(), str(FLASH in gy_c), str(spell_hand_c >= 0),
		CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH)])
	if gy_c.size() == gy0 and spell_hand_c < 0:
		print("  UNVERIFIED the control arm moved nothing: the effect never fired, so the option window was not")
		print("  UNVERIFIED answered the way this cell needs and the Necrovalley arm would measure nothing")
		get_tree().quit(2)
		return
	# FIVE cards leave the Graveyard in this arm, not four: Flash and the three HEROes are banished, and the Normal
	# Spell the effect targets goes to the hand. The previous cut asserted gy0 - 4 here and in the pristine arm,
	# which leaves one card behind that the effect actually moved, so the control printed the correct numbers
	# (gy 5->0, spell in hand) under a FAIL. The predicate was wrong, not inverted.
	var ban_c: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH)
	_check("control (no Necrovalley): Flash and the three HEROes banished, the spell to the hand, the Graveyard emptied",
		gy_c.size() == gy0 - 5 and not (FLASH in gy_c) and spell_hand_c >= 0 and ban_c == 4,
		"gy %d->%d, flash_in_gy=%s, spell_in_hand=%s, banish_pile=%d" % [
			gy0, gy_c.size(), str(FLASH in gy_c), str(spell_hand_c >= 0), ban_c])

	# ---- Necrovalley arm: put the five cards back, raise the field spell, fire the same effect again.
	for c in GY_SET:
		var li: Array = _locate(duel, 0, c)
		if int(li[0]) < 0 or int(li[0]) == CustomDuelOps.LOC_GRAVE:
			continue
		if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_GRAVE) <= 0:
			print("  UNVERIFIED could not put %d back into the Graveyard for the second arm" % c)
			get_tree().quit(2)
			return
	var gy_before: Array = _gy_card_ids(duel)
	if gy_before.size() != GY_SET.size():
		print("  UNVERIFIED the Graveyard holds %d cards for the second arm, expected %d" % [gy_before.size(), GY_SET.size()])
		get_tree().quit(2)
		return
	if not _necrovalley_up(duel):
		print("  UNVERIFIED Necrovalley could not be put face up in the field zone")
		get_tree().quit(2)
		return
	print("  PRINT necrovalley face_up=%s zone%d=%d is_necrovalley_active=%s" % [
		str(CustomDuelOps.is_face_up(duel, 0, FIELD_ZONE)), FIELD_ZONE,
		CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), str(CustomDuelOps.is_necrovalley_active(duel))])
	var ban_before: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH)
	_fire(duel)
	var gy_n: Array = _gy_card_ids(duel)
	var spell_hand_n: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, SPELL)
	var ban_after: int = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH)
	print("  PRINT necrovalley arm gy %d->%d | flash_in_gy=%s | spell_in_hand=%s | banish_pile %d->%d" % [
		gy_before.size(), gy_n.size(), str(FLASH in gy_n), str(spell_hand_n >= 0), ban_before, ban_after])

	if mode == "pristine":
		_check("pristine: the same five cards left the Graveyard with Necrovalley face up",
			gy_n.size() == gy_before.size() - 5 and not (FLASH in gy_n),
			"gy %d->%d, flash_in_gy=%s, banish_pile %d->%d" % [
				gy_before.size(), gy_n.size(), str(FLASH in gy_n), ban_before, ban_after])
		_check("pristine: the spell came to the hand, so the effect resolved without paying",
			spell_hand_n >= 0, "spell_in_hand=%s" % str(spell_hand_n >= 0))
	else:
		_check("fixed: the refused banishes left every card in the Graveyard",
			gy_n.size() == gy_before.size() and FLASH in gy_n,
			"gy %d->%d, flash_in_gy=%s" % [gy_before.size(), gy_n.size(), str(FLASH in gy_n)])
		_check("fixed: nothing was banished", ban_after == ban_before, "banish_pile %d->%d" % [ban_before, ban_after])
		_check("fixed: the spell stayed in the Graveyard", spell_hand_n < 0, "spell_in_hand=%s" % str(spell_hand_n >= 0))

	print("== FLASH COST 3269 [mode=%s] %s" % [mode, "PASS" if failed == 0 else "FAIL"])
	get_tree().quit(0 if failed == 0 else 1)
