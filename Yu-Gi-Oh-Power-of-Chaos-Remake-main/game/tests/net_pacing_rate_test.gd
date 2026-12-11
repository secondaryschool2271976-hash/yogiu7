extends Node
## Pacing rule check (user, 6:01 PM): online, draw/flip/move/summon animations must play at the
## natural offline speed; only effect/chain/confirmation waits may run fast.
## Revised 2026-12-09: the old expectations for online "move" forgot that the duel scene multiplies
## the online frame delta by ONLINE_MOVE_DELTA (normal_duel.gd: vis_delta = _delta * 1.65), so the
## scale the presentation returns for a move is divided by that constant to cancel it. The suite read
## 2/29 FAIL on build-135 (d1d791c4) because of that, while the wall-clock behaviour was correct.
## Each animated mode now also asserts the wall-clock product, which is the real requirement.
const DP := preload("res://scenes/duel/duel_presentation.gd")

var checks := 0
var failed := 0

func _check(label: String, got: float, want: float) -> void:
	checks += 1
	if is_equal_approx(got, want):
		print("  OK   %s = %.2f" % [label, got])
	else:
		failed += 1
		print("  FAIL %s = %.2f, want %.2f" % [label, got, want])

func _ready() -> void:
	print("PACING: online animations must match offline speed")
	for m in ["move", "flip", "draw", "set", "summon", "change_position", "battle", "damage"]:
		# move / flip / change_position carry the ANIM_SLOW slowdown (same offline and online); see anim_pace_test.
		var want: float = 1.0 / DP.ANIM_SLOW if m in DP.ANIM_SLOW_MODES else 1.0
		_check("offline %s" % m, DP.clock_scale_for(false, false, m, ""), want)
		# Online "move" additionally cancels the scene's online frame delta (normal_duel.gd:
		# vis_delta = _delta * 1.65 when _lan), so the scale it returns is (1/ANIM_SLOW)/ONLINE_MOVE_DELTA
		# and the wall-clock speed is the offline one. The wall-clock check below is the real assertion.
		var want_online: float = (1.0 / DP.ANIM_SLOW) / DP.ONLINE_MOVE_DELTA if m == "move" else want
		_check("online  %s" % m, DP.clock_scale_for(true, false, m, ""), want_online)
		_check("online  %s wall-clock vs offline" % m, DP.clock_scale_for(true, false, m, "") * (DP.ONLINE_MOVE_DELTA if m == "move" else 1.0), want)
	for m in DP.NET_EFFECT_MODES:
		_check("online  %s (execution wait, may be fast)" % m, DP.clock_scale_for(true, false, m, ""), DP.NET_FLASH_SPEED / DP.ONLINE_MOVE_DELTA if m in DP.NET_FLASH_MODES else DP.NET_EFFECT_RATE)
		_check("offline %s (execution wait stays native)" % m, DP.clock_scale_for(false, false, m, ""), 1.0)
	_check("online  pending card_effect, nothing active", DP.clock_scale_for(true, false, "", "card_effect"), DP.NET_FLASH_SPEED / DP.ONLINE_MOVE_DELTA)  # card_effect is the flash (NET_FLASH_SPEED), not a 4x wait
	_check("online  active move, pending card_effect (animation wins)", DP.clock_scale_for(true, false, "move", "card_effect"), (1.0 / DP.ANIM_SLOW) / DP.ONLINE_MOVE_DELTA)
	_check("online  active move wall-clock vs offline", DP.clock_scale_for(true, false, "move", "card_effect") * DP.ONLINE_MOVE_DELTA, 1.0 / DP.ANIM_SLOW)
	# False control: the old behaviour was 1.5 for animations online. If this ever reads 1.5 the rule is broken.
	checks += 1
	if is_equal_approx(DP.clock_scale_for(true, false, "flip", ""), 1.5):
		failed += 1
		print("  FAIL CONTROL: online flip is back to the old 1.5 speed")
	else:
		print("  OK   CONTROL: online flip is not the old 1.5 speed")
	print("PACING: checks=%d failed=%d" % [checks, failed])
	print("PACING ", "PASS" if failed == 0 else "FAIL")
	get_tree().quit(0 if failed == 0 else 1)
