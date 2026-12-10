extends Node
## Probe: the deck editor's two selection gestures, driven through the real screen.
##
##   A rect select: press in the empty part of the main zone, drag across the cards, release.
##     What must hold after the release: the cards the rectangle covered are still marked.
##   B drag one card out of the deck: press a main-zone card, drag it to the bag, release.
##     What must hold: the main zone loses that card.
##
## Both arms run twice: `--mode=mouse` pushes InputEventMouse (a PC), `--mode=touch` pushes
## InputEventScreenTouch/Drag through the real mobile pointer (a phone). The mobile pointer
## translates touch into mouse events itself, so the two arms exercise the same editor code by
## different input paths.
##
##   xvfb-run -a -s "-screen 0 800x600x24" <godot> --path . --resolution 800x600 \
##     res://tests/deck_select_probe.tscn -- --data=<dir> --mode=mouse|touch [--mobile-controls=true]

var ed: Node = null
var ptr: Node = null
var mode := "mouse"

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _settle(ms: int) -> void:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame

func _ready() -> void:
	mode = _arg("mode", "mouse")
	Assets.set_language("e")
	Assets.lang = "e"
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	_run.call_deferred()

func _find_editor(node: Node) -> Node:
	if node.has_method("_hit_at") and node.has_method("_card_center"):
		return node
	for c in node.get_children():
		var found := _find_editor(c)
		if found != null:
			return found
	return null

func _run() -> void:
	await _frames(4)
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	Game.open_deck_editor("yugi")
	for i in 240:
		await get_tree().process_frame
		ed = _find_editor(get_tree().root)
		if ed != null:
			break
	if ed == null:
		print("DECK_SEL verdict=NOT RUN (deck editor never appeared)")
		get_tree().quit(1)
		return
	await _settle(1200)
	for c in get_tree().root.get_children():
		if c.has_method("_scroll_drag"):
			ptr = c
			break
	print("DECK_SEL ready mode=%s root_dialog=%s ptr=%s main=%d side=%d fusion=%d per_row=%d" % [
		mode, str(Game.has_active_root_dialog()), str(ptr != null),
		(ed.get("_deck")["main"] as Array).size(), (ed.get("_deck")["side"] as Array).size(),
		(ed.get("_deck")["fusion"] as Array).size(), int(ed.call("_per_row"))])
	if mode == "touch" and ptr == null:
		print("DECK_SEL verdict=NOT RUN (no mobile pointer; pass -- --mobile-controls=true)")
		get_tree().quit(1)
		return
	await _arm_rect()
	await _arm_drag_out()
	await _arm_tap_bag()
	await _arm_tap_card()
	await _arm_scroll_bag()
	await _arm_multi_move()
	print("DECK_SEL done")
	get_tree().quit(0)

## A point inside the main zone (zone 0) with no card under it.
func _empty_main_point() -> Vector2:
	var y := 379 - 6
	while y > 24:
		var x := 660
		while x > 300:
			var p := Vector2(x, y)
			if int(ed.call("_zone_at", p)) == 0 and (ed.call("_hit_at", p) as Dictionary).is_empty():
				return p
			x -= 6
		y -= 6
	return Vector2.ZERO

## Each arm starts from the same state: the arms share one screen, and a selection left by the
## previous arm is not what the next one is measuring.
func _reset_state() -> void:
	(ed.get("_marks") as Dictionary).clear()
	ed.set("_rect_state", 0)
	ed.set("_rect_active", false)
	ed.set("_dragging", false)
	ed.set("_held", 0)
	ed.set("_grab", 0)
	ed.set("_selected_trunk_id", -1)
	# _sel_zone is the zone the current selection belongs to; a stale value from another zone
	# makes the next press clear the marks before the gesture under test starts.
	ed.set("_sel_zone", 0)
	await _frames(2)
	# A card that just moved is still gliding: the editor refuses input while it animates
	# (`_animating`), so an arm that starts mid-glide measures the previous arm's animation.
	for i in 90:
		if not bool(ed.get("_animating")):
			break
		await get_tree().process_frame
	await _frames(2)

func _arm_rect() -> void:
	await _reset_state()
	var start := _empty_main_point()
	if start == Vector2.ZERO:
		print("DECK_SEL arm=rect mode=%s verdict=NOT RUN (no empty point in the main zone)" % mode)
		return
	var target: Vector2 = ed.call("_card_center", 0, 1)
	var marks_before: int = (ed.get("_marks") as Dictionary).size()
	await _press(start)
	var steps := 10
	for i in steps:
		var t := float(i + 1) / float(steps)
		await _move(start.lerp(target, t))
	var marks_during: int = (ed.get("_marks") as Dictionary).size()
	var rect_during: Rect2 = ed.get("_rect")
	await _release(target)
	await _frames(3)
	var marks_after: int = (ed.get("_marks") as Dictionary).size()
	print("DECK_SEL arm=rect mode=%s start=%s target=%s marks_before=%d marks_during=%d rect_during=%s marks_after=%d rect_state=%d rect_active=%s rect_after=%s editor_mouse=%s" % [
		mode, str(start), str(target), marks_before, marks_during, str(rect_during), marks_after,
		int(ed.get("_rect_state")), str(ed.get("_rect_active")), str(ed.get("_rect")), str(ed.get("_mouse"))])
	print("DECK_SEL arm=rect mode=%s verdict=%s" % [mode, "GREEN (the rectangle's cards stay marked)" if marks_after >= 2 else "RED (nothing stays marked after the release)"])

func _arm_drag_out() -> void:
	await _reset_state()
	var main_arr: Array = ed.get("_deck")["main"]
	if main_arr.is_empty():
		print("DECK_SEL arm=drag_out mode=%s verdict=NOT RUN (empty main zone)" % mode)
		return
	var before := main_arr.size()
	var card_center: Vector2 = ed.call("_card_center", 0, 0)
	var bag_point := Vector2(700, 300)
	await _press(card_center)
	var steps := 10
	for i in steps:
		var t := float(i + 1) / float(steps)
		await _move(card_center.lerp(bag_point, t))
	var dragging_during: bool = ed.get("_dragging")
	await _release(bag_point)
	await _frames(3)
	var after: int = (ed.get("_deck")["main"] as Array).size()
	print("DECK_SEL arm=drag_out mode=%s card_center=%s bag_point=%s dragging_during=%s main_before=%d main_after=%d bag_zone=%d editor_mouse=%s editor_zone_at_mouse=%d" % [
		mode, str(card_center), str(bag_point), str(dragging_during), before, after, int(ed.call("_zone_at", bag_point)),
		str(ed.get("_mouse")), int(ed.call("_zone_at", ed.get("_mouse")))])
	print("DECK_SEL arm=drag_out mode=%s verdict=%s" % [mode, "GREEN (the card left the deck)" if after == before - 1 else "RED (the card did not leave the deck)"])

## Control: a tap on a header button (the bag toggle) must still fire. A tap does not move, so
## its release belongs on the press point; this arm is what proves the drag fix did not swallow taps.
func _arm_tap_card() -> void:
	await _reset_state()
	var buttons: Dictionary = ed.call("_buttons")
	if not buttons.has("kbtn_win"):
		print("DECK_SEL arm=tap_button mode=%s verdict=NOT RUN (no kbtn_win)" % mode)
		return
	var rect: Rect2 = buttons["kbtn_win"]["rect"]
	var center := rect.position + rect.size / 2.0
	var before: bool = bool(ed.get("_expanded"))
	await _press(center)
	await _release(center)
	await _frames(3)
	var after: bool = bool(ed.get("_expanded"))
	print("DECK_SEL arm=tap_button mode=%s at=%s expanded_before=%s expanded_after=%s verdict=%s" % [
		mode, str(center), str(before), str(after),
		"GREEN (the tap fired the button)" if after != before else "RED (the tap did not fire the button)"])

## Control: a tap on a bag row must still select that row's card.
func _arm_tap_bag() -> void:
	await _reset_state()
	if int(ed.call("_bag_rows")) < 3:
		print("DECK_SEL arm=tap_bag mode=%s verdict=NOT RUN (no bag rows)" % mode)
		return
	var center: Vector2 = ed.call("_bag_center", 2)
	var id: int = int(ed.call("_key_id", ed.call("_bag_key", 2)))
	await _press(center)
	await _release(center)
	await _frames(3)
	print("DECK_SEL arm=tap_bag mode=%s row=2 card=%d selected_trunk_id=%d verdict=%s" % [
		mode, id, int(ed.get("_selected_trunk_id")),
		"GREEN (the row is the selected card)" if int(ed.get("_selected_trunk_id")) == id else "RED (the row tap did not select)"])

## Control: a vertical drag down the bag rows scrolls the list and adds no card to the deck.
func _arm_scroll_bag() -> void:
	await _reset_state()
	if mode != "touch":
		print("DECK_SEL arm=scroll_bag mode=%s verdict=NOT RUN (a mouse scrolls the list with the wheel)" % mode)
		return
	if int(ed.call("_bag_rows")) < 3:
		print("DECK_SEL arm=scroll_bag mode=%s verdict=NOT RUN (no bag rows)" % mode)
		return
	var before_main: int = (ed.get("_deck")["main"] as Array).size()
	var before_scroll: int = int(ed.get("_trunk_scroll"))
	var start: Vector2 = ed.call("_bag_center", 1)
	await _press(start)
	for i in 12:
		await _move(start + Vector2(0, -10 * (i + 1)))
	await _release(start + Vector2(0, -120))
	await _frames(3)
	var after_main: int = (ed.get("_deck")["main"] as Array).size()
	var after_scroll: int = int(ed.get("_trunk_scroll"))
	print("DECK_SEL arm=scroll_bag mode=%s scroll_before=%d scroll_after=%d main_before=%d main_after=%d verdict=%s" % [
		mode, before_scroll, after_scroll, before_main, after_main,
		"GREEN (the list scrolled and no card moved)" if after_scroll != before_scroll and after_main == before_main else "RED (scrolled=%s main_same=%s)" % [str(after_scroll != before_scroll), str(after_main == before_main)]])

## The reason a player selects several cards: to move them together. Three cards are marked (the
## rectangle gesture is arm A's subject, so the marks are set here directly), then one of the marked
## cards is dragged to the Side zone: the marked set must move, not just the card under the finger.
func _arm_multi_move() -> void:
	await _reset_state()
	var uids: Array = ed.get("_uids")["main"]
	if uids.size() < 4:
		print("DECK_SEL arm=multi_move mode=%s verdict=NOT RUN (fewer than four cards in the main zone)" % mode)
		return
	var marks: Dictionary = ed.get("_marks")
	for i in 3:
		marks[int(uids[i])] = true
	var marked: int = marks.size()
	var side_before: int = (ed.get("_deck")["side"] as Array).size()
	var main_before: int = (ed.get("_deck")["main"] as Array).size()
	var from_center: Vector2 = ed.call("_card_center", 0, 0)
	var dest := Vector2(320, 450)
	await _press(from_center)
	for i in 8:
		await _move(from_center.lerp(dest, float(i + 1) / 8.0))
	await _release(dest)
	await _frames(3)
	var side_after: int = (ed.get("_deck")["side"] as Array).size()
	var main_after: int = (ed.get("_deck")["main"] as Array).size()
	print("DECK_SEL arm=multi_move mode=%s marked=%d main %d->%d side %d->%d moved=%d verdict=%s" % [
		mode, marked, main_before, main_after, side_before, side_after, side_after - side_before,
		"GREEN (the marked set moved)" if side_after - side_before >= marked else "RED (only %d of %d marked cards moved)" % [side_after - side_before, marked]])

func _press(p: Vector2) -> void:
	if mode == "mouse":
		await _move(p)
		var ev := InputEventMouseButton.new()
		ev.position = p
		ev.global_position = p
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		ev.pressed = true
		get_viewport().push_input(ev, true)
	else:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.pressed = true
		t.position = p
		get_viewport().push_input(t, true)
	await _frames(2)

func _move(p: Vector2) -> void:
	if mode == "mouse":
		var ev := InputEventMouseMotion.new()
		ev.position = p
		ev.global_position = p
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(ev, true)
	else:
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = p
		d.relative = Vector2.ZERO
		get_viewport().push_input(d, true)
	await _frames(2)

func _release(p: Vector2) -> void:
	if mode == "mouse":
		var ev := InputEventMouseButton.new()
		ev.position = p
		ev.global_position = p
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = 0
		ev.pressed = false
		get_viewport().push_input(ev, true)
	else:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.pressed = false
		t.position = p
		get_viewport().push_input(t, true)
	await _frames(3)
