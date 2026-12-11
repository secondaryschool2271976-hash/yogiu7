extends Node2D
## Fila "volver" del menu de modo de duelo, dibujada FUERA del arte y por debajo del panel.
##
## No puede ser una quinta opcion del panel: la altura de fila es la altura de la textura
## dividida por el numero de opciones (title_screen._row_height), asi que una quinta fila
## aplastaria las cuatro de verdad y sus marcos de brillo. Va como el nivel: una placa suelta.
## El clic fuera del panel ya volvia al menu principal; esto solo le da un sitio visible.
const WIDTH := 242.0
const HEIGHT := 16.0
const GAP := 4.0
const FONT_SIZE := 12

var game := "yugi"
var hovered := false


## `panel_pos` y `panel_size` son el rect real del panel del menu de duelo.
## `panel_pos` y `panel_size` son el rect de la TEXTURA del panel. La fila va debajo, fuera del
## marco: colgarla de la ultima fila la dibujaba encima del borde inferior y parecia un parche.
func setup(game_id: String, panel_pos: Vector2, panel_size: Vector2) -> void:
	game = game_id
	var y := minf(panel_pos.y + panel_size.y + GAP, 600.0 - HEIGHT - 2.0)
	position = Vector2(panel_pos.x + (panel_size.x - WIDTH) * 0.5, y)
	z_index = 95
	queue_redraw()


func label() -> String:
	if Assets.lang == "a":
		return "رجوع إلى القائمة"
	if Assets.lang == "s":
		return "Volver al menu"
	return "Back to menu"


func rect() -> Rect2:
	return Rect2(position, Vector2(WIDTH, HEIGHT))


func contains(point: Vector2) -> bool:
	return rect().has_point(point)


func set_hovered(value: bool) -> void:
	if value == hovered:
		return
	hovered = value
	queue_redraw()


func _draw() -> void:
	var size := Vector2(WIDTH, HEIGHT)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.14, 0.25, 0.44) if hovered else Color(0.06, 0.09, 0.16), true)
	draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0),
			Color(0.98, 0.84, 0.36, 0.96) if hovered else Color(0.58, 0.48, 0.24, 0.72), false, 1.0)
	var font := Assets.ui_font(700)
	var text := label()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var baseline := (size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2((size.x - width) * 0.5, baseline), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
			Color(1, 0.96, 0.80) if hovered else Color(0.90, 0.92, 0.96))
