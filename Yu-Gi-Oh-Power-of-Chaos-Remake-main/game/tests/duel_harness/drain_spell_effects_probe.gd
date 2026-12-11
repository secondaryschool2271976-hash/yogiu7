extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Skill Drain negates the effects of face-up MONSTERS. Does it also switch off an effect that belongs to a
## SPELL? It must not. Four sites in this tree do exactly that today, so a Spell's own effect stops working while
## Skill Drain is face up. This cell asserts the rule in one direction only, for every arm, with no mode variable and
## no environment switch: a Spell's effect is not negated by Skill Drain. A monster's effect still is.
##
## THE FOUR SITES, read on this tree (release/1.4.1 at 61492c73, duel_harness.gd md5
## bb19027a93bb2f884afe7e7eb3e6c76c, custom_duel_ops.gd a63d39a1):
##
##   #  site                                            card whose effect dies          reader
##   1  custom_effects_horus.gd:399   ks_protects      King's Sarcophagus 3400 (Field) destroy_zone -> ks_protects
##                                    returns false on drain before it reads anything
##   2  custom_duel_ops.gd:2715       the drain gate   King's Sarcophagus 3400         native_effect_destroy_blocked
##                                    returns before ks_protects_native is asked at :2728
##   3  custom_ojama.gd:171           the drain term   Ojamagic 3255 (Spell)           CustomOjama.ojamagic_sent_to_gy
##                                    returns before the search
##   4  custom_effects_monsters_2.gd:4049 the not-is_skill_drain_active term
##                                    Pandemonium 3078 (Field)                     the Pandemonium branch of on_destroyed
##
## Site 4 is at :4049 on this tree. The spec this cell was written from says :3998, which is where the term sat on an
## earlier cut; the branch is now further down the function. Grep the term, not the line.
##
## Sites 1 and 2 are the same card on two paths: a fix at horus.gd:399 alone leaves native removal still killing the
## same monster, which is why both arms exist.
##
## EXPECTED LADDER, measured, not assumed:
##   today                        four red: arms 1, 3, 5, 7
##   + sites 1 and 2 fixed        two red:  arms 5 and 7
##   + all four sites fixed       ten green, arms 8 and 9 included
## Even arms are the no-drain controls and are green at every step. If a control is red, the control is measuring the
## wrong thing: stop and read it rather than the test.
##
## SITE 5, THE TRUE SUN GOD 3407 (arms 10-14): a different shape from the four above. The effect is not a protection
## flag, it is a RETURN VALUE the attack legality check consumes - CustomEffectsHorus.blocks_attack, read from
## CustomCardEffects.can_attack at :1559 - which is why a grep for Spell-written flags never found it. 3407 is a Spell
## (type_id 22) and is_skill_drain_active is a bare question about the duel with no side and no effect type, so the
## gate at horus.gd:676-677 switched the restriction off for BOTH players the moment anyone flipped Skill Drain: a
## monster Special Summoned this turn attacked with the Spell still face up. The fix is the deletion of those two
## lines, and a deletion is the one fix that cannot be checked by reading it afterwards, which is why 12, 13 and 14
## each fail a different overshoot - blocking every monster, blocking with no 3407 on the field, or losing the printed
## Ra exception.
##
## THE "SPECIAL SUMMONED THIS TURN" STATE COMES FROM THE ENGINE. ss_turn_hist is written by the "special" branch of
## on_summon_or_flip, which special_summon_from_pile reaches, so the arms Special Summon through the real path and the
## history appears. Nothing here pokes that flag: a cell that wrote it by hand would keep passing after the engine
## stopped recording it.
##
## ARM 13 WAS WRONG IN ITS FIRST CUT, and it is recorded here because it is the arm that carries the weight. It was
## built with no Skill Drain on the board at all - the placement was skipped along with 3407 - so it measured a CLEAN
## board and would have passed a fix that blocked every monster, which is the exact overshoot it exists to catch. It
## was caught by reading the PRINT line (drain=true next to is_skill_drain_active=false) rather than the verdict: the
## arm was green and measuring nothing. Every board except arm 11's control now carries the drain, and the drain's
## presence is asserted rather than assumed.
##
## ARM 12 IS THE READ AND NOT THE WRITE, and that is a deliberate, reported substitution: the harness has no Normal
## Summon primitive, so 2686 is Special Summoned and then the engine's own turn counter is advanced
## (CustomDuelOps.advance_turn_counter_net), which makes it a monster that did NOT arrive this turn. That is the same
## board the arm needs for its purpose - it fails any fix that blocks every monster while 3407 is up - but it measures
## the "this turn" read, not a Normal Summon's write.

## ARMS 8 AND 15 ARE A PAIR, AND ARM 8 WAS WRONG IN ITS FIRST CUT. It read "Ojama Blue's own effect stays negated
## under drain" and called itself the MONSTER control, which made a patch that removes the gate look like a sweep. The
## card reads "When this card is destroyed by battle and sent to the GY: You can add 2 Ojama cards..." - it is in the
## Graveyard when the effect applies, so it is not a face-up monster and Skill Drain cannot negate it (class C2). Arm 8
## now asserts the add UNDER drain and arm 15 is the same board without drain, so the pair proves the effect works at
## all and the gate is gone. The class's real monster control is elsewhere: 3187 clause 1 at
## custom_effects_monsters_2.gd:2717 keeps its gate because that trigger resolves while the card is face up, and
## drain_offfield_trigger_probe arm 13 (2633 Sengenjin Wakes under drain) must stay gated. Arm 9 isolates arm 0/1: the
## same destroy with no Sarcophagus on the board must go through, so the protection measured in arms 0 and 1 comes from
## the Spell and not from the monster.
##
## WHAT THIS CELL DOES NOT MEASURE: the targeting halves of any clause, and any Spell whose effect arrives by a path
## this cell does not call.
##
## ARM 6/7 WINDOWS: Pandemonium's add is optional and its pick opens the engine's list. A headless cell is the
## "nobody to ask" case, where choose_pile_then keeps the scored pick, so each arm runs the duel to idle before
## reading the hand and asserts on the hand DELTA rather than on a window. If a window does block in this build, that
## is a finding about the harness and gets reported; the assertion is not weakened to accommodate it.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/drain_spell_effects_probe.tscn -- --data=<pack>

const SKILL_DRAIN := 2644
const HORUS := 2593        # Horus the Black Flame Dragon LV8: name matches "horus", which is what horus_zone tests.
                           # NOT 2592: that one gets spell_immune (custom_effects_monsters_1.gd:3062) and would
                           # confound every arm, because the monster itself would then block the destroy.
const SARCO := 3400        # King's Sarcophagus: the Spell whose protection is switched off
const RAIZEKI := 336       # a native Spell in CustomEffectsHorus.NATIVE_NONTARGET_REMOVERS, required by ks_protects_native
const OJAMAGIC := 3255     # the Spell whose trigger is switched off
const OJAMA_GREEN := 2999
const OJAMA_YELLOW := 3177
const OJAMA_BLACK := 3178
const PANDEMONIUM := 3078  # the Field Spell whose trigger is switched off
const BLACK_SKULL := 2694  # an Archfiend, Level 9, destroyed by a card effect: what fires Pandemonium
const VILEPAWN := 3058     # Level 2 Archfiend in the Deck
const SHADOW_TAMER := 2728 # Level 3 Archfiend in the Deck
const OJAMA_BLUE := 3252   # the MONSTER control: its own effect must stay negated under Skill Drain
const SUN_GOD := 3407      # The True Sun God: a FIELD SPELL whose restriction the drain gate switched off
const XHEAD := 2686        # X-Head Cannon: a plain Normal-summonable monster, the attacker in every arm of this family
const RA_MONSTER := 2501   # The Winged Dragon of Ra: the printed exception, and the id blocks_attack compares
const SETTLE := 1500

var failed := 0
var aborted := false
var _pand_control_ok := false   # arm 6 measured Pandemonium's add; arm 7 is only graded when it did


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


## A board this cell cannot build is UNVERIFIED (exit 2), never a red arm: a red arm means the rule was measured and
## failed, and an arm that could not be built measured nothing.
func _unverified(why: String) -> void:
	# quit() is DEFERRED in Godot, so calling it and carrying on ran the remaining arms on a board that was never
	# built and reported their results as reds. The flag stops the arm at the call site and the verdict exits 2.
	print("  UNVERIFIED %s" % why)
	aborted = true


func _locate(duel, p: int, cid: int) -> Array:
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_FUSION]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p, loc, cid)
		if i >= 0:
			return [loc, i]
	return [-1, -1]


## One duel per arm: p0's deck is the filler plus whatever this arm names, so the opening draw takes fillers off the
## front and the named cards stay where the arm expects them.
func _duel(data: String, p0_extra: Array, p1_extra: Array = []) -> Variant:
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	for c in p0_extra:
		mainc.append(int(c))
	var oppc := _filler()
	for c in p1_extra:
		oppc.append(int(c))
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)
	return duel


func _summon(duel, p: int, cid: int) -> int:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return -1
	# ignore_conditions: 2593 prints "must be Special Summoned by Horus LV6's effect", which this cell is not doing -
	# it is placing the board, not performing the summon.
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p, int(li[0]), int(li[1]), p, true, false, -1, true)
	duel.run_until_idle(SETTLE)
	return z


func _place_st(duel, cid: int) -> int:
	return _place_st_p(duel, 0, cid)


## Side-aware: arms 10-14 put Skill Drain on p1's side on purpose, because the defect is that
## is_skill_drain_active is asked as a bare question about the duel - the opponent flipping it switches off a Spell
## that is not theirs, which is the whole shape of site 5.
func _place_st_p(duel, p: int, cid: int) -> int:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return -1
	if int(li[0]) != CustomDuelOps.LOC_HAND:
		if CustomDuelOps.move_pile_card(duel, p, int(li[0]), int(li[1]), p, CustomDuelOps.LOC_HAND) <= 0:
			return -1
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return -1
	var z: int = CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true)
	if z < 0:
		return -1
	if CustomDuelOps.zone_id(duel, p, z) != cid or not CustomDuelOps.is_face_up(duel, p, z):
		return -1
	return z


func _to_hand(duel, p: int, cid: int) -> bool:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) == CustomDuelOps.LOC_HAND:
		return true
	return CustomDuelOps.move_pile_card(duel, p, int(li[0]), int(li[1]), p, CustomDuelOps.LOC_HAND) > 0


func _to_grave(duel, p: int, cid: int) -> bool:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) == CustomDuelOps.LOC_GRAVE:
		return true
	return CustomDuelOps.move_pile_card(duel, p, int(li[0]), int(li[1]), p, CustomDuelOps.LOC_GRAVE) > 0


func _hand_ids(duel, p: int) -> Array:
	var out: Array = []
	var n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	for i in n:
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)))
	return out


## Multiset difference: what the hand gained, by id. The delta and not the count, because the opening draw already put
## fillers in every hand and a bare count proves only that a number changed.
func _delta(before: Array, after: Array) -> Array:
	var rest: Array = before.duplicate()
	var gained: Array = []
	for cid in after:
		var at: int = rest.find(cid)
		if at >= 0:
			rest.remove_at(at)
		else:
			gained.append(cid)
	return gained


## Both cards the Ojama Blue add must be "Ojama" cards: the clause names the archetype, so a filler id in the hand
## delta would mean the arm measured a draw and not the effect.
func _all_ojama(duel, ids: Array) -> bool:
	# find_pile_index_by_id returns a POSITION IN THE PILE, and is_ojama_card takes a CARD INDEX: passing the position
	# straight through read a different card (or an empty slot) and returned false. Measured 2026-12-10 on ship's run:
	# the arm printed hand=[3178, 2999] - two Ojama cards, exactly what it asks for - and then failed its own check, so
	# arm 8's expected red had no working control behind it. pile_idx converts the position to the card index.
	for cid in ids:
		var pos: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, int(cid))
		if pos < 0:
			print("  PRINT _all_ojama: %d is not in the hand" % int(cid))
			return false
		var idx: int = CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_HAND, pos)
		if not CustomOjama.is_ojama_card(duel, idx):
			print("  PRINT _all_ojama: hand position %d holds %d, which is_ojama_card refuses" % [pos, CustomDuelOps.raw_id(duel, idx)])
			return false
	return true


## The state a destroy-by-a-Spell path leaves behind. ks_protects refuses when nothing names an effect, so every
## destroy arm sets this: the protection is measured as a Spell's grant, which is what the rule is about.
func _effect_state(duel) -> void:
	var st: Dictionary = CustomDuelOps.state(duel)
	st["effect_source"] = "spell"
	st["effect_source_p"] = 1
	st["effect_targeted"] = false
	st["native_src"] = {"p": 1, "type": 0x16, "cid": RAIZEKI}


## Drain, when the arm wants it, placed last and checked: an arm that believes it has Skill Drain and does not is
## measuring the wrong board.
func _maybe_drain(duel, with_drain: bool, arm: int) -> void:
	if with_drain:
		if _place_st(duel, SKILL_DRAIN) < 0:
			_unverified("arm %d: Skill Drain 2644 could not be placed" % arm)
			if aborted:
				return
		duel.run_until_idle(SETTLE)
	if CustomDuelOps.is_skill_drain_active(duel) != with_drain:
		_unverified("arm %d: is_skill_drain_active=%s, wanted %s" % [arm, str(CustomDuelOps.is_skill_drain_active(duel)), str(with_drain)])
		if aborted:
			return


## Arms 0/1 and 2/3: King's Sarcophagus protects a face-up Horus from a non-targeting card effect. `path` picks the
## reader: "zone" is destroy_zone (site 1), "native" is native_effect_destroy_blocked (site 2).
func _sarc_arm(data: String, path: String, with_drain: bool, arm: int) -> void:
	var d = _duel(data, [HORUS, SARCO, SKILL_DRAIN, RAIZEKI])
	var z: int = _summon(d, 0, HORUS)
	if z < 0 or CustomDuelOps.zone_id(d, 0, z) != HORUS or not CustomDuelOps.is_face_up(d, 0, z):
		_unverified("arm %d: Horus 2593 could not be placed face up" % arm)
		if aborted:
			return
	if _place_st(d, SARCO) < 0:
		_unverified("arm %d: King's Sarcophagus 3400 could not be placed" % arm)
		if aborted:
			return
	d.run_until_idle(SETTLE)
	if not CustomDuelOps.has_faceup_id(d, 0, SARCO):
		_unverified("arm %d: King's Sarcophagus is not face up after placement" % arm)
		if aborted:
			return
	_maybe_drain(d, with_drain, arm)
	_effect_state(d)
	var held: bool = false
	if path == "native":
		held = CustomDuelOps.native_effect_destroy_blocked(d, 0, z, RAIZEKI)
	else:
		var destroyed: bool = CustomDuelOps.destroy_zone(d, 0, z, false)
		d.run_until_idle(SETTLE)
		var gone: bool = CustomDuelOps.zone_idx(d, 0, z) == 0
		# Consistent means destroyed and gone agree: refused (false/false) or removed (true/true). A destroy that
		# reports true while the zone still holds the card, or false while the card is gone, is the instrument
		# disagreeing with the board, and that is a failure of the cell rather than of the rule.
		if destroyed != gone:
			print("  FAIL arm%d destroy_zone disagrees with the board (destroyed=%s gone=%s)" % [arm, str(destroyed), str(gone)])
			failed += 1
		held = not destroyed
	print("  PRINT arm%d King's Sarcophagus 3400 vs Horus 2593, path=%s drain=%s held=%s" % [arm, path, str(with_drain), str(held)])
	_check("arm%d Sarcophagus still protects under drain=%s" % [arm, str(with_drain)], held, "held=%s want=true" % str(held))


## Arms 4/5: Ojamagic 3255 sent from the hand to the GY adds one each of the three Ojamas. No prompt: the three cards
## are named, so the only thing that can stop it is the gate.
func _ojamagic_arm(data: String, with_drain: bool, arm: int) -> void:
	var d = _duel(data, [OJAMAGIC, OJAMA_GREEN, OJAMA_YELLOW, OJAMA_BLACK, SKILL_DRAIN])
	if not _to_hand(d, 0, OJAMAGIC):
		_unverified("arm %d: Ojamagic 3255 could not be put in hand" % arm)
		if aborted:
			return
	d.run_until_idle(SETTLE)
	_maybe_drain(d, with_drain, arm)
	var before: Array = _hand_ids(d, 0)
	CustomOjama.ojamagic_sent_to_gy(d, 0, CustomDuelOps.LOC_HAND)
	d.run_until_idle(SETTLE)
	var after: Array = _hand_ids(d, 0)
	var gained: Array = _delta(before, after)
	print("  PRINT arm%d Ojamagic 3255 from hand drain=%s hand=%s" % [arm, str(with_drain), str(gained)])
	var one_each: bool = gained.count(OJAMA_GREEN) == 1 and gained.count(OJAMA_YELLOW) == 1 and gained.count(OJAMA_BLACK) == 1 and gained.size() == 3
	_check("arm%d Ojamagic adds one each of 2999/3177/3178 under drain=%s" % [arm, str(with_drain)], one_each, "hand=%s" % str(gained))


## Arms 6/7: Pandemonium 3078, an Archfiend destroyed by an effect (not by battle) adds a lower-Level Archfiend from
## the Deck. The destroyed card's Level is read from the GY pile, so 2694 has to be there before the call.
func _pandemonium_arm(data: String, with_drain: bool, arm: int) -> void:
	var d = _duel(data, [PANDEMONIUM, BLACK_SKULL, VILEPAWN, SHADOW_TAMER, SKILL_DRAIN])
	if _place_st(d, PANDEMONIUM) < 0:
		_unverified("arm %d: Pandemonium 3078 could not be placed" % arm)
		if aborted:
			return
	if not _to_grave(d, 0, BLACK_SKULL):
		_unverified("arm %d: Black Skull Dragon 2694 could not be put in the GY" % arm)
		if aborted:
			return
	d.run_until_idle(SETTLE)
	if not CustomDuelOps.has_faceup_id(d, 0, PANDEMONIUM):
		_unverified("arm %d: Pandemonium is not face up after placement" % arm)
		if aborted:
			return
	_maybe_drain(d, with_drain, arm)
	var before: Array = _hand_ids(d, 0)
	# THE OPTIONAL IS ANSWERED, not left to the UI. Headless Godot declines every optional prompt, so the first run of
	# this pair reported hand=[] in BOTH directions - with the drain off - which is a fixture reading its own silence,
	# not a verdict about the gate. The same network hook the rest of the harness uses answers it (measured 2026-12-10:
	# this is the fix for that pair, not a change to the assertion).
	var mode: int = int(d.game_mode)
	d.game_mode = DuelBase.GAME_NETWORK
	CustomDuelOps.net_test_hook = func(_kind: String, _text: String, _extra: Dictionary) -> Dictionary:
		return {"yes": true, "val": 0}
	CustomEffectsMonsters2.on_destroyed(d, 0, BLACK_SKULL, false, true, -1)
	d.run_until_idle(SETTLE)
	CustomDuelOps.net_test_hook = Callable()
	d.game_mode = mode
	var after: Array = _hand_ids(d, 0)
	var gained: Array = _delta(before, after)
	print("  PRINT arm%d Pandemonium 3078, Archfiend 2694 destroyed by effect drain=%s hand=%s" % [arm, str(with_drain), str(gained)])
	if not with_drain and gained.is_empty():
		# The add is the player's pick from the Deck (choose_pile_then opens the engine's list). If the no-drain arm
		# still gains nothing, the list is what stopped it and this cell cannot answer a list from a direct call: the
		# tree's own comment at that branch says choose_pile_then "keeps the scored pick only when there is nobody to
		# ask", and this run is the measurement that says otherwise in this build. Reported as a harness finding, not
		# weakened into a green.
		_unverified("arm %d: Pandemonium's add did not happen even with no drain, so the list window is what stopped it (harness finding, not a gate verdict)" % arm)
		return
	var ok: bool = gained.size() == 1 and int(gained[0]) in CustomDuelOps.ARCHFIEND_IDS
	var detail: String = "hand=%s" % str(gained)
	if ok:
		var hi: int = CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_HAND, int(gained[0]))
		var lv: int = CustomDuelOps.monster_level(d, CustomDuelOps.pile_idx(d, 0, CustomDuelOps.LOC_HAND, hi)) if hi >= 0 else -1
		ok = lv >= 0 and lv < 9
		detail = "hand=%s level=%d" % [str(gained), lv]
	_check("arm%d Pandemonium adds one lower-Level Archfiend under drain=%s" % [arm, str(with_drain)], ok, detail)
	if not with_drain and ok:
		_pand_control_ok = true


## Arms 8/15: Ojama Blue 3252 destroyed by battle is a Graveyard trigger (class C2): the card is in the GY when the
## effect applies, so Skill Drain cannot reach it. Arm 8 is the claim under drain, arm 15 the same board without it.
func _blue_arm(data: String, with_drain: bool, arm: int) -> void:
	var d = _duel(data, [OJAMA_BLUE, OJAMA_GREEN, OJAMA_YELLOW, OJAMA_BLACK, SKILL_DRAIN])
	if not _to_grave(d, 0, OJAMA_BLUE):
		_unverified("arm %d: Ojama Blue 3252 could not be put in the GY" % arm)
		if aborted:
			return
	d.run_until_idle(SETTLE)
	_maybe_drain(d, with_drain, arm)
	var before: Array = _hand_ids(d, 0)
	# Same missing answer as Pandemonium's arm: the two adds are offered, headless declines, and the arm read hand=[]
	# with the drain OFF. The off-field probe's own 3252 board answers the prompt and moves two, which is what pointed
	# at the fixture rather than the gate.
	var mode: int = int(d.game_mode)
	d.game_mode = DuelBase.GAME_NETWORK
	CustomDuelOps.net_test_hook = func(_kind: String, _text: String, _extra: Dictionary) -> Dictionary:
		return {"yes": true, "val": 0}
	CustomOjama.on_destroyed(d, 0, OJAMA_BLUE, true)
	d.run_until_idle(SETTLE)
	CustomDuelOps.net_test_hook = Callable()
	d.game_mode = mode
	var after: Array = _hand_ids(d, 0)
	var gained: Array = _delta(before, after)
	print("  PRINT arm%d Ojama Blue 3252 destroyed by battle drain=%s hand=%s" % [arm, str(with_drain), str(gained)])
	var two_ojama: bool = gained.size() == 2 and _all_ojama(d, gained)
	_check("arm%d Ojama Blue adds two Ojama cards under drain=%s" % [arm, str(with_drain)], two_ojama, "hand=%s want two Ojama cards" % str(gained))


## Arm 9: the isolation control. Same destroy as arms 0/1, no Sarcophagus on the board, no drain: the monster must go.
func _isolation_arm(data: String, arm: int) -> void:
	var d = _duel(data, [HORUS, SARCO, SKILL_DRAIN])
	var z: int = _summon(d, 0, HORUS)
	if z < 0 or CustomDuelOps.zone_id(d, 0, z) != HORUS:
		_unverified("arm %d: Horus 2593 could not be placed" % arm)
		if aborted:
			return
	d.run_until_idle(SETTLE)
	if CustomDuelOps.has_faceup_id(d, 0, SARCO) or CustomDuelOps.has_faceup_id(d, 1, SARCO):
		_unverified("arm %d: a King's Sarcophagus is on the board, so this arm would not isolate anything" % arm)
		if aborted:
			return
	if CustomDuelOps.is_skill_drain_active(d):
		_unverified("arm %d: Skill Drain is active on a no-drain arm" % arm)
		if aborted:
			return
	_effect_state(d)
	var destroyed: bool = CustomDuelOps.destroy_zone(d, 0, z, false)
	d.run_until_idle(SETTLE)
	var gone: bool = CustomDuelOps.zone_idx(d, 0, z) == 0
	var held: bool = not destroyed
	print("  PRINT arm%d Horus 2593 with NO Sarcophagus, no drain held=%s gone=%s" % [arm, str(held), str(gone)])
	_check("arm%d without the Sarcophagus the destroy goes through" % arm, not held and gone, "held=%s gone=%s" % [str(held), str(gone)])


## Arms 10-14: The True Sun God 3407. `board` says what is on the table:
##   "ss_drain"    3407 face up, 2686 Special Summoned this turn, Skill Drain on p1   (arm 10, the bug)
##   "ss"          the same without Skill Drain                                        (arm 11, the control)
##   "prior_drain" 3407 face up, 2686 arrived on an earlier turn, Skill Drain on p1    (arm 12)
##   "no_spell"    2686 Special Summoned this turn, Skill Drain, NO 3407               (arm 13)
##   "ra_drain"    3407 face up, 2501 Ra Special Summoned this turn, Skill Drain       (arm 14)
## `want_can` is the player-visible answer. `want_blocks` is the function-level answer for the two arms that assert
## it (-1 means this arm does not assert it), so a failure names the function rather than only the symptom.
func _sun_god_arm(data: String, board: String, arm: int, want_can: bool, want_blocks: int) -> void:
	var monster: int = RA_MONSTER if board == "ra_drain" else XHEAD
	var d = _duel(data, [SUN_GOD, XHEAD, RA_MONSTER], [SKILL_DRAIN])
	if board != "no_spell":
		if _place_st(d, SUN_GOD) < 0:
			_unverified("arm %d: The True Sun God 3407 could not be placed" % arm)
			if aborted:
				return
		d.run_until_idle(SETTLE)
		if not CustomDuelOps.has_faceup_id(d, 0, SUN_GOD):
			_unverified("arm %d: 3407 is not face up after placement" % arm)
			if aborted:
				return
	var li: Array = _locate(d, 0, monster)
	if int(li[0]) < 0:
		_unverified("arm %d: %d could not be found in p0's piles" % [arm, monster])
		if aborted:
			return
	var z: int = CustomDuelOps.special_summon_from_pile(d, 0, int(li[0]), int(li[1]), 0, true, false, -1, true)
	d.run_until_idle(SETTLE)
	if z < 0 or CustomDuelOps.zone_id(d, 0, z) != monster:
		_unverified("arm %d: %d could not be Special Summoned" % [arm, monster])
		if aborted:
			return
	var hist: Variant = CustomDuelOps.zflags(d, 0, z).get("ss_turn_hist", null)
	if not (hist is Array) or not (CustomDuelOps.turn_number(d) in hist):
		_unverified("arm %d: the summon path did not record this turn in ss_turn_hist (%s)" % [arm, str(hist)])
		if aborted:
			return
	if board == "prior_drain":
		# The raw counter starts at 0 and turn_number() floors it at 1, so one increment changes nothing: advance
		# until the number blocks_attack compares has actually moved past the summon turn.
		var moved: bool = false
		for _i in 4:
			CustomDuelOps.advance_turn_counter_net(d)
			d.run_until_idle(SETTLE)
			if not (CustomDuelOps.turn_number(d) in (hist as Array)):
				moved = true
				break
		if not moved:
			_unverified("arm %d: the turn counter never left the summon turn, so this arm would still be 'this turn'" % arm)
			if aborted:
				return
			if aborted:
				return
	# Every board except arm 11's control carries Skill Drain, including arm 13, which has no 3407: that arm exists to
	# fail a fix that blocks with no Spell on the field, and a board without the drain would not test it at all.
	if board != "ss":
		if _place_st_p(d, 1, SKILL_DRAIN) < 0:
			_unverified("arm %d: Skill Drain 2644 could not be placed on p1's side" % arm)
			if aborted:
				return
		d.run_until_idle(SETTLE)
	var want_drain: bool = board != "ss"
	if CustomDuelOps.is_skill_drain_active(d) != want_drain:
		_unverified("arm %d: is_skill_drain_active=%s, wanted %s" % [arm, str(CustomDuelOps.is_skill_drain_active(d)), str(want_drain)])
		if aborted:
			return
	var can: bool = CustomCardEffects.can_attack(d, 0, z, monster)
	var blocks: bool = CustomEffectsHorus.blocks_attack(d, 0, z)
	print("  PRINT arm%d %s drain=%s can_attack=%s blocks_attack=%s" % [arm, board, str(want_drain), str(can), str(blocks)])
	_check("arm%d (%s) can_attack=%s" % [arm, board, str(want_can)], can == want_can, "can_attack=%s want=%s" % [str(can), str(want_can)])
	if want_blocks >= 0:
		_check("arm%d (%s) blocks_attack=%s" % [arm, board, str(bool(want_blocks))], blocks == bool(want_blocks), "blocks_attack=%s want=%s" % [str(blocks), str(bool(want_blocks))])


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		print("  UNVERIFIED no --data=<pack> on the command line")
		get_tree().quit(2)
		return
	print("== drain vs spell effects")

	_sarc_arm(data, "zone", false, 0)
	_sarc_arm(data, "zone", true, 1)
	_sarc_arm(data, "native", false, 2)
	_sarc_arm(data, "native", true, 3)
	_ojamagic_arm(data, false, 4)
	_ojamagic_arm(data, true, 5)
	# Arm 6 first, and arm 7 only if arm 6 measured the add. Without the control the drain arm is not a finding: it would
	# report the picker's silence as a red about the gate. If arm 6 cannot measure, the Pandemonium gate is UNMEASURED
	# and every census row must say so.
	_pandemonium_arm(data, false, 6)
	if _pand_control_ok:
		_pandemonium_arm(data, true, 7)
	else:
		print("  UNVERIFIED arm 7 not graded: its control arm 6 could not measure the add, so the Pandemonium 3078 gate stays UNMEASURED")
	_blue_arm(data, true, 8)
	_isolation_arm(data, 9)

	# Site 5. Arms 12, 13 and 14 are the ones that fail a fix which overshoots: a fix that blocks every monster, a fix
	# that blocks with no 3407 on the field, and a fix that loses the printed Ra exception.
	_sun_god_arm(data, "ss_drain", 10, false, 1)
	_sun_god_arm(data, "ss", 11, false, -1)
	_sun_god_arm(data, "prior_drain", 12, true, 0)
	_sun_god_arm(data, "no_spell", 13, true, -1)
	_sun_god_arm(data, "ra_drain", 14, true, -1)
	# Arm 15: the no-drain half of the Ojama Blue pair (arm 8). Without it arm 8 could pass on a card that never adds.
	_blue_arm(data, false, 15)

	print("== DRAIN SPELL EFFECTS %s" % ("UNVERIFIED" if aborted else ("PASS" if failed == 0 else "FAIL")))
	get_tree().quit(2 if aborted else (0 if failed == 0 else 1))
