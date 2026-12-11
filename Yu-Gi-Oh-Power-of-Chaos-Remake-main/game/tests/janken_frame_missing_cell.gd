extends Node
## Cell: the janken (coin-toss) screen with frames missing from the pack.
##
## SITE UNDER TEST: scenes/duel/janken_scene.gd
##   :77/:78  `_ready`      - `_tex[25].get_width()/get_height()` for the screen's W and H.
##   :429-432 `_frame_draw` - `_tex[0..2].get_height()`.
##   :520/:524/:528/:531/:534 `_hands_draw` - the hand and win-label heights and widths.
##   :609/:613/:616 `_draw` - the "rot", "region" and "scaled" branches hand `_tex[cmd[1]]`
##            straight to helpers; only the "tex" branch tests it for null.
## `_ready` fills `_tex` with `Assets.texture(...)` and never filters nulls.
##
## WHAT THE PLAYER SEES IF IT CRASHES: the coin-toss screen never comes up (the crash is in
## `_ready`), so the pre-duel janken never starts - the duel entry stalls on a black screen.
##
## ARGS --data=DIR --shots=DIR --game=yugi --frames=N

var _fails := 0
var _draws := 0
var _shots := "/tmp/jkfm"
var game := "yugi"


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
	_watchdog.call_deferred()
	game = _arg("game", game)
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _watchdog() -> void:
	await get_tree().create_timer(30.0).timeout
	print("CELL RESULT: FAIL (watchdog: the run never finished)")
	get_tree().quit(2)


func _run() -> void:
	await _frames(4)
	var scene: Node2D = load("res://scenes/duel/janken_scene.gd").new(game)
	scene.connect("draw", func() -> void: _draws += 1)
	add_child(scene)
	await _frames(4)
	var tex: Array = scene.get("_tex")
	var nulls: Array = []
	for i in tex.size():
		if tex[i] == null:
			nulls.append(i)
	print("TEX %s count=%d null_indices=%s" % [game, tex.size(), str(nulls)])
	_check(tex.size() > 25, "%s control: the layout still yields its frames (%d)" % [game, tex.size()])
	_check(nulls.size() > 0, "%s control: the frames this run removed really are null (%s)" % [game, str(nulls)])
	print("GEOM %s W=%d H=%d scroll_me=%d scroll_cpu=%d" % [
		game, int(scene.get("W")), int(scene.get("H")), int(scene.get("_scroll_me")), int(scene.get("_scroll_cpu"))])
	# Drive the two draw helpers that read heights, the same way the screen's own _draw does.
	scene.call("_frame_draw")
	scene.call("_hands_draw", Rect2i(0, 0, 800, 600))
	await _frames(4)
	print("CMDS %s count=%d draws=%d" % [game, (scene.get("_cmds") as Array).size(), _draws])
	_check(_draws > 0, "%s the screen drew at least once with the frames missing (draws=%d)" % [game, _draws])
	await _shot("janken_frame_missing_%s" % game)
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
