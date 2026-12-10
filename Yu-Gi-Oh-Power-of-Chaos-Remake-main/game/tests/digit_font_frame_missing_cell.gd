extends Node2D
## Cell: the deck-count digit font with its strip missing from the pack.
##
## SITE UNDER TEST: core/digit_font.gd
##   :54  `height()`  - `digits.get_height()` with no null test.
##   :69  `draw()`    - `digits.get_height()` in the source rect, and `digits` handed to
##                      draw_texture_rect_region, with no null test.
##   :29  `detect_pitch()` - `tex.get_image()`. NOT reachable today: all six DigitFont.new call
##        sites (deck_editor.gd:358-361, card_list.gd:151-152) pass an explicit pitch > 0, and
##        `_init` only calls detect_pitch when pitch <= 0. It is kept here as the forced case, so
##        that the day someone constructs a font without a pitch the red is already written.
##
## The deck editor builds these fonts from `%s/deck_c/font.txt` and draws the deck count with
## them every frame, so a pack missing `font/font_big.bmp` is a live path, not a hypothetical.
##
## WHAT THE PLAYER SEES IF IT CRASHES: the deck editor's deck-count digits (the "40/60" counter
## and the bag count) never draw, and the engine error repeats every frame the editor draws.
##
## ARGS --data=DIR --shots=DIR --game=yugi --forced_pitch=0|1

var _fails := 0
var _shots := "/tmp/dfm"
var game := "yugi"
var forced := false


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
	game = _arg("game", game)
	forced = _arg("forced_pitch", "0") == "1"
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var dir := "%s/deck_c/" % game
	var layout: Layout = Assets.layout(dir + "font.txt")
	_check(layout != null, "control: the font layout loads")
	if layout == null:
		_finish()
		return
	# The deck editor's own four fonts: font_big, font_big_red, font_small and font_stats.
	var specs := [[0, 10], [1, 10], [2, 9], [5, 6]]
	var nulls := 0
	for s in specs:
		var tex: Texture2D = Assets.texture(dir + layout.resource(int(s[0])))
		if tex == null:
			nulls += 1
		print("FONT index=%d tex_null=%s" % [int(s[0]), str(tex == null)])
		var pitch: float = float(s[1])
		if forced:
			pitch = 0.0   # the shape no caller uses today: pitch omitted, detect_pitch runs
		var f := DigitFont.new(tex, null, "", null, pitch)
		print("FONT index=%d glyph_width=%.2f" % [int(s[0]), f.glyph_width])
		# The two reads the deck editor makes of a font every frame it draws.
		print("FONT index=%d height=%.1f width=%.1f" % [int(s[0]), f.height(), f.text_width("40")])
		f.draw(self, "40", Vector2(40 + int(s[0]) * 60, 40))
		_check(f.height() >= 0.0, "font %d still reports a height with the strip missing (%.1f)" % [int(s[0]), f.height()])
	_check(nulls == specs.size(), "control: every font strip this run needs is missing (null=%d of %d)" % [nulls, specs.size()])
	await _frames(3)
	await _shot("digit_font_frame_missing_%s" % game)
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
