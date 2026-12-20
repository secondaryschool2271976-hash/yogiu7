extends Node
## Cell: A DRAG THAT STARTS ON A CARD IN HIS HAND MUST NOT PRESS IT (owner, 20 Dec: a still press
## does not play the card, dragging it does, and «مفيش لازمة موضوع السحبه» - the drag is of no use
## to him). The press the drag door dispatches (mobile_pointer.gd:520-527) is what the port's own
## drop commits, so a finger that slid past the slop while tapping summoned the card with no menu.
##
## Real duel (Game.open_normal_duel), the real mobile pointer, his phone arrangement (landscape
## 2400x1080, balanced => the duel lives in an 800x600 sub-viewport, duel_transform scale 1.333 +
## offset 133.3), and real InputEventScreenTouch / ScreenDrag events at pixel coordinates.
##
##   xvfb-run -a -s "-screen 0 2500x1200x24" godot --path game res://tests/hand_drag_cell.tscn \
##     --quit-after 3400 -- --mobile-controls=true --data=<pack>

var _fails := 0
var _checks := 0
var _scene: Node
var _host: Node


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s  %s" % ["PASS" if ok else "FAIL", label, detail])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


## Duel canvas -> the pixel coordinate an OS touch carries. The root window stretches the event
## before the pointer sees it (measured: 611.847 arrives as 339.9 at 1.8x), and _scene_point()
## inverts duel_transform() (mobile_pointer.gd:140-141). So a raw touch is duel_transform() * point,
## scaled by the root's final transform.
func _canvas_point(duel_point: Vector2) -> Vector2:
	if _host != null and _host.has_method("duel_transform"):
		return _host.duel_transform() * duel_point
	return duel_point


## The coordinate an OS touch carries: the canvas point before the root window's stretch.
func _window_point(duel_point: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * _canvas_point(duel_point)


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


func _state(tag: String) -> void:
	var mp = Game._mobile_pointer
	if mp == null:
		return
	print("STATE %s touch_card=%s right_avail=%s preparing=%s pressed=%d duel_drag=%s touch_active=%s menu=%s" % [tag, str(mp.get("_touch_card")), str(mp.get("_right_available")), str(mp.get("_preparing")), int(mp.get("_pressed_button")), str(mp.get("_duel_drag")), str(mp.get("_touch_active")), str(mp.get("_menu") != null and mp.get("_menu").visible)])


## The card under a hand slot, by the scene's own hit test: {id, at} or {}.
func _hand_card(index: int) -> Dictionary:
	var duel = _scene.get("_duel")
	if duel == null:
		return {}
	var at: Vector2 = duel.card_screen_position(0, 11, index)
	var hit: Dictionary = _scene._hit_card(at)
	if hit.is_empty() or int(hit.get("loc", -1)) != 11 or int(hit.get("id", 0)) == 0:
		return {}
	return {"id": int(hit["id"]), "at": at}


func _first_hand_card() -> Dictionary:
	for i in 12:
		var c := _hand_card(i)
		if not c.is_empty():
			return c
	return {}


## The ENGINE's hand size, not the hit test: the row's hit list keeps growing while the hand is
## dealt, so counting named slots measures the presentation, not the hand.
func _hand_count() -> int:
	var duel = _scene.get("_duel")
	if duel == null:
		return -1
	return DuelCardTable.memory_hand(duel, 0).size()


func _has_card(card_id: int) -> bool:
	for i in 12:
		var c := _hand_card(i)
		if not c.is_empty() and int(c["id"]) == card_id:
			return true
	return false


func _why_root() -> String:
	var out: Array[String] = []
	if Game._exit_dialog != null and is_instance_valid(Game._exit_dialog) and Game._exit_dialog.visible: out.append("exit")
	if Game._leave_duel_dialog != null and is_instance_valid(Game._leave_duel_dialog) and Game._leave_duel_dialog.visible: out.append("leave")
	if Game._surrender_match_dialog != null and is_instance_valid(Game._surrender_match_dialog) and Game._surrender_match_dialog.visible: out.append("surrender")
	if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible(): out.append("notice")
	if is_instance_valid(Online) and Online._global_invite_panel != null and is_instance_valid(Online._global_invite_panel) and Online._global_invite_panel.visible: out.append("invite")
	var controls = Game._screen.get("_controls") if is_instance_valid(Game._screen) else null
	if controls != null and is_instance_valid(controls) and bool(controls.get("panel_open")): out.append("controls_panel")
	if is_instance_valid(Game._screen) and Game._screen.has_method("has_online_modal") and bool(Game._screen.call("has_online_modal")): out.append("online_modal")
	return "+".join(out) if not out.is_empty() else "-"


## Wait until the pointer itself names a card in his hand under the point, and return it.
func _await_named_card(max_frames := 400) -> Dictionary:
	var mp = Game._mobile_pointer
	var stable := 0
	var card := {}
	for i in max_frames:
		await get_tree().process_frame
		var c := _first_hand_card()
		if c.is_empty():
			stable = 0
			continue
		if mp._card_identity(_canvas_point(c["at"])) == "duel:0:11:0:%d" % int(c["id"]) and not mp._target_selection(_scene):
			stable += 1
			card = c
			if stable >= 8:
				card["win"] = _window_point(c["at"])
				return card
		else:
			stable = 0
	return {}


func _find_buttons(node: Node, out: Array) -> Array:
	if node is Button and node.visible and node.is_visible_in_tree():
		out.append(node)
	for ch in node.get_children():
		_find_buttons(ch, out)
	return out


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
		print("REFUSED the duel never came up - nothing below is measured")
		get_tree().quit(2)
		return
	_host = Game._screen_host
	print("DUEL up  host=%s  pointer=%s" % [str(_host != null), str(Game._mobile_pointer != null)])
	await _frames(60)
	# A root modal makes _scene_point() an identity and _touch_card "" (mobile_pointer.gd:137-139,
	# :687) - not the state his hand is in when he taps a card. Hiding the patch notice is what a
	# player's first tap does.
	for i in 6:
		if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
			PatchBoot._dialog.visible = false
		var controls = Game._screen.get("_controls")
		if controls != null and is_instance_valid(controls) and bool(controls.get("panel_open")):
			controls.panel_open = false
			if controls.has_method("_close_panel"):
				controls.call("_close_panel")
		if not Game.has_active_root_dialog():
			break
		await _frames(10)
	print("CLEAR root_dialog=%s why=%s" % [str(Game.has_active_root_dialog()), _why_root()])

	# Settle: the pointer itself must name the card under the point. _card_identity answers "" while a
	# target selection is open or a window is up (mobile_pointer.gd:1595), and that is not the state a
	# card tap happens in.
	var mp = Game._mobile_pointer
	var card := {}
	var win := Vector2.ZERO
	var ready := false
	var stable := 0
	for i in 700:
		await get_tree().process_frame
		var c := _first_hand_card()
		if c.is_empty():
			stable = 0
			continue
		var w := _window_point(c["at"])
		if mp._card_identity(_canvas_point(c["at"])) == "duel:0:11:0:%d" % int(c["id"]) and not mp._target_selection(_scene):
			stable += 1
			card = c
			win = w
			if stable >= 10:
				ready = true
				break
		else:
			stable = 0
			if i % 150 == 0:
				print("WAIT i=%d hand=%d ident=%s tsel=%s busy=%s duel_active=%s dlg=%s list=%s result=%s" % [i, _hand_count(), str(mp._card_identity(_canvas_point(c["at"]))), str(mp._target_selection(_scene)), str(_scene._visual.busy()), str(PlatformInput._normal_duel_active()), str(_scene._duel.dialog_open), str(_scene._duel.list_open), str(mp._duel_result_active(_scene))])
	print("READY card_named_by_pointer=%s" % str(ready))
	if not ready:
		print("REFUSED the pointer never named a card in his hand - nothing below is measured")
		get_tree().quit(2)
		return
	var card_id: int = int(card["id"])
	var at: Vector2 = card["at"]
	var before := _hand_count()
	print("CARD id=%d at=%s win=%s hand=%d duel_transform=%s" % [card_id, at, win, before, str(_host.duel_transform())])

	# ---- ARM A: a press that drifts past the slop must not press the card -------------------
	await _send("press", win)
	_state("A-after-press")
	await _send("drag", win + Vector2(0, 60))
	_state("A-after-drag1")
	await _send("drag", win + Vector2(0, 110))
	await _frames(6)
	_state("A-after-drag2")
	var pressed_mid := int(mp.get("_pressed_button"))
	var drag_mid := bool(mp.get("_duel_drag"))
	await _send("release", win + Vector2(0, 110))
	await _frames(40)
	_state("A-after-release")
	var after := _hand_count()
	var still := _has_card(card_id)
	print("ARM A pressed_mid=%d duel_drag_mid=%s hand_before=%d hand_after=%d still_in_hand=%s" % [pressed_mid, str(drag_mid), before, after, str(still)])
	_check("A: a drifting press on a hand card dispatches no press", pressed_mid == 0 and not drag_mid,
			"pressed_button=%d duel_drag=%s" % [pressed_mid, str(drag_mid)])
	_check("A: the card is still in his hand after the drag", still and after == before,
			"still=%s hand_before=%d hand_after=%d" % [str(still), before, after])

	var menu: Control = mp.get("_menu")
	# ---- ARM A2: the same drift, released over his own monster zone -----------------------
	# The press the door dispatches is what the port's own drop commits, and a drop in the hand zone
	# is no drop: this is the gesture that plays the card by itself.
	if menu != null and menu.visible:
		menu.hide()
	await _frames(15)
	var card2 := await _await_named_card()
	if card2.is_empty():
		_check("A2: a card is there for the drag out of the hand", false, "the pointer never named a card")
	else:
		var a2_before := _hand_count()
		var a2_win: Vector2 = card2["win"]
		var zone_win := _window_point(_scene._duel.card_screen_position(0, 0, 0))
		print("ARM A2 card=%d hand_before=%d from=%s to=%s" % [int(card2["id"]), a2_before, a2_win, zone_win])
		await _send("press", a2_win)
		for k in 6:
			await _send("drag", a2_win.lerp(zone_win, float(k + 1) / 6.0))
		_state("A2-before-release")
		await _send("release", zone_win)
		await _frames(60)
		_state("A2-after-release")
		var a2_after := _hand_count()
		print("ARM A2 hand_before=%d hand_after=%d card_still=%s" % [a2_before, a2_after, str(_has_card(int(card2["id"])))])
		_check("A2: a drag out of his hand to the field does not play the card", a2_after == a2_before and _has_card(int(card2["id"])),
				"before=%d after=%d" % [a2_before, a2_after])
	if menu != null and menu.visible:
		menu.hide()
	await _frames(15)

	# ---- ARM B: a still tap still opens the menu, and does not play the card ----------------
	if menu != null:
		menu.hide()
	await _frames(20)
	card = await _await_named_card()
	if card.is_empty():
		_check("B: a card is there for the still tap", false, "the pointer never named a card")
	else:
		var b_win: Vector2 = card["win"]
		var b_before := _hand_count()
		await _send("press", b_win)
		_state("B-after-press")
		await _send("release", b_win)
		await _frames(20)
		_state("B-after-release")
		var menu_open: bool = menu != null and menu.visible
		var b_still := _has_card(int(card["id"]))
		print("ARM B menu_visible=%s still_in_hand=%s hand=%d" % [str(menu_open), str(b_still), _hand_count()])
		_check("B: a still tap opens the action menu", menu_open, "menu_visible=%s" % str(menu_open))
		_check("B: a still tap does not play the card", b_still and _hand_count() == b_before,
				"still=%s hand=%d" % [str(b_still), _hand_count()])

	# ---- ARM C: choosing from the menu still plays it - the only way left -------------------
	if menu != null and menu.visible:
		var left: Button = mp.get("_left")
		var c_before := _hand_count()
		# The menu is a Control in the ROOT canvas, not in the duel sub-viewport: its rect is already
		# canvas coordinates, so only the window stretch separates it from a raw touch.
		var target := get_tree().root.get_final_transform() * left.get_global_rect().get_center()
		print("ARM C menu_rect=%s target=%s actions=%s" % [str(left.get_global_rect()), str(target), str(mp.get("_actions"))])
		for b in [mp.get("_left"), mp.get("_right")]:
			if b != null and is_instance_valid(b):
				print("ARM C button %s text=%s visible=%s rect=%s" % [b.name, b.text, str(b.visible), str(b.get_global_rect())])
		await _send("press", target)
		await _send("release", target)
		await _frames(40)
		# The first entry is the action picker ("اختر الإجراء"), not the play itself: take its first entry.
		var btns := _find_buttons(get_tree().root, [])
		var picker: Button = null
		for b in btns:
			if b != left and b.text != "" and b.visible and b.get_global_rect().has_point(b.get_global_rect().get_center()):
				picker = b
				break
		print("ARM C after first entry: hand=%d buttons=%d picker=%s" % [_hand_count(), btns.size(), picker.text if picker != null else "-"])
		if picker != null:
			var pt := get_tree().root.get_final_transform() * picker.get_global_rect().get_center()
			await _send("press", pt)
			await _send("release", pt)
			await _frames(80)
		print("ARM C hand_before=%d hand_after=%d" % [c_before, _hand_count()])
		_check("C: choosing from the menu still plays the card", _hand_count() < c_before, "before=%d after=%d" % [c_before, _hand_count()])
	else:
		_check("C: the menu was open to choose from", false, "menu not open")

	# ---- ARM D: the door's scope, as the predicate the pointer actually reads ---------------
	# A drag that starts on his own FIELD card must still take the door; a hand card must not.
	var has_zone := mp.has_method("_own_hand_zone")
	if not has_zone:
		print("ARM D _own_hand_zone is absent: this tree is BEFORE the change")
	mp.set("_touch_card", "duel:0:0:2:1234")
	var field_takes := bool(mp._own_hand_card()) and (not bool(mp._own_hand_zone()) if has_zone else true)
	mp.set("_touch_card", "duel:0:5:1:1046")
	var st_takes := bool(mp._own_hand_card()) and (not bool(mp._own_hand_zone()) if has_zone else true)
	mp.set("_touch_card", "duel:0:11:2:1250")
	var hand_takes := bool(mp._own_hand_card()) and (not bool(mp._own_hand_zone()) if has_zone else true)
	mp.set("_touch_card", "")
	print("ARM D field_monster=%s field_st=%s hand=%s" % [str(field_takes), str(st_takes), str(hand_takes)])
	_check("D: a drag starting on his field monster still takes the door", field_takes, "field_monster=%s" % str(field_takes))
	_check("D: a drag starting on his Spell/Trap still takes the door", st_takes, "field_st=%s" % str(st_takes))
	_check("D: a drag starting on a hand card does NOT take the door", not hand_takes, "hand=%s" % str(hand_takes))

	print("== CELL RESULT: %s (%d failed of %d)" % ["PASS" if _fails == 0 else "FAIL", _fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
