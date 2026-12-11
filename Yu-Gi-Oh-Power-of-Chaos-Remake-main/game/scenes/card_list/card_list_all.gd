extends "res://scenes/card_list/card_list.gd"
## Pantalla aparte de la lista de cartas: la misma rejilla, los mismos filtros y el mismo orden,
## pero dibuja el arte de TODAS las cartas, tambien las que el perfil no tiene, y marca con un
## marco las que si tiene. La lista normal no cambia: sigue dibujando el reverso de lo que no se
## posee (card_list.gd _shown_at devuelve 0 cuando _owned() es falso).
##
## Se entra desde la entrada propia del menu principal, no con un interruptor en la lista normal:
## son dos pantallas y la normal conserva su comportamiento.

## Marco de carta poseida. Verde azulado oscuro: complementario del oro y el pergamino del panel,
## asi que separa sin brillar, y aguanta el contraste a 800x600 y a 1280x800.
const OWNED_FRAME := Color(0.09, 0.34, 0.31, 1.0)
const OWNED_FRAME_DARK := Color(0.03, 0.14, 0.12, 1.0)


## Devuelve el indice propio de la carta en vez del 0 del reverso: _mini() pide la textura por ese
## indice, asi que una carta sin poseer tambien acaba dibujando su cara.
func _shown_at(i: int) -> int:
	if i < 0 or i >= _cards.size():
		return -1
	return int(_cards[i]["index"])


func _draw() -> void:
	_draw_ops(self, 0)
	_draw_owned_frames(self)


func _draw_owned_frames(canvas: CanvasItem) -> void:
	if _page < 0:
		return
	for row in ROWS:
		for col in COLS:
			var i := _page * PER_PAGE + row * COLS + col
			if i < 0 or i >= _cards.size():
				continue
			if not _owned(_cards[i]):
				continue
			var at := Vector2(_origin) + Vector2(col * PITCH.x, row * PITCH.y)
			var cell := Rect2(at, Vector2(MINI))
			canvas.draw_rect(cell.grow(1.0), OWNED_FRAME_DARK, false, 1.0)
			canvas.draw_rect(cell.grow(2.0), OWNED_FRAME, false, 2.0)


## Hueco reservado para el recuento de cartas: pendiente de saber si es cantidad por carta o el
## total de la coleccion, asi que aqui queda el sitio y no se dibuja nada todavia.
func _count_rect() -> Rect2:
	return Rect2(_origin.x, _origin.y + ROWS * PITCH.y + 8, COLS * PITCH.x, 16)
