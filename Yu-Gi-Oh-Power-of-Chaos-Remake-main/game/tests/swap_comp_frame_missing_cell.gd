extends Node
## Cell: the kaiba swap screen's composition with its own frames PRESENT but unloadable.
##
## SITES UNDER TEST: scenes/deck_editor/deck_editor.gd `_draw_swap_composition()` -
##   :2320  `var image := texture.get_image()`  where
##          `texture := _script_tex("kaban_swap", int(command.index))` has no null test.
##   :2333  `var clipped := region.intersection(Rect2(Vector2.ZERO, texture.get_size()))`
## The entry guard at :2296-2298 covers kaban_swap index 2 only; the loop takes a different index
## per composition command, so a missing frame at any other index reaches both lines.
##
## PRECONDITION, and it is why the plain swap screen is green: `composition()` emits the kaiba
## number commands (the only commands that carry a group AND a non-2 index into this branch) only
## when the swap balance is non-zero. The cell FORCES balance/previous_balance so the branch is
## reached; a player reaches it by actually moving a card between the side deck and the trunk.
## That is stated in the verdict: this proves the lines are live, it does not prove the player path.
##
##   xvfb-run -a -s "-screen 0 1300x1600x24" godot --path game \
##     res://tests/swap_comp_frame_missing_cell.tscn -- --data=<pack> --frames=60

var _fails := 0
var _draws := 0
var frames := 60


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	if _arg("frames") != "":
		frames = int(_arg("frames"))
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata_k2320")
	Paths.data_dir = data
	print("PACK data=%s" % data)
	Game.continue_match("kaiba")
	await _frames(10)
	var screen: Node = Game._screen
	_check(screen != null and str(screen.get_script().resource_path).ends_with("deck_editor.gd"),
		"screen is the deck editor")
	if screen == null:
		_finish()
		return
	_check(bool(screen.get("_swap")), "the editor is in swap mode")
	var t: Object = screen.get("_swap_transition")
	print("TRANSITION %s" % str(t != null))
	var amount := int(_arg("balance", "-3"))
	if t != null:
		t.call("set_balance", amount)
		print("BALANCE set_balance(%d) - the product's own transition, the same call the swap action makes at deck_editor.gd:2891/:2987. old_index=%s new_index=%s balance=%s prev=%s" % [
			amount, str(t.get("old_index")), str(t.get("new_index")), str(t.get("balance")), str(t.get("previous_balance"))])
	print("PROBE idx3_null=%s idx2_null=%s" % [
		str(screen.call("_script_tex", "kaban_swap", 3) == null),
		str(screen.call("_script_tex", "kaban_swap", 2) == null)])
	screen.connect("draw", func() -> void: _draws += 1)
	for i in frames:
		screen.queue_redraw()
		await get_tree().process_frame
	print("MEASURE draws=%d" % _draws)
	_check(_draws > 0, "the swap screen redrew during the window")
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
