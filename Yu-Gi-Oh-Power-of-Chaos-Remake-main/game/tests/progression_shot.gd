extends Node
## Dev tool (tests/ is excluded from builds): photograph the two-progression setup screen and the
## level strip, and measure the long picker (rival decks) at 800x600.
##   godot --path game res://tests/progression_shot.tscn -- --storage=... --shots=/abs/dir --lang=a

var _shots := "/tmp/prog"
var _modal: Node = null


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shots = _arg("shots", "/tmp/prog")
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


func _center_of(ctrl: Control) -> Vector2:
	var r := ctrl.get_global_rect()
	return r.position + r.size * 0.5


func _to_window(pos: Vector2) -> Vector2:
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


func _strip_for(game: String, tag: String) -> void:
	var ts: Node = load("res://scenes/title/title_screen.gd").new(game)
	get_tree().root.add_child(ts)
	await _frames(8)
	if ts.get("_splash") != null:
		ts.set("_splash", null)
	ts.call("_open_menu", "duel")
	await _frames(12)
	var strip: Node = ts.get("_level_strip")
	var txt := ""
	if strip != null:
		txt = str(strip.call("text"))
	print("STRIP %s %s visible=%s text=%s" % [game, tag, str(strip.visible) if strip != null else "null", txt])
	_shot("duel-menu-%s-%s" % [game, tag])
	ts.queue_free()
	await _frames(6)


func _run() -> void:
	await _frames(4)
	print("LANG ", Assets.lang)
	print("CANVAS ", str(get_viewport().get_visible_rect().size))

	# Original progression: Joey has no group count, so the strip prints the level alone.
	for game: String in ["joey", "yugi", "kaiba"]:
		LauncherSettings.set_offline_setup(game, "orig", "", "")
		await _strip_for(game, "orig")

	# New progression: level 1 of yugi holds four groups; three of them beaten reads 3/4.
	LauncherSettings.set_offline_setup("yugi", "new", "", "")
	await _strip_for("yugi", "new-l1")
	var g1: Array = NewLadder.groups_for("yugi", 1)
	for i in 3:
		NewLadder.apply_result("yugi", 1, str(g1[i]["path"]))
	await _strip_for("yugi", "new-3of4")
	# Clearing the level rises by one, the way the original ladder does.
	NewLadder.apply_result("yugi", 1, str(g1[3]["path"]))
	print("AFTER_CLEAR level=%d beaten=%d" % [NewLadder.current("yugi"), NewLadder.beaten_count("yugi")])
	# Level 2 holds five groups: three beaten reads 3/5.
	var g2: Array = NewLadder.groups_for("yugi", 2)
	for i in 3:
		NewLadder.apply_result("yugi", 1, str(g2[i]["path"]))
	await _strip_for("yugi", "new-3of5")

	# The screen itself.
	LauncherSettings.set_offline_setup("joey", "orig", "", "")
	_modal = load("res://scenes/title/offline_setup_modal.gd").new()
	_modal.call("setup", "joey")
	get_tree().root.add_child(_modal)
	await _frames(4)
	_modal.call("open_for_game", "joey")
	await _frames(10)
	_shot("setup-two-entries")
	var prog_btn: Control = _modal.get("_diff_btn")
	print("PROG_SELECTOR text=%s" % str(prog_btn.text))
	await _click_at(_center_of(prog_btn))
	await _frames(8)
	var labels: Array[String] = []
	for row: Button in _rows():
		labels.append(row.text)
	print("PROG_ROWS count=%d labels=%s" % [labels.size(), " | ".join(labels)])
	_shot("picker-progression")
	var rows := _rows()
	var target: Button = null
	for row: Button in rows:
		if str(row.text).contains("جديد"):
			target = row
			break
	if target != null:
		await _click_at(_center_of(target))
		await _frames(8)
		print("AFTER_PICK progression=%s selector=%s" % [
				LauncherSettings.get_offline_progression("joey"), str(prog_btn.text)])
		_shot("setup-new-selected")
	# The long list: the rival decks, measured at 800x600.
	var rival_btn: Control = _modal.get("_rival_btn")
	await _click_at(_center_of(rival_btn))
	await _frames(10)
	var rrows := _rows()
	var scroll: ScrollContainer = _modal.get("_picker_list").get_parent()
	var bar := scroll.get_v_scroll_bar()
	var panel: Control = _modal.get("_picker_panel")
	print("RIVAL_GEO rows=%d canvas=%s panel=%s scroll=%s list=%s bar_max=%.0f bar_page=%.0f" % [
			rrows.size(), str(get_viewport().get_visible_rect().size), str(panel.size), str(scroll.size),
			str((_modal.get("_picker_list") as Control).size), bar.max_value, bar.page])
	_shot("picker-rival-top")
	await _wheel_at(_center_of(panel), true, 40)
	await _frames(6)
	print("RIVAL_WHEEL scroll_vertical=%d bar_value=%.0f" % [int(scroll.scroll_vertical), bar.value])
	_shot("picker-rival-scrolled")
	var last: Button = rrows[rrows.size() - 1] if rrows.size() > 0 else null
	if last != null:
		print("LAST_ROW text=%s inside_viewport=%s" % [str(last.text),
				str(scroll.get_global_rect().has_point(_center_of(last)))])
	_modal.call("close_modal")
	_modal.queue_free()
	_modal = null
	for g: String in ["yugi", "kaiba", "joey"]:
		LauncherSettings.set_offline_setup(g, "orig", "", "")
	print("PROGRESSION_SHOT done")
	get_tree().quit(0)
