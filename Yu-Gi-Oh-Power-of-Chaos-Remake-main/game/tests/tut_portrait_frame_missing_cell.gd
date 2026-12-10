extends Node
## Cell: the Yugi tutorial menu with one blink frame of the lesson portrait absent from the pack.
##
## SITE UNDER TEST: scenes/duel/tutorial_overlay.gd `_feature()` - at 22dab6e3 the guard is
## `if tex == null: return` on the line before
## `var size := Vector2(tex.get_width(), tex.get_height() / 2)`.
## The frame is the blink art of the lesson portrait: `_portrait.resource(1)` from
## yugi/tutorial/bustup_l.txt = `bustup/me_1.bmp` -> bustup/me_1.webp in the pack.
## `_feature(1, ...)` and `_feature(2, ...)` run inside `_draw()` only while `_blink < 4`, and only
## after the base portrait itself resolved, so the site needs the portrait on screen and a few
## ticks to reach it.
##
## ARGUMENTS
##   --shots=DIR    save pictures there (the cell saves its own; it never uses --shot)
##   --frames=N     frames to run before the verdict (default 240)
##   --control=1    after the verdict, dereference the same absent frame with no guard, so the
##                  engine prints the null-call error the site would have raised before the guard.
##                  The green run leaves this off and must log no such error.
##
## READS, per run
##   FRAME ... present=false        the frame really is absent from this pack
##   MEASURE ... counter, draws     the portrait reached its drawing band and the overlay redrew
##   "Recurso no encontrado: ...me_1.bmp" in the log   the site asked for the absent frame
##   "Cannot call method" in the log                   the guard did not hold (or the control fired)
##   the picture   the blink frame is absent and nothing is drawn in its place - no rectangle, no
##                 1x1, no element at 0,0. The policy is no crash AND no fake art: a missing frame
##                 must look absent, so a green log alone is not the verdict.
##
## TRAPS (all learned the hard way in this repo)
##   - No --headless: the cell needs a display. Run it under xvfb-run.
##   - Do not pass --shot without --shot-frames: autoload/debug.gd reads --shot itself and quits
##     the tree at its own frame 60, so the run prints no verdict. This cell saves its own
##     pictures from the viewport, so it never passes --shot.
##   - Delete the frame file from a pack variant; never rewrite a layout to point at a name that
##     does not exist. The layout spells frames with a language letter (menu_?_x.bmp) and a
##     rewritten name gives missing=[] plus an out-of-bounds from a control block.
##   - The first Godot launch after a kill can print only the engine banner and hang to the
##     timeout. A killed run is re-run, never reasoned from.
##
##   xvfb-run -a -s "-screen 0 900x1500x24" godot --path game \
##     res://tests/tut_portrait_frame_missing_cell.tscn -- --data=<pack> --shots=/tmp/arm1

var shots := ""
var frames := 240
var control := false
var _fails := 0
var _draws := 0
const FRAME_REL := "yugi/tutorial/bustup/me_1.bmp"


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
	get_window().size = Vector2i(800, 1422)
	_run.call_deferred()


func _run() -> void:
	Game.open_tutorial("yugi")
	await _frames(6)
	var screen: Node = Game._screen
	_check(screen != null and str(screen.get_script().resource_path).ends_with("tutorial_menu.gd"),
		"screen is the Yugi tutorial menu")
	if screen == null:
		_finish()
		return
	var overlay: Node = screen.get("_overlay")
	_check(overlay != null, "the tutorial overlay is built")
	if overlay == null:
		_finish()
		return
	overlay.connect("draw", func() -> void: _draws += 1)
	# exists() does not warm the texture cache, so the warning the site prints is the site's own.
	print("FRAME %s present=%s" % [FRAME_REL, str(Assets.exists(FRAME_REL))])
	_check(not Assets.exists(FRAME_REL), "the blink frame is absent from this pack")
	await _frames(frames)
	print("MEASURE portrait_visible=%s counter=%d overlay_draws=%d ticks=%d" % [
		str(overlay.get("portrait_visible")), int(overlay.get("counter")), _draws,
		int(overlay.get("_ticks"))])
	_check(bool(overlay.get("portrait_visible")), "the portrait is on screen")
	_check(int(overlay.get("counter")) > 16, "the portrait reached its drawing band (counter > 16)")
	_check(_draws > 0, "the overlay redrew during the window")
	await _shot("portrait_missing")
	if control:
		print("CONTROL begin: the same absent frame dereferenced with no guard")
		var w := _deref_probe()
		print("CONTROL end width=%d" % w)
		await _frames(2)
	_finish()


## Kept out of _run on purpose: the engine aborts the function that makes the null call, so the
## control lives in its own function and the verdict still prints after it.
func _deref_probe() -> int:
	var probe: Texture2D = Assets.texture(FRAME_REL)
	return probe.get_width()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
