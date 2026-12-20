extends Node
## THE ARM FOR THE DRAG REMOVAL IN 56. It goes red if the door at mobile_pointer.gd:520 is reopened for
## a card in his own hand.
##
## WHAT IT MEASURES: a drag that ends ON the card it started on, against a plain tap on the same card.
## Press on a hand card, move out past the tap slop, come back onto the same card, release there.
##
## WHAT A RED MEANS: with the door closed for hand cards the out-and-back dispatches no press and no
## click, and it opens the action menu - the same outcome a plain tap gives. Red means one of those
## stopped being true, i.e. the gesture started dispatching again (_pressed_button non-zero while the
## finger is out), or it stopped reaching the menu. Measured 20 Dec on both trees: BEFORE the change
## _pressed_button=1 and _duel_drag=true while out, the release was a drop back in the hand zone, and
## the gesture produced nothing at all - no menu, no play; AFTER, nothing dispatched and the menu
## opened. So the only gesture the removal takes away is the one that ended somewhere else: the play.
##
##   xvfb-run -a -s "-screen 0 2500x1200x24" godot --path game res://tests/hand_drag_return_cell.tscn \
##     --quit-after 3000 -- --mobile-controls=true --data=<pack>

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


func _card() -> Dictionary:
	for i in 12:
		var at: Vector2 = _scene._duel.card_screen_position(0, 11, i)
		var hit: Dictionary = _scene._hit_card(at)
		if not hit.is_empty() and int(hit.get("loc", -1)) == 11 and int(hit.get("id", 0)) != 0:
			return {"id": int(hit["id"]), "at": at}
	return {}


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
		var c := _card()
		if c.is_empty():
			continue
		if mp._card_identity(_canvas(c["at"])) == "duel:0:11:0:%d" % int(c["id"]) and not mp._target_selection(_scene):
			card = c
			break
	if card.is_empty():
		print("REFUSED the pointer never named a hand card")
		get_tree().quit(2)
		return
	print("HAND has_own_hand_zone=%s card=%d hand=%d" % [str(mp.has_method("_own_hand_zone")), int(card["id"]), DuelCardTable.memory_hand(_scene._duel, 0).size()])

	# ---- OUT AND BACK: past the slop and back onto the same card, released there ----
	var w := _win(card["at"])
	_scene._press_bits = 0
	var before := DuelCardTable.memory_hand(_scene._duel, 0).size()
	await _send("press", w)
	await _send("drag", w + Vector2(0, 90))
	var out_pressed := int(mp.get("_pressed_button"))
	var out_drag := bool(mp.get("_duel_drag"))
	await _send("drag", w + Vector2(0, 45))
	await _send("drag", w)
	await _frames(4)
	var back_pressed := int(mp.get("_pressed_button"))
	await _send("release", w)
	await _frames(30)
	var menu_out_back: bool = mp.get("_menu") != null and mp.get("_menu").visible
	print("OUT-AND-BACK: pressed_while_out=%d duel_drag_while_out=%s pressed_back=%d press_bits=0x%x menu=%s hand_before=%d hand_after=%d still_in_hand=%s" % [out_pressed, str(out_drag), back_pressed, int(_scene._press_bits), str(menu_out_back), before, DuelCardTable.memory_hand(_scene._duel, 0).size(), str(_card().get("id", -1) == int(card["id"]))])

	# ---- A PLAIN TAP on the same card, for comparison ----
	if mp.get("_menu") != null:
		mp.get("_menu").hide()
	await _frames(20)
	card = _card()
	if card.is_empty():
		print("== RETURN RESULT: card gone, comparison not run")
		get_tree().quit(0)
		return
	var w2 := _win(card["at"])
	_scene._press_bits = 0
	var before2 := DuelCardTable.memory_hand(_scene._duel, 0).size()
	await _send("press", w2)
	await _send("release", w2)
	await _frames(25)
	var menu_tap: bool = mp.get("_menu") != null and mp.get("_menu").visible
	print("PLAIN TAP: press_bits=0x%x menu=%s hand_before=%d hand_after=%d" % [int(_scene._press_bits), str(menu_tap), before2, DuelCardTable.memory_hand(_scene._duel, 0).size()])
	print("== RETURN RESULT: out_and_back_menu=%s tap_menu=%s same_outcome=%s" % [str(menu_out_back), str(menu_tap), str(menu_out_back == menu_tap)])
	if out_pressed != 0 or out_drag:
		_fails += 1
		print("FAIL the out-and-back dispatched a press again (pressed=%d duel_drag=%s): the door is open for a hand card" % [out_pressed, str(out_drag)])
	if not menu_out_back:
		_fails += 1
		print("FAIL the out-and-back no longer reaches the menu")
	if menu_tap != menu_out_back:
		_fails += 1
		print("FAIL the out-and-back and the tap no longer agree")
	print("== ARM RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
