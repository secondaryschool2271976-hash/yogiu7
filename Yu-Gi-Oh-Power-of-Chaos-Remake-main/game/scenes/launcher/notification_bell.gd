extends Button
## The bell in the main menu, at the left end of the row the update-check pill sits at the right end
## of. Gold glyph on the same SURFACE pad as the pills around it, plus a red dot while a message is
## unseen.
##
## Drawn with primitives, like ProfileAvatar: the repository ships no icon art, and drawing it keeps
## it sharp at any window size (the phone canvas draws this at 1148x537, the design canvas at 800x600).

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

## Unseen messages. 0 draws no dot.
var unseen := 0

var _hover := false


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())


func set_unseen(value: int) -> void:
	var next := maxi(value, 0)
	if next == unseen:
		return
	unseen = next
	queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	var radius := maxf(minf(size.x, size.y) * 0.5 - 1.0, 1.0)
	var hot := _hover or button_pressed
	draw_circle(centre, radius, DialogTheme.SURFACE_HOVER if hot else DialogTheme.SURFACE)
	draw_arc(centre, radius, 0.0, TAU, 40, DialogTheme.GOLD if hot else Color(DialogTheme.CYAN, 0.55), 1.5, true)
	_draw_bell(centre, radius * 0.66, DialogTheme.GOLD_LIGHT)
	if unseen > 0:
		# Dark ring first so the dot reads on top of the gold glyph at 34px, and kept inside the
		# button's rect so it never draws over the bar above it.
		var dot := centre + Vector2(radius * 0.58, -radius * 0.58)
		draw_circle(dot, 4.8, Color(0.02, 0.03, 0.08, 0.96))
		draw_circle(dot, 3.6, Color(0.95, 0.24, 0.24))


func _draw_bell(c: Vector2, g: float, ink: Color) -> void:
	# Dome: the top half of an ellipse, then the skirt flares out to the rim.
	var body := PackedVector2Array()
	for i in 17:
		var a := PI + float(i) / 16.0 * PI
		body.append(c + Vector2(cos(a) * g * 0.60, -g * 0.12 + sin(a) * g * 0.60))
	body.append(c + Vector2(g * 0.84, g * 0.52))
	body.append(c + Vector2(-g * 0.84, g * 0.52))
	draw_colored_polygon(body, ink)
	# Handle, rim and clapper.
	draw_circle(c + Vector2(0.0, -g * 0.80), g * 0.13, ink)
	draw_line(c + Vector2(-g * 0.96, g * 0.52), c + Vector2(g * 0.96, g * 0.52), ink, 2.0, true)
	draw_circle(c + Vector2(0.0, g * 0.78), g * 0.17, ink)
