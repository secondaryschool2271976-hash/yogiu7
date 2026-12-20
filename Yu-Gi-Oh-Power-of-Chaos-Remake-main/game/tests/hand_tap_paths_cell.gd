extends Node
## Cell: THE TWO RAW-CLICK PATHS a still tap on his own hand card can still reach, named apart.
##
## Patch 55 stops the still tap in _finish_card_tap. Two paths dispatch a click instead:
##   PATH 1  the selection-time click, mobile_pointer.gd:610-626 - reachable only while
##           _card_identity() answers "" (a target selection), i.e. while the ENGINE IS ASKING.
##   PATH 2  the duel drag, :520 - a press dispatched for a drag that started on his card.
## The scene's own _press_bits (normal_duel.gd:10) is the witness: a click that reached the engine
## sets it. Measured with a real duel, the real pointer, his arrangement, real touch events.

var _scene: Node
var _host: Node
var _fails := 0


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _canvas(p: Vector2) -> Vector2:
	return _host.duel_transform() * p


func _win(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * _canvas(p)


func _send(kind: String, at: Vector2) -> void:
	var ev: InputEvent
	if kind == "press" or kind == "release":
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.pressed = kind == "press"
		t.position = at
		ev = t
	else:
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = at
		ev = d
	Input.parse_input_event(ev)
	await _frames(3)


func _check(label: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("%s %s  %s" % ["PASS" if ok else "FAIL", label, detail])


func _hand_card() -> Dictionary:
	for i in 12:
		var at: Vector2 = _scene._duel.card_screen_position(0, 11, i)
		var hit: Dictionary = _scene._hit_card(at)
		if not hit.is_empty() and int(hit.get("loc", -1)) == 11 and int(hit.get("id", 0)) != 0:
			return {"id": int(hit["id"]), "at": at, "i": i}
	return {}


func _hand_n() -> int:
	return DuelCardTable.memory_hand(_scene._duel, 0).size()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _frames(6)
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	get_window().size = Vector2i(2400, 1080)
	Assets.set_language("a")
	Assets.lang = "a"
	await _frames(4)
	Game.current_game = "yugi"
	SaveData.ensure_game("yugi")
	Game.open_normal_duel("yugi")
	for i in 400:
		await get_tree().process_frame
		var scr := Game._screen
		if scr != null and scr.get("_duel") != null and not scr.get("_finished"):
			_scene = scr
			break
	if _scene == null:
		print("REFUSED no duel")
		get_tree().quit(2)
		return
	_host = Game._screen_host
	await _frames(60)
	if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
		PatchBoot._dialog.visible = false
	var mp = Game._mobile_pointer
	var card := {}
	for i in 600:
		await get_tree().process_frame
		var c := _hand_card()
		if c.is_empty():
			continue
		if mp._card_identity(_canvas(c["at"])) == "duel:0:11:0:%d" % int(c["id"]) and not mp._target_selection(_scene):
			card = c
			break
	if card.is_empty():
		print("REFUSED the pointer never named a hand card")
		get_tree().quit(2)
		return
	print("BOOT hand=%d card=%d mask=0x%x" % [_hand_n(), int(card["id"]), int(_scene._duel.ui_target_selection_mask)])

	# ---- PATH 1 on a quiet board: identity names the card, so the click branch is not reached ----
	_scene._press_bits = 0
	var before := _hand_n()
	var w := _win(card["at"])
	await _send("press", w)
	await _send("release", w)
	await _frames(25)
	var bits_quiet := int(_scene._press_bits)
	var menu_open: bool = mp.get("_menu") != null and mp.get("_menu").visible
	print("PATH1 quiet: press_bits=0x%x menu=%s hand_before=%d hand_after=%d identity=%s" % [bits_quiet, str(menu_open), before, _hand_n(), str(mp.get("_touch_card"))])
	_check("PATH1 quiet: a still tap on a hand card dispatches NO click to the engine", bits_quiet == 0, "press_bits=0x%x" % bits_quiet)
	_check("PATH1 quiet: the card is still in his hand", _hand_n() == before, "before=%d after=%d" % [before, _hand_n()])
	_check("PATH1 quiet: the tap opens the menu instead", menu_open, "menu=%s" % str(menu_open))

	# ---- PATH 1 while the engine is ASKING: the click is the answer, and it is dispatched ----
	if mp.get("_menu") != null:
		mp.get("_menu").hide()
	await _frames(15)
	card = _hand_card()
	if card.is_empty():
		_check("PATH1 asking: a card is there", false, "no card")
	else:
		_scene._press_bits = 0
		_scene._duel.ui_target_selection_mask = 0xf000f0
		await _frames(3)
		var asking_before := _hand_n()
		var w2 := _win(card["at"])
		var ident_asking := str(mp._card_identity(_canvas(card["at"])))
		await _send("press", w2)
		await _send("release", w2)
		await _frames(25)
		var bits_asking := int(_scene._press_bits)
		print("PATH1 asking: identity='%s' press_bits=0x%x hand_before=%d hand_after=%d" % [ident_asking, bits_asking, asking_before, _hand_n()])
		# DIAGNOSTIC, not a check: a mask written by hand is not a faithful engine ask. _card_identity()
		# still names the card here, and _response_selection() decides the rest, so this arm cannot say
		# what the pointer does under a real discard/tribute prompt. The real one is measured on the
		# record (2026-12-18, Tribute to The Doomed, sel=0xf000f0): without the click the prompt could
		# never be answered, which is why the click at :626 is left alone.
		_scene._duel.ui_target_selection_mask = 0

	# ---- PATH 2: the drag, closed by the change under test ----
	await _frames(20)
	card = _hand_card()
	if card.is_empty():
		_check("PATH2: a card is there", false, "no card")
	else:
		_scene._press_bits = 0
		var d_before := _hand_n()
		var w3 := _win(card["at"])
		await _send("press", w3)
		await _send("drag", w3 + Vector2(0, 70))
		await _frames(6)
		var bits_drag := int(_scene._press_bits)
		var pressed_drag := int(mp.get("_pressed_button"))
		await _send("release", w3 + Vector2(0, 70))
		await _frames(25)
		print("PATH2 drag: pressed_button=%d press_bits=0x%x hand_before=%d hand_after=%d" % [pressed_drag, bits_drag, d_before, _hand_n()])
		_check("PATH2: a drag that starts on a hand card dispatches no press", pressed_drag == 0, "pressed_button=%d" % pressed_drag)
		_check("PATH2: and no click reaches the engine", bits_drag == 0, "press_bits=0x%x" % bits_drag)

	# ---- A HELD tap: the finger stays down longer than _prepare_card() takes (about 90-280 ms) ----
	# That is the state in which _begin_touch() runs with no pending release and does NOT recover the
	# identity from the hit test, so the release reaches the raw-click branch at :626 with _touch_card "".
	if mp.get("_menu") != null:
		mp.get("_menu").hide()
	await _frames(20)
	card = _hand_card()
	if not card.is_empty():
		_scene._press_bits = 0
		var h_before := _hand_n()
		var w4 := _win(card["at"])
		await _send("press", w4)
		await _frames(20)
		await _send("release", w4)
		await _frames(25)
		print("HELD quiet: press_bits=0x%x hand_before=%d hand_after=%d menu=%s" % [int(_scene._press_bits), h_before, _hand_n(), str(mp.get("_menu") != null and mp.get("_menu").visible)])
		_check("HELD quiet: a held tap on a hand card dispatches no click", int(_scene._press_bits) == 0, "press_bits=0x%x" % int(_scene._press_bits))
		_check("HELD quiet: the card is still in his hand", _hand_n() == h_before, "before=%d after=%d" % [h_before, _hand_n()])
		if mp.get("_menu") != null:
			mp.get("_menu").hide()
		await _frames(15)
		card = _hand_card()
		_scene._press_bits = 0
		_scene._duel.ui_target_selection_mask = 0xf000f0
		await _frames(3)
		var ha_before := _hand_n()
		var w5 := _win(card["at"])
		await _send("press", w5)
		await _frames(20)
		await _send("release", w5)
		await _frames(25)
		print("HELD asking: press_bits=0x%x hand_before=%d hand_after=%d" % [int(_scene._press_bits), ha_before, _hand_n()])
		_scene._duel.ui_target_selection_mask = 0
		# DIAGNOSTIC for the same reason as above: a hand-written mask is not an engine ask.

	print("== PATHS RESULT: %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
