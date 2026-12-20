extends CanvasLayer
## Chat entre los jugadores de un duelo en red (online o LAN). Un boton flotante
## en el borde derecho (no tapa el tablero) abre un panel lateral con los
## mensajes enviados y recibidos, un cuadro para escribir y un boton de cerrar
## arriba. Transporte: paquete CHAT de Lan (ENet o rele, sin cambios de servidor).

const Emotes := preload("res://scenes/duel/duel_emotes.gd")
const PANEL_W := 250
## The report control's art: the owner's own red triangle (20 Dec).
const REPORT_ART := "res://assets/icons/report.png"
const BTN_SIZE := Vector2(44, 44)
## Lienzo del duelo. El boton de emotes se pega a SU esquina inferior izquierda, no a la del telefono:
## en el modo de pantalla "balanced" (el de movil) la mesa vive en un SubViewport de 800x600 dentro de
## una ventana EXPAND, y un Control anclado a 1.0 caeria en la esquina del aparato, fuera del tablero.
const CANVAS := Vector2(800, 600)
const EMOJI_MARGIN := 4.0
## Separacion entre el boton de emotes y el borde inferior de su panel.
const EMOJI_GAP := 6.0
const GOLD := Color(0.85, 0.70, 0.28, 0.96)
const DARK := Color(0.04, 0.06, 0.12, 0.94)
const TOAST_W := 300
const TOAST_SECS := 4.0
## Alto minimo que el panel conserva con el teclado virtual arriba. El panel cuelga de anchor_top 0 /
## anchor_bottom 1 con offset_top 8, y su propio minimo de contenido son ~125 px: sin este suelo el
## levantamiento por teclado lo dejaba en esa tira, con los mensajes rapidos y el cuadro de escritura
## fuera de la parte util de la pantalla.
const MIN_PANEL_H := 260.0
## Un mensaje retenido se reintenta solo hasta este plazo. El intervalo de envio (2000 ms) siempre
## se resuelve dentro de el, asi que agotarlo significa que el transporte rechaza el paquete con la
## sesion aun abierta (rele sin abrir, rival ido): se deja de intentar y se devuelve al cuadro con el
## mismo aviso que la rama sin sesion, en vez de dejarlo pendiente sin ninguna señal.
const PENDING_GIVE_UP_MS := 7000
## Mensajes rapidos predefinidos [ar, es, en]: se mandan por el camino de chat
## normal (paquete CHAT con su limite de ritmo), sin cambios de protocolo.
const QUICK_MESSAGES := [
	["حظ سعيد", "Buena suerte", "Good luck"],
	["لعبة جيدة", "Buen juego", "Good game"],
	["حركة جميلة", "Buena jugada", "Nice move"],
	["شكرا", "Gracias", "Thanks"],
	["انتظر", "Espera", "Wait"],
	["آسف", "Lo siento", "Sorry"],
]

## Globo de chat dibujado en codigo (sin recurso grafico): bocadillo con
## cola y tres puntos, en el dorado del panel.
class BubbleIcon:
	extends Control
	var bubble := Color(0.85, 0.70, 0.28, 0.96)
	var dots := Color(0.04, 0.06, 0.12, 0.94)
	var _box := StyleBoxFlat.new()
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.bg_color = bubble
		_box.set_corner_radius_all(5)
	func _draw() -> void:
		var bw := 22.0
		var bh := 15.0
		var rect := Rect2((size.x - bw) / 2.0, (size.y - bh) / 2.0 - 2.0, bw, bh)
		draw_style_box(_box, rect)
		var tail := PackedVector2Array([
			Vector2(rect.position.x + 4.0, rect.end.y - 1.0),
			Vector2(rect.position.x + 3.0, rect.end.y + 6.0),
			Vector2(rect.position.x + 11.0, rect.end.y - 1.0),
		])
		draw_colored_polygon(tail, bubble)
		for i in 3:
			draw_circle(Vector2(rect.position.x + 6.0 + float(i) * 5.0, rect.position.y + bh / 2.0), 1.6, dots)


var _open := false
var _unread := 0
var _button: Button
var _emoji: Button
var _emotes: Control
var _badge: Label
var _panel: PanelContainer
var _list: RichTextLabel
## Every message the OTHER player sent, in the order the list shows them: the report control is a link
## on the line, and its index points here for the words it would send.
var _received: Array = []
## Mensajes aceptados pero retenidos por el intervalo de envio: se envian en orden en cuanto la ventana abre.
var _pending: Array[String] = []
## Momento en que el primer mensaje retenido empezo a esperar; 0 con la cola vacia.
var _pending_since_msec := 0
var _scroll: ScrollContainer
var _edit: LineEdit
var _toast: PanelContainer
var _toast_label: Label
var _toast_clock := 0.0
## Veces que el panel pidio el teclado virtual y veces que lo cerro. En Android el teclado no sale
## por dibujar el campo: sale porque el campo toma el foco (LineEdit, NOTIFICATION_FOCUS_ENTER) o
## porque el motor le da un clic dentro (line_edit.cpp:613). Con el panel abierto y el foco en
## ninguna parte no hay ninguna de las dos, y el jugador ve los mensajes, toca el cuadro y no pasa
## nada. Se cuentan para que la celda pueda afirmar que el panel lo PIDIO (que el IME de un telefono
## concreto lo levante no se puede medir aqui).
var _keyboard_shown := 0
var _keyboard_hidden := 0
## Ultimo lienzo con el que se coloco el boton de emotes, para rehacer la colocacion cuando cambia
## (el duelo entra en el SubViewport despues de _ready, y una rotacion cambia la ventana).
var _last_canvas := Rect2()


static func lang_text(ar: String, es: String, en: String) -> String:
	if Assets.lang == "a":
		return ar
	if Assets.lang == "s":
		return es
	return en


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_button()
	_build_panel()
	_build_toast()
	_emotes = Emotes.new()
	add_child(_emotes)
	_emotes.picked.connect(_send_emote)
	_emotes.closed.connect(_toggle_emotes)
	Lan.chat_received.connect(_on_chat)
	_layout_emoji.call_deferred()


func _exit_tree() -> void:
	if Lan.chat_received.is_connected(_on_chat):
		Lan.chat_received.disconnect(_on_chat)


## true si el punto (coordenadas del viewport) cae sobre el boton o el panel
## abierto: normal_duel no debe entregar esos clics al motor.
func covers(pos: Vector2) -> bool:
	if (_emotes != null and _emotes.covers(pos)) or (_emoji != null and _emoji.get_global_rect().has_point(pos)):
		return true
	if _button != null and _button.visible and _button.get_global_rect().has_point(pos):
		return true
	if _open and _panel != null and _panel.visible and _panel.get_global_rect().has_point(pos):
		return true
	return false


func _build_button() -> void:
	var btn := Button.new()
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 0.5
	btn.anchor_bottom = 0.5
	btn.offset_left = -BTN_SIZE.x - 4.0
	btn.offset_right = -4.0
	btn.offset_top = -BTN_SIZE.y / 2.0
	btn.offset_bottom = BTN_SIZE.y / 2.0
	btn.tooltip_text = lang_text("دردشة", "Chat", "Chat")
	btn.accessibility_name = btn.tooltip_text
	var style := StyleBoxFlat.new()
	style.bg_color = Color(DARK.r, DARK.g, DARK.b, 0.82)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_color_override("font_color", GOLD)
	btn.add_theme_color_override("font_hover_color", GOLD)
	btn.pressed.connect(_toggle)
	add_child(btn)
	var icon := BubbleIcon.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(icon)
	var badge := Label.new()
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.anchor_top = 0.5
	badge.anchor_bottom = 0.5
	badge.offset_left = -BTN_SIZE.x - 2.0
	badge.offset_right = -BTN_SIZE.x + 14.0
	badge.offset_top = -BTN_SIZE.y / 2.0 - 6.0
	badge.offset_bottom = -BTN_SIZE.y / 2.0 + 10.0
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", Assets.ui_font(700))
	badge.add_theme_font_size_override("font_size", 10)
	badge.add_theme_color_override("font_color", Color.WHITE)
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.75, 0.12, 0.12, 0.95)
	badge_style.set_corner_radius_all(8)
	badge.add_theme_stylebox_override("normal", badge_style)
	badge.visible = false
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(badge)
	_button = btn
	_badge = badge

	# Bottom-left corner of the play area, the same corner the reference put it in; the picker opens
	# from that corner along the left edge. Position comes from _layout_emoji, not from anchors.
	_emoji = Button.new()
	_emoji.name = "EmojiButton"
	_emoji.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_emoji.position = Vector2(EMOJI_MARGIN, CANVAS.y - BTN_SIZE.y - EMOJI_MARGIN)
	_emoji.size = BTN_SIZE
	_emoji.tooltip_text = lang_text("ملصقات المبارزة", "Emotes del duelo", "Duel stickers")
	_emoji.accessibility_name = _emoji.tooltip_text
	_emoji.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		_emoji.add_theme_stylebox_override(state, style)
	add_child(_emoji)
	var smile := Emotes.SmileIcon.new()
	_emoji.add_child(smile)
	smile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_emoji.pressed.connect(_toggle_emotes)


## Esquina del lienzo del duelo en coordenadas del viewport. En el duelo real mide 800x600; en una
## ventana EXPAND el viewport logico es mas alto y el tablero sigue siendo el rectangulo 800x600 de
## arriba a la izquierda, asi que el boton no debe seguir al borde del aparato.
func _canvas_rect() -> Rect2:
	var vp := get_viewport()
	if vp == null:
		return Rect2(Vector2.ZERO, CANVAS)
	var view := vp.get_visible_rect().size
	return Rect2(Vector2.ZERO, Vector2(minf(view.x, CANVAS.x), minf(view.y, CANVAS.y)))


func _layout_emoji() -> void:
	if _emoji == null or not is_instance_valid(_emoji):
		return
	var canvas := _canvas_rect()
	var y := maxf(canvas.position.y + EMOJI_MARGIN, canvas.end.y - BTN_SIZE.y - EMOJI_MARGIN)
	_emoji.position = Vector2(canvas.position.x + EMOJI_MARGIN, y)
	_emoji.size = BTN_SIZE
	if _emotes != null and is_instance_valid(_emotes):
		_emotes.place_left_edge(canvas, Rect2(_emoji.position, _emoji.size), EMOJI_GAP)
	_last_canvas = canvas


func _toggle_emotes() -> void:
	var should_open: bool = not _emotes.open()
	if should_open and _open:
		_toggle() # releases the chat edit focus and keyboard
	_emotes.set_open(should_open)


## The rail's own two controls, run from a touch point the caller has already converted into this
## panel's coordinates. MobilePointer consumes every touch before the GUI sees it and normal_duel
## forwards a synthetic click at this point - but a pushed click does not press a Control that lives
## inside the margins SubViewport (measured on a plain Button in that SubViewport: fired on a touch
## routed through the container, did not fire on a pushed click). So the two controls run their action
## here, through the same functions their pressed connections call, and the panel does not depend on
## that click arriving. Returns true when the point was one of them.
func handle_tap(point: Vector2) -> bool:
	if _emoji != null and _emoji.get_global_rect().has_point(point):
		_toggle_emotes()
		return true
	if _button != null and _button.visible and _button.get_global_rect().has_point(point):
		_toggle()
		return true
	return false


func emote_mobile_touch(event: InputEventScreenTouch, point: Vector2) -> bool:
	return _emotes.mobile_touch(event, point)


func emote_mobile_drag(event: InputEventScreenDrag, point: Vector2) -> bool:
	return _emotes.mobile_drag(event, point)


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	# The panel must not sit under the chat button it opens: the button is anchored at the right edge
	# (x 752..796 at 800 wide), so the panel keeps a 56 px rail on the right and ends at x 744.
	panel.offset_left = -PANEL_W - 56.0
	panel.offset_right = -56.0
	panel.offset_top = 8.0
	panel.offset_bottom = -8.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = DARK
	panel_style.border_color = GOLD
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	panel_style.content_margin_left = 6.0
	panel_style.content_margin_right = 6.0
	panel_style.content_margin_top = 6.0
	panel_style.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", panel_style)
	panel.visible = false
	add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)
	# Cabecera: titulo a la izquierda y cerrar arriba a la derecha.
	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = lang_text("دردشة الدور", "Chat del duelo", "Duel chat")
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(28, 22)
	close_btn.add_theme_font_override("font", Assets.ui_font(700))
	close_btn.add_theme_font_size_override("font_size", 12)
	close_btn.add_theme_color_override("font_color", GOLD)
	var close_style := StyleBoxFlat.new()
	close_style.bg_color = Color(0.15, 0.05, 0.05, 0.9)
	close_style.border_color = GOLD
	close_style.set_border_width_all(1)
	close_style.set_corner_radius_all(4)
	close_btn.add_theme_stylebox_override("normal", close_style)
	close_btn.add_theme_stylebox_override("hover", close_style)
	close_btn.add_theme_stylebox_override("pressed", close_style)
	close_btn.pressed.connect(_toggle)
	header.add_child(close_btn)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	var list := RichTextLabel.new()
	list.bbcode_enabled = true
	list.fit_content = true
	list.scroll_following = true
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_font_override("normal_font", Assets.ui_font(400))
	list.add_theme_font_size_override("normal_font_size", 11)
	list.add_theme_color_override("default_color", Color(0.92, 0.92, 0.92))
	scroll.add_child(list)
	# Fila de mensajes rapidos: un toque manda el preset por el chat normal.
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 4)
	vbox.add_child(chips)
	for preset in QUICK_MESSAGES:
		var chip := Button.new()
		chip.text = lang_text(preset[0], preset[1], preset[2])
		chip.add_theme_font_override("font", Assets.ui_font(700))
		chip.add_theme_font_size_override("font_size", 10)
		chip.add_theme_color_override("font_color", GOLD)
		chip.add_theme_stylebox_override("normal", close_style)
		chip.add_theme_stylebox_override("hover", close_style)
		chip.add_theme_stylebox_override("pressed", close_style)
		chip.pressed.connect(_send_quick.bind(preset))
		chips.add_child(chip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	vbox.add_child(row)
	var edit := LineEdit.new()
	edit.max_length = Lan.CHAT_MAX_LEN
	edit.placeholder_text = lang_text("اكتب رسالة...", "Escribe un mensaje...", "Type a message...")
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 27 px en el lienzo de 800x600 son ~36 px fisicos en un telefono de 1080 de ancho: un blanco
	# pequeno para un dedo, y un toque que falla por poco no da ninguna senal (cae en el panel).
	edit.custom_minimum_size = Vector2(0, 34)
	edit.add_theme_font_override("font", Assets.ui_font(400))
	edit.add_theme_font_size_override("font_size", 11)
	edit.text_submitted.connect(func(_t: String) -> void: _send())
	row.add_child(edit)
	var send_btn := Button.new()
	send_btn.text = lang_text("أرسل", "Enviar", "Send")
	send_btn.add_theme_font_override("font", Assets.ui_font(700))
	send_btn.add_theme_font_size_override("font_size", 11)
	send_btn.add_theme_color_override("font_color", GOLD)
	send_btn.add_theme_stylebox_override("normal", close_style)
	send_btn.add_theme_stylebox_override("hover", close_style)
	send_btn.add_theme_stylebox_override("pressed", close_style)
	send_btn.pressed.connect(_send)
	row.add_child(send_btn)
	_panel = panel
	_list = list
	_list.meta_underlined = false
	_list.meta_clicked.connect(_on_chat_meta)
	_scroll = scroll
	_edit = edit


## Aviso pequeño sobre el boton cuando llega un mensaje con el panel cerrado:
## se muestra unos segundos y se oculta solo. No captura clics.
func _build_toast() -> void:
	var toast := PanelContainer.new()
	toast.anchor_left = 1.0
	toast.anchor_right = 1.0
	toast.anchor_top = 0.5
	toast.anchor_bottom = 0.5
	toast.offset_left = -TOAST_W - 4.0
	toast.offset_right = -4.0
	toast.offset_top = -BTN_SIZE.y / 2.0 - 52.0
	toast.offset_bottom = -BTN_SIZE.y / 2.0 - 14.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(DARK.r, DARK.g, DARK.b, 0.92)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	toast.add_theme_stylebox_override("panel", style)
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)
	var label := Label.new()
	label.text_direction = Control.TEXT_DIRECTION_AUTO
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Assets.ui_font(400))
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.93, 0.93, 0.93))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(label)
	_toast = toast
	_toast_label = label


func _show_toast(sender: String, text: String) -> void:
	if _toast == null:
		return
	_toast_label.text = "%s: %s" % [sender, text]
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_clock = 0.0


func _send_quick(preset: Array) -> void:
	var text: String = lang_text(preset[0], preset[1], preset[2])
	if _pending.is_empty() and Lan.send_chat(text):
		_delivered(true, Lan.local_name, Lan.sanitize_chat(text))
	elif Lan.state == Lan.State.CONNECTED:
		_pending.append(Lan.sanitize_chat(text))
		_show_toast(lang_text("قيد الإرسال", "En cola", "Queued"), text)
	else:
		_edit.placeholder_text = lang_text("انتظر لحظة...", "Espera un momento...", "Wait a moment...")
		_show_toast(lang_text("لم تُرسل", "No enviado", "Not sent"), lang_text("اضغط إرسال مرة أخرى", "Pulsa enviar otra vez", "Tap send again"))


func _toggle() -> void:
	_open = not _open
	_panel.visible = _open
	if _open:
		_emotes.set_open(false)
		_unread = 0
		_badge.visible = false
		if _toast != null:
			_toast.visible = false
	else:
		# El teclado se queda encima del tablero y se come los toques del duelo: al cerrar se
		# suelta el foco (que ya lo cierra solo) y se pide el cierre de forma explicita.
		if _edit != null and _edit.has_focus():
			_edit.release_focus()
		_hide_keyboard()


## El cuadro de escritura toma el foco, que es lo unico que levanta el teclado virtual. NO se llama al
## abrir: abrir el panel tiene que dejar la pantalla como estaba y el teclado no aparece hasta que el
## jugador toca el cuadro, que es el toque que significa "quiero escribir".
func _focus_box() -> void:
	if not _open or _edit == null or not is_instance_valid(_edit):
		return
	_edit.grab_focus()
	_edit.caret_column = _edit.text.length()
	_show_keyboard()


## Un LineEdit que ya tiene el foco no vuelve a pedir el teclado al recibir otro grab_focus, y en
## Android el teclado no regresa solo: hay que pedirlo (mismo caso medido en
## scenes/deck_editor/deck_code_dialog.gd:414). Sin esto, un jugador que oculta el teclado con el
## gesto de atras y toca el cuadro otra vez se queda sin teclado y sin forma de escribir.
func handle_touch(point: Vector2, pressed: bool) -> bool:
	if not _open or _edit == null or not is_instance_valid(_edit):
		return false
	if not _edit.get_global_rect().has_point(point):
		return false
	if pressed:
		_focus_box()
	return true


## Cuanto sube el panel por el teclado virtual, acotado para que el panel nunca quede por debajo de
## MIN_PANEL_H. Sin el tope, un teclado grande en una ventana ya encogida por el IME pedia mas alto
## del que hay y el panel se quedaba en su minimo de contenido, con el cuadro de escritura fuera.
func _keyboard_lift(kb: int, win_y: int) -> float:
	if kb <= 0:
		return 0.0
	var scale_y := float(win_y) / 600.0 if win_y > 0 else 1.0
	var area := _panel.get_parent_area_size() if _panel != null else Vector2(800, 600)
	var room := maxf(0.0, area.y - 16.0 - MIN_PANEL_H)
	return clampf(float(kb) / scale_y, 0.0, room)


func _show_keyboard() -> void:
	_keyboard_shown += 1
	if DisplayServer.has_method("virtual_keyboard_show"):
		DisplayServer.virtual_keyboard_show(_edit.text if _edit != null else "")


func _hide_keyboard() -> void:
	_keyboard_hidden += 1
	if DisplayServer.has_method("virtual_keyboard_hide"):
		DisplayServer.virtual_keyboard_hide()


func _send() -> void:
	var clean := Lan.sanitize_chat(_edit.text)
	if clean == "":
		return
	# A hand-typed sticker token is reserved; only the picker can enqueue one.
	if Emotes.token_id(clean) > 0:
		_show_toast(lang_text("لم تُرسل", "No enviado", "Not sent"), lang_text("اختر الملصق من القائمة", "Elige el emote en la lista", "Choose the sticker from the list"))
		return
	if _pending.is_empty() and Lan.send_chat(clean):
		_delivered(true, Lan.local_name, clean)
		_edit.text = ""
		_edit.placeholder_text = lang_text("اكتب رسالة...", "Escribe un mensaje...", "Type a message...")
	elif Lan.state == Lan.State.CONNECTED:
		# Rechazado por el intervalo de 2000 ms, no por la conexion: se retiene y se envia en orden cuando
		# la ventana abre. Antes se perdia en silencio (solo cambiaba el marcador de posicion).
		_pending.append(clean)
		_edit.text = ""
		_edit.placeholder_text = lang_text("اكتب رسالة...", "Escribe un mensaje...", "Type a message...")
		_show_toast(lang_text("قيد الإرسال", "En cola", "Queued"), clean)
	else:
		# Ritmo limitado o sin sesion: se conserva el texto para reintentar Y se avisa. Antes solo cambiaba
		# el marcador de posicion, asi que un mensaje rechazado por el limite de 2000 ms desaparecia sin
		# que el jugador pudiera saber que no se habia enviado.
		_edit.placeholder_text = lang_text("انتظر لحظة...", "Espera un momento...", "Wait a moment...")
		_show_toast(lang_text("لم تُرسل", "No enviado", "Not sent"), lang_text("اضغط إرسال مرة أخرى", "Pulsa enviar otra vez", "Tap send again"))


func _emote_text() -> String:
	return lang_text("ملصق", "Emote", "Sticker")


func _send_emote(id: int) -> void:
	var text := Emotes.token(id)
	if Emotes.token_id(text) == 0:
		return
	if _pending.is_empty() and Lan.send_chat(text):
		_emotes.set_open(false)
		_delivered(true, Lan.local_name, text)
	elif Lan.state == Lan.State.CONNECTED:
		for pending in _pending:
			if Emotes.token_id(pending) > 0:
				_show_toast(lang_text("قيد الإرسال", "En cola", "Queued"), _emote_text())
				return
		_pending.append(text)
		_emotes.set_open(false)
		_show_toast(lang_text("قيد الإرسال", "En cola", "Queued"), _emote_text())
	else:
		_show_toast(lang_text("لم يُرسل", "No enviado", "Not sent"), _emote_text())


func _delivered(mine: bool, sender: String, text: String) -> String:
	var id := Emotes.token_id(text)
	if id > 0:
		_emotes.show_sticker(id)
		text = _emote_text()
	_append(mine, sender, text)
	return text


func _on_chat(sender: String, text: String) -> void:
	text = _delivered(false, sender, text)
	if not _open:
		_unread += 1
		_badge.text = str(mini(_unread, 9)) + ("+" if _unread > 9 else "")
		_badge.visible = true
		_show_toast(sender, text)


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")


func _append(mine: bool, sender: String, text: String) -> void:
	var who := lang_text("أنا", "Yo", "Me") if mine else sender
	var index := -1
	if not mine:
		_received.append({"sender": sender, "text": text})
		index = _received.size() - 1
	_list.append_text(line_bbcode(mine, who, text, index))


## The BBCode of one chat line, exactly as the list receives it.
##
## Every message the other player sent carries a report control at its end. A duel message is never
## stored by the relay, so that report is this client's copy of the words plus the opponent's id from
## the room, and the relay files it unverified - which is the truth about it. The control is the
## owner's red triangle drawn as an [img] inside the line's [url]: an image is not a character, so the
## label's text APIs cannot show it, and this function is what tests/reports_cell asserts instead of
## re-typing the line format. 18x16 keeps the aspect of the 272x242 source.
func line_bbcode(mine: bool, who: String, text: String, index: int) -> String:
	var color := "#d9b23f" if mine else "#6fb7ff"
	var tail := ""
	if not mine:
		tail = " [url=rep:%d][img=18x16]%s[/img][/url]" % [index, REPORT_ART]
	return "[color=%s]%s:[/color] %s%s\n" % [color, _escape(who), _escape(text), tail]


## The report link at the end of a received line. Online only: a LAN duel has no account behind the
## other seat, so there is nobody to report to the relay.
func _on_chat_meta(meta: Variant) -> void:
	var tag: String = str(meta)
	if not tag.begins_with("rep:"):
		return
	var idx: int = int(tag.substr(4))
	if idx < 0 or idx >= _received.size():
		return
	var entry: Dictionary = _received[idx]
	var opp_id: String = Online.opponent_id if is_instance_valid(Online) else ""
	if opp_id == "":
		_show_toast(lang_text("بلاغ", "Reporte", "Report"), lang_text("الإبلاغ متاح أونلاين بس", "Reportar solo en partidas online", "Reporting works in online matches only"))
		return
	var dlg := ConfirmationDialog.new()
	dlg.title = lang_text("إبلاغ عن رسالة", "Reportar mensaje", "Report a message")
	dlg.dialog_text = lang_text("تبعت بلاغ عن %s؟", "¿Enviar un reporte sobre %s?", "Send a report about %s?") % str(entry.get("sender", ""))
	dlg.ok_button_text = lang_text("إبلاغ", "Reportar", "Report")
	dlg.cancel_button_text = lang_text("إلغاء", "Cancelar", "Cancel")
	add_child(dlg)
	dlg.confirmed.connect(func() -> void:
		var ok: bool = Online.send_report("duel", opp_id, 0, str(entry.get("text", "")))
		_show_toast(
			lang_text("بلاغ", "Reporte", "Report"),
			lang_text("تم إرسال البلاغ", "Reporte enviado", "Report sent") if ok else lang_text("البلاغ مابعتش", "No se envió", "Not sent")))
	dlg.confirmed.connect(func() -> void: dlg.queue_free())
	dlg.canceled.connect(func() -> void: dlg.queue_free())
	dlg.close_requested.connect(func() -> void: dlg.queue_free())
	dlg.popup_centered(Vector2i(360, 150))


## Envia lo retenido, en orden y sin juntar mensajes, en cuanto el intervalo lo permite.
func _flush_pending() -> void:
	if _pending.is_empty():
		_pending_since_msec = 0
		return
	if _pending_since_msec == 0:
		_pending_since_msec = Time.get_ticks_msec()
	if Lan.state != Lan.State.CONNECTED:
		# La conexion se fue con mensajes en cola: vuelven al cuadro de texto para poder reenviarlos, y se avisa.
		var unsent := _unsent_words()
		_pending.clear()
		_pending_since_msec = 0
		if not unsent.is_empty():
			_edit.text = unsent if _edit.text == "" else _edit.text + "\n" + unsent
		_show_toast(lang_text("لم تُرسل", "No enviado", "Not sent"), lang_text("انقطع الاتصال", "Conexion perdida", "Connection lost"))
		return
	if Lan.send_chat(_pending[0]):
		var t: String = _pending.pop_front()
		if Emotes.token_id(t) > 0 and _toast_label.text == "%s: %s" % [lang_text("قيد الإرسال", "En cola", "Queued"), _emote_text()]:
			_toast.hide()
		_delivered(true, Lan.local_name, t)
		_pending_since_msec = 0
		return
	if Time.get_ticks_msec() - _pending_since_msec < PENDING_GIVE_UP_MS:
		return
	# Se agoto el plazo sin que el transporte aceptara nada: se deja de intentar y las palabras
	# vuelven al cuadro con el aviso de siempre, para que el jugador sepa que no salieron.
	var unsent := _unsent_words()
	_pending.clear()
	_pending_since_msec = 0
	if not unsent.is_empty():
		_edit.text = unsent if _edit.text == "" else _edit.text + "\n" + unsent
	_edit.placeholder_text = lang_text("انتظر لحظة...", "Espera un momento...", "Wait a moment...")
	_show_toast(lang_text("لم تُرسل", "No enviado", "Not sent"), lang_text("اضغط إرسال مرة أخرى", "Pulsa enviar otra vez", "Tap send again"))


func _unsent_words() -> String:
	var words: PackedStringArray = []
	for text in _pending:
		if Emotes.token_id(text) == 0:
			words.append(text)
	return "\n".join(words)


func _process(_delta: float) -> void:
	if is_inside_tree() and _canvas_rect() != _last_canvas:
		_layout_emoji()
	_flush_pending()
	if _toast != null and _toast.visible:
		_toast_clock += _delta
		var left := TOAST_SECS - _toast_clock
		if left <= 0.0:
			_toast.visible = false
		elif left < 1.0:
			_toast.modulate.a = left
	# En Android el teclado virtual tapa la parte baja: se levanta el panel, con tope.
	if _open and _edit != null and _edit.has_focus():
		var lift := _keyboard_lift(DisplayServer.virtual_keyboard_get_height(), DisplayServer.window_get_size().y)
		if lift > 0.0:
			_panel.offset_bottom = -8.0 - lift
			return
	if _panel != null:
		_panel.offset_bottom = -8.0
