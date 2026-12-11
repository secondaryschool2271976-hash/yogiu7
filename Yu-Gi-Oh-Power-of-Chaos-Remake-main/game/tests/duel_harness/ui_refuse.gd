extends Node
## Real-press reading for 2574 (Exodia, the Legendary Defender) on the Joey player screen.
## Opens scenes/duel/joey_native_normal.gd (the scene boot.gd uses), places the fixture through the
## test-only injection the harness already uses, then taps the hand card with real InputEventMouseButton
## events (warp_mouse + Input.parse_input_event). Every print is taken from the product expression.
##  xvfb-run -a -s "-screen 0 800x600x24" godot --path game --rendering-driver opengl3 \
##    res://tests/duel_harness/ui_exo2574.tscn -- --data=DIR --card=2574 --field_p=2558:0:0 --tag=A --out=/tmp/shots

var scene: Node
var tag := "exo"
var out := "/tmp/shots_exo"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _list(s: String, kind: int) -> Array:
	var r := []
	if s == "":
		return r
	for part in s.split(","):
		if kind == 0:
			r.append(int(part))
		else:
			var f := part.split(":")
			r.append({"card": int(f[0]), "zone": int(f[1]), "c": int(f[2])})
	return r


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


func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos


func _mouse(pos: Vector2, pressed = null) -> void:
	var vp := get_viewport()
	var at := _to_window(pos)
	print("CLICK canvas=", pos, " window=", at, " button=", ("move" if pressed == null else ("press" if pressed else "release")))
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


func _hand_pos(p: int, card: int) -> Vector2:
	for h: Dictionary in scene._hit_cards:
		if int(h.get("p", -1)) == p and int(h.get("loc", -1)) == 11 and int(h.get("id", -1)) == card:
			var r: Rect2 = h["rect"]
			return r.position + r.size * 0.5 + Vector2(0, -r.size.y * 0.2)
	return Vector2(-1, -1)


func _cur_action() -> int:
	if scene._duel == null:
		return -1
	return int((scene._duel.m.u32(0xa13408) >> 2) & 0xf)


func _dlg_text() -> String:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b):
		return ""
	return str(b.get("_text")) if b.get("_text") != null else ""


func _dlg_click(answer: int, label: String) -> bool:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b):
		print("DLG no dialog box node")
		return false
	var w := 0
	while b._t != 0 and w < 600:
		await get_tree().process_frame
		w += 1
	print("DLG _t=", b._t, " waited=", w, " items=", b._items.size(), " text=", _dlg_text())
	for it: Dictionary in b._items:
		if int(it["answer"]) == answer:
			var r: Rect2 = it["rect"]
			var pos: Vector2 = b.position + r.get_center()
			print("DLG click answer=", answer, " at ", pos, " dialog=", scene._duel.dialog_open)
			await _shot(label)
			await _click(pos)
			print("DLG after click: hover=", b._hover, " pressed=", b._pressed, " feedback=", b._feedback, " valid=", is_instance_valid(b), " dialog_open=", scene._duel.dialog_open)
			await _frames(30)
			return true
	return false


func _list_tap(w, slot: int, label: String) -> bool:
	if w == null or not is_instance_valid(w):
		print("LIST TAP ", label, ": no list window node")
		return false
	if slot < 0 or slot >= w.slot_exists.size() or not w.slot_exists[slot]:
		print("LIST TAP ", label, ": slot ", slot, " does not exist (slot_exists=", w.slot_exists, ")")
		return false
	var opened := -1
	for wi in 240:
		if not is_instance_valid(w):
			break
		if int(w.t) == 0:
			opened = wi
			break
		await get_tree().process_frame
	print("LIST TAP ", label, " window open after ", opened, " frame(s), t=", (w.t if is_instance_valid(w) else "freed"))
	if opened < 0:
		print("LIST TAP ", label, ": the window never finished opening")
		return false
	var d = scene._duel
	var drawn := []
	for di in w.slot_exists.size():
		drawn.append(CustomDuelOps.raw_id(d, d.m.u16(0xa11624 + (int(w.row) + di) * 4) & 0xfff))
	print("LIST DRAWN ", label, " row=", w.row, " slots=", drawn, " mode=", w.mode, " limit=", w.selection_limit)
	var lp: Vector2 = Vector2(w._slot_pos(slot))
	print("LIST TAP ", label, " slot=", slot, " at ", lp)
	_mouse(lp)
	await _frames(12)
	print("LIST TAP ", label, " hovered=", w.hovered, " t=", w.t, " over=", w._over_window(w._mouse()))
	_mouse(lp, true)
	await _frames(5)
	_mouse(lp, false)
	var closed := false
	for i in 200:
		await get_tree().process_frame
		if scene._duel.list_open.is_empty() or not is_instance_valid(w):
			closed = true
			break
	print("LIST TAP ", label, " closed=", closed, " marks=", (int(w.marks) if is_instance_valid(w) else -1), " answer=", (int(w.answer) if is_instance_valid(w) else -1), " list_open=", not scene._duel.list_open.is_empty())
	return closed


func _find_picker():
	for c in scene.find_children("*", "Control", true, false):
		var s = c.get_script()
		if s != null and str(s.resource_path).ends_with("card_name_picker.gd"):
			return c
	return null


func _picker_tap(pk, label: String) -> bool:
	var rows: Array = []
	var lst = pk.get("_list")
	if lst != null:
		for c in lst.get_children():
			if c is Button:
				rows.append(c)
	var labs := []
	for r in rows:
		labs.append(r.text)
	print("PICKER ", label, " rows=", labs)
	await _shot(label)
	if rows.is_empty():
		return false
	var rc: Rect2 = rows[0].get_global_rect()
	print("PICKER ", label, " real click row 0 at ", rc.get_center())
	await _click(rc.get_center())
	await _frames(40)
	return true


func _pile_ids(p: int, loc: int) -> Array:
	var res := []
	var d = scene._duel
	for i in CustomDuelOps.pile_count(d, p, loc):
		res.append(CustomDuelOps.raw_id(d, CustomDuelOps.pile_idx(d, p, loc, i)))
	return res


func _board() -> String:
	var d = scene._duel
	var parts := []
	for p in 2:
		var fz := []
		for z in 11:
			if CustomDuelOps.zone_idx(d, p, z) != 0 and CustomDuelOps.zone_id(d, p, z) != 0:
				fz.append("z%d:%d%s%s" % [z, CustomDuelOps.zone_id(d, p, z), "" if CustomDuelOps.is_face_up(d, p, z) else "(fd)", "" if z >= 5 else (("A" if CustomDuelOps.is_atk_pos(d, p, z) else "D") + "@%d/%d" % [CustomDuelOps.eff_atk(d, p, z), CustomDuelOps.eff_def(d, p, z)])])
		parts.append("P%d hand=%s field=%s gy=%s" % [p, str(_pile_ids(p, 11)), str(fz), str(_pile_ids(p, 14))])
	return " | ".join(parts)


func _state() -> String:
	var d = scene._duel
	var m = d.m
	var hi := -99
	var shown := -99
	var ack := "?"
	if d.has_method("cursor_acknowledged"):
		ack = str(d.cursor_acknowledged())
	if d.get("help_index") != null:
		hi = int(d.help_index)
	if scene.get("_help") != null and is_instance_valid(scene._help):
		shown = int(scene._help._shown)
	return "turn_bits=%d phase=%x dialog=%s list=%s executed=%d scene_wait=%s adapter_wait=%s | HELP slot=0x%x help_index=%d help_shown=%d ack=%s mode=%d turn=%d local_native=%s" % [m.u16(0xa133f2) & 1, m.u16(0xa133f2), (str(d.dialog_open.get("literal", d.dialog_open.get("type", ""))) if not d.dialog_open.is_empty() else "-"), str(not d.list_open.is_empty()), d.executed, str(scene._waiting_for_player()), str(d.waiting_for_player()), d.engine.m.u32(0x5ebee4) if d.engine != null else 0, hi, shown, ack, d.engine.m.u32(JoeyMem.MODE) & 1 if d.engine != null else -1, d.engine.m.u8(JoeyMem.TURN) if d.engine != null else -1, str(d.local_native_player)]


func _hand_menu_probe(card: int) -> void:
	var eng = scene._duel.engine
	if eng == null:
		return
	var hand_i := -1
	for i in CustomDuelOps.pile_count(scene._duel, 0, 11):
		if CustomDuelOps.raw_id(scene._duel, CustomDuelOps.pile_idx(scene._duel, 0, 11, i)) == card:
			hand_i = i
	if hand_i < 0:
		print("HMENU no hand index for ", card)
		return
	var entry: int = eng.m.u16(JoeyMem.pl(0) + JoeyMem.P_HAND + hand_i * 4)
	eng.m.set_u32(0x5ebee4, 0xffffffff)
	var mask: int = eng.f5aab90(0, entry)
	var asked: int = JoeyBase._s32(eng.m.u32(0x5ebee4))
	var spec: int = eng.f5aae00(0, entry)
	print("HMENU entry=0x", "%x" % entry, " f5aab90 mask=0x", "%x" % mask, " f5aae00=0x", "%x" % spec, " help_requested=", asked, " lvl=", eng.f4026c0(entry) & 0xffff, " mode=", eng.m.u32(JoeyMem.MODE) & 1)


func _eng_proof(label: String) -> void:
	var d = scene._duel
	if d == null:
		print("ENGINE ", label, " d.duel=NULL")
		return
	var e = d.engine
	if e == null:
		print("ENGINE ", label, " d.engine=NULL  (engine NOT attached)")
		return
	print("ENGINE ", label, " d.duel=", d, " d.engine=", e, " engine_script=", e.get_script().resource_path, " image=", _mode_stamp())
	print("ENGINE_ONLY ", label, " TURN=", e.m.u8(JoeyMem.TURN), " QUEUE_COUNT=", e.m.u16(JoeyMem.QUEUE_COUNT), " local_native=", d.local_native_player, " state_a1340d=", e.m.u8(0xa1340d), " exodia_result=", int(CustomDuelOps.state(e).get("exodia_result", -1)), " exodia_pending=", str(CustomDuelOps.state(e).get("exodia_pending", {})))


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	tag = _arg("tag", "exo")
	out = _arg("out", "/tmp/shots_exo")
	Paths.data_dir = _arg("data", "/tmp/pdata2")
	SaveData.load_or_create()
	var card := int(_arg("card", "2574"))
	var fodder := _list(_arg("field_p", "2558:0:0"), 1)
	var fod_o := _list(_arg("field_o", ""), 1)
	var hand := [card]
	var hand_o := []
	var inj := []
	for e: Dictionary in fodder:
		hand.append(int(e["card"]))
		inj.append({"card": int(e["card"]), "c": int(e["c"]), "jp": 1})
	for e: Dictionary in fod_o:
		hand_o.append(int(e["card"]))
		inj.append({"card": int(e["card"]), "c": int(e["c"]), "jp": 0})
	Game.card_test_scenario = {"description": "ui_exo2574", "first": 0, "hands": [hand, hand_o], "field": [[], []],
		"grave": [[], []], "lp": [], "fusion": [[], []], "decks": [null, null], "hot_seat": false}
	DuelResume.clear()
	Game.duel_mode = 0
	Game.match_duel = 1
	Game.match_results = [0, 0, 0]
	Game.match_outcome = 0
	Game.joey_demo = false
	Game.rival_deck = Game.choose_rival_deck("joey")
	Game.current_game = "joey"
	Game.goto(load("res://scenes/duel/joey_native_normal.gd").new())
	await _frames(5)
	scene = Game._screen
	print("SCENE script=", scene.get_script().resource_path, " game=", Game.current_game, " fixture_hand=", hand, " fodder=", inj.size())
	var ok := false
	for i in 1200:
		await get_tree().process_frame
		if scene._duel == null:
			continue
		if not scene._duel.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box):
			await _frames(30)
			print("PRE-MAIN DIALOG ", scene._duel.dialog_open, " -> No")
			await _dlg_click(0, "premain")
			continue
		if i % 100 == 0:
			print("wait f", i, " ", _state())
		if scene._duel.dialog_open.is_empty() and scene._duel.waiting_for_player() and scene._presentation_backlog() == 0 and not scene._hit_cards.is_empty():
			ok = true
			break
	print("ready=", ok, " ", _state())
	_eng_proof("before_fixture")
	if scene._duel == null or scene._duel.engine == null:
		print("RESULT the Joey engine is not attached on this boot; nothing below is a Joey reading")
		get_tree().quit(5)
		return
	if not inj.is_empty():
		await _frames(10)
		var eng = scene._duel.engine
		for j: Dictionary in inj:
			var jp: int = int(j["jp"])
			var ji: int = CustomDuelOps.find_pile_index_by_id(eng, jp, 11, int(j["card"]))
			if ji < 0:
				print("!! fixture card not in hand ", j)
				continue
			var jz: int = CustomDuelOps.special_summon_from_pile(eng, jp, 11, ji, jp, true, false)
			var ja: int = CustomDuelOps.zone_addr(eng, jp, jz)
			eng.m.set_u8(ja + 6, (eng.m.u8(ja + 6) & ~3) | 2)
			if int(j["c"]) >= 10:
				eng.m.set_u8(ja + 6, eng.m.u8(ja + 6) & ~2)
		await _frames(150)
		print("FIXTURE placed (test-only injection): ", _board())
	await _frames(int(_arg("settle", "20")))
	await _shot("0_board")
	print("BOARD before tap: ", _board())
	var pos := _hand_pos(0, card)
	print("hand pos for ", card, " = ", pos, " hit_cards=", scene._hit_cards.size())
	if pos.x < 0:
		print("RESULT no hand card ", card)
		get_tree().quit(2)
		return
	_mouse(pos)
	await _frames(15)
	await _shot("1_hover")
	print("ACT cursor action on hover = ", _cur_action(), " mask a1340a=0x", "%x" % scene._duel.m.u16(0xa1340a), " ", _state())
	_hand_menu_probe(card)
	print("GATE card=", card, " count_monsters p0=", CustomDuelOps.count_monsters(scene._duel, 0, false), " p1=", CustomDuelOps.count_monsters(scene._duel, 1, false), " can_normal_summon p0=", CustomCardEffects.can_normal_summon(scene._duel, 0, card, false), " p1=", CustomCardEffects.can_normal_summon(scene._duel, 1, card, false), " tribute_req p0=", CustomCardEffects.normal_tribute_requirement_state(scene._duel, 0, card), " p1=", CustomCardEffects.normal_tribute_requirement_state(scene._duel, 1, card))
	_eng_proof("hover")
	await _click(pos)
	print("TAPPED ", card)
	_eng_proof("after_tap")
	await _frames(30)
	await _shot("2_after_tap")
	print("BOARD after tap: ", _board())
	# ---- watch what the tap opened and answer it with real presses ----
	var dialogs := 0
	var picks := 0
	var summoned_at := -1
	var tapped_zones := []
	var prev := ""
	var last_change := 0
	var answered_at := -1
	var watch := int(_arg("watch", "1200"))
	for f in watch:
		await get_tree().process_frame
		var d = scene._duel
		var cur := _board()
		if cur != prev:
			print("f", f, " BOARD ", cur)
			prev = cur
			last_change = f
		if not d.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box) and dialogs < 6:
			await _frames(20)
			print("f", f, " DIALOG ", str(d.dialog_open), " text=", _dlg_text())
			await _dlg_click(1, "d%d_yes" % dialogs)
			dialogs += 1
			answered_at = f
			continue
		var sel: bool = d.ui_target_selection_mask != 0 or d.m.u8(0xa15fe5) != 0
		if sel and tapped_zones.size() < 4:
			var zz := -1
			for z in 5:
				if CustomDuelOps.zone_id(d, 0, z) != 0 and not tapped_zones.has(z):
					zz = z
					break
			if zz >= 0:
				var zp: Vector2 = DuelGeometry.zone(0, zz, "joey")
				print("f", f, " SELECT mask=", d.ui_target_selection_mask, " a15fe5=", d.m.u8(0xa15fe5), " tap zone ", zz, " at ", zp)
				await _shot("t%d_select" % tapped_zones.size())
				await _click(zp)
				tapped_zones.append(zz)
				answered_at = f
				continue
		var pk = _find_picker()
		if pk != null and picks < 6:
			await _frames(20)
			await _picker_tap(pk, "p%d_picker" % picks)
			picks += 1
			answered_at = f
			continue
		if not d.list_open.is_empty() and picks < 6:
			await _frames(20)
			await _shot("l%d_list" % picks)
			var w = scene.get("_list_window")
			for wi in 120:
				if w != null and is_instance_valid(w):
					break
				await get_tree().process_frame
				w = scene.get("_list_window")
			await _list_tap(w, 0, "l%d" % picks)
			picks += 1
			answered_at = f
			continue
		if f < 40 or f % 60 == 0:
			print("f", f, " ", _state(), " | ", cur)
		var has := false
		for pp in 2:
			for z in 5:
				if CustomDuelOps.zone_id(d, pp, z) == card:
					has = true
		if has:
			summoned_at = f
			break
		if answered_at >= 0 and f - answered_at > 240:
			print("f", f, " WATCH: 400 frames after the last answer with no summon", " ", _state())
			break
	await _frames(150)
	await _shot("9_final")
	var d2 = scene._duel
	var on_field := false
	var on_field_p := -1
	for pp in 2:
		for z in 5:
			if CustomDuelOps.zone_id(d2, pp, z) == card:
				on_field = true
				on_field_p = pp
	print("BOARD final: ", _board())
	_eng_proof("final")
	print("ANSWERS dialogs=", dialogs, " picks=", picks, " answered_at=", answered_at, " summoned_at=", summoned_at)
	if on_field:
		print("RESULT card ", card, " SUMMONED (on the field of P", on_field_p, " at frame ", summoned_at, ")")
	else:
		print("RESULT card ", card, " NOT SUMMONED after the taps; dialog_open=", not d2.dialog_open.is_empty(), " list_open=", not d2.list_open.is_empty(), " scene_wait=", scene._waiting_for_player(), " state_a1340d=", d2.m.u8(0xa1340d), " exodia_result=", int(CustomDuelOps.state(d2).get("exodia_result", -1)))
	# ---- the cell: what the player is actually shown after the tap ----
	var shown_now := -1
	if scene.get("_help") != null and is_instance_valid(scene._help):
		shown_now = int(scene._help._shown)
	var expect_help := int(_arg("expect_help", "-99"))
	var expect_summon := int(_arg("expect_summon", "-99"))
	var failures := []
	if expect_help != -99 and shown_now != expect_help:
		failures.append("help shown %d, expected %d" % [shown_now, expect_help])
	if expect_summon != -99 and (1 if on_field else 0) != expect_summon:
		failures.append("summoned %d, expected %d" % [1 if on_field else 0, expect_summon])
	if failures.is_empty():
		print("CELL PASS card=", card, " help_shown=", shown_now, " summoned=", on_field)
	else:
		print("CELL FAIL card=", card, " ", " ; ".join(failures), " (help_shown=", shown_now, " summoned=", on_field, ")")
		get_tree().quit(1)
		return
	get_tree().quit(0)
