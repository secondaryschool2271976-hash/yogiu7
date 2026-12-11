extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: A Legendary Ocean 2697 prints, from the pack at 884a95e1 (extra_cards.json, eng/spa/ara all present):
##   eng "All WATER monsters on the field gain 200 ATK/DEF. Reduce the Level of all WATER monsters in both players'
##        hands and on the field by 1."
##   spa "Todos los monstruos de AGUA en el Campo ganan 200 ATK/DEF. Reduce en 1 el Nivel ..."
##   ara "تكسب جميع وحوش الماء على الملعب 200 نقطة هجوم/دفاع ..." (all WATER monsters on the field gain 200 ATK/DEF)
## It is a Field Spell, a Spell, not a monster. Skill Drain 2644 prints "Negate the effects of all face-up monsters
## while they are face-up on the field". A Field Spell's continuous aura is not a monster's effect, so Skill Drain has
## nothing to negate there: the aura applies while Skill Drain is face up.
##
## THE SITE: extra_card_effects.gd gates that aura on the skill_drain flag at :1041 in apply_post_modifiers_core, and
## at :1461 in its Joey twin. Both read `if not skill_drain and <WATER>` before the two counters, so while Skill Drain
## is face up the aura is skipped for every WATER monster on the field.
##
## WHAT THIS CELL MEASURES, AND WHAT IT DOES NOT
##   It measures the Core half, :1041, which is the half this harness builds. The Joey twin :1461 is patched the same
##   way and is NOT MEASURED here: the Joey engine is a different memory layout (joey_port_e.gd, JoeyMem) and a board
##   for it is a separate cell. Said plainly rather than implied by a green run: :1461 is UNMEASURED.
##
## ARMS
##   1  drain + 2697, WATER monster      the aura applies -> 1900/1700   (the claim; red before the patch)
##   2  drain + 2697, EARTH monster      no aura -> 1700/1600            (guard: the gate is not simply deleted into
##                                                                        "everyone gets +200")
##   3  no drain + 2697, WATER monster   the aura applies -> 1900/1700   (guard: the ungated path is unchanged)
##   4  no drain, no 2697, WATER         base stats -> 1700/1500         (control: the aura needs the card)
##   5  drain, no 2697, WATER            base stats -> 1700/1500         (control: Skill Drain alone does not move a
##                                                                        vanilla monster's stats)
##   6  drain + the OPPONENT's 2697      the aura applies -> 1900/1700   (the block counts each player's copy apart;
##                                                                        this is the branch the fix sits in front of)
##
## Both monsters are vanilla, so nothing but the Field Spell can move their stats and no own effect can be mistaken for
## the aura. The board builder asserts Skill Drain is active exactly when the arm asks for it, that 2697 is face up
## exactly when the arm asks for it, and that no other blanket gate is on the field.
##
## EXPECTED LADDER, stated rather than assumed: today (884a95e1) arm 1 red and arm 6 red, 2-5 green; with
## drain-alo-field-aura applied all six green. If arm 2 or 3 goes red after the patch, the fix went too far.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/drain_alo_field_aura_probe.tscn -- --data=<pack>

const WATER_VANILLA := 2851   # Kabazauls, WATER, 1700/1500, no effect
const EARTH_VANILLA := 2764   # Warrior Dai Grepher, EARTH, 1700/1600, no effect
const SKILL_DRAIN := 2644
const LEGENDARY_OCEAN := 2697
const BASE_ATK := 1700
const BASE_DEF_WATER := 1500
const BASE_DEF_EARTH := 1600
const AURA_ATK := 1900
const AURA_DEF_WATER := 1700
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


func _place_st_for(duel, p: int, cid: int) -> int:
	if not _to_hand(duel, p, cid):
		return -1
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return -1
	var z: int = CustomDuelOps.set_st_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, hi, p & 1, true)
	if z < 0 or CustomDuelOps.zone_id(duel, p & 1, z) != cid or not CustomDuelOps.is_face_up(duel, p & 1, z):
		return -1
	return z


## Returns [duel, monster_zone] or null. `alo_owner` is -1 for no Field Spell, else the player whose copy is placed
## face up in their Field Zone; the c=0 on that zone is what makes it ACTIVE, and a face-down Field Spell would let an
## arm pass while measuring nothing.
func _board(data: String, card: int, with_drain: bool, alo_owner: int) -> Variant:
	var p0_extra: Array = [card, SKILL_DRAIN]
	var p1_extra: Array = []
	if alo_owner == 1:
		p1_extra.append(LEGENDARY_OCEAN)
	else:
		p0_extra.append(LEGENDARY_OCEAN)
	var duel: Duel = Duel.create(data, "yugi")
	var decks: Array[Dictionary] = [
		{"main": _deck(p0_extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _deck(p1_extra), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	]
	duel.start_normal(decks, 0, 1234)
	duel.run_until_idle(SETTLE)
	var z: int = _place(duel, 0, card)
	if z < 0:
		return null
	if alo_owner >= 0:
		if _place_st_for(duel, alo_owner, LEGENDARY_OCEAN) < 0:
			return null
		duel.run_until_idle(SETTLE)
	if with_drain:
		if _place_st_for(duel, 0, SKILL_DRAIN) < 0:
			return null
		duel.run_until_idle(SETTLE)
	if CustomDuelOps.is_skill_drain_active(duel) != with_drain:
		return null
	var want_alo: bool = alo_owner >= 0
	var have_alo: bool = CustomDuelOps.has_faceup_id(duel, 0, LEGENDARY_OCEAN) \
			or CustomDuelOps.has_faceup_id(duel, 1, LEGENDARY_OCEAN)
	if have_alo != want_alo:
		return null
	# Another blanket gate on the board would make the arm measure that one instead of Skill Drain.
	for other in [3915, 3400, 3004, 2846, 2619, 2576]:
		if CustomDuelOps.has_faceup_id(duel, 0, other) or CustomDuelOps.has_faceup_id(duel, 1, other):
			return null
	CustomCardEffects.on_continuous_enforce(duel)
	duel.run_until_idle(SETTLE)
	return [duel, z]


## Returns [atk, def] for the monster, or null when the board could not be built.
func _stats(data: String, card: int, with_drain: bool, alo_owner: int) -> Variant:
	var b: Variant = _board(data, card, with_drain, alo_owner)
	if b == null:
		return null
	var duel = b[0]
	var z: int = int(b[1])
	return [CustomDuelOps.eff_atk(duel, 0, z), CustomDuelOps.eff_def(duel, 0, z)]


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		_bail("no --data=<pack> on the command line")
		print("== DRAIN ALO FIELD AURA UNVERIFIED")
		get_tree().quit(2)
		return
	print("== Skill Drain vs A Legendary Ocean 2697: a Field Spell's aura is not a monster's effect")

	# Arm 1: the claim. The aura reaches a WATER monster while Skill Drain is face up.
	var a1: Variant = _stats(data, WATER_VANILLA, true, 0)
	if a1 == null:
		_bail("arm 1: the board (WATER monster + 2697 + drain) could not be built")
	else:
		print("  PRINT arm1 drain=true alo=own atk=%s def=%s" % [str(a1[0]), str(a1[1])])
		_check("arm 1: A Legendary Ocean's +200 applies to a WATER monster under Skill Drain",
				int(a1[0]) == AURA_ATK and int(a1[1]) == AURA_DEF_WATER,
				"%s/%s want %d/%d" % [str(a1[0]), str(a1[1]), AURA_ATK, AURA_DEF_WATER])

	# Arm 2: the guard that fails if the gate is simply deleted. An EARTH monster gets nothing.
	var a2: Variant = _stats(data, EARTH_VANILLA, true, 0)
	if a2 == null:
		_bail("arm 2: the board (EARTH monster + 2697 + drain) could not be built")
	else:
		print("  PRINT arm2 drain=true alo=own atk=%s def=%s" % [str(a2[0]), str(a2[1])])
		_check("arm 2 guard: the aura does not touch a non-WATER monster under Skill Drain",
				int(a2[0]) == BASE_ATK and int(a2[1]) == BASE_DEF_EARTH,
				"%s/%s want %d/%d" % [str(a2[0]), str(a2[1]), BASE_ATK, BASE_DEF_EARTH])

	# Arm 3: the same board with no Skill Drain, which must not change.
	var a3: Variant = _stats(data, WATER_VANILLA, false, 0)
	if a3 == null:
		_bail("arm 3: the board (WATER monster + 2697, no drain) could not be built")
	else:
		print("  PRINT arm3 drain=false alo=own atk=%s def=%s" % [str(a3[0]), str(a3[1])])
		_check("arm 3 guard: the aura applies as before with no Skill Drain",
				int(a3[0]) == AURA_ATK and int(a3[1]) == AURA_DEF_WATER,
				"%s/%s want %d/%d" % [str(a3[0]), str(a3[1]), AURA_ATK, AURA_DEF_WATER])

	# Arm 4: control, no Field Spell on the board.
	var a4: Variant = _stats(data, WATER_VANILLA, false, -1)
	if a4 == null:
		_bail("arm 4: the board (WATER monster alone) could not be built")
	else:
		print("  PRINT arm4 drain=false alo=none atk=%s def=%s" % [str(a4[0]), str(a4[1])])
		_check("arm 4 control: no Field Spell, no bonus",
				int(a4[0]) == BASE_ATK and int(a4[1]) == BASE_DEF_WATER,
				"%s/%s want %d/%d" % [str(a4[0]), str(a4[1]), BASE_ATK, BASE_DEF_WATER])

	# Arm 5: control, Skill Drain alone on a vanilla monster.
	var a5: Variant = _stats(data, WATER_VANILLA, true, -1)
	if a5 == null:
		_bail("arm 5: the board (WATER monster + drain, no 2697) could not be built")
	else:
		print("  PRINT arm5 drain=true alo=none atk=%s def=%s" % [str(a5[0]), str(a5[1])])
		_check("arm 5 control: Skill Drain alone does not move a vanilla monster's stats",
				int(a5[0]) == BASE_ATK and int(a5[1]) == BASE_DEF_WATER,
				"%s/%s want %d/%d" % [str(a5[0]), str(a5[1]), BASE_ATK, BASE_DEF_WATER])

	# Arm 6: the opponent's copy. The block counts each player's copy apart, so this arm covers the branch the fix
	# sits in front of rather than only the owner's counter.
	var a6: Variant = _stats(data, WATER_VANILLA, true, 1)
	if a6 == null:
		_bail("arm 6: the board (WATER monster + the opponent's 2697 + drain) could not be built")
	else:
		print("  PRINT arm6 drain=true alo=opponent atk=%s def=%s" % [str(a6[0]), str(a6[1])])
		_check("arm 6: the opponent's A Legendary Ocean also applies under Skill Drain",
				int(a6[0]) == AURA_ATK and int(a6[1]) == AURA_DEF_WATER,
				"%s/%s want %d/%d" % [str(a6[0]), str(a6[1]), AURA_ATK, AURA_DEF_WATER])

	if unverified:
		print("== DRAIN ALO FIELD AURA UNVERIFIED (a board could not be built; this is not a verdict)")
		get_tree().quit(2)
		return
	print("== DRAIN ALO FIELD AURA %s" % ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)
