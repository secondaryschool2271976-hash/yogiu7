extends "res://tests/duel_harness/drain_spell_effects_probe.gd"

# Call the game's attack eligibility reader against actual placed monsters and Spells.
func _seal_arm(data: String, with_seal: bool, with_drain: bool) -> void:
	var d = _duel(data, [2000, SKILL_DRAIN], [2000, 1504, 3915])
	var atk := _summon(d, 0, 2000)
	var high := _summon(d, 1, 2000)
	var low := _summon(d, 1, 1504)
	if atk < 0 or high < 0 or low < 0 or high == low:
		_unverified("could not place attack participants")
		return
	if with_seal and _place_st_p(d, 1, 3915) != 10:
		_unverified("could not place the Seal in the field zone")
		return
	CustomDuelOps.change_position(d, 1, high, 0, 1, false)
	CustomDuelOps.change_position(d, 1, low, 0, 1, false)
	_maybe_drain(d, with_drain, 3915)
	if aborted or not CustomDuelOps.is_face_up(d, 1, low) or not CustomDuelOps.is_face_up(d, 1, high) or not CustomDuelOps.is_atk_pos(d, 1, low) or not CustomDuelOps.is_atk_pos(d, 1, high) or CustomDuelOps.has_faceup_id(d, 1, 3915) != with_seal or CustomDuelOps.eff_atk(d, 1, high) <= CustomDuelOps.eff_atk(d, 1, low):
		_unverified("unexpected Seal board: high=%d low=%d, high stats=%d up=%s atk_pos=%s, low stats=%d up=%s atk_pos=%s" % [high, low, CustomDuelOps.eff_atk(d, 1, high), CustomDuelOps.is_face_up(d, 1, high), CustomDuelOps.is_atk_pos(d, 1, high), CustomDuelOps.eff_atk(d, 1, low), CustomDuelOps.is_face_up(d, 1, low), CustomDuelOps.is_atk_pos(d, 1, low)])
		return
	var low_allowed := CustomCardEffects.can_attack_target(d, 0, atk, 1, low)
	var high_allowed := CustomCardEffects.can_attack_target(d, 0, atk, 1, high)
	print("MEASURE seal=%s drain=%s low_allowed=%s want=false high_allowed=%s want=true" % [with_seal, with_drain, low_allowed, high_allowed])
	if low_allowed or not high_allowed:
		failed += 1

func _ready() -> void:
	var data := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data = arg.substr(7)
	if data == "":
		_unverified("need --data=<pack>")
	else:
		_seal_arm(data, true, true)
		_seal_arm(data, false, true)
		_seal_arm(data, true, false)
	print("RESULT seal mismatch=%d unverified=%s" % [failed, aborted])
	get_tree().quit(2 if aborted else (0 if failed == 0 else 1))
