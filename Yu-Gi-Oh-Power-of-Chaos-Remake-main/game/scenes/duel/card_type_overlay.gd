extends Node2D
## Tipo vivo sobre la cara de la carta del panel de detalle: cuando DNA Surgery o un
## efecto similar cambia el tipo del ejemplar, cubre la linea de tipo impresa en la
## imagen y dibuja el tipo vivo. Se dibuja en el espacio de la textura (hija del
## Sprite2D de la vista previa, que ya lleva la escala aplicada).

## Posicion de la linea de tipo impresa en cada maquetacion de la imagen (200x290).
const STRIP_AR := Rect2(11, 208, 178, 18)   # imagen arabiga (linea alineada a la derecha)
const STRIP_EN := Rect2(11, 204, 178, 12)   # imagen clasica inglesa (linea a la izquierda)
const INK := Color(0.22, 0.16, 0.10)
const FALLBACK_BG := Color(0.93, 0.87, 0.75)

var type_id := 0
var arabic_layout := false
var _texture: Texture2D
var _bg := FALLBACK_BG


func show_type(p_type_id: int, texture: Texture2D, arabic: bool) -> void:
	if type_id == p_type_id and _texture == texture and arabic_layout == arabic:
		return
	type_id = p_type_id
	_texture = texture
	arabic_layout = arabic
	_bg = _sample_bg()
	visible = type_id > 0 and _texture != null
	queue_redraw()


func clear() -> void:
	show_type(0, null, false)


func _strip() -> Rect2:
	return STRIP_AR if arabic_layout else STRIP_EN


func _sample_bg() -> Color:
	if _texture == null:
		return FALLBACK_BG
	var img := _texture.get_image()
	if img == null or img.is_empty():
		return FALLBACK_BG
	var strip := _strip()
	var sum := Vector3.ZERO
	var n := 0
	var y0 := maxi(0, int(strip.position.y))
	var y1 := mini(img.get_height(), int(strip.position.y + strip.size.y))
	var x0 := maxi(0, int(strip.position.x))
	var x1 := mini(img.get_width(), int(strip.position.x + strip.size.x))
	for y in range(y0, y1):
		for x in range(x0, x1):
			var c := img.get_pixel(x, y)
			var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			if lum > 0.55:
				sum += Vector3(c.r, c.g, c.b)
				n += 1
	if n < 20:
		return FALLBACK_BG
	return Color(sum.x / n, sum.y / n, sum.z / n)


func _draw() -> void:
	if type_id <= 0 or _texture == null:
		return
	var strip := _strip()
	draw_rect(strip, _bg, true)
	var label := ""
	if arabic_layout:
		label = "[%s]" % str(CardDB.TYPE_NAMES_AR.get(type_id, CardDB.type_name(type_id)))
	else:
		label = "[%s]" % CardDB.type_name(type_id)
	var font := Assets.ui_font(700)
	var size := 10
	var baseline := strip.position.y + (strip.size.y + font.get_ascent(size) - font.get_descent(size)) * 0.5
	var align := HORIZONTAL_ALIGNMENT_RIGHT if arabic_layout else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font, Vector2(strip.position.x, baseline), label, align, strip.size.x, size, INK)
