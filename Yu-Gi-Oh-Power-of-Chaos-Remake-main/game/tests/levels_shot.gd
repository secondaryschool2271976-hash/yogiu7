extends Node
## Dev tool (tests/ is excluded from builds): photograph the levels screen in the real client, and
## measure the rules it draws: what is open, what a cleared level keeps, what a tap picks.
##   godot --path game res://tests/levels_shot.tscn -- --data=... --storage=... --shots=/abs/dir

var _shots := "/tmp/levels"
var _ts: Node = null


var _char := "yugi"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shots = _arg("shots", "/tmp/levels")
	_char = _arg("char", "yugi")
	Assets.set_language(_arg("lang", "a"))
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


func _center_of(r: Rect2) -> Vector2:
	return r.position + r.size * 0.5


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


func _open_levels() -> Node:
	var mode: Node = _ts.get("_mode_screen")
	var rect: Rect2 = mode.call("_levels_rect")
	await _click_at(_center_of(rect))
	return _ts.get("_levels_screen")


func _state_line(tag: String, game: String) -> void:
	var line := ""
	for level in range(1, NewLadder.MAX_LEVEL + 1):
		line += "L%d=%d/%d%s " % [level, NewLadder.cleared_count(game, level),
				NewLadder.group_count(level), "" if NewLadder.is_level_open(game, level) else "x"]
	print("STATE %s level=%d %s" % [tag, NewLadder.current(game), line])


func _run() -> void:
	await _frames(4)
	print("CANVAS ", str(get_viewport().get_visible_rect().size))
	LauncherSettings.set_offline_setup(_char, "new", "", "")
	_ts = load("res://scenes/title/title_screen.gd").new(_char)
	get_tree().root.add_child(_ts)
	await _frames(10)
	if _ts.get("_splash") != null:
		_ts.set("_splash", null)
	_ts.call("_open_mode_screen")
	await _frames(12)
	_shot("1-duel-mode-with-levels-band")

	var levels: Node
	if _arg("direct", "") == "1":
		# Joey's title flow goes through his own name entry first; the screen itself is the same node,
		# so open it directly to shoot his grid.
		var ms: Node = _ts.get("_mode_screen")
		if ms != null:
			ms.visible = false
		levels = load("res://scenes/title/levels_screen.gd").new()
		levels.game = _char
		get_tree().root.add_child(levels)
		await _frames(12)
	else:
		levels = await _open_levels()
	await _frames(12)
	_shot("2-levels-nothing-cleared")
	_state_line("fresh", _char)

	# two wins at level 1: stage 3 open, stage 4 still locked
	var g1: Array = NewLadder.groups_for(_char, 1)
	for i in 2:
		NewLadder.apply_result(_char, 1, str(g1[i]["path"]))
	levels.call("queue_redraw")
	await _frames(6)
	_state_line("mid", _char)
	print("OPEN stage3=%s stage4=%s" % [str(NewLadder.is_stage_open(_char, 1, 2)),
			str(NewLadder.is_stage_open(_char, 1, 3))])
	_shot("3-levels-mid-progress")

	# clear level 1: it must stay fully open while level 2 becomes current
	for i in [2, 3]:
		NewLadder.apply_result(_char, 1, str(g1[i]["path"]))
	levels.call("queue_redraw")
	await _frames(6)
	_state_line("cleared", _char)
	print("REPLAY open_on_cleared=%s pick_old=%s" % [str(NewLadder.is_stage_open("yugi", 1, 3)),
			str(NewLadder.pick(_char, 1, 3))])
	print("LOCKED pick_level5=%s pick_level2_stage4=%s" % [str(NewLadder.pick(_char, 5, 0)),
			str(NewLadder.pick(_char, 2, 3))])
	_shot("4-levels-cleared-level-replayable")

	# the tap itself: a chip on the cleared level arms that deck for the next duel
	var chip: Rect2 = levels.call("_chip_rect", 1, 2)
	await _click_at(_center_of(chip))
	await _frames(4)
	print("TAP picked=%s next_group=%s rival=%s" % [NewLadder.picked(_char),
			str(NewLadder.next_group(_char).get("path", "")), str(Game.rival_deck)])
	_shot("5-levels-after-tap")
	print("LEVELS_SHOT done")
	get_tree().quit(0)
