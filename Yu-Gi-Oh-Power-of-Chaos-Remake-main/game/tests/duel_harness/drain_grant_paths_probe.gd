extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: five protection flags are read by the two destroy paths in the opposite direction from what Skill Drain
## does. Skill Drain negates the effects of face-up MONSTERS. It has no business touching a grant a Spell makes. So a
## flag carrying a monster's own grant must be off under Skill Drain, and a flag carrying a Spell's grant must not be.
## This cell measures all five, on the path where each one is wrong, with a control beside every arm.
##
## THERE IS NO MODE. Every arm asserts the rule, unconditionally, in the same direction: a monster's own grant does not
## hold under Skill Drain, a Spell's grant does. The ladder then falls out of the tree instead of out of an environment
## variable, and the cell cannot be run in a mode that makes it agree with a defect. One variable could not have
## encoded this anyway: a monster grant that wrongly holds and a Spell grant that wrongly dies are both the hole, and
## they need opposite expectations.
##
## Read verdicts on release/1.4.1 at 59cd750c, harness md5 67a5ce6093e7c2ad11b7dec195589d6b, custom_duel_ops 4d620366:
##
##   flag                   reader                              writer                        grant   wrong how
##   indest_monster_effect  destroy_zone:2953, no drain test    2633 Sengenjin :2951          own     stands under drain
##   indest_st_effect       destroy_zone:2957, no drain test    2634 :2953, 2573 :2977       own     stands under drain
##                          native:2707 (gated, correct)
##   indest_opp_effect      destroy_zone:2970, no drain test    2660 Exodia Incarnate :2970  own     stands under drain
##                          native:2729 (gated)                 2576 Fallen Paradise :2990   Spell   dies under drain on native
##   unaffected_until_turn  native:2720 below the gate :2682-83  2517 Blaze Cannon,           Spell   dies under drain on native
##                          destroy_zone:2975 (correct)         Ancient Chant (spells:1415/1418/1804, card_effects:1293)
##
## The drain gate inside native_effect_destroy_blocked is the two lines at 2682-2683. 2701 is a comment, not the gate:
## an earlier header said :2701 and it was wrong.
##
## Printed text, three languages, decides the split: 2633 "Cannot be destroyed by monster effects", 2634 "Cannot be
## destroyed by Spell/Trap effects" and 2573 "Cannot be destroyed by battle or Spell/Trap effects" are effects of those
## monsters; 2576 Fallen Paradise ("those monsters cannot be destroyed by your opponent's card effects") and 2517 Blaze
## Cannon ("This card is unaffected by your opponent's card effects") grant the same shapes from a Spell.
##
## A FLAG THE GATES STOP WRITING READS AS null, NOT false. Every read of a flag a writer gate can stop goes through
## _granted(), which treats null as not granted, because a missing key is exactly what a successful gate looks like and
## bool(null) throws in Godot 4. An earlier cut of this cell threw on the second assertion of arm 3 for that reason,
## which meant it could only run while the code was broken. "Not written" and "written false" both mean not granted
## here; the PRINT line shows which one an arm saw.
##
## EXPECTED LADDER, measured, not assumed:
##   unfixed tree                  five red: arms 1, 3, 5 stand under drain, arms 7 and 9 die under it
##   + the three own-grant gates   two red:  arms 7 and 9 (the Spell half is still below the gate)
##   + the Spell-half read move    zero red: all ten green
## indest-drain-fix-141 does NOT move this cell: it gates indest_effect writes, and none of these five flags is
## indest_effect. It is a different key on a different row.
##
## ARMS, each building its own duel, each control immediately before its test:
##   0/1  indest_monster_effect, monster-effect destroy via destroy_zone   no drain held / drain released
##   2/3  indest_st_effect,      Spell destroy via destroy_zone            no drain held / drain released
##   4/5  indest_opp_effect (2660's own grant), Spell via destroy_zone      no drain held / drain released
##   6/7  indest_opp_effect (Fallen Paradise's Spell grant), native path    no drain held / drain held
##   8/9  unaffected_until_turn (Blaze Cannon's Spell grant), native path   no drain held / drain held
##
## WHY TEN ARMS AND NOT EIGHT: the six own-grant arms are three control/test pairs, and the two Spell arms need their
## own no-drain controls or a block in the drain arm cannot be attributed to the grant rather than to the gate. A Spell
## arm without its control is the shape that reads green while measuring nothing.
##
## WHAT THIS CELL DOES AND DOES NOT MEASURE. Arms 0-5 put the real card in the monster zone, run the project's own
## continuous pass (CustomCardEffects.on_continuous_enforce), and only then destroy: they measure the WRITER gate, and
## each one also asserts the flag itself, so a pass that never granted the flag fails the control instead of passing
## the test. Arms 6-9 hand-write the flag, because Fallen Paradise's and Blaze Cannon's grants arrive through a Spell's
## resolution that this cell cannot run, and they measure the READER. Not measured either way: the targeting halves of
## these clauses, and every grant a Spell makes through a card this cell does not name.
##
## CONTROLS AND MUTANTS, for whoever runs it: indest-drain-mutant-141.patch (md5 87fa8ee1290e5640632e190255ecd90f)
## gates Mound's write and belongs to the indest_effect cell, not this one. The mutant that gives arms 6/7 teeth is a
## drain test added to Fallen Paradise's write at monsters_1:2990: arms 6/7 must then stop holding, because the Spell's
## grant would no longer be made. The mutant that gives arms 0-5 teeth is the same one-line drain test removed from
## 2633, 2634 or 2660, one arm at a time.
##
## PLACEMENT NOTE: `set_st_from_pile`'s fifth parameter is target_p, not a zone (custom_duel_ops.gd:2209); `_place_st`
## reads back the zone the engine chose. destroy_zone removes through duel.f54de00 and the removal lands on the NEXT
## settle, so every destroy_zone arm runs the duel to idle before reading the board.
##
## RUN:
##   godot --headless --path game res://tests/duel_harness/drain_grant_paths_probe.tscn -- --data=<pack>

const PLAIN := 2686       # X-Head Cannon: a Normal Monster, no protection of its own
const SKILL_DRAIN := 2644
const SPELL_SRC := 2522   # Brain Control: a Spell, and not one of the non-targeting removers
const SETTLE := 1500

var failed := 0


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


## Whether a flag read counts as a grant. Three states, not two: the key is absent (null, which is what a gated write
## leaves behind), the key is present and false (something wrote false), the key is present and true. Only the last is a
## grant. `bool(null)` throws in Godot 4, and a missing flag is exactly what a successful fix looks like, so every read
## of a flag the writers can stop writing goes through here instead of through a truthiness test.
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


func _locate(duel, p: int, cid: int) -> Array:
	# LOC_FUSION is in the list because 2660 is a Fusion: if the pack routes it to the Extra Deck, the arm still builds.
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_FUSION]:
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p, loc, cid)
		if i >= 0:
			return [loc, i]
	return [-1, -1]


func _summon(duel, p: int, cid: int) -> int:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return -1
	return CustomDuelOps.special_summon_from_pile(duel, p, int(li[0]), int(li[1]), p)


func _place_st(duel, cid: int) -> int:
	var li: Array = _locate(duel, 0, cid)
	if int(li[0]) < 0:
		return -1
	if int(li[0]) != CustomDuelOps.LOC_HAND:
		if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_HAND) <= 0:
			return -1
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return -1
	var z: int = CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true)
	if z < 0:
		return -1
	if CustomDuelOps.zone_id(duel, 0, z) != cid or not CustomDuelOps.is_face_up(duel, 0, z):
		return -1
	return z


## Returns [duel, monster_zone] or null when the board cannot be built. `cid` is the card that sits in the zone: the
## real one for the writer arms, PLAIN for the arms that hand-write their flag.
func _board(data: String, with_drain: bool, cid: int) -> Variant:
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	for c in [cid, SKILL_DRAIN]:
		mainc.append(c)
	var oppc := _filler()
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(SETTLE)
	var z: int = _summon(duel, 0, cid)
	if z < 0:
		return null
	if CustomDuelOps.zone_id(duel, 0, z) != cid or not CustomDuelOps.is_face_up(duel, 0, z):
		return null
	if with_drain:
		if _place_st(duel, SKILL_DRAIN) < 0:
			return null
		duel.run_until_idle(SETTLE)
	if CustomDuelOps.is_skill_drain_active(duel) != with_drain:
		return null
	# Nothing but the flag may block here: no Seal, no Sarcophagus, no Non-Spellcasting Area.
	for other in [3915, 3400, 3004]:
		if CustomDuelOps.has_faceup_id(duel, 0, other) or CustomDuelOps.has_faceup_id(duel, 1, other):
			return null
	return [duel, z]


## The state a destroy-by-effect path leaves. `kind` decides which clauses can apply at all: indest_monster_effect only
## stops a monster-effect destroy, indest_st_effect only a Spell/Trap one.
func _effect_state(duel, kind: String) -> void:
	var st: Dictionary = CustomDuelOps.state(duel)
	st["effect_source"] = kind
	st["effect_source_p"] = 1
	st["effect_targeted"] = false
	if kind == "spell":
		st["native_src"] = {"p": 1, "type": 0x16, "cid": SPELL_SRC}
	else:
		st["native_src"] = {"p": 1, "type": 0x01, "cid": 0}


## One arm. `path` is "zone" (destroy_zone, the custom-effect path) or "native" (native_effect_destroy_blocked).
## Returns [held, flag_value], where held means the destroy was refused, or null when the board cannot be built.
func _run_arm(data: String, flag: String, path: String, kind: String, with_drain: bool, cid: int) -> Variant:
	var b: Variant = _board(data, with_drain, cid)
	if b == null:
		return null
	var d = b[0]
	var z: int = int(b[1])
	if cid == PLAIN:
		# A grant this cell cannot make the card resolve, written in the shape the writer writes it.
		if flag == "unaffected_until_turn":
			CustomDuelOps.zflags(d, 0, z)[flag] = CustomDuelOps.turn_number(d)
		else:
			CustomDuelOps.zflags(d, 0, z)[flag] = true
	else:
		# The real card, and the project's own pass: whatever the writers decide under this board is what is measured.
		CustomCardEffects.on_continuous_enforce(d)
		d.run_until_idle(SETTLE)
	var flag_value: Variant = CustomDuelOps.zflags(d, 0, z).get(flag, null)
	_effect_state(d, kind)
	var held: bool = false
	if path == "native":
		held = CustomDuelOps.native_effect_destroy_blocked(d, 0, z, SPELL_SRC if kind == "spell" else 0)
	else:
		var destroyed: bool = CustomDuelOps.destroy_zone(d, 0, z, false)
		d.run_until_idle(SETTLE)
		var gone: bool = CustomDuelOps.zone_idx(d, 0, z) == 0
		if destroyed != gone:
			print("  FAIL destroy_zone disagrees with the board (destroyed=%s gone=%s)" % [str(destroyed), str(gone)])
			failed += 1
		held = not destroyed
	return [held, flag_value]


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		print("  UNVERIFIED no --data=<pack> on the command line")
		get_tree().quit(2)
		return
	print("== drain vs grant paths")

	# card id, flag, path, effect kind, label. cid 0 means the flag is hand-written on PLAIN: a Spell's grant, which
	# this cell cannot make a card resolve.
	var arms := [
		[2633, "indest_monster_effect", "zone", "monster", "Sengenjin 2633 own grant, custom path"],
		[2634, "indest_st_effect", "zone", "spell", "Shield of the Millennium Dynasty 2634 own grant, custom path"],
		[2660, "indest_opp_effect", "zone", "spell", "Exodia Incarnate 2660 own grant, custom path"],
		[0, "indest_opp_effect", "native", "spell", "Fallen Paradise 2576 Spell grant, native path"],
		[0, "unaffected_until_turn", "native", "spell", "Blaze Cannon 2517 Spell grant, native path"],
	]
	for i in arms.size():
		var cid: int = int(arms[i][0])
		var flag: String = arms[i][1]
		var path: String = arms[i][2]
		var kind: String = arms[i][3]
		var label: String = arms[i][4]
		var placed: int = PLAIN if cid == 0 else cid
		var control: Variant = _run_arm(data, flag, path, kind, false, placed)
		if control == null:
			print("  UNVERIFIED the control board for %s could not be built" % label)
			get_tree().quit(2)
			return
		print("  PRINT arm%d %s drain=false held=%s %s=%s" % [i * 2, label, str(control[0]), flag, str(control[1])])
		if not bool(control[0]) or not _granted(control[1]):
			print("  UNVERIFIED with no Skill Drain %s grants nothing, so its drain arm would measure nothing" % label)
			get_tree().quit(2)
			return
		_check("control: %s grants with no Skill Drain" % label, true, "held=true %s=true" % flag)
		var test: Variant = _run_arm(data, flag, path, kind, true, placed)
		if test == null:
			print("  UNVERIFIED the Skill Drain board for %s could not be built" % label)
			get_tree().quit(2)
			return
		print("  PRINT arm%d %s drain=true held=%s %s=%s" % [i * 2 + 1, label, str(test[0]), flag, str(test[1])])
		# The rule, in one direction for every arm: a monster's own grant is negated by Skill Drain, a Spell's is not.
		var must_hold: bool = cid == 0
		var want: bool = must_hold
		var what: String = "still holds under Skill Drain" if must_hold else "is switched off under Skill Drain"
		_check("%s %s" % [label, what], bool(test[0]) == want, "held=%s want=%s" % [str(test[0]), str(want)])
		if not must_hold:
			# Direct evidence of the writer gate, not only of the destroy it prevented.
			# "not written" and "written false" are different states and both mean not granted; the PRINT line above
			# shows which one this arm saw, so nothing is collapsed silently.
			_check("%s is not granted under Skill Drain" % label, not _granted(test[1]), "%s=%s" % [flag, str(test[1])])

	print("== DRAIN GRANT PATHS %s" % ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)
