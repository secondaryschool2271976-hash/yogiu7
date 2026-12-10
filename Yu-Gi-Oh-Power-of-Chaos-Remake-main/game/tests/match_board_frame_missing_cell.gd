extends Node
## Cell: the post-duel match board with a frame missing from the pack.
##
## SITE UNDER TEST: scenes/duel/match_board.gd
##   :117  `_draw()`  - `var board := _tex[0]` then `board.get_size()`; the only guard is
##                       `_tex.is_empty()`, not a null element.
##   :137  `_draw()`  - `var label := _tex[outcome + 4 + _extra()]` then `label.get_size()`.
##   :167  `_mark()`  - `var tex := _tex[index]` then `tex.get_size()`.
## `_ready` fills `_tex` with `Assets.texture(...)` and never filters nulls, so a pack missing any
## of `match_bord_*`, `pwin_m_*`, `cwin_m_*`, `lose_m_*`, `draw_m_*`, `match_WIN/LOSE/DRAW_*`
## puts nulls in that array.
##
## WHAT THE PLAYER SEES IF IT CRASHES: after a duel in a match the board never comes up - the
## result screen carries on with no board, no marks for the duels played and no WIN/LOSE/DRAW
## label, and the engine error repeats every frame.
##
## ARGS --data=DIR --shots=DIR --game=yugi --frames=N

var _fails := 0
var _draws := 0
var _shots := "/tmp/mbfm"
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
	game = _arg("game", game)
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var board: Node2D = load("res://scenes/duel/match_board.gd").new()
	board.connect("draw", func() -> void: _draws += 1)
	board.call("setup", game, [1, 1, 0], 2, 1)
	add_child(board)
	await _frames(3)
	var tex: Array = board.get("_tex")
	var nulls: Array = []
	for i in tex.size():
		if tex[i] == null:
			nulls.append(i)
	print("TEX %s count=%d null_indices=%s" % [game, tex.size(), str(nulls)])
	_check(tex.size() >= 8, "%s control: the layout still yields its frames (%d)" % [game, tex.size()])
	if _arg("expect", "missing") == "intact":
		_check(nulls.is_empty(), "%s control: this run uses the intact pack, so no frame is null (%s)" % [game, str(nulls)])
	else:
		_check(nulls.size() > 0, "%s control: the frames this run removed really are null (%s)" % [game, str(nulls)])
	# Drive the board's own state machine to the state that draws the label (2), the same way the
	# result screen's clock does: step() per tick.
	var guard := 0
	while int(board.get("_state")) < 2 and guard < 400:
		board.call("step")
		guard += 1
	for i in 4:
		board.call("step")
	await _frames(4)
	var st := int(board.get("_state"))
	var p := int(board.call("_progress"))
	print("STATE %s state=%d c=%d p=%d draws=%d active=%s" % [
		game, st, int(board.get("_c")), p, _draws, str(board.get("active"))])
	_check(st == 2, "%s the board reached the state that draws the label (state=%d)" % [game, st])
	_check(p > 0, "%s the label's progress is running (p=%d)" % [game, p])
	_check(_draws > 0, "%s the board drew at least once with the frame missing (draws=%d)" % [game, _draws])
	await _shot("match_board_frame_missing_%s" % game)
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
