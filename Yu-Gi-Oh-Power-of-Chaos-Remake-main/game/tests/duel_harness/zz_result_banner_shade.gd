extends Node
## RED-BEFORE / GREEN-AFTER for the result banner (op 0x04).
##
## The claim: a win/lose/draw banner sets _start_banner_shade and _shade_on, and only op 0x14 has a site
## that clears _shade_on - so the result banner leaves both flags set until _visual.reset(), which freezes
## mask_one_active (normal_duel.gd:469), the phase plate, _phase_gate (normal_duel.gd:943-946) and every
## clock in online_turn_timer (online_turn_timer.gd:156-158).
##
## THE CELL: drive a result banner to its end and assert BOTH flags are false. Before the fix this reds.
## RUN: godot --headless --path game res://tests/duel_harness/zz_result_banner_shade.tscn -- --data=/tmp/data

var _fails := 0

func _ready() -> void:
	var datap := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="): datap = str(a).substr(7)
	if datap == "":
		print("== RESULT BANNER PROBE REFUSED: no --data=")
		get_tree().quit(2)
		return
	var op := 0x04
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--op="): op = int(str(a).substr(5))
	var duel = Duel.create(datap, "yugi")
	var vis = load("res://scenes/duel/duel_presentation.gd").new("yugi")
	vis.reset(duel)
	# The result banner, exactly as _collect_visual_events builds it for op 0x04 (duel_presentation.gd:1046-1050).
	vis.pending.append({"mode": "banner", "op": op, "asset": "duel_win_?", "frames": 64, "p": 0})
	# The begin path loads a texture and cannot run headless, so the probe enters the same state the engine
	# enters at duel_presentation.gd:2294-2305 for a banner: the shade switched on and the flag set.
	vis.active = vis.pending.pop_front()
	vis._shade_on = true
	vis._shade_c = 0
	vis._start_banner_shade = true
	vis._tick_shade()
	vis.frame = 0
	var start_set := false
	var frames := 0
	for i in 400:
		vis.advance(1.0 / 60.0)
		frames += 1
		if bool(vis._start_banner_shade) and not start_set:
			start_set = true
			print("   banner began at tick %d: start_shade=%s shade_on=%s shade_c=%d" % [i, str(vis._start_banner_shade), str(vis._shade_on), int(vis._shade_c)])
		if vis.active.is_empty() and vis.pending.is_empty() and bool(vis._shade_on) and i > 20:
			break
	var sh: bool = bool(vis._start_banner_shade)
	var on: bool = bool(vis._shade_on)
	var c: int = int(vis._shade_c)
	var busy: bool = bool(vis.busy())
	print("== BANNER op=0x%x: after %d ticks start_shade=%s shade_on=%s shade_c=%d busy=%s active=%s pending=%d" % [
			op, frames, str(sh), str(on), c, str(busy), str(vis.active), vis.pending.size()])
	if not start_set:
		print("  !! the banner never began; the cell measured nothing")
		_fails += 1
	elif sh or on:
		print("  CELL RED: the result banner left the shade set - start_shade=%s shade_on=%s. This is the lock: mask_one_active stays false, the plate never ticks, the gate stays true, presenting stays true, and every online clock is frozen." % [str(sh), str(on)])
		_fails += 1
	else:
		print("  CELL GREEN: the result banner cleared both flags")
	print("== RESULT BANNER PROBE DONE fails=%d" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
