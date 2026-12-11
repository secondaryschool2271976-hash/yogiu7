extends Node

var _pressed := {}

func _ready() -> void:
	_run()

func _buttons(n: Node, out: Array) -> void:
	if n is Button and n.visible and not n.is_queued_for_deletion():
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)

## Punto del lienzo (800x600) -> pixeles de la ventana. El proyecto estira el lienzo al tamaño de la
## ventana (stretch canvas_items, aspect keep) y Input.parse_input_event trabaja en pixeles de
## ventana: un punto del lienzo usado tal cual cae corto en cualquier ventana que no sea 800x600, y
## el clic no llega a su objetivo.
func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos

func _click_at(pos: Vector2) -> void:
	var at := _to_window(pos)
	print("CLICK canvas=", pos, " window=", at, " button=click")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = at
	ev.global_position = at
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.12).timeout
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = at
	up.global_position = at
	Input.parse_input_event(up)
	await get_tree().create_timer(0.35).timeout

func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot_%s.png" % tag)
	print("AUTOSHOT saved ", tag)

func _title() -> Node:
	for c in get_tree().root.get_children():
		var s = c.get_script()
		if s != null and String(s.resource_path).ends_with("title_screen.gd"):
			return c
	return null

func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	for i in range(60):
		var bs: Array = []
		_buttons(get_tree().root, bs)
		var texts: Array = []
		for b in bs:
			texts.append(b.text)
		var t := _title()
		print("AUTOSHOT step=%d title=%s buttons=%s" % [i, str(t != null), str(texts)])
		# intro / language gates first
		for b in bs:
			var tx: String = b.text
			var ok: bool = false
			for k in ["Skip (Play Offline)", "Skip", "تخطي", "Later", "لاحقاً", "لاحقا", "Continue", "متابعة", "حسناً", "حسنا", "OK", "Play", "ابدأ", "التالي", "Next"]:
				if tx == k or (k.length() > 5 and tx.begins_with(k)):
					ok = true
			if ok and not _pressed.has(tx + str(i / 4)):
				_pressed[tx + str(i / 4)] = true
				print("AUTOSHOT press button text=", tx)
				b.emit_signal("pressed")
				await get_tree().create_timer(0.6).timeout
		t = _title()
		if t != null and t.has_method("_offline_overlay_open"):
			var ov = t.get("_offline_overlay")
			if ov != null and is_instance_valid(ov):
				var vis: bool = ov.call("button_visible")
				var rc: Rect2 = ov.call("button_rect")
				var op: bool = ov.call("is_open")
				print("AUTOSHOT overlay button_visible=%s rect=%s is_open=%s phase=%s menu=%s" % [str(vis), str(rc), str(op), str(t.get("_phase")), str(t.get("_menu"))])
				if i >= 8:
					await _shot("before_click")
					print("AUTOSHOT clicking rect center ", rc.get_center())
					await _click_at(rc.get_center())
					print("AUTOSHOT after click is_open=", str(ov.call("is_open")), " button_visible=", str(ov.call("button_visible")))
					await _shot("after_click")
					await get_tree().create_timer(0.5).timeout
					print("AUTOSHOT settled is_open=", str(ov.call("is_open")))
					await _shot("after_settle")
					get_tree().quit()
					return
		await get_tree().create_timer(0.5).timeout
	print("AUTOSHOT giving up")
	get_tree().quit()
