extends Node

class EditorForGapCell:
	extends "res://scenes/deck_editor/deck_editor.gd"
	## The filter label's own hit is switched off here so the wheel can only reach the filter through the
	## column union - that is the path this cell exists to test. The GAP assertion still reads
	## `_button_at(gap) != ""`, and this override guarantees "" for "filter_label" only, so that clause is
	## weakened rather than dead: it still bites if the point lands on an icon name.
	func _button_at(pos: Vector2) -> String:
		var name := super._button_at(pos)
		return "" if name == "filter_label" else name

var fails := 0

func _ready() -> void:
	Assets.set_language("a")
	var editor = EditorForGapCell.new("yugi")
	add_child(editor)
	await get_tree().process_frame
	editor._set_filter("normal")
	editor._bag_progress = 256
	var buttons: Dictionary = editor._buttons()
	var rects: Array[Rect2] = []
	for name in editor.FILTER_BUTTONS:
		var rect: Rect2 = buttons[name]["rect"]
		if rect.size == Vector2.ZERO:
			printerr("FAIL missing button rect for ", name)
			fails += 1
			continue
		rects.append(rect)
	var gap_i := 4
	var gap := Vector2((rects[gap_i].end.x + rects[gap_i + 1].position.x) / 2.0, 28.5)
	if rects.size() <= gap_i + 1 or rects[gap_i].end.x >= rects[gap_i + 1].position.x \
			or not rects[gap_i].has_point(Vector2(rects[gap_i].get_center().x, gap.y)) \
			or not rects[gap_i + 1].has_point(Vector2(rects[gap_i + 1].get_center().x, gap.y)):
		printerr("FAIL no horizontal gap between filter buttons ", gap_i, " and ", gap_i + 1, ": ", rects)
		fails += 1
	var before_filter: int = editor.FILTERS.find(editor._filter)
	var before_scroll: int = editor._trunk_scroll
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_UP
	ev.position = gap
	ev.pressed = true
	editor._on_mouse_button(ev)
	var after_filter: int = editor.FILTERS.find(editor._filter)
	var gap_in_union := bool(editor.call("_over_filter_button_column", gap)) if editor.has_method("_over_filter_button_column") else false
	print("GAP before_filter=", before_filter, " after_filter=", after_filter,
		" before_scroll=", before_scroll, " after_scroll=", editor._trunk_scroll,
		" pos=", gap, " inside_icon_rects=", rects[gap_i].has_point(gap) or rects[gap_i + 1].has_point(gap),
		" button_at=", editor._button_at(gap), " in_union=", gap_in_union)
	if after_filter != wrapi(before_filter - 1, 0, editor.FILTERS.size()) or editor._trunk_scroll != before_scroll \
			or rects[gap_i].has_point(gap) or rects[gap_i + 1].has_point(gap) or editor._button_at(gap) != "":
		fails += 1
	editor._set_filter("normal")
	editor._trunk_scroll = 1
	editor._trunk_cursor = 0
	var trunk_pos := Vector2(740.0, 300.0)
	before_filter = editor.FILTERS.find(editor._filter)
	before_scroll = editor._trunk_scroll
	ev.button_index = MOUSE_BUTTON_WHEEL_UP
	ev.position = trunk_pos
	editor._on_mouse_button(ev)
	after_filter = editor.FILTERS.find(editor._filter)
	var trunk_in_union := bool(editor.call("_over_filter_button_column", trunk_pos)) if editor.has_method("_over_filter_button_column") else false
	print("TRUNK before_filter=", before_filter, " after_filter=", after_filter,
		" before_scroll=", before_scroll, " after_scroll=", editor._trunk_scroll,
		" pos=", trunk_pos, " in_union=", trunk_in_union)
	if after_filter != before_filter or editor._trunk_scroll != mini(maxi(0, before_scroll - 1), maxi(0, editor._view.size() - editor.TRUNK_ROWS)):
		fails += 1
	var starter: Dictionary = Assets.read_json("yugi/file/starter_deck.json")
	print("DECK_USED source=yugi/file/starter_deck.json starter_main_count=", starter.get("main", []).size(),
		" opened_main_count=", editor._deck["main"].size(), " trunk_cards=", editor._trunk.size())
	print("DECK_WHEEL ", "PASS" if fails == 0 else "FAIL", " failures=", fails)
	get_tree().quit(0 if fails == 0 else 1)
