extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: Guardian Kay'est 2993 prints "This card is unaffected by Spell effects" (pack: Spanish "Esta carta no es
## afectada por los efectos de Cartas Mágicas", Arabic says the same). That is a face-up monster's continuous effect,
## and Skill Drain 2644 prints "Negate the effects of all face-up monsters while they are face-up on the field". So with
## Skill Drain face up a Spell affects Kay'est like any other monster.
##
## ONE CARD, ONE CLAUSE, TWO SITES IN TWO FILES. That is why this cell exists in this shape:
##   custom_effects_monsters_1.gd:3062  on_continuous_enforce writes the zone flag spell_immune for 2993
##   custom_duel_ops.gd:6631            spell_immune_from_card answers for the destroy path BEFORE that pass has run
## Fix the writer alone and the destroy path still refuses; fix the read alone and the flag is still written, so the
## continuous readers still block. Each arm therefore asserts BOTH the behaviour and the file-specific unit fact:
##   arm 1 asserts spell_immune_from_card(...) == false   -> this is the duel_ops half
##   arm 2 asserts the zone flag is not granted           -> this is the monsters_1 half
## A half-fix turns exactly one of them red and says which file it is pointing at. An arm that only looked at the board
## would go green on a half-fix, which is the whole failure this pair is here to prevent.
##
## AND A THIRD SITE BEHIND THE SAME STAT READ. The +200 in the aura arm comes from A Legendary Ocean 2697, whose aura is
## gated on the skill_drain flag at extra_card_effects.gd:1041 as well. So that read is a PAIR measurement and not a
## claim about monsters_1: it goes green only when the flag is not granted (monsters_1:3062) AND the Field Spell's aura
## is no longer gated on Skill Drain (extra_card_effects.gd:1041). Kept apart for that reason:
##   arm 2 asserts the zone flag is not granted      -> monsters_1 only, measurable today
##   arm 6 asserts the aura reaches 1200 / 2000      -> the pair, expected red until :1041 lands, permanent afterwards
## A single arm carrying both would have gone red on the 2993 patch alone and read as if monsters_1 had failed.
##
## ARMS
##   1  drain up, no aura   a Spell destroys 2993 -> it IS destroyed; and spell_immune_from_card is false
##   2  drain up, 2697      the zone flag is not granted (monsters_1:3062) - the file-specific claim
##   3  drain up           2592 Horus LV6 destroyed by a Spell -> destroyed (same expression, behaviour unchanged)
##   4  no drain           a Spell cannot destroy 2993 -> it survives (guard against over-reach)
##   5  no drain, 2697     the +200 does NOT reach 2993 -> 1000 / 1800 (guard; the fixture in
##                         probe_horus_immunity_auras.json, which must stay green)
##   6  drain up, 2697      A Legendary Ocean's +200 reaches 2993 -> 1200 / 2000 - the PAIR arm:
##                         monsters_1:3062 AND extra_card_effects.gd:1041
##
## EXPECTED LADDER, run as mutants rather than assumed:
##   today (884a95e1)     arms 1, 2, 6 red; 3, 4, 5 green
##   monsters_1 only      arm 1 red, arm 2 green, arm 6 red (the aura is still gated in extra_card_effects)
##   duel_ops only        arm 1 RED on the destroy (green only on its own unit assertion), arm 2 red, arm 6 red.
##                        This row said "arm 1 green" until 2026-12-10 and that was WRONG - see the next block.
##   monsters_1 + ALO     arm 6 green
##   all three            all six green
##
## WHY THE duel_ops HALF ALONE CANNOT TURN ARM 1 GREEN: THE TWO READS ARE ORDERED. destroy_zone asks the FLAG first -
## custom_duel_ops.gd:3013 reads spell_immune_at, which reads the zone flag - and only :3017 reads
## spell_immune_from_card. So while monsters_1:3062 still writes the flag for 2993, the corrected function is never
## consulted and the destroy is refused. Arm 1's unit assertion does flip to false on the duel_ops half alone, and the
## PRINT line shows both facts side by side: destroyed=false, spell_immune_from_card=false. Fix the WRITER, not the read
## that runs second.
## MEASURED on this line: at 37cc688c (duel_ops only) arm 1 destroyed=false immune=false flag=true, arm 2 flag=true
## atk=1000 def=1800, arm 6 1000/1800 - 3 of 6 green, the signature this paragraph describes. With the writer gated as
## well (custom_effects_monsters_1.gd 2615f448) all six pass: arm 1 destroyed=true immune=false, arm 2 flag=null
## atk=1200 def=2000, arm 6 1200/2000.
## The half-fix rows are the reason the unit assertion is in arm 2. If a runner only has the patched tree, run it; if
## it has the half-fix trees as well, run those and check the rows above.
##
## NOT MEASURED: the attack-targeting half of the same card (custom_card_effects.gd:1647), which sits inside the
## block-level drain gate at :1642 and is already correct; the summon clause; and any other monster whose Spell
## immunity is read from the card rather than from the flag. The sweep covered 2592 and 2993 only.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/drain_2993_spell_immune_probe.tscn -- --data=<pack>

const KAYEST := 2993
const ROD := 3081          # Rod of Silence - Kay'est: its printed summon condition, and the only equip it names
const HORUS_LV6 := 2592
const SKILL_DRAIN := 2644
const LEGENDARY_OCEAN := 2697
const AURA_ATK := 1200
const AURA_DEF := 2000
const PLAIN_ATK := 1000
const PLAIN_DEF := 1800
const SETTLE := 2500

var failed := 0
var unverified := false


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


## Set instead of calling get_tree().quit(2) and carrying on: quit is DEFERRED in Godot, so a bare call leaves the run
## alive and the next arm builds on a board that was never finished. Callers return out of their arm; the verdict exits 2.
func _bail(why: String) -> void:
	unverified = true
	print("  UNVERIFIED %s" % why)


func _granted(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return bool(v)
		TYPE_INT, TYPE_FLOAT:
			return int(v) != 0
		_:
			return true


func _deck(extra: Array) -> PackedInt32Array:
	var mainc: PackedInt32Array = _filler()
	for c in extra:
		mainc.append(int(c))
	return mainc


func _to_hand(duel, p: int, cid: int) -> bool:
	for l in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, l, cid)
		if i < 0:
			continue
		return CustomDuelOps.move_pile_card(duel, p & 1, l, i, p & 1, CustomDuelOps.LOC_HAND) > 0
	return CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid) >= 0


func _place(duel, p: int, cid: int) -> int:
	if not _to_hand(duel, p, cid):
		return -1
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return -1
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, hi, p & 1)
	if z < 0:
		return -1
	if CustomDuelOps.zone_id(duel, p & 1, z) != cid or not CustomDuelOps.is_face_up(duel, p & 1, z):
		return -1
	return z


func _place_st(duel, cid: int) -> int:
	if not _to_hand(duel, 0, cid):
		return -1
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return -1
	var z: int = CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true)
	if z < 0 or CustomDuelOps.zone_id(duel, 0, z) != cid or not CustomDuelOps.is_face_up(duel, 0, z):
		return -1
	return z


## Returns [duel, monster_zone] or null. `with_aura` puts A Legendary Ocean face up in the Field Zone; the c=0 on that
## zone is what makes it ACTIVE, and a face-down Field Spell would make arm 2 pass while measuring nothing.
func _board(data: String, card: int, with_drain: bool, with_aura: bool) -> Variant:
	var duel: Duel = Duel.create(data, "yugi")
	# Every card this cell places is dealt to player 0: Skill Drain counts from either side (is_skill_drain_active
	# asks has_faceup_id on both), so putting it in the opponent's deck would only make it unplaceable from here.
	var decks: Array[Dictionary] = [
		{"main": _deck([card, ROD, SKILL_DRAIN, LEGENDARY_OCEAN]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _deck([]), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	duel.start_normal(decks, 0, 1234)
	duel.run_until_idle(SETTLE)
	if card == KAYEST:
		# "Cannot be Summoned unless you control a face-up Rod of Silence - Kay'est": the equip goes down first so the
		# summon condition is satisfied by the board rather than bypassed.
		if _place_st(duel, ROD) < 0:
			return null
		duel.run_until_idle(SETTLE)
	var z: int = _place(duel, 0, card)
	if z < 0:
		return null
	if with_aura:
		if _place_st(duel, LEGENDARY_OCEAN) < 0:
			return null
		duel.run_until_idle(SETTLE)
	if with_drain:
		if _place_st(duel, SKILL_DRAIN) < 0:
			return null
		duel.run_until_idle(SETTLE)
	if CustomDuelOps.is_skill_drain_active(duel) != with_drain:
		return null
	if CustomDuelOps.has_faceup_id(duel, 0, LEGENDARY_OCEAN) != with_aura:
		return null
	# Another blanket gate on the board would make the arm measure that one instead of Skill Drain.
	for other in [3915, 3400, 3004, 2846, 2619, 2576]:
		if CustomDuelOps.has_faceup_id(duel, 0, other) or CustomDuelOps.has_faceup_id(duel, 1, other):
			return null
	CustomCardEffects.on_continuous_enforce(duel)
	duel.run_until_idle(SETTLE)
	return [duel, z]


func _effect_state(duel) -> void:
	var st: Dictionary = CustomDuelOps.state(duel)
	st["effect_source"] = "spell"
	st["effect_source_p"] = 1
	st["effect_targeted"] = false
	st["native_src"] = {"p": 1, "type": 0x16, "cid": 2522}


## Arm 1 / 4: a Spell destroys the card, or is refused. Returns [destroyed, immune_from_card, flag] or null.
func _destroy_arm(data: String, with_drain: bool) -> Variant:
	var b: Variant = _board(data, KAYEST, with_drain, false)
	if b == null:
		return null
	var duel = b[0]
	var z: int = int(b[1])
	var immune_card: bool = CustomDuelOps.spell_immune_from_card(duel, 0, z)
	var flag: Variant = CustomDuelOps.zflags(duel, 0, z).get("spell_immune", null)
	_effect_state(duel)
	var destroyed: bool = CustomDuelOps.destroy_zone(duel, 0, z, false)
	duel.run_until_idle(SETTLE)
	var gone: bool = CustomDuelOps.zone_idx(duel, 0, z) == 0
	if destroyed != gone:
		print("  FAIL destroy_zone disagrees with the board (destroyed=%s gone=%s)" % [str(destroyed), str(gone)])
		failed += 1
	return [destroyed, immune_card, flag]


## Arm 2 / 5: the Field Spell's aura, read from the stats the engine reports. Returns [atk, def, flag] or null.
func _aura_arm(data: String, with_drain: bool) -> Variant:
	var b: Variant = _board(data, KAYEST, with_drain, true)
	if b == null:
		return null
	var duel = b[0]
	var z: int = int(b[1])
	var flag: Variant = CustomDuelOps.zflags(duel, 0, z).get("spell_immune", null)
	return [CustomDuelOps.eff_atk(duel, 0, z), CustomDuelOps.eff_def(duel, 0, z), flag]


## Arm 3: the same expression covers Horus LV6 2592, whose behaviour this change must not alter.
func _horus_arm(data: String, with_drain: bool) -> Variant:
	var b: Variant = _board(data, HORUS_LV6, with_drain, false)
	if b == null:
		return null
	var duel = b[0]
	var z: int = int(b[1])
	_effect_state(duel)
	var destroyed: bool = CustomDuelOps.destroy_zone(duel, 0, z, false)
	duel.run_until_idle(SETTLE)
	return [destroyed, CustomDuelOps.zone_idx(duel, 0, z) == 0]


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		_bail("no --data=<pack> on the command line")
		print("== DRAIN 2993 SPELL IMMUNE UNVERIFIED")
		get_tree().quit(2)
		return
	print("== Skill Drain vs Guardian Kay'est 2993: unaffected by Spell effects")

	# Arm 1: the duel_ops half. A Spell destroys 2993 under Skill Drain.
	var a1: Variant = _destroy_arm(data, true)
	if a1 == null:
		_bail("arm 1: the board (2993 + drain) could not be built")
	else:
		print("  PRINT arm1 drain=true destroyed=%s spell_immune_from_card=%s flag=%s" % [str(a1[0]), str(a1[1]), str(a1[2])])
		_check("arm 1: a Spell destroys 2993 under Skill Drain", bool(a1[0]), "destroyed=%s" % str(a1[0]))
		_check("arm 1: spell_immune_from_card says no (custom_duel_ops.gd:6631)", not bool(a1[1]), "immune=%s" % str(a1[1]))

	# Arm 2: the monsters_1 half, and only that half. The stats are printed because they are what arm 6 measures.
	var a2: Variant = _aura_arm(data, true)
	if a2 == null:
		_bail("arm 2: the board (2993 + 2697 + drain) could not be built")
	else:
		print("  PRINT arm2 drain=true atk=%s def=%s flag=%s" % [str(a2[0]), str(a2[1]), str(a2[2])])
		_check("arm 2: the zone flag is not granted (custom_effects_monsters_1.gd:3062)", not _granted(a2[2]), "flag=%s" % str(a2[2]))

	# Arm 3: 2592 unchanged.
	var a3: Variant = _horus_arm(data, true)
	if a3 == null:
		_bail("arm 3: the board (2592 + drain) could not be built")
	else:
		print("  PRINT arm3 drain=true destroyed=%s gone=%s" % [str(a3[0]), str(a3[1])])
		_check("arm 3: a Spell destroys 2592 under Skill Drain, as before", bool(a3[0]), "destroyed=%s" % str(a3[0]))

	# Arm 4: the guard. No drain, the immunity must still hold.
	var a4: Variant = _destroy_arm(data, false)
	if a4 == null:
		_bail("arm 4: the board (2993, no drain) could not be built")
	else:
		print("  PRINT arm4 drain=false destroyed=%s spell_immune_from_card=%s flag=%s" % [str(a4[0]), str(a4[1]), str(a4[2])])
		if not bool(a4[1]):
			_bail("arm 4: spell_immune_from_card already says no with no Skill Drain, so the board is not the one this arm needs")
		else:
			_check("arm 4 guard: a Spell cannot destroy 2993 with no Skill Drain", not bool(a4[0]), "destroyed=%s" % str(a4[0]))

	# Arm 5: the guard on the aura path, the fixture probe_horus_immunity_auras.json already carries.
	var a5: Variant = _aura_arm(data, false)
	if a5 == null:
		_bail("arm 5: the board (2993 + 2697, no drain) could not be built")
	else:
		print("  PRINT arm5 drain=false atk=%s def=%s flag=%s" % [str(a5[0]), str(a5[1]), str(a5[2])])
		_check("arm 5 guard: the aura does not reach 2993 with no Skill Drain",
				int(a5[0]) == PLAIN_ATK and int(a5[1]) == PLAIN_DEF,
				"%s/%s want %d/%d" % [str(a5[0]), str(a5[1]), PLAIN_ATK, PLAIN_DEF])

	# Arm 6: the pair. A Legendary Ocean's aura reaches 2993 under Skill Drain. Green only when BOTH sites are fixed:
	# monsters_1:3062 stops granting the flag, and extra_card_effects.gd:1041 stops gating the Field Spell on drain.
	# Expected red until :1041 lands; it stays in the corpus afterwards as the integration arm.
	var a6: Variant = _aura_arm(data, true)
	if a6 == null:
		_bail("arm 6: the board (2993 + 2697 + drain) could not be built")
	else:
		print("  PRINT arm6 drain=true atk=%s def=%s flag=%s" % [str(a6[0]), str(a6[1]), str(a6[2])])
		_check("arm 6 pair: A Legendary Ocean's +200 reaches 2993 under Skill Drain (monsters_1:3062 AND extra_card_effects.gd:1041)",
				int(a6[0]) == AURA_ATK and int(a6[1]) == AURA_DEF,
				"%s/%s want %d/%d" % [str(a6[0]), str(a6[1]), AURA_ATK, AURA_DEF])

	if unverified:
		print("== DRAIN 2993 SPELL IMMUNE UNVERIFIED (a board could not be built; this is not a verdict)")
		get_tree().quit(2)
		return
	print("== DRAIN 2993 SPELL IMMUNE %s" % ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)
