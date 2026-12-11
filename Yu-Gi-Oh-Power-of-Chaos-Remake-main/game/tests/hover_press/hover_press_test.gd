extends Node
## One tap on the last hand card must be enough.
##
## The board reads the object under a click from _hover_card (normal_duel._hover_input ->
## Duel.set_frame_input). Until this cell was written, _hover_card was refreshed only by
## InputEventMouseMotion (scenes/duel/replay_viewer.gd:748), so a press that arrives with no
## motion before it - a finger's first event, or a click synthesised at the tap point - was
## delivered to the engine as a click on nothing, and the same card had to be tapped twice.
##
## The cell drives the REAL board script (hit boxes, _hover_card, _input) through the real
## input pipeline. It does not need the original game data, which this sandbox does not have.
##
##   xvfb-run -a godot --path game res://tests/hover_press/hover_press_test.tscn
## Exit code 1 on any failed check.

const Viewer := preload("res://tests/hover_press/hover_viewer.gd")

class FakeDuel extends Duel:
	func _init() -> void:
		pass

var _fails := 0
var _checks := 0
var _board: Node2D
var _hand: Array[Vector2] = []
var _last_i := 0

func _ready() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])

## Canvas point -> window pixels. The board's hit boxes are in the 800x600 canvas; the window is
## 1200x900 by default and stretched with aspect keep, so a raw canvas point lands elsewhere on any
## box that is not forced to 800x600.
func _window(at: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * at

func _press(at: Vector2) -> void:
	print("CLICK press canvas_at=%s window_at=%s window=%s" % [at, _window(at), get_viewport().get_visible_rect().size])
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = _window(at)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(e)

func _release(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = false
	e.position = _window(at)
	e.global_position = e.position
	get_viewport().push_input(e)

func _motion(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = _window(at)
	e.global_position = e.position
	get_viewport().push_input(e)

## The object the engine is handed for the frame: p, location and index of the card under the click.
func _under_click() -> String:
	if _board._hover_card.is_empty():
		return ""
	return "%d:%d:%d" % [int(_board._hover_card["p"]), int(_board._hover_card["loc"]), int(_board._hover_card["i"])]

func _expected(i: int) -> String:
	return "0:11:%d" % i

## A hand of three cards laid out as the board draws it; the last one is where a player's thumb
## lands, and _hit_card tests it first because it is drawn last.
func _new_board() -> void:
	if _board != null and is_instance_valid(_board):
		_board.queue_free()
		await _frames(2)
	_board = Viewer.new()
	add_child(_board)
	await _frames(2)
	_board._duel = FakeDuel.new()
	_hand.clear()
	for i in 3:
		var center := Vector2(400 + (i - 1) * 70, 520)
		_hand.append(center)
		_board._register_card(center, Vector2(64, 88), 0, 11, i, 1000 + i, true)
	_last_i = 2

func _run() -> void:
	await _frames(5)

	# 1. THE COMPLAINT: one press on the last hand card, with no motion before it.
	await _new_board()
	_board._hover_card.clear()
	_press(_hand[_last_i])
	await _frames(3)
	_check("one press on the last hand card names it under the click",
			_under_click() == _expected(_last_i),
			"under_click=%s want=%s" % [_under_click(), _expected(_last_i)])
	_check("the press itself recorded the pointer and the button",
			_board._pointer_pos.distance_to(_hand[_last_i]) < 2.0 and _board._pointer_pressed,
			"pos=%s pressed=%s" % [_board._pointer_pos, str(_board._pointer_pressed)])
	# 5. No second tap: the object is still there on the following frames.
	await _frames(5)
	_check("the card stays under the click without a second tap",
			_under_click() == _expected(_last_i), "under_click=%s" % _under_click())
	_release(_hand[_last_i])
	await _frames(2)

	# 2. A press on empty board names nothing: the fix must not invent an object.
	await _new_board()
	_board._hover_card.clear()
	var empty := Vector2(120, 200)
	_press(empty)
	await _frames(3)
	_check("a press on empty board names nothing", _under_click() == "", "under_click=%s" % _under_click())
	_release(empty)
	await _frames(2)

	# 3. A press on another hand card names that one, not the last.
	await _new_board()
	_board._hover_card.clear()
	_press(_hand[0])
	await _frames(3)
	_check("a press on the first hand card names the first card",
			_under_click() == _expected(0), "under_click=%s" % _under_click())
	_release(_hand[0])
	await _frames(2)

	# 4. The mouse path is unchanged: motion then press names the same card.
	await _new_board()
	_board._hover_card.clear()
	_motion(_hand[_last_i])
	await _frames(2)
	_press(_hand[_last_i])
	await _frames(3)
	_check("motion then press names the same card (mouse path unchanged)",
			_under_click() == _expected(_last_i), "under_click=%s" % _under_click())
	_release(_hand[_last_i])
	await _frames(2)

	print("HOVERPRESS %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
