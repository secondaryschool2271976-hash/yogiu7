extends Control
## Static picker, one resident animation, and one sound entry point. Transport stays in duel_chat_panel.

const ASSET_DIR := "res://assets/duel_emotes/"
static var _thumbnails: Texture2D
## load(), not preload(): a preload of a non-script resource fails to resolve when this script is
## compiled by a --script run or a late scene load, and the engine reports it as "Could not preload
## resource file", which reads like a missing asset. See tests/launcher/challenge_toast_reach_cell.gd.
static func thumbnails() -> Texture2D:
	if _thumbnails == null:
		_thumbnails = load("res://assets/duel_emotes/thumbnails.png")
	return _thumbnails
# Original 24 fps frame counts in sticker-01..31 order. The baked atlas keeps 0,2,4,...
const SOURCE_FRAMES := [57, 60, 60, 60, 60, 42, 60, 58, 58, 60, 60, 60, 60, 57, 58, 55,
	60, 60, 60, 46, 57, 60, 60, 59, 57, 60, 58, 60, 60, 56, 59]
const COUNT := 31
const TILE := 68
const GAP := 6
## Panel del selector: se abre en el borde izquierdo del lienzo, encima del boton que lo abre.
const PICKER_SIZE := Vector2(248, 204)
const CANVAS := Vector2(800, 600)
## Holgura entre el boton de emotes y el borde inferior del panel.
const PICKER_GAP := 6.0
## Boton por defecto (duel_chat_panel lo coloca y vuelve a llamar a place_left_edge).
const DEFAULT_BUTTON := Rect2(4, 552, 44, 44)
const CELL := 256
## Escala con la que se dibuja cada fotograma del atlas (256 px -> 192 px dibujados).
const STICKER_SCALE := 0.75
## Franja de la columna izquierda donde vive el emoticono en curso: el borde derecho de la vista
## previa de la carta (DuelGeometry.PREVIEW_RECT acaba en x=205), 6 px de aire sobre el recuadro de
## instrucciones (replay_viewer.gd _setup_detail lo abre en y=365) y 3 px dentro del borde derecho.
const COLUMN_RIGHT := 205.0
const INSTRUCTIONS_TOP := 365.0
const SLOT_INSET := 3.0
const SLOT_GAP := 6.0
const GOLD := Color(0.85, 0.70, 0.28, 0.96)
const DARK := Color(0.04, 0.06, 0.12, 0.98)
const KEY := "duel_emotes_muted"
# Numeric bounded tokens are CHAT payloads, not a new packet or a URL. Old clients see text.
const PREFIX := "[sticker:"

signal picked(id: int)
signal closed

var _panel: PanelContainer
var _scroll: ScrollContainer
var _mute_button: CheckButton
var _tiles: Array[Button] = []
var _sprite := AnimatedSprite2D.new()
var _audio := AudioStreamPlayer.new()
var _mute := false
var _next_sticker := 0
## Ultimo lienzo recibido por place_left_edge: la franja del emoticono se calcula desde aqui, no
## desde el viewport (ver sticker_rect).
var _canvas := Rect2(Vector2.ZERO, CANVAS)
var _touch_index := -1
var _touch_start := Vector2.ZERO
var _touch_scroll := 0
var _touch_scrolling := false


static func token(id: int) -> String:
	return "%s%02d]" % [PREFIX, id]


static func token_id(text: String) -> int:
	if not text.begins_with(PREFIX) or text.length() != PREFIX.length() + 3 or not text.ends_with("]"):
		return 0
	var id := text.substr(PREFIX.length(), 2).to_int()
	return id if id >= 1 and id <= COUNT and text == token(id) else 0


static func words(ar: String, es: String, en: String) -> String:
	match Assets.lang:
		"a": return ar
		"s": return es
		_: return en


class SmileIcon:
	extends Control
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size / 2.0
		draw_arc(c, 11, 0, TAU, 36, GOLD, 1.7, true)
		draw_circle(c + Vector2(-3.6, -2.1), 1.25, GOLD, true, -1.0, true)
		draw_circle(c + Vector2(3.6, -2.1), 1.25, GOLD, true, -1.0, true)
		draw_arc(c + Vector2(0, 0.7), 5, 0.28, PI - 0.28, 16, GOLD, 1.6, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cfg := ConfigFile.new()
	cfg.load(Paths.settings_path())
	_mute = bool(cfg.get_value("launcher", KEY, false))
	_build_picker()
	_sprite.name = "EmoteAnimation"
	_sprite.scale = Vector2.ONE * STICKER_SCALE
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.hide()
	_sprite.animation_finished.connect(_release_animation)
	add_child(_sprite)
	_audio.name = "EmoteAudio"
	_audio.bus = Audio.SFX_BUS
	_audio.finished.connect(func() -> void: _audio.stream = null)
	add_child(_audio)


static func _box(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s


static func _switch_icon(on: bool) -> Texture2D:
	# Both positions must be easy to see against the dark panel. This is picker UI,
	# not part of the supplied art. CheckButton flips the position automatically in RTL.
	var track := "d9b547" if on else "72829b"
	var dot := "172032" if on else "f1f4fa"
	var knob_x := 22 if on else 8
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="30" height="16" viewBox="0 0 30 16"><rect x="1" y="1" width="28" height="14" rx="7" fill="#%s"/><circle cx="%d" cy="8" r="5" fill="#%s"/></svg>' % [track, knob_x, dot]
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)


func _build_picker() -> void:
	_panel = PanelContainer.new()
	_panel.name = "EmotePicker"
	# Borde izquierdo del lienzo, pegado al boton que lo abre: el selector crece hacia arriba desde la
	# esquina inferior izquierda, como en la referencia, en vez de abrirse centrado en el borde derecho.
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.size = PICKER_SIZE
	place_left_edge(Rect2(Vector2.ZERO, CANVAS), DEFAULT_BUTTON, PICKER_GAP)
	_panel.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var inner_direction := Control.LAYOUT_DIRECTION_RTL if Assets.lang == "a" else Control.LAYOUT_DIRECTION_LTR
	var panel_style := _box(DARK, GOLD, 8)
	panel_style.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)
	var column := VBoxContainer.new()
	column.layout_direction = inner_direction
	column.add_theme_constant_override("separation", 6)
	_panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = words("ملصقات المبارزة", "Emotes del duelo", "Duel stickers")
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = words("إغلاق", "Cerrar", "Close")
	close.accessibility_name = close.tooltip_text
	close.custom_minimum_size = Vector2(30, 28)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: closed.emit())
	header.add_child(close)
	_scroll = ScrollContainer.new()
	_scroll.name = "EmoteScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_scroll.custom_minimum_size = Vector2(0, 2 * TILE + GAP)
	column.add_child(_scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	_scroll.add_child(grid)
	var idle := _box(Color("1c2439"), Color("465674"), 6)
	var hover := _box(Color("323b4d"), GOLD, 6)
	for i in COUNT:
		var tile := Button.new()
		tile.name = "Sticker%02d" % (i + 1)
		tile.tooltip_text = "%s %02d" % [words("ملصق", "Emote", "Sticker"), i + 1]
		tile.accessibility_name = tile.tooltip_text
		tile.custom_minimum_size = Vector2(TILE, TILE)
		tile.focus_mode = Control.FOCUS_NONE
		tile.add_theme_stylebox_override("normal", idle)
		tile.add_theme_stylebox_override("hover", hover)
		tile.add_theme_stylebox_override("pressed", hover)
		grid.add_child(tile)
		_tiles.append(tile)
		var thumb := AtlasTexture.new()
		thumb.atlas = thumbnails()
		thumb.region = Rect2(i % 8 * 64, (i >> 3) * 64, 64, 64)
		thumb.filter_clip = true
		var image := TextureRect.new()
		image.texture = thumb
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		tile.pressed.connect(func() -> void: picked.emit(i + 1))
	_mute_button = CheckButton.new()
	_mute_button.name = "MuteEmotes"
	_mute_button.text = words("كتم صوت الملصقات", "Silenciar los emotes", "Mute sticker sounds")
	_mute_button.add_theme_font_override("font", Assets.ui_font(400))
	_mute_button.add_theme_font_size_override("font_size", 15)
	_mute_button.focus_mode = Control.FOCUS_NONE
	_mute_button.custom_minimum_size.y = 30
	_mute_button.add_theme_icon_override("checked", _switch_icon(true))
	_mute_button.add_theme_icon_override("unchecked", _switch_icon(false))
	_mute_button.add_theme_icon_override("checked_mirrored", _switch_icon(true))
	_mute_button.add_theme_icon_override("unchecked_mirrored", _switch_icon(false))
	_mute_button.set_pressed_no_signal(_mute)
	_mute_button.toggled.connect(_set_mute)
	column.add_child(_mute_button)
	_panel.hide()


func open() -> bool:
	return _panel.visible


## Borde izquierdo del lienzo, con el panel entero por encima del boton que lo abre. El lienzo es el
## rectangulo de 800x600 del duelo: en un telefono con la ventana EXPAND el viewport logico es mas
## alto, y el panel tiene que seguir al tablero, no al borde del aparato.
func place_left_edge(canvas: Rect2, button: Rect2, gap: float = PICKER_GAP) -> void:
	if _panel == null:
		return
	_canvas = canvas
	# El minimo de contenido manda sobre PICKER_SIZE: el panel crece hacia arriba, nunca tapa el boton.
	var height := maxf(PICKER_SIZE.y, _panel.get_combined_minimum_size().y)
	var bottom := button.position.y - gap
	_panel.position = Vector2(button.position.x, maxf(canvas.position.y + gap, bottom - height))
	_panel.size = Vector2(PICKER_SIZE.x, height)


## Rect del lienzo donde se dibuja el emoticono en curso: columna izquierda, borde derecho dentro
## del ancho de la vista previa de la carta, borde inferior 6 px por encima del recuadro de
## instrucciones, y levantado por encima del selector mientras esta abierto. Se deriva del LIENZO
## que ya recibe place_left_edge: el viewport no sirve, porque en una ventana mas ancha que el
## tablero centraba el emoticono en mitad del campo (informe del usuario, 15 dic 2026).
func sticker_rect() -> Rect2:
	var drawn := CELL * STICKER_SCALE
	var right := minf(_canvas.position.x + COLUMN_RIGHT - SLOT_INSET, _canvas.end.x - SLOT_INSET)
	var bottom := _canvas.position.y + INSTRUCTIONS_TOP - SLOT_GAP
	if _panel != null and _panel.visible:
		bottom = minf(bottom, _panel.position.y - SLOT_GAP)
	# Ancho fijo: el fotograma mide 192 y no se encoge. En un lienzo mas estrecho que la columna el
	# borde derecho se mete dentro del lienzo y el izquierdo se recorta, que es lo unico posible sin
	# cambiar el tamano de los 31 atlas.
	return Rect2(right - drawn, bottom - drawn, drawn, drawn)


func set_open(value: bool) -> void:
	_panel.visible = value
	if not value:
		_touch_index = -1


func covers(point: Vector2) -> bool:
	return open() and _panel.get_global_rect().has_point(point)


## MobilePointer consumes ScreenTouch, and emulation is off. The picker owns drags started
## on its grid; do not translate those into button clicks or card moves on release.
func mobile_touch(event: InputEventScreenTouch, point: Vector2) -> bool:
	if event.pressed:
		if not open() or not _scroll.get_global_rect().has_point(point):
			return false
		if _touch_index < 0:
			_touch_index = event.index
			_touch_start = point
			_touch_scroll = _scroll.scroll_vertical
			_touch_scrolling = false
		return true
	if event.index != _touch_index:
		return false
	_touch_index = -1
	if not event.canceled and not _touch_scrolling and _scroll.get_global_rect().has_point(point):
		# The native scrollbar remains usable with pointer/wheel and a swipe works anywhere in the grid.
		for i in COUNT:
			if _tiles[i].get_global_rect().has_point(point) and _tiles[i].get_global_rect().has_point(_touch_start):
				picked.emit(i + 1)
				break
	return true


func mobile_drag(event: InputEventScreenDrag, point: Vector2) -> bool:
	if event.index != _touch_index:
		return false
	if _touch_scrolling or point.distance_to(_touch_start) >= 7.0:
		_touch_scrolling = true
		_scroll.scroll_vertical = _touch_scroll - roundi(point.y - _touch_start.y)
	return true


func _set_mute(value: bool) -> void:
	_mute = value
	if _mute:
		_audio.stop()
		_audio.stream = null
	var cfg := ConfigFile.new()
	cfg.load(Paths.settings_path())
	cfg.set_value("launcher", KEY, _mute)
	var error := cfg.save(Paths.settings_path())
	if error != OK:
		push_warning("Could not save duel sticker sound preference (%d)" % error)


## Both sent and received stickers go through this one path. Finish each anim, never stack atlases.
func show_sticker(id: int) -> void:
	if not is_inside_tree() or id < 1 or id > COUNT:
		return
	if _sprite.is_playing():
		# Cap the display queue to one recent reaction; never cut the current animation short.
		_next_sticker = id
	else:
		_play_sticker(id)


func _play_sticker(id: int) -> void:
	var atlas := load(ASSET_DIR + "sticker-%02d.png" % id) as Texture2D
	if atlas == null:
		return
	var source_count: int = SOURCE_FRAMES[id - 1]
	var n := ceili(source_count / 2.0)
	var columns := int(atlas.get_width()) / CELL
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 12.0)
	frames.set_animation_loop(&"default", false)
	for i in n:
		var frame := AtlasTexture.new()
		frame.atlas = atlas
		frame.region = Rect2(i % columns * CELL, (i / columns) * CELL, CELL, CELL)
		frame.filter_clip = true
		var length := 0.5 if i == n - 1 and source_count % 2 == 1 else 1.0
		frames.add_frame(&"default", frame, length)
	_sprite.position = sticker_rect().get_center()
	_sprite.sprite_frames = frames
	_sprite.show()
	_sprite.play()
	_play_sound(id)


func _play_sound(id: int) -> void:
	# A single mute gate shared by local and remote stickers. No audio asset loads while muted.
	if _mute or Audio.AUDIO_DISABLED:
		return
	_audio.stream = load(ASSET_DIR + "sticker-%02d.ogg" % id) as AudioStream
	if _audio.stream != null:
		_audio.play()


func _release_animation() -> void:
	_sprite.hide()
	_sprite.sprite_frames = null
	if _next_sticker != 0:
		var id := _next_sticker
		_next_sticker = 0
		_play_sticker(id)
