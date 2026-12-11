extends Node
## Cell: a pack whose title layout has no duel menu base.
##
## Two defects, one pack shape:
##   (1) title_screen._open_menu() calls _back_row.setup(game, m["base_pos"], m["base"].get_size())
##       with no null guard three lines under a guarded call on the same nullable value. With no base
##       art the setup never runs, the row keeps its default rect Rect2(0,0,242,16) and stays visible,
##       so the only working "back" is the top-left 242x16 corner.
##   (2) Layout.resource(-1) returns items[-1] because GDScript indexes negatives from the end, so a
##       layout missing a name hands back the LAST entry's art instead of failing.
##
## The two are chained: while (2) is present the missing base is replaced by the last entry's art, so
## (1) only shows once (2) is fixed or the last entry's art is missing too. Run it against both pack
## shapes.
##
##   xvfb-run -a godot --path game res://tests/layout_missing_menu_base_cell.tscn -- \
##     --data=/tmp/pdata_nobase --shot=/tmp/lmb_corner.png
##
## Read the red this cell gives without the guards correctly: it is a red about a build no player
## has. As shipped, yugi, kaiba and joey all carry their duel base line, so nothing here fires for
## a player. The red is legitimate only because it proves the guard is load-bearing, not because
## the no-base pack is a broken build someone has to fix.
##
## The clicks are real InputEventMouseButton presses through Input.parse_input_event, so they arrive
## through _input/_unhandled_input/_retail_input the way a click from the OS does. Nothing here calls
## _back() or _retail_input() directly.

var _fails := 0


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


func _click(at: Vector2) -> void:
	# --touch=1 sends the press a phone sends (InputEventScreenTouch, which the mobile pointer turns
	# into the platform_touch mouse event); otherwise a plain mouse press. The title screen's
	# outside-the-panel return only fires for the platform_touch event (core/touch_input.gd:3), so the
	# touch arm is the player's path and the mouse arm is the desktop one.
	if _arg("touch", "0") == "1":
		for pressed in [true, false]:
			var tev := InputEventScreenTouch.new()
			tev.index = 0
			tev.position = at
			tev.pressed = pressed
			Input.parse_input_event(tev)
			await _frames(3)
		await _frames(24)
		return
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	await _frames(3)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(24)


func _open_duel() -> Node:
	var title: Node = load("res://scenes/title/title_screen.gd").new("yugi", "duel")
	add_child(title)
	await _frames(8)
	title.set("_phase", "menu")
	(title.get("_menu_root") as Node2D).visible = true
	title.call("_open_menu", "duel")
	await _frames(6)
	return title


func _ready() -> void:
	Assets.set_language("e")
	Assets.lang = "e"
	get_window().size = Vector2i(800, 600)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var data := _arg("data", "/tmp/pdata_nobase")
	var shot := _arg("shot", "")
	Paths.data_dir = data
	print("PACK data=%s" % data)

	# (2) read the layout the screen itself reads, and ask it for a name it does not have
	var txt := FileAccess.get_file_as_string(data.path_join("yugi/title/title.layout.json"))
	var lay := Layout.from_json(txt, "yugi/title/title.layout.json")
	var miss := lay.index_of("menu_?_duel.bmp")
	var last := str(lay.items[lay.items.size() - 1]["resource"]) if lay.items.size() > 0 else "<none>"
	print("LAYOUT entries=%d index_of_missing=%d resource_missing=[%s] last_entry=[%s] position_missing=%s"
			% [lay.items.size(), miss, lay.resource(miss), last, str(lay.position(miss))])
	_check(miss == -1, "the pack has no 'menu_?_duel.bmp' line")
	_check(lay.resource(miss) == "", "Layout.resource(-1) is empty, not the last entry (%s)" % last)

	# where the row belongs: under the panel the pack's own art would give
	var ref := Assets.texture("yugi/title/menu_?_duel.bmp")
	var expected := Vector2(400.0, 500.0)
	var shipped := Layout.from_json(FileAccess.get_file_as_string("/tmp/pdata2/yugi/title/title.layout.json"),
			"/tmp/pdata2/yugi/title/title.layout.json")
	var shipped_i := shipped.index_of("menu_?_duel.bmp")
	var shipped_pos := Vector2(shipped.position(shipped_i))
	if ref != null and shipped_i >= 0:
		expected = Vector2(shipped_pos.x + ref.get_size().x * 0.5, shipped_pos.y + ref.get_size().y + 12.0)
	print("EXPECTED row_at=%s ref_art=%s shipped_base=%s last_entry_resolves_to=[%s] base_name_resolves_to=[%s]"
			% [str(expected), "yes" if ref != null else "no", str(shipped_pos),
			Assets.resolve("yugi/title/" + last), Assets.resolve("yugi/title/menu_?_duel.bmp")])

	# instance 1: the corner the default rect covers, then the row's real place
	var t1: Node = await _open_duel()
	var back1: Node2D = t1.get("_back_row")
	var rect1: Rect2 = back1.call("rect")
	var base1: Texture2D = (t1.get("_menus")["duel"] as Dictionary)["base"]
	print("OPEN base_null=%s base_art=[%s] back_visible=%s back_rect=%s"
			% [str(base1 == null), str(base1.resource_path if base1 != null else ""), str(back1.visible), str(rect1)])
	var strip1: Node2D = t1.get("_level_strip")
	var strip1_vis: bool = strip1 != null and strip1.visible
	print("STRIP visible=%s base_null=%s" % [str(strip1_vis), str(base1 == null)])
	_check(strip1_vis == (base1 != null), "the level strip is drawn only when the pack has the menu base art")
	if shot != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
	print("STATE phase=%s overlay_open=%s menu=%s mouse=%s"
			% [str(t1.get("_phase")), str(t1.call("_offline_overlay_open")), str(t1.get("_menu")), str(t1.get("_mouse"))])
	t1.set("_pending_action", "")
	await _click(Vector2(100, 8))
	print("STATE-AFTER-CLICK phase=%s mouse=%s"
			% [str(t1.get("_phase")), str(t1.get("_mouse"))])
	var corner_back: bool = str(t1.get("_pending_action")) == "main" or str(t1.get("_menu")) == "main"
	print("CLICK corner=%s pending=[%s] menu=[%s] went_back=%s"
			% [str(Vector2(100, 8)), str(t1.get("_pending_action")), str(t1.get("_menu")), str(corner_back)])
	t1.queue_free()
	await _frames(3)
	print("STEP freed instance 1")
	var t2: Node = await _open_duel()
	var back2: Node2D = t2.get("_back_row")
	var vis2: bool = back2.visible
	var rect2: Rect2 = back2.call("rect")
	var base2: Texture2D = (t2.get("_menus")["duel"] as Dictionary)["base"]
	print("OPEN2 base_null=%s back_visible=%s back_rect=%s" % [str(base2 == null), str(vis2), str(rect2)])
	t2.set("_pending_action", "")
	await _click(expected)
	var row_back: bool = str(t2.get("_pending_action")) == "main" or str(t2.get("_menu")) == "main"
	print("CLICK at_row=%s pending=[%s] menu=[%s] went_back=%s"
			% [str(expected), str(t2.get("_pending_action")), str(t2.get("_menu")), str(row_back)])
	print("VERDICT base_null=%s row_visible=%s row_rect=%s returns_at_corner=%s returns_at_row=%s"
			% [str(base2 == null), str(vis2), str(rect2), str(corner_back), str(row_back)])

	# the way back a player still has: right click (Esc sends the same ui_cancel action)
	for pressed in [true, false]:
		var rv := InputEventMouseButton.new()
		rv.button_index = MOUSE_BUTTON_RIGHT
		rv.pressed = pressed
		rv.position = Vector2(400, 300)
		rv.global_position = rv.position
		Input.parse_input_event(rv)
		await _frames(3)
	await _frames(24)
	var right_back: bool = str(t2.get("_menu")) == "main" or str(t2.get("_pending_action")) == "main"
	print("CLICK right_button pending=[%s] menu=[%s] went_back=%s"
			% [str(t2.get("_pending_action")), str(t2.get("_menu")), str(right_back)])

	_check(not corner_back, "with no base art the top-left corner does not return (row hidden)")
	_check(not vis2, "with no base art the back row is not shown at a default rect")
	_check(not row_back, "with no base art nothing at the panel's place returns by itself")
	_check(right_back, "with no base art the right click still returns to the main menu")

	print("CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)
