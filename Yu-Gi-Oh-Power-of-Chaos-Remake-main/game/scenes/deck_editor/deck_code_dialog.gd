extends CanvasLayer
## Dialogo de codigos de dike. Dos modos:
##   "save"    -> nombre (obligatorio) + codigo (opcional: sin codigo el dike queda local)
##   "recover" -> solo el codigo
## Los errores se dicen con palabras en la linea de estado; nada falla en silencio.

signal submitted(deck_name: String, code: String)
signal cancelled

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

var mode := "save"
## Motivo por el que el codigo escrito no se puede publicar ("" si es valido).
var code_error := ""

var _name_edit: LineEdit = null
var _code_edit: LineEdit = null
var _status: Label = null
var _confirm: Button = null
var _cancel: Button = null
var _done := false
var _busy := false
var _press_point := Vector2.ZERO
var _moved := false
var _normalizing := false
var _busy_token := 0


static func _tr(ar: String, es: String, en: String) -> String:
	if is_instance_valid(Assets):
		if Assets.lang == "a":
			return ar
		if Assets.lang == "s":
			return es
	return en


func setup(dialog_mode: String, suggested_name := "") -> void:
	mode = dialog_mode
	set_meta("suggested_name", suggested_name)


func _ready() -> void:
	layer = 99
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
	panel.custom_minimum_size = Vector2(560, 0)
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

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)

	var title := Label.new()
	if mode == "save":
		title.text = _tr("حفظ الديك الحالي", "Guardar el mazo actual", "Save current deck")
	elif mode == "add":
		title.text = _tr("إضافة كود", "Añadir código", "Add code")
	else:
		title.text = _tr("استرداد بالكود", "Recuperar con código", "Recover by code")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", DialogTheme.GOLD)
	root.add_child(title)

	var hint := Label.new()
	if mode == "save":
		hint.text = _tr("اكتب اسماً للديك. الكود اختياري: بدونه يُحفظ الديك على جهازك فقط.",
				"Ponle un nombre. El código es opcional: sin él el mazo se guarda solo en tu dispositivo.",
				"Name the deck. The code is optional: without one the deck is saved on your device only.")
	elif mode == "add":
		hint.text = _tr("اكتب كوداً لهذا الديك لمشاركته مع لاعب آخر.",
				"Escribe un código para este mazo y compártelo con otro jugador.",
				"Give this deck a code to share it with another player.")
	else:
		hint.text = _tr("اكتب الكود الذي وصلك من اللاعب الآخر، من 4 إلى 12 حرفاً أو رقماً.",
				"Escribe el código que te pasó el otro jugador, de 4 a 12 letras o números.",
				"Type the code the other player gave you, 4 to 12 letters or digits.")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_override("font", Assets.ui_font())
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", DialogTheme.CYAN_SOFT)
	root.add_child(_text_holder(hint, 46))

	if mode == "save":
		_name_edit = _make_edit(str(get_meta("suggested_name", "")), _tr("اسم الديك", "Nombre del mazo", "Deck name"), 40)
		root.add_child(_field(_tr("اسم الديك", "Nombre del mazo", "Deck name"), _name_edit))
	_code_edit = _make_edit("", _tr("الكود (اختياري)", "Código (opcional)", "Code (optional)") if mode == "save" \
			else _tr("الكود", "Código", "Code"), 12)
	root.add_child(_field(_tr("الكود", "Código", "Code"), _code_edit))

	_status = Label.new()
	_status.text = ""
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(0, 56)
	_status.add_theme_font_override("font", Assets.ui_font(700))
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	root.add_child(_text_holder(_status, 84))

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	root.add_child(bar)
	_cancel = _make_button(_tr("إلغاء", "Cancelar", "Cancel"), false)
	_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel.pressed.connect(_cancel_pressed)
	bar.add_child(_cancel)
	var confirm_text := _tr("حفظ", "Guardar", "Save")
	if mode == "add":
		confirm_text = _tr("إضافة", "Añadir", "Add")
	elif mode == "recover":
		confirm_text = _tr("استرداد", "Recuperar", "Recover")
	_confirm = _make_button(confirm_text, true)
	_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm.pressed.connect(_confirm_pressed)
	bar.add_child(_confirm)

	if _code_edit != null:
		_code_edit.text_changed.connect(_normalize_code_field)
	if _name_edit != null:
		_name_edit.grab_focus()
	else:
		_code_edit.grab_focus()


func _field(label_text: String, edit: LineEdit) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_override("font", Assets.ui_font(700))
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	box.add_child(l)
	box.add_child(edit)
	return box


## Un Label con autowrap dentro de un contenedor no acota su ancho: su minimo es el ancho del
## texto entero, asi que el panel se estiraba hasta ~900 px segun el mensaje y cambiaba de tamano
## entre un intento y el siguiente. El texto vive dentro de un Control de ancho fijo, y el Label
## se ajusta a el y parte las lineas.
func _text_holder(label: Label, height: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sync_holder_height.call_deferred(label)
	return holder


## El alto del hueco sigue al texto ya partido: un mensaje de cuatro lineas se ve entero, y el
## panel no cambia de ancho segun lo que diga el mensaje.
func _sync_holder_height(label: Label) -> void:
	if label == null or not is_instance_valid(label):
		return
	var holder: Control = label.get_parent()
	if holder == null:
		return
	holder.custom_minimum_size.y = maxf(holder.custom_minimum_size.y, label.get_minimum_size().y)


func _make_edit(value: String, placeholder: String, max_len: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = value
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.custom_minimum_size = Vector2(0, 52)
	e.add_theme_font_override("font", Assets.ui_font(700))
	e.add_theme_font_size_override("font_size", 20)
	e.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	e.add_theme_color_override("font_placeholder_color", Color(0.62, 0.66, 0.76))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.082, 0.098, 0.205, 0.98)
	st.border_color = DialogTheme.GOLD
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 12
	st.content_margin_right = 12
	e.add_theme_stylebox_override("normal", st)
	e.add_theme_stylebox_override("focus", st)
	return e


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
		b.add_theme_stylebox_override(state, s)
	return b


func set_status(text: String, is_error: bool) -> void:
	if _status == null:
		return
	_status.text = text
	_status.add_theme_color_override("font_color", Color(1.0, 0.52, 0.48) if is_error else DialogTheme.GOLD_LIGHT)
	_sync_holder_height.call_deferred(_status)


func set_busy(busy: bool) -> void:
	_busy = busy
	_busy_token += 1
	var token := _busy_token
	if _confirm != null:
		_confirm.disabled = busy
	if _cancel != null:
		_cancel.disabled = busy
	if not busy:
		return
	# Si el servidor no contesta, el dialogo no se queda con los botones muertos: a los 20
	# segundos se suelta y se dice, en vez de dejar al jugador escribiendo sin poder enviar.
	await get_tree().create_timer(20.0).timeout
	if token != _busy_token or not _busy:
		return
	_busy = false
	if _confirm != null:
		_confirm.disabled = false
	if _cancel != null:
		_cancel.disabled = false
	allow_retry()
	set_status(_recover_failure(_tr("لم يأتِ رد من الخادم.\nهذه مشكلة اتصال وليست خطأ في الكود. حاول مرة أخرى.",
			"El servidor no respondió.\nEs un problema de conexión, no del código. Inténtalo otra vez.",
			"No answer from the server.\nThat is a connection problem, not a wrong code. Try again.")), true)


## El caracter es el sujeto de la frase, y se nombran todos los que sobran de una vez: si solo
## se nombra el primero, el jugador lo corrige y se choca con el siguiente. Dos lineas cortas,
## el corte en el espacio, para que no se parta mal en pantallas estrechas.
func _bad_chars_text(bad_chars: Array) -> String:
	var parts := PackedStringArray()
	for c: Variant in bad_chars:
		parts.append(str(c))
	var one := bad_chars.size() == 1
	if Assets.lang == "a":
		var joined := "، ".join(parts)
		var head := "الحرف %s غير مسموح." if one else "الحروف %s غير مسموحة."
		return (head % joined) + "\n" + "المسموح: الحروف الإنجليزية من A إلى Z، والأرقام من 2 إلى 9"
	if Assets.lang == "s":
		var joined_s := " y ".join(parts)
		var head_s := "El carácter %s no está permitido." if one else "Los caracteres %s no están permitidos."
		return (head_s % joined_s) + "\n" + "Permitido: las letras de A a Z y los dígitos del 2 al 9"
	var joined_e := " and ".join(parts)
	var head_e := "The character %s is not allowed." if one else "The characters %s are not allowed."
	return (head_e % joined_e) + "\n" + "Allowed: the letters A to Z and the digits 2 to 9"


## Todo fallo del modo "recover" empieza por la misma frase y sigue con el motivo. Asi el
## jugador ve que el intento fallo y cual de los fallos fue, en vez de pulsar y no saber nada.
func _recover_failure(reason: String) -> String:
	if mode != "recover":
		return reason
	return _tr("فشل استرداد الكود: ", "Fallo al recuperar el código: ", "Code recovery failed: ") + reason


## Un fallo no deja el dialogo muerto: el jugador corrige el codigo y vuelve a intentarlo sin
## tener que cancelar y abrir el dialogo otra vez.
func allow_retry() -> void:
	_done = false


## El campo no rechaza lo que se puede arreglar: pegar en minusculas o con espacios o guiones
## deja el codigo como lo genera la app. Lo que no tiene traduccion (1, 0, I, L, O) se queda a
## la vista para que el mensaje lo pueda nombrar.
func _normalize_code_field() -> void:
	if _normalizing or _code_edit == null or _busy:
		return
	var up := _code_edit.text.to_upper().replace(" ", "").replace("-", "").replace("_", "")
	if up == _code_edit.text:
		return
	_normalizing = true
	var caret := _code_edit.caret_column
	_code_edit.text = up
	_code_edit.caret_column = mini(caret, up.length())
	_normalizing = false


func _confirm_pressed() -> void:
	if _done or _busy:
		return
	code_error = ""
	var typed_code: String = _code_edit.text.strip_edges() if _code_edit != null else ""
	var code: String = DeckCode.normalize_code(typed_code)
	var deck_name := ""
	if _name_edit != null:
		deck_name = _name_edit.text.strip_edges()
		if deck_name == "":
			set_status(_tr("اكتب اسماً للديك", "Escribe un nombre para el mazo", "Type a deck name"), true)
			return
	# Mayusculas y separadores se arreglan solos (el campo los normaliza al teclear). Lo que si
	# sobra se nombra: "11234b" no falla por la b, falla por los 1, que un codigo no usa.
	if typed_code != "":
		var bad_chars: Array = DeckCode.invalid_chars(typed_code)
		if not bad_chars.is_empty():
			code_error = _bad_chars_text(bad_chars)
		elif code == "":
			# Los limites salen de las constantes, para que el mensaje y la comprobacion no se
			# separen nunca mas.
			code_error = _tr("طول الكود غير صحيح.\nالكود من %d إلى %d حرفاً أو رقماً" % [DeckCode.CODE_MIN, DeckCode.CODE_MAX],
					"Longitud no válida.\nEl código tiene de %d a %d letras o números" % [DeckCode.CODE_MIN, DeckCode.CODE_MAX],
					"Wrong length.\nA code is %d to %d letters or digits" % [DeckCode.CODE_MIN, DeckCode.CODE_MAX])
	if code_error != "":
		# El codigo mal escrito no se publica nunca. Al guardar tampoco bloquea: el dike se
		# guarda sin codigo y el motivo se dice en la linea de estado (mode "save").
		if mode != "save":
			set_status(_recover_failure(code_error), true)
			if _code_edit != null:
				_code_edit.grab_focus()
				_code_edit.caret_column = _code_edit.text.length()
			return
		code = ""
	if mode != "save" and code == "":
		set_status(_recover_failure(_tr("لم تكتب كوداً.\nالكود من %d إلى %d حرفاً أو رقماً" % [DeckCode.CODE_MIN, DeckCode.CODE_MAX],
				"No has escrito ningún código.\nEl código tiene de %d a %d letras o números" % [DeckCode.CODE_MIN, DeckCode.CODE_MAX],
				"You typed no code.\nA code is %d to %d letters or digits" % [DeckCode.CODE_MIN, DeckCode.CODE_MAX])), true)
		if _code_edit != null:
			_code_edit.grab_focus()
		return
	_done = true
	submitted.emit(deck_name, code)


## Mientras la peticion esta en vuelo el dialogo no se puede cerrar: si se cerrara, la respuesta
## llegaria a un dialogo que ya no existe y el fallo se perderia sin decir nada.
func _cancel_pressed() -> void:
	if _done or _busy:
		return
	_done = true
	cancelled.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_cancel_pressed()


## El puntero movil consume el toque y reinyecta raton en coordenadas de escena; los Control de
## este CanvasLayer viven en pixeles del viewport, asi que el toque se convierte aqui igual que
## en deck_import_picker.
func _viewport_point(scene_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * scene_pos


func _control_at(point: Vector2) -> Control:
	for c: Control in [_confirm, _cancel, _name_edit, _code_edit]:
		if c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().grow(6.0).has_point(point):
			return c
	return null


func handle_mobile_touch(event: InputEventScreenTouch, scene_pos: Vector2) -> bool:
	if _done:
		return true
	var point: Vector2 = _viewport_point(scene_pos)
	if event.pressed:
		_press_point = point
		_moved = false
		return true
	if _moved:
		return true
	var c := _control_at(point)
	if c is Button:
		if not (c as Button).disabled:
			(c as Button).pressed.emit()
	elif c is LineEdit:
		var e: LineEdit = c
		# Un LineEdit que ya tiene el foco no reacciona a otro grab_focus, y en Android el teclado
		# no vuelve a salir: el jugador toca el campo, no pasa nada y no puede corregir el codigo.
		_press_mouse(point)
		e.grab_focus()
		e.caret_column = e.text.length()
		if DisplayServer.has_method("virtual_keyboard_show"):
			DisplayServer.virtual_keyboard_show(e.text)
	return true


## Un clic de raton de verdad en el punto del toque, para que el Control lo trate como en
## escritorio (es lo mismo que hace core/mobile_pointer.gd con _press/_release).
##
## `point` viene en el lienzo de ESTE viewport; Input.parse_input_event espera pixeles de la
## VENTANA. En un movil la pantalla no vive en la ventana: con el modo de pantalla de fabrica
## («balanced», autoload/launcher_settings.gd:65) Game.goto la mete en el SubViewport de
## scenes/duel/duel_margins.gd, que a su vez esta colocado dentro del lienzo de la raiz. Convertir
## solo con el transform del viewport propio saltaba el sitio del contenedor y el clic caia 133 px
## de lienzo a la izquierda del dedo (240 px de ventana a 2400x1080) - medido en
## tests/touch_code_dialog_cell.gd, casilla A4.
##
## Las dos marcas del final no son cosmeticas: core/mobile_pointer.gd:940-942 y
## autoload/platform_input.gd:161-162 marcan asi cada raton sintetizado. Sin ellas
## scenes/duel/duel_cursor_visual.gd:73-76 toma el clic por un raton fisico y enciende el puntero
## del PC encima del movil - la «يد الكمبيوتر» de estas dos pantallas (casilla B2).
func _press_mouse(point: Vector2) -> void:
	var root_vp := get_tree().root
	var win: Vector2
	if get_viewport() == root_vp:
		# Pantalla colgada de la raiz (escritorio, o un movil con el modo "original").
		win = root_vp.get_final_transform() * point
	elif is_instance_valid(Game) and is_instance_valid(Game._screen_host) \
			and Game._screen_host.has_method("duel_transform"):
		# Pantalla dentro del SubViewport del duelo: el mismo camino que el toque, al reves
		# (core/mobile_pointer.gd:126-131 lo usa para entrar; aqui se usa para salir).
		win = root_vp.get_final_transform() * (Game._screen_host.duel_transform() * point)
	else:
		win = get_viewport().get_final_transform() * point
	var press := InputEventMouseButton.new()
	press.position = win
	press.global_position = win
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.device = InputEvent.DEVICE_ID_EMULATION
	press.set_meta("platform_touch", true)
	Input.parse_input_event(press)
	var release := InputEventMouseButton.new()
	release.position = win
	release.global_position = win
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.device = InputEvent.DEVICE_ID_EMULATION
	release.set_meta("platform_touch", true)
	Input.parse_input_event(release)


func handle_mobile_drag(event: InputEventScreenDrag, scene_pos: Vector2) -> bool:
	if _done:
		return true
	if _viewport_point(scene_pos).distance_to(_press_point) > 12.0:
		_moved = true
	return true
