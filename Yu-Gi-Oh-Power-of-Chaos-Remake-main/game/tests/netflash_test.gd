extends SceneTree
func _init() -> void:
	run.call_deferred()
func run() -> void:
	await process_frame
	var DP = load("res://scenes/duel/duel_presentation.gd")
	var tag := OS.get_environment("TAG")
	var fails := 0
	var d: float = DP.ONLINE_MOVE_DELTA
	var eff: float = DP.clock_scale_for(true, false, "card_effect", "") * d
	print("%s online card_effect speed vs native (scene delta %.2f included)=%.2fx : 17 frames -> %.1f ticks, 33 frames -> %.1f ticks (offline 17/33, old online 2.6/5.0)" % [tag, d, eff, 17.0 / eff, 33.0 / eff])
	# flash must be readable: at most 2x native speed online (offline is 1x)
	if not (eff <= 2.0): fails += 1
	# the waits stay fast, offline untouched, draw (move) unchanged
	for m in ["chain_wait", "marker_wait", "wait", "battle_result"]:
		if not is_equal_approx(DP.clock_scale_for(true, false, m, ""), DP.NET_EFFECT_RATE): fails += 1
	if not is_equal_approx(DP.clock_scale_for(false, false, "card_effect", ""), 1.0): fails += 1
	if not is_equal_approx(DP.clock_scale_for(true, false, "move", "") * d, 1.0 / DP.ANIM_SLOW): fails += 1
	print("RESULT ", "FAIL" if fails > 0 else "PASS", " fails=", fails)
	quit(1 if fails > 0 else 0)
