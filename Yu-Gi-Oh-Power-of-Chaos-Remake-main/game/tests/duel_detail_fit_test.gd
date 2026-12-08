extends "res://scenes/duel/replay_viewer.gd"
## Cell: the duel detail box is a fixed height and never grows, so a text that does not fit must
## shrink, and only what still does not fit at the floor may need the wheel. Runs the real panel
## (_setup_detail + _set_preview), not a copy of its layout, and reads the floor the panel itself
## uses, so it holds whether the floor is 12 or 10.
##
## The cards are base-table cards, so the cell does not depend on any extra-pack row:
##   1251 Celtic Guard            short, stays at the starting size
##   693  Resurrection of Chakra  over the box at the starting size: shrinks, and if it still does
##                                not fit it is because it is already at the floor
##   728  Toon Summoned Skull     the long case: at the floor, and the wheel must reach its end
##
##   xvfb-run -a godot --path game res://tests/duel_detail_fit_test.tscn
## Exit code 1 on any failed check.

var _fails := 0
var _checks := 0

func _init() -> void:
	super("yugi", "replay")


func _ready() -> void:
	Assets.lang = "a"
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_setup_detail()
	await get_tree().process_frame
	print("floor in the panel: %d px, starting size %d px" % [_floor(), _base_size()])
	# Short text: the starting size, nothing to scroll.
	await _case(1251, "short text keeps the starting size", _base_size(), true)
	# Text that only fits after shrinking: the defect this cell was written for.
	await _mid_case(693, "text over the box at the starting size shrinks")
	# The long case: at the floor it is still over, so the wheel has to reach the end.
	await _case(728, "long text sits at the floor and the wheel reaches its end", _floor(), false)
	# Back to a short card: the shrink must not stick. Only the size is asserted: the
	# ScrollContainer keeps the previous, larger max_value until it re-sorts, which it already did
	# before this fix, so that is a separate item.
	_set_preview(1251)
	for i in 3:
		await get_tree().process_frame
	var back := _description.get_theme_font_size("normal_font_size")
	_check("a short card after a long one returns to the starting size: font size %d" % _base_size(),
		back == _base_size(), "got %d" % back)
	print("%d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## El suelo y el tamano de partida son constantes del panel; la celda no los repite.
func _floor() -> int:
	var script: Script = get_script()
	while script != null:
		var map: Dictionary = script.get_script_constant_map()
		for key in ["DESC_FONT_FLOOR", "DETAIL_FONT_FLOOR"]:
			if map.has(key):
				return int(map[key])
		script = script.get_base_script()
	return 12


func _base_size() -> int:
	return 14 if Assets.lang == "a" else 13


func _case(id: int, what: String, want_size: int, want_fit: bool) -> void:
	_set_preview(id)
	for i in 3:
		await get_tree().process_frame
	var scroll := _description.get_parent() as ScrollContainer
	var box := scroll.size.y
	var content := _description.get_content_height()
	var size := _description.get_theme_font_size("normal_font_size")
	var bar := scroll.get_v_scroll_bar()
	var room := int(bar.max_value - bar.page)
	_check("%s: font size %d" % [what, want_size], size == want_size, "got %d" % size)
	if want_fit:
		_check("%s: content fits the %.0f px box" % [what, box], content <= box,
			"content %.0f px, %d lines" % [content, _description.get_line_count()])
		_check("%s: no wheel needed" % what, room == 0, "range %d" % room)
	else:
		_check("%s: still over the box at the floor" % what, content > box,
			"content %.0f px, %d lines" % [content, _description.get_line_count()])
		_check("%s: wheel has somewhere to go" % what, room > 0, "range %d" % room)
		scroll.scroll_vertical = room
		await get_tree().process_frame
		_check("%s: wheel reaches the last line" % what, int(scroll.scroll_vertical) == room,
			"scroll_vertical %d of %d" % [int(scroll.scroll_vertical), room])


## A mid-length card must shrink, and if it is still over the box it must be because it is already
## at the floor: that is the whole contract, whatever the floor is.
func _mid_case(id: int, what: String) -> void:
	_set_preview(id)
	for i in 3:
		await get_tree().process_frame
	var scroll := _description.get_parent() as ScrollContainer
	var box := scroll.size.y
	var content := _description.get_content_height()
	var size := _description.get_theme_font_size("normal_font_size")
	_check("%s: shrank below the starting size" % what, size < _base_size(), "got %d" % size)
	_check("%s: at or above the floor" % what, size >= _floor(), "got %d, floor %d" % [size, _floor()])
	_check("%s: fits, or is already at the floor" % what, content <= box or size == _floor(),
		"content %.0f px in a %.0f px box at %d px" % [content, box, size])


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])
