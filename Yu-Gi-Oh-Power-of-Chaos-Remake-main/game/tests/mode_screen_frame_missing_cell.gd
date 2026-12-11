extends Node
## Cell: the duel-mode screen with a title frame missing from the pack.
##
## SITE UNDER TEST: scenes/title/duel_mode_screen.gd
##   :134  `_cut_row(tex, ...)`  - `tex.get_image()` with the only null test in that function on
##                                  `img`, i.e. AFTER the deref, so a null frame crashes here.
##   :162  `_rows_bottom()`      - `_frames[0].get_height()` behind `if not _frames.is_empty()`.
##   :174  `_row_rect(i)`        - `_frames[0].get_width()` on the same condition.
##   :446  `_draw()`             - `frame.get_height()` with `var frame := _frames[0]`.
##   :447  `_draw()`             - `frame.get_width()`.
## `_read_art` fills `_frames` with `Assets.texture(...)` and never filters nulls, so a pack
## missing a `menu_?_d_ani*.webp` puts nulls in that array.
##
## WHAT THE PLAYER SEES IF IT CRASHES: the mode panel never finishes drawing - the four rows and
## the glow strip do not appear, and the engine error repeats every frame. On Joey it dies one
## step earlier, while the screen is still being built, so the panel never comes up at all.
##
## ARGS --data=DIR --shots=DIR --duelists=yugi,kaiba,joey

var _fails := 0
var _draws := 0
var _shots := "/tmp/msfm"
var duelists := ["yugi", "kaiba", "joey"]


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
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_shots)
	get_viewport().get_texture().get_image().save_png(_shots.path_join(name + ".png"))
	print("shot: ", name)


func _ready() -> void:
	var data := _arg("data")
	if data != "":
		Paths.data_dir = data
	_shots = _arg("shots", _shots)
	var d := _arg("duelists")
	if d != "":
		duelists = Array(d.split(","))
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	for g in duelists:
		var screen: Node2D = load("res://scenes/title/duel_mode_screen.gd").new()
		add_child(screen)
		screen.connect("draw", func() -> void: _draws += 1)
		screen.call("setup", g)
		await _frames(6)
		var base_tex: Variant = screen.get("_base_tex")
		var frames: Array = screen.get("_frames")
		var nulls := 0
		for f in frames:
			if f == null:
				nulls += 1
		var rows: Array = screen.get("_rows")
		print("FRAME_STATE %s base_null=%s frames=%d frames_null=%d rows=%d" % [
			g, str(base_tex == null), frames.size(), nulls, rows.size()])
		_check(base_tex != null, "%s control: the panel art is present, only the glow frames are missing" % g)
		_check(frames.size() > 0 and nulls > 0, "%s control: the missing glow frame really is null in _frames (frames=%d nulls=%d)" % [g, frames.size(), nulls])
		# With the frame missing the screen still has to lay itself out: the rows come from the
		# panel art, and only the glow strip is gone.
		var row_h: float = screen.call("_row_height")
		var row0: Rect2 = screen.call("_row_rect", 0)
		var back: Rect2 = screen.call("_back_rect")
		print("ROW_H %s h=%.2f" % [g, row_h])
		print("LAYOUT %s row0=%s back=%s" % [g, str(row0), str(back)])
		_check(row0.size.x > 1.0 and row0.size.y > 1.0, "%s the rows still get a size with the frame missing (row0=%s)" % [g, str(row0)])
		_check(back.size.x > 1.0, "%s the back button still gets a size (back=%s)" % [g, str(back)])
		await _shot("mode_frame_missing_%s" % g)
		screen.queue_free()
		await _frames(2)
	print("DRAWS %d" % _draws)
	_check(_draws > 0, "the screen drew at least once with the frame missing (draws=%d)" % _draws)
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
