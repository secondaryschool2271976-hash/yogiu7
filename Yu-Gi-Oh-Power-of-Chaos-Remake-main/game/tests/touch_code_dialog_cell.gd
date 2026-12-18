extends Node
## Cell: a tap on the deck-code dialog ("حفظ الديك الحالي" / "استرداد بالكود") where the phone
## really puts it.
##
## THE ARRANGEMENT IS HIS PHONE'S, not a convenient one: landscape (2400x1080), display mode
## "balanced" - the phone default - so Game.goto wraps the screen in scenes/duel/duel_margins.gd
## and the screen lives in an 800x600 SubViewport placed inside the root canvas. The touch is a
## real InputEventScreenTouch at WINDOW pixels, which is what Android's display server feeds.
##
## TWO THINGS ARE MEASURED, both on the same tap:
##   A  where the tap lands: the dialog's own hit test (a Button) and the synthetic click it
##      injects for a LineEdit (deck_code_dialog.gd `_press_mouse`). The injected click is read
##      back at the point the engine delivers it to the tree, and compared with where the field
##      is DRAWN on screen (a screenshot pixel, not a transform this cell trusts).
##   B  whether the tap makes the game draw a desktop pointer: the real
##      scenes/duel/duel_cursor_visual.gd, started in the state a phone starts it in
##      (show_pointer false), is asked whether it turned itself on.
##
##   xvfb-run -a -s "-screen 0 2500x1200x24" godot --path game \
##     res://tests/touch_code_dialog_cell.tscn -- --mobile-controls=true --data=<pack>

var _fails := 0
var _checks := 0
var _stub: Node2D
var _host: Node
var _dlg: CanvasLayer
var _cursor: Node2D
var _submitted := false
var _cancelled := false
var _clicks: Array = []          # root-canvas points the tree received as mouse presses
var _touches: Array = []         # root-canvas points the tree received as touches
var _probe: Node


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(label: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s  %s" % ["PASS" if ok else "FAIL", label, detail])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Records what the tree is handed, in the root canvas space the game's own screens use.
class Marker extends Node2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	func _draw() -> void:
		draw_circle(a, 12, Color(0, 1, 0, 0.85))
		draw_arc(a, 16, 0, TAU, 32, Color(0, 1, 0), 3, true)
		draw_line(b - Vector2(18, 0), b + Vector2(18, 0), Color(1, 0, 0), 3)
		draw_line(b - Vector2(0, 18), b + Vector2(0, 18), Color(1, 0, 0), 3)


class Recorder extends Node:
	var clicks: Array = []
	var touches: Array = []
	func _input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			clicks.append({"pos": event.position, "platform_touch": bool(event.get_meta("platform_touch", false)), "device": event.device})
		elif event is InputEventScreenTouch and event.pressed:
			touches.append(event.position)


func _ready() -> void:
	_run.call_deferred()


func _touch(window_point: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.pressed = pressed
		ev.position = window_point
		Input.parse_input_event(ev)
		await _frames(3)
	await _frames(4)


## Where a duel-native point (800x600) is DRAWN, in window pixels: the game's own composition of
## the duel container and the root stretch, which is the map the OS's touch coordinates are in.
func _window_point(duel_point: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * _host.duel_transform() * duel_point


func _root_point(duel_point: Vector2) -> Vector2:
	return _host.duel_transform() * duel_point


func _pixel_at(window_point: Vector2) -> Color:
	var img: Image = get_tree().root.get_texture().get_image()
	var p := Vector2i(window_point.round())
	if img == null or p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height():
		return Color(0, 0, 0, 0)
	return img.get_pixel(p.x, p.y)


func _shot(finger_root: Vector2, landed_root: Vector2) -> void:
	var path := _arg("shot")
	if path == "":
		return
	await RenderingServer.frame_post_draw
	var shot: Image = get_tree().root.get_texture().get_image()
	var img := Image.create(shot.get_width(), shot.get_height(), false, Image.FORMAT_RGBA8)
	img.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i.ZERO)
	var ft := get_tree().root.get_final_transform()
	var finger: Vector2i = Vector2i((ft * finger_root).round())
	var landed: Vector2i = Vector2i((ft * landed_root).round())
	_mark(img, finger, Color(0, 1, 0), true)
	_mark(img, landed, Color(1, 0, 0), false)
	print("READBACK finger=%s landed=%s datahash=%d" % [img.get_pixel(finger.x + 18, finger.y), img.get_pixel(landed.x, landed.y), hash(img.get_data())])
	var err: int = img.save_png(path)
	print("SHOT %s err=%d size=%s  finger(green)=%s click(red)=%s" % [path, err, img.get_size(), finger, landed])
	# The game process does not share this box's /tmp with the caller (measured: the file's sha256
	# inside the game and from the shell differ), so the frame also travels as text.
	print("SHOTB64 " + Marshalls.raw_to_base64(img.save_png_to_buffer()))


## Ring for the finger, cross for where the injected click arrived. Drawn into the captured
## image, so the evidence is the pixels and not a node that may not have rendered yet.
func _mark(img: Image, at: Vector2i, colour: Color, ring: bool) -> void:
	for dy in range(-22, 23):
		for dx in range(-22, 23):
			var d := Vector2(dx, dy).length()
			var on := (absf(d - 18.0) <= 2.5) if ring else (absf(dx) <= 1.5 and absf(dy) <= 20) or (absf(dy) <= 1.5 and absf(dx) <= 20)
			if not on:
				continue
			var p := at + Vector2i(dx, dy)
			if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
				img.set_pixel(p.x, p.y, colour)


## The patch notice, built the way autoload/patch_boot.gd:174-177 builds it: a full-rect Control
## with MOUSE_FILTER_STOP on a CanvasLayer at layer 200 over the root. A 0-size stub would absorb
## nothing and the arm would measure the stub instead of the gate.
func _fake_notice() -> Control:
	var layer := CanvasLayer.new()
	layer.layer = 200
	get_tree().root.add_child(layer)
	var notice := Control.new()
	notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notice.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(notice)
	PatchBoot._dialog = notice
	return notice


func _run() -> void:
	await _frames(6)
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	get_window().size = Vector2i(2400, 1080)
	await _frames(6)
	print("WINDOW %s  root_final=%s  visible=%s" % [DisplayServer.window_get_size(),
			get_tree().root.get_final_transform(), get_tree().root.get_visible_rect()])

	var recorder := Recorder.new()
	recorder.name = "Recorder"
	get_tree().root.add_child(recorder)
	_probe = recorder

	_stub = load("res://tests/touch_code_dialog_stub.gd").new()
	_stub.name = "StubScreen"
	_host = load("res://scenes/duel/duel_margins.gd").new(_stub)
	get_tree().root.add_child(_host)
	Game._screen = _stub
	Game._screen_host = _host
	await _frames(8)
	print("HOST duel_transform=%s  container=%s" % [_host.duel_transform(), _host._container.get_global_transform_with_canvas()])
	_check("set-up: the screen is hosted in the duel's SubViewport, as on the phone",
			_stub.get_viewport() != get_tree().root, str(_stub.get_viewport()))

	# The hand pointer the deck editor owns, in the state a phone starts it in.
	_cursor = load("res://scenes/duel/duel_cursor_visual.gd").new()
	_cursor.show_pointer = false
	_cursor.visible = false
	_stub.add_child(_cursor)

	_dlg = load("res://scenes/deck_editor/deck_code_dialog.gd").new()
	_dlg.setup("save", "ديك جديد 1")
	_dlg.submitted.connect(func(_n: String, _c: String) -> void:
		_submitted = true
		print("SUBMITTED from stack: %s" % [get_stack().slice(0, 6)]))
	_dlg.cancelled.connect(func() -> void: _cancelled = true)
	_stub._modal = _dlg
	_stub.add_child(_dlg)
	await _frames(8)
	_check("set-up: the dialog is open and is the screen's modal", _dlg.is_inside_tree() and _stub._modal == _dlg)

	var confirm: Button = _dlg._confirm
	var name_edit: LineEdit = _dlg._name_edit
	var code_edit: LineEdit = _dlg._code_edit
	_check("set-up: both fields exist in save mode", name_edit != null and code_edit != null)

	# ---- A1: the drawn position of the confirm button, from pixels ----
	var confirm_duel: Vector2 = confirm.get_global_rect().get_center()
	var confirm_win := _window_point(confirm_duel)
	var confirm_px := _pixel_at(confirm_win)
	var green := Color(0.10, 0.52, 0.34)
	print("CONFIRM duel=%s win=%s px=%s" % [confirm_duel, confirm_win, confirm_px])
	var d := Vector3(confirm_px.r - green.r, confirm_px.g - green.g, confirm_px.b - green.b).length()
	_check("A1: the confirm button's computed window point is on the button's own green", d < 0.16,
			"px=%s want~%s delta=%.3f" % [confirm_px, green, d])

	# ---- A2: a touch where the button is drawn must press it ----
	await _touch(confirm_win)
	_check("A2: a touch on the button presses the button", _submitted, "submitted=%s cancelled=%s" % [_submitted, _cancelled])
	# The dialog marks itself done when it submits; the cell is not testing that, so it re-arms it.
	_dlg._done = false
	_submitted = false
	print("TOUCHES %s" % [(_probe.touches as Array)])

	# ---- B1/A3: a touch on the name field ----
	var field_duel: Vector2 = name_edit.get_global_rect().get_center()
	var field_win := _window_point(field_duel)
	var field_root := _root_point(field_duel)
	var before_clicks := (_probe.clicks as Array).size()
	_cursor.show_pointer = false
	_cursor.visible = false
	_dlg._name_edit.grab_focus()
	await _frames(2)
	await _touch(field_win)
	var clicks: Array = _probe.clicks
	var injected: Dictionary = clicks[before_clicks] if clicks.size() > before_clicks else {}
	print("FIELD duel=%s win=%s root=%s" % [field_duel, field_win, field_root])
	print("INJECTED click=%s" % [injected])
	_check("A3: the tap on the field injects exactly one click", clicks.size() > before_clicks, "n=%d" % (clicks.size() - before_clicks))
	if not injected.is_empty():
		var landed: Vector2 = injected["pos"]
		var miss := landed.distance_to(field_root)
		_check("A4: the injected click lands where the finger is", miss <= 2.0,
				"landed=%s finger=%s miss=%.1f px" % [landed, field_root, miss])
		await _shot(field_root, landed)

	# ---- B2: the tap must not make the game draw a desktop pointer ----
	_check("B1: the tap does not switch the desktop pointer on", not bool(_cursor.show_pointer) and not bool(_cursor.visible),
			"show_pointer=%s visible=%s" % [str(_cursor.show_pointer), str(_cursor.visible)])
	if not injected.is_empty():
		_check("B2: the injected click is marked as touch-derived, like every other synthetic one",
				bool(injected["platform_touch"]) and int(injected["device"]) == InputEvent.DEVICE_ID_EMULATION,
				"platform_touch=%s device=%s" % [str(injected["platform_touch"]), str(injected["device"])])

	# ---- C0: the same button, in the PHONE arrangement, with a root dialog up
	# (Game.has_active_root_dialog() true). mobile_pointer._scene_point() answers the raw
	# root-canvas point while that gate is open, so the dialog's own hit test compares root-canvas
	# coordinates against its 800x600 rects: the press lands on another control.
	var notice0 := _fake_notice()
	await _frames(3)
	print("GATE0 has_active_root_dialog=%s" % str(Game.has_active_root_dialog()))
	_submitted = false
	_dlg._done = false
	_dlg._press_point = Vector2(-1, -1)
	await _touch(confirm_win)
	print("C0 press_point=%s (if it moved, the modal did take the press)" % [_dlg._press_point])
	_check("C0: phone arrangement, a tap under a root dialog presses NOTHING in the dialog it covers",
			not _submitted and not _cancelled, "submitted=%s cancelled=%s (the same tap with no dialog up is A2)" % [_submitted, _cancelled])
	notice0.visible = false
	PatchBoot._dialog = null
	notice0.get_parent().queue_free()
	await _frames(2)

	# ---- D: the same field with the screen hosted the other way (desktop, or a phone set to
	# "original"): no duel SubViewport, the dialog lives in the root canvas. This is the arm the
	# fix must not break.
	var stub2 = load("res://tests/touch_code_dialog_stub.gd").new()
	stub2.name = "StubRootHosted"
	get_tree().root.add_child(stub2)
	await _frames(2)
	_stub._modal = null
	_stub.remove_child(_dlg)
	stub2._modal = _dlg
	stub2.add_child(_dlg)
	Game._screen = stub2
	Game._screen_host = null
	await _frames(6)
	_check("set-up: the dialog now lives in the root canvas", _dlg.get_viewport() == get_tree().root)
	var field2_duel: Vector2 = name_edit.get_global_rect().get_center()
	var field2_win: Vector2 = get_tree().root.get_final_transform() * field2_duel
	var before2 := (_probe.clicks as Array).size()
	await _touch(field2_win)
	var clicks2: Array = _probe.clicks
	var injected2: Dictionary = clicks2[before2] if clicks2.size() > before2 else {}
	print("ROOT-HOSTED field=%s win=%s injected=%s" % [field2_duel, field2_win, injected2])
	_check("D1: root-hosted, the injected click still lands where the finger is",
			not injected2.is_empty() and (injected2["pos"] as Vector2).distance_to(field2_duel) <= 2.0,
			"landed=%s finger=%s" % [injected2.get("pos", "none"), field2_duel])

	# ---- C: the same button, with a root dialog up (Game.has_active_root_dialog() true) ----
	# This is the arm that would make a press land on a DIFFERENT control, because
	# mobile_pointer._scene_point() answers the raw root-canvas point while the gate is true.
	var notice := _fake_notice()
	await _frames(3)
	print("GATE has_active_root_dialog=%s" % str(Game.has_active_root_dialog()))
	var confirm2_duel: Vector2 = confirm.get_global_rect().get_center()
	var confirm2_win: Vector2 = get_tree().root.get_final_transform() * confirm2_duel
	_submitted = false
	_dlg._done = false
	await _touch(confirm2_win)
	_check("C1: root-hosted, a tap under a root dialog presses NOTHING in the dialog it covers",
			not _submitted and not _cancelled, "submitted=%s cancelled=%s" % [_submitted, _cancelled])
	notice.visible = false
	PatchBoot._dialog = null
	notice.get_parent().queue_free()
	await _frames(2)

	print("== CELL RESULT: %s (%d failed of %d)" % ["PASS" if _fails == 0 else "FAIL", _fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
