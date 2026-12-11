extends Node
## Cell: the deck editor's swap screen with the NUMBER STRIP missing from the pack.
##
## SITES UNDER TEST: scenes/deck_editor/deck_editor.gd, the three font-strip guards added after
## this band was found unarmed - `if strip == null: continue` in _draw_swap() (:2281, the yugi
## number layer) and in _draw_swap_composition() (:2307, kaiba/joey), and the `strip_tex` split at
## :2323-2324 for the kaiba surface cache. The frames are yugi/deck_c/font/font_maisuu.webp
## (layout index 12) and font_maisuu_s.webp (index 13).
##
## WHY THIS IS NOT THE SWAP CELL: swap_frame_missing_cell asserts the kaban_swap frame is ABSENT.
## This cell asserts it is PRESENT (inverted on purpose), so a failure here cannot be that cell's
## precondition failing. The only frame missing here is the font strip, and it is PRESENT-BUT-
## UNLOADABLE (0 bytes): exists() true, texture() null - deleting it would return early on
## Assets.exists and never reach the guard.
##
## THE TRAP, and it is why a plain open of this screen proves nothing: swap_arrow_transition.gd
## layers() emits a "number" layer for yugi only when `old_index != 3` or `balance != 0`. With no
## side-deck swap made, neither holds, the arrow and the alpha layer draw, the font is never asked
## for, and the run comes back clean on a tree with the guards removed. This cell sets the
## transition balance to a non-zero value and forces a redraw, which is a DIRECT SETUP of the
## transition state and not the player path; the player path is a real side-deck swap and is NOT
## driven here.
##
## THE CELL ASSERTS ON THE LOG, NOT ON THE EXIT STATUS: a null call prints SCRIPT ERROR and the
## engine aborts the drawing function, and the cell still finishes clean. Run it with
##   --frames=60 ... 2>&1 | grep -c "SCRIPT ERROR"
## and read 0 on the guarded tree; on the guard-removed tree the same run prints
## "Cannot call method 'get_height' on a null value" at deck_editor.gd:2281.
##
## TRAPS
##   - No --headless; this needs a display.
##   - Never pass --shot: autoload/debug.gd quits the tree at its own frame 60. The cell saves its
##     own picture under --shots.
##   - 0-byte the frames; do not rewrite a layout.
##
##   xvfb-run -a -s "-screen 0 1300x1600x24" godot --path game \
##     res://tests/font_strip_missing_cell.tscn -- --data=<pack> --shots=/tmp/fontband

var shots := ""
var frames := 60
var game_id := "yugi"
var _fails := 0
var _draws := 0

func font_rel() -> String:
	return "%s/deck_c/font/font_maisuu.bmp" % game_id

func arrow_rel() -> String:
	return "%s/deck_c/card_koukan/r_up.bmp" % game_id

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

func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots)
	get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))
	print("shot: ", name)

func _ready() -> void:
	shots = _arg("shots")
	if _arg("frames") != "":
		frames = int(_arg("frames"))
	if _arg("game") != "":
		game_id = _arg("game")
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()

func _run() -> void:
	Game.continue_match(game_id)
	await _frames(8)
	var screen: Node = Game._screen
	_check(screen != null and str(screen.get_script().resource_path).ends_with("deck_editor.gd"),
		"screen is the deck editor")
	if screen == null:
		_finish()
		return
	print("MEASURE swap=%s" % str(screen.get("_swap")))
	_check(bool(screen.get("_swap")), "the editor is in swap mode")
	_check(Assets.exists(arrow_rel()), "the kaban_swap arrow frame IS present (the swap cell's precondition, inverted)")
	print("FRAME font present=%s null_tex=%s" % [str(Assets.exists(font_rel())), str(Assets.texture(font_rel()) == null)])
	_check(Assets.exists(font_rel()) and Assets.texture(font_rel()) == null,
		"the font strip is present-but-unloadable (0 bytes)")
	var tr = screen.get("_swap_transition")
	tr.set_balance(1)
	print("MEASURE balance=%d old_index=%d new_index=%d" % [int(tr.balance), int(tr.old_index), int(tr.new_index)])
	_check(int(tr.balance) != 0 or int(tr.old_index) != 3, "a number layer is emitted (balance or index moved)")
	screen.connect("draw", func() -> void: _draws += 1)
	screen.queue_redraw()
	await _frames(frames)
	print("MEASURE draws=%d" % _draws)
	_check(_draws > 0, "the swap screen redrew during the window")
	await _shot("font_missing")
	_finish()

func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
