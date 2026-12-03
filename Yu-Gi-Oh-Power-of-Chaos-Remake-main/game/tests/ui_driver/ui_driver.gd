extends Node
## Real-UI driver (dev tool, tests/ is excluded from APK builds). Starts a Card Effect Test duel through the real
## Game.open_card_effect_test (normal_duel scene, real presentation) and plays a step list:
##   godot --path game res://tests/ui_driver/ui_driver.tscn -- --data=... --storage=... --ui=/abs/steps.json --shots=/abs/dir
## steps.json: {"game":"yugi","opts":{...open_card_effect_test opts...},"steps":[...]}
## steps: {"wait":frames} {"shot":"name"} {"click":[x,y]} {"rclick":[x,y]} {"move":[x,y]} {"key":"Enter"}
##        {"eval":"gd expression on duel d"} {"log":"text"} {"phase":n}
var _steps: Array = []
var _i := 0
var _wait := 0
var _shots := "/tmp/shots"
var _started := false
var _events_seen := 0
var _log_events := true
var Ops = CustomDuelOps
var Fx = CustomCardEffects


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_arg("ui")))
	if not parsed is Dictionary:
		printerr("UI: cannot read steps")
		get_tree().quit(2)
		return
	_shots = _arg("shots", "/tmp/shots")
	DirAccess.make_dir_recursive_absolute(_shots)
	var opts: Dictionary = parsed.get("opts", {})
	opts["game"] = parsed.get("game", "yugi")
	_steps = parsed.get("steps", [])
	if parsed.has("lang"):
		Assets.set_language(str(parsed["lang"]))
	Game.open_card_effect_test(opts)
	_started = true


func _duel() -> Object:
	var s: Node = Game._screen
	if s != null and "_duel" in s:
		return s._duel
	return null


func _screen() -> Node:
	return Game._screen


func _process(_dt: float) -> void:
	if not _started:
		return
	var d := _duel()
	if d != null and _log_events and "events" in d:
		var evs: Array = d.events
		while _events_seen < evs.size():
			var e = evs[_events_seen]
			if e is Dictionary:
				print("UIEV #%d %s" % [_events_seen, str(e).substr(0, 200)])
			_events_seen += 1
	if _wait > 0:
		_wait -= 1
		return
	if _i >= _steps.size():
		print("UI: done")
		get_tree().quit(0)
		return
	var st: Dictionary = _steps[_i]
	_i += 1
	if st.has("wait"):
		_wait = int(st["wait"])
	elif st.has("shot"):
		var img := get_viewport().get_texture().get_image()
		var path := "%s/%s.png" % [_shots, str(st["shot"])]
		img.save_png(path)
		print("UI: shot ", path)
	elif st.has("waitfor"):
		# {"waitfor":"gd expr on d,s,e that must be true","max":frames}: re-queues itself until true or max frames passed.
		var ex2 := Expression.new()
		var ok2 := false
		if ex2.parse(str(st["waitfor"]), ["d", "s", "e"]) == OK:
			var r2 = ex2.execute([_duel(), _screen(), (_duel().engine if _duel() != null and "engine" in _duel() else _duel())], self)
			ok2 = (not ex2.has_execute_failed()) and bool(r2)
		var left: int = int(st.get("_left", st.get("max", 600)))
		if not ok2 and left > 0:
			st["_left"] = left - 1
			_i -= 1
		else:
			print("UI: waitfor ", "ok" if ok2 else "TIMEOUT", " ", str(st["waitfor"]))
	elif st.has("log"):
		print("UI: ", st["log"])
	elif st.has("click") or st.has("rclick") or st.has("move"):
		var key := "click" if st.has("click") else ("rclick" if st.has("rclick") else "move")
		var pos := Vector2(float(st[key][0]), float(st[key][1]))
		var mm := InputEventMouseMotion.new()
		mm.position = pos
		mm.global_position = pos
		Input.parse_input_event(mm)
		if key != "move":
			var b := InputEventMouseButton.new()
			b.position = pos
			b.global_position = pos
			b.button_index = MOUSE_BUTTON_LEFT if key == "click" else MOUSE_BUTTON_RIGHT
			b.pressed = true
			Input.parse_input_event(b.duplicate())
			var b_up: InputEventMouseButton = b.duplicate()
			b_up.pressed = false
			get_tree().create_timer(0.15).timeout.connect(func() -> void: Input.parse_input_event(b_up))
	elif st.has("key"):
		var k := InputEventKey.new()
		k.keycode = OS.find_keycode_from_string(str(st["key"]))
		k.physical_keycode = k.keycode
		k.pressed = true
		Input.parse_input_event(k)
		var k2 := k.duplicate()
		k2.pressed = false
		get_tree().create_timer(0.15).timeout.connect(func() -> void: Input.parse_input_event(k2))
	elif st.has("inengine"):
		# Run a CustomDuelOps function inside the next engine tick (Joey clears engine.events at the start of every tick, so
		# events appended between ticks are lost; real card effects run inside the tick). args: "$e" = the engine.
		var eng_obj = _duel().engine if _duel() != null and "engine" in _duel() else _duel()
		var args: Array = []
		for a in st.get("args", []):
			args.append(eng_obj if str(a) == "$e" else a)
		var fn: String = str(st["inengine"])
		var cb := func() -> void:
			var r = Callable(CustomDuelOps, fn).callv(args)
			print("UI inengine ", fn, " -> ", str(r))
		CustomDuelOps.after_queue(eng_obj, cb)
	elif st.has("eval"):
		var ex := Expression.new()
		if ex.parse(str(st["eval"]), ["d", "s", "e"]) == OK:
			var r = ex.execute([_duel(), _screen(), (_duel().engine if _duel() != null and "engine" in _duel() else _duel())], self)
			print("UI eval: ", str(st["eval"]), " -> ", str(r).substr(0, 400))
		else:
			print("UI eval parse error: ", ex.get_error_text())
