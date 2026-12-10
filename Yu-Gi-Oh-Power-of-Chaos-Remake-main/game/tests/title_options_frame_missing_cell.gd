extends Node
## Cell: the OPTIONS screen with its own frames missing from the pack.
##
## SITE UNDER TEST: scenes/title/title_options.gd
##   :62   `_piece_size()`  - `_tex[12].get_height()`, joey only (the slider piece is 67x23).
##   :83   `_hit()`         - `_tex[item].get_size()` for the hover items 4..9.
##   :91   `handle_input()` - `_tex[0].get_size()`, the plate that decides "outside".
##   :168  `_warp()`        - `_tex[item].get_size() / 2`, the keyboard pointer target.
##   :226/:228/:229 `_draw()` - `_tex[3].get_width()/get_height()`, the bit-depth strip.
## `_ready` fills `_tex` with `Assets.texture(...)` and never filters nulls, so a pack missing an
## `op_*.bmp` puts nulls in that array. The arm is 0-byte, not deleted: `Assets.exists()` stays
## true and `texture()` returns null, which is the shape the row exists for.
##
## WHAT THE PLAYER SEES IF IT CRASHES: the options screen opens and then never draws - the plate,
## the window/fullscreen choices and the volume slider stay missing, and the hover that decides
## what is under the pointer errors every frame, so the screen stops responding to the mouse.
##
## ARGS --data=DIR --shots=DIR --duelists=yugi,kaiba,joey

var _fails := 0
var _draws := 0
var _shots := "/tmp/optfm"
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


func _watchdog() -> void:
	await get_tree().create_timer(40.0).timeout
	print("CELL RESULT: FAIL (watchdog: the run never finished)")
	get_tree().quit(2)


func _ready() -> void:
	var data := _arg("data")
	if data != "":
		Paths.data_dir = data
	_shots = _arg("shots", _shots)
	var d := _arg("duelists")
	if d != "":
		duelists = Array(d.split(","))
	Assets.set_language("e")
	Assets.lang = "e"
	get_window().size = Vector2i(800, 600)
	_watchdog.call_deferred()
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	for g in duelists:
		var opt: Node2D = load("res://scenes/title/title_options.gd").new(g)
		opt.connect("draw", func() -> void: _draws += 1)
		add_child(opt)
		await _frames(4)
		var tex: Array = opt.get("_tex")
		var nulls := 0
		for t in tex:
			if t == null:
				nulls += 1
		print("TEX %s count=%d nulls=%d" % [g, tex.size(), nulls])
		_check(nulls > 0, "%s control: the option frames this run removed really are null (%d of %d)" % [g, nulls, tex.size()])
		var piece: Variant = opt.call("_piece_size")
		print("PIECE %s %s" % [g, str(piece)])
		_check(piece is Vector2 and piece.x >= 0.0 and piece.y >= 0.0,
			"%s the slider still measures its piece (%s)" % [g, str(piece)])
		var hit: Variant = opt.call("_hit", Vector2(400, 300))
		print("HIT %s %s" % [g, str(hit)])
		_check(hit is int, "%s the pointer hit test returns with the frames missing (%s)" % [g, str(hit)])
		var mv := InputEventMouseMotion.new()
		mv.position = Vector2(400, 300)
		mv.global_position = mv.position
		opt.call("handle_input", mv)
		opt.call("tick")
		opt.call("_warp", 3)
		opt.set("bits", 16)
		opt.queue_redraw()
		await _frames(4)
		print("DRAWS %d" % _draws)
		_check(_draws > 0, "%s the options screen drew with the frames missing (draws=%d)" % [g, _draws])
		await _shot("options_frame_missing_%s" % g)
		opt.queue_free()
		await _frames(2)
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
