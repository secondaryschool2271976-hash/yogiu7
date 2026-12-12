extends "res://tests/duel_harness/drain_spell_effects_probe.gd"

# Uses the production resolver and the native Graveyard reader. The activation
# and proper-summon bit are also checked by ritual_rebirth_nephthys.json.
const REBIRTH := 3611
const PHOENIX := 2526
const TRIBUTE := 82

func _arm(data: String, ritual: bool) -> void:
	var d = _duel(data, [REBIRTH, PHOENIX, TRIBUTE, TRIBUTE])
	for cid in [REBIRTH, PHOENIX, TRIBUTE, TRIBUTE]:
		var li := _locate(d, 0, cid)
		if cid == TRIBUTE:
			li = [CustomDuelOps.LOC_DECK, CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_DECK, cid)]
		if li[0] != CustomDuelOps.LOC_HAND and (li[1] < 0 or CustomDuelOps.move_pile_card(d, 0, li[0], li[1], 0, CustomDuelOps.LOC_HAND) <= 0):
			_unverified("failed to prepare hand card %d" % cid)
			return
	if ritual:
		var slot := CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_HAND, REBIRTH)
		if not CustomCardEffects.resolve_chain_link(d, 0, REBIRTH, CustomDuelOps.LOC_HAND, slot, {}):
			_unverified("Ritual resolver did not accept Rebirth")
			return
		for i in 220:
			d.frame()
	else:
		var slot := CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_HAND, PHOENIX)
		if CustomDuelOps.special_summon_from_pile(d, 0, CustomDuelOps.LOC_HAND, slot, 0) < 0:
			_unverified("generic hand summon did not place the control")
			return
	var z := -1
	for zz in 5:
		if CustomDuelOps.zone_id(d, 0, zz) == PHOENIX:
			z = zz
	if z < 0:
		_unverified("the tested route did not place 2526")
		return
	var word: int = d.m.u16(DuelMem.zone(0, z))
	if not CustomDuelOps.destroy_zone(d, 0, z, false):
		_unverified("destruction did not happen")
		return
	d.run_until_idle(600)
	var gy := CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_GRAVE, PHOENIX)
	if gy < 0 or CustomDuelOps.has_faceup_id(d, 0, PHOENIX) or CustomDuelOps.free_monster_zone(d, 0) < 0:
		_unverified("revival board is not available")
		return
	var eligible: int = d.f56b9e0(0, gy)
	var revival := CustomDuelOps.special_summon_from_pile(d, 0, CustomDuelOps.LOC_GRAVE, gy, 0)
	var placed := revival >= 0 and CustomDuelOps.zone_id(d, 0, revival) == PHOENIX
	var positive := (word & 0x4000) != 0 and eligible == 1 and placed
	var refused := (word & 0x4000) == 0 and eligible == 0 and revival == -1
	print("RITUAL REVIVAL ritual=%s field_word=0x%x gy=%d eligible=%d revive_zone=%d claim=%s" % [ritual, word, gy, eligible, revival, positive])
	if (ritual and not positive) or (not ritual and not refused):
		failed += 1

func _ready() -> void:
	var data := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data = arg.substr(7)
	if data.is_empty():
		_unverified("need --data=<pack>")
	else:
		_arm(data, true)
		_arm(data, false)
	print("RESULT failures=%d unverified=%s" % [failed, aborted])
	get_tree().quit(2 if aborted else (0 if failed == 0 else 1))
