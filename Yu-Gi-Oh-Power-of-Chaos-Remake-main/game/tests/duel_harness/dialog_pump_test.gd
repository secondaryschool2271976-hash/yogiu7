extends Node
## dialog_pump_test: does a dialog box that has stopped advancing still answer and close?
##
## The box answers and closes inside its own native tick - duel_dialog_window._native_step(), reached only from the
## window's own _clock loop in _process. The press itself is latched by the window's _input, so a box whose clock
## stops keeps drawing and keeps flashing a press while the engine is never answered and the box never closes.
## The duel screen watches the box's tick counter and steps the box's own tick when it has not moved (normal_duel's
## dialog pump). This cell freezes the box's clock, presses an answer with REAL mouse events, and asks:
##   A  frozen box, pump present: the box was stepped, it answered, it closed.   (fails without the pump)
##   B  healthy box: the same press answers and closes, and the pump never fires.
##   C  the type 8/9 branch - the board selection the box hands to the engine - is reached by a pumped tick.
##      (the type is FORCED here; the branch itself is untouched, and that is what this arm measures)
##
## Run: xvfb-run -a <godot> --path game res://tests/duel_harness/dialog_pump_test.tscn -- --data=/tmp/data/data
const VIEWER_NONE := 0
var scene: Node
var freeze := true
var _fails := 0
var _checks := 0

func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d

func _check(label: String, ok: bool, extra := "") -> void:
	_checks += 1
	if not ok: _fails += 1
	print("  %s %s%s" % ["OK  " if ok else "FAIL", label, ("" if extra == "" else "  [" + extra + "]")])

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos

func _mouse(pos: Vector2, pressed: Variant = null) -> void:
	var at := _to_window(pos)
	if pressed == null:
		get_viewport().warp_mouse(pos)
		var m := InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		Input.parse_input_event(m)
	else:
		var b := InputEventMouseButton.new()
		b.position = at
		b.global_position = at
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = bool(pressed)
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if bool(pressed) else 0
		Input.parse_input_event(b)

## Press one answer of the box for real: hover the button, press, release - the path a finger takes.
func _press_answer(box: Node, answer: int) -> Vector2:
	for it: Dictionary in box._items:
		if int(it["answer"]) != answer: continue
		var r: Rect2 = it["rect"]
		var at: Vector2 = box.position + r.get_center()
		print("PRESSAT box_pos=%s rect=%s at=%s" % [str(box.position), str(r), str(at)])
		_mouse(at)
		await _frames(2)
		_mouse(at, true)
		await _frames(2)
		print("PRESSED hover=%d pressed=%d feedback=%d t=%d" % [int(box._hover), int(box._pressed), int(box._feedback), int(box._t)])
		_mouse(at, false)
		await _frames(2)
		print("RELEASED hover=%d pressed=%d feedback=%d t=%d" % [int(box._hover), int(box._pressed), int(box._feedback), int(box._t)])
		return at
	return Vector2(-1, -1)

func _pump_lines() -> int:
	var path: String = CustomDuelOps.PICK_TRACE_PATH
	if not FileAccess.file_exists(path): return 0
	var text := FileAccess.get_file_as_string(path)
	return text.count("dialog pump:")

## Waits for a box that has finished opening. Returns null when none arrives.
func _next_box(limit: int) -> Node:
	for i in limit:
		await get_tree().process_frame
		if scene == null or not is_instance_valid(scene): return null
		var b = scene._dialog_box
		if b != null and is_instance_valid(b) and int(b._t) == 0 and not b._items.is_empty():
			return b
	return null

func _ready() -> void:
	_run.call_deferred()

## The prompt is FORCED into the engine's own dialog slot rather than waited for: a natural prompt costs a whole
## scripted walk to reach and this cell is about the presentation, not about which card asks what. The box built
## from it is the real one - real _input, real tick, real pump - and that is what the arms measure.
const FORCED_DIALOG := {"type": 0, "msg": 8}

func _run() -> void:
	await get_tree().process_frame
	Paths.data_dir = _arg("data", "/tmp/data/data")
	freeze = _arg("freeze", "1") == "1"
	SaveData.load_or_create()
	Game.open_card_effect_test({"game": "yugi", "hand_p": [], "hand_o": [], "field_p": [], "field_o": [], "grave_p": [], "grave_o": []})
	await _frames(30)
	scene = Game._screen
	print("BOOT scene=%s" % str(scene))
	if scene == null or not is_instance_valid(scene) or scene._duel == null:
		print("REFUSED: no duel screen")
		get_tree().quit(2)
		return
	# The patch notice is a full-screen root modal, and the box's own _input returns immediately while one is up
	# (Game.has_active_root_dialog -> PatchBoot.patch_notice_visible). Hiding it is what a player's tap does first;
	# without this the press is dropped before the box ever sees it, which is how the first run read "no answer".
	if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
		PatchBoot._dialog.visible = false
		print("NOTICE patch notice hidden (root modal was up)")
	scene._duel.dialog_open = FORCED_DIALOG.duplicate()
	var box := await _next_box(240)
	if box == null:
		print("REFUSED: the scene did not build a box for the forced prompt (dialog_open=%s)" % str(scene._duel.dialog_open))
		get_tree().quit(2)
		return
	var answers: Array = []
	for it: Dictionary in box._items: answers.append(int(it["answer"]))
	print("BOX type=%d t=%d ticks=%d answers=%s" % [int(box.type), int(box._t), int(box._ticks_done), str(answers)])
	if answers.is_empty():
		print("REFUSED: the box has no buttons")
		get_tree().quit(2)
		return
	var answer: int = int(answers[0])
	var pump0 := _pump_lines()

	if freeze:
		var ticks0 := int(box._ticks_done)
		box._clock = -1000000000.0
		var at := await _press_answer(box, answer)
		print("PRESS answer=%d at=%s clock=%.1f" % [answer, str(at), float(box._clock)])
		var answered := false
		for i in 120:
			await get_tree().process_frame
			if not is_instance_valid(box) or scene._duel.dialog_open.is_empty():
				answered = true
				break
		var pumped := (not is_instance_valid(box)) or int(box._ticks_done) > ticks0
		print("FROZEN pumped=%s answered=%s ticks=%s dialog_open=%s pump_lines=%d" % [
			str(pumped), str(answered),
			("freed" if not is_instance_valid(box) else str(int(box._ticks_done))),
			str(not scene._duel.dialog_open.is_empty()), _pump_lines() - pump0])
		_check("A1 the frozen box was stepped from outside", pumped)
		_check("A2 the frozen box answered", answered)
		await _frames(20)
		_check("A3 the box closed", not is_instance_valid(box))
		_check("A4 the pump wrote its line to the trail", _pump_lines() - pump0 >= 1)
	else:
		var at := await _press_answer(box, answer)
		print("PRESS answer=%d at=%s (healthy)" % [answer, str(at)])
		var answered := false
		for i in 120:
			await get_tree().process_frame
			if not is_instance_valid(box) or scene._duel.dialog_open.is_empty():
				answered = true
				break
		_check("B1 a healthy box answers on its own", answered)
		await _frames(20)
		_check("B2 a healthy box closes", not is_instance_valid(box))
		_check("B3 a healthy box is never pumped", _pump_lines() - pump0 == 0, "%d lines" % (_pump_lines() - pump0))

	# C. the type 8/9 branch, on a second forced prompt. The type is FORCED; what is measured is that a pumped
	# tick reaches the branch that hands the board selection to the engine.
	await _frames(10)
	scene._duel.dialog_open = FORCED_DIALOG.duplicate()
	var box2 := await _next_box(240)
	if box2 == null or not is_instance_valid(box2):
		print("C NOT MEASURED: the scene built no second box")
	else:
		var fed0 := int(box2._sel_fed)
		var ticks0 := int(box2._ticks_done)
		box2.type = 8
		box2._clock = -1000000000.0
		await _frames(40)
		var fed := int(box2._sel_fed) - fed0
		var ticks := int(box2._ticks_done) - ticks0
		print("TYPE89 forced=8 ticks=%d fed=%d" % [ticks, fed])
		_check("C1 a pumped tick reaches the type 8/9 selection branch", fed > 0, "fed=%d ticks=%d" % [fed, ticks])
	# A VERDICT THAT CANNOT GO RED IS NOT A VERDICT (2026-12-19). --red-selftest=1 makes one check fail on purpose,
	# so a reader can see the rig exit 1 and know the number it prints is wired to the code a runner acts on. It is a
	# self-test of the verdict, not of a card: without it, "5/5 green" is a claim nobody has ever seen contradicted.
	if _arg("red-selftest", "0") == "1":
		_check("SELFTEST this check is false on purpose, so the rig must exit 1", false)
	print("== DIALOG PUMP freeze=%s checks=%d failed=%d" % [str(freeze), _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
