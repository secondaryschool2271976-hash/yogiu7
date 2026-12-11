extends Node
## Does the launcher settings panel's tooltip track its rows without throwing?
## Run: xvfb-run -a godot --path game res://tests/launcher_tooltip_probe.tscn -- --size=1152x648
##
## Pass 1 drives the real input path: the real launcher, the real settings panel, and real
## InputEventMouseMotion events through Input.parse_input_event over the label area of each slider row -
## the point that makes _hit answer "panel" and sends _track_tooltip into its row loop, which is where the
## panel threw "Out of bounds get index '2'" at launcher_controls.gd:1017 before the fix. A row that throws
## aborts _track_tooltip, so its key stays whatever the previous row set: the per-row line is the assertion.
## Pass 2 calls _track_tooltip directly for every settings row (sliders and selectors) to check the row -> key
## mapping itself, independent of how a given harness delivers motion events.
## Exits non-zero when a row resolves the wrong key.

var _menu: Node
var _controls: Node
var _size := Vector2i(1152, 648)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
	if _size != Vector2i.ZERO:
		DisplayServer.window_set_size(_size)
		get_tree().root.size = _size
	_menu = load("res://scenes/launcher/launcher.gd").new()
	add_child(_menu)
	Game._screen = _menu
	_run.call_deferred()


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


## Injects the window-space position for a point in the controls node's local space, which is what _input
## undoes with get_global_transform_with_canvas().affine_inverse().
func _move_to(pos: Vector2) -> void:
	var win: Vector2 = _controls.get_global_transform_with_canvas() * pos
	var mv := InputEventMouseMotion.new()
	mv.position = win
	mv.global_position = win
	mv.button_mask = 0
	Input.parse_input_event(mv)
	await _frames(3)


func _row_point(row: int) -> Vector2:
	var r: Rect2 = _controls.call("_row_rect", row)
	# The label area of the row, left of its control box: _hit answers "panel" there.
	return Vector2(r.position.x + 30.0, r.get_center().y)


func _run() -> void:
	await get_tree().create_timer(2.5).timeout
	var controls: Variant = _menu.get("_controls")
	var footer: Variant = _menu.get("_release_footer")
	if footer != null and footer._dialog.visible:
		footer._dialog.hide()
		await _frames(2)
	if controls == null:
		print("TOOLTIP !! no launcher controls")
		get_tree().quit(1)
		return
	_controls = controls
	controls._open_panel(true)
	await _frames(4)
	var sliders: Array = controls.get("SLIDER_KEYS")
	var opts: Array = controls.get("OPTION_KEYS")
	var want: Array = sliders.duplicate()
	want.append_array(opts)
	print("TOOLTIP panel_open=%s sliders=%d rows=%d" % [str(bool(controls.get("panel_open"))), sliders.size(), want.size()])

	var bad := 0
	# Pass 1: real motion over the slider rows, the rows whose label area used to throw.
	for row in sliders.size():
		var pt := _row_point(row)
		await _move_to(pt)
		await get_tree().create_timer(0.7).timeout
		await _frames(2)
		var got: String = str(controls.get("_tip_key"))
		var ok: bool = got == str(want[row])
		if not ok:
			bad += 1
		print("TOOLTIP motion row=%d hit=%s tip_key=%s want=%s key_ok=%s text=%s" % [row, str(controls.call("_hit", pt)), got, str(want[row]), str(ok), str(controls.call("_tooltip_text"))])

	# Pass 2: the mapping itself, every row, called directly.
	var blank: Array = []
	for row in want.size():
		controls.call("_track_tooltip", _row_point(row))
		await _frames(2)
		var got2: String = str(controls.get("_tip_key"))
		var ok2: bool = got2 == str(want[row])
		if not ok2:
			bad += 1
		await get_tree().create_timer(0.7).timeout
		await _frames(2)
		var text2: String = str(controls.call("_tooltip_text"))
		if text2.is_empty():
			blank.append(str(want[row]))
		print("TOOLTIP direct row=%d tip_key=%s want=%s key_ok=%s text=%s" % [row, got2, str(want[row]), str(ok2), text2])

	print("TOOLTIP VERDICT rows_with_wrong_key=%d rows_with_blank_text=%s" % [bad, str(blank)])
	await _frames(2)
	get_tree().quit(0 if bad == 0 else 1)
