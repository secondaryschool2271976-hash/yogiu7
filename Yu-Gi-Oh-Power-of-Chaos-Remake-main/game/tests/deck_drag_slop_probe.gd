extends Node
## Measures the deck-editor press/drag boundary on the REAL editor instance.
##
## WHAT THE FIX IS: the editor used to set _dragging on the press frame, so a press that only
## drifted a couple of pixels was already a drag, and the lift was read as a drop. Now a press waits
## for DRAG_SLOP (8 px) of movement before it lifts the card, and a press that never gets there is a
## tap.
##
## ARM A (the player's case): press a card, drift 2 px, lift. Nothing may move and the press frame
## must not be a drag. On the old code the press frame set _dragging, so this arm fails there.
## ARM B (the control): the same press with 60 px of movement must still lift the card and drop it
## in the zone the finger ends in, so a "fix" that simply stopped dragging fails here.
## ARM C: a press that does not move at all selects the card under the press and moves nothing.
##
## THE INPUT IS PACED BY THE EDITOR'S OWN TICK, NOT BY FRAMES. _native_tick() only runs while its
## 1/60 s accumulator is >= 1, so an input fed on one frame may not be seen until the next (and on a
## slow frame the pointer has moved in the meantime, which reads as a press at the WRONG place). Each
## input below therefore waits until the editor has consumed its latch before the next one is sent.
##
##   xvfb-run -a -s "-screen 0 800x600x24" godot --path . res://tests/deck_drag_slop_probe.tscn -- --data=/tmp/data

const LATCH_KEYS := ["lp", "rp", "lr", "rr"]
var _fails := 0
var _de: Node = null
var _main_y := 391
var _shots := ""
var _rec := false
var _rec_n := 0


func _ready() -> void:
	_run.call_deferred()


func _frames(n := 1) -> void:
	for i in n:
		await _step()


## One frame, and one recorded frame when --shots is set: the same tick the editor sees.
func _step() -> void:
	await get_tree().process_frame
	if _rec and _shots != "":
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png("%s_f%04d.png" % [_shots, _rec_n])
		_rec_n += 1


func _shot(tag: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s.png" % [_shots, tag]
	img.save_png(path)
	print("SHOT %s %dx%d" % [path, img.get_width(), img.get_height()])


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok:
		_fails += 1


func _latch_open() -> bool:
	for k: String in LATCH_KEYS:
		if bool(_de._latch.get(k, false)):
			return true
	return false


## Waits until a tick has consumed the latch, so the next input is not merged into the same tick.
func _consume(max_frames := 90) -> void:
	var n := 0
	while _latch_open() and n < max_frames:
		await _frames(1)
		n += 1
	if _latch_open():
		print("WARN latch never consumed in %d frames" % n)


func _settle(max_frames := 240) -> void:
	var n := 0
	while bool(_de._animating) and n < max_frames:
		await _frames(1)
		n += 1


func _press(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	_de._on_mouse_button(e)
	await _consume()


func _release(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = false
	e.position = at
	_de._on_mouse_button(e)
	await _consume()


func _move(at: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = rel
	_de._input(e)


## The pending flag only exists once the threshold does; read it without asking a property that may
## not be there (a missing property raises inside a coroutine and the run never finishes).
func _pending() -> bool:
	for p: Dictionary in _de.get_property_list():
		if String(p.get("name", "")) == "_drag_pending":
			return bool(_de.get("_drag_pending"))
	return false


func _zones() -> Array:
	return [_de._deck["main"].duplicate(), _de._deck["side"].duplicate(), _de._deck["fusion"].duplicate()]


## The first main-deck card that may legally move to the side zone.
func _card() -> Dictionary:
	var uids: Array = _de._uids["main"]
	for i in uids.size():
		var key: int = uids[i]
		var id: int = _de._key_id(key)
		if not _de._rule_ok(id, 0, 1) or not _de._capacity_ok(1, 1):
			continue
		return {"key": key, "id": id, "center": _de._card_center(0, i)}
	return {}


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	Assets.lang = "a"
	get_tree().root.content_scale_size = Vector2i(800, 600)
	var usable: Array = CardDB.usable_in("yugi")
	var main_ids: Array[int] = []
	var side_ids: Array[int] = []
	for card: Dictionary in usable:
		var cid := int(card.get("internal_id", -1))
		if cid < 0:
			continue
		if main_ids.size() < 12:
			main_ids.append(cid)
		elif side_ids.size() < 3:
			side_ids.append(cid)
		else:
			break
	SaveData.data.erase("deck_drafts")
	SaveData.ensure_game("yugi")
	var col: Dictionary = SaveData.data.get("collection", {})
	var seen: Dictionary = SaveData.data.get_or_add("seen", {})
	for cid: int in main_ids + side_ids:
		col[str(cid)] = 5
		seen[str(cid)] = true
	SaveData.data["collection"] = col
	SaveData.set_deck("yugi", {"main": main_ids, "side": side_ids, "fusion": []})
	Game.open_deck_editor("yugi")
	await _frames(6)
	_de = Game._screen
	if _de == null:
		_check("editor opens", false, "Game._screen is null")
		get_tree().quit(1)
		return
	_main_y = int(_de.ZONE_MAIN_Y)
	_check("deck seeded", _de._deck["main"].size() == 12 and _de._deck["side"].size() == 3,
			"main=%d side=%d" % [_de._deck["main"].size(), _de._deck["side"].size()])

	# ---- ARM A: press, drift 2 px, lift ---------------------------------------------------
	var pick := _card()
	if pick.is_empty():
		_check("arm A has a card to press", false, "no usable main card")
	else:
		# Pressed OFF-CENTRE on purpose: with the press frame treated as a drag, the card is drawn at
		# the finger (center - pos offset), so an off-centre press makes that jump visible in a frame
		# instead of hiding it under the finger.
		var p0: Vector2 = pick["center"] + Vector2(6.0, 26.0)
		var p1: Vector2 = p0 + Vector2(2.0, 0.0)
		var hit: Dictionary = _de._hit_at(p0)
		_check("arm A press lands on the card it means",
				not hit.is_empty() and int(hit["key"]) == int(pick["key"]),
				"want key=%d got %s" % [pick["key"], str(hit.get("key", "none"))])
		var before := _zones()
		await _settle()
		await _shot("A0_before_tap")
		_rec = true
		await _press(p0)
		await _shot("A1_finger_down")
		var dragging_after_press: bool = _de._dragging
		var pending_after_press: bool = _pending()
		_move(p1, p1 - p0)
		await _frames(3)
		var dragging_after_drift: bool = _de._dragging
		await _release(p1)
		await _frames(4)
		_rec = false
		await _shot("A2_after_tap")
		var after := _zones()
		print("ARM A press_dragging=%s press_pending=%s drift_dragging=%s" % [
				str(dragging_after_press), str(pending_after_press), str(dragging_after_drift)])
		_check("arm A the press frame is not a drag", not dragging_after_press,
				"dragging=%s pending=%s" % [str(dragging_after_press), str(pending_after_press)])
		_check("arm A a 2 px drift is not a drag", not dragging_after_drift,
				"dragging=%s" % str(dragging_after_drift))
		_check("arm A the tap moved nothing", before == after,
				"main %d->%d side %d->%d" % [before[0].size(), after[0].size(),
						before[1].size(), after[1].size()])

	# ---- ARM B: the same press with 60 px of movement must still drop the card ------------
	var pick_b := _card()
	if pick_b.is_empty():
		_check("arm B has a card to press", false, "no usable main card")
	else:
		var q0: Vector2 = pick_b["center"]
		var q1 := Vector2(600.0, float(_main_y) + 60.0)
		var hit_b: Dictionary = _de._hit_at(q0)
		_check("arm B press lands on the card it means",
				not hit_b.is_empty() and int(hit_b["key"]) == int(pick_b["key"]),
				"want key=%d got %s" % [pick_b["key"], str(hit_b.get("key", "none"))])
		var main_n: int = _de._deck["main"].size()
		var side_n: int = _de._deck["side"].size()
		await _settle()
		await _shot("B0_before_drag")
		_rec = true
		await _press(q0)
		await _shot("B1_finger_down")
		_move(q1, q1 - q0)
		var promoted := false
		for i in 30:
			await _frames(1)
			if bool(_de._dragging):
				promoted = true
				break
		await _release(q1)
		await _frames(6)
		_rec = false
		await _shot("B2_after_drag")
		print("ARM B promoted=%s target_zone=%d" % [str(promoted), _de._zone_at(q1)])
		_check("arm B 60 px of movement IS a drag", promoted, "promoted=%s" % str(promoted))
		_check("arm B the card landed in side",
				_de._deck["main"].size() == main_n - 1 and _de._deck["side"].size() == side_n + 1,
				"main %d->%d side %d->%d" % [main_n, _de._deck["main"].size(), side_n, _de._deck["side"].size()])

	# ---- ARM C: a press that does not move selects the card and moves nothing ------------
	var pick_c := _card()
	if pick_c.is_empty():
		_check("arm C has a card to press", false, "no usable main card")
	else:
		var r0: Vector2 = pick_c["center"]
		var before_c := _zones()
		await _settle()
		await _press(r0)
		await _frames(8)
		await _release(r0)
		await _frames(4)
		var after_c := _zones()
		_check("arm C a still press moved nothing", before_c == after_c,
				"main %d->%d side %d->%d" % [before_c[0].size(), after_c[0].size(),
						before_c[1].size(), after_c[1].size()])
		_check("arm C the pressed card is the one detailed",
				_de._detail_card == CardDB.by_id(int(pick_c["id"])),
				"want id=%d got %s" % [pick_c["id"], str(_de._detail_card.get("internal_id", "none"))])

	print("RESULT fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
