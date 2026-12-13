extends Node
## Gesture-intent proof for the card list touch path (core/mobile_pointer.gd) on real InputEventScreenTouch /
## InputEventScreenDrag events. Run:
##   xvfb-run -a godot --path game res://tests/tap_intent/tap_intent_test.tscn -- --mobile-controls=true
## A press that does not move the list selects the card under the PRESS, wherever the finger ends; a press that
## moves the list scrolls it and selects nothing. Exit code 1 on any failed check.
##
## CONTRACT CHANGED 13 Dec, arm 5, on the owner's decision: it used to assert that a 17 px move "selects
## nothing", i.e. it wrote the pointer's TAP_SLOP boundary down as the gesture boundary. The list only moves in
## 32 px steps, so between 16 and 31 px the list did not move AND the tap was thrown away - the gesture did
## nothing at all, which is the deck-editor defect reported on 13 Dec (a tap on a card that only worked the
## second time). Arm 5 now asserts that a drift inside the list's own step still taps; arm 3, a drag that does
## move the list, is its control. Do not "restore" the old assertion: it is the defect written down as a rule.
const Stub := preload("res://tests/tap_intent/deck_editor.gd")
var _fails := 0
var _stub: Node2D
var _mp: CanvasLayer

func _ready() -> void:
	_run.call_deferred()

func _check(name: String, ok: bool, detail := "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])
	if not ok: _fails += 1

func _touch(pos: Vector2, pressed: bool, idx := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	_mp._input(e)   # same entry the engine uses for touch (REFERENCE H16): straight into mobile_pointer._input

func _drag(pos: Vector2, rel: Vector2, idx := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	e.relative = rel
	_mp._input(e)   # same entry the engine uses for touch (REFERENCE H16): straight into mobile_pointer._input

func _frames(n := 3) -> void:
	for i in n: await get_tree().process_frame

## One finger path: press at path[0], drag through the rest, lift at the last point.
func _gesture(path: Array) -> void:
	_touch(path[0], true)
	await _frames()
	if OS.get_cmdline_user_args().has("--dbg"): print("  after press: finger=%d active=%s deck_touch=%s kind=%s card=%s" % [_mp._finger, _mp._touch_active, _mp._deck_touch, _mp._scroll_kind, _mp._touch_card])
	for i in range(1, path.size()):
		_drag(path[i], path[i] - path[i - 1])
		await _frames(1)
	_touch(path[path.size() - 1], false)
	await _frames(12)

func _reset() -> void:
	_stub.taps.clear()
	_stub.mouse_events.clear()
	_stub._trunk_scroll = 0
	_mp.cancel()

## The duel pick list (list window with a scroll bar) goes through the same handler: same rule.
func _run_list() -> void:
	_stub.queue_free()
	var duel: Node2D = preload("res://tests/tap_intent/normal_duel.gd").new()
	Game._screen = duel
	add_child(duel)
	await _frames()
	var lw = duel._list_window
	var at := Vector2(400, 300)
	_mp.cancel()
	duel.mouse_events.clear()
	await _gesture([at])
	var presses: Array = duel.mouse_events.filter(func(e): return e.pressed)
	_check("list: tap presses once at the press point", presses.size() == 1 and presses[0].position.distance_to(at) < 1.0, str(presses.size()))
	_mp.cancel()
	duel.mouse_events.clear()
	await _gesture([Vector2(400, 300), Vector2(392, 305), Vector2(404, 309)])
	presses = duel.mouse_events.filter(func(e): return e.pressed)
	_check("list: 12 px jitter still presses at the PRESS point", presses.size() == 1 and presses[0].position.distance_to(at) < 1.0, str(presses.map(func(e): return e.position)))
	_mp.cancel()
	duel.mouse_events.clear()
	lw.row = 0
	await _gesture([Vector2(520, 300), Vector2(480, 300), Vector2(400, 300), Vector2(300, 300), Vector2(250, 300)])
	_check("list: horizontal drag over cards presses nothing", duel.mouse_events.is_empty(), str(duel.mouse_events.size()))
	_check("list: horizontal drag scrolled the rows", lw.row != 0, "row=%d" % lw.row)

func _run() -> void:
	for i in 10: await get_tree().process_frame
	_mp = Game._mobile_pointer
	if not is_instance_valid(_mp):
		print("FAIL  no mobile pointer (pass --mobile-controls=true)")
		get_tree().quit(1)
		return
	_stub = Stub.new()
	Game._screen = _stub
	add_child(_stub)
	await _frames()
	print("transform probe: ", _mp._scene_point(Vector2(740, 100)), " screen=", Game._screen, " path=", _mp._screen_script_path(), " root_dialog=", Game.has_active_root_dialog(), " hit=", _stub._hit_at(Vector2(740,100)))
	var card_a := Vector2(740, 100)   # row 1
	var card_c := Vector2(740, 180)   # row 3

	# 1. deliberate short tap selects the pressed card.
	_reset()
	await _gesture([card_a])
	_check("tap selects", _stub.taps.size() == 1 and _stub.taps[0]["at"].distance_to(card_a) < 1.0 and _stub.taps[0]["key"] == -2, str(_stub.taps))

	# 2. tap with jitter inside the slop (finger rolls 12 px onto the next card) selects the card that was PRESSED.
	_reset()
	await _gesture([Vector2(740, 138), Vector2(740, 143), Vector2(740, 150)])
	var ok2: bool = _stub.taps.size() == 1 and int(_stub.taps[0]["key"]) == -2
	_check("tap with 12 px roll selects the pressed card (row 1), not the card under the lift", ok2, str(_stub.taps))

	# 3. touch drag well past the slop, lifting over another card: scrolls, selects nothing.
	_reset()
	await _gesture([card_a, Vector2(740, 120), Vector2(740, 150), Vector2(740, 180), Vector2(740, 260), card_c])
	_check("vertical touch drag selects nothing", _stub.taps.is_empty(), str(_stub.taps))
	_check("vertical touch drag scrolled the list", _stub._trunk_scroll > 0, "scroll=%d" % _stub._trunk_scroll)
	_check("vertical touch drag pressed no synthetic mouse button", _stub.mouse_events.is_empty(), str(_stub.mouse_events.size()))

	# 4. drag that ends back where it started (out past the slop and returned): still a scroll, not a tap.
	_reset()
	await _gesture([card_a, Vector2(740, 140), Vector2(740, 170), Vector2(740, 120), card_a])
	_check("out-and-back drag selects nothing", _stub.taps.is_empty(), str(_stub.taps))

	# 5. a drift inside the list's own step (17 px, and 15 px): the list never moves, so the press is
	#    still a tap on the card it went down on. The control for this arm is arm 3: a drift that DOES
	#    move the list selects nothing. Before 13 Dec anything past TAP_SLOP counted as a scroll while
	#    the list only moves in 32 px steps, so 16..31 px scrolled nothing AND selected nothing - the
	#    tap disappeared with no feedback, which is what the user reported on the deck editor.
	_reset()
	await _gesture([card_a, Vector2(740, 117), Vector2(740, 117)])
	_check("17 px move still taps (the list never moved)", _stub.taps.size() == 1, str(_stub.taps))
	_reset()
	await _gesture([card_a, Vector2(740, 115), Vector2(740, 115)])
	_check("15 px move still taps", _stub.taps.size() == 1, str(_stub.taps))

	await _run_list()
	print("== %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
