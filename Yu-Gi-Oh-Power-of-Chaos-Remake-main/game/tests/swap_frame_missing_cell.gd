extends Node
## Cell: the Yugi side-deck ("swap") screen with the swap frame absent from the pack.
##
## SITE UNDER TEST: scenes/deck_editor/deck_editor.gd `_draw_swap()` -
## `_script_tex("kaban_swap", 2).get_width()` (2267), `...get_size()` (2272) and, for Kaiba/Joey,
## `_draw_swap_composition()` (2289). All three take the same layout entry, `kaban_swap` index 2 =
## `card_koukan/r_up.bmp` -> yugi/deck_c/card_koukan/r_up.webp in the pack. None of the three has a
## null check at 22dab6e3.
##
## REACHABILITY IS THE POINT: `_draw_swap()` is called from exactly one place, `_draw()` at 2144,
## and only while `_swap` is true. Opening the deck editor draws the normal editor, so a plain open
## comes back green and says nothing about these three lines. The screen a player reaches is the
## side deck between duels of a match: `Game.continue_match(game)` builds the editor with
## mode "swap" (state 7 of 0x435410). This cell enters it that way and asserts `_swap` is on
## before it reads anything.
##
## THE GUARD (added after this arm was first run, 2026-12-10): `_draw_swap()` takes the frame into
## a local and only composes when it is not null, and `_draw_swap_composition()` returns early on a
## null frame. The red for the arm is the same tree before that guard (/tmp/w143red, 22dab6e3), the
## same variant and this same cell, 60-frame window: 70 null-call errors at :2267 on yugi and 70 at
## :2289 on kaiba; with the guard in, the same two runs give 0 null-call errors, 0 SCRIPT ERROR and
## 60 draws each, and the screen finishes instead of aborting mid-function.
##
## ARGUMENTS
##   --shots=DIR    save pictures there (the cell saves its own; it never uses --shot)
##   --frames=N     frames to run before the verdict (default 120)
##   --control=1    dereference the absent frame with no guard, so the engine prints the null-call
##                  error in this run; the green run leaves it off and must log none.
##
## TRAPS
##   - No --headless: this needs a display.
##   - Do not pass --shot without --shot-frames: autoload/debug.gd quits the tree at its own frame
##     60 and the run prints no verdict. This cell saves its own pictures.
##   - Delete the frame from a pack variant; do not rewrite a layout (kaban_swap.txt names
##     `card_koukan/r_up.bmp`, and a rewritten name that does not exist gives missing=[] plus an
##     out-of-bounds from a control block).
##   - The first Godot launch after a kill can print only the banner and hang; re-run it.
##
##   xvfb-run -a -s "-screen 0 1300x1600x24" godot --path game \
##     res://tests/swap_frame_missing_cell.tscn -- --data=<pack> --shots=/tmp/arm5

var shots := ""
var frames := 120
var game_id := "yugi"
var control := false
var _fails := 0
var _draws := 0
## Same layout entry in every game's own folder: the yugi variant is the narrowest arm, and the
## kaiba/joey variants are the wide one because _draw_swap_composition takes the same entry.
func frame_rel() -> String:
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
	control = _arg("control", "0") == "1"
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
	_check(bool(screen.get("_swap")), "the editor is in swap mode (the only state that draws _draw_swap)")
	screen.connect("draw", func() -> void: _draws += 1)
	print("FRAME %s present=%s" % [frame_rel(), str(Assets.exists(frame_rel()))])
	_check(not Assets.exists(frame_rel()), "the swap frame is absent from this pack")
	await _frames(frames)
	print("MEASURE draws=%d" % _draws)
	_check(_draws > 0, "the swap screen redrew during the window")
	await _shot("swap_missing")
	if control:
		print("CONTROL begin: the same absent frame dereferenced with no guard")
		var w := _deref_probe()
		print("CONTROL end width=%d" % w)
		await _frames(2)
	_finish()


## Kept out of _run on purpose: the engine aborts the function that makes the null call, so the
## control lives in its own function and the verdict still prints after it.
func _deref_probe() -> int:
	var probe: Texture2D = Assets.texture(frame_rel())
	return probe.get_width()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
