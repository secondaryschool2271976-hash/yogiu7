extends Node
## UI cell for 1520 (Gilasaurus) in the REAL duel scene, real mouse events.
## Answers two questions with one run:
##  1) does the player's own cursor cycle reach the special-summon actions (engine action 10/11)?
##  2) does the engine's Yes/No box actually appear on screen, and does answering it leave the
##     opponent's Graveyard monster (81) on p1's field?
## Exit 0 only when: the box was seen on screen AND p0's field holds 1520 AND p1's field holds 81.
## 2 hand card not found | 3 cycle never reached 10/11 | 4 no box after the pick | 5 board wrong | 6 no main phase
var scene: Node
var tag := ""
var out := "/tmp/shots1520"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _mode_stamp() -> String:
	var img_path: String = Paths.data_dir.path_join("common/duel/%s_image.bin" % Game.current_game)
	var md5 := FileAccess.get_md5(img_path).substr(0, 8) if FileAccess.file_exists(img_path) else "noimg"
	return "%s-%s" % [Game.current_game, md5]

func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out)
	var p := "%s/%s_%s__%s.png" % [out, tag, name, _mode_stamp()]
	img.save_png(p)
	print("SHOT ", p)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _state() -> String:
	var d = scene._duel
	var m = d.m
	return "turn_bits=%d phase=%d word=%08x dialog=%s ui_pending=%s wait=%s" % [m.u16(0xa133f2) & 1, (m.u8(0xa133f2) >> 1) & 7, m.u32(0xa13408), str(d.dialog_open) if not d.dialog_open.is_empty() else "-", str(d.ui_pending), str(scene._waiting_for_player())]

func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos

func _mouse(pos: Vector2, pressed = null) -> void:
	var vp := get_viewport()
	var at := _to_window(pos)
	if pressed == null:
		vp.warp_mouse(pos)
		var m := InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		Input.parse_input_event(m)
	else:
		var b := InputEventMouseButton.new()
		b.position = at
		b.global_position = at
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(b)

func _click(pos: Vector2) -> void:
	_mouse(pos)
	await _frames(6)
	_mouse(pos, true)
	await _frames(3)
	_mouse(pos, false)
	await _frames(3)

func _rclick(pos: Vector2) -> void:
	_mouse(pos)
	await _frames(6)
	var rat := _to_window(pos)
	var b := InputEventMouseButton.new()
	b.position = rat
	b.global_position = rat
	b.button_index = MOUSE_BUTTON_RIGHT
	b.pressed = true
	b.button_mask = MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(b)
	await _frames(4)
	var b2: InputEventMouseButton = b.duplicate()
	b2.pressed = false
	b2.button_mask = 0
	Input.parse_input_event(b2)
	await _frames(8)

func _cur_action() -> int:
	if scene._duel == null:
		return -1
	return int((scene._duel.m.u32(0xa13408) >> 2) & 0xf)

func _hand_pos(p: int, card: int) -> Vector2:
	for h: Dictionary in scene._hit_cards:
		if int(h.get("p", -1)) == p and int(h.get("loc", -1)) == 11 and int(h.get("id", -1)) == card:
			var r: Rect2 = h["rect"]
			return r.position + r.size * 0.5 + Vector2(0, -r.size.y * 0.2)
	return Vector2(-1, -1)

func _dlg_text() -> String:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b): return ""
	return str(b.get("_text")) if b.get("_text") != null else ""

func _dlg_items() -> int:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b): return -1
	return b._items.size()

func _dlg_click(answer: int, label: String) -> bool:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b): return false
	var w := 0
	while b._t != 0 and w < 600:
		await get_tree().process_frame; w += 1
	print("DLG state _t=", b._t, " waited=", w, " items=", b._items.size())
	for it: Dictionary in b._items:
		if int(it["answer"]) == answer:
			var r: Rect2 = it["rect"]
			var pos: Vector2 = b.position + r.get_center()
			print("DLG click answer=", answer, " at ", pos, " dialog=", scene._duel.dialog_open)
			await _shot(label + "_before")
			await _click(pos)
			print("DLG after click: hover=", b._hover, " pressed=", b._pressed, " valid=", is_instance_valid(b), " dialog_open=", scene._duel.dialog_open)
			await _frames(30)
			return true
	return false

func _pile_ids(p: int, loc: int) -> Array:
	var o := []
	var d = scene._duel
	for i in CustomDuelOps.pile_count(d, p, loc):
		o.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, p, loc, i)))
	return o

func _board() -> String:
	var d = scene._duel
	var parts := []
	for p in 2:
		var fz := []
		for z in 11:
			if CustomDuelOps.zone_idx(d, p, z) != 0 and CustomDuelOps.zone_id(d, p, z) != 0:
				fz.append("z%d:%d%s" % [z, CustomDuelOps.zone_id(d, p, z), "" if CustomDuelOps.is_face_up(d, p, z) else "(fd)"])
		parts.append("P%d hand=%s field=%s gy=%s" % [p, str(_pile_ids(p, 11)), str(fz), str(_pile_ids(p, 14))])
	return " | ".join(parts)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	tag = _arg("tag", "1520")
	out = _arg("out", "/tmp/shots1520")
	Paths.data_dir = _arg("data")
	LauncherSettings.fast_play = true
	var hs := _arg("hot_seat", "0") == "1"
	Game.open_card_effect_test({"game": _arg("game", "yugi"), "hand_p": [1520], "grave_o": [81], "hot_seat": hs})
	await _frames(5)
	scene = Game._screen
	var d = scene._duel
	print("UI1520 scene=", scene, " hot_seat=", d.hot_seat, " game=", Game.current_game)
	var tbl := []
	for i in 12: tbl.append(d.m.u8(0x59df1c + i * 4))
	print("UI1520 ORDER_TABLE_59df1c ", tbl)
	var ready := false
	for i in 1200:
		await get_tree().process_frame
		if not d.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box):
			await _frames(30)
			print("UI1520 pre-dialog ", d.dialog_open, " text=", _dlg_text())
			await _dlg_click(0, "pre")
			continue
		if d.dialog_open.is_empty() and scene._waiting_for_player() and scene._presentation_backlog() == 0 and ((d.m.u16(0xa133f2) >> 1) & 7) == 2 and (d.m.u16(0xa133f2) & 1) == 0:
			ready = true
			break
	print("UI1520 ready=", ready, " ", _state())
	if not ready:
		print("UI1520 VERDICT FAIL no main phase"); get_tree().quit(6); return
	await _shot("0_board")
	var pos := _hand_pos(0, 1520)
	print("UI1520 hand pos=", pos, " hit_cards=", scene._hit_cards.size())
	if pos.x < 0:
		print("UI1520 VERDICT FAIL hand card 1520 not in hand"); get_tree().quit(2); return
	_mouse(pos)
	await _frames(25)
	print("UI1520 mask=%x cursor_action=%d word=%08x" % [d.m.u16(0xa1340a), _cur_action(), d.m.u32(0xa13408)])
	await _shot("1_hover")
	if _arg("touch", "0") == "1":
		if Game._mobile_pointer == null or not is_instance_valid(Game._mobile_pointer):
			Game._mobile_pointer = load("res://core/mobile_pointer.gd").new()
			get_tree().root.add_child(Game._mobile_pointer)
			await _frames(8)
			print("UI1520 POINTER instantiated=", Game._mobile_pointer)
		var mp = Game._mobile_pointer
		var wpos := _to_window(pos)
		var t := InputEventScreenTouch.new()
		t.index = 0; t.pressed = true; t.position = wpos
		Input.parse_input_event(t)
		for i in 12: await get_tree().process_frame
		var t2 := InputEventScreenTouch.new()
		t2.index = 0; t2.pressed = false; t2.position = wpos
		Input.parse_input_event(t2)
		for i in 25: await get_tree().process_frame
		print("UI1520 TOUCH menu_visible=", mp._menu.visible, " actions=", mp._actions, " choices=", mp._choices.size(), " cursor_action=", d.cursor_action)
		for i in mp._choices.size():
			if mp._choices[i].visible:
				print("UI1520 ENTRY i=", i, " text=", mp._choices[i].text, " rect=", mp._choices[i].get_global_rect())
		var idx := -1
		for i in mp._choices.size():
			if mp._choices[i].visible and ("Esp" in mp._choices[i].text or "Special" in mp._choices[i].text or "خاص" in mp._choices[i].text):
				idx = i
				break
		if mp._menu.visible and idx >= 0:
			var c: Vector2 = _to_window(mp._choices[idx].get_global_rect().get_center())
			print("UI1520 TOUCH entry canvas=", mp._choices[idx].get_global_rect().get_center(), " window=", c, " vp=", get_viewport().get_visible_rect(), " win=", get_window().size)
			# GUARD: the hand menu takes its point at the PRESS (mobile_pointer.gd:442, inside the ScreenTouch
			# press branch), so a finger that moves before release must still hit the entry. These arms
			# (--drag=3 and --drag=12, plus the no-motion control) are the only thing that proves it; any
			# change that moves that sampling to release breaks them.
			var drag := float(_arg("drag", "0"))
			var p1 := InputEventScreenTouch.new()
			p1.index = 0; p1.pressed = true; p1.position = c
			Input.parse_input_event(p1)
			for i in 6: await get_tree().process_frame
			if drag > 0.0:
				for step in 4:
					var dg := InputEventScreenDrag.new()
					dg.index = 0
					dg.position = c + Vector2(drag * float(step + 1) / 4.0, 0)
					dg.relative = Vector2(drag / 4.0, 0)
					Input.parse_input_event(dg)
					await get_tree().process_frame
				print("UI1520 TOUCH dragged ", drag, " px, release at ", c + Vector2(drag, 0))
			var p2 := InputEventScreenTouch.new()
			p2.index = 0; p2.pressed = false; p2.position = c + Vector2(drag, 0)
			Input.parse_input_event(p2)
			print("UI1520 TOUCH tapped entry ", idx, " text=", mp._choices[idx].text, " at ", c)
		for f in 160:
			await get_tree().process_frame
			if f % 20 == 0:
				print("UI1520 touch_wait f", f, " ", _state(), " cursor_action=", d.cursor_action, " board=", _board())
		await _shot("9_touch")
		print("UI1520 TOUCH_FINAL ", _board())
		get_tree().quit(0)
	if _arg("menu", "0") == "1":
		var mp = Game._mobile_pointer
		var acts: Array = mp._extract_actions(d)
		print("UI1520 MENU_ACTIONS ", acts, " cursor_action=", d.cursor_action, " mask=%x" % d.m.u16(0xa1340a))
		mp._target = pos
		var _co = mp._execute_action(11, pos)
		for f in 200:
			await get_tree().process_frame
			if f % 15 == 0:
				print("UI1520 menu_wait f", f, " ", _state(), " cursor_action=", d.cursor_action, " board=", _board())
		await _shot("8_menu")
		print("UI1520 MENU_FINAL ", _board())
		get_tree().quit(0)
	var seq := [_cur_action()]
	var want := int(_arg("action", "10"))
	var reached := _cur_action() == want
	for c in 8:
		await _rclick(pos)
		await _frames(12)
		var a := _cur_action()
		seq.append(a)
		print("UI1520 cycle ", c + 1, " action=", a, " mask=%x word=%08x" % [d.m.u16(0xa1340a), d.m.u32(0xa13408)])
		if a == want:
			reached = true
			break
	print("UI1520 CYCLE_SEQ ", seq, " reached=", reached)
	if not reached:
		await _shot("2_cycle_stuck")
		print("UI1520 VERDICT FAIL cycle never reached action 10/11 seq=", seq)
		get_tree().quit(3); return
	await _shot("2_cycle_at_" + str(_cur_action()))
	var pick := _cur_action()
	print("UI1520 PICK action=", pick, " word=%08x" % d.m.u32(0xa13408))
	await _click(pos)
	var seen := false
	for f in 150:
		await get_tree().process_frame
		if scene._dialog_box != null and is_instance_valid(scene._dialog_box) and _dlg_text() != "":
			seen = true
			await _frames(10)
			print("UI1520 DLG_VISIBLE text=", _dlg_text(), " items=", _dlg_items(), " dialog_open=", d.dialog_open, " word=%08x" % d.m.u32(0xa13408))
			await _shot("3_dialog")
			break
		if f % 30 == 0:
			print("UI1520 wait_dlg f", f, " ", _state(), " board=", _board())
	if seen:
		var okc := await _dlg_click(int(_arg("answer", "1")), "4_ans")
		print("UI1520 answered_yes=", okc, " ", _state())
	else:
		print("UI1520 NO_BOX_ON_THIS_PATH (no dialog box on screen within 150 frames) ", _state())
	for f in 150:
		await get_tree().process_frame
		if scene._dialog_box != null and is_instance_valid(scene._dialog_box) and _dlg_text() != "":
			await _frames(10)
			print("UI1520 DLG2 text=", _dlg_text(), " items=", _dlg_items(), " open=", d.dialog_open)
			await _shot("5_dialog2")
			await _dlg_click(1, "6_yes2")
			continue
		if f % 50 == 0:
			print("UI1520 settle f", f, " ", _board())
	await _shot("7_final")
	var board := _board()
	print("UI1520 FINAL ", board)
	var p0 := ""
	var p1 := ""
	for part in board.split(" | "):
		if part.begins_with("P0 "): p0 = part
		if part.begins_with("P1 "): p1 = part
	var expect := _arg("expect", "revive")
	var p0_ok := p0.find("z0:1520") >= 0
	var p1_has := p1.find("z0:81") >= 0
	var gy_has := p1.find("gy=[81") >= 0
	var p1_ok := p1_has if expect == "revive" else (not p1_has and gy_has)
	print("GILA expect=", expect, " action=", want, " answer=", _arg("answer", "1"), " p1_has_81=", p1_has, " p1_gy_has_81=", gy_has)
	# A box that was never seen is a FAILURE, whatever the seat. The old form, `seen or not hs`, made the check
	# vacuous in the default (non hot-seat) configuration: the cell reported PASS on runs where no box appeared.
	# This cell is the red arm for the missing prompt on 1520; it must stay RED until a prompt exists.
	# Action 10 must ASK; action 11 already chose, so a box there would be wrong.
	var box_ok: bool = seen if want == 10 else not seen
	for p in 2:
		for z in 3:
			if CustomDuelOps.zone_id(d, p, z) != 0:
				var za := CustomDuelOps.zone_addr(d, p, z)
				print("UI1520 ZONE p=", p, " z=", z, " id=", CustomDuelOps.zone_id(d, p, z), " is_face_up=", CustomDuelOps.is_face_up(d, p, z), " byte6=", "%02x" % d.m.u8(za + 6), " byte8f=", "%02x" % d.m.u8(za + 0x8f))
	print("UI1520 CHECKS p0_field_1520=", p0_ok, " p1_field_81=", p1_ok, " box_seen=", seen, " hot_seat=", hs)
	print("UI1520 VERDICT ", "PASS" if (box_ok and p0_ok and p1_ok) else "FAIL")
	get_tree().quit(0 if (box_ok and p0_ok and p1_ok) else 5)
