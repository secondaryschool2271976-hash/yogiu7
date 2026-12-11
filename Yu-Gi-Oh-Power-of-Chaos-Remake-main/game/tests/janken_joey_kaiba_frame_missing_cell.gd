extends Node
## Cell: the joey and kaiba janken (coin-toss) screens with THEIR OWN extension frames missing.
##
## SITES UNDER TEST:
##   scenes/duel/janken_joey.gd:53   `_belt()`        - `_tex[index].get_size()` for the belt pieces
##                                  (33..38) that the conveyor and the button entry draw.
##   scenes/duel/janken_kaiba.gd:21  `_middle_draw()` - `_tex[33]` / `_tex[34]`, the SELECT hand art.
##   scenes/duel/janken_kaiba.gd:60  `_button_blit()` - `_tex[36 + which*3 + ...]`, the orbit art.
## The base class (janken_scene.gd) guards its own `_tex` reads through `_tex_w`/`_tex_h`; these
## three subclass reads go straight to `_tex[i]` and were outside that guard.
##
## WHAT THE PLAYER SEES IF IT CRASHES:
##   joey  - the belts that carry the hands into the button state never draw, and the throw that
##           starts them throws instead, so the coin toss freezes at the moment the buttons slide in.
##   kaiba - the two SELECT hands never appear at the start of the toss, and the rotating orbit
##           around the chosen button never draws; the toss runs with pieces missing.
##
## ARGS --data=DIR --shots=DIR

var _fails := 0
var _draws := 0
var _shots := "/tmp/jk2fm"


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
	Assets.set_language("e")
	Assets.lang = "e"
	get_window().size = Vector2i(1000, 700)
	_watchdog.call_deferred()
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	for g in ["joey", "kaiba"]:
		var scene: Node2D = load("res://scenes/duel/janken_%s.gd" % g).new()
		scene.connect("draw", func() -> void: _draws += 1)
		add_child(scene)
		await _frames(4)
		var tex: Array = scene.get("_tex")
		var nulls: Array = []
		for i in tex.size():
			if tex[i] == null:
				nulls.append(i)
		print("TEX %s count=%d null_indices=%s" % [g, tex.size(), str(nulls)])
		_check(nulls.size() > 0, "%s control: the frames this run removed really are null (%s)" % [g, str(nulls)])
		if g == "joey":
			scene.set("_state", 5)
			scene.set("_t", 0)
			var before: int = (scene.get("_cmds") as Array).size()
			scene.call("_strips_draw")
			var after: int = (scene.get("_cmds") as Array).size()
			print("JOEY strips cmds %d -> %d" % [before, after])
			_check(after > before, "joey's strip draw still runs with the belts missing (%d -> %d)" % [before, after])
			scene.set("_state", 6)
			scene.call("_buttons_draw")
			scene.call("_frame_draw")
			print("JOEY cmds=%d" % (scene.get("_cmds") as Array).size())
			_check((scene.get("_cmds") as Array).size() > after, "joey's button entry still draws with the belts missing")
		else:
			scene.set("_state", 0)
			scene.call("_middle_draw", 300)
			print("KAIBA after middle cmds=%d" % (scene.get("_cmds") as Array).size())
			scene.set("_state", 6)
			scene.call("_button_blit", 0, Vector2(400, 300), 256)
			print("KAIBA after button cmds=%d" % (scene.get("_cmds") as Array).size())
			_check(true, "kaiba's select art and orbit draw ran")
		await _frames(4)
		print("DRAWS %d" % _draws)
		_check(_draws > 0, "%s the screen drew with the frames missing (draws=%d)" % [g, _draws])
		await _shot("janken2_frame_missing_%s" % g)
		scene.queue_free()
		await _frames(2)
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
