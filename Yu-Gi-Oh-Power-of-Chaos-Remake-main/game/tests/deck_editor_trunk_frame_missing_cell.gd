extends Node
## Cell: the deck editor with the trunk scroll bar's own art missing from the pack.
##
## SITE UNDER TEST: core/native_scroll_bar.gd:46/:47 (`_init`)
##   `_button = _textures[2].get_height()` and `_knob = ... _textures[0].get_height()` with no null
##   test, while line 45 appends `Assets.texture(...)` unfiltered - and line 45 even appends an
##   explicit null for the arrow_only button slot.
## REACHED FROM: scenes/deck_editor/deck_editor.gd:349-354. The editor tests `_textures[2]` for
## null before reading its width (:353), i.e. the guard exists on the caller but not in the
## constructor that fills the array - so `NativeScrollBar.new(game, "kaban_bar")` throws first and
## the caller's guard never runs.
##
## WHAT THE PLAYER SEES IF IT CRASHES: opening the deck editor on a pack without the trunk bar art
## never builds the bag's scroll bar; the editor comes up with the bag panel but no way to scroll
## it, and the error repeats for every scroll bar the editor builds.
##
## ARGS --data=DIR --game=yugi|kaiba|joey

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


func _watchdog() -> void:
	await get_tree().create_timer(40.0).timeout
	print("CELL RESULT: FAIL (watchdog: the run never finished)")
	get_tree().quit(2)


func _ready() -> void:
	if _arg("game") != "":
		game_id = _arg("game")
	Assets.set_language("e")
	Assets.lang = "e"
	get_window().size = Vector2i(1000, 700)
	_watchdog.call_deferred()
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata_de")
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
	var bar: Variant = screen.get("_trunk_bar")
	print("TRUNK null=%s" % str(bar == null))
	_check(bar != null, "the deck editor built its trunk scroll bar with the bar art missing")
	if bar != null:
		print("TRUNK button=%s knob=%s thickness=%s textures=%d" % [
			str(bar.get("_button")), str(bar.get("_knob")), str(bar.get("_thickness")),
			(bar.get("_textures") as Array).size()])
		_check(int(bar.get("_button")) >= 0, "the bar keeps a non-negative button height (%s)" % str(bar.get("_button")))
		_check(int(bar.get("_knob")) >= 0, "the bar keeps a non-negative knob height (%s)" % str(bar.get("_knob")))
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
