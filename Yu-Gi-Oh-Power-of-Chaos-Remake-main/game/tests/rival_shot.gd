extends Node
## Dev tool: photograph the offline setup overlay's RIVAL deck list, which has no route from a
## scripted walk of the title screen. Real mouse clicks only (motion + button).
##   godot --path game res://tests/rival_shot.tscn -- --data=... --storage=... --shots=/abs/dir
## For joey with diff=auto and diff=nl8: shot of the overlay, then of the rival list, then the
## list scrolled to its end. Prints every row label so the grouping is readable in the log too.

var _shots := "/tmp/rival"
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
	_shots = _arg("shots", "/tmp/rival")
	var lang := _arg("lang", "")
	if lang != "":
		Assets.set_language(lang)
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


func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos


func _center_of(ctrl: Control) -> Vector2:
	var r := ctrl.get_global_rect()
	return r.position + r.size * 0.5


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
	await _frames(8)


func _rows() -> Array:
	var out: Array = []
	var list: Node = _modal.get("_picker_list")
	if list == null:
		return out
	for child in list.get_children():
		if child is Button:
			out.append(child.text)
		elif child is Label:
			out.append("## " + child.text)
	return out


func _run() -> void:
	await _frames(4)
	var tag := _arg("tag", "state")
	var game := _arg("game", "joey")
	for diff: String in ["auto", "nl8"]:
		_modal = load("res://scenes/title/offline_setup_modal.gd").new()
		_modal.call("setup", game)
		get_tree().root.add_child(_modal)
		await _frames(4)
		LauncherSettings.set_offline_setup(game, diff, "", "")
		_modal.call("open_for_game", game)
		await _frames(10)
		_shot("%s-setup-%s" % [tag, diff])
		var btn: Control = _modal.get("_rival_btn")
		if btn == null:
			_fails += 1
			print("FAIL no rival button")
			break
		await _click_at(_center_of(btn))
		await _frames(8)
		print("RIVAL %s diff=%s open=%s rows=%s" % [tag, diff, str(_modal.get("_picker_open")), str(_rows())])
		_shot("%s-rival-%s" % [tag, diff])
		var scroll: ScrollContainer = _modal.get("_picker_list").get_parent()
		scroll.scroll_vertical = 10000
		await _frames(6)
		_shot("%s-rival-%s-end" % [tag, diff])
		_modal.call("close_modal")
		_modal.queue_free()
		_modal = null
		await _frames(4)
	LauncherSettings.set_offline_setup(game, "auto", "", "")
	print("RIVAL_SHOT done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
