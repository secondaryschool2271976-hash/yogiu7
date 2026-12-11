extends Node2D
##41c920/41c980: la columna pasiva permanece dibujada incluso sin texto.
const CELL := 16
const THUMB_TRAVEL := 112
const LINE_STEP := 19
var _texture: Texture2D
var _scroll: ScrollContainer
var _input_area := Control.new()
## Superficie del recuadro de texto: el dedo la usa para desplazar, la rueda tambien.
var _text_area := Control.new()
var _touch_inside := false
var _native_input := false
var _press_part := 0
var _drag_offset := 0
var _pointer := Vector2i.ZERO
var _repeat := 0.0


func setup(game: String, scroll: ScrollContainer) -> void:
	_texture = Engine.get_main_loop().root.get_node("Assets").texture("%s/duel/detail/scroll_bar.png" % game)
	_scroll = scroll
	_native_input = game == "joey"
	if _input_area.get_parent() == null:
		_input_area.size = Vector2(CELL, 160)
		_input_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_input_area.mouse_force_pass_scroll_events = false
		_input_area.gui_input.connect(_column_input)
		add_child(_input_area)
	if _text_area.get_parent() == null:
		_text_area.mouse_filter = Control.MOUSE_FILTER_STOP
		_text_area.gui_input.connect(_text_input)
		add_child(_text_area)
	#41c920 Joey;411850 Kaiba /4119b0 Yugi conservan su origen propio.
	position = Vector2(186, 364) if game == "joey" else Vector2(189, 365)


func _process(delta: float) -> void:
	if is_instance_valid(_scroll):
		var maximum := _maximum()
		# La columna se dibuja cuando el texto desborda el recuadro, en los tres juegos: si hay
		# algo que desplazar, tiene que poder pulsarse. _native_input queda como dato del original.
		_input_area.mouse_filter = Control.MOUSE_FILTER_STOP if maximum > 0 else Control.MOUSE_FILTER_IGNORE
		# El recuadro entero desplaza, no solo la columna de 16 px: en una pantalla tactil esa
		# columna no es un camino. Sin nada que desplazar, el toque pasa como antes.
		# El Control es hijo de este Node2D, asi que su posicion va relativa a el y no al padre
		# del ScrollContainer: con _scroll.position a secas el recuadro caia 189 px a la derecha
		# y 365 px abajo, y no recibia ni un toque.
		_text_area.position = _scroll.global_position - global_position
		_text_area.size = _scroll.size
		_text_area.mouse_filter = Control.MOUSE_FILTER_STOP if maximum > 0 else Control.MOUSE_FILTER_IGNORE
		if maximum == 0:
			_press_part = 0
		elif _press_part != 0 and _press_part != 3 and _part(_pointer, _scroll.scroll_vertical, maximum) == _press_part:
			_repeat -= NativeClock.ticks(delta)
			if _repeat <= 0:
				var steps := 1 + floori(-_repeat)
				_repeat += steps
				_scroll.scroll_vertical += steps * _part_step(_press_part)
	queue_redraw()


func _maximum() -> int:
	var bar := _scroll.get_v_scroll_bar()
	return maxi(0, int(bar.max_value - bar.page))


## 4867f0/4869a0: flechas de 1 px, pista de 19 px y arrastre del pulgar.
static func _part(at: Vector2i, value: int, maximum: int) -> int:
	if not Rect2i(0, 0, CELL, 160).has_point(at): return 0
	if at.y < CELL: return -1
	if at.y >= 144: return 1
	var thumb := CELL + _thumb_offset(value, maximum)
	if at.y < thumb: return -2
	return 2 if at.y >= thumb + CELL else 3


## Las flechas mueven un paso de RUEDA (una octava parte del recuadro: 17 px en 143), no 1 px.
## Medido en el panel: el texto arabe mas largo de la tabla (3225) deja 210 px de desplazamiento y
## a 1 px por toque eran 211 toques, que en la practica es no llegar nunca; ahora son 14. La rueda
## ya movia 17 desde antes, asi que el paso no es nuevo, solo deja de ser exclusivo de la rueda.
## La pista y el pulgar siguen moviendo LINE_STEP.
func _part_step(part: int) -> int:
	return signi(part) * _wheel_step() if absi(part) == 1 else signi(part) * LINE_STEP


static func _thumb_offset(value: int, maximum: int) -> int:
	return (maximum / 2 + THUMB_TRAVEL * value) / maximum


func _column_input(event: InputEvent) -> void:
	var maximum := _maximum()
	if maximum == 0: return
	if event is InputEventMouseMotion:
		_pointer = Vector2i(event.position.floor())
		if _press_part == 3:
			var thumb := clampi(_pointer.y - CELL - _drag_offset, 0, THUMB_TRAVEL)
			_scroll.scroll_vertical = (THUMB_TRAVEL / 2 + maximum * thumb) / THUMB_TRAVEL
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed:
				_press_part = 0
				return
			_pointer = Vector2i(event.position.floor())
			_press_part = _part(_pointer, _scroll.scroll_vertical, maximum)
			if _press_part == 3:
				_drag_offset = _pointer.y - CELL - _thumb_offset(_scroll.scroll_vertical, maximum)
			elif _press_part != 0:
				_scroll.scroll_vertical += _part_step(_press_part)
				_repeat = 16
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_scroll.scroll_vertical += -LINE_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else LINE_STEP


## El dedo y la rueda sobre el recuadro de texto. La rueda se queda aqui: este Control esta encima
## del ScrollContainer, asi que lo que no se atienda aqui no llega abajo.
func _text_input(event: InputEvent) -> void:
	if not is_instance_valid(_scroll) or _maximum() == 0:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll.scroll_vertical -= _wheel_step()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll.scroll_vertical += _wheel_step()
			get_viewport().set_input_as_handled()



## El dedo. En este proyecto emulate_mouse_from_touch esta apagado (project.godot:73), asi que un
## toque no llega a ningun Control: llega a _input, que es donde lo recoge el puntero del tablero.
## Por eso el arrastre se atiende aqui y se marca como usado, o el tablero se lleva el mismo gesto.
func _input(event: InputEvent) -> void:
	if not is_instance_valid(_scroll) or _maximum() == 0:
		return
	if event is InputEventScreenTouch:
		_touch_inside = event.pressed and _touch_rect().has_point(event.position)
	if event is InputEventScreenDrag and _touch_inside:
		_scroll.scroll_vertical -= int(round(event.relative.y))
		get_viewport().set_input_as_handled()


## El paso que ya usaba el ScrollContainer con la rueda: una octava parte del recuadro. Medido en
## el arbol sin tocar: 17 px en yugi (143 px de recuadro) y 17 en joey (142), o sea el suelo de la
## octava parte, no su redondeo.
func _wheel_step() -> int:
	return maxi(1, floori(_scroll.size.y / 8.0))


## Donde cuenta el dedo: el recuadro de texto y tambien la columna de 16 px. Un arrastre que
## empieza sobre la columna no movia nada (medido: 0 px), y en un telefono la columna es parte del
## mismo recuadro: el dedo no elige donde caer.
func _touch_rect() -> Rect2:
	var rect := _scroll.get_global_rect()
	if is_instance_valid(_input_area) and _maximum() > 0:
		rect = rect.merge(_input_area.get_global_rect())
	return rect


static func plan(active: bool, value: int, maximum: int, state: int = 0) -> Array:
	# Sin una pista entre las flechas, el pulgar y las flechas se leian como tres adornos
	# sueltos. La pista es una ranura dibujada, no el arte de la columna pasiva: ese arte es una
	# barra dorada que se confunde con el marco del recuadro.
	if not active: return [{"x":186,"y":364,"rect":[0,0,16,162]}]
	var offset := _thumb_offset(value, maximum)
	return [{"x":186,"y":364,"rect":[0,0,16,162],"kind":"track"},
		{"x":186,"y":364,"rect":[32 if state == -1 else 16,0,48 if state == -1 else 32,16]},
		{"x":186,"y":508,"rect":[32 if state == 1 else 16,144,48 if state == 1 else 32,160]},
		{"x":186,"y":380+offset,"rect":[16,16,32,32]}]
func _draw() -> void:
	if _texture == null or not is_instance_valid(_scroll): return
	var bar := _scroll.get_v_scroll_bar()
	var maximum := _maximum()
	var state := _press_part if absi(_press_part) == 1 and maximum > 0 \
			and _part(_pointer, int(bar.value), maximum) == _press_part else 0
	for row in plan(maximum > 0, int(bar.value), maxi(1, maximum), state):
		if row.get("kind", "") == "track":
			# Pista: un hilo de un pixel, no un segundo marco.
			draw_rect(Rect2(7, CELL, 1, 128), Color(0.95, 0.88, 0.70, 0.22))
			continue
		var r: Array = row.rect
		var rect := Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1])
		draw_texture_rect_region(_texture, Rect2(Vector2(row.x,row.y)-Vector2(186,364),rect.size),rect)
