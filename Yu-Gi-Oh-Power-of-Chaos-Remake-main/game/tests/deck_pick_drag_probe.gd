extends Node
## Dev probe: does the DECK EDITOR's card picker (the bag/trunk list) take a card when a finger
## drags across it? Same discriminator as the card list probe: the mobile pointer's
## `_pressed_button`, which is NONE unless the pointer dispatched a mouse press to the widget.
##
## Four gestures plus a page-length one, both directions, each on a bag card:
##   40px down, 40px up, 70px down, 70px up, 128px up.
##   godot --path game res://tests/deck_pick_drag_probe.tscn -- --data=... --size=800x600 --mobile-controls=true

var _ed: Node = null
var _ptr: Node = null

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _ready() -> void:
	var size_arg := _arg("size", "800x600")
	var parts := size_arg.split("x")
	var size := Vector2i(int(parts[0]), int(parts[1]))
	Assets.lang = "a"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(size)
	get_tree().root.size = size
	Game.open_deck_editor("yugi")
	for i in 180:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_hit_at") and n.has_method("_bag_center"):
				_ed = n
				break
		if _ed != null:
			break
	if _ed == null:
		printerr("!! DECK_DRAG card editor never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(1.0).timeout
	for c in get_tree().root.get_children():
		if c.has_method("_scroll_drag"):
			_ptr = c
			break
	if _ptr == null:
		print("DECK_DRAG verdict=NOT RUN (no mobile pointer; pass -- --mobile-controls=true)")
		get_tree().quit(1)
		return
	var point: Vector2 = _ed.call("_bag_center", 3)
	var hit: Dictionary = _ed.call("_hit_at", point)
	print("DECK_DRAG bag_point=%s hit=%s" % [str(point), JSON.stringify(hit)])
	if hit.is_empty():
		print("DECK_DRAG verdict=NOT RUN (the bag point does not resolve to a card)")
		get_tree().quit(1)
		return
	var took := 0
	for spec in [[40, -1], [40, 1], [70, -1], [70, 1], [128, 1]]:
		var dist: int = int(spec[0])
		var sign: int = int(spec[1])
		var before: int = _deck_size()
		await _touch_press(point)
		var steps: int = dist / 10
		for i in steps:
			await _touch_drag(point + Vector2(0, sign * 10 * (i + 1)))
		var pressed = _ptr.get("_pressed_button")
		var scrolling = _ptr.get("_scrolling")
		var kind = _ptr.get("_scroll_kind")
		await _touch_release(point + Vector2(0, sign * dist))
		await get_tree().create_timer(0.35).timeout
		var after: int = _deck_size()
		var taken: bool = after != before
		if taken:
			took += 1
		print("DECK_DRAG dist=%d dir=%s pressed_button=%s scrolling=%s kind=%s deck %d->%d took_card=%s" % [dist, ("down" if sign < 0 else "up"), str(pressed), str(scrolling), str(kind), before, after, str(taken)])
	print("DECK_DRAG verdict=%s" % ("CLEAN (no gesture took a card)" if took == 0 else ("TAKES A CARD on %d of 5 gestures" % took)))
	get_tree().quit(0 if took == 0 else 1)

func _deck_size() -> int:
	var total := 0
	for z in _ed.get("ZONES"):
		var arr = _ed.get("_uids")
		if arr is Dictionary and arr.has(z):
			total += (arr[z] as Array).size()
	return total


func _touch_press(p: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = p
	get_viewport().push_input(t)
	await get_tree().process_frame


func _touch_drag(p: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = p
	d.relative = Vector2(0, 10)
	get_viewport().push_input(d)
	await get_tree().process_frame


func _touch_release(p: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = false
	t.position = p
	get_viewport().push_input(t)
	await get_tree().process_frame
