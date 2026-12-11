extends "res://scenes/duel/replay_viewer.gd"
## Cell: the detail box tells the player when there is more text below it, and the column reads
## as something that can be dragged.
## duel_detail_fit_test pins the fit (floor, shrink, wheel reaches the end); this cell pins the
## SIGNAL: a fade at the bottom edge while text remains, a scroll column with a track and a thumb
## that is visible and grabbable at rest, and none of it when there is nothing to scroll.
##
##   xvfb-run -a godot --path game res://tests/duel_detail_affordance_test.tscn
## Exit code 1 on any failed check.

var _fails := 0
var _checks := 0
var _thumb_luma := 0.0
var _channel_luma := 0.0


func _init() -> void:
	super("yugi", "replay")


func _ready() -> void:
	Assets.lang = "a"
	DisplayServer.window_set_size(Vector2i(960, 540))
	get_tree().root.size = Vector2i(960, 540)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.size = Vector2(960, 540)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_setup_detail()
	await get_tree().process_frame

	# 1. a short card: nothing at all
	await _open(1251)
	_check("short card does not overflow", not _overflows(), _measure())
	_check("short card shows no fade", not _fade_visible(), "fade visible=%s" % str(_fade_visible()))
	_check("short card leaves the column passive", _rows(0).size() == 1, "%d parts" % _rows(0).size())

	# 2. a text that fits with a few pixels to spare: the case where a naive fade would draw
	# over nothing. 693 measures 137 px in a 143 px box at the floor.
	await _open(693)
	_check("the near-fit card does not overflow", not _overflows(), _measure())
	_check("the near-fit card shows no fade", not _fade_visible(), "fade visible=%s" % str(_fade_visible()))
	_check("the near-fit card leaves the column passive", _rows(0).size() == 1, "%d parts" % _rows(0).size())

	# 3. a long card: the fade is there and the column is a control
	await _open(728)
	var scroll := _description.get_parent() as ScrollContainer
	var bar := scroll.get_v_scroll_bar()
	var maximum := int(bar.max_value - bar.page)
	_check("long card overflows", _overflows() and maximum > 0, "%s, range %d" % [_measure(), maximum])
	_check("long card shows the fade", _fade_visible(), "fade visible=%s" % str(_fade_visible()))
	_check("the fade sits on the box's bottom edge", is_equal_approx(_fade_bottom(), _box_bottom()),
		"fade bottom %.0f, box bottom %.0f" % [_fade_bottom(), _box_bottom()])
	_check("the fade covers the share of the box it is meant to", is_equal_approx(_fade_height(), desc_fade_height(_box())),
		"fade %.0f px on a %.0f px box" % [_fade_height(), _box()])
	var rows_long: Array = _rows(maximum)
	_check("long card draws a hairline track and the thumb", rows_long.size() == 4 and str((rows_long[0] as Dictionary).get("kind", "")) == "track",
		"%d parts, first=%s" % [rows_long.size(), str((rows_long[0] as Dictionary).get("kind", "art"))])
	var thumb_long := _thumb_row(rows_long)
	_check("thumb sits at the top when the text is at the top", thumb_long == 380, "thumb row %d" % thumb_long)

	# 4. the thumb has to be SEEN at rest, not just planned: sample the frame it actually drew
	var rest_contrast := await _thumb_contrast()
	_check("thumb is visible at rest in the drawn frame", rest_contrast >= 25.0,
		"thumb %.1f vs channel %.1f (contrast %.1f)" % [_thumb_luma, _channel_luma, rest_contrast])

	# 5. and it has to be grabbable where it is drawn: a press on it starts a drag
	var column := _detail_scroll()
	var dragged := _drag_thumb(column, scroll, maximum)
	_check("thumb can be grabbed at rest and dragged", dragged, "scroll_vertical %d of %d" % [int(scroll.scroll_vertical), maximum])
	scroll.scroll_vertical = 0
	await get_tree().process_frame

	# 6. the thumb is a position, not an ornament: it travels with the text
	scroll.scroll_vertical = maximum
	await get_tree().process_frame
	await get_tree().process_frame
	var thumb_end := _thumb_row(_rows(maximum))
	_check("thumb moves down as the text scrolls", thumb_end > thumb_long, "rest y=%d end y=%d" % [thumb_long, thumb_end])
	_check("no fade once the end is reached", not _fade_visible(), "fade visible=%s" % str(_fade_visible()))

	# 7. the fade is a share of the box, not a fixed height: a taller box gets a taller fade
	var small := desc_fade_height(143.0)
	var tall := desc_fade_height(161.0)
	_check("the fade scales with the box", tall > small and absf(tall / 161.0 - small / 143.0) < 0.01,
		"%.0f/143 = %.3f, %.0f/161 = %.3f" % [small, small / 143.0, tall, tall / 161.0])

	print("%d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _open(id: int) -> void:
	_set_preview(id)
	for i in 4:
		await get_tree().process_frame


func _measure() -> String:
	return "content %.0f px in a %.0f px box" % [_content(), _box()]


func _overflows() -> bool:
	return bool(get("_desc_overflows"))


func _content() -> float:
	return _description.get_content_height()


func _box() -> float:
	return (_description.get_parent() as ScrollContainer).size.y


func _fade_node() -> CanvasItem:
	var node: Node = get("_desc_fade")
	return node as CanvasItem


func _fade_visible() -> bool:
	var node := _fade_node()
	return node != null and node.visible


func _fade_height() -> float:
	var node := _fade_node()
	return (node as Control).size.y if node != null else 0.0


func _fade_bottom() -> float:
	var node := _fade_node() as Control
	return node.position.y + node.size.y if node != null else -1.0


func _box_bottom() -> float:
	var scroll := _description.get_parent() as ScrollContainer
	return scroll.position.y + scroll.size.y


## The column's own draw plan, asked the same way _draw asks it.
func _rows(maximum: int) -> Array:
	var column := _detail_scroll()
	if column == null:
		return []
	var scroll := _description.get_parent() as ScrollContainer
	var rows: Array = column.plan(maximum > 0, int(scroll.scroll_vertical), maxi(1, maximum), 0)
	return rows


func _thumb_row(rows: Array) -> int:
	if rows.size() < 4:
		return -1
	return int((rows[3] as Dictionary).get("y", -1))


func _detail_scroll() -> Node:
	for child in get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("duel_detail_scroll.gd"):
			return child
	return null


## Luminance of the thumb as it is actually drawn, minus the channel just below it. The frame can
## come back smaller than the root viewport, so the canvas coordinates are scaled to the image.
func _thumb_contrast() -> float:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var column := _detail_scroll() as Node2D
	var at := column.get_global_transform_with_canvas()
	var to_image := Vector2(image.get_width(), image.get_height()) / get_viewport().get_visible_rect().size
	_thumb_luma = _mean_luma(image, (at * Vector2(8, 24)) * to_image)
	_channel_luma = _mean_luma(image, (at * Vector2(8, 60)) * to_image)
	return _thumb_luma - _channel_luma


func _mean_luma(image: Image, at: Vector2) -> float:
	var total := 0.0
	var count := 0
	for dx: int in [-2, -1, 0, 1, 2]:
		for dy: int in [-2, -1, 0, 1, 2]:
			var x: int = int(at.x) + int(dx)
			var y: int = int(at.y) + int(dy)
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			var c := image.get_pixel(x, y)
			total += (c.r * 0.299 + c.g * 0.587 + c.b * 0.114) * 255.0
			count += 1
	return total / maxf(1.0, float(count))


## Press where the thumb is drawn at rest, drag down, and see whether the text moved.
func _drag_thumb(column: Node, scroll: ScrollContainer, maximum: int) -> bool:
	if column == null or maximum <= 0:
		return false
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(8, 24)
	column._column_input(press)
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(8, 24 + 60)
	column._column_input(drag)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(8, 84)
	column._column_input(release)
	return int(scroll.scroll_vertical) > 0


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])
