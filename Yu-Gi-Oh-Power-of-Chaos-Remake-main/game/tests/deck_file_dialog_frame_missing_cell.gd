extends Node
## Cell: the deck import/export dialog with its selection marker missing from the pack.
##
## SITE UNDER TEST: scenes/deck_editor/deck_file_dialog.gd `_draw`
##   :122  `var half := marker.get_width() / 2.0`
##   :124  `marker.get_height()` in the left half's rect
##   :125  `marker.get_height()` in the right half's rect
## `marker` is `_select_on`/`_select_off`, both handed in by `for_replay` as `Assets.texture(...)`
## with no null test, so a pack missing `export/select_1.bmp` or `select_2.bmp` crashes the row
## that is currently selected.
##
## WHAT THE PLAYER SEES IF IT CRASHES: the import/export dialog opens but never draws its file
## list - the rows and the selected-row cursor are missing and the engine error repeats, so the
## dialog looks empty and the buttons sit on nothing.
##
## ARGS --data=DIR --shots=DIR --game=yugi

var _fails := 0
var _draws := 0
var _shots := "/tmp/dfd"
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
	_watchdog.call_deferred()
	_run.call_deferred()


func _watchdog() -> void:
	await get_tree().create_timer(30.0).timeout
	print("CELL RESULT: FAIL (watchdog: the run never finished)")
	get_tree().quit(2)


func _run() -> void:
	await _frames(4)
	var files := PackedStringArray(["a.ydc", "b.ydc", "c.ydc"])
	var dlg: Node = load("res://scenes/deck_editor/deck_file_dialog.gd").for_replay(game, 3, files)
	_check(dlg != null, "control: the dialog is built by the product's own for_replay")
	if dlg == null:
		_finish()
		return
	dlg.set("_row", 0)   # the row the marker is drawn on
	add_child(dlg)
	dlg.connect("draw", func() -> void: _draws += 1)
	await _frames(6)
	var on: Variant = dlg.get("_select_on")
	var off: Variant = dlg.get("_select_off")
	print("MARKERS %s select_on_null=%s select_off_null=%s row=%d files=%d" % [
		game, str(on == null), str(off == null), int(dlg.get("_row")), (dlg.get("_files") as PackedStringArray).size()])
	_check(on == null and off == null, "%s control: both selection markers are missing from this pack" % game)
	_check(_draws > 0, "%s the dialog drew at least once with the marker missing (draws=%d)" % [game, _draws])
	await _shot("deck_file_dialog_frame_missing_%s" % game)
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
