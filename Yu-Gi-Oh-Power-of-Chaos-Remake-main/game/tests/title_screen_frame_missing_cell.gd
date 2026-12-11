extends Node
## Cell: the TITLE screen with the duel panel art / the glow frames missing from the pack.
##
## SITES UNDER TEST: scenes/title/title_screen.gd
##   :161  `_ready()`      - `(dm["base"] as Texture2D).get_size()` in the joey header adjustment.
##                           `_drop_row` returns early on a null base (its own guard, :384), then
##                           this line derefs the same value three lines later.
##   :849  `_warp_to()`    - `m["frames"][0].get_height()` after only an `is_empty()` test.
##   :888  `_retail_input()` - `_panel.texture.get_size()` with `_panel.texture == null`, i.e. the
##                           duel menu opened on a pack with no panel art.
## `_read_art` fills `frames` with `Assets.texture(...)` and never filters nulls.
##
## WHAT THE PLAYER SEES IF IT CRASHES:
##   base  (joey) - the title screen never finishes building: the menu panels, the level strip and
##                  the back row are all created after this line, so the player gets the logo art
##                  and no menu at all.
##   glow  - pressing a key on the duel menu throws instead of moving the pointer, so keyboard
##                  navigation stops working; the mouse still works.
##   panel - clicking the duel menu on a pack with no panel art throws, so the click does nothing
##                  and the menu cannot be left by clicking outside it.
##
## ARGS --data=DIR --shots=DIR --arm=base|glow|panel --duelist=yugi|joey

var _fails := 0
var _draws := 0
var _shots := "/tmp/tsfm"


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
	var arm := _arg("arm", "panel")
	var g := _arg("duelist", "yugi")
	print("ARM %s duelist=%s" % [arm, g])
	var title: Node2D = load("res://scenes/title/title_screen.gd").new(g)
	title.connect("draw", func() -> void: _draws += 1)
	add_child(title)
	await _frames(8)
	var menus: Dictionary = title.get("_menus")
	print("MENUS count=%d has_duel=%s" % [menus.size(), str(menus.has("duel"))])
	if arm == "base":
		# The header adjustment runs in _ready; the back row is built right after it, so its
		# existence is the measurement that _ready reached the end.
		var back_row: Node = title.get("_back_row")
		print("READY back_row=%s" % str(back_row != null))
		_check(back_row != null, "the title screen finished building with the duel panel art missing")
		if menus.has("duel"):
			var dm: Dictionary = menus["duel"]
			print("DUEL_MENU base_null=%s rows_top=%s row_h=%s" % [
				str(dm.get("base") == null), str(dm.get("rows_top", "<unset>")), str(dm.get("row_h", "<unset>"))])
			var rh: Variant = title.call("_row_height", dm)
			print("ROW_H %s" % str(rh))
			_check(rh is float and float(rh) >= 0.0, "the rows keep a non-negative height with no panel art (%s)" % str(rh))
	elif arm == "glow":
		title.set("_phase", "menu")
		(title.get("_menu_root") as Node2D).visible = true
		title.call("_open_menu", "duel")
		await _frames(4)
		var m: Dictionary = (title.get("_menus") as Dictionary)["duel"]
		var frames: Array = m.get("frames", [])
		print("GLOW frames=%d first_null=%s" % [frames.size(), str(frames.is_empty() or frames[0] == null)])
		_check(frames.size() > 0 and frames[0] == null, "control: the glow frame really is null in _menus[duel].frames")
		# The player's path: pressing Down on the open menu. _retail_input routes ui_down to
		# _warp_to() at :940, which is where the null frame is dereferenced.
		var key := InputEventAction.new()
		key.action = "ui_down"
		key.pressed = true
		title.call("_retail_input", key)
		await _frames(4)
		print("WARP done")
		_check(_draws > 0, "the title screen still drew (draws=%d)" % _draws)
	elif arm == "panel":
		title.set("_phase", "menu")
		(title.get("_menu_root") as Node2D).visible = true
		title.call("_open_menu", "duel")
		await _frames(4)
		var panel: Node2D = title.get("_panel")
		print("PANEL exists=%s texture_null=%s" % [str(panel != null), str(panel == null or panel.texture == null)])
		_check(panel != null and panel.texture == null, "control: the panel exists and has no texture")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = Vector2(400, 300)
		ev.global_position = ev.position
		# kaiba/joey are not the retail build, so their click arrives through _unhandled_input
		# (:874) and lands on :888.
		title.call("_unhandled_input", ev)
		await _frames(4)
		print("CLICK pending=[%s] menu=[%s]" % [str(title.get("_pending_action")), str(title.get("_menu"))])
		_check(_draws > 0, "the title screen still drew after the click (draws=%d)" % _draws)
	await _shot("title_frame_missing_%s_%s" % [arm, g])
	print("DRAWS %d" % _draws)
	_finish()


func _finish() -> void:
	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
