extends Button
## Round avatar for the top bar and for the icon grid in the profile panel.
##
## The eight built-in icons are drawn here with primitives: the repository ships no avatar art, and
## drawing them keeps them sharp at any window size (the top bar is 32px at 800x600 and 58px on a
## 2340-wide screen). A picture the user picks from the device is drawn from
## <PoC Data>/profile/<key>.png, already cropped square and masked to a circle by ProfileStore.

const ProfileStore := preload("res://core/profile_store.gd")
const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

const ICON_COLORS := [
	Color(0.18, 0.84, 1.00),   # 0 duelist
	Color(0.54, 0.31, 0.98),   # 1 dragon
	Color(0.96, 0.77, 0.28),   # 2 spellcaster
	Color(0.80, 0.60, 0.18),   # 3 millennium eye
	Color(0.38, 0.64, 0.98),   # 4 warrior
	Color(0.88, 0.28, 0.32),   # 5 fiend
	Color(0.95, 0.55, 0.86),   # 6 fairy
	Color(0.22, 0.78, 0.58),   # 7 spell card
]

var player_id := ""
var preset_index := 0
var use_custom := false
var show_ring := true
## Shrinks the drawn disc inside the button's rect, in pixels. 0 draws it at the full size. The
## Android top bar uses it to get a finger-sized touch box around the same 32px disc the desktop
## bar draws, so the two menus look the same and the phone gets a bigger target.
var hit_pad := 0.0
## The picker marks the icon this profile is using: gold ring instead of the cyan one.
var chosen := false

var _tex: Texture2D = null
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


## Shows the avatar this profile has saved on disk.
func load_profile(pid: String) -> void:
	player_id = pid
	preset_index = ProfileStore.preset(pid)
	use_custom = ProfileStore.has_custom(pid)
	_tex = ProfileStore.texture(pid) if use_custom else null
	queue_redraw()


## Shows one built-in icon, for the picker cells.
func preview(index: int) -> void:
	preset_index = clampi(index, 0, ProfileStore.PRESET_COUNT - 1)
	use_custom = false
	_tex = null
	queue_redraw()


func _draw() -> void:
	var radius := maxf(minf(size.x, size.y) * 0.5 - hit_pad, 1.0)
	var centre := size * 0.5
	draw_circle(centre, radius, Color(0.03, 0.05, 0.12, 0.96))
	if use_custom and _tex != null:
		draw_texture_rect(_tex, Rect2(centre - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false)
	else:
		_draw_icon(preset_index, centre, radius * 0.84)
	if show_ring:
		var ring := DialogTheme.GOLD if (_hover or button_pressed or chosen) else Color(DialogTheme.CYAN, 0.85)
		draw_arc(centre, maxf(radius - 1.0, 1.0), 0.0, TAU, 40, ring, 3.0 if chosen else 2.0, true)


func _poly(centre: Vector2, r: float, points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(centre + p * r)
	return out


func _draw_icon(index: int, c: Vector2, r: float) -> void:
	var ink: Color = ICON_COLORS[clampi(index, 0, ICON_COLORS.size() - 1)]
	var dark := Color(0.02, 0.03, 0.08, 0.55)
	match index:
		0:  # duelist: head and shoulders
			draw_circle(c + Vector2(0.0, -0.18) * r, 0.36 * r, ink)
			draw_colored_polygon(_poly(c, r, [Vector2(-0.62, 0.62), Vector2(-0.5, 0.16), Vector2(0.0, 0.02),
					Vector2(0.5, 0.16), Vector2(0.62, 0.62)]), ink)
		1:  # dragon: horned head between two wings
			draw_colored_polygon(_poly(c, r, [Vector2(-0.92, -0.12), Vector2(-0.24, 0.1), Vector2(-0.24, 0.62),
					Vector2(-0.92, 0.36)]), ink)
			draw_colored_polygon(_poly(c, r, [Vector2(0.92, -0.12), Vector2(0.24, 0.1), Vector2(0.24, 0.62),
					Vector2(0.92, 0.36)]), ink)
			draw_colored_polygon(_poly(c, r, [Vector2(-0.3, -0.62), Vector2(0.0, -0.9), Vector2(0.3, -0.62),
					Vector2(0.22, 0.62), Vector2(-0.22, 0.62)]), ink)
			draw_circle(c + Vector2(-0.09, -0.2) * r, 0.07 * r, dark)
			draw_circle(c + Vector2(0.09, -0.2) * r, 0.07 * r, dark)
		2:  # spellcaster: pointed hat over a head
			draw_colored_polygon(_poly(c, r, [Vector2(-0.62, 0.02), Vector2(0.62, 0.02), Vector2(0.62, 0.16),
					Vector2(-0.62, 0.16)]), ink)
			draw_colored_polygon(_poly(c, r, [Vector2(-0.34, 0.02), Vector2(0.06, -0.86), Vector2(0.4, 0.02)]), ink)
			draw_circle(c + Vector2(0.0, 0.44) * r, 0.3 * r, ink)
		3:  # millennium eye
			draw_colored_polygon(_poly(c, r, [Vector2(-0.86, 0.0), Vector2(0.0, -0.5), Vector2(0.86, 0.0),
					Vector2(0.0, 0.5)]), ink)
			draw_circle(c, 0.22 * r, dark)
			draw_circle(c, 0.1 * r, ink)
		4:  # warrior: helmet with a crest
			draw_colored_polygon(_poly(c, r, [Vector2(-0.6, 0.55), Vector2(-0.52, -0.1), Vector2(-0.3, -0.62),
					Vector2(0.3, -0.62), Vector2(0.52, -0.1), Vector2(0.6, 0.55)]), ink)
			draw_colored_polygon(_poly(c, r, [Vector2(-0.36, -0.04), Vector2(0.36, -0.04), Vector2(0.3, 0.16),
					Vector2(-0.3, 0.16)]), dark)
		5:  # fiend: two horns over glowing eyes
			draw_colored_polygon(_poly(c, r, [Vector2(-0.72, -0.86), Vector2(-0.16, -0.2), Vector2(-0.5, -0.02)]), ink)
			draw_colored_polygon(_poly(c, r, [Vector2(0.72, -0.86), Vector2(0.16, -0.2), Vector2(0.5, -0.02)]), ink)
			draw_circle(c + Vector2(0.0, 0.28) * r, 0.5 * r, ink)
			draw_circle(c + Vector2(-0.18, 0.24) * r, 0.09 * r, dark)
			draw_circle(c + Vector2(0.18, 0.24) * r, 0.09 * r, dark)
		6:  # fairy: five-point star
			var star := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + float(i) * PI / 5.0
				var rad := r * (0.86 if i % 2 == 0 else 0.36)
				star.append(c + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(star, ink)
		7:  # spell card
			draw_colored_polygon(_poly(c, r, [Vector2(-0.5, -0.72), Vector2(0.5, -0.72), Vector2(0.5, 0.72),
					Vector2(-0.5, 0.72)]), ink)
			draw_colored_polygon(_poly(c, r, [Vector2(-0.34, -0.54), Vector2(0.34, -0.54), Vector2(0.34, 0.2),
					Vector2(-0.34, 0.2)]), dark)
			draw_circle(c + Vector2(0.0, 0.44) * r, 0.14 * r, dark)
