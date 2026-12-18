extends Node
## Cell: the PC side of the deck-code dialog after the touch fix.
##
## HE ASKED «اوعى تكون مسيت الpc». The patch changed the dialog's SYNTHETIC click - the one it
## injects for a finger - and this cell measures the other side of the same dialog: a desktop
## arrangement, a real mouse (device 0, no touch emulation, no platform_touch meta), and the
## pointer the duel draws for a mouse.
##
## THREE THINGS ARE MEASURED, all on the same real click:
##   D1  the click lands on the field: the LineEdit under the mouse takes focus.
##   D2  the PC pointer is still drawn: the real duel_cursor_visual, started in the state a PC
##       starts it in (show_pointer true, visible true), is still on after the click.
##   D3  the click is NOT touch-derived: the press the tree receives carries no platform_touch
##       meta, so the desktop path never goes through the dialog's synthetic click.
##
##   xvfb-run -a -s "-screen 0 1700x1000x24" godot --path game \
##     res://tests/deck_code_desktop_cell.tscn

var _fails := 0
var _checks := 0
var _stub: Node2D
var _dlg: CanvasLayer
var _cursor: Node2D
var _presses: Array = []


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s  %s" % ["PASS" if ok else "FAIL", label, detail])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


class Recorder extends Node:
	var presses: Array = []

	func _input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			presses.append({
				"pos": event.position,
				"device": event.device,
				"platform_touch": event.has_meta("platform_touch"),
			})


func _run() -> void:
	await _frames(6)
	# THE DESKTOP ARRANGEMENT: no display-mode wrap, the screen sits straight in the root canvas,
	# which is what the game does on a PC.
	get_window().size = Vector2i(1600, 900)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	await _frames(6)

	var recorder := Recorder.new()
	recorder.name = "Recorder"
	get_tree().root.add_child(recorder)
	await _frames(2)

	_stub = load("res://tests/touch_code_dialog_stub.gd").new()
	_stub.name = "StubScreen"
	get_tree().root.add_child(_stub)
	Game._screen = _stub
	Game._screen_host = null
	await _frames(6)
	_check("set-up: the screen is hosted in the root canvas, as on a PC",
			_stub.get_viewport() == get_tree().root, str(_stub.get_viewport()))

	# The pointer the duel draws for a mouse, in the state a PC starts it in.
	_cursor = load("res://scenes/duel/duel_cursor_visual.gd").new()
	_cursor.show_pointer = true
	_cursor.visible = true
	_stub.add_child(_cursor)
	await _frames(4)
	_check("set-up: the PC pointer starts drawn", bool(_cursor.show_pointer) and bool(_cursor.visible),
			"show_pointer=%s visible=%s" % [_cursor.show_pointer, _cursor.visible])

	_dlg = load("res://scenes/deck_editor/deck_code_dialog.gd").new()
	_dlg.setup("save", "ديك جديد 1")
	_stub.add_child(_dlg)
	await _frames(8)
	var code_edit: LineEdit = _dlg._code_edit
	_check("set-up: the code field exists", code_edit != null)
	if code_edit == null:
		print("DESKTOP CELL fails=%d checks=%d" % [_fails, _checks])
		get_tree().quit(1)
		return

	# Where the field is DRAWN, in window pixels.
	var rect := code_edit.get_global_rect()
	# CANVAS -> WINDOW: the base viewport is 800x600 and the window is 1600x900, so a canvas point is
	# not a mouse point. The final transform is what the engine applies to the pointer.
	var at: Vector2 = get_viewport().get_final_transform() * (rect.position + rect.size * 0.5)
	print("FIELD code_edit rect=%s click_at=%s" % [rect, at])

	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	await _frames(2)

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	press.global_position = at
	press.device = 0
	Input.parse_input_event(press)
	await _frames(2)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = at
	release.global_position = at
	release.device = 0
	Input.parse_input_event(release)
	await _frames(4)

	_check("D1: a real mouse click on the code field gives it focus", code_edit.has_focus(),
			"has_focus=%s" % code_edit.has_focus())

	var seen: Array = recorder.presses
	_check("D1b: the tree received the press", seen.size() >= 1, "presses=%d" % seen.size())
	if seen.size() >= 1:
		var p: Dictionary = seen[0]
		# The engine delivers the pointer in CANVAS coordinates (the 800x600 base), not window pixels:
		# 533 canvas is 800 window at the 1.5 stretch this window has.
		var d: float = (p["pos"] as Vector2).distance_to(rect.get_center())
		_check("D1c: it arrived where the mouse was", d <= 2.0, "miss=%.1fpx" % d)
		_check("D3: it is not touch-derived", int(p["device"]) != -1 and not bool(p["platform_touch"]),
				"device=%s platform_touch=%s" % [p["device"], p["platform_touch"]])

	_check("D2: the PC pointer is still drawn after the click",
			bool(_cursor.show_pointer) and bool(_cursor.visible),
			"show_pointer=%s visible=%s" % [_cursor.show_pointer, _cursor.visible])

	print("DESKTOP CELL fails=%d checks=%d" % [_fails, _checks])
	get_tree().quit(0 if _fails == 0 else 1)


func _ready() -> void:
	call_deferred("_run")
