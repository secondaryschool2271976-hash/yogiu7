extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Skill Drain 2644 prints "Negate the effects of all face-up monsters while they are face-up on the field
## (but their effects can still be activated)". It reaches face-up MONSTERS. A Spell or Trap is not a monster, so a
## card rule that belongs to a Spell keeps working while Skill Drain is face up - and a monster's rule keeps dying.
## This cell measures both directions in the same run, because a fix that deletes drain tests wholesale passes every
## Spell arm below and breaks the monster guard at the bottom.
##
## THE FOUR SITES THIS CELL CARRIES, re-derived by function at release/1.4.1 64b0bc38 (not from the census's line
## numbers, which are 60 to 400 lines stale):
##
##   #  site                                          card whose effect is switched off        printed text
##   1  custom_duel_ops.gd   extra_deck_locked        The Seal of Orichalcos 3915 (Field)      "You cannot Special
##                                                                                             Summon monsters from
##                                                                                             the Extra Deck."
##   2  custom_duel_ops.gd   orichalcos_destroy_protect  The Seal of Orichalcos 3915           "Once per turn, this
##                                                                                             card cannot be destroyed
##                                                                                             by card effects."
##   3  custom_effects_monsters_1.gd  on_millennium_chain  Fiend Reflection of the Millennium   "If your opponent
##                                                        2578 (as a Continuous Spell)         activates a card or
##                                                                                             effect, while this card
##                                                                                             is a Continuous Spell:
##                                                                                             You can Special Summon
##                                                                                             this card"
##   4  custom_duel_ops.gd   _rod_of_silence_on_target   Rod of Silence - Kay'est 3081 (Equip)  "Negate other Spell
##                                                                                             effects that target the
##                                                                                             equipped monster, and
##                                                                                             if you do, destroy that
##                                                                                             Spell Card."
##
## All four are Spell rules, so all four must hold with Skill Drain face up, and all four currently return early.
## THE FIX IS A DELETION AT EACH SITE and this cell is what a deletion has to be checked against: a deletion cannot be
## checked by reading it afterwards.
##
## EVERY ARM THAT MUST MOVE CARRIES ITS OWN CONTROL, taken with no Skill Drain on the board, and every arm that must
## HOLD carries a negative control that shows the board could have gone the other way. A "nothing happened" assertion
## with no negative control is a cell that passes when the fixture is broken.
##
## SKILL DRAIN SITS ON THE OPPONENT'S SIDE in every arm (p1). The defect is that is_skill_drain_active is a bare
## question about the duel, so it is the opponent's card that must not switch off p0's Spell; putting the drain on
## p0's own side would let a side-aware fix pass while the bare question stayed.
##
## ARMS 12 AND 13 ARE THE GUARD, and they are the arms that fail if a fix deletes drain gates wholesale: Spirit of the
## Pot of Greed 3093 is a MONSTER whose effect triggers when a Spell resolves, and custom_effects_monsters_2.gd
## on_spell_resolved gates it. That gate is CORRECT and stays - the function is named for the trigger's source, not for
## the card that owns the effect, which is why it was listed as a Spell site in the census and is not one. Arm 12
## asserts the extra draw does NOT happen under Skill Drain; arm 13 asserts it does without.
##
## EXPECTED LADDER, on the tree, not assumed:
##   before the patch   arms 1, 4, 7 and 10 red (the Spell's rule is switched off); 2, 3, 5, 6, 8, 9, 11, 12, 13 green
##   after the patch    all thirteen green
##
## HOW THE YES IS GIVEN (arms 7-9): 2578's summon is optional and headless Godot declines every optional prompt, so a
## cell that only calls the hook would read the No branch and report "nothing moved" for a branch that ran. The duel
## is put in network mode and CustomDuelOps.net_test_hook answers yes, the same path the harness uses for its
## NET_DESTROYED op, and every prompt is printed so an arm that moved because of a different prompt is visible.
##
## NOT MEASURED: the Seal's ATK bonus, its attack-targeting clause, its "destroy all Special Summoned monsters you
## control" on activation, the once-per-duel activation limit, 2601's own second clause, and every other gate in the
## tree. The four sites here are the Spell-sourced ones the census named.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/drain_spell_owned_probe.tscn -- --data=<pack>

const SKILL_DRAIN := 2644
const SEAL := 3915          # The Seal of Orichalcos: a FIELD Spell, the card behind sites 1 and 2
const ROD := 3081           # Rod of Silence - Kay'est: an EQUIP Spell, site 4
const MILLENNIUM := 2578    # Fiend Reflection of the Millennium, in its face-up Continuous Spell form, site 3
const POT_SPIRIT := 3093    # Spirit of the Pot of Greed: the MONSTER guard (arms 12 and 13)
const FUSION_MON := 3211    # Magma Neos: a Fusion Monster, the card the Extra Deck lock has to refuse
const PLAIN_SPELL := 2522   # Brain Control: a Normal Spell, the card the Rod negates and destroys
const PLAIN_MON := 2686     # X-Head Cannon: a plain monster to equip the Rod to
const SETTLE := 1500

var failed := 0
var aborted := false
var asks: Array = []
## Why the last _board() call returned null, printed with the arm that bailed.
var _board_why := ""


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


## A board this cell cannot build is UNVERIFIED (exit 2), never a red arm: a red arm means the rule was measured and
## failed, and an arm that could not be built measured nothing.
func _unverified(why: String) -> void:
	# THE CAUSE GOES ON THE LINE. A bare "could not be built" is an instrument hiding its own defect: nine arms bailed
	# here and the log said nothing about why, so the arm read as a mystery rather than as a broken board builder.
	if _board_why != "":
		print("  UNVERIFIED %s :: %s" % [why, _board_why])
	else:
		print("  UNVERIFIED %s" % why)
	aborted = true


func _yes_hook() -> void:
	asks.clear()
	CustomDuelOps.net_test_hook = func(kind: String, text: String, _extra: Dictionary) -> Dictionary:
		asks.append("%s:%s" % [kind, text.substr(0, 48)])
		return {"yes": true, "val": 0}


func _hook_off() -> void:
	CustomDuelOps.net_test_hook = Callable()


func _locate(duel, p: int, cid: int) -> Array:
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_FUSION]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p, loc, cid)
		if i >= 0:
			return [loc, i]
	return [-1, -1]


## One duel per arm. The deck is 40 filler Traps plus whatever this arm names, so a named card is never a filler and
## a deck search cannot satisfy itself by accident.
func _duel(data: String, p0_extra: Array, p1_extra: Array = [], p0_fusion: Array = []) -> Variant:
	var mainc := _filler()
	for c in p0_extra:
		mainc.append(int(c))
	var oppc := _filler()
	for c in p1_extra:
		oppc.append(int(c))
	var p0_fus := PackedInt32Array()
	for c in p0_fusion:
		p0_fus.append(int(c))
	var duel: Duel = Duel.create(data, "yugi")
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": p0_fus},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)
	return duel


## The board every arm starts from: Skill Drain face up on p1, asserted rather than assumed. A board where the drain
## did not arrive is not a board with no drain - it is a board that measures nothing, so it bails.
func _board(data: String, with_drain: bool, p0_extra: Array) -> Variant:
	_board_why = ""
	var all: Array = p0_extra.duplicate()
	# SKILL DRAIN IS DEALT TO THE SIDE THAT HAS TO HOLD IT. It used to be appended to p0's deck and then placed on p1,
	# so _locate(duel, 1, SKILL_DRAIN) never found it and every drained arm bailed with "could not be built" and no
	# cause. The card belongs to p1: the arm asks whether p1's Skill Drain negates p0's Spell.
	var drain_side: Array = [SKILL_DRAIN] if with_drain else []
	# THE EXTRA DECK IS SEEDED WITH THE FUSION THE ARM SUMMONS. It was left empty, so arms 1-3 could never find 3211 in
	# LOC_FUSION and bailed at their own check - the second of the two causes behind nine silent bails.
	var p0_fus: Array = [FUSION_MON] if p0_extra.has(FUSION_MON) else []
	var duel: Variant = _duel(data, all, drain_side, p0_fus)
	if duel == null:
		_board_why = "Duel.create/start_normal returned null (p0 extras %s)" % str(p0_extra)
		return null
	if with_drain:
		if _place_st_p(duel, 1, SKILL_DRAIN) < 0:
			_board_why = "Skill Drain (2644) would not set face up in p1's S/T zone; _locate(p1) reads %s" % str(_locate(duel, 1, SKILL_DRAIN))
			return null
		duel.run_until_idle(SETTLE)
	if CustomDuelOps.is_skill_drain_active(duel) != with_drain:
		_board_why = "is_skill_drain_active() reads %s, wanted %s" % [str(CustomDuelOps.is_skill_drain_active(duel)), str(with_drain)]
		return null
	# A second blanket gate on the board would make the arm measure that gate instead of Skill Drain.
	for other in [3400, 3004, 2846, 2619, 2576]:
		if CustomDuelOps.has_faceup_id(duel, 0, other) or CustomDuelOps.has_faceup_id(duel, 1, other):
			_board_why = "a second blanket gate (%d) is face up on the board, so this arm would measure that gate" % other
			return null
	return duel


func _summon(duel, p: int, cid: int) -> int:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return -1
	# ignore_conditions: this cell places a board, it does not perform the summon the card's text names.
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p, int(li[0]), int(li[1]), p, true, false, -1, true)
	duel.run_until_idle(SETTLE)
	return z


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


## What an arm is allowed to move: pile counts per side and the card id in each monster zone. No LP, so a burn effect
## firing elsewhere cannot be mistaken for this branch running.
func _snapshot(duel) -> Dictionary:
	var s := {}
	for p in 2:
		for loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_FUSION]:
			s["%d/%d" % [p, loc]] = CustomDuelOps.pile_count(duel, p, loc)
		for z in 5:
			s["%d/z%d" % [p, z]] = CustomDuelOps.zone_id(duel, p, z)
	return s


func _diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in a.keys():
		if a[k] != b.get(k):
			out.append("%s %s->%s" % [k, str(a[k]), str(b.get(k))])
	return out


## Arms 1-3: the Extra Deck lock, on the path a Polymerization actually resolves through (special_summon_from_pile
## with LOC_FUSION), not on the predicate. with_seal=false is the negative control that shows the summon CAN land.
func _seal_lock(data: String, with_drain: bool, with_seal: bool) -> Variant:
	var duel: Variant = _board(data, with_drain, [SEAL, FUSION_MON])
	if duel == null:
		return null
	if with_seal:
		if _place_st_p(duel, 0, SEAL) < 0:
			_board_why = "the Seal (3915) would not set face up in p0's Field zone; _locate(p0) reads %s" % str(_locate(duel, 0, SEAL))
			return null
		duel.run_until_idle(SETTLE)
	var fi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_FUSION, FUSION_MON)
	if fi < 0:
		_board_why = "%d is not in p0's Extra Deck (LOC_FUSION), so there is no fusion to summon and the lock cannot be tested" % FUSION_MON
		return null
	var z: int = CustomDuelOps.special_summon_from_pile(duel, 0, CustomDuelOps.LOC_FUSION, fi, 0, true, false, -1, true)
	duel.run_until_idle(SETTLE)
	return {"landed": z >= 0, "seal_up": CustomDuelOps.has_faceup_id(duel, 0, SEAL),
			"drain": CustomDuelOps.is_skill_drain_active(duel)}


## Arms 4-6: the once-per-turn protection, through destroy_zone - the entry every custom destroy in this tree uses.
## with_seal=false is the negative control: the same destroy on a plain Spell in the same zone must go through.
func _seal_protect(data: String, with_drain: bool, with_seal: bool) -> Variant:
	var duel: Variant = _board(data, with_drain, [SEAL, PLAIN_SPELL])
	if duel == null:
		return null
	var z: int = -1
	if with_seal:
		z = _place_st_p(duel, 0, SEAL)
	else:
		z = _place_st_p(duel, 0, PLAIN_SPELL)
	if z < 0:
		return null
	duel.run_until_idle(SETTLE)
	var destroyed: bool = CustomDuelOps.destroy_zone(duel, 0, z, false)
	duel.run_until_idle(SETTLE)
	return {"destroyed": destroyed, "gone": CustomDuelOps.zone_idx(duel, 0, z) == 0,
			"drain": CustomDuelOps.is_skill_drain_active(duel)}


## Arms 7-9: 2578 as a face-up Continuous Spell, and the opponent adds a chain link. last_p is the player who built
## the link; arm 9 passes 0 so the opponent's link comes from 2578's own controller and nothing may move.
func _chain_arm(data: String, with_drain: bool, last_p: int) -> Variant:
	var duel: Variant = _board(data, with_drain, [MILLENNIUM])
	if duel == null:
		return null
	if _place_st_p(duel, 0, MILLENNIUM) < 0:
		return null
	duel.run_until_idle(SETTLE)
	var before: Dictionary = _snapshot(duel)
	var mode: int = int(duel.game_mode)
	duel.game_mode = DuelBase.GAME_NETWORK
	_yes_hook()
	CustomEffectsMonsters1.on_millennium_chain(duel, last_p)
	duel.run_until_idle(SETTLE)
	var seen: Array = asks.duplicate()
	_hook_off()
	duel.game_mode = mode
	return {"diff": _diff(before, _snapshot(duel)), "asks": seen,
			"drain": CustomDuelOps.is_skill_drain_active(duel)}


## Arms 10-11: the Rod equipped to a monster, then a Spell resolving that targets it. The resolution state is set the
## way the engine sets it (effect_source, resolving_card, resolution_seq) and the entry is -1, which is the
## "negate the source card" path: the Spell has to be destroyed, and the pick marked negated.
func _rod_arm(data: String, with_drain: bool) -> Variant:
	var duel: Variant = _board(data, with_drain, [ROD, PLAIN_SPELL, PLAIN_MON])
	if duel == null:
		return null
	var mz: int = _summon(duel, 0, PLAIN_MON)
	if mz < 0 or mz > 4:
		return null
	var ez: int = _place_st_p(duel, 0, ROD)
	if ez < 0:
		return null
	var sz: int = _place_st_p(duel, 0, PLAIN_SPELL)
	if sz < 0:
		return null
	CustomDuelOps.link_equip(duel, 0, ez, 0, mz)
	duel.run_until_idle(SETTLE)
	if not CustomDuelOps.equipped_with(duel, 0, mz, ROD):
		return null
	var st: Dictionary = CustomDuelOps.state(duel)
	st["resolution_seq"] = int(st.get("resolution_seq", 0)) + 1
	st["effect_source"] = "spell"
	st["resolving_entry"] = -1
	st["resolving_target_entry"] = -1
	st["resolving_card"] = {"p": 0, "z": sz, "cid": PLAIN_SPELL}
	CustomDuelOps._rod_of_silence_on_target(duel, 0, mz)
	duel.run_until_idle(SETTLE)
	return {"negated": CustomDuelOps.pick_was_negated(duel, 0, mz),
			"spell_gone": CustomDuelOps.zone_idx(duel, 0, sz) == 0,
			"drain": CustomDuelOps.is_skill_drain_active(duel)}


## Arms 12-13, THE GUARD. 3093 face up in Attack Position and a "Pot of Greed" in the Graveyard, which is what
## on_spell_resolved reads to decide is_pot; the effect draws 1 for the caster. Under Skill Drain it must NOT draw.
func _pot_arm(data: String, with_drain: bool) -> Variant:
	var duel: Variant = _board(data, with_drain, [POT_SPIRIT, POT_SPIRIT])
	if duel == null:
		return null
	var mz: int = _summon(duel, 0, POT_SPIRIT)
	if mz < 0 or mz > 4:
		return null
	if not _to_grave(duel, 0, POT_SPIRIT):
		return null
	duel.run_until_idle(SETTLE)
	var before: Array = _hand_ids(duel, 0)
	CustomEffectsMonsters2.on_spell_resolved(duel, 0)
	duel.run_until_idle(SETTLE)
	return {"gained": _delta(before, _hand_ids(duel, 0)), "atk_pos": CustomDuelOps.is_atk_pos(duel, 0, mz),
			"drain": CustomDuelOps.is_skill_drain_active(duel)}


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		_unverified("no --data=<pack> on the command line")
		print("== DRAIN SPELL-OWNED RULES UNVERIFIED")
		get_tree().quit(2)
		return
	print("== Skill Drain vs rules that belong to a Spell (and the monster guard that must keep its gate)")

	# Arm 1 and its two controls.
	var a1: Variant = _seal_lock(data, true, true)
	if a1 == null:
		_unverified("arm 1 board (Seal + Skill Drain) could not be built")
	else:
		print("  PRINT arm1 drain=%s seal_up=%s landed=%s" % [str(a1["drain"]), str(a1["seal_up"]), str(a1["landed"])])
		_check("arm 1: the Extra Deck lock holds with Skill Drain face up", not bool(a1["landed"]),
				"landed=%s" % str(a1["landed"]))
	var a2: Variant = _seal_lock(data, false, true)
	if a2 == null:
		_unverified("arm 2 control board (Seal, no Skill Drain) could not be built")
	else:
		print("  PRINT arm2 control drain=%s landed=%s" % [str(a2["drain"]), str(a2["landed"])])
		_check("arm 2 control: the Extra Deck lock holds with no Skill Drain", not bool(a2["landed"]),
				"landed=%s" % str(a2["landed"]))
	var a3: Variant = _seal_lock(data, true, false)
	if a3 == null:
		_unverified("arm 3 negative control board (no Seal, Skill Drain) could not be built")
	else:
		print("  PRINT arm3 negative drain=%s landed=%s" % [str(a3["drain"]), str(a3["landed"])])
		_check("arm 3 negative control: with no Seal the same summon LANDS", bool(a3["landed"]),
				"landed=%s" % str(a3["landed"]))

	# Arm 4 and its two controls.
	var a4: Variant = _seal_protect(data, true, true)
	if a4 == null:
		_unverified("arm 4 board (Seal + Skill Drain) could not be built")
	else:
		print("  PRINT arm4 drain=%s destroyed=%s gone=%s" % [str(a4["drain"]), str(a4["destroyed"]), str(a4["gone"])])
		_check("arm 4: the Seal survives a card effect with Skill Drain face up",
				not bool(a4["destroyed"]) and not bool(a4["gone"]), "destroyed=%s gone=%s" % [str(a4["destroyed"]), str(a4["gone"])])
	var a5: Variant = _seal_protect(data, false, true)
	if a5 == null:
		_unverified("arm 5 control board (Seal, no Skill Drain) could not be built")
	else:
		print("  PRINT arm5 control drain=%s destroyed=%s" % [str(a5["drain"]), str(a5["destroyed"])])
		_check("arm 5 control: the Seal survives with no Skill Drain", not bool(a5["destroyed"]),
				"destroyed=%s" % str(a5["destroyed"]))
	var a6: Variant = _seal_protect(data, true, false)
	if a6 == null:
		_unverified("arm 6 negative control board (plain Spell, Skill Drain) could not be built")
	else:
		print("  PRINT arm6 negative drain=%s destroyed=%s gone=%s" % [str(a6["drain"]), str(a6["destroyed"]), str(a6["gone"])])
		_check("arm 6 negative control: a plain Spell in the same zone IS destroyed",
				bool(a6["destroyed"]) and bool(a6["gone"]), "destroyed=%s gone=%s" % [str(a6["destroyed"]), str(a6["gone"])])

	# Arm 7 and its two controls.
	var a7: Variant = _chain_arm(data, true, 1)
	if a7 == null:
		_unverified("arm 7 board (2578 as a Continuous Spell + Skill Drain) could not be built")
	else:
		print("  PRINT arm7 drain=%s moved=%s asks=%s" % [str(a7["drain"]), str(a7["diff"]), str(a7["asks"])])
		_check("arm 7: 2578 Special Summons itself under Skill Drain", not (a7["diff"] as Array).is_empty(),
				"moved %d" % (a7["diff"] as Array).size())
	var a8: Variant = _chain_arm(data, false, 1)
	if a8 == null:
		_unverified("arm 8 control board (2578, no Skill Drain) could not be built")
	else:
		print("  PRINT arm8 control drain=%s moved=%s asks=%s" % [str(a8["drain"]), str(a8["diff"]), str(a8["asks"])])
		_check("arm 8 control: 2578 Special Summons itself with no Skill Drain", not (a8["diff"] as Array).is_empty(),
				"moved %d" % (a8["diff"] as Array).size())
	var a9: Variant = _chain_arm(data, true, 0)
	if a9 == null:
		_unverified("arm 9 negative control board could not be built")
	else:
		print("  PRINT arm9 negative drain=%s moved=%s asks=%s" % [str(a9["drain"]), str(a9["diff"]), str(a9["asks"])])
		_check("arm 9 negative control: a link from 2578's own controller moves nothing",
				(a9["diff"] as Array).is_empty(), "moved %d" % (a9["diff"] as Array).size())

	# Arm 10 and its control.
	var a10: Variant = _rod_arm(data, true)
	if a10 == null:
		_unverified("arm 10 board (Rod equipped + Skill Drain) could not be built")
	else:
		print("  PRINT arm10 drain=%s negated=%s spell_gone=%s" % [str(a10["drain"]), str(a10["negated"]), str(a10["spell_gone"])])
		_check("arm 10: the Rod negates and destroys the Spell with Skill Drain face up",
				bool(a10["negated"]) and bool(a10["spell_gone"]),
				"negated=%s spell_gone=%s" % [str(a10["negated"]), str(a10["spell_gone"])])
	var a11: Variant = _rod_arm(data, false)
	if a11 == null:
		_unverified("arm 11 control board (Rod, no Skill Drain) could not be built")
	else:
		print("  PRINT arm11 control drain=%s negated=%s spell_gone=%s" % [str(a11["drain"]), str(a11["negated"]), str(a11["spell_gone"])])
		_check("arm 11 control: the Rod negates and destroys the Spell with no Skill Drain",
				bool(a11["negated"]) and bool(a11["spell_gone"]),
				"negated=%s spell_gone=%s" % [str(a11["negated"]), str(a11["spell_gone"])])

	# Arms 12 and 13, the monster guard. Control first, so the guard arm cannot be green for want of a board.
	var a13: Variant = _pot_arm(data, false)
	if a13 == null:
		_unverified("arm 13 guard control board (3093, no Skill Drain) could not be built")
	else:
		print("  PRINT arm13 guard control drain=%s atk_pos=%s gained=%s" % [str(a13["drain"]), str(a13["atk_pos"]), str(a13["gained"])])
		if (a13["gained"] as Array).is_empty():
			_unverified("arm 13: 3093 draws nothing even with no Skill Drain, so its drain arm would measure nothing")
		else:
			_check("arm 13 guard control: 3093's extra draw happens with no Skill Drain", true,
					"gained %d" % (a13["gained"] as Array).size())
	var a12: Variant = _pot_arm(data, true)
	if a12 == null:
		_unverified("arm 12 guard board (3093 + Skill Drain) could not be built")
	else:
		print("  PRINT arm12 guard drain=%s atk_pos=%s gained=%s" % [str(a12["drain"]), str(a12["atk_pos"]), str(a12["gained"])])
		_check("arm 12 guard: 3093's extra draw is STILL negated under Skill Drain",
				(a12["gained"] as Array).is_empty(), "gained %d" % (a12["gained"] as Array).size())

	if aborted:
		print("== DRAIN SPELL-OWNED RULES UNVERIFIED (a board could not be built; this is not a verdict)")
		get_tree().quit(2)
		return
	print("== DRAIN SPELL-OWNED RULES %s" % ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)
