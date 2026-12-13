extends Control
## La estrella de favoritos. Un solo dibujo y un solo gesto para las dos listas de la casa: la
## carta grande del editor de mazos y cada fila del selector de mazos. Al ser el mismo Control en
## los dos sitios, no pueden separarse ni en el dibujo ni en la forma de responder al dedo.
##
## El gesto: un clic o un toque que baja y sube DENTRO de la estrella cambia el estado. Un clic que
## baja aqui y se va fuera (arrastre, o el dedo que empieza a desplazar una lista) la deja como
## estaba, y no cambia nada mas: el blanco es suyo y el resto de la pantalla no lo ve.
## Es la regla de la casa para un toque: manda el punto donde baja el dedo, y salirse del blanco
## lo cancela. Un dedo que sale y vuelve a entrar NO vuelve a armarse: solo se arma al bajar.

signal toggled(on: bool)

var on := false:
	set(value):
		if on == value:
			return
		on = value
		queue_redraw()
## Placa oscura detras de la estrella: el arte de una carta o el fondo de una fila pueden ser
## claros justo ahi, y un contorno blanco sobre blanco no se ve.
var plate := true
var _armed := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_exited.connect(func() -> void: _armed = false)


func _draw() -> void:
	draw_star(self, Rect2(Vector2.ZERO, size), on, plate)


## Un toque limpio ya decidido por quien lo recibio (el selector de mazos tiene su propio camino
## tactil y filtra el arrastre antes de llegar aqui). Hace exactamente lo mismo que la suelta de
## un clic dentro de la estrella.
func tap() -> void:
	_armed = false
	on = not on
	toggled.emit(on)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_armed = true
		elif _armed:
			# La suelta se entrega al Control que recibio la pulsacion, aunque el dedo este ya
			# fuera: por eso se comprueba el punto. Un arrastre suelta fuera y no cambia nada.
			_armed = false
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				on = not on
				toggled.emit(on)
		accept_event()
		return
	if event is InputEventMouseMotion and _armed:
		if not Rect2(Vector2.ZERO, size).has_point(event.position):
			_armed = false


## Cinco puntas: radio exterior r, interior 0.42 r (la proporcion con la que se lee una estrella).
static func star_points(center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var r: float = radius if i % 2 == 0 else radius * 0.42
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


## El dibujo: la placa, y encima la estrella llena (marcada) o solo el contorno (sin marcar).
static func draw_star(canvas: CanvasItem, rect: Rect2, filled: bool, with_plate := true) -> void:
	if with_plate:
		canvas.draw_rect(rect, Color(0.04, 0.06, 0.11, 0.62), true)
		canvas.draw_rect(rect, Color(0.92, 0.76, 0.36, 0.80), false, 1.0)
	var pts := star_points(rect.position + rect.size / 2.0, minf(rect.size.x, rect.size.y) * 0.36)
	var outline := pts.duplicate()
	outline.append(pts[0])
	if filled:
		canvas.draw_colored_polygon(pts, Color(1.0, 0.84, 0.30, 1.0))
		canvas.draw_polyline(outline, Color(0.42, 0.26, 0.02, 0.95), 1.2)
	else:
		# Doble trazo: el fondo puede ser claro, y un contorno solo blanco desapareceria.
		canvas.draw_polyline(outline, Color(0, 0, 0, 0.55), 3.0)
		canvas.draw_polyline(outline, Color(1.0, 0.96, 0.86, 0.95), 1.6)
