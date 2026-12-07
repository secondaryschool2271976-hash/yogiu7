extends Control
## Engine-only Android builds import the user's private PC-generated asset pack.
const PACK := preload("res://core/android_content_pack.gd")
const TEXTS := preload("res://scenes/launcher/import_texts.gd")
var _status: Label
var _choose: Button
var _picker: FileDialog
var _worker: Thread
var _lang := TEXTS.device_language() if Paths.android_platform() else Assets.lang
## true desde el boton Importar .pck de los ajustes: ya hay recursos y se sustituyen; las
## partidas se conservan y la app se reabre para montar el paquete nuevo.
var replace := false
var _back: Button

const Tips = preload("res://scenes/launcher/tooltip_texts.gd")

## Los destinos que el usuario dio, copiados tal cual (msg 72310126).
const URL_CHANNEL := "https://t.me/games2creator"
const URL_HOW := "https://t.me/howinstalyugi/96"
## El boton ancho "تنزيل ملف الداتا" del diseno nuevo (msg 72321813). El usuario aun no ha dicho a
## donde lleva: antes eran dos botones, uno a Telegram y otro a MediaFire, y ahora es uno solo. Se
## queda como UNA constante vacia hasta que lo diga; no se elige un destino por el ni se reusa el
## enlace de otro boton. Con la constante vacia el boton no navega.
const URL_DATA := ""


func _text(key: String) -> String:
	return TEXTS.text(key, _lang)

func _ready() -> void:
	var ui_theme := Theme.new()
	ui_theme.default_font = Assets.ui_font()
	theme = ui_theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rtl: bool = _lang == "a"
	if rtl:
		layout_direction = Control.LAYOUT_DIRECTION_RTL
	var background := ColorRect.new()
	background.color = Color(0.035, 0.025, 0.065)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 10)
	box.layout_direction = Control.LAYOUT_DIRECTION_RTL if rtl else Control.LAYOUT_DIRECTION_LTR
	center.add_child(box)
	var title := Label.new()
	title.text = _text("pack_replace_title" if replace else "pack_title")
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	# La linea del archivo: el nombre va en latin, tal como lo escribio el diseno, con la flecha de
	# descarga justo antes.
	var drag := Label.new()
	drag.text = _text("pack_drag")
	drag.add_theme_font_size_override("font_size", 18)
	drag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(drag)
	# Una sola descarga, a todo el ancho. Antes eran dos botones, uno por fuente.
	var data_btn := Button.new()
	data_btn.text = _text("pack_btn_data")
	data_btn.custom_minimum_size.y = 56
	data_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	data_btn.tooltip_text = URL_DATA if URL_DATA != "" else _text("pack_btn_data")
	data_btn.pressed.connect(_open_data_link)
	box.add_child(data_btn)
	# Los dos enlaces de informacion, uno al lado del otro: la canal a la derecha y el como se usa
	# a la izquierda, como en el diseno.
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 10)
	info_row.layout_direction = Control.LAYOUT_DIRECTION_RTL if rtl else Control.LAYOUT_DIRECTION_LTR
	info_row.add_child(_link_button("pack_btn_channel", URL_CHANNEL))
	info_row.add_child(_link_button("pack_btn_how", URL_HOW))
	box.add_child(info_row)
	# Los cuatro pasos, en un solo bloque, con el numero a la derecha.
	var steps := Label.new()
	steps.text = _text("pack_how_steps")
	steps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	steps.custom_minimum_size = Vector2(620, 0)
	steps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	steps.add_theme_font_size_override("font_size", 15)
	box.add_child(steps)
	# El boton de siempre, al pie, con el mismo manejador que el de "tu dispositivo".
	_choose = Button.new()
	_choose.text = _text("pack_choose")
	_choose.tooltip_text = Tips.text("pack", Assets.lang)
	_choose.custom_minimum_size.y = 56
	_choose.pressed.connect(_select_pack)
	box.add_child(_choose)
	if replace:
		_back = Button.new()
		_back.text = _text("pack_back")
		_back.tooltip_text = Tips.text("back", Assets.lang)
		_back.custom_minimum_size.y = 52
		_back.pressed.connect(Game.open_launcher)
		box.add_child(_back)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(620, 36)
	box.add_child(_status)
	_picker = FileDialog.new()
	_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_picker.access = FileDialog.ACCESS_FILESYSTEM
	_picker.use_native_dialog = true
	_picker.filters = PackedStringArray(["*.pck,*.bppck,*.pak;" + _text("pack_filter") + ";application/octet-stream"])
	_picker.file_selected.connect(_import_selected)
	_picker.canceled.connect(_selection_cancelled)
	add_child(_picker)


## El boton ancho de descarga: sin destino todavia no navega a ningun sitio.
func _open_data_link() -> void:
	if URL_DATA == "":
		return
	var err := OS.shell_open(URL_DATA)
	if err != OK:
		_status.text = _text("pack_copy_failed")


## Boton que abre un destino externo. La ruta es OS.shell_open, la misma que usa la pantalla de
## primer arranque para su enlace de instrucciones: abre el navegador o la app del sistema, no un
## navegador interno que no sepa manejar un enlace t.me.
func _link_button(key: String, url: String) -> Button:
	var b := Button.new()
	b.text = _text(key)
	b.custom_minimum_size.y = 52
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = url
	b.pressed.connect(func() -> void:
		var err := OS.shell_open(url)
		if err != OK:
			_status.text = _text("pack_copy_failed"))
	return b


func _select_pack() -> void:
	_picker.popup_file_dialog()

func _selection_cancelled() -> void:
	_status.text = _text("pack_cancelled")

func _import_selected(source: String) -> void:
	if _worker != null:
		return
	_choose.disabled = true
	if _back != null: _back.disabled = true
	_status.text = _text("pack_copying")
	_worker = Thread.new()
	var started := _worker.start(PACK.install_pack.bind(source, Paths.user_content_pack_path(), replace))
	if started != OK:
		_worker = null
		_show_error("copy")
		return
	while _worker.is_alive():
		await get_tree().process_frame
	var result: Variant = _worker.wait_to_finish()
	_worker = null
	if not result is Dictionary or not result.get("ok", false):
		_show_error(str(result.get("error", "copy")) if result is Dictionary else "copy", str(result.get("game", "")) if result is Dictionary else "")
		return
	if replace:
		# El paquete anterior sigue montado en memoria: el nuevo se carga al reabrir la app.
		_status.text = _text("pack_replaced")
		if _back != null: _back.disabled = false
		return
	if not Paths.mount_user_content_pack():
		_show_error("resources")
		return
	Assets.reindex()
	CardDB.load_db()
	Audio.reload_native_tables()
	SaveData.load_or_create()
	_status.text = _text("pack_ready")
	Game.open_launcher()

func _show_error(reason: String, game := "") -> void:
	_choose.disabled = false
	if _back != null: _back.disabled = false
	match reason:
		"engine":
			var title: String = {"yugi": "Yugi", "kaiba": "Kaiba", "joey": "Joey"}.get(game, game)
			_status.text = _text("pack_engine") % title
		"format", "resources":
			_status.text = _text("pack_invalid")
		"installed":
			_status.text = _text("pack_installed")
		_:
			_status.text = _text("pack_copy_failed")

func _exit_tree() -> void:
	if _worker != null and _worker.is_started():
		_worker.wait_to_finish()
