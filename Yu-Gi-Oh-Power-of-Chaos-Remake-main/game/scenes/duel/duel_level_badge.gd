extends "res://scenes/title/duel_level_strip.gd"
## Nivel del duelista tambien en la pantalla de duelo.
##
## Reusa text() del strip del menu de duelo (duel_level_strip.gd) a proposito: el numero que se
## pinta aqui sale de la MISMA fuente que decide la dificultad (NewLadder / DuelLevel segun
## NewLadder.is_active), no de un segundo contador que pueda desviarse.
##
## El rect lo elige la escena. NO va dentro del panel de detalle: con una carta bajo el puntero
## ese panel se llena de nombre, tipo, texto y ATK/DEF y llega hasta y=568 en el lienzo de 800x600,
## asi que cualquier banda ahi dentro (y=500, y=480) queda tapada. Va en la franja libre entre la
## caja de LP del jugador (acaba en x=180) y la primera carta de la mano (empieza en x=288).
const BADGE_WIDTH := 66.0


func setup_on_duel(game_id: String, pos: Vector2) -> void:
	game = game_id
	position = pos
	z_index = 60
	queue_redraw()


func _draw() -> void:
	var size := Vector2(BADGE_WIDTH, HEIGHT)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.11, 0.86), true)
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), Color(0.80, 0.66, 0.30, 0.90), false, 1.0)
	var font := Assets.ui_font(700)
	var label := text()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var baseline := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2((size.x - width) * 0.5, baseline), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.98, 0.92, 0.72))
