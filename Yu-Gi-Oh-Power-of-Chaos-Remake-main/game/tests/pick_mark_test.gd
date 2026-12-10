extends Node
## Pick mark: the card the player activates stays outlined while the engine catches up.
## Measured 2026-12-10 (guest, Activate pick, 30 Hz): 11 of the 17 frames between the pick and the
## effect starting show nothing (four gaps, 2+3+4+2). The mark covers that window. It does NOT make
## the engine faster: the 17 frames are the same with and without it.
const DP := preload("res://scenes/duel/duel_presentation.gd")

var failed := 0


func _wipe(dp) -> void:
	# the presentation clears every child each frame (_render -> _clear); mimic that here
	for c in dp.get_children():
		c.free()


func _outlines(dp) -> Array:
	var out := []
	for c in dp.get_children():
		if c is Line2D:
			out.append(c)
	return out


func _check(label: String, ok: bool) -> void:
	if ok:
		print("  OK   ", label)
	else:
		failed += 1
		print("  FAIL ", label)


func _ready() -> void:
	var dp = DP.new("yugi")
	add_child(dp)
	_check("mark is clear before any pick", not bool(dp.get("_pick_mark_armed")))
	_check("nothing is drawn for a clear mark", _outlines(dp).size() == 0)
	dp.call("pick_mark", Vector2(319.0, 552.0))
	_check("pick arms the mark", bool(dp.get("_pick_mark_armed")))
	_wipe(dp)
	dp.call("_render_pick_mark")
	var lines := _outlines(dp)
	_check("render adds exactly one outline", lines.size() == 1)
	var line: Line2D = null if lines.is_empty() else lines[0]
	_check("outline draws above the card sprites (z_index %d)" % (line.z_index if line != null else -1), line != null and line.z_index > DP.PORTRAIT_Z)
	_check("outline is a closed 4-point box", line != null and line.closed and line.points.size() == 4)
	# The engine's effect arriving is the normal clear.
	dp.set("active", {"mode": "card_effect"})
	dp.call("_tick_pick_mark")
	_wipe(dp)
	dp.call("_render_pick_mark")
	_check("card_effect clears the mark", not bool(dp.get("_pick_mark_armed")) and _outlines(dp).size() == 0)
	# Interrupt: the effect never arrives (disconnect, cancel, error). The deadline must clear it.
	dp.set("active", {})
	dp.call("pick_mark", Vector2(319.0, 552.0))
	_wipe(dp)
	dp.call("_render_pick_mark")
	_check("second pick re-arms the mark", bool(dp.get("_pick_mark_armed")) and _outlines(dp).size() == 1)
	dp.set("_pick_mark_until", Time.get_ticks_msec() - 1)
	dp.call("_tick_pick_mark")
	_wipe(dp)
	dp.call("_render_pick_mark")
	_check("deadline clears the mark when no card_effect arrives", not bool(dp.get("_pick_mark_armed")) and _outlines(dp).size() == 0)
	_check("deadline is bounded at %d ms" % DP.PICK_MARK_MS, DP.PICK_MARK_MS > 0 and DP.PICK_MARK_MS <= 8000)
	# A card in flight keeps the outline alive past the deadline (the hold starts at landing), but a
	# flight that never lands must not hold it forever: the ceiling clears it whatever the mode is.
	dp.call("pick_mark", Vector2(319.0, 552.0))
	dp.set("active", {"mode": "move"})
	dp.set("_pick_mark_until", Time.get_ticks_msec() - 1)
	dp.call("_tick_pick_mark")
	_check("a flight refreshes the deadline instead of clearing the mark", bool(dp.get("_pick_mark_armed")))
	_check("the ceiling is longer than the hold (%d > %d ms)" % [DP.PICK_MARK_CEILING_MS, DP.PICK_MARK_MS], DP.PICK_MARK_CEILING_MS > DP.PICK_MARK_MS)
	dp.set("_pick_mark_armed_at", Time.get_ticks_msec() - DP.PICK_MARK_CEILING_MS - 1)
	dp.call("_tick_pick_mark")
	_wipe(dp)
	dp.call("_render_pick_mark")
	_check("a flight that never lands clears the mark at the ceiling", not bool(dp.get("_pick_mark_armed")) and _outlines(dp).size() == 0)
	print("PICK MARK ", "PASS" if failed == 0 else "FAIL")
	get_tree().quit(0 if failed == 0 else 1)
