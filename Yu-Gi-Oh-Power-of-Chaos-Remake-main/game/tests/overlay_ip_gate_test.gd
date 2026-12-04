extends Node
## Online overlay (scenes/lan/online_overlay.gd) "join by IP" button, the _on_join_ip gate. Real overlay, real prompt, real clicks.
##   xvfb-run -a godot --path game res://tests/overlay_ip_gate_test.tscn -- --data=DIR
## DIR only needs inventory.json: {"games":{"yugi":{},"kaiba":{},"joey":{}}}.
## Joey: wrong, empty and cancel never reach Lan.join; the right password does. Yugi and Kaiba: no prompt, join starts.
## Literals are pinned here on purpose: the test must not read them from the code under test.
const PIN_PASSWORD := "abdo2271"
const PIN_REFUSED := "Wrong password. You did not join the room."
const PIN_CANCELLED := "You did not join the room."
const MIN_CHECKS := 15
var fails := 0
var checks := 0
var ov: CanvasLayer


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
	print("OVIP %s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _click(c: Control) -> void:
	await _frames(3)
	var pos: Vector2 = c.get_viewport().get_final_transform() * c.get_global_rect().get_center()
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
	return ov.get_node_or_null(OnlineRoomGate.PROMPT_NAME)


func _idle() -> bool:
	return Lan.state == Lan.State.IDLE or Lan.state == Lan.State.CLOSED


func _fresh(game: String) -> void:
	Lan.close()
	await _frames(5)
	if ov != null:
		ov.queue_free()
		await _frames(3)
	ov = load("res://scenes/lan/online_overlay.gd").new()
	ov.setup(game, "Tester", func(_n: String) -> void: pass)
	add_child(ov)
	await _frames(5)
	ov.open_modal("Tester")
	await _frames(3)
	ov._ip_input.text = "127.0.0.1:9"


func _attempt(game: String, label: String, password: String, cancel := false) -> void:
	await _fresh(game)
	await _click(ov._ip_btn)
	var p: Node = _prompt()
	if game != "joey":
		_check("%s no_prompt" % label, p == null)
		_check("%s join_started" % label, not _idle() and ov._waiting_kind == "direct_ip", "lan_state=%s kind=%s" % [Lan.State.keys()[Lan.state], ov._waiting_kind])
		return
	_check("%s prompt_shown" % label, p != null)
	if p == null:
		_check("%s no_join_started" % label, _idle(), "lan_state=%s" % Lan.State.keys()[Lan.state])
		return
	if cancel:
		await _click(p.find_child("CancelButton", true, false))
	else:
		await _click(p.find_child("PasswordField", true, false))
		await _type(password)
		await _click(p.find_child("OkButton", true, false))
	await _frames(20)
	var joined: bool = not _idle() and ov._waiting_kind == "direct_ip"
	if password == PIN_PASSWORD and not cancel:
		_check("%s join_started" % label, joined, "lan_state=%s kind=%s" % [Lan.State.keys()[Lan.state], ov._waiting_kind])
	else:
		_check("%s no_join_started" % label, not joined and _idle(), "lan_state=%s kind=%s" % [Lan.State.keys()[Lan.state], ov._waiting_kind])
		_check("%s message" % label, ov._status_label.text == (PIN_CANCELLED if cancel else PIN_REFUSED), "status='%s'" % ov._status_label.text)


func _run() -> void:
	Paths.data_dir = _arg("data")
	Assets.set_language("e")
	await _frames(3)
	await _attempt("joey", "joey_wrong", "nope")
	await _attempt("joey", "joey_empty", "")
	await _attempt("joey", "joey_cancel", "", true)
	await _attempt("joey", "joey_right", PIN_PASSWORD)
	await _attempt("yugi", "yugi_open", "")
	await _attempt("kaiba", "kaiba_open", "")
	if checks < MIN_CHECKS:
		fails += 1
		print("OVIP FAIL too_few_checks ran=%d need=%d" % [checks, MIN_CHECKS])
	print("OVIP DONE fails=%d checks=%d" % [fails, checks])
	Lan.close()
	get_tree().quit(1 if fails > 0 else 0)
