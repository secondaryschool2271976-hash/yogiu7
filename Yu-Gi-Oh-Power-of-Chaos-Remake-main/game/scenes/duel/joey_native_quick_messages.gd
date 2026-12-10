extends Node2D
## Joey48da50/48dcd0: globos LAN con nombre azul, 32 ticks y cierre inmediato.
## El mismo popup48c1b0/48c5b0 del tutorial: Arial24GDI, ancho-64,
## x260/y500 local, x260/y100 remoto, colas popup.txt9/8 centradas abajo/arriba.
##
## El texto vive DENTRO del marco. Medido con el pack completo (4315 dialogos, ancho 451,
## Arial 21, separacion 2): el mensaje mas largo ocupa 351 px en 13 lineas y el globo mas alto
## 198 px, asi que el globo no puede crecer hasta el texto. Se pagina como el globo del tutorial
## (tutorial_overlay.gd parte por "<HR>"), una pagina por ventana de 32 ticks, y cada pagina se
## corta por palabras hasta caber en el globo mas alto - la pagina mas alta de todo el pack ocupa
## 162 px, ninguna se dibuja fuera del marco. El revelado tambien sale de la pagina: RATE
## caracteres por tick y una ventana de ceil(caracteres/RATE)+HOLD ticks, con 32 de minimo, asi que
## ninguna pagina se queda a medio revelar. _layout_message ademas recorta el label al marco que
## le toco, para que un texto que no quepa nunca se pinte sobre el tablero.
const DIR := "joey/tutorial/"
## Ritmo del revelado: 4 caracteres por tick, el nativo del globo, y una ventana derivada de la
## pagina, no un presupuesto de caracteres. 32 ticks es la ventana de siempre y sigue siendo el
## minimo, asi que un mensaje corto dura lo mismo que antes; una pagina larga alarga la ventana
## hasta que su ultimo caracter sale, mas HOLD ticks con la pagina ya completa para leerla.
const RATE := 4
const WINDOW_MIN := 32
const HOLD := 8
var timers := [0, 0]
var _labels: Array[RichTextLabel] = []
var _layout: Layout
var _bubble := [0, 0]
var _top := [0.0, 0.0]
var _pages: Array = [[], []]
var _page := [0, 0]
var _ticks := [WINDOW_MIN, WINDOW_MIN]
var _name := ["", ""]
var _clock := 0.0
func _ready() -> void:
	z_index = 86
	_layout = Assets.layout(DIR + "popup.txt")
	var font := Assets.ui_font()
	for side in 2:
		var text := RichTextLabel.new()
		text.bbcode_enabled = true
		var bubble_w := Assets.texture_size(DIR + _layout.resource(0)).x
		if bubble_w > 0:
			text.size.x = bubble_w - 64
		text.fit_content = true
		text.scroll_active = false
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_theme_font_override("normal_font", font)
		text.add_theme_font_size_override("normal_font_size", 21)
		text.add_theme_constant_override("line_separation", 2)
		text.add_theme_color_override("default_color", Color("080808"))
		text.hide()
		add_child(text)
		_labels.append(text)
func show_message(side: int, message_id: int, player_name: String) -> void:
	if side not in [0, 1]: return
	var dialogs: Variant = Assets.dialog_texts()
	if dialogs is not Array or message_id < 0 or message_id >= dialogs.size(): return
	_name[side] = player_name
	_pages[side] = _build_pages(side, str(dialogs[message_id]))
	_page[side] = 0
	_show_page(side)


## El pack ya escribe los dialogos largos como paginas separadas por <HR>; se respeta esa unidad
## y una pagina que aun no quepa se parte otra vez por palabras.
func _build_pages(side: int, raw: String) -> Array:
	var out: Array = []
	for part in raw.split("<HR>", false):
		var text := part.replace("<BR>", "\n")
		text = RegEx.create_from_string("@[0-9]|<[^>]+>").sub(text, "", true)
		text = text.replace("[", "[lb]").strip_edges()
		if text == "": continue
		out.append_array(_fit_pages(side, text))
	if out.is_empty(): out.append("")
	return out


## Alto del globo mas alto que el pack trae. 0 cuando no hay marcos: sin marcos no hay nada que
## recortar, y el label se queda con el ancho 0 que le deja _ready.
func _max_bubble_h() -> float:
	var h := 0.0
	for i in 3:
		h = maxf(h, Assets.texture_size(DIR + _layout.resource(i)).y)
	return h


func _fit_pages(side: int, text: String) -> Array:
	var label := _labels[side]
	var max_h := _max_bubble_h()
	label.text = text
	if max_h <= 0.0 or label.get_content_height() <= max_h:
		return [text]
	var out: Array = []
	var cur := ""
	for word in text.split(" "):
		var trial: String = word if cur == "" else cur + " " + word
		label.text = trial
		if cur == "" or label.get_content_height() <= max_h:
			cur = trial
		else:
			out.append(cur)
			cur = word
	if cur != "": out.append(cur)
	return out


func _show_page(side: int) -> void:
	var pages: Array = _pages[side]
	if pages.is_empty(): return
	# Names are literal text, never BBCode markup.
	var name := String(_name[side]).replace("[", "[lb]")
	_labels[side].text = "[color=#0000ff]" + name + "[/color]\n" + str(pages[_page[side]])
	_labels[side].visible_characters = 0
	_labels[side].show()
	timers[side] = 32   # provisional: _layout_message fija la ventana real con la tasa de la pagina
	_layout_message.call_deferred(side)


func _layout_message(side: int) -> void:
	var label := _labels[side]
	# El ritmo del revelado sale de la pagina, no de una constante: una tasa fija de caracteres por
	# tick y una ventana calculada con esa misma tasa, asi el texto se revela entero y el globo dura
	# exactamente lo que tarda en revelarse. 32 ticks es la ventana nativa del globo; una pagina de
	# 207 caracteres sale a 7 por tick y 30 ticks, y una de 300 a 10 por tick y 30 ticks. No hay
	# techo: la tasa se adapta y el revelado siempre termina antes de la ventana.
	var chars := maxi(1, label.get_total_character_count())
	_ticks[side] = maxi(WINDOW_MIN, ceili(float(chars) / float(RATE)) + HOLD)
	timers[side] = _ticks[side]
	var height := label.get_content_height()
	_bubble[side] = int(height > int(_layout.value(0))) + int(height > int(_layout.value(1)))
	# Measure only: _draw skips a side whose frames are absent.
	var bubble_size := Assets.texture_size(DIR + _layout.resource(_bubble[side]))
	var center := 500 if side == 0 else 100
	_top[side] = center - bubble_size.y / 2.0
	# El label no puede salirse del marco: _build_pages ya corta el texto al globo mas alto, y
	# esto es el cinturon - si aun asi no cabe, se recorta al marco en vez de pintarse encima.
	var inside := height
	if bubble_size.y > 0.0 and height > bubble_size.y:
		inside = bubble_size.y
		label.fit_content = false
		label.clip_contents = true
		label.size = Vector2(label.size.x, bubble_size.y)
	else:
		label.fit_content = true
	label.position = Vector2(292, center - inside / 2.0)
	queue_redraw()


func advance_tick() -> void:
	for side in 2:
		if timers[side] == 0: continue
		timers[side] -= 1
		_labels[side].visible_characters += RATE
		if timers[side] == 0:
			if _page[side] + 1 < _pages[side].size():
				_page[side] += 1
				_show_page(side)
			else:
				_labels[side].hide()
	queue_redraw()


func busy(side: int) -> bool:
	return side in [0, 1] and timers[side] > 0


func _process(delta: float) -> void:
	_clock += NativeClock.ticks(delta)
	while _clock >= 1:
		_clock -= 1
		advance_tick()


func _draw() -> void:
	if _layout == null: return
	for side in 2:
		if timers[side] == 0: continue
		var tex := Assets.texture(DIR + _layout.resource(_bubble[side]))
		var tail := Assets.texture(DIR + _layout.resource(9 if side == 0 else 8))
		if tex == null or tail == null: continue
		draw_texture(tex, Vector2(260, _top[side]))
		draw_texture(tail, Vector2(260 + (tex.get_width() - tail.get_width()) / 2.0,
			_top[side] + (tex.get_height() - 2 if side == 0 else 2 - tail.get_height())))
