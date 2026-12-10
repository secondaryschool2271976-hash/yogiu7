extends PocDialog
## Ventana de Exportar / Importar mazo (deck_c/export.txt, import.txt).
## Lista de mazos guardados arriba, campo para el nombre abajo, y los botones del script
## dlg_export_ok/dlg_import_ok (137,187) y dlg_*_cancel (222,187), relativos a la ventana.
## Geometria interior medida sobre w_export_?.bmp de cada juego.
##
## Los mazos se guardan como .ydc (el formato del original) en saves/decks/, junto al
## ejecutable, para que la partida siga siendo portable.

## Lista y campo de nombre por juego: [lista, nombre]
const RECTS := {
	"yugi": [Rect2(68, 43, 228, 119), Rect2(68, 158, 228, 15)],
	"kaiba": [Rect2(76, 46, 212, 100), Rect2(76, 158, 224, 18)],
	"joey": [Rect2(52, 74, 222, 96), Rect2(50, 187, 232, 18)],
}
const ROW_H := 16.0
const MAX_NAME := 24

signal browse_external_ydc
signal export_external_ydc

var mode := "export"          # "export" o "import"
var is_replay := false
var chosen_name := ""
var keep_after_confirm := false
var confirming := false
var _files: PackedStringArray = []
var _row := -1
var _scroll := 0
var _select_on: Texture2D
var _select_off: Texture2D
var _name := LineEdit.new()
var _list_rect: Rect2
var _name_rect: Rect2
var _browse_rect := Rect2()
var _browse_hover := false
var _text_offset := 10.0
var _text := Color.WHITE
var _text_selected := Color(1, 1, 0.6)


## Cuadro de 0x4587d0 desde sus scripts de deck_c: `kind` 3 = cargar repeticion
## (replay_load, dlg_replay_load_?, dlg_replay_cancel_?), 4 = guardar repeticion (replay_save,
## dlg_replay_save_?, dlg_replay_cancel_?). Cargar no deja escribir el nombre.
static func for_replay(game: String, kind: int, files: PackedStringArray) -> PocDialog:
	var dir := "%s/deck_c/" % game
	var bg_layout := Assets.layout(dir + ("replay_load.txt" if kind == 3 else "replay_save.txt"))
	var tex := func(layout: Layout, i: int) -> Texture2D: return Assets.texture(dir + layout.resource(i))
	var script: GDScript = load("res://scenes/deck_editor/deck_file_dialog.gd")
	var d: PocDialog = script.new(tex.call(bg_layout, 0), "import" if kind == 3 else "export", files,
			tex.call(bg_layout, 1), tex.call(bg_layout, 2), game)
	d.set("is_replay", true)
	var ok := Assets.layout(dir + ("dlg_replay_load_?.txt" if kind == 3 else "dlg_replay_save_?.txt"))
	var cancel := Assets.layout(dir + "dlg_replay_cancel_?.txt")
	d.add_button("ok", Vector2(ok.position(0)), tex.call(ok, 0), tex.call(ok, 1))
	d.add_button("cancel", Vector2(cancel.position(0)), tex.call(cancel, 0), tex.call(cancel, 1))
	return d


func _init(bg: Texture2D, mode_id: String, files: PackedStringArray, select_on: Texture2D,
		select_off: Texture2D, game: String) -> void:
	super(bg)
	_list_rect = RECTS[game][0]
	_name_rect = RECTS[game][1]
	_browse_rect = Rect2(_list_rect.end.x - 92, _list_rect.position.y - 21, 92, 18)
	if game == "joey":   # ventanas de papel blanco
		_text = Color8(24, 24, 24)
		_text_selected = Color8(16, 16, 16)
	_text_offset = 8.0 if game == "kaiba" else 10.0
	mode = mode_id
	_files = files
	_select_on = select_on
	_select_off = select_off


func _ready() -> void:
	# sin margenes: el campo debe medir lo mismo que el recuadro del original (18 px); si
	# crece, invade los botones y se queda con sus clics
	var empty := StyleBoxEmpty.new()
	empty.set_content_margin_all(0)
	for style in ["normal", "focus", "read_only"]:
		_name.add_theme_stylebox_override(style, empty)
	_name.add_theme_font_override("font", _font)
	_name.add_theme_font_size_override("font_size", 12)
	_name.add_theme_color_override("font_color", _text)
	_name.add_theme_color_override("caret_color", _text)
	_name.position = _name_rect.position + Vector2(4, 0)
	_name.size = _name_rect.size - Vector2(8, 0)
	_name.max_length = MAX_NAME
	_name.editable = mode == "export"
	_name.text_submitted.connect(func(_t: String) -> void: _confirm())
	add_child(_name)
	# LineEdit no baja de la altura de su fuente: se centra a mano en el recuadro
	_name.size = Vector2(_name_rect.size.x - 8, 0)
	_name.position.y = _name_rect.get_center().y - _name.get_combined_minimum_size().y / 2.0
	if mode == "export":
		_name.grab_focus()


func _draw() -> void:
	super()
	if Assets.lang == "a" and not is_replay:
		_draw_ar_title()
	if not native_accepts_input(): return
	if mode in ["import", "export"] and not is_replay:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.14, 0.28, 0.44, 0.96) if _browse_hover else Color(0.08, 0.18, 0.30, 0.94)
		box.border_color = Color(0.96, 0.80, 0.32, 0.95)
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		draw_style_box(box, _browse_rect)
		var btn_label := "ملف YDC" if Assets.lang == "a" \
				else ("Import .YDC" if mode == "import" else "Export .YDC")
		var tw := _font.get_string_size(btn_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(_font, Vector2(_browse_rect.get_center().x - tw * 0.5, _browse_rect.position.y + 13),
				btn_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.96, 0.82))
	for i in range(_scroll, mini(_files.size(), _scroll + _visible_rows())):
		var y := _list_rect.position.y + (i - _scroll) * ROW_H
		var active := i == _row
		if active:
			var marker := _select_on if not _name.has_focus() else _select_off
			# Un cursor de seleccion ausente no se dibuja; la fila y su texto si.
			if marker != null:
				var half := marker.get_width() / 2.0
				var text_width := _font.get_string_size(_files[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
				draw_texture_rect_region(marker, Rect2(_list_rect.position.x + 2, y + 1, half, marker.get_height()), Rect2(0,0,half,marker.get_height()))
				draw_texture_rect_region(marker, Rect2(_list_rect.position.x + _text_offset + text_width + 2, y + 1, half, marker.get_height()), Rect2(half,0,half,marker.get_height()))
		draw_string(_font, Vector2(_list_rect.position.x + _text_offset, y + 13), _files[i],
				HORIZONTAL_ALIGNMENT_LEFT, _list_rect.size.x - _text_offset - 4, 12,
				_text_selected if active else _text)
	if Assets.lang == "a" and not is_replay:
		_draw_ar_buttons()



## Arabic labels over the baked English art of the export/import window: the title band and the
## two script buttons, plus the port's own .YDC button (a code string, not art). Drawing only:
## no Control is added and no hit area moves.
const AR_DLG_LABEL := {"export": "تصدير", "import": "استيراد"}
const AR_DLG_CANCEL := "إلغاء"
## Measured bounds of the baked title word, as ratios of each window skin's own size
## (game/deck_c/export/w_export_e.webp and w_import_e.webp): yugi 386x221 covers the two
## ornamental glyphs and EXPORT/IMPORT (100,5)-(292,42); kaiba 387x222 the word (145,6)-(260,40);
## joey 347x284 the word (112,34)-(252,68). The arts differ, so the ratios differ; the fallback
## is the plain window-ratio band for any skin not measured here.
## fill/ink are the skin's own plate colour sampled from that same art, so the plaque reads as part
## of the window instead of a dark box pasted on a bright one. Kaiba's rect is its whole white plate.
const AR_DLG_TITLE_BANDS := {
	Vector2i(386, 221): {"rect": Rect2(0.2591, 0.0226, 0.5000, 0.1719),
			"fill": Color(0.882, 0.600, 0.161), "ink": Color(0.11, 0.08, 0.04)},
	Vector2i(387, 222): {"rect": Rect2(0.3500, 0.0050, 0.4950, 0.1980),
			"fill": Color(0.639, 0.761, 0.894), "ink": Color(0.06, 0.10, 0.28)},
	Vector2i(347, 284): {"rect": Rect2(0.2900, 0.1150, 0.5000, 0.1320),
			"fill": Color(0.961, 0.941, 0.867), "ink": Color(0.14, 0.12, 0.10)},
}
const AR_DLG_TITLE_FALLBACK := {"rect": Rect2(0.393, 0.030, 0.368, 0.135),
		"fill": Color(0.06, 0.09, 0.16), "ink": Color(1, 0.96, 0.80)}


func _ar_label(r: Rect2, label: String, size: int, fill: Color, ink: Color) -> void:
	draw_rect(r, fill, true)
	draw_rect(r, Color(ink.r, ink.g, ink.b, 0.45), false, 1.5)
	if label == "":
		return
	var font := Assets.ui_font(700)
	var ty: float = r.position.y + (r.size.y + font.get_ascent(size) - font.get_descent(size)) / 2.0
	# Shadow opposite to the ink: light text on a dark plaque, dark text on a light one.
	var shadow := Color(1, 1, 1, 0.30) if ink.get_luminance() < 0.35 else Color(0, 0, 0, 0.55)
	draw_string(font, Vector2(r.position.x + 1, ty + 1), label, HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x, size, shadow)
	draw_string(font, Vector2(r.position.x, ty), label, HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x, size, ink)


func _draw_ar_title() -> void:
	if background == null:
		return
	var s := background.get_size()
	var style: Dictionary = AR_DLG_TITLE_BANDS.get(Vector2i(int(s.x), int(s.y)), AR_DLG_TITLE_FALLBACK)
	var r: Rect2 = style["rect"]
	var fill: Color = style["fill"]
	var ink: Color = style["ink"]
	var band := Rect2(s.x * r.position.x, s.y * r.position.y, s.x * r.size.x, s.y * r.size.y)
	# One rule for every game: the plaque is a fixed ratio of the window, and the label sits in
	# its upper strip, centred on the plaque. The port's own .YDC button is drawn over the band's
	# lower right, so this keeps the label off the button on every variant.
	var strip := Rect2(band.position.x, band.position.y, band.size.x, band.size.y * 0.48)
	_ar_label(band, "", 1, fill, ink)
	_ar_label(strip, AR_DLG_LABEL.get(mode, ""), clampi(int(strip.size.y * 0.78), 9, 14), fill, ink)


func _ar_style() -> Dictionary:
	if background == null:
		return AR_DLG_TITLE_FALLBACK
	var s := background.get_size()
	return AR_DLG_TITLE_BANDS.get(Vector2i(int(s.x), int(s.y)), AR_DLG_TITLE_FALLBACK)


func _draw_ar_buttons() -> void:
	var style := _ar_style()
	var fill: Color = style["fill"]
	var ink: Color = style["ink"]
	for i in buttons.size():
		var b: Dictionary = buttons[i]
		var tex: Texture2D = b["on"] if b["on"] != null else b["push"]
		var size: Vector2 = tex.get_size() if tex != null else Vector2(
				background.get_size().x * 0.194, background.get_size().y * 0.09)
		var r := Rect2(b["pos"], size)
		var inset := Vector2(r.size.x * 0.10, r.size.y * 0.15)
		var box := Rect2(r.position + inset, r.size - inset * 2.0)
		var label: String = AR_DLG_CANCEL if b["id"] == "cancel" else AR_DLG_LABEL.get(mode, "")
		if label == "":
			continue
		_ar_label(box, label, clampi(int(box.size.y * 0.62), 10, 15), fill, ink)


func _visible_rows() -> int:
	return int(_list_rect.size.y / ROW_H)


func _select_row(i: int) -> void:
	_row = clampi(i, 0, _files.size() - 1)
	if _row < _scroll:
		_scroll = _row
	elif _row >= _scroll + _visible_rows():
		_scroll = _row - _visible_rows() + 1
	_name.text = _files[_row]
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if confirming:
		get_viewport().set_input_as_handled()
		return
	if native_editor and native_phase == 1 and event is InputEventMouseButton and event.pressed:
		native_phase = 2
		native_counter = 128
		sync_native_visibility()
	if not native_accepts_input():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") and not _files.is_empty():
		_select_row(_row - 1 if _row > 0 else 0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_down") and not _files.is_empty():
		_select_row(_row + 1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var local_m: Vector2 = event.position - position
		var h := mode in ["import", "export"] and not is_replay and _browse_rect.grow(4).has_point(local_m)
		if h != _browse_hover:
			_browse_hover = h
			queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		var local: Vector2 = event.position - position
		if event.button_index == MOUSE_BUTTON_LEFT and mode in ["import", "export"] and not is_replay and _browse_rect.grow(4).has_point(local):
			if mode == "import":
				browse_external_ydc.emit()
			else:
				export_external_ydc.emit()
			get_viewport().set_input_as_handled()
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			_scroll = clampi(_scroll + step, 0, maxi(0, _files.size() - _visible_rows()))
			queue_redraw()
			get_viewport().set_input_as_handled()
			return
		if event.button_index == MOUSE_BUTTON_LEFT and _list_rect.has_point(local):
			var i := _scroll + int((local.y - _list_rect.position.y) / ROW_H)
			if i >= 0 and i < _files.size():
				_select_row(i)
				if mode == "import":
					_confirm()
				elif event.double_click:
					_confirm()
			get_viewport().set_input_as_handled()
			return
	super(event)


func _close(index: int) -> void:
	if buttons[index]["id"] == "ok":
		_confirm()
	else:
		super(index)


func _confirm() -> void:
	chosen_name = _clean(_name.text)
	if chosen_name == "":
		return
	if keep_after_confirm:
		confirming = true
		_name.release_focus()
		_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		closed.emit("ok")
		return
	if native_editor:
		_begin_native_close("ok")
		return
	closed.emit("ok")
	queue_free()


## Permite letras/numeros Unicode (incl. arabe), espacio, guion y guion bajo; excluye caracteres prohibidos de archivo.
static func _clean(text: String) -> String:
	const FORBIDDEN := "/\\:*?\"<>|"
	var out := ""
	for ch in text.strip_edges():
		var code := ch.unicode_at(0)
		if code < 32 or code == 127 or ch in FORBIDDEN:
			continue
		out += ch
	out = out.strip_edges()
	while out.ends_with("."):
		out = out.left(out.length() - 1).strip_edges()
	return out
