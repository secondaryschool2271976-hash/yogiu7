extends Node
## Cell: the affect-icon layer with one of its frames absent, or present but unloadable.
##
## SITES UNDER TEST: scenes/duel/duel_affect.gd `_composed()` -
##   :160  `var loop_h := int(loop_tex.get_height())`      after `if loop_tex == null: return null`
##   :168  `var mask := mask_tex.get_image()`               after `if mask_tex == null: return null`
## (line numbers at 22dab6e3; both guards were added by 33a47ea2).
##
## THE ARM SHAPE IS NOT "DELETE THE FRAME", and that is the first thing this cell measures.
## `_composed()` opens with
##     if not Assets.exists(path) or not Assets.exists(loop_path): return null
## so deleting either frame returns at that gate BEFORE both guarded lines - in the pre-patch tree
## too, because the gate predates the patch. A deleted frame therefore cannot produce a red at
## either site. The shape that reaches the two guards is a frame that is PRESENT but does not load:
## exists() true, texture() null (a 0-byte file). --shape selects which shape this run is on and
## the reading says which gate answered.
##
## ARGUMENTS
##   --shape=absent|corrupt   which pack variant this run is on (default corrupt)
##   --frame=loop|mask        which of the two sites: loop_blue (site :160) or ico_equip (:168)
##   --shots=DIR --frames=N   pictures and window length
##   --control=1              dereference the absent frame with no guard, so this run logs the
##                            null-call error; the green run leaves it off and must log none
##
## SCOPE, and it changes what this cell means: DuelAffect is instantiated by exactly ONE file in
## the tree, scenes/duel/replay_viewer.gd, so the affect icons are a REPLAY-screen feature and no
## live-duel screen builds the layer. This cell builds the real class on a real duel from the Test
## screen (Game.open_card_effect_test) and gives it one mark, so `_draw` -> `_composed` runs through
## real code with the real pack. THE GUARD IS MEASURED; THE PLAYER PATH TO IT IS NOT.
##
## TRAPS
##   - No --headless: this needs a display.
##   - Do not pass --shot without --shot-frames (autoload/debug.gd quits at its own frame 60).
##   - 0-byte, not deleted, for the shape that reaches the guards; see above.
##   - The first Godot launch after a kill can print only the banner and hang; re-run it.
##
##   xvfb-run -a -s "-screen 0 1300x900x24" godot --path game \
##     res://tests/affect_frame_missing_cell.tscn -- --data=<pack> --shape=corrupt --frame=loop

const LOOP_REL := "yugi/duel/effect/loop_blue.bmp"
const MASK_REL := "yugi/duel/effect/ico_equip.bmp"

var shots := ""
var frames := 60
var control := false
var shape := "corrupt"
var frame_kind := "loop"
var _fails := 0
var _draws := 0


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
	shape = _arg("shape", "corrupt")
	frame_kind = _arg("frame", "loop")
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _probe_rel() -> String:
	return LOOP_REL if frame_kind == "loop" else MASK_REL


func _run() -> void:
	Game.open_card_effect_test({"game": "yugi"})
	await _frames(10)
	var screen: Node = Game._screen
	_check(screen != null, "a duel screen is up")
	if screen == null:
		_finish()
		return
	var duel: Object = screen.get("_duel")
	_check(duel != null, "the screen carries a real duel")
	if duel == null:
		_finish()
		return
	var rel := _probe_rel()
	print("SHAPE %s frame=%s present=%s loads=%s" % [
		shape, rel, str(Assets.exists(rel)), str(Assets.texture(rel) != null)])
	if shape == "absent":
		_check(not Assets.exists(rel), "the frame is absent, so _composed returns at the exists() gate")
	else:
		_check(Assets.exists(rel), "the frame is present, so the exists() gate lets it through")
		_check(Assets.texture(rel) == null, "the frame does not load, so texture() is null")
	# The real layer, on the real duel, with one mark so _draw -> _composed runs.
	var affect := DuelAffect.new()
	affect.setup(duel, "yugi")
	screen.add_child(affect)
	affect.set("_hovered", {"p": 0, "loc": 0, "i": 0})
	affect.set("_marks", [[0, 0, 1]])
	affect.connect("draw", func() -> void: _draws += 1)
	affect.queue_redraw()
	# One redraw per frame, so the window is a count of real _draw -> _composed passes, not one.
	for i in frames:
		affect.queue_redraw()
		await get_tree().process_frame
	print("MEASURE affect_draws=%d marks=%s" % [_draws, str(affect.get("_marks"))])
	_check(_draws > 0, "the affect layer redrew during the window")
	await _shot("%s_%s" % [frame_kind, shape])
	if control:
		print("CONTROL begin: the same frame dereferenced with no guard")
		var w := _deref_probe(rel)
		print("CONTROL end width=%d" % w)
		await _frames(2)
	_finish()


## Kept out of _run on purpose: the engine aborts the function that makes the null call.
func _deref_probe(rel: String) -> int:
	var probe: Texture2D = Assets.texture(rel)
	return probe.get_width()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
