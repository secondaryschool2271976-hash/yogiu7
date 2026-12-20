extends CanvasLayer
## Selector de mazos para Importar: lista grande con casillas, seleccion multiple con circulo.
## Filas altas (64 px) con separacion para que un dedo no toque la fila equivocada.
## Nada se importa al tocar una fila: solo al pulsar el boton Importar.

signal confirmed(names: PackedStringArray)
signal cancelled
signal browse_external
## Guardar el dike abierto en el editor como dike importado, con nombre y codigo.
signal save_current_requested
## Recuperar un dike por codigo y anadirlo a los dikes importados.
signal recover_by_code_requested
## Poner un codigo a un dike importado que todavia no tiene.
signal add_code_requested(deck_name: String)
## Cargar una fila concreta sin pasar por el pie: el pie ya significa "desde el dispositivo".
## Borrar dikes importados que el jugador ya no quiere: solo los de esta lista, nunca los del juego.
signal delete_requested(names: PackedStringArray)

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
## La misma estrella que la carta grande del editor: un solo Control para las dos listas.
const FavStarLib = preload("res://core/favorite_star.gd")
## Names returned for built-in ready decks start with this prefix followed by the resource path.
const PRESET_PREFIX := "preset:"
const BIG_LIST := 120
const ROW_H := 64.0
const ROW_GAP := 10

var _decks_dir := ""
var _files: PackedStringArray = []
## Built-in ready decks: [{path, label}]. Rows 0.._presets.size()-1 are these, the rest are _files.
var _presets: Array[Dictionary] = []
var _checked := {}
var _rows: Array[Control] = []
var _circles: Array[Button] = []
var _stars: Array[Control] = []
var _press_point := Vector2.ZERO
var _moved := false
var _scroll: ScrollContainer = null
var _import_btn: Button = null
var _count_lbl: Label = null
var _done := false
var _btns: Array[Button] = []
var _drag_last := Vector2.ZERO
## Two tabs side by side: ready decks (right) and photo decks (left). One list shows at a time.
var _tab_ready: Button = null
var _tab_photo: Button = null
var _list_ready: VBoxContainer = null
var _list_photo: VBoxContainer = null
var _notice: Label = null
## El rotulo dice la lista que se esta viendo. Antes era un texto fijo ("الديكات المستوردة") y el
## panel abria en la pestana de conjuntos listos: el jugador leia "importados" y veia otros mazos.
var _title: Label = null
var _delete_btn: Button = null
## Que pestana se ve: el borrado solo existe en la de dikes importados.
var _showing_ready := true
var _overlay: Control = null
var _confirm_btns: Array[Button] = []
var _confirm_names := PackedStringArray()
var _notice_text := ""
var _notice_code := ""
## Codigos ya publicados, por nombre de dike: {nombre: codigo}.
var _codes := {}
## Abrir directamente en la pestana de dikes importados: despues de borrar uno, el jugador sigue
## donde estaba y ve el aviso, en vez de aterrizar en los conjuntos listos.
var _start_imported := false


func setup(decks_dir: String, files: PackedStringArray, presets: Array[Dictionary] = [], notice := "", code := "", codes := {}, start_imported := false) -> void:
	_start_imported = start_imported
	_decks_dir = decks_dir
	_files = files
	_presets = presets
	_notice_text = notice
	_notice_code = code
	_codes = codes


func _total() -> int:
	return _presets.size() + _files.size()


func _section_title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Assets.ui_font(700))
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", DialogTheme.GOLD)
	return l


static func _tr(ar: String, es: String, en: String) -> String:
	if is_instance_valid(Assets):
		if Assets.lang == "a":
			return ar
		if Assets.lang == "s":
			return es
	return en


func _ready() -> void:
	layer = 98
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.015, 0.04, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 540)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = DialogTheme.BACKGROUND
	pstyle.border_color = DialogTheme.GOLD
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(14)
	pstyle.set_content_margin_all(16)
	pstyle.shadow_color = Color(0, 0, 0, 0.72)
	pstyle.shadow_size = 20
	panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)

	_title = Label.new()
	_title.text = _tab_title(false)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", Assets.ui_font(700))
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", DialogTheme.GOLD)
	root.add_child(_title)

	# Guardar el dike actual y recuperar por codigo: van arriba, antes de las listas.
	var codes := HBoxContainer.new()
	codes.add_theme_constant_override("separation", 10)
	root.add_child(codes)
	var save_btn := _make_button(_tr("حفظ الديك الحالي", "Guardar el mazo actual", "Save current deck"), true)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.pressed.connect(func() -> void:
		if _done:
			return
		_done = true
		save_current_requested.emit())
	codes.add_child(save_btn)
	_btns.append(save_btn)
	var recover_btn := _make_button(_tr("استرداد بالكود", "Recuperar con código", "Recover by code"), false)
	recover_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recover_btn.pressed.connect(func() -> void:
		if _done:
			return
		_done = true
		recover_by_code_requested.emit())
	codes.add_child(recover_btn)
	_btns.append(recover_btn)

	if _notice_text != "":
		_notice = Label.new()
		_notice.text = _notice_text if _notice_code == "" else "%s    %s" % [_notice_text, _notice_code]
		_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_notice.add_theme_font_override("font", Assets.ui_font(700))
		_notice.add_theme_font_size_override("font_size", 17)
		_notice.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
		root.add_child(_notice)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	root.add_child(tabs)
	# Left tab: photo decks. Right tab: ready decks (as asked by the user, in every language).
	_tab_photo = _make_button(_tr("المجموعات المستوردة", "Mazos importados", "Imported decks"), false)
	_tab_photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_photo.pressed.connect(_show_tab.bind(false))
	tabs.add_child(_tab_photo)
	_btns.append(_tab_photo)
	_tab_ready = _make_button(_tr("المجموعات الجاهزة", "Mazos listos", "Ready decks"), false)
	_tab_ready.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_ready.pressed.connect(_show_tab.bind(true))
	tabs.add_child(_tab_ready)
	_btns.append(_tab_ready)
	# Archivos del dispositivo: otro verbo, y arriba no le quita alto a la lista.
	var ext := _make_button(_tr("ملفات", "Archivos", "Files"), false)
	ext.custom_minimum_size = Vector2(130, 0)
	ext.add_theme_font_size_override("font_size", 15)
	ext.pressed.connect(func() -> void:
		if _done:
			return
		_done = true
		browse_external.emit())
	tabs.add_child(ext)
	_btns.append(ext)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Cuatro filas enteras: el corte de la lista cae entre dos filas y no a media fila, que se
	# lee como un fallo de dibujo. La barra lateral y el contador dicen que hay mas abajo.
	_scroll.custom_minimum_size = Vector2(0, ROW_H * 4.0 + ROW_GAP * 3.0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.get_v_scroll_bar().custom_minimum_size.x = 26
	root.add_child(_scroll)

	_list_ready = _new_list()
	_list_photo = _new_list()
	_scroll.add_child(_list_ready)
	_scroll.add_child(_list_photo)

	if _presets.is_empty():
		_list_ready.add_child(_empty_label(_tr("لا توجد مجموعات جاهزة.", "No hay mazos listos.", "No ready decks.")))
	for i in _presets.size():
		var row := _make_row(i)
		_list_ready.add_child(row)
		_rows.append(row)
	if _files.is_empty():
		_list_photo.add_child(_empty_label(_tr("لا توجد مجموعات مصورة محفوظة. استخدم زر ملف YDC بالأسفل.",
				"No hay mazos guardados. Usa el botón de archivo YDC.",
				"No saved decks. Use the YDC file button below.")))
	for i in _files.size():
		var row := _make_row(_presets.size() + i)
		_list_photo.add_child(row)
		_rows.append(row)

	_count_lbl = Label.new()
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_lbl.add_theme_font_override("font", Assets.ui_font(700))
	_count_lbl.add_theme_font_size_override("font_size", 15)
	_count_lbl.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	root.add_child(_count_lbl)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	root.add_child(bar)
	var cancel := _make_button(_tr("إلغاء", "Cancelar", "Cancel"), false)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(_cancel)
	bar.add_child(cancel)
	_btns.append(cancel)
	_delete_btn = _make_button("", false)
	_delete_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_delete_btn.visible = false
	_delete_btn.pressed.connect(_ask_delete)
	bar.add_child(_delete_btn)
	_btns.append(_delete_btn)
	_import_btn = _make_button("", true)
	_import_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_import_btn.pressed.connect(_confirm)
	bar.add_child(_import_btn)
	_btns.append(_import_btn)
	_reorder_lists()
	_show_tab(false if _start_imported else (not _presets.is_empty() or _files.is_empty()))
	_refresh()


func _new_list() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", ROW_GAP)
	return list


func _empty_label(text: String) -> Label:
	var empty := Label.new()
	empty.text = text
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty.add_theme_font_override("font", Assets.ui_font())
	empty.add_theme_font_size_override("font_size", 16)
	empty.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	return empty


## El rotulo del panel es el de la pestana que se ve, con las mismas palabras que su boton: el
## jugador que lee "المجموعات الجاهزة" arriba y ve conjuntos listos no tiene que adivinar nada.
static func _tab_title(ready: bool) -> String:
	if ready:
		return _tr("المجموعات الجاهزة", "Mazos listos", "Ready decks")
	return _tr("المجموعات المستوردة", "Mazos importados", "Imported decks")


func _show_tab(ready: bool) -> void:
	_showing_ready = ready
	if _title != null:
		_title.text = _tab_title(ready)
	_list_ready.visible = ready
	_list_photo.visible = not ready
	if _scroll != null:
		_scroll.scroll_vertical = 0
	_style_tab(_tab_ready, ready)
	_style_tab(_tab_photo, not ready)
	_refresh()


func _style_tab(b: Button, active: bool) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.07, 0.30, 0.34, 0.98) if active else DialogTheme.SURFACE
		if state != "normal" and not active:
			st.bg_color = DialogTheme.SURFACE_HOVER
		st.border_color = DialogTheme.GOLD if active else Color(0.30, 0.45, 0.62, 0.9)
		st.set_border_width_all(3 if active else 1)
		st.set_corner_radius_all(10)
		st.content_margin_left = 12
		st.content_margin_right = 12
		b.add_theme_stylebox_override(state, st)


func _make_row(i: int) -> Control:
	# La fila es solo informativa: se marca unicamente tocando el circulo, para poder desplazar
	# la lista con el dedo sin marcar nada por accidente.
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, ROW_H)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel", _row_style(Color(0.082, 0.098, 0.205, 0.96), Color(0.30, 0.45, 0.62, 0.9), 1))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(box)
	var circle := Button.new()
	circle.toggle_mode = true
	circle.focus_mode = Control.FOCUS_NONE
	circle.flat = true
	circle.custom_minimum_size = Vector2(52, 48)
	circle.icon = DialogTheme.radio_icon(false)
	circle.expand_icon = false
	circle.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	circle.toggled.connect(func(on_state: bool) -> void:
		_checked[i] = on_state
		circle.icon = DialogTheme.radio_icon(on_state)
		panel.add_theme_stylebox_override("panel", _row_style(
				Color(0.07, 0.30, 0.34, 0.98) if on_state else Color(0.082, 0.098, 0.205, 0.96),
				DialogTheme.GOLD if on_state else Color(0.30, 0.45, 0.62, 0.9),
				3 if on_state else 1))
		_refresh())
	box.add_child(circle)
	# Estrella de favoritos: blanco propio. Un toque aqui marca el mazo y lo sube arriba; no
	# marca la casilla ni abre nada, porque el Control se queda con su propio clic.
	# Va pegado al circulo, en el extremo de los mandos, para no quitarle ancho al nombre.
	var star := FavStarLib.new()
	star.custom_minimum_size = Vector2(44, 48)
	star.size = Vector2(44, 48)
	star.on = SaveData.is_favorite(SaveData.FAVORITE_DECK, "", _deck_key(i))
	star.toggled.connect(func(on_state: bool) -> void: _on_deck_star(i, on_state))
	box.add_child(star)
	_stars.append(star)
	var lbl := Label.new()
	lbl.text = _row_text(i)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	lbl.add_theme_font_override("font", Assets.ui_font(700))
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	if is_instance_valid(Assets) and Assets.lang == "a":
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		box.move_child(circle, 0)
	box.add_child(lbl)
	# Sin boton por fila: el pie ya carga lo marcado, y la fila se queda con el nombre, su cuenta
	# y el circulo (mas "anadir codigo" en los dikes importados que no tienen).
	# Un dike importado sin codigo ofrece ponerselo aqui; con codigo ya se ve en la fila.
	if i >= _presets.size():
		var deck_file: String = _files[i - _presets.size()]
		if str(_codes.get(deck_file, "")) == "":
			var add := _make_button(_tr("إضافة كود", "Añadir código", "Add code"), false)
			add.custom_minimum_size = Vector2(150, 48)
			add.add_theme_font_size_override("font_size", 15)
			add.pressed.connect(func() -> void:
				if _done:
					return
				_done = true
				add_code_requested.emit(deck_file))
			box.add_child(add)
			_btns.append(add)
	_circles.append(circle)
	return panel


## Clave estable de una fila: la ruta del conjunto listo, o el nombre del fichero importado. Es la
## misma que devuelve _selected() para los conjuntos listos, asi que un mazo se identifica igual
## en la lista y en lo que se importa.
func _deck_key(i: int) -> String:
	if i < _presets.size():
		return PRESET_PREFIX + str(_presets[i].get("path", ""))
	if i - _presets.size() < _files.size():
		return _files[i - _presets.size()]
	return ""


## La estrella de una fila: guarda la marca y reordena la lista en el sitio. La fila sube delante
## del jugador en el fotograma siguiente, sin recargar la pantalla y sin perder lo ya marcado.
func _on_deck_star(i: int, on_state: bool) -> void:
	SaveData.set_favorite(SaveData.FAVORITE_DECK, "", _deck_key(i), on_state)
	_reorder_lists()
	_refresh()


## Favoritos primero, y dentro de cada grupo el orden que ya tenian (lo prometido: sin segundo
## criterio). Se mueven las filas ya construidas: _checked esta indexado por fila, que es la
## identidad del mazo y no su posicion, asi que reordenar no toca lo que el jugador marco.
func _reorder_lists() -> void:
	if _list_ready == null or _list_photo == null:
		return
	# Las claves se leen en el orden que la lista tiene AHORA, no en el de construccion: asi lo
	# que ya estaba marcado conserva su orden relativo tal y como el jugador lo ve, y una fila
	# recien marcada no salta por encima de una que ya lo estaba.
	var ready_keys: Array = []
	var ready_rows := {}
	for child in _list_ready.get_children():
		var i: int = _rows.find(child)
		if i >= 0:
			var key := _deck_key(i)
			ready_keys.append(key)
			ready_rows[key] = i
	var photo_keys: Array = []
	var photo_rows := {}
	for child in _list_photo.get_children():
		var row_i: int = _rows.find(child)
		if row_i >= 0:
			var key := _deck_key(row_i)
			photo_keys.append(key)
			photo_rows[key] = row_i
	_place_in_order(_list_ready, _row_order(
			SaveData.favorites_first(SaveData.FAVORITE_DECK, "", ready_keys), ready_rows))
	_place_in_order(_list_photo, _row_order(
			SaveData.favorites_first(SaveData.FAVORITE_DECK, "", photo_keys), photo_rows))


func _row_order(keys: Array, rows: Dictionary) -> Array:
	var out: Array = []
	for key in keys:
		out.append(int(rows.get(str(key), -1)))
	return out


func _place_in_order(list: VBoxContainer, order: Array) -> void:
	for pos in order.size():
		var at: int = int(order[pos])
		if at < 0 or at >= _rows.size():
			continue
		var row: Control = _rows[at]
		if row != null and is_instance_valid(row) and row.get_parent() == list:
			list.move_child(row, pos)


func _row_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(10)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _make_button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_override("font", Assets.ui_font(700))
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.62, 0.7))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		if primary:
			s.bg_color = Color(0.10, 0.52, 0.34) if state != "pressed" else Color(0.07, 0.38, 0.25)
		else:
			s.bg_color = DialogTheme.SURFACE_HOVER if state in ["hover", "pressed"] else DialogTheme.SURFACE
		if state == "disabled":
			s.bg_color = Color(0.12, 0.13, 0.20, 0.9)
		s.border_color = DialogTheme.GOLD if state != "disabled" else Color(0.3, 0.32, 0.4)
		s.set_border_width_all(2)
		s.set_corner_radius_all(10)
		s.content_margin_left = 12
		s.content_margin_right = 12
		b.add_theme_stylebox_override(state, s)
	return b


func _row_text(i: int) -> String:
	if i < _presets.size():
		return str(_presets[i].get("label", ""))
	var n := _files[i - _presets.size()]
	# With hundreds of decks, reading every file just for its card count makes the dialog slow to open.
	var code := str(_codes.get(n, ""))
	if _files.size() > BIG_LIST:
		return n if code == "" else "%s    %s" % [n, code]
	var deck := Ydc.load(_decks_dir.path_join(n + ".ydc"))
	if deck.is_empty():
		return n if code == "" else "%s    %s" % [n, code]
	var total: int = (deck.get("main", []) as Array).size() + (deck.get("fusion", []) as Array).size() + (deck.get("side", []) as Array).size()
	if code == "":
		return "%s    (%d)" % [n, total]
	return "%s    (%d)    %s" % [n, total, code]


func _selected() -> PackedStringArray:
	var out := PackedStringArray()
	for i in _total():
		if bool(_checked.get(i, false)):
			if i < _presets.size():
				out.append(PRESET_PREFIX + str(_presets[i].get("path", "")))
			else:
				out.append(_files[i - _presets.size()])
	return out


## Solo los dikes importados marcados: borrar no puede alcanzar un mazo del juego ni una
## coleccion lista aunque haya filas marcadas en la otra pestana.
func _selected_imported() -> PackedStringArray:
	var out := PackedStringArray()
	for i in _files.size():
		if bool(_checked.get(_presets.size() + i, false)):
			out.append(_files[i])
	return out


## "ديك واحد", "ديكين", "3 ديكات", "15 ديكاً": el numero y el sustantivo concuerdan, que es lo que
## hace que la frase se lea y no se adivine.
static func count_text(n: int) -> String:
	if is_instance_valid(Assets) and Assets.lang == "s":
		return "1 mazo" if n == 1 else "%d mazos" % n
	if is_instance_valid(Assets) and Assets.lang != "a":
		return "1 deck" if n == 1 else "%d decks" % n
	if n == 1:
		return "ديك واحد"
	if n == 2:
		return "ديكين"
	if n >= 3 and n <= 10:
		return "%d ديكات" % n
	return "%d ديكاً" % n


func _refresh() -> void:
	var n := _selected().size()
	if _import_btn != null:
		_import_btn.disabled = n == 0
		_import_btn.text = _tr("استيراد (%d)", "Importar (%d)", "Import (%d)") % n
	if _count_lbl != null:
		# El pie cuenta la pestana que se ve. Conjuntos listos e importados son dos listas distintas:
		# sumarlas hacia que, despues de borrar todos los importados, el pie dijera que quedan los
		# conjuntos listos, como si el borrado no hubiera hecho nada.
		var shown_total := _presets.size() if _showing_ready else _files.size()
		var shown := 0
		for i in shown_total:
			var idx: int = i if _showing_ready else _presets.size() + i
			if bool(_checked.get(idx, false)):
				shown += 1
		_count_lbl.text = _tr("المحدد: %d من %d", "Seleccionados: %d de %d", "Selected: %d of %d") % [shown, shown_total]
	if _delete_btn != null:
		var doomed := _selected_imported().size()
		_delete_btn.visible = not _showing_ready and doomed > 0
		_delete_btn.disabled = doomed == 0
		_delete_btn.text = _tr("حذف (%d)", "Borrar (%d)", "Delete (%d)") % doomed


## Antes de borrar se dice cuantos y se pide confirmacion: lo borrado no vuelve, y esta lista se
## toca con el dedo.
func _ask_delete() -> void:
	if _done or _overlay != null:
		return
	var names := _selected_imported()
	if names.is_empty():
		return
	_confirm_names = names
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_overlay = overlay
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.015, 0.04, 0.9)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(470, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = DialogTheme.BACKGROUND
	pstyle.border_color = DialogTheme.GOLD
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(14)
	pstyle.set_content_margin_all(18)
	pstyle.shadow_color = Color(0, 0, 0, 0.72)
	pstyle.shadow_size = 20
	panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = _tr("حذف %s؟" % count_text(names.size()),
			"¿Borrar %s?" % count_text(names.size()),
			"Delete %s?" % count_text(names.size()))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", DialogTheme.GOLD)
	box.add_child(title)
	var body := Label.new()
	body.text = _tr("سيُحذف من قائمة الديكات المستوردة.",
			"Se borrará de la lista de mazos importados.",
			"It will be removed from the imported decks list.")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", Assets.ui_font())
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	box.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var no := _make_button(_tr("إلغاء", "Cancelar", "Cancel"), false)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(_close_delete_confirm)
	row.add_child(no)
	var yes := _make_button(_tr("حذف", "Borrar", "Delete"), true)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(_do_delete)
	row.add_child(yes)
	_confirm_btns = [no, yes]


func _close_delete_confirm() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_confirm_btns = []
	_confirm_names = PackedStringArray()


func _do_delete() -> void:
	if _done:
		return
	var names := _confirm_names
	_done = true
	delete_requested.emit(names)
	queue_free()


func _cancel() -> void:
	if _done:
		return
	_done = true
	cancelled.emit()
	queue_free()


func _confirm() -> void:
	if _done:
		return
	var names := _selected()
	if names.is_empty():
		return
	_done = true
	confirmed.emit(names)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_cancel()


## mobile_pointer consume todo el toque y solo reinyecta raton en coordenadas de escena: los
## Control de este CanvasLayer viven en pixeles del viewport, asi que el dialogo no recibia
## ningun toque (ni filas ni botones). El deck_editor nos pasa el toque por
## handle_mobile_search_touch/handle_mobile_search_drag; aqui lo convertimos y actuamos.
func _viewport_point(scene_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * scene_pos


## La estrella bajo el dedo. No es un Button, asi que _button_at no la ve: su toque se busca
## aqui, antes de la casilla, para que marcar un mazo no marque tambien su casilla.
func _star_at(point: Vector2) -> Control:
	if _overlay != null:
		return null
	var area := Rect2()
	if _scroll != null:
		area = _scroll.get_global_rect().grow(4.0)
	for star in _stars:
		if not is_instance_valid(star) or not star.is_visible_in_tree():
			continue
		if not star.get_global_rect().grow(6.0).has_point(point):
			continue
		if _scroll != null and not area.has_point(point):
			continue
		return star
	return null


func _button_at(point: Vector2) -> Button:
	# Con la confirmacion abierta solo existen sus dos botones: el pie de debajo no se toca.
	if _overlay != null:
		for btn in _confirm_btns:
			if is_instance_valid(btn) and btn.visible and not btn.disabled and btn.get_global_rect().grow(4.0).has_point(point):
				return btn
		return null
	# Los botones van primero: estan dibujados encima de la lista.
	for btn in _btns:
		if is_instance_valid(btn) and btn.visible and not btn.disabled and btn.get_global_rect().grow(4.0).has_point(point):
			return btn
	var area := Rect2()
	if _scroll != null:
		area = _scroll.get_global_rect().grow(4.0)
	for c in _circles:
		if not is_instance_valid(c):
			continue
		if not c.is_visible_in_tree() or not c.get_global_rect().grow(6.0).has_point(point):
			continue
		if _scroll != null and not area.has_point(point):
			continue
		return c
	return null


func handle_mobile_touch(event: InputEventScreenTouch, scene_pos: Vector2) -> bool:
	if _done:
		return true
	var point: Vector2 = _viewport_point(scene_pos)
	_drag_last = point
	if event.pressed:
		_press_point = point
		_moved = false
		return true
	# Se actua al soltar y solo si el dedo no se desplazo: arrastrar desplaza la lista.
	if _moved:
		return true
	var star: Control = _star_at(point)
	if star != null:
		star.call("tap")
		return true
	var btn: Button = _button_at(point)
	if btn == null or btn.disabled:
		return true
	if btn in _circles:
		btn.button_pressed = not btn.button_pressed
	else:
		btn.pressed.emit()
	return true


func handle_mobile_drag(event: InputEventScreenDrag, scene_pos: Vector2) -> bool:
	if _done:
		return true
	var point: Vector2 = _viewport_point(scene_pos)
	if point.distance_to(_press_point) > 12.0:
		_moved = true
	if _moved and _scroll != null and _scroll.get_global_rect().grow(8.0).has_point(point):
		_scroll.scroll_vertical -= int(round(point.y - _drag_last.y))
	_drag_last = point
	return true
