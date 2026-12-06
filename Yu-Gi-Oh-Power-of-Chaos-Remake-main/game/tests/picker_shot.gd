extends Node
## Dev tool (tests/ is excluded from builds): photograph the offline setup picker, which has no
## route from a scripted walk of the title screen. It instantiates the real overlay, then drives
## it with real mouse events (motion + button + wheel), never by emitting pressed().
##   godot --path game res://tests/picker_shot.tscn -- --data=... --storage=... --shots=/abs/dir
## For each duelist: shot of the open overlay, click the difficulty selector, shot of the picker,
## wheel down to the end of the list, shot again, then click the last row and log what it picked.

var _shots := "/tmp/picker"
var _modal: Node = null
var _fails := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shots = _arg("shots", "/tmp/picker")
	DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shots, name]
	img.save_png(path)
	print("SHOT ", path)


func _center_of(ctrl: Control) -> Vector2:
	var r := ctrl.get_global_rect()
	return r.position + r.size * 0.5


func _to_window(pos: Vector2) -> Vector2:
	# The project stretches an 800x600 canvas to the window: synthetic events are in window pixels.
	return get_viewport().get_final_transform() * pos


func _click_at(canvas_pos: Vector2) -> void:
	var pos := _to_window(canvas_pos)
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	Input.parse_input_event(mm)
	await _frames(2)
	var b := InputEventMouseButton.new()
	b.position = pos
	b.global_position = pos
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	Input.parse_input_event(b)
	await _frames(2)
	var up: InputEventMouseButton = b.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(6)


func _wheel_at(canvas_pos: Vector2, down: bool, notches := 3) -> void:
	var pos := _to_window(canvas_pos)
	for i in notches:
		var w := InputEventMouseButton.new()
		w.position = pos
		w.global_position = pos
		w.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
		w.pressed = true
		Input.parse_input_event(w)
		await _frames(3)
		var wu: InputEventMouseButton = w.duplicate()
		wu.pressed = false
		Input.parse_input_event(wu)
		await _frames(3)


func _rows() -> Array:
	var out: Array = []
	var list: Node = _modal.get("_picker_list")
	if list == null:
		return out
	for child in list.get_children():
		if child is Button:
			out.append(child)
	return out


func _run() -> void:
	await _frames(4)
	for game: String in ["yugi", "kaiba", "joey"]:
		_modal = load("res://scenes/title/offline_setup_modal.gd").new()
		_modal.call("setup", game)
		get_tree().root.add_child(_modal)
		await _frames(4)
		_modal.call("open_for_game", game)
		await _frames(10)
		print("OPEN %s is_open=%s" % [game, str(_modal.call("is_open"))])
		_shot("setup-%s" % game)
		var btn: Control = _modal.get("_diff_btn")
		print("GEO %s viewport=%s window=%s xform=%s btn_rect=%s"
				% [game, str(get_viewport().get_visible_rect().size), str(get_window().size),
				   str(get_viewport().get_final_transform()), str(btn.get_global_rect())])
		if btn == null:
			_fails += 1
			print("FAIL %s has no difficulty button" % game)
			continue
		await _click_at(_center_of(btn))
		await _frames(8)
		var open: bool = bool(_modal.get("_picker_open"))
		print("PICKER %s open=%s" % [game, str(open)])
		if not open:
			_fails += 1
			print("FAIL %s picker did not open on a real click" % game)
			_modal.queue_free()
			_modal = null
			continue
		var labels: Array[String] = []
		for row: Button in _rows():
			labels.append(row.text)
		print("ROWS %s count=%d labels=%s" % [game, labels.size(), " | ".join(labels)])
		_shot("picker-%s-top" % game)
		var panel: Control = _modal.get("_picker_panel")
		await _wheel_at(_center_of(panel), true, 6)
		await _frames(6)
		var scroll2: ScrollContainer = _modal.get("_picker_list").get_parent()
		print("SCROLL %s wheel_top=%d" % [game, int(scroll2.scroll_vertical)])
		scroll2.scroll_vertical = 10000
		await _frames(6)
		_shot("picker-%s-bottom" % game)
		scroll2.scroll_vertical = 0
		await _frames(4)
		var rows := _rows()
		if rows.size() >= 13:
			# A row inside the scroll viewport is clickable; the list is taller than the panel.
			var scroll: Control = _modal.get("_picker_list").get_parent()
			var target: Button = null
			for attempt in 4:
				for row: Button in rows:
					if str(row.text).ends_with("-New") and scroll.get_global_rect().has_point(_center_of(row)):
						target = row
						break
				if target != null:
					break
				print("SCROLL %s attempt %d" % [game, attempt])
				await _wheel_at(_center_of(scroll), true, 4)
				await _frames(4)
			if target == null:
				_fails += 1
				print("FAIL %s no new-ladder row inside the scroll viewport" % game)
				_modal.queue_free()
				_modal = null
				continue
			var picked := target.text
			await _click_at(_center_of(target))
			await _frames(8)
			var shown: String = str((_modal.get("_diff_btn") as Button).text)
			print("PICKED %s row=%s -> selector now shows \"%s\" picker_open=%s"
					% [game, picked, shown, str(_modal.get("_picker_open"))])
			_shot("after-pick-%s" % game)
			if not shown.contains("New") or bool(_modal.get("_picker_open")):
				_fails += 1
				print("FAIL %s the click did not select the new-ladder row" % game)
		else:
			_fails += 1
			print("FAIL %s picker rows=%d want at least 13" % [game, rows.size()])
		_modal.call("close_modal")
		_modal.queue_free()
		_modal = null
		await _frames(4)
	LauncherSettings.set_offline_setup("yugi", "auto", "", "")
	LauncherSettings.set_offline_setup("kaiba", "auto", "", "")
	LauncherSettings.set_offline_setup("joey", "auto", "", "")
	print("PICKER_SHOT done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
