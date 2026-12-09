extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: the continuous-effect pass grants protections from cards that can leave the field. When the card
## leaves, does the protection leave with it - and does the fix for that leave a card's own protection alone?
##
## Printed text (2576) Fallen Paradise, eng: "Your opponent cannot target \"Uria, Lord of Searing Flames\",
## \"Hamon, Lord of Striking Thunder\", \"Raviel, Lord of Phantasms\", or \"Armityle the Chaos Phantasm\" in your
## Monster Zones with card effects, also those monsters cannot be destroyed by your opponent's card effects while
## you control them. If you control [one of the four] in your Monster Zone: You can draw 2 cards. You can only use
## this effect of \"Fallen Paradise\" once per turn."
## Printed text (2619) Mound of the Bound Creator: Level 10+ monsters cannot be targeted or destroyed by card
## effects. Both grants are conditional on the Field Spell staying on the field.
##
## WHAT THE CODE DID, read at build-135 tip 20691af3: on_continuous_enforce (custom_effects_monsters_1.gd:2870 for
## 2576, :2867 for 2619) set untargetable and indest_opp_effect / indest_effect on those monsters every pass, and
## nothing cleared those keys when the condition stopped holding: the only erase in that function was
## spell_immune_opp, no erase("untargetable") or erase("indest_opp_effect") existed anywhere in the tree,
## sweep_empty_zone_state only sweeps zones that are already empty, and move_zone_state carries zone flags with the
## card. So the protection outlived the Field Spell.
##
## THREE ARMS, and the third is the one that decides whether a fix is ownership or a sweep:
##   A (control, must pass on every tree) with Fallen Paradise face up, the opponent cannot target Uria.
##   B the Field Spell is destroyed; the granted protection must go with it.
##   C Obelisk the Tormentor (2500) holds untargetable from HIS OWN text, and Mound of the Bound Creator grants the
##     same key to him as a Level 10 monster. Destroy Mound: his identity grant must SURVIVE. A fix that clears the
##     key whenever no Field Spell is up passes A and B and fails C, which is why C is here.
##
## MODES - the mode name says which tree you are on (NV_PARADISE_EXPECT):
##   bug     the tip as it stands. PASS = the granted protection survived the Field Spell leaving.
##   fixed   after the ownership fix. PASS = the granted protection left, and arm C still holds.
##
## WHAT THIS CELL DOES NOT MEASURE, and the header says it so the row cannot overclaim: a native engine effect that
## targets a monster does not pass through choose_zone, so the native targeting path is not measured here.
##
## THE DESTRUCTION HALF (indest_effect) IS ASSERTED NOW, in arm C, because the marker patch gives that key a single
## owner: CustomEffectsMonsters2 writes sb_indest_marker for Masked HERO Vapor (3686) and for Pandemonium under
## Watchbear (3063), and the Monsters1 pass derives indest_effect from it. So arm C checks both halves of Mound's
## clause: the targeting half through choose_zone and the destruction half through the flag.
##
## RUN (tip, to see the defect):
##   NV_PARADISE_EXPECT=bug godot --headless --path game \
##     res://tests/duel_harness/fallen_paradise_protection_outlives_probe.tscn -- --data=<pack>
## RUN (after the ownership patch):
##   NV_PARADISE_EXPECT=fixed godot --headless --path game \
##     res://tests/duel_harness/fallen_paradise_protection_outlives_probe.tscn -- --data=<pack>

const PARADISE := 2576
const URIA := 2677      # Uria, Lord of Searing Flames: one of the four Fallen Paradise names
const MOUND := 2619     # Mound of the Bound Creator: grants to every Level 10+ monster
const OBELISK := 2500   # Obelisk the Tormentor: Level 10, and untargetable from his own text
const FIELD_ZONE := 10
const MODES := ["bug", "fixed"]

var failed := 0
var mode := "bug"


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


func _to_field(duel, p: int, cid: int, z: int) -> int:
	var li: Array = _locate(duel, p, cid)
	if int(li[0]) < 0:
		return -1
	var r: int = CustomDuelOps.special_summon_from_pile(duel, p, int(li[0]), int(li[1]), p, true, false, z, true)
	if r < 0:
		return -1
	return CustomDuelOps.find_zone_of_id(duel, p, cid, true)


func _field_spell_up(duel, cid: int) -> bool:
	var li: Array = _locate(duel, 0, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) != CustomDuelOps.LOC_HAND:
		if CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_HAND) <= 0:
			return false
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return false
	if CustomDuelOps.set_st_from_pile(duel, 0, CustomDuelOps.LOC_HAND, hi, 0, true) < 0:
		return false
	CustomDuelOps.refresh_field_terrain(duel)
	return true


## Ask the port's own target picker whether player 1 can pick the card at (pl, z). The opponent is the picker, so
## target_opp stays true and the sides it walks are the ones the opponent may reach.
func _opponent_can_target(duel, pl: int, z: int) -> bool:
	var pred := func(_d, p: int, zz: int, _idx: int) -> bool: return p == pl and zz == z
	var pick: Dictionary = CustomDuelOps.choose_zone(duel, 1, pred, true, true)
	return not pick.is_empty() and int(pick.get("p", -1)) == pl and int(pick.get("z", -1)) == z


func _run() -> void:
	await get_tree().process_frame
	mode = OS.get_environment("NV_PARADISE_EXPECT").strip_edges().to_lower()
	if mode == "":
		mode = "bug"
	if not (mode in MODES):
		print("  UNVERIFIED NV_PARADISE_EXPECT must be one of %s, got '%s'" % [str(MODES), mode])
		get_tree().quit(2)
		return
	print("  PRINT mode=%s (bug = tip as it stands | fixed = ownership fix in place)" % mode)
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	for c in [PARADISE, URIA, MOUND, OBELISK]:
		mainc.append(c)
	var oppc := _filler()
	duel.start_normal([
		{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": oppc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
	], 0, 1234)
	duel.run_until_idle(4000)

	var fz: int = _to_field(duel, 0, URIA, 0)
	if fz < 0:
		print("  UNVERIFIED could not place Uria face up in a monster zone")
		get_tree().quit(2)
		return
	if not _field_spell_up(duel, PARADISE):
		print("  UNVERIFIED could not put Fallen Paradise face up in the field zone")
		get_tree().quit(2)
		return
	CustomCardEffects.on_continuous_enforce(duel)
	duel.run_until_idle(2000)
	var zf_up: Dictionary = CustomDuelOps.zflags(duel, 0, fz)
	var opp_up: bool = _opponent_can_target(duel, 0, fz)
	print("  PRINT A while up: uria_zone=%d untargetable=%s indest_opp_effect=%s opponent_can_target=%s" % [
		fz, str(bool(zf_up.get("untargetable", false))), str(bool(zf_up.get("indest_opp_effect", false))),
		str(opp_up)])
	_check("A control: with Fallen Paradise face up the opponent cannot target Uria", not opp_up,
		"opponent_can_target=%s" % str(opp_up))
	if opp_up:
		print("  UNVERIFIED the targeting gate did not refuse even with the Field Spell up, so arm B would measure")
		print("  UNVERIFIED a gate that never worked rather than a protection outliving its source")
		get_tree().quit(2)
		return

	# ---- Arm B: take the Field Spell off the field, then ask again.
	if CustomDuelOps.zone_idx(duel, 0, FIELD_ZONE) == 0:
		print("  UNVERIFIED the field zone is empty before the removal; nothing to destroy")
		get_tree().quit(2)
		return
	CustomDuelOps.destroy_zone(duel, 0, FIELD_ZONE)
	CustomCardEffects.on_continuous_enforce(duel)
	duel.run_until_idle(4000)
	var zf_after: Dictionary = CustomDuelOps.zflags(duel, 0, fz)
	var flag_after: bool = bool(zf_after.get("untargetable", false))
	var opp_after: bool = _opponent_can_target(duel, 0, fz)
	print("  PRINT B after removal: field_zone=%d (id %d) uria_still_at_zone=%s untargetable=%s indest_opp_effect=%s opponent_can_target=%s" % [
		FIELD_ZONE, CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), str(CustomDuelOps.zone_id(duel, 0, fz) == URIA),
		str(flag_after), str(bool(zf_after.get("indest_opp_effect", false))), str(opp_after)])
	if CustomDuelOps.zone_id(duel, 0, fz) != URIA:
		print("  UNVERIFIED Uria left the field when the Field Spell went; the question is about a monster that is")
		print("  UNVERIFIED still sitting there")
		get_tree().quit(2)
		return
	if mode == "bug":
		_check("B bug: untargetable is still set after Fallen Paradise left", flag_after,
			"untargetable=%s" % str(flag_after))
		_check("B bug: the opponent still cannot target Uria after Fallen Paradise left", not opp_after,
			"opponent_can_target=%s" % str(opp_after))
	else:
		_check("B fixed: untargetable is cleared once Fallen Paradise left", not flag_after,
			"untargetable=%s" % str(flag_after))
		_check("B fixed: the opponent can target Uria again", opp_after,
			"opponent_can_target=%s" % str(opp_after))
		_check("B fixed: the destruction half is cleared too", not bool(zf_after.get("indest_opp_effect", false)),
			"indest_opp_effect=%s" % str(bool(zf_after.get("indest_opp_effect", false))))

	# ---- Arm C, the discriminating one: an identity grant must survive the same removal.
	var oz: int = _to_field(duel, 0, OBELISK, 1)
	if oz < 0:
		print("  UNVERIFIED could not place Obelisk face up in a monster zone")
		get_tree().quit(2)
		return
	if not _field_spell_up(duel, MOUND):
		print("  UNVERIFIED could not put Mound of the Bound Creator face up in the field zone")
		get_tree().quit(2)
		return
	CustomCardEffects.on_continuous_enforce(duel)
	duel.run_until_idle(2000)
	var ozf_up: Dictionary = CustomDuelOps.zflags(duel, 0, oz)
	print("  PRINT C while Mound is up: obelisk_zone=%d untargetable=%s indest_effect=%s" % [
		oz, str(bool(ozf_up.get("untargetable", false))), str(bool(ozf_up.get("indest_effect", false)))])
	if not bool(ozf_up.get("untargetable", false)):
		print("  UNVERIFIED Obelisk was not untargetable with Mound up, so the identity arm cannot discriminate")
		get_tree().quit(2)
		return
	CustomDuelOps.destroy_zone(duel, 0, FIELD_ZONE)
	CustomCardEffects.on_continuous_enforce(duel)
	duel.run_until_idle(4000)
	var ozf: Dictionary = CustomDuelOps.zflags(duel, 0, oz)
	var oz_flag: bool = bool(ozf.get("untargetable", false))
	var oz_opp: bool = _opponent_can_target(duel, 0, oz)
	print("  PRINT C after Mound removal: field_zone=%d (id %d) obelisk_still_there=%s untargetable=%s indest_effect=%s opponent_can_target=%s (indest_effect is the known residual: two passes write that key)" % [
		FIELD_ZONE, CustomDuelOps.zone_id(duel, 0, FIELD_ZONE), str(CustomDuelOps.zone_id(duel, 0, oz) == OBELISK),
		str(oz_flag), str(bool(ozf.get("indest_effect", false))), str(oz_opp)])
	if CustomDuelOps.zone_id(duel, 0, oz) != OBELISK:
		print("  UNVERIFIED Obelisk left the field when Mound went; the identity arm needs him still there")
		get_tree().quit(2)
		return
	_check("C identity: Obelisk keeps untargetable from his own text after Mound left", oz_flag,
		"untargetable=%s" % str(oz_flag))
	_check("C identity: the opponent still cannot target Obelisk", not oz_opp,
		"opponent_can_target=%s" % str(oz_opp))
	var oz_indest: bool = bool(ozf.get("indest_effect", false))
	if mode == "bug":
		_check("C bug: Mound's destruction half also outlived the card", oz_indest,
			"indest_effect=%s" % str(oz_indest))
	else:
		_check("C fixed: Mound's destruction half is cleared with the card", not oz_indest,
			"indest_effect=%s" % str(oz_indest))

	print("== FALLEN PARADISE 2576 / MOUND 2619 PROTECTION OUTLIVES [mode=%s] %s" % [mode, "PASS" if failed == 0 else "FAIL"])
	get_tree().quit(0 if failed == 0 else 1)
