extends Node
## Cell: the kaiba option dialog with its glow frame PRESENT but unloadable.
##
## SITE UNDER TEST: scenes/duel/duel_dialog_window.gd `_draw_kaiba_option()` -
##   :836  `if glow and ((counter / 32) & 2) == 0:`      tests glow for the first block
##   :845  `var x: float = center.x + side * (int(glow.get_width() / 2) + ...`
##          inside `if planet:` with NO glow test - three lines under a block that has one.
## Reached from `_draw()` at :747 only when `game == "kaiba" and state != 0`, so the arm needs a
## kaiba dialog with an option HOVERED (state 1), not merely present.
##
## The window is the real class on a real kaiba duel, constructed here the way normal_duel.gd:1041
## constructs it. THE PLAYER PATH INTO A KAIBA OPTION PROMPT IS NOT MEASURED: that is a duel
## scenario, not this cell. The guard is measured.
##
##   xvfb-run -a -s "-screen 0 1300x900x24" godot --path game \
##     res://tests/ddw_option_frame_missing_cell.tscn -- --data=<pack> --frames=60

var _fails := 0
var _draws := 0
var frames := 60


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
	if _arg("frames") != "":
		frames = int(_arg("frames"))
	get_window().size = Vector2i(1000, 700)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata_ddw")
	Paths.data_dir = data
	print("PACK data=%s" % data)
	print("PROBE 3taku_on_null=%s planet_null=%s" % [
		str(Assets.texture("kaiba/duel/dialog/3taku_on.png") == null),
		str(Assets.texture("kaiba/duel/dialog/planet.png") == null)])
	Game.open_card_effect_test({"game": "kaiba"})
	await _frames(10)
	var screen: Node = Game._screen
	_check(screen != null, "a duel screen is up")
	if screen == null:
		_finish()
		return
	var duel: Object = screen.get("_duel")
	_check(duel != null, "the screen carries a real duel")
	if duel == null:
		_finish()
		return
	duel.set("dialog_open", {"type": 2, "buttons": 2})
	var window: Node2D = load("res://scenes/duel/duel_dialog_window.gd").new()
	window.setup(screen, duel, "kaiba", "Activar efecto?\nYES\nNO")
	screen.add_child(window)
	await _frames(4)
	var items: Array = window.get("_items")
	print("ITEMS n=%d kinds=%s" % [items.size(), str(items.map(func(i): return String(i["kind"])))])
	_check(items.size() == 2, "two option items were built")
	window.set("_hover", 0)
	window.connect("draw", func() -> void: _draws += 1)
	for i in frames:
		window.queue_redraw()
		await get_tree().process_frame
	print("MEASURE draws=%d hover=%s" % [_draws, str(window.get("_hover"))])
	_check(_draws > 0, "the dialog redrew during the window")
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
