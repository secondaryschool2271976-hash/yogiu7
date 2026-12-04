extends Control
## Offline card-search assistant opened from the title screen.

const SearchEngine := preload("res://core/card_search_engine.gd")
const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

signal closed

var game := "yugi"

var _backdrop: ColorRect
var _panel: PanelContainer
var _query: LineEdit
var _search_button: Button
var _status: Label
var _grid: GridContainer
var _scroll: ScrollContainer


func setup(game_id: String) -> void:
	game = game_id
	_build()


func _tr(ar: String, es: String, en: String) -> String:
	return ar if Assets.lang == "a" else (es if Assets.lang == "s" else en)


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.01, 0.015, 0.04, 0.82)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.position = Vector2(26, 24)
	_panel.size = Vector2(748, 552)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = DialogTheme.BACKGROUND
	panel_style.border_color = DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.65)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.set_content_margin_all(14)
	panel_style.shadow_color = Color(0, 0, 0, 0.72)
	panel_style.shadow_size = 20
	panel_style.shadow_offset = Vector2(0, 8)
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	var root_box := VBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_box.add_theme_constant_override("separation", 10)
	_panel.add_child(root_box)

	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", 8)
	root_box.add_child(header)

	var title := Label.new()
	title.text = _tr("ابحث عن بطاقة", "Buscar una carta", "Search for a card")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", DialogTheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(40, 36)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	var help := Label.new()
	help.text = _tr(
		"اكتب وصفاً بسيطاً مثل: بطاقة تسرق وحوش الخصم. البحث يعمل بدون إنترنت.",
		"Escribe una descripción simple, por ejemplo: una carta que robe los monstruos del rival. Funciona sin internet.",
		"Type a simple description, for example: a card that steals the opponent's cards. It works offline.")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_override("font", Assets.ui_font(400))
	help.add_theme_font_size_override("font_size", 13)
	help.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	help.layout_direction = Control.LAYOUT_DIRECTION_RTL if Assets.lang == "a" else Control.LAYOUT_DIRECTION_LTR
	root_box.add_child(help)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	root_box.add_child(row)

	_query = LineEdit.new()
	_query.placeholder_text = _tr("مثال: بطاقة تسرق وحوش الخصم", "Ej.: una carta que robe monstruos del rival", "Example: a card that steals the opponent's monsters")
	_query.custom_minimum_size = Vector2(0, 40)
	_query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_query.layout_direction = Control.LAYOUT_DIRECTION_RTL if Assets.lang == "a" else Control.LAYOUT_DIRECTION_LTR
	_query.text_submitted.connect(func(_text: String) -> void: _run_search())
	row.add_child(_query)

	_search_button = Button.new()
	_search_button.text = _tr("بحث", "Buscar", "Search")
	_search_button.custom_minimum_size = Vector2(104, 40)
	_search_button.focus_mode = Control.FOCUS_NONE
	_search_button.pressed.connect(_run_search)
	row.add_child(_search_button)

	_status = Label.new()
	_status.text = _tr("النتائج ستظهر هنا.", "Los resultados aparecerán aquí.", "Results will appear here.")
	_status.add_theme_font_override("font", Assets.ui_font(400))
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	root_box.add_child(_status)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(_scroll)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(_grid)


func open() -> void:
	visible = true
	# Build the search index in small slices while the player types the query.
	SearchEngine.prepare(get_tree())
	_query.grab_focus()
	if OS.has_feature("mobile"):
		DisplayServer.virtual_keyboard_show(_query.text)
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


func close() -> void:
	DisplayServer.virtual_keyboard_hide()
	visible = false
	closed.emit()
	Audio.play_sfx("%s/voice/internal/return.wav" % game)


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


var _searching := false


func _run_search() -> void:
	if _searching:
		return
	var text := _query.text.strip_edges()
	DisplayServer.virtual_keyboard_hide()
	for child: Node in _grid.get_children():
		child.queue_free()
	if text.is_empty():
		_status.text = _tr("اكتب وصف البطاقة أولاً.", "Escribe primero una descripción.", "Type a card description first.")
		return
	_searching = true
	_status.text = _tr("جارٍ البحث...", "Buscando...", "Searching...")
	await SearchEngine.prepare(get_tree())
	var results := SearchEngine.search(text, 12)
	_searching = false
	if results.is_empty():
		_status.text = _tr("لا توجد نتائج واضحة. جرّب كلمات أبسط.", "No hay resultados claros. Prueba con palabras más simples.", "No clear results. Try simpler words.")
		return
	_status.text = _tr("وجدت %d بطاقة:" % results.size(), "Encontré %d cartas:" % results.size(), "Found %d cards:" % results.size())
	for card: Dictionary in results:
		_grid.add_child(_result_card(card))


func _result_card(card: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(166, 194)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)

	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(166, 158)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var card_id := int(card.get("internal_id", -1))
	var card_name := _display_name(card)
	image.texture = CardDB.card_texture(card_id, false, false)
	if image.texture == null:
		image.texture = CardDB.card_texture(-1, false, false)
	image.tooltip_text = card_name
	box.add_child(image)

	var name := Label.new()
	name.text = card_name
	name.custom_minimum_size = Vector2(166, 30)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.add_theme_font_override("font", Assets.ui_font(700))
	name.add_theme_font_size_override("font_size", 12)
	name.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	box.add_child(name)
	return box


## Never an empty label: current language, then English, Spanish, Arabic, then the id.
func _display_name(card: Dictionary) -> String:
	var shown := CardDB.text(card, "names")
	if shown != "":
		return shown
	for lang: String in ["eng", "spa", "ara"]:
		shown = CardDB.text(card, "names", lang)
		if shown != "":
			return shown
	return "#%d" % int(card.get("internal_id", -1))
