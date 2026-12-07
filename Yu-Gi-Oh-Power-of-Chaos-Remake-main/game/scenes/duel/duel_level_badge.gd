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


## Franja libre del tablero: la caja de LP del jugador acaba en x=180 y la primera carta de la
## mano empieza en x=288.
const BAND_LEFT := 180.0
const BAND_RIGHT := 286.0
const PAD := 6.0


## La caja se mide desde su propio texto: con 66 fijos la forma con fraccion ("المستوى 1 · 0/4")
## mide 99 px a 12 pt y se salia 33 px del borde dorado. No se encoge el texto: las dos pantallas
## (menu de duelo y tablero) tienen que decir lo mismo.
func badge_width() -> float:
	var font := Assets.ui_font(700)
	var w := font.get_string_size(text(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	return maxf(BADGE_WIDTH, w + PAD)


## The board prints the level and its progress. A deck picked in the setup replaces the ladder, so
## there the badge says so instead - but in the short form: the strip's "مجموعة مختارة · بدون تقدم"
## measures 166 px against a 106 px band and would run over the LP box and the first hand card,
## while "مجموعة مختارة" fits. The badge is the only place a duel says a deck was picked, so the
## fact stays and only the words get shorter.
func text() -> String:
	if _chosen_deck():
		if Assets.lang == "a":
			return "مجموعة مختارة"
		if Assets.lang == "s":
			return "Mazo elegido"
		return "Chosen deck"
	return ladder_text()


func setup_on_duel(game_id: String, pos: Vector2) -> void:
	game = game_id
	var w := badge_width()
	# Crece hacia la izquierda desde el borde derecho de la franja, para no tocar la primera
	# carta de la mano; nunca pasa de x=180 (la caja de LP).
	var x := pos.x
	if x + w > BAND_RIGHT:
		x = maxf(BAND_LEFT, BAND_RIGHT - w)
	position = Vector2(x, pos.y)
	z_index = 60
	queue_redraw()


func _draw() -> void:
	var size := Vector2(badge_width(), HEIGHT)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.11, 0.86), true)
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), Color(0.80, 0.66, 0.30, 0.90), false, 1.0)
	var font := Assets.ui_font(700)
	var label := text()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var baseline := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2((size.x - width) * 0.5, baseline), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.98, 0.92, 0.72))
