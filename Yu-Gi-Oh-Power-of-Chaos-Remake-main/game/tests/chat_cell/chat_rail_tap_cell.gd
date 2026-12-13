extends Node2D
## The duel's two rail controls, driven the way normal_duel.chat_mobile_touch drives them now: the
## touch point converted into the panel's own coordinates, covers() deciding whether the panel takes
## it, and the panel running the control's action itself.
##
## Why it is a cell: a synthesised click cannot press a Control inside the margins SubViewport
## (measured on a plain Button: fired on a touch routed through the container, did not fire on a
## pushed click), so before this change both rail buttons were dead on any phone running the default
## "balanced" display mode. On the code before handle_tap() existed this cell fails at the first
## check, which is what makes it a witness for the cause and not for the symptom.
##
##   xvfb-run -a godot --path game res://tests/chat_cell/chat_rail_tap_cell.tscn
## Exit code 1 on any failed check.

const ChatPanel := preload("res://scenes/duel/duel_chat_panel.gd")

var _fails := 0
var _checks := 0


func _ready() -> void:
	Assets.lang = "a"
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


## One arrangement: the panel either inside a SubViewport pinned at 800x600 with the stretch override
## (what a phone gets by default, "balanced"), or as a child of the root viewport (what a desktop gets,
## "stretch"). Returns [panel, transform-to-canvas].
func _build(in_subviewport: bool) -> Array:
	var panel := ChatPanel.new()
	if in_subviewport:
		var area: Rect2 = get_viewport().get_visible_rect()
		var container := SubViewportContainer.new()
		container.stretch = false
		container.position = area.position + (area.size - Vector2(800, 600)) * 0.5
		add_child(container)
		var vp := SubViewport.new()
		vp.size_2d_override = Vector2i(800, 600)
		vp.size_2d_override_stretch = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		container.add_child(vp)
		vp.size = Vector2i(800, 600)
		container.size = Vector2(800, 600)
		vp.add_child(panel)
		return [panel, container.get_global_transform_with_canvas() * vp.get_final_transform(), container]
	add_child(panel)
	return [panel, Transform2D(), null]


## The branch's own arithmetic, with no GUI click in it: covers() decides, handle_tap() acts.
func _tap(panel: Node, point: Vector2) -> bool:
	if not panel.call("covers", point):
		return false
	if not panel.has_method("handle_tap"):
		return false
	return bool(panel.call("handle_tap", point))


func _drive(in_subviewport: bool, label: String) -> void:
	var built: Array = await _build(in_subviewport)
	var panel: Node = built[0]
	await _frames(6)
	var xf: Transform2D = built[1]
	var btn: Button = panel.get("_button")
	var emoji: Button = panel.get("_emoji")
	var emotes: Node = panel.get("_emotes")
	var native_chat: Vector2 = btn.get_global_rect().get_center()
	var native_emoji: Vector2 = emoji.get_global_rect().get_center()
	var to_panel := func(canvas_point: Vector2) -> Vector2:
		return xf.affine_inverse() * canvas_point
	print("-- %s chat=%s emoji=%s transform=%s" % [label, str(btn.get_global_rect()),
		str(emoji.get_global_rect()), str(xf)])

	_check("%s handle_tap exists" % label, panel.has_method("handle_tap"))
	if not panel.has_method("handle_tap"):
		return

	var chat_visual: Vector2 = xf * native_chat
	var emoji_visual: Vector2 = xf * native_emoji

	var took: bool = _tap(panel, to_panel.call(chat_visual))
	await _frames(2)
	_check("%s chat tap opens the panel" % label, took and bool(panel.get("_open")),
		"took=%s open=%s" % [str(took), str(panel.get("_open"))])

	took = _tap(panel, to_panel.call(chat_visual))
	await _frames(2)
	_check("%s second chat tap closes it (toggle shut)" % label, took and not bool(panel.get("_open")),
		"took=%s open=%s" % [str(took), str(panel.get("_open"))])

	took = _tap(panel, to_panel.call(emoji_visual))
	await _frames(2)
	_check("%s emoji tap opens the picker" % label, took and bool(emotes.call("open")),
		"took=%s open=%s" % [str(took), str(emotes.call("open"))])

	took = _tap(panel, to_panel.call(emoji_visual))
	await _frames(2)
	_check("%s second emoji tap closes the picker" % label, took and not bool(emotes.call("open")),
		"took=%s open=%s" % [str(took), str(emotes.call("open"))])

	# A point that is neither control must not be taken, or the panel would swallow the board.
	var off: Vector2 = to_panel.call(xf * Vector2(200, 300))
	_check("%s a board point is not taken by the rail" % label, not bool(panel.call("covers", off)),
		"point=%s" % str(off))
	panel.queue_free()
	await _frames(3)


func _run() -> void:
	await _frames(4)
	await _drive(true, "balanced(SubViewport)")
	await _drive(false, "stretch(root)")
	print("CHAT_RAIL_TAP checks=%d failed=%d" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
