extends Node
## Cell: the deck editor's sort window with its own frame PRESENT but unloadable.
##
## SITES UNDER TEST: scenes/deck_editor/deck_editor.gd
##   :3008  `pos = Vector2(int(at.x) - bg.get_width() / 2, int(at.y) - bg.get_height() / 2)`
##          after `var bg := _script_tex("filter", 0)` with no null test.
##   :3035  `first.get_size()` after `var first := _script_tex(SORT_BUTTONS[0][1], 0)` in the glide.
## Both are reached by opening the sort window at a POINT (`_open_sort(at)` with at.x >= 0), which is
## what the player gets when the window is opened over a card rather than centred.
##
## THE ARM SHAPE is 0-byte, not deleted: `Assets.exists()` stays true and `_script_tex` returns null,
## which is the shape the row exists for.
##
##   xvfb-run -a -s "-screen 0 1300x900x24" godot --path game \
##     res://tests/deck_sort_frame_missing_cell.tscn -- --data=<pack> --game=yugi --at=1

var _fails := 0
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


func _ready() -> void:
	if _arg("game") != "":
		game_id = _arg("game")
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata_dsort")
	Paths.data_dir = data
	print("PACK data=%s game=%s" % [data, game_id])
	Game.open_deck_editor(game_id)
	await _frames(10)
	var screen: Node = Game._screen
	_check(screen != null and str(screen.get_script().resource_path).ends_with("deck_editor.gd"),
		"screen is the deck editor")
	if screen == null:
		_finish()
		return
	var bg: Texture2D = screen.call("_script_tex", "filter", 0)
	var first: Texture2D = screen.call("_script_tex", screen.call("_script", "kaban_list").resource(0) if false else "filter", 0)
	print("PROBE filter0_null=%s exists=%s" % [str(bg == null), str(Assets.exists("%s/deck_c/filter_small_?/w_filter_small.bmp" % game_id))])
	var expect := _arg("expect", "filter")
	if expect == "filter":
		_check(bg == null, "the sort window frame does not load, so :3008 would deref null")
	else:
		_check(bg != null, "the sort window frame loads; this run arms the button frame at :3035 instead")
		var btn: Texture2D = screen.call("_script_tex", "filters_btn_nam", 0)
		print("PROBE btn_null=%s" % str(btn == null))
		_check(btn == null, "the sort button frame does not load, so :3035 would deref null")
	if _arg("at", "1") == "1":
		screen.call("_open_sort", Vector2(400, 300))
		await _frames(6)
		print("AFTER-OPEN modal_null=%s" % str(screen.get("_modal") == null))
	else:
		screen.call("_open_sort")
		await _frames(6)
		print("AFTER-OPEN centred modal_null=%s" % str(screen.get("_modal") == null))
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
