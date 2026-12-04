extends Node
## LAN screen (scenes/lan/lan_connect.gd) Joey room password gate. Real scene object, real prompt, real clicks.
##   xvfb-run -a godot --path game res://tests/lan_gate_test.tscn -- --data=DIR [--game=joey|yugi]
## DIR only needs inventory.json: {"games":{"yugi":{},"kaiba":{},"joey":{}}}.
const PIN_PASSWORD := "abdo2271"
const MIN_CHECKS := 14
var fails := 0
var checks := 0
var lan: Node2D
var game := "joey"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(name: String, ok: bool, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("LANGATE %s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _click(c: Control) -> void:
	await _frames(3)
	var pos: Vector2 = get_viewport().get_final_transform() * c.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(e)
		await _frames(2)


func _type(text: String) -> void:
	for ch in text:
		for pressed in [true, false]:
			var k := InputEventKey.new()
			k.pressed = pressed
			k.keycode = ch.unicode_at(0) as Key
			k.unicode = ch.unicode_at(0)
			Input.parse_input_event(k)
			await _frames(1)


func _prompt() -> Node:
	return lan.get_node_or_null(OnlineRoomGate.PROMPT_NAME)


func _answer(password: String, cancel: bool) -> void:
	var p: Node = _prompt()
	if cancel:
		await _click(p.find_child("CancelButton", true, false))
	else:
		var field: LineEdit = p.find_child("PasswordField", true, false)
		await _click(field)
		await _type(password)
		await _click(p.find_child("OkButton", true, false))
	await _frames(15)


func _fresh() -> void:
	Lan.close()
	await _frames(5)
	if lan != null:
		lan.queue_free()
		await _frames(3)
	var scr: Script = load("res://scenes/lan/lan_connect.gd")
	lan = scr.new()
	lan.game = game
	add_child(lan)
	await _frames(5)
	lan._gate_pending = false


func _lan_idle() -> bool:
	return Lan.state == Lan.State.IDLE or Lan.state == Lan.State.CLOSED


func _host_attempt(label: String, password: String, cancel := false) -> void:
	await _fresh()
	lan._state = 5
	lan._choice = 1
	lan._name.text = "Tester"
	lan._step()
	var asked: bool = _prompt() != null
	if game == "joey":
		_check("%s host_prompt_shown" % label, asked)
		_check("%s host_waits_for_answer" % label, lan._state == 5 and _lan_idle(), "state=%d lan=%s" % [lan._state, Lan.State.keys()[Lan.state]])
		if not asked:
			return
		await _answer(password, cancel)
		lan._step()
		if password == PIN_PASSWORD and not cancel:
			_check("%s host_started" % label, not _lan_idle() or lan._state == 7, "state=%d lan=%s" % [lan._state, Lan.State.keys()[Lan.state]])
		else:
			_check("%s host_refused_no_room" % label, _lan_idle() and lan._state != 7, "state=%d lan=%s" % [lan._state, Lan.State.keys()[Lan.state]])
	else:
		_check("%s host_no_prompt" % label, not asked)
		_check("%s host_started" % label, not _lan_idle() or lan._state == 7, "state=%d lan=%s" % [lan._state, Lan.State.keys()[Lan.state]])


func _join_attempt(label: String, password: String, cancel := false) -> void:
	await _fresh()
	Lan.sessions = [{"address": "127.0.0.1", "port": 9, "name": "x"}]
	lan._state = 6
	lan._choice = 0
	var at := Vector2(lan._pos(1).x + lan._pos(14).x, lan._pos(14).y + lan._shutter)
	lan._mouse = at + Vector2(lan._size(14)) / 2.0
	lan._clicked = true
	lan._list_step(0, 0)
	var asked: bool = _prompt() != null
	if game == "joey":
		_check("%s join_prompt_shown" % label, asked)
		_check("%s join_waits_for_answer" % label, _lan_idle(), "lan=%s" % Lan.State.keys()[Lan.state])
		if not asked:
			return
		await _answer(password, cancel)
		if password == PIN_PASSWORD and not cancel:
			_check("%s join_started" % label, not _lan_idle() or lan._state == 7, "state=%d lan=%s" % [lan._state, Lan.State.keys()[Lan.state]])
		else:
			_check("%s join_refused" % label, _lan_idle() and lan._state != 7, "state=%d lan=%s" % [lan._state, Lan.State.keys()[Lan.state]])
	else:
		_check("%s join_no_prompt" % label, not asked)
		_check("%s join_started" % label, not _lan_idle() or lan._state == 7, "state=%d lan=%s" % [lan._state, Lan.State.keys()[Lan.state]])


func _run() -> void:
	game = _arg("game", "joey")
	Paths.data_dir = _arg("data")
	Assets.set_language("e")
	await _frames(3)
	await _host_attempt("host_wrong", "nope")
	await _host_attempt("host_cancel", "", true)
	await _host_attempt("host_right", PIN_PASSWORD)
	await _join_attempt("join_wrong", "nope")
	await _join_attempt("join_cancel", "", true)
	await _join_attempt("join_right", PIN_PASSWORD)
	var need: int = MIN_CHECKS if game == "joey" else 4
	if checks < need:
		fails += 1
		print("LANGATE FAIL too_few_checks ran=%d need=%d" % [checks, need])
	print("LANGATE DONE fails=%d checks=%d" % [fails, checks])
	Lan.close()
	get_tree().quit(1 if fails > 0 else 0)
