extends Node
## Dev probe: does the card LIST SCREEN treat a finger drag across rows as a press on the card?
## The user reported (2 Dec) that dragging to scroll the card list takes a card instead of scrolling.
## The duel list window was measured and classifies a 128px cross-row gesture as a drag; the card
## list is a different widget and had never been measured.
##
## Two gestures, both on a real card_list scene opened through Game.open_card_list():
##   1. press on a card, move 128px down (two rows), release  -> must NOT change the shown card
##   2. press and release on a card without moving            -> must show that card (a control,
##      because a screen that ignores both would pass test 1 while being broken)
## Prints one line per gesture and a verdict; exits non-zero when a gesture has no result.
##   godot --path game res://tests/card_list_drag_probe.tscn -- --data=... --size=800x600

const PITCH := Vector2i(0x37, 0x57)
const MINI := Vector2i(50, 72)

var _list: Node = null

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
	Game.open_card_list("yugi")
	for i in 180:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_rebuild") and n.has_method("_set_page"):
				_list = n
				break
		if _list != null:
			break
	if _list == null:
		printerr("!! DRAG_PROBE card list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.8).timeout

	var origin: Vector2i = _list.get("_origin")
	var cell_a := origin + Vector2i(1, 1) * PITCH + MINI / 2
	var cell_b := origin + Vector2i(1, 3) * PITCH + MINI / 2
	print("DRAG_PROBE origin=%s cell_a=%s cell_b=%s page=%d" % [str(origin), str(cell_a), str(cell_b), int(_list.get("_page"))])

	var before_drag: int = int(_list.get("_detail_card"))
	var scroll_before: int = int(_list.get("_scroll").get("value")) if _list.get("_scroll") != null else -1
	var sel_before: int = int(_list.get("_search_selected_slot"))
	var slot_before: int = int(_list.call("_hit", cell_a))
	await _press(cell_a)
	# 128 px down, two rows: four motions of 32 px, one frame apart, like a finger
	for i in 4:
		await _move(cell_a + Vector2i(0, 32 * (i + 1)))
		await get_tree().process_frame
	await _release(cell_b)
	await get_tree().create_timer(0.35).timeout
	var after_drag: int = int(_list.get("_detail_card"))
	var page_after: int = int(_list.get("_page"))
	var scroll_after: int = int(_list.get("_scroll").get("value")) if _list.get("_scroll") != null else -1
	var sel_after: int = int(_list.get("_search_selected_slot"))
	print("DRAG_PROBE drag slot_hit=%d detail_before=%d detail_after=%d page_after=%d scroll_before=%d scroll_after=%d sel_before=%d sel_after=%d" % [slot_before, before_drag, after_drag, page_after, scroll_before, scroll_after, sel_before, sel_after])
	var drag_ok: bool = after_drag == before_drag
	print("DRAG_PROBE drag_verdict=%s" % ("PASS (drag did not take a card)" if drag_ok else "FAIL (a 128px drag opened/changed the shown card)"))

	var before_tap: int = int(_list.get("_detail_card"))
	await _press(cell_a)
	await _release(cell_a)
	await get_tree().create_timer(0.35).timeout
	var after_tap: int = int(_list.get("_detail_card"))
	print("DRAG_PROBE tap slot_hit=%d detail_before=%d detail_after=%d" % [slot_before, before_tap, after_tap])
	var tap_ok: bool = after_tap != before_tap and after_tap != 0
	print("DRAG_PROBE tap_verdict=%s" % ("PASS (tap showed the card)" if tap_ok else "FAIL (tap did not show a card)"))
	# Gesture 3: the finger path. The mobile pointer decides press vs drag, so the same 128px
	# gesture is pushed as a touch + screen drags when the pointer exists.
	var ptr: Node = null
	for c in get_tree().root.get_children():
		if c.has_method("_scroll_drag"):
			ptr = c
			break
	if ptr == null:
		print("DRAG_PROBE touch_verdict=NOT RUN (no mobile pointer; pass -- --mobile-controls=true)")
	else:
		var d0: int = int(_list.get("_detail_card"))
		var pg0: int = int(_list.get("_page"))
		await _touch_press(cell_b)
		print("DRAG_PROBE touch after press kind=%s finger=%s active=%s page=%d" % [str(ptr.get("_scroll_kind")), str(ptr.get("_finger")), str(ptr.get("_touch_active")), int(_list.get("_page"))])
		for i in 4:
			await _touch_drag(cell_b - Vector2i(0, 32 * (i + 1)))
			print("DRAG_PROBE touch after drag %d kind=%s scrolling=%s amount=%s page=%d" % [i + 1, str(ptr.get("_scroll_kind")), str(ptr.get("_scrolling")), str(ptr.get("_scroll_amount")), int(_list.get("_page"))])
		await _touch_release(cell_a)
		await get_tree().create_timer(0.4).timeout
		var d1: int = int(_list.get("_detail_card"))
		var pg1: int = int(_list.get("_page"))
		print("DRAG_PROBE touch kind=%s scrolling=%s detail %d->%d page %d->%d" % [str(ptr.get("_scroll_kind")), str(ptr.get("_scrolling")), d0, d1, pg0, pg1])
		print("DRAG_PROBE touch_verdict=%s" % ("PASS (finger drag did not take a card)" if d1 == d0 else "FAIL (finger drag changed the shown card)"))
	# The band between TAP_SLOP (6px) and one page (80px). Baseline first: tap cell_a so the
	# shown card is known, then do the band gesture on cell_b and ask whether the shown card
	# became the card under cell_b (a take) or stayed at the baseline (not a take).
	for dist in [40, 70]:
		for sign in [-1, 1]:
			if ptr == null:
				break
			await _touch_press(cell_a)
			await _touch_release(cell_a)
			await get_tree().create_timer(0.3).timeout
			var base: int = int(_list.get("_detail_card"))
			var page_now: int = int(_list.get("_page"))
			var slot_b: int = int(_list.call("_hit", cell_b))
			var shown_b: int = int(_list.call("_shown_at", page_now * int(_list.get("PER_PAGE")) + slot_b))
			await _touch_press(cell_b)
			var steps: int = dist / 10
			for i in steps:
				await _touch_drag(cell_b + Vector2i(0, sign * 10 * (i + 1)))
			print("DRAG_PROBE band_pre dist=%d dir=%s pressed_button=%s scrolling=%s kind=%s" % [dist, ("down" if sign < 0 else "up"), str(ptr.get("_pressed_button")), str(ptr.get("_scrolling")), str(ptr.get("_scroll_kind"))])
			await _touch_release(cell_b + Vector2i(0, sign * dist))
			await get_tree().create_timer(0.35).timeout
			var after: int = int(_list.get("_detail_card"))
			var sel: int = int(_list.get("_search_selected_slot"))
			print("DRAG_PROBE band dist=%d dir=%s base=%d under_finger=%d after=%d sel=%d took_card=%s" % [dist, ("down" if sign < 0 else "up"), base, shown_b, after, sel, str(after == shown_b and shown_b != base)])
	print("DRAG_PROBE verdict=%s" % ("PASS" if (drag_ok and tap_ok) else "FAIL"))
	get_tree().quit(0 if (drag_ok and tap_ok) else 1)


func _press(p: Vector2i) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(p)
	mm.global_position = Vector2(p)
	get_viewport().push_input(mm)
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	b.position = Vector2(p)
	b.global_position = Vector2(p)
	get_viewport().push_input(b)
	await get_tree().process_frame


func _move(p: Vector2i) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(p)
	mm.global_position = Vector2(p)
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(mm)


func _release(p: Vector2i) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = false
	b.position = Vector2(p)
	b.global_position = Vector2(p)
	get_viewport().push_input(b)
	await get_tree().process_frame


func _touch_press(p: Vector2i) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = Vector2(p)
	get_viewport().push_input(t)
	await get_tree().process_frame


func _touch_drag(p: Vector2i) -> void:
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = Vector2(p)
	d.relative = Vector2(0, 32)
	get_viewport().push_input(d)
	await get_tree().process_frame


func _touch_release(p: Vector2i) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = false
	t.position = Vector2(p)
	get_viewport().push_input(t)
	await get_tree().process_frame
