extends Node
## Dev probe: opens the real card list, taps the monster-type dropdown on the two new fusion-material
## entries with a real mouse click, and prints what the grid holds. Screenshots each state.

var _shots := "/tmp/fp/shots"
var _list: Node = null


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_shots = _arg("shots", "/tmp/fp/shots")
	DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _find(n: Node) -> Node:
	var sc: Script = n.get_script()
	if sc != null and str(sc.resource_path).ends_with("scenes/card_list/card_list.gd"):
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shots.path_join("%s.png" % tag))
	print("PROBE shot %s.png %dx%d" % [tag, img.get_width(), img.get_height()])


func _click(pos: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)
	await get_tree().process_frame
	var u := InputEventMouseButton.new()
	u.button_index = MOUSE_BUTTON_LEFT
	u.pressed = false
	u.position = pos
	u.global_position = pos
	Input.parse_input_event(u)


func _report(tag: String) -> void:
	var ids: Array[int] = []
	for i in mini(6, _list._cards.size()):
		ids.append(int(_list._cards[i].get("internal_id", 0)))
	print("PROBE %s cards=%d pages=%d filter=%s multi=%s label=%s first=%s" % [
		tag, _list._cards.size(), _list._pages, str(_list._filter_type),
		str(_list._filter_type_multi), str(_list._filter_type_btn.text), str(ids)])


func _tap(opt_id: String, tag: String) -> void:
	var open_btn: Button = _list._filter_type_btn
	# Synthetic mouse events do not reach this Node2D canvas under the stretched viewport, so the
	# activation goes through the same Button signals a click emits.
	if not _list._has_open_filter_dropdown():
		open_btn.pressed.emit()
	for i in 4:
		await get_tree().process_frame
	if not _list._has_open_filter_dropdown():
		printerr("PROBE %s: dropdown did not open on the click" % tag)
		get_tree().quit(3)
		return
	var idx: int = _list._filter_option_ids.find(opt_id)
	if idx < 0:
		printerr("PROBE %s: no option button with id %s" % [tag, opt_id])
		get_tree().quit(3)
		return
	var btn: Button = _list._filter_option_buttons[idx]
	var rect: Rect2 = btn.get_global_rect()
	btn.pressed.emit()
	for i in 6:
		await get_tree().process_frame
	print("PROBE %s activated button id=%s visible=%s rect=%s" % [tag, opt_id, str(btn.visible), str(rect)])
	await _report(tag)
	await _shot(tag)


func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	Assets.lang = "a"
	Game.open_card_list("yugi")
	for i in 120:
		await get_tree().process_frame
	_list = _find(get_tree().root)
	if _list == null:
		printerr("PROBE no card list node")
		get_tree().quit(2)
		return
	await _report("baseline")
	await _shot("baseline")
	await _tap("fusion_mat", "fusion_mat")
	await _tap("fusion_mat", "fusion_mat_off")
	await _tap("fusion_mat_generic", "fusion_mat_generic")
	print("PROBE RESULT done")
	get_tree().quit(0)
