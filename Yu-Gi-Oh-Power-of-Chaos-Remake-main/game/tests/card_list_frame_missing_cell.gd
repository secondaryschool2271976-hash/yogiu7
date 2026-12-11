extends Node
## Cell: the CARD LIST with its whole list art missing from the pack.
##
## SITES UNDER TEST: scenes/card_list/card_list.gd, the four `_tex[i].get_*` reads the sweep
## flagged as unread: :180 `_size()`, :1454/:1456 `_put()`, :1563 and :1572 the arabic title rect
## and the neon overlay, plus :1647/:1648 `_frame_new()`.
## Every one of them sits behind its own null test (`i < _tex.size() and _tex[i] != null`,
## `_tex.size() > 19 and _tex[19] != null`, `if tex == null: return`). This cell is the measurement
## of that claim: the whole list art is 0 bytes, so if any of those guards were missing the screen
## would throw here.
##
## WHAT THE PLAYER SEES IF IT CRASHES: nothing - that is the point. This screen already treats a
## missing frame as absent; the cell exists to prove the sweep's four candidate lines are guarded.
##
## ARGS --data=DIR --shots=DIR --game=yugi

var _fails := 0
var _draws := 0
var _shots := "/tmp/clfm"
var game_id := "yugi"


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
	if _arg("game") != "":
		game_id = _arg("game")
	_shots = _arg("shots", _shots)
	Assets.set_language("e")
	Assets.lang = "e"
	get_window().size = Vector2i(1000, 700)
	_watchdog.call_deferred()
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata_cl")
	Paths.data_dir = data
	print("PACK data=%s game=%s" % [data, game_id])
	var screen: Node2D = load("res://scenes/card_list/card_list.gd").new(game_id)
	screen.connect("draw", func() -> void: _draws += 1)
	add_child(screen)
	await _frames(10)
	var tex: Array = screen.get("_tex")
	var nulls := 0
	for t in tex:
		if t == null:
			nulls += 1
	print("TEX count=%d nulls=%d" % [tex.size(), nulls])
	_check(nulls > 0, "control: the list art this run removed really is null (%d of %d)" % [nulls, tex.size()])
	var size0: Variant = screen.call("_size", 0)
	print("SIZE0 %s" % str(size0))
	_check(size0 is Vector2i, "_size(0) returns a value with the art missing (%s)" % str(size0))
	await _frames(6)
	print("DRAWS %d" % _draws)
	_check(_draws > 0, "the card list drew with its art missing (draws=%d)" % _draws)
	await _shot("card_list_frame_missing")
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
