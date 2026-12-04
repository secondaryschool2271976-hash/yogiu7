extends SceneTree
func _init() -> void:
	run.call_deferred()
func run() -> void:
	await process_frame
	var DP = load("res://scenes/duel/duel_presentation.gd")
	var tag := OS.get_environment("TAG")
	var fails := 0
	# offline card_effect must play slower than native (scale < 1), draw/move/flip unchanged, online effect still fast
	var s_eff: float = DP.clock_scale_for(false, false, "card_effect", "")
	var s_move: float = DP.clock_scale_for(false, false, "move", "")
	var s_flip: float = DP.clock_scale_for(false, false, "flip", "")
	var s_on: float = DP.clock_scale_for(true, false, "card_effect", "")
	print("%s offline card_effect scale=%.3f (17 frames -> %d ticks, 33 frames -> %d ticks)" % [tag, s_eff, ceili(17.0 / s_eff), ceili(33.0 / s_eff)])
	print("%s offline move scale=%.3f flip=%.3f online card_effect=%.3f" % [tag, s_move, s_flip, s_on])
	if not (s_eff < 0.9): fails += 1
	if not is_equal_approx(s_move, 1.0 / 1.25): fails += 1
	if not is_equal_approx(s_flip, 1.0 / 1.25): fails += 1
	if not is_equal_approx(s_on, 4.0): fails += 1
	print("RESULT ", "FAIL" if fails > 0 else "PASS", " fails=", fails)
	quit(1 if fails > 0 else 0)
