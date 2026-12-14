extends Node
## Cell: the duel dialog box repaints only when what it draws changed.
##
## WHY: duel_dialog_window._process ended with an unconditional queue_redraw() on the box, the icon
## layer and the add layer. With a box open and quiet - which is most of a duel, a prompt sits
## waiting for the player - every display frame repainted the whole box: frame, text, buttons,
## option rows, cards and icons. That is the same shape already ordered fixed in
## deck_editor.gd:2706-2707 (an unconditional redraw at the end of _process), and the same gate is
## applied here: repaint when something the drawing reads actually moved, or while a value is
## moving BETWEEN ticks, where the per-frame repaint is what smooths it.
##
## WHAT IT ASSERTS
##   OPEN    while the box opens (_t counting down 0x100 -> 0) it repaints on every frame.
##   IDLE    with the box settled, a 120-frame window repaints no more often than the mouse moved.
##           This is the must-fail arm: without the gate it repaints once per frame (120/120).
##           The mouse is measured rather than assumed still, because the X pointer keeps moving
##           for a moment after the window opens and a moving pointer is a real reason to repaint.
##   CHANGE  new text and a new height, the way a new page arrives, repaint on the next frame.
##   HOVER   a motion over the OK button repaints and sets _hover to that button.
##   PRESS   _feedback counting down repaints every frame (the button's press animation).
##   ANSWER  a press and a release on the button still answer with its value: the gate must not
##           eat input.
##
## HOW THE BOX IS BUILT: directly, not through setup(). setup() takes a Duel, and a Duel needs the
## engine image (--data); the code under test is _process, not setup, and everything _draw() reads
## is set the same way setup() sets it. The node, its items, the add layer and its material are
## built exactly as setup() builds them (duel_dialog_window.gd:208-214).
##
## RUN (needs a display: the draws counted are real canvas redraws)
##   xvfb-run -a <godot> --path game res://tests/duel_dialog_redraw_cell.tscn
## Exits 1 on any failure.

const WINDOW := preload("res://scenes/duel/duel_dialog_window.gd")
const IDLE_FRAMES := 120
const IDLE_SLACK := 2

var _fails := 0
var _draws := 0
var _answered: Array[int] = []
var _pointer_pos := Vector2(-1000, -1000)
var _box: Node2D
var _tracking := false
var _idle_draws := 0
var _idle_ptr_moves := 0
var _last_ptr := Vector2.ZERO


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1


func _answer_dialog(value: int) -> void:
	_answered.append(value)


func _dialog_gone(_w: Node) -> void:
	pass


func _hit_card(_p: Vector2) -> Dictionary:
	return {}


func _refresh_cursor(_force := false) -> void:
	pass


func _build_box() -> Node2D:
	var w: Node2D = WINDOW.new()
	w.scene = self
	w.game = "yugi"
	w.type = 1
	w.data = {"type": 1, "buttons": 2}
	w._text = "Would you like to save the duel as replay data?"
	w._text_height = 26
	w._height = 91
	w._build_items()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	w._add_layer.material = add
	w.add_child(w._add_layer)
	w._add_layer.draw.connect(w._draw_add)
	add_child(w)
	w.draw.connect(func() -> void:
		_draws += 1
		if _tracking: _idle_draws += 1)
	return w


func _process(_delta: float) -> void:
	if not _tracking or _box == null or not is_instance_valid(_box):
		return
	var pointer: Vector2 = _box._pointer
	if pointer != _last_ptr:
		_idle_ptr_moves += 1
		_last_ptr = pointer


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_box = _build_box()
	await _frames(2)

	# OPEN: eight ticks of _t counting down, repainting every frame.
	_box._t = 0x100
	_draws = 0
	var open_frames := 0
	while int(_box._t) != 0 and open_frames < 400:
		await get_tree().process_frame
		open_frames += 1
	_check("OPEN the opening repaints on every frame", _draws >= open_frames * 8 / 10,
		"%d draws over %d frames" % [_draws, open_frames])

	# IDLE: settled, and nothing changes except the pointer, which is measured, not assumed.
	# The box glides the pointer to the button when it finishes opening (the original moves the
	# real cursor); that is a real reason to repaint, so the idle window starts after it lands.
	var glide_frames := 0
	while not _box._glide.is_empty() and glide_frames < 200:
		await get_tree().process_frame
		glide_frames += 1
	await _frames(6)
	_idle_draws = 0
	_idle_ptr_moves = 0
	_last_ptr = _box._pointer
	_tracking = true
	await _frames(IDLE_FRAMES)
	_tracking = false
	print("IDLE %d draws, %d pointer moves over %d frames" % [_idle_draws, _idle_ptr_moves, IDLE_FRAMES])
	_check("IDLE a settled box repaints no more often than the mouse moved",
		_idle_draws <= _idle_ptr_moves + IDLE_SLACK,
		"%d draws, %d pointer moves, %d frames" % [_idle_draws, _idle_ptr_moves, IDLE_FRAMES])

	# CHANGE: a new page of text and its height.
	_draws = 0
	_box._text = "Your opponent's turn."
	_box._text_height = 13
	_box._height = 78
	await _frames(3)
	_check("CHANGE new text and height repaint", _draws >= 1, "%d draws" % _draws)

	# HOVER: the box's own input handler, over the OK button.
	_draws = 0
	var ok_at := Vector2(_box.CENTER.x, _box.bottom_y() - 19)
	var motion := InputEventMouseMotion.new()
	motion.position = ok_at
	motion.global_position = ok_at
	_box._input(motion)
	await _frames(3)
	_check("HOVER motion over the button repaints and sets the hover",
		_draws >= 1 and int(_box._hover) >= 0, "%d draws, hover=%d" % [_draws, int(_box._hover)])

	# PRESS: the feedback counter, held above zero so the arm does not answer and close the box.
	_draws = 0
	_box._feedback = 1000
	_box._feedback_item = 0
	await _frames(12)
	_check("PRESS the press feedback repaints while it counts down", _draws >= 6, "%d draws over 12 frames" % _draws)
	_box._feedback = 0
	_box._feedback_item = -1
	await _frames(2)

	# ANSWER: the same press path still answers.
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = ok_at
	down.global_position = ok_at
	_box._input(down)
	await _frames(2)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = ok_at
	up.global_position = ok_at
	_box._input(up)
	# The button answers when its press feedback finishes counting down (four ticks), not on the
	# release itself, so this waits past the feedback. The box closes and frees itself when it
	# answers, so nothing here touches it afterwards.
	await _frames(20)
	_check("ANSWER a press and release on the button still answers", _answered.size() >= 1,
		"answered=%s" % str(_answered))

	print("RESULT %s fails=%d" % ["GREEN" if _fails == 0 else "RED", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
