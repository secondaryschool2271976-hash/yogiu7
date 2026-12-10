extends Node2D
## شاشة المستويات: every level of the new progression, four stages each.
##
## One card per level, eight of them in two columns. A card carries the level number, its count
## (0/4 .. 4/4) and four stage chips. A chip is one match and one deck:
##   cleared  - gold, replayable for as long as the level stays cleared
##   open     - the stage the player plays next in that level
##   locked   - drawn, not tappable: its stage before it is not cleared yet
## A whole level is locked until the level before it is cleared, and a finished level keeps all
## four chips open, which is the thing he asked for: an old level can be brought back and replayed.
##
## The screen reads the state from NewLadder and never writes it: tapping a chip calls
## NewLadder.pick() and emits "duel", and the duel credits the stage through NewLadder.apply_result.

signal chosen(action: String)

const PANEL := Rect2(40, 40, 720, 520)
const CARD_W := 340.0
const CARD_H := 92.0
const COL_GAP := 20.0
const ROW_GAP := 10.0
const GRID_TOP := 112.0
const CHIP := 34.0
const CHIP_GAP := 8.0
const BACK_W := 242.0
const BACK_H := 16.0

var game := "yugi"
var _hover := -1
var _hover_chip := -1


func setup(game_id: String) -> void:
	game = game_id
	visible = true
	z_index = 210
	_hover = -1
	_hover_chip = -1
	queue_redraw()


func _card_rect(level: int) -> Rect2:
	var i := level - 1
	var col := i % 2
	# The grid reads the way the text does: in Arabic level 1 is the top-right card and the columns
	# run right to left, so a reader never meets 2 before 1.
	if Assets.lang == "a":
		col = 1 - col
	var row := i / 2
	return Rect2(PANEL.position.x + 20.0 + col * (CARD_W + COL_GAP),
			PANEL.position.y + (GRID_TOP - PANEL.position.y) + row * (CARD_H + ROW_GAP),
			CARD_W, CARD_H)


## The four chips of a level, right-aligned inside its card.
func _chip_rect(level: int, index: int) -> Rect2:
	var card := _card_rect(level)
	var total := STAGES_PER_LEVEL * CHIP + (STAGES_PER_LEVEL - 1) * CHIP_GAP
	var x0 := card.position.x + card.size.x - 14.0 - total
	# Stages read right to left like the rest of the screen: stage 1 is the rightmost chip.
	var slot := index
	if Assets.lang == "a":
		slot = STAGES_PER_LEVEL - 1 - index
	return Rect2(x0 + slot * (CHIP + CHIP_GAP),
			card.position.y + (card.size.y - CHIP) * 0.5, CHIP, CHIP)


const STAGES_PER_LEVEL := 4


## The band hangs under the grid, clear of the last row of level cards.
func _back_rect() -> Rect2:
	return Rect2(PANEL.position.x + (PANEL.size.x - BACK_W) * 0.5,
			PANEL.position.y + PANEL.size.y - 24.0 - BACK_H, BACK_W, BACK_H)


## Which level card the pointer is on, -1 for none.
func _card_at(pos: Vector2) -> int:
	for level in range(1, NewLadder.MAX_LEVEL + 1):
		if _card_rect(level).has_point(pos):
			return level
	return -1


## Which chip of that card, -1 for none.
func _chip_at(pos: Vector2, level: int) -> int:
	if level < 0:
		return -1
	for index in STAGES_PER_LEVEL:
		if _chip_rect(level, index).has_point(pos):
			return index
	return -1


func _pointer(event: InputEvent) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * event.position


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		var level := _card_at(_pointer(event))
		var chip := _chip_at(_pointer(event), level)
		if level != _hover or chip != _hover_chip:
			_hover = level
			_hover_chip = chip
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := _pointer(event)
		if _back_rect().has_point(pos):
			chosen.emit("back")
			get_viewport().set_input_as_handled()
			return
		var level := _card_at(pos)
		var chip := _chip_at(pos, level)
		if chip >= 0 and NewLadder.pick(game, level, chip):
			chosen.emit("duel")
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		chosen.emit("back")
		get_viewport().set_input_as_handled()


func _character_name() -> String:
	var key := "e"
	if Assets.lang == "a":
		key = "a"
	elif Assets.lang == "s":
		key = "s"
	var names := {"yugi": {"a": "يوغي", "s": "Yugi", "e": "Yugi"},
			"kaiba": {"a": "كايبا", "s": "Kaiba", "e": "Kaiba"},
			"joey": {"a": "جوي", "s": "Joey", "e": "Joey"}}
	return str((names.get(game, names["yugi"]) as Dictionary).get(key, "Yugi"))


## Arabic-Indic digits when the screen is Arabic: western digits next to Arabic words are what
## reordered the header line, because a run of digits inside a right-to-left line is its own
## direction run. Arabic-Indic digits belong to the Arabic run, so the line reads in one order.
func _num(value: Variant) -> String:
	var text := str(value)
	if Assets.lang != "a":
		return text
	var map := {"0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤", "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"}
	var out := ""
	for ch in text:
		out += str(map.get(ch, ch))
	return out


func _t(key_a: String, key_s: String, key_e: String) -> String:
	if Assets.lang == "a":
		return key_a
	if Assets.lang == "s":
		return key_s
	return key_e


## What the header says: the duelist, the ladder, and the level he is on.
func header_lines() -> Array:
	var level := NewLadder.current(game)
	# The level alone. The card underneath already carries الحالي and the stage count, and two
	# numerals side by side here let a reader take the level number for a numerator.
	return [_t("المستويات", "Niveles", "Levels"),
			"%s · %s %s" % [_character_name(),
					_t("المستوى الحالي", "Nivel actual", "Current level"),
					_num(level)]]


func level_line(level: int) -> String:
	return "%s %s" % [_t("المستوى", "Nivel", "Level"), _num(level)]


## "0 of 4" .. "4 of 4", in the words he used for it.
func count_line(level: int) -> String:
	return "%s %s %s" % [_num(NewLadder.cleared_count(game, level)),
			_t("من", "de", "of"), _num(NewLadder.group_count(level))]


func _draw() -> void:
	draw_rect(get_viewport_rect(), Color(0, 0, 0, 0.66), true)
	var font := Assets.ui_font(700)
	draw_rect(PANEL, Color(0.05, 0.07, 0.13, 0.97), true)
	draw_rect(PANEL, Color(0.80, 0.66, 0.30, 0.90), false, 1.5)

	var lines := header_lines()
	draw_string(font, Vector2(PANEL.position.x, PANEL.position.y + 34.0), str(lines[0]),
			HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, 22, Color(0.98, 0.92, 0.72))
	draw_string(font, Vector2(PANEL.position.x, PANEL.position.y + 60.0), str(lines[1]),
			HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x, 13, Color(0.86, 0.88, 0.94))

	var current := NewLadder.current(game)
	for level in range(1, NewLadder.MAX_LEVEL + 1):
		_draw_level(font, level, level == current)

	# رجوع, the band the menu screens hang under their panel.
	var br := _back_rect()
	draw_rect(br, Color(0.06, 0.09, 0.16), true)
	draw_rect(br, Color(0.58, 0.48, 0.24, 0.72), false, 1.0)
	var back := _t("رجوع", "Volver", "Back")
	var bw := font.get_string_size(back, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(br.position.x + (br.size.x - bw) * 0.5,
			br.position.y + (br.size.y + font.get_ascent(12) - font.get_descent(12)) * 0.5),
			back, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.90, 0.92, 0.96))


func _draw_level(font: Font, level: int, is_current: bool) -> void:
	var card := _card_rect(level)
	var open := NewLadder.is_level_open(game, level)
	var done := NewLadder.cleared_count(game, level)
	var complete := NewLadder.is_level_complete(game, level)
	var hovered := _hover == level

	var fill := Color(0.08, 0.12, 0.20, 0.96)
	if is_current:
		fill = Color(0.12, 0.20, 0.34, 0.98)
	elif complete:
		fill = Color(0.10, 0.15, 0.16, 0.96)
	if not open:
		fill = Color(0.06, 0.08, 0.12, 0.90)
	draw_rect(card, fill, true)
	var border := Color(0.58, 0.48, 0.24, 0.72)
	if complete:
		border = Color(0.98, 0.84, 0.36, 0.96)
	elif is_current:
		border = Color(0.72, 0.84, 0.98, 0.96)
	if hovered:
		border = Color(1, 0.96, 0.80)
	draw_rect(card, border, false, 1.5 if (is_current or complete or hovered) else 1.0)

	var name_col := Color(0.90, 0.92, 0.96) if open else Color(0.55, 0.58, 0.64)
	draw_string(font, Vector2(card.position.x + 14.0, card.position.y + 34.0),
			level_line(level), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, name_col)
	var count_col := Color(0.98, 0.92, 0.72)
	if complete:
		count_col = Color(0.98, 0.84, 0.36)
	elif not open:
		count_col = Color(0.66, 0.69, 0.75)
	draw_string(font, Vector2(card.position.x + 14.0, card.position.y + 62.0),
			count_line(level), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, count_col)
	if is_current and not complete:
		draw_string(font, Vector2(card.position.x + 14.0, card.position.y + 84.0),
				_t("الحالي", "Actual", "Current"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
				Color(0.72, 0.84, 0.98, 0.92))
	elif complete:
		draw_string(font, Vector2(card.position.x + 14.0, card.position.y + 84.0),
				_t("مكتمل · يُعاد", "Completo · repetible", "Cleared · replayable"),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.98, 0.84, 0.36, 0.92))

	for index in STAGES_PER_LEVEL:
		_draw_chip(font, level, index)


func _draw_chip(font: Font, level: int, index: int) -> void:
	var r := _chip_rect(level, index)
	var open := NewLadder.is_stage_open(game, level, index)
	var cleared := NewLadder.is_cleared(game, level, index)
	var hovered := _hover == level and _hover_chip == index and open
	var fill := Color(0.06, 0.09, 0.16, 0.95)
	var border := Color(0.40, 0.34, 0.18, 0.80)
	var ink := Color(0.62, 0.64, 0.70)
	if cleared:
		fill = Color(0.62, 0.48, 0.14, 0.96)
		border = Color(0.98, 0.84, 0.36, 0.96)
		ink = Color(1, 0.97, 0.86)
	elif open:
		fill = Color(0.16, 0.28, 0.48, 0.96)
		border = Color(0.72, 0.84, 0.98, 0.96)
		ink = Color(1, 0.98, 0.90)
	if hovered:
		border = Color(1, 1, 1, 1)
	draw_rect(r, fill, true)
	draw_rect(r, border, false, 1.5 if (cleared or open) else 1.0)
	var label := _num(index + 1)
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var base := r.position.y + (r.size.y + font.get_ascent(15) - font.get_descent(15)) * 0.5
	draw_string(font, Vector2(r.position.x + (r.size.x - w) * 0.5, base), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	if not open:
		# a padlock over the number: this stage cannot be played yet
		var c := r.position + r.size * Vector2(0.78, 0.78)
		draw_arc(c + Vector2(0, -3), 3.0, PI, TAU, 8, Color(0.45, 0.47, 0.52), 1.2)
		draw_rect(Rect2(c + Vector2(-3.5, -1), Vector2(7, 6)), Color(0.45, 0.47, 0.52), true)
