extends Node
## Dev tool: the duel-mode screen has to take input the way the phone sends it. Drives it with
## InputEventScreenTouch (the Android pump turns those into synthetic mouse events) and checks where
## each of the four rows leads.
##   godot --path game res://tests/duel_mode_accept.tscn -- --data=/tmp/data --storage=/tmp/poc \
##       --game=yugi --route=single --out=/tmp/dm/acc --size=800x600

var _out := "/tmp/dm/acc"
var _game := "yugi"
var _route := "single"
var _size := Vector2i(800, 600)
var _chosen: Array[String] = []
var _saved: Array[String] = []

const ROWS := {"difficulty": -1, "single": 0, "tournament": 1, "replay": 2, "tutorial": 3, "back": 4}


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_out = _arg("out", _out)
	_game = _arg("game", _game)
	_route = _arg("route", _route)
	var size_arg := _arg("size", "")
	if size_arg != "":
		var parts := size_arg.split("x")
		_size = Vector2i(int(parts[0]), int(parts[1]))
	Assets.lang = "a"
	# The state his screenshot shows: the new progression, so the line reads level 1 with 0 of its
	# groups beaten. Nothing else on the screen reads the counter.
	LauncherSettings.offline_difficulty[_game] = "new"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	var title: Node = load("res://scenes/title/title_screen.gd").new(_game, "duel")
	add_child(title)
	Game._screen = title
	await get_tree().create_timer(1.4).timeout
	title.set("_phase", "menu")
	title.call("_open_menu", "main")
	await get_tree().create_timer(0.3).timeout
	title.call("_open_mode_screen")
	await get_tree().create_timer(0.4).timeout
	var screen: Node = title.get("_mode_screen")
	if screen == null:
		print("ACC !! no mode screen")
		get_tree().quit(1)
		return
	screen.connect("chosen", func(a: String) -> void: _chosen.append(a))
	var index: int = ROWS[_route]
	print("ACC game=%s route=%s level_line=%s rows=%d" % [
		_game, _route, str(screen.call("level_line")), int(screen.call("_row_rect", 0).size.y)])
	print("ACC sel_at_open=%d" % int(screen.get("_sel")))
	await _shot("open")
	# A finger moving over the row: the highlight has to follow it, not stay where it was. This is
	# the same synthetic motion the touch pump sends when the finger slides.
	var row_count: int = (screen.get("_rows") as Array).size()
	var rect: Rect2 = screen.call("_band_rect") if index < 0 else (screen.call("_row_rect", index) if index < row_count else screen.call("_back_rect"))
	await _motion(_win(rect.get_center()))
	for i in 6:
		await get_tree().process_frame
	print("ACC after_drag sel=%d want=%d" % [int(screen.get("_sel")), index])
	await _shot("hover")
	var moved := index < 0 or int(screen.get("_sel")) == index
	# The tap itself.
	await _tap(_win(rect.get_center()))
	for i in 8:
		await get_tree().process_frame
	print("ACC chosen=%s" % str(_chosen))
	var ok := moved
	if _route == "difficulty":
		# The row opens the picker; it owns the input now. Tap entry 3 (hard) and the tier has to take.
		var pick_i := 3
		var want_tier := "hard"
		var prect: Rect2 = screen.call("_pick_rect", pick_i)
		await _tap(_win(prect.get_center()))
		for i in 8:
			await get_tree().process_frame
		var got := str(LauncherSettings.get_offline_tier(_game))
		print("ACC picker open_after=%s tier=%s want=%s chosen=%s" % [str(screen.get("_picking")), got, want_tier, str(_chosen)])
		ok = ok and got == want_tier and not bool(screen.get("_picking")) and _chosen.is_empty()
		await _shot("picker")
	elif _route == "back" or _route == "options":
		var want_menu := "main" if _route == "back" else "duel"
		var menu := str(title.get("_menu"))
		var modal: Variant = title.get("_modal")
		var root_visible := bool((title.get("_menu_root") as Node2D).visible)
		print("ACC landed menu=%s want=%s modal=%s root_visible=%s" % [
			menu, want_menu, str(modal), str(root_visible)])
		ok = ok and _chosen == [_route] and menu == want_menu and modal == null and root_visible
		await _shot("landed")
	elif _route == "replay" or _route == "tutorial":
		# These two open the replay list and the tutorial, which are their own screens; the contract
		# here is only that the row emitted the action it owns.
		print("ACC landed action=%s" % str(_chosen))
		ok = ok and _chosen == [_route]
		await _shot("landed")
	else:
		var entered: Node = null
		for i in 240:
			await get_tree().process_frame
			for n in get_tree().root.get_children():
				if n == self or n == title:
					continue
				var scr: Variant = n.get_script()
				if scr is GDScript and str(scr.resource_path).contains("bust_up"):
					entered = n
					break
			if entered != null:
				break
		var want_mode := 1 if _route == "tournament" else 0
		print("ACC landed scene=%s duel_mode=%d want=%d current_game=%s" % [
			str(entered), int(Game.duel_mode), want_mode, str(Game.current_game)])
		ok = ok and _chosen == [_route] and entered != null and int(Game.duel_mode) == want_mode and str(Game.current_game) == _game
		await _shot("duel")
	print("ACC %s %s" % ["PASS" if ok else "FAIL", _route])
	get_tree().quit(0 if ok else 1)


## Un toque llega en pixeles de ventana; el juego lo pasa al espacio de 800x600 con el
## stretch_transform. El arnes tiene que mandar la misma clase de punto.
func _win(point: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * point


func _tap(pos: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = pos
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	await get_tree().process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = pos
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _motion(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	motion.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(motion)
	await get_tree().process_frame


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s_%s_%s.png" % [_out, _game, "%dx%d" % [_size.x, _size.y], tag]
	img.save_png(path)
	_saved.append(path)
	print("ACC saved ", path)
