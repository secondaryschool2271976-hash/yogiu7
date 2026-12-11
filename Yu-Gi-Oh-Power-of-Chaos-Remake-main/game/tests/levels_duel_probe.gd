extends Node
## Dev tool: a stage picked on the levels screen reaches the duel, and a win credits that stage
## through the result screen (scenes/duel/duel_result.gd), not through NewLadder.apply_result
## called by hand.
##   godot --path game res://tests/levels_duel_probe.tscn -- --data=<dir with deck files> --storage=... --shots=...

var _shots := "/tmp/levels"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shots = _arg("shots", "/tmp/levels")
	DirAccess.make_dir_recursive_absolute(_shots)
	Assets.set_language("a")
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _click_at(canvas_pos: Vector2) -> void:
	var pos := get_viewport().get_final_transform() * canvas_pos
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


func _duel_node() -> Node:
	for child in get_tree().root.get_children():
		var script: Variant = child.get_script()
		if script != null and str(script.resource_path).ends_with("duel/normal_duel.gd"):
			return child
	return null


func _run() -> void:
	await _frames(4)
	LauncherSettings.set_offline_setup("yugi", "new", "", "")
	var ts: Node = load("res://scenes/title/title_screen.gd").new("yugi")
	get_tree().root.add_child(ts)
	await _frames(10)
	if ts.get("_splash") != null:
		ts.set("_splash", null)
	ts.call("_open_mode_screen")
	await _frames(10)
	var mode: Node = ts.get("_mode_screen")
	await _click_at(mode.call("_levels_rect").get_center())
	await _frames(10)
	var levels: Node = ts.get("_levels_screen")
	await _click_at(levels.call("_chip_rect", 1, 0).get_center())
	print("PICKED %s" % NewLadder.picked("yugi"))
	await _frames(180)
	print("RIVAL %s" % str(Game.rival_deck))
	var duel := _duel_node()
	if duel == null:
		print("DUEL not found")
	else:
		print("DUEL dealt lp=%s hand=%s" % [str(duel.call("_shown_lp")),
				str((duel.get("_duel") != null) if duel.get("_duel") != null else "no engine")])
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/6-duel-from-picked-stage.png" % _shots)
	print("BEFORE cleared=%d" % NewLadder.cleared_count("yugi", 1))
	var res: Node = load("res://scenes/duel/duel_result.gd").new()
	get_tree().root.add_child(res)
	res.call("setup", "yugi", 1, 0, false)
	await _frames(30)
	print("AFTER  cleared=%d stages=%s" % [NewLadder.cleared_count("yugi", 1),
			str(NewLadder.cleared("yugi", 1))])
	var img2 := get_viewport().get_texture().get_image()
	img2.save_png("%s/7-result-screen.png" % _shots)
	print("SHOTS %s/6-duel-from-picked-stage.png %s/7-result-screen.png" % [_shots, _shots])
	get_tree().quit(0)
