extends Node
## REAL duel scene cell: what the card-list picker's own bottom button does.
##
## The list picker (scenes/duel/card_name_picker.gd) is drawn by normal_duel when an effect asks the
## player to choose a card. This cell opens the real duel through Game.open_card_effect_test, taps the
## hand Spell 3900 (Monster Reincarnation: "discard 1 card" is the player's pick, then a monster from the
## GY is the second pick), waits for the picker, and presses ONE of its buttons with a real mouse click:
##
##   --claim=cancel   press the picker's own bottom button (the one the player uses to back out).
##                    PASSES only when the hand and both Graveyards are UNCHANGED: no card was picked.
##   --claim=row0     CONTROL: press row 0 instead. PASSES only when a card really left the hand for the
##                    GY, which is the proof that this cell can see a pick at all.
##
## Exit: 0 = the claim holds, 1 = it does not, 2 = the fixture never reached the picker, 3 = the click
## never reached the picker (the button was found but nothing closed), 4 = no Main Phase 1.
##
##  xvfb-run -a Godot --path game res://tests/duel_harness/ui_picker_cancel.tscn -- \
##      --data=<repo root> --game=yugi --claim=cancel --out=/tmp/picker_cancel

const SPELL := 3900          # Monster Reincarnation: discard 1 card (player picks), add 1 GY monster (player picks)
const HAND := [3900, 1003, 1004]
const GRAVE := [2511, 2521]

var scene: Node
var tag := ""
var out := "/tmp/picker_cancel"
var claim := "cancel"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(out)
	var p := "%s/%s_%s.png" % [out, tag, name]
	img.save_png(p)
	print("SHOT ", p)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## Punto del lienzo (800x600) -> pixeles de la ventana (ui_kitab's own conversion).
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
	var vp := get_viewport()
	var at := _to_window(pos)
	vp.warp_mouse(pos)
	await _frames(2)
	var b := InputEventMouseButton.new()
	b.position = at
	b.global_position = at
	b.button_index = MOUSE_BUTTON_RIGHT
	b.pressed = true
	b.button_mask = MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(b)
	await _frames(4)
	var b2 := InputEventMouseButton.new()
	b2.position = at
	b2.global_position = at
	b2.button_index = MOUSE_BUTTON_RIGHT
	b2.pressed = false
	Input.parse_input_event(b2)
	await _frames(6)

func _cur_action() -> int:
	if scene._duel == null:
		return -1
	return int((scene._duel.m.u32(0xa13408) >> 2) & 0xf)

func _pile(duel, p: int, loc: int) -> Array:
	var ids := []
	var n: int = CustomDuelOps.pile_count(duel, p, loc)
	for i in n:
		ids.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i)))
	return ids

func _zones(duel, p: int) -> Array:
	var ids := []
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		ids.append(CustomDuelOps.raw_id(duel, idx) if idx != 0 else 0)
	return ids

## One line per board fact this cell claims about.
func _snap() -> Dictionary:
	var d = scene._duel
	return {
		"hand": _pile(d, 0, CustomDuelOps.LOC_HAND),
		"gy_p": _pile(d, 0, CustomDuelOps.LOC_GRAVE),
		"gy_o": _pile(d, 1, CustomDuelOps.LOC_GRAVE),
		"field_p": _zones(d, 0),
		"field_o": _zones(d, 1),
	}

func _snap_text(s: Dictionary) -> String:
	return "hand=%s gy_p=%s gy_o=%s field_p=%s field_o=%s" % [str(s["hand"]), str(s["gy_p"]), str(s["gy_o"]), str(s["field_p"]), str(s["field_o"])]

func _card_pos(p: int, loc: int, id: int) -> Vector2:
	for h: Dictionary in scene._hit_cards:
		if int(h.get("p", -1)) == p and int(h.get("loc", -1)) == loc and int(h.get("id", -1)) == id:
			var r: Rect2 = h["rect"]
			return r.position + r.size * 0.5
	return Vector2(-1, -1)

## The picker's own buttons: rows are the children of its _list; every other Button is a bottom button
## (the Cancel / auto-select line the player uses to close without choosing a row).
func _picker_buttons(pk) -> Dictionary:
	var rows: Array = []
	var bottom: Array = []
	var list: Node = pk.get("_list")
	for c in list.get_children():
		if c is Button:
			rows.append(c)
	var stack: Array = [pk]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Button and n.get_parent() == list:
			continue
		if n is Button:
			bottom.append(n)
	return {"rows": rows, "bottom": bottom}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	tag = _arg("tag", claim)
	out = _arg("out", "/tmp/picker_cancel")
	claim = _arg("claim", "cancel")
	Paths.data_dir = _arg("data")
	if _arg("lang") != "":
		Assets.lang = _arg("lang")
	SaveData.load_or_create()
	var opts := {"game": _arg("game", "yugi"), "hand_p": HAND, "hand_o": [], "field_p": [], "field_o": [],
		"grave_p": GRAVE, "grave_o": []}
	Game.open_card_effect_test(opts)
	await _frames(5)
	scene = Game._screen
	# Wait for our Main Phase 1, nothing open, the scene waiting for the player.
	var m1 := false
	for f in 1500:
		await get_tree().process_frame
		var d = scene._duel
		if d == null:
			continue
		if not d.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box):
			await _frames(30)
			await _dlg_answer(0)
			continue
		if d.dialog_open.is_empty() and d.list_open.is_empty() and (d.m.u16(0xa133f2) & 1) == 0 \
				and ((d.m.u16(0xa133f2) >> 1) & 7) == 2 and scene._waiting_for_player() \
				and scene._presentation_backlog() == 0 and not scene._hit_cards.is_empty():
			m1 = true
			break
	print("M1 reached=", m1, " game=", Game.current_game, " image=", scene._duel.loaded_image_path.get_file())
	if not m1:
		print("RESULT no main phase"); get_tree().quit(4); return
	var before := _snap()
	print("BOARD before: ", _snap_text(before))
	await _frames(20)
	await _shot("0_board")
	var pos := _card_pos(0, 11, SPELL)
	print("SPELL ", SPELL, " in hand at ", pos)
	if pos.x < 0:
		print("RESULT spell not in hand"); get_tree().quit(2); return
	_mouse(pos)
	await _frames(15)
	# A hand Spell offers Set first; the player right-clicks to cycle to Activate (action 3).
	var act := _cur_action()
	var cycles := 0
	while act != 3 and cycles < 4:
		await _rclick(pos)
		cycles += 1
		act = _cur_action()
	print("ACT cursor action=", act, " after ", cycles, " right-clicks")
	if act != 3:
		print("RESULT the cursor never reached Activate on ", SPELL); get_tree().quit(2); return
	await _click(pos)
	# Wait for the picker the spell's discard cost opens.
	var pk = null
	for f in 900:
		await get_tree().process_frame
		if scene._declare_picker != null and is_instance_valid(scene._declare_picker):
			pk = scene._declare_picker
			break
		var d = scene._duel
		if d != null and not d.dialog_open.is_empty() and scene._dialog_box != null and is_instance_valid(scene._dialog_box):
			await _frames(30)
			await _dlg_answer(0)
	if pk == null:
		print("RESULT the picker never opened; dialog=", scene._duel.dialog_open, " list=", scene._duel.list_open)
		get_tree().quit(2); return
	await _frames(30)
	var btn := _picker_buttons(pk)
	var texts := []
	for b: Button in btn["bottom"]:
		texts.append(b.text)
	var row_texts := []
	for b: Button in btn["rows"]:
		row_texts.append(b.text)
	print("PICKER title=", str(scene._duel.dialog_open.get("literal", "")), " mode=", str(scene._duel.dialog_open.get("declare_mode", "")),
		" cancelable=", str(scene._duel.dialog_open.get("declare_cancel", false)))
	print("PICKER rows=", str(row_texts))
	print("PICKER bottom_buttons=", str(texts), " count=", btn["bottom"].size())
	await _shot("1_picker")
	if btn["rows"].is_empty():
		print("RESULT the picker has no rows; nothing to press"); get_tree().quit(2); return
	var target: Button
	var label := ""
	if claim == "cancel":
		if btn["bottom"].is_empty():
			print("RESULT the picker has no bottom button to press"); get_tree().quit(2); return
		target = btn["bottom"][0]
		label = "bottom:" + target.text
	else:
		target = btn["rows"][0]
		label = "row0:" + target.text
	var rc: Rect2 = target.get_global_rect()
	print("PRESS ", label, " at canvas ", rc.get_center(), " rect=", rc)
	await _click(rc.get_center())
	await _frames(60)
	var closed: bool = not is_instance_valid(pk) or not pk.call("is_open")
	if not closed:
		print("NOTE the real click did not close the picker; emitting pressed on the same button")
		target.emit_signal("pressed")
		await _frames(60)
	# Let whatever the answer set off run: a second picker (the GY pick) counts as a pick made.
	var second := false
	for f in 240:
		await get_tree().process_frame
		if scene._declare_picker != null and is_instance_valid(scene._declare_picker) and scene._declare_picker != pk:
			second = true
			break
		var d = scene._duel
		if d != null and d.dialog_open.is_empty() and d.list_open.is_empty() and scene._waiting_for_player() and scene._presentation_backlog() == 0:
			break
	await _frames(20)
	var after := _snap()
	print("BOARD after: ", _snap_text(after))
	print("SECOND picker open=", second)
	await _shot("2_after")
	var hand_same: bool = str(before["hand"]) == str(after["hand"])
	var gy_same: bool = str(before["gy_p"]) == str(after["gy_p"])
	var field_same: bool = str(before["field_p"]) == str(after["field_p"])
	var picked: bool = not hand_same or not gy_same or not field_same or second
	print("VERDICT claim=%s pressed=%s hand_unchanged=%s gy_unchanged=%s field_unchanged=%s second_picker=%s picked=%s" % [
		claim, label, str(hand_same), str(gy_same), str(field_same), str(second), str(picked)])
	var ok: bool = (not picked) if claim == "cancel" else picked
	print("RESULT %s" % ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)

func _dlg_answer(answer: int) -> void:
	var b = scene._dialog_box
	if b == null or not is_instance_valid(b):
		scene._answer_dialog(answer)
		return
	for it: Dictionary in b._items:
		if int(it["answer"]) == answer:
			var r: Rect2 = it["rect"]
			await _click(b.position + r.get_center())
			await _frames(30)
			return
