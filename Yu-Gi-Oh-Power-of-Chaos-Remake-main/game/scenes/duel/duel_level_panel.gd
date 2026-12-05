extends Node2D
## Panel del nivel del duelista en la pantalla del duelo.
##
## Rect: la banda vacia entre la fila de campo del jugador (cartas de 424 a 496) y su mano
## (cartas desde 512), centrada en el campo. No toca ninguna carta, mano ni zona de campo:
## el rect se comprueba con duel_level_panel_test.gd contra las medidas de DuelGeometry.
const RECT := Rect2(404, 496, 242, 14)
const FONT_SIZE := 12

var game := "yugi"
var level := 1


func setup(game_id: String) -> void:
	game = game_id
	level = DuelLevel.current(game)
	position = RECT.position
	z_index = 95
	queue_redraw()


func refresh() -> void:
	level = DuelLevel.current(game)
	queue_redraw()


func text() -> String:
	if Assets.lang == "a":
		return "المستوى %d" % level
	if Assets.lang == "s":
		return "Nivel %d" % level
	return "Level %d" % level


func _draw() -> void:
	var size := RECT.size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.11, 0.86), true)
	# Borde dentro del rect: un trazo centrado en el borde se sale medio pixel y tocaria la fila
	# de campo de abajo (496) y la orilla izquierda.
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), Color(0.80, 0.66, 0.30, 0.90), false, 1.0)
	var font := Assets.ui_font(700)
	var label := text()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var baseline := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2((size.x - width) * 0.5, baseline), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.98, 0.92, 0.72))
