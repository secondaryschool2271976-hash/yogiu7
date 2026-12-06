extends Node2D
## Nivel del duelista en la pantalla de modo de duelo (مبارزة فردية / مباراة كاملة).
##
## Va centrado bajo el titulo, en la banda libre entre el logo y el panel del menu: 6 px por
## encima del borde superior del panel, 242x14. El rect se calcula desde el rect del panel de
## cada personaje (title_screen._open_menu), no desde una posicion fija: el panel de Joey es
## 400x200 en (200,320) y el de Kaiba 347x240 en (227,330).
const WIDTH := 242.0
const HEIGHT := 14.0
const GAP := 6.0
const FONT_SIZE := 12

var game := "yugi"


## `panel_pos` y `panel_size` son el rect real del panel del menu de duelo.
func setup(game_id: String, panel_pos: Vector2, panel_size: Vector2) -> void:
	game = game_id
	position = Vector2(panel_pos.x + (panel_size.x - WIDTH) * 0.5, panel_pos.y - GAP - HEIGHT)
	z_index = 95
	queue_redraw()


func text() -> String:
	var fresh := NewLadder.is_active(game)
	var level := NewLadder.current(game) if fresh else DuelLevel.current(game)
	var done := NewLadder.beaten_count(game) if fresh else DuelLevel.beaten_count(game)
	var total := NewLadder.total_cells(game) if fresh else DuelLevel.total_cells(game)
	if Assets.lang == "a":
		return "المستوى %d · %d/%d" % [level, done, total]
	if Assets.lang == "s":
		return "Nivel %d · %d/%d" % [level, done, total]
	return "Level %d · %d/%d" % [level, done, total]


func _draw() -> void:
	var size := Vector2(WIDTH, HEIGHT)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.11, 0.86), true)
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), Color(0.80, 0.66, 0.30, 0.90), false, 1.0)
	var font := Assets.ui_font(700)
	var label := text()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var baseline := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2((size.x - width) * 0.5, baseline), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.98, 0.92, 0.72))
