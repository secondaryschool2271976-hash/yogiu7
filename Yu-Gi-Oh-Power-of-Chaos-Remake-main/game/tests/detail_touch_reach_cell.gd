extends "res://scenes/duel/replay_viewer.gd"
## Cell del recuadro de detalle del duelo: el texto esta entero y lo que falla es llegar al final
## con el dedo.
##
##   Texto (tiene que estar verde ya): la etiqueta lleva todas las palabras de la carta, todas las
##   lineas estan maquetadas, y la rueda llega a la ultima linea.
##   Dedo (rojo antes del arreglo): un arrastre de dedo sobre el recuadro lo mueve una cantidad
##   visible y llega a la ultima linea.
##
## La carta es la de efecto arabe mas largo del pool, no una cualquiera: con una corta el defecto
## no se ve y todas las comprobaciones pasarian sin decir nada.
##
##   xvfb-run -a godot --path game res://tests/detail_touch_reach_cell.tscn -- --game=yugi
## Sale con 1 si alguna comprobacion falla.

const DRAG_STEPS := 12
const DRAG_STEP_PX := 6

var _checks := 0
var _fails := 0
var _game := "yugi"

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="):
			_game = a.substr(7)
	super(_game, "replay")


func _ready() -> void:
	Assets.lang = "a"
	Assets.set_language("a")
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_setup_detail()
	await get_tree().process_frame
	var pick := _longest_effect()
	_set_preview(int(pick["id"]))
	for i in 6:
		await get_tree().process_frame
	var scroll := _description.get_parent() as ScrollContainer
	var room := _room(scroll)
	var parsed := _description.get_parsed_text()
	var tail := str(pick["body"]).right(40).strip_edges()
	print("== %s: card %d, %d chars, box %.0f px, content %.0f px, font %d px, %d lines, room %d"
			% [_game, int(pick["id"]), int(pick["chars"]), scroll.size.y,
			_description.get_content_height(), _description.get_theme_font_size("normal_font_size"),
			_description.get_line_count(), room])

	# --- el texto esta entero ---------------------------------------------------------------
	_check("the box ends with the card's last words",
			parsed.find(tail) >= 0, "tail='%s'" % tail)
	_check("every line of the text is laid out",
			_description.get_line_count() >= 8 and _description.get_visible_line_count() == _description.get_line_count(),
			"%d lines, %d visible" % [_description.get_line_count(), _description.get_visible_line_count()])
	_check("the text is longer than the box, so the end is below the fold", room > 0, "room %d" % room)

	# --- la rueda llega al final ------------------------------------------------------------
	scroll.scroll_vertical = 0
	for i in 3:
		await get_tree().process_frame
	await _wheel(scroll, 200)
	print("wheel: %d of %d" % [int(scroll.scroll_vertical), room])
	_check("the wheel reaches the last line", int(scroll.scroll_vertical) >= room, "wheel %d of %d" % [int(scroll.scroll_vertical), room])

	# --- el dedo: lo que falla hoy ----------------------------------------------------------
	scroll.scroll_vertical = 0
	for i in 3:
		await get_tree().process_frame
	await _drag(scroll, Vector2(100, 460), Vector2(100, 460 - DRAG_STEPS * DRAG_STEP_PX))
	var after_one := int(scroll.scroll_vertical)
	print("one finger drag: %d of %d" % [after_one, room])
	_check("a finger drag moves the box a visible amount", after_one >= DRAG_STEP_PX * 4,
			"moved %d px, wheel moves 17 per notch" % after_one)
	for i in 20:
		await _drag(scroll, Vector2(100, 460), Vector2(100, 460 - DRAG_STEPS * DRAG_STEP_PX))
	var after_many := int(scroll.scroll_vertical)
	print("finger drags to the end: %d of %d" % [after_many, room])
	_check("finger drags reach the last line", after_many >= room, "finger %d of %d" % [after_many, room])

	print("== detail touch reach %s: %d checks, %d failed" % [_game, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _longest_effect() -> Dictionary:
	var best := {"id": 0, "chars": 0, "body": ""}
	for card in CardDB.usable_in(_game):
		var body := str(CardDB.text(card, "descriptions"))
		if body.length() > int(best["chars"]):
			best = {"id": int(card.get("internal_id", 0)), "chars": body.length(), "body": body}
	return best


## Lo que hay que desplazar de verdad: el contenido menos el recuadro. La barra de Joey informa un
## maximo mayor que su tope real, asi que el tope se mide por el contenido y no por la barra.
func _room(scroll: ScrollContainer) -> int:
	return int(maxf(0.0, _description.get_content_height() - scroll.size.y))


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


## Rueda de verdad: eventos de rueda hasta que el recuadro deja de moverse o se acaban.
func _wheel(scroll: ScrollContainer, notches: int) -> void:
	for i in notches:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
		ev.pressed = true
		ev.position = Vector2(100, 430)
		ev.global_position = ev.position
		get_viewport().push_input(ev, false)
		await get_tree().process_frame
	await get_tree().process_frame


## Un dedo de verdad: toque, arrastre en pasos y suelta, empujados al viewport como en un movil.
func _drag(scroll: ScrollContainer, from: Vector2, to: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = from
	get_viewport().push_input(touch, false)
	# relative es lo que lee cualquier manejador de arrastre: sin el, un arrastre sintetico miente
	# (llega con relative 0) y el defecto parece del panel cuando es del arnes.
	var prev := from
	for i in DRAG_STEPS:
		var pos := from.lerp(to, float(i + 1) / float(DRAG_STEPS))
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = pos
		d.relative = pos - prev
		prev = pos
		get_viewport().push_input(d, false)
		await get_tree().process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = to
	get_viewport().push_input(up, false)
	for i in 3:
		await get_tree().process_frame
