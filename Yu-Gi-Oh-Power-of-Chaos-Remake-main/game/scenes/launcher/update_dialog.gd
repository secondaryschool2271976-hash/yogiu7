extends Control
## Diálogo de actualización por parche. Es la cara del pipeline: el jugador ve qué trae la
## actualización, cuántos bytes faltan y puede saltarla y jugar offline.
##
## Lo que muestra, y por qué:
##  - el CONTEO DE BYTES al lado del porcentaje ("100%  3.00 / 3.00 MB"). Una barra sola no dice
##    nada cuando se queda quieta; el numero si. Sale del manifiesto (patch_size_bytes) y de lo
##    descargado, nunca de una constante.
##  - la descripción de una línea que se escribe por release (`notes` del manifiesto). No hay texto
##    por defecto: si el manifiesto no la trae, el diálogo no se muestra.
##  - "تخطي للعب الأوفلاين": el jugador puede rechazar la actualización y jugar el build base. Es
##    real, no un consuelo: sin parche el juego es el APK tal cual, y un parche rechazado o
##    retirado por el vigilante también arranca base.
##
## Árabe: el texto lo escribe una persona, no se copia de otro updater; la frase de estado es
## "جارٍ تنزيل التحديث الموقّع والتحقق منه..." (التحديث موقّع, no الموقّعة).

signal skip_pressed
## El jugador confirmo que quiere desinstalar el ultimo parche.
signal revert_requested

const GOLD := Color(0.95, 0.78, 0.32)
const ICE := Color(0.68, 0.88, 1.0)
const TEXT := Color(0.92, 0.93, 0.98)
const DIM := Color(0.72, 0.75, 0.84)

var _title: Label
var _notes: Label
var _bar: ProgressBar
var _bytes: Label
var _status: Label
var _skip: Button
var _revert: Button
var _confirm: VBoxContainer
var _confirm_text: Label
var _confirm_yes: Button
var _confirm_no: Button
var _revert_to := 0
## La vista de estado no cuenta bytes: mientras esta puesto, la linea de bytes no se dibuja.
var _state_view := false
var _total := 0
var _done := 0
var _finished := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.065, 0.125, 0.99)
	style.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.55)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(26)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 18
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	_title = _label("تحديث بيانات اللعبة", 28, GOLD, true)
	box.add_child(_title)
	_notes = _label("", 18, TEXT, true)
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes.custom_minimum_size = Vector2(0, 0)
	box.add_child(_notes)

	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 100.0
	_bar.value = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 18)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.12, 0.14, 0.22, 1.0)
	track.set_corner_radius_all(9)
	_bar.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.set_corner_radius_all(9)
	_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_bar)

	_bytes = _label("", 17, ICE, true)
	box.add_child(_bytes)
	_status = _label("", 15, DIM, true)
	box.add_child(_status)

	_skip = Button.new()
	_skip.text = "تخطي"
	_skip.custom_minimum_size = Vector2(0, 50)
	_skip.add_theme_font_override("font", Assets.ui_font(700) if is_instance_valid(Assets) else null)
	_skip.add_theme_font_size_override("font_size", 18)
	_skip.add_theme_color_override("font_color", TEXT)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.11, 0.13, 0.20, 1.0)
	normal.border_color = Color(ICE.r, ICE.g, ICE.b, 0.45)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	_skip.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.16, 0.19, 0.28, 1.0)
	_skip.add_theme_stylebox_override("hover", hover)
	_skip.pressed.connect(func() -> void: skip_pressed.emit())
	box.add_child(_skip)

	# DESINSTALAR EL ULTIMO PARCHE. La fila no existe cuando no hay nada que deshacer: una fila
	# siempre presente que nunca hace nada se lee como una pantalla rota.
	_revert = Button.new()
	_revert.text = "إلغاء تثبيت الباتش الأخير"
	_revert.custom_minimum_size = Vector2(0, 46)
	_revert.add_theme_font_size_override("font_size", 17)
	_revert.add_theme_color_override("font_color", DIM)
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0.09, 0.10, 0.16, 1.0)
	plain.border_color = Color(DIM.r, DIM.g, DIM.b, 0.35)
	plain.set_border_width_all(1)
	plain.set_corner_radius_all(10)
	_revert.add_theme_stylebox_override("normal", plain)
	_revert.visible = false
	_revert.pressed.connect(_on_revert_pressed)
	box.add_child(_revert)

	_confirm = VBoxContainer.new()
	_confirm.add_theme_constant_override("separation", 10)
	_confirm.visible = false
	_confirm_text = _label("", 16, TEXT, true)
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_confirm_yes = Button.new()
	_confirm_yes.text = "إلغاء التثبيت"
	_style_action(_confirm_yes)
	_confirm_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_yes.pressed.connect(func() -> void:
		_confirm.visible = false
		_revert.visible = false
		_status.text = "بترجع للباتش السابق..."
		revert_requested.emit())
	_confirm_no = Button.new()
	_confirm_no.text = "تراجع"
	_style_action(_confirm_no)
	_confirm_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_no.pressed.connect(func() -> void: _confirm.visible = false)
	row.add_child(_confirm_yes)
	row.add_child(_confirm_no)
	_confirm.add_child(row)
	box.add_child(_confirm)


## El mismo aspecto que el resto de botones del dialogo: contorno redondeado sobre fondo oscuro.
## Se usa en la confirmacion para que no parezca el boton de otro dialogo.
func _style_action(b: Button) -> void:
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", TEXT)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.11, 0.13, 0.20, 1.0)
	box.border_color = Color(ICE.r, ICE.g, ICE.b, 0.45)
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", box)
	var hover := box.duplicate()
	hover.bg_color = Color(0.16, 0.19, 0.28, 1.0)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)


func _label(text: String, size: int, color: Color, right_aligned: bool) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if is_instance_valid(Assets):
		l.add_theme_font_override("font", Assets.ui_font(700))
	if right_aligned:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.layout_direction = Control.LAYOUT_DIRECTION_RTL
	return l


## `headline` es el titular que se lee ANTES de que baje un byte («تحديث جاهز للتنزيل — 1.0 ميجا»),
## `notes` la línea del manifiesto, `total` los bytes del parche y `done` lo que ya está en disco
## cuando el aviso se abre con la descarga a medias.
func present(headline: String, notes: String, total: int, done := 0) -> void:
	_state_view = false
	_bytes.visible = true
	_bar.visible = true
	_title.text = headline
	_notes.text = notes
	_notes.visible = notes != ""
	_total = maxi(total, 0)
	_done = clampi(done, 0, _total if _total > 0 else done)
	_refresh("جارٍ تنزيل التحديث الموقّع والتحقق منه...")


## `done` es lo descargado y verificado hasta ahora.
func set_progress(done: int, status := "") -> void:
	_done = clampi(done, 0, _total if _total > 0 else done)
	_refresh(status)


## La descarga termino. El aviso NO se cierra solo: se queda con la barra llena hasta que el
## jugador lo cierre. La frase del estado final la escribe el dueno, no este archivo, asi que aqui
## no hay texto inventado: la barra dice cuanto se bajo y nada mas.
func finish(ok: bool) -> void:
	_finished = true
	if ok:
		_bar.value = 100.0
		_done = _total
		_bytes.text = "100%%   %s" % UpdateFormat.of(_total, _total)
		_status.text = "خلص التنزيل. هيتفعّل لما تقفل اللعبة وتفتحها تاني."
		# «تخطي» en una descarga terminada se lee como "sáltate lo que acaba de terminar", que es
		# justo la frase que hace pensar al jugador que no funciono. Terminado = «تمام».
		_skip.text = "تمام"
	else:
		# Una descarga fallida con el estado en blanco es el mismo silencio que costaba toda la noche
		# en el aviso: el jugador ve una barra quieta y nada que le diga si vuelve a pasar. La frase
		# es del dueno, escrita para este caso, y dice lo unico cierto: no se bajo y se reintenta al
		# abrir el juego.
		_status.text = "التنزيل ما كملش. هحاول تاني لما تفتح اللعبة."
		_skip.text = "تخطي"


## Cara de rechazo: el cliente encontro un parche y no lo puede ofrecer. Una linea, sin codigos,
## sin barra y sin boton de saltar: no hay nada que descargar ni que rechazar. La frase la escribe
## quien llama, porque la unica que se puede decir sin mentir depende del motivo.
func refuse(line: String, title := "تحديث مش هيتركّب") -> void:
	_finished = true
	_title.text = title
	_notes.visible = false
	_bar.visible = false
	_bytes.text = ""
	_status.text = line
	_skip.text = "تمام"


func _refresh(status: String) -> void:
	var percent := 0.0
	if _total > 0:
		percent = 100.0 * float(_done) / float(_total)
	_bar.value = percent
	_bytes.text = "%d%%   %s" % [int(percent), UpdateFormat.of(_done, _total)]
	_bytes.visible = not _state_view
	if status != "":
		_status.text = status


## Vista de estado: no hay nada que descargar, pero hay un parche montado y puede haber uno
## anterior al que volver. `revert_to` es la version a la que se vuelve, 0 si no hay vuelta atras.
func present_state(headline: String, line: String, revert_to: int) -> void:
	_title.text = headline
	_notes.visible = false
	_bar.visible = false
	_bytes.text = ""
	_status.text = line
	_skip.text = "تمام"
	# Sin bytes que contar, la linea de bytes se queda fuera: dejarla vacia abre un hueco entre el
	# titular y el estado. El flag sobrevive a cualquier _refresh posterior.
	_state_view = true
	_bytes.visible = false
	_bar.visible = false
	_revert_to = revert_to
	_revert.visible = revert_to > 0
	_confirm.visible = false
	_finished = true


func _on_revert_pressed() -> void:
	if _revert_to <= 0:
		return
	_confirm_text.text = "إلغاء تثبيت الباتش الأخير؟ هيرجع للباتش %d." % _revert_to
	_confirm.visible = true


## Lo que devolvio el intento: "" si fue bien, o el motivo en una frase que el jugador entiende.
func show_revert_result(reason: String, line: String) -> void:
	_confirm.visible = false
	_revert.visible = reason == ""
	_status.text = line
