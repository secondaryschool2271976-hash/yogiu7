extends Control
## Herramienta de prueba de efectos: busca una carta, empieza un duelo de practica con ella en
## la mano inicial y, si se indica, cartas en el campo/cementerio de cada lado y LP.
## El duelo lo monta Game.open_card_effect_test() con la maquinaria de DuelScenario.
##
## Interfaz: arriba se elige el lado (Jugador / Oponente) y su mazo (por defecto, el activo, uno
## guardado o uno del juego). Cada carta de la lista tiene "Hand" (mano), "Add" (campo: monstruo a
## la zona de monstruos, magia/trampa a la zona de magia/trampa segun su tipo) y "GY" (cementerio).
## Cada lado muestra cuatro secciones con TODAS las cartas anadidas: mano, campo, magia/trampa y
## cementerio. Tocar una carta anadida la quita.
## Todo va dentro de un ScrollContainer y los botones de empezar/volver viven en una barra fija.

const MAX_RESULTS := 30  # filas por pagina; el boton "mas" agrega otras 30
## Se listan TODAS las cartas de CardDB (originales y personalizadas). CUSTOM_MIN_ID ya no filtra.
const CUSTOM_MIN_ID := 2500
## Cartas que el usuario reporto como rotas: van siempre al principio de la lista.
## Sangan, Metalmorph, Flute of Summoning Dragon, Change of Heart, Mirror Force, DNA Surgery,
## Thousand-Eyes Idol / Restrict, Chosen One, Fusion Gate.
const PINNED_IDS := [47, 657, 966, 1027, 1056, 1145, 1333, 1334, 1414, 1547]
const ROW_HEIGHT := 52
const MON_MAX := 5
const ST_MAX := 5
const HAND_MAX := 5
const KINDS := ["hand", "field", "st", "grave", "fusion", "top"]
const FUSION_MAX := 15

const C_BG := Color(0.88, 0.93, 0.99)
const C_TEXT := Color(0.07, 0.10, 0.22)
const C_PLAYER := Color(0.10, 0.34, 0.76)
const C_OPP := Color(0.78, 0.20, 0.18)
const C_ADD := Color(0.05, 0.50, 0.30)
const C_GY := Color(0.45, 0.27, 0.74)
const C_HAND := Color(1.0, 0.72, 0.18)
const C_CARD := Color(1.0, 1.0, 1.0)
const C_BAR := Color(0.70, 0.80, 0.95)

var _scroll: ScrollContainer
var _list_box: VBoxContainer
var _status: Label
var _lp_o: LineEdit
var _lp_p: LineEdit
var _side := 0  # 0 = jugador, 1 = oponente
var _hand: Array = [[], []]
var _field: Array = [[], []]  # monstruos
var _st: Array = [[], []]     # magia / trampa
var _grave: Array = [[], []]
## Monstruos de fusion que se anaden al mazo de fusion (extra) de cada lado.
var _fusion: Array = [[], []]
## Cartas del mazo que se roban justo despues de la mano inicial, en este orden.
var _top: Array = [[], []]
var _deck_src: Array = [{"kind": "default"}, {"kind": "default"}]
var _deck_btns: Array = []
var _deck_overlay: Control = null
var _tab_buttons: Array = []
var _slots_box: VBoxContainer
var _rtl := false
var _last_press := {}
var _index: Array = []  # [id, nombre visible, carta], se construye una sola vez
var _style_cache := {}
var _search_timer: Timer
var _pending_query := ""
var _type_filter := "all"
var _race_filter := "all"
var _type_btn: Button
var _race_btn: Button
var _shown_limit := MAX_RESULTS
var _more_btn: Button
## Colocacion elegida para lo que se anade al campo: 0 ataque, 1 defensa, 11 boca abajo (monstruos);
## en magia/trampa, false = boca abajo y true = boca arriba. Se guarda en paralelo a _field / _st.
var _mon_pos := 0
var _st_up := false
var _field_c: Array = [[], []]
## Como llega cada monstruo del campo al tablero: "summon" (invocacion real) o "place" (0xf4, sin
## disparador de invocacion). Se guarda en paralelo a _field / _field_c.
var _field_how: Array = [[], []]
var _st_c: Array = [[], []]
var _pos_btn: Button
## Interruptor: los monstruos que se anaden al campo se invocan de verdad (por defecto) o se
## colocan sin invocacion. Colocar es un atajo que ningun duelo real produce: la carta esta en el
## campo pero su disparador de invocacion nunca se activa, y eso es lo que hacia que la pantalla
## ensenara una carta muerta que en un duelo funciona.
var _summon_on := true
var _summon_btn: Button
var _opp_btn: Button
var _opp_game := "yugi"
var _hot_seat_btn: Button
var _hot_seat := false


func _ready() -> void:
	_rtl = Assets.lang == "a"
	_build()
	_refresh("")
	_update_slots()
	_apply_side()
	add_child(BuildInfo.make_label())


func _txt(eng: String, ara: String, spa: String) -> String:
	match Assets.lang:
		"a": return ara
		"s": return spa
	return eng


func _flat(color: Color, radius := 12) -> StyleBoxFlat:
	# Los estilos se comparten entre botones: crear 4 por boton por pulsacion de tecla colgaba el movil.
	var ckey := "%s|%d" % [str(color), radius]
	if _style_cache.has(ckey):
		return _style_cache[ckey]
	var s := StyleBoxFlat.new()
	_style_cache[ckey] = s
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = color.darkened(0.28)
	s.set_border_width_all(2)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _color_button(b: Button, color: Color, font_size := 16) -> void:
	b.add_theme_stylebox_override("normal", _flat(color))
	b.add_theme_stylebox_override("hover", _flat(color.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", _flat(color.darkened(0.2)))
	b.add_theme_stylebox_override("focus", _flat(color))
	b.add_theme_color_override("font_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE


func _label(text: String, size := 15, color := C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if _rtl:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _side_color(side: int) -> Color:
	return C_PLAYER if side == 0 else C_OPP


func _side_name(side: int) -> String:
	return _txt("Player", "اللاعب", "Jugador") if side == 0 else _txt("Opponent", "الخصم", "Oponente")


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 0)
	if _rtl:
		page.layout_direction = Control.LAYOUT_DIRECTION_RTL
	add_child(page)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	page.add_child(_scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	_scroll.add_child(margin)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	col.add_child(_label(_txt("Card Effect Test", "اختبار تأثير البطاقات", "Prueba de efecto"), 28))
	col.add_child(_label(_txt("1. Choose Player or Opponent, and optionally a deck for that side. 2. Search a card and tap Hand, Add (field or spell/trap by card type) or GY (graveyard). 3. Tap an added card to remove it. 4. Press Start.",
			"١. اختر الجانب (اللاعب أو الخصم)، ويمكنك اختيار ديك له. ٢. ابحث عن البطاقة بالاسم أو الرقم، ثم اضغط «اليد» أو «الملعب» (وحش، أو سحر/فخ حسب نوع البطاقة) أو «المقبرة». ٣. لحذف بطاقة مضافة اضغط عليها. ٤. اضغط «ابدأ المباراة التجريبية». القائمة تعرض كل البطاقات.",
			"1. Elige Jugador u Oponente y, si quieres, un mazo para ese lado. 2. Busca una carta y pulsa Hand (mano), Add (campo o magia/trampa según el tipo) o GY (cementerio). 3. Toca una carta añadida para quitarla. 4. Pulsa Empezar."), 14))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	col.add_child(tabs)
	_tab_buttons = []
	for s in [0, 1]:
		var t := Button.new()
		t.text = _side_name(s)
		t.custom_minimum_size = Vector2(0, 58)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.pressed.connect(_set_side.bind(s))
		tabs.add_child(t)
		_tab_buttons.append(t)
	# Selector compacto del personaje rival: un boton pequeno que cambia al tocarlo.
	_opp_btn = Button.new()
	_opp_btn.custom_minimum_size = Vector2(150, 58)
	_opp_btn.clip_text = true
	_tap(_opp_btn, _cycle_opponent)
	tabs.add_child(_opp_btn)
	_update_opp_btn()

	var decks_row := HBoxContainer.new()
	decks_row.add_theme_constant_override("separation", 10)
	col.add_child(decks_row)
	_deck_btns = []
	for s2 in [0, 1]:
		var db := Button.new()
		db.custom_minimum_size = Vector2(0, 50)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.clip_text = true
		_tap(db, _open_deck_picker.bind(s2))
		decks_row.add_child(db)
		_deck_btns.append(db)
	_update_deck_buttons()

	_hot_seat_btn = Button.new()
	_hot_seat_btn.custom_minimum_size = Vector2(0, 50)
	_hot_seat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hot_seat_btn.clip_text = true
	_tap(_hot_seat_btn, _toggle_hot_seat)
	col.add_child(_hot_seat_btn)
	_update_hot_seat_btn()

	_pos_btn = Button.new()
	_pos_btn.custom_minimum_size = Vector2(0, 50)
	_pos_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tap(_pos_btn, _cycle_pos)
	col.add_child(_pos_btn)
	_update_pos_btn()

	_summon_btn = Button.new()
	_summon_btn.custom_minimum_size = Vector2(0, 50)
	_summon_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summon_btn.clip_text = true
	_tap(_summon_btn, _toggle_summon)
	col.add_child(_summon_btn)
	_update_summon_btn()

	var search := LineEdit.new()
	search.placeholder_text = _txt("Search a card by name", "ابحث بالاسم أو برقم البطاقة", "Busca una carta por nombre")
	search.text_changed.connect(_on_search_changed)
	_search_timer = Timer.new()
	_search_timer.one_shot = true
	_search_timer.wait_time = 0.35
	_search_timer.timeout.connect(func() -> void: _refresh(_pending_query))
	add_child(_search_timer)
	search.custom_minimum_size = Vector2(0, 50)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_direction = Control.TEXT_DIRECTION_RTL if _rtl else Control.TEXT_DIRECTION_AUTO
	search.add_theme_color_override("font_color", C_TEXT)
	search.add_theme_color_override("font_placeholder_color", Color(0.35, 0.40, 0.52))
	search.add_theme_stylebox_override("normal", _flat(C_CARD))
	search.add_theme_stylebox_override("focus", _flat(Color(1, 1, 0.92)))
	col.add_child(search)

	# Filtros por tipo (monstruo/hechizo/trampa/fusion...) y tipo de monstruo (Dragon...):
	# un toque avanza a la siguiente opcion; se combinan con la busqueda.
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	col.add_child(filter_row)
	_type_btn = Button.new()
	_type_btn.custom_minimum_size = Vector2(0, 46)
	_type_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_type_btn.clip_text = true
	_color_button(_type_btn, Color(0.33, 0.40, 0.56), 15)
	_tap(_type_btn, func() -> void: _cycle_filter(true))
	filter_row.add_child(_type_btn)
	_race_btn = Button.new()
	_race_btn.custom_minimum_size = Vector2(0, 46)
	_race_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_btn.clip_text = true
	_color_button(_race_btn, Color(0.33, 0.40, 0.56), 15)
	_tap(_race_btn, func() -> void: _cycle_filter(false))
	filter_row.add_child(_race_btn)
	_update_filter_btns()

	_status = _label("", 15)
	col.add_child(_status)

	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.custom_minimum_size = Vector2(0, 300)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(list_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	list_scroll.add_child(_list_box)

	col.add_child(_label(_txt("Added cards (in the order you picked them)", "البطاقات المضافة (بترتيب إضافتها)", "Cartas añadidas (en el orden elegido)"), 18))

	_slots_box = VBoxContainer.new()
	_slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots_box.add_theme_constant_override("separation", 8)
	col.add_child(_slots_box)

	var lp_row := HBoxContainer.new()
	lp_row.add_theme_constant_override("separation", 10)
	col.add_child(lp_row)
	_lp_p = _lp_edit(lp_row, _txt("Your LP (blank = 8000)", "نقاط حياتك (فارغ = 8000)", "Tus LP (vacío = 8000)"))
	_lp_o = _lp_edit(lp_row, _txt("Opponent LP (blank = 8000)", "نقاط حياة الخصم (فارغ = 8000)", "LP rival (vacío = 8000)"))

	var bar_bg := PanelContainer.new()
	bar_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = C_BAR
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	bar_bg.add_theme_stylebox_override("panel", style)
	page.add_child(bar_bg)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar_bg.add_child(row)

	var start := Button.new()
	start.text = _txt("Start practice duel", "ابدأ المباراة التجريبية", "Empezar duelo de prueba")
	start.custom_minimum_size = Vector2(0, 56)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_color_button(start, C_ADD, 19)
	start.pressed.connect(_on_start)
	row.add_child(start)

	var trace := Button.new()
	trace.text = _txt("Send trace", "إرسال التتبع", "Enviar rastro")
	trace.custom_minimum_size = Vector2(150, 56)
	trace.clip_text = true
	_color_button(trace, C_GY, 17)
	_tap(trace, _on_trace)
	row.add_child(trace)

	var back := Button.new()
	back.text = _txt("Back", "رجوع", "Volver")
	back.custom_minimum_size = Vector2(130, 56)
	_color_button(back, Color(0.33, 0.40, 0.56), 19)
	back.pressed.connect(func() -> void: Game.open_launcher())
	row.add_child(back)


func _opp_games() -> Array:
	var out: Array = []
	for g in ["yugi", "kaiba", "joey"]:
		if Paths.has_game(g):
			out.append(g)
	if out.is_empty():
		out.append("yugi")
	return out


func _opp_label(g: String) -> String:
	match g:
		"kaiba": return _txt("Kaiba", "كايبا", "Kaiba")
		"joey": return _txt("Joey", "جوي", "Joey")
	return _txt("Yugi", "يوغي", "Yugi")


func _update_opp_btn() -> void:
	if _opp_btn == null:
		return
	_opp_btn.text = "%s: %s ▾" % [_txt("Vs", "ضد", "Vs"), _opp_label(_opp_game)]
	_color_button(_opp_btn, C_OPP.darkened(0.1), 16)


func _hot_seat_supported() -> bool:
	return _opp_game in ["yugi", "kaiba"]


func _update_hot_seat_btn() -> void:
	if _hot_seat_btn == null:
		return
	var supported := _hot_seat_supported()
	if not supported:
		_hot_seat = false
	_hot_seat_btn.disabled = not supported
	if supported:
		var state := _txt("ON", "مفعّل", "activado") if _hot_seat else _txt("OFF", "غير مفعّل", "desactivado")
		_hot_seat_btn.text = "%s: %s" % [_txt("Control both sides", "التحكم بالجانبين", "Controlar ambos lados"), state]
		_color_button(_hot_seat_btn, C_ADD if _hot_seat else Color(0.35, 0.40, 0.62), 15)
	else:
		_hot_seat_btn.text = _txt("Control both sides: Joey not supported yet", "التحكم بالجانبين: جوي غير مدعوم بعد", "Controlar ambos lados: Joey aún no compatible")
		_color_button(_hot_seat_btn, Color(0.45, 0.48, 0.56), 15)
		_hot_seat_btn.add_theme_stylebox_override("disabled", _flat(Color(0.45, 0.48, 0.56)))
		_hot_seat_btn.add_theme_color_override("font_disabled_color", Color(0.86, 0.88, 0.92))
	_hot_seat_btn.tooltip_text = _txt("Joey is not supported yet. Use Yugi or Kaiba.", "جوي غير مدعوم بعد. استخدم يوغي أو كايبا.", "Joey aún no es compatible. Usa Yugi o Kaiba.") if not supported else ""


func _toggle_hot_seat() -> void:
	if not _hot_seat_supported():
		_status.text = _txt("Both-sides control is not supported for Joey yet. Use Yugi or Kaiba.", "التحكم بالجانبين غير مدعوم لجوي بعد. استخدم يوغي أو كايبا.", "El control de ambos lados aún no está disponible para Joey. Usa Yugi o Kaiba.")
		return
	_hot_seat = not _hot_seat
	_update_hot_seat_btn()
	_status.text = _txt("Both sides enabled: you control the bottom and top sides.", "تم تفعيل التحكم بالجانبين: أنت تتحكم بالجانب السفلي والعلوي.", "Ambos lados activado: controlas el lado inferior y el superior.") if _hot_seat else _txt("Both sides disabled.", "تم إيقاف التحكم بالجانبين.", "Ambos lados desactivado.")


func _cycle_opponent() -> void:
	var games := _opp_games()
	var i := games.find(_opp_game)
	_opp_game = str(games[(i + 1) % games.size()])
	_update_opp_btn()
	_update_hot_seat_btn()
	if not _hot_seat_supported():
		_status.text = _txt("Both-sides control is not supported for Joey yet. Use Yugi or Kaiba.", "التحكم بالجانبين غير مدعوم لجوي بعد. استخدم يوغي أو كايبا.", "El control de ambos lados aún no está disponible para Joey. Usa Yugi o Kaiba.")
	else:
		_status.text = _txt("Opponent: %s" % _opp_label(_opp_game), "الخصم: %s" % _opp_label(_opp_game), "Rival: %s" % _opp_label(_opp_game))


func _pos_name() -> String:
	var mon: String = _txt("Attack", "هجوم", "Ataque")
	if _mon_pos == 1:
		mon = _txt("Defense", "دفاع", "Defensa")
	elif _mon_pos == 11:
		mon = _txt("Face-down", "مقلوب", "Boca abajo")
	var st: String = _txt("face-up", "مكشوف", "boca arriba") if _st_up else _txt("face-down", "مخفي", "boca abajo")
	return "%s: %s  |  %s: %s" % [_txt("Monsters", "الوحوش", "Monstruos"), mon, _txt("Spell/Trap", "السحر/الفخ", "Magia/Trampa"), st]


func _update_pos_btn() -> void:
	if _pos_btn == null:
		return
	_pos_btn.text = _pos_name() + "  (" + _txt("tap to change", "اضغط للتغيير", "toca para cambiar") + ")"
	_color_button(_pos_btn, Color(0.35, 0.40, 0.62), 15)


## Cada toque pasa a la siguiente combinacion: ataque, defensa, boca abajo; y al dar la vuelta
## completa se alterna magia/trampa boca abajo / boca arriba.
func _cycle_pos() -> void:
	if _mon_pos == 0:
		_mon_pos = 1
	elif _mon_pos == 1:
		_mon_pos = 11
	else:
		_mon_pos = 0
		_st_up = not _st_up
	_update_pos_btn()


## Interruptor invocar/colocar. No cambia lo que la carta hace: cambia si llega al campo por una
## invocacion (y entonces sus disparadores de invocacion se activan, como en un duelo) o se escribe
## en la zona sin invocacion (util para preparar un tablero, pero ninguna carta reacciona).
func _toggle_summon() -> void:
	_summon_on = not _summon_on
	_update_summon_btn()
	_update_slots()
	_status.text = _txt(
			"Monsters added to the field are summoned for real." if _summon_on else "Monsters added to the field are placed with no summon: no summon trigger will fire.",
			"الوحوش التي تضيفها للملعب تُستدعى استدعاءً حقيقياً." if _summon_on else "الوحوش التي تضيفها للملعب تُوضع بدون استدعاء: لا يعمل أي تأثير استدعاء.",
			"Los monstruos que añadas al campo se invocan de verdad." if _summon_on else "Los monstruos que añadas al campo se colocan sin invocación: ningún disparador de invocación se activa.")


func _update_summon_btn() -> void:
	_summon_btn.text = _txt("Monsters on the field: Summon (real)",
			"وحوش الملعب: استدعاء حقيقي",
			"Monstruos al campo: invocar (real)") if _summon_on else _txt("Monsters on the field: Place (no summon)",
			"وحوش الملعب: وضع بدون استدعاء",
			"Monstruos al campo: colocar (sin invocación)")
	_color_button(_summon_btn, C_ADD if _summon_on else Color(0.52, 0.34, 0.08), 15)


## Etiqueta de la ruta que el motor va a usar para esta carta: el Extra Deck y los monstruos de
## nivel 5+ no se pueden invocar de normal sin tributos, asi que van por la via especial.
func _summon_route(id: int) -> String:
	var card := CardDB.by_id(id)
	if str(CardDB.card_shape_of(card)) == "fusion" or int(card.get("level", 0)) >= 5:
		return _txt("Special", "خاصة", "Especial")
	return _txt("Normal", "عادية", "Normal")


func _lp_edit(parent: HBoxContainer, placeholder: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(0, 48)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_color_override("font_color", C_TEXT)
	e.add_theme_color_override("font_placeholder_color", Color(0.45, 0.5, 0.6))
	e.add_theme_stylebox_override("normal", _flat(C_CARD))
	e.add_theme_stylebox_override("focus", _flat(Color(1, 1, 0.92)))
	parent.add_child(e)
	return e


func _set_side(side: int) -> void:
	_side = side
	_apply_side()
	_status.text = _txt("Adding to: %s" % _side_name(side), "الإضافة إلى: %s" % _side_name(side), "Añadiendo a: %s" % _side_name(side))


func _apply_side() -> void:
	for s in range(_tab_buttons.size()):
		var b: Button = _tab_buttons[s]
		var c := _side_color(s)
		if s == _side:
			_color_button(b, c, 22)
			b.text = "✔ " + _side_name(s)
		else:
			_color_button(b, c.lerp(Color(0.85, 0.88, 0.95), 0.65), 20)
			b.add_theme_color_override("font_color", c.darkened(0.2))
			b.add_theme_color_override("font_hover_color", c.darkened(0.2))
			b.add_theme_color_override("font_pressed_color", c.darkened(0.2))
			b.add_theme_color_override("font_focus_color", c.darkened(0.2))
			b.text = _side_name(s)
	_refresh_rows()


func _list_clear() -> void:
	if _list_box == null:
		return
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()


func _list_add(text: String, id: int) -> void:
	if _list_box == null:
		return
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	row.set_meta("id", id)

	var name_btn := Button.new()
	name_btn.text = text
	name_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT if _rtl else HORIZONTAL_ALIGNMENT_LEFT
	name_btn.clip_text = true
	name_btn.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_btn.focus_mode = Control.FOCUS_NONE
	name_btn.set_meta("role", "name")
	_tap(name_btn, _on_name_pressed.bind(id))
	row.add_child(name_btn)

	var hand_btn := Button.new()
	hand_btn.text = _txt("Hand", "اليد", "Mano")
	hand_btn.custom_minimum_size = Vector2(84, ROW_HEIGHT)
	hand_btn.clip_text = true
	hand_btn.set_meta("role", "hand")
	_tap(hand_btn, _on_add_pressed.bind(id, "hand"))
	row.add_child(hand_btn)

	var add_btn := Button.new()
	add_btn.text = _txt("Add", "الملعب", "Añadir")
	add_btn.custom_minimum_size = Vector2(76, ROW_HEIGHT)
	add_btn.clip_text = true
	add_btn.set_meta("role", "add")
	_tap(add_btn, _on_add_pressed.bind(id, "board"))
	row.add_child(add_btn)

	var gy_btn := Button.new()
	gy_btn.text = _txt("GY", "المقبرة", "Cem.")
	gy_btn.custom_minimum_size = Vector2(72, ROW_HEIGHT)
	gy_btn.clip_text = true
	gy_btn.set_meta("role", "gy")
	_tap(gy_btn, _on_add_pressed.bind(id, "grave"))
	row.add_child(gy_btn)

	var fusion_btn := Button.new()
	fusion_btn.text = _txt("Fusion", "دمج", "Fusión")
	fusion_btn.custom_minimum_size = Vector2(72, ROW_HEIGHT)
	fusion_btn.clip_text = true
	fusion_btn.set_meta("role", "fusion")
	_tap(fusion_btn, _on_add_pressed.bind(id, "fusion"))
	row.add_child(fusion_btn)

	var deck_btn := Button.new()
	deck_btn.text = _txt("Deck", "الديك", "Mazo")
	deck_btn.custom_minimum_size = Vector2(72, ROW_HEIGHT)
	deck_btn.clip_text = true
	deck_btn.set_meta("role", "deck")
	_tap(deck_btn, _on_add_pressed.bind(id, "top"))
	row.add_child(deck_btn)

	_list_box.add_child(row)
	_style_row(row)


## En Android el toque puede quedarse en el ScrollContainer y no llegar al boton: se escucha
## tambien el toque de pantalla. Un filtro de tiempo evita que cuente dos veces.
func _tap(button: Button, callback: Callable) -> void:
	var fire := func() -> void:
		var now := Time.get_ticks_msec()
		var key := button.get_instance_id()
		if now - int(_last_press.get(key, -1000)) < 350:
			return
		_last_press[key] = now
		callback.call()
	button.pressed.connect(fire)
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventScreenTouch and not event.pressed:
			fire.call())


func _style_row(row: HBoxContainer) -> void:
	for child in row.get_children():
		if not (child is Button):
			continue
		match str(child.get_meta("role")):
			"name":
				_color_button(child, C_CARD, 16)
				for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
					child.add_theme_color_override(k, C_TEXT)
			"hand":
				_color_button(child, C_HAND, 16)
				for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
					child.add_theme_color_override(k, C_TEXT)
			"add":
				_color_button(child, C_ADD, 18)
			"gy":
				_color_button(child, C_GY, 16)
			"fusion", "deck":
				_color_button(child, Color(0.20, 0.45, 0.30), 16)


func _refresh_rows() -> void:
	if _list_box == null:
		return
	for row in _list_box.get_children():
		if row is HBoxContainer:
			_style_row(row)


func _on_name_pressed(id: int) -> void:
	var card := CardDB.by_id(id)
	_status.text = "%s  (%s)" % [_card_name_by_id(id), _kind_label(card)]


func _kind_label(card: Dictionary) -> String:
	match str(card.get("category", "monster")):
		"spell": return _txt("Spell", "سحر", "Magia")
		"trap": return _txt("Trap", "فخ", "Trampa")
	return _txt("Monster", "وحش", "Monstruo")


func _is_field_spell(id: int) -> bool:
	var card := CardDB.by_id(id)
	return str(card.get("category", "")) == "spell" and CardDB.card_subcategory(card) == "field"


func _is_st(id: int) -> bool:
	var cat := str(CardDB.by_id(id).get("category", "monster"))
	return cat == "spell" or cat == "trap"


func _list_for(side: int, kind: String) -> Array:
	match kind:
		"hand": return _hand[side]
		"field": return _field[side]
		"st": return _st[side]
		"fusion": return _fusion[side]
		"top": return _top[side]
	return _grave[side]


func _kind_title(kind: String) -> String:
	match kind:
		"hand": return _txt("Hand", "اليد", "Mano")
		"field": return _txt("Field (monsters)", "ساحة الوحوش", "Campo (monstruos)")
		"st": return _txt("Spell/Trap", "السحر والفخ", "Magia/Trampa")
		"fusion": return _txt("Fusion deck", "بطاقات الدمج", "Mazo de fusión")
		"top": return _txt("Deck (next draws)", "الديك (السحب القادم)", "Mazo (próximos robos)")
	return _txt("Graveyard", "المقبرة", "Cementerio")


## kind: "hand", "board" (monstruo -> campo, magia/trampa -> zona M/T segun el tipo) o "grave".
func _on_add_pressed(id: int, kind: String) -> void:
	if kind == "board":
		kind = "st" if _is_st(id) else "field"
	var lst: Array = _list_for(_side, kind)
	var cap := 99
	match kind:
		"hand": cap = HAND_MAX
		"field": cap = MON_MAX
		"st": cap = ST_MAX
		"fusion": cap = FUSION_MAX
	if lst.size() >= cap:
		_status.text = _txt("%s: %s is full (%d)." % [_side_name(_side), _kind_title(kind), cap],
				"%s: %s ممتلئة (%d)." % [_side_name(_side), _kind_title(kind), cap],
				"%s: %s está lleno (%d)." % [_side_name(_side), _kind_title(kind), cap])
		return
	if kind == "st" and _is_field_spell(id):
		for existing in lst:
			if _is_field_spell(int(existing)):
				_status.text = _txt("%s already has a Field Spell." % _side_name(_side),
						"%s لديه بطاقة ساحة (Field) بالفعل." % _side_name(_side),
						"%s ya tiene una Magia de Campo." % _side_name(_side))
				return
	lst.append(id)
	if kind == "field":
		_field_c[_side].append(_mon_pos)
		_field_how[_side].append("summon" if _summon_on else "place")
	elif kind == "st":
		_st_c[_side].append(0 if _st_up else 1)
	_status.text = _txt("Added %s to %s - %s (#%d)" % [_card_name_by_id(id), _side_name(_side), _kind_title(kind), lst.size()],
			"تمت إضافة %s إلى %s ← %s (رقم %d)" % [_card_name_by_id(id), _side_name(_side), _kind_title(kind), lst.size()],
			"Añadida %s a %s - %s (n.º %d)" % [_card_name_by_id(id), _side_name(_side), _kind_title(kind), lst.size()])
	_update_slots()


func _remove_card(side: int, kind: String, index: int) -> void:
	var lst: Array = _list_for(side, kind)
	if index >= 0 and index < lst.size():
		lst.remove_at(index)
		if kind == "field" and index < _field_c[side].size():
			_field_c[side].remove_at(index)
			if index < _field_how[side].size():
				_field_how[side].remove_at(index)
		elif kind == "st" and index < _st_c[side].size():
			_st_c[side].remove_at(index)
	_update_slots()


## Casillas debajo de la lista: por lado, cuatro secciones (mano, campo, magia/trampa y
## cementerio) con todo lo anadido, numerado en el orden elegido. Tocar un chip lo quita.
func _update_slots() -> void:
	if _slots_box == null:
		return
	for child in _slots_box.get_children():
		_slots_box.remove_child(child)
		child.queue_free()
	for s in [0, 1]:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _flat(_side_color(s).lerp(Color(1, 1, 1), 0.8), 14))
		_slots_box.add_child(panel)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		panel.add_child(v)
		v.add_child(_label(_side_name(s) + "  ·  " + _deck_label(s), 18, _side_color(s).darkened(0.25)))
		for kind in KINDS:
			var lst: Array = _list_for(s, kind)
			v.add_child(_label("%s (%d):%s" % [_kind_title(kind), lst.size(), "" if not lst.is_empty() else " " + _txt("empty", "فارغ", "vacío")], 14))
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 6)
			flow.add_theme_constant_override("v_separation", 6)
			v.add_child(flow)
			for i in range(lst.size()):
				var chip := Button.new()
				var how_tag := ""
				if kind == "field" and i < _field_how[s].size():
					how_tag = "  ·  " + (_summon_route(int(lst[i])) if str(_field_how[s][i]) == "summon"
							else _txt("placed", "موضوعة", "colocada"))
				chip.text = "%d. %s%s  ✕" % [i + 1, _card_name_by_id(int(lst[i])), how_tag]
				chip.custom_minimum_size = Vector2(0, 40)
				var chip_color := _side_color(s)
				if kind == "grave":
					chip_color = C_GY
				elif kind == "fusion" or kind == "top":
					chip_color = Color(0.20, 0.45, 0.30)
				elif kind == "hand":
					chip_color = Color(0.68, 0.42, 0.02)
				_color_button(chip, chip_color, 14)
				_tap(chip, _remove_card.bind(s, kind, i))
				flow.add_child(chip)


# ---------------------------------------------------------------- mazos

func _deck_label(side: int) -> String:
	var src: Dictionary = _deck_src[side]
	match str(src.get("kind", "default")):
		"active": return _txt("Active deck", "المجموعة النشطة", "Mazo activo")
		"default": return _txt("Default deck", "المجموعة الافتراضية", "Mazo por defecto")
	return str(src.get("label", "?"))


func _update_deck_buttons() -> void:
	for s in range(_deck_btns.size()):
		var b: Button = _deck_btns[s]
		b.text = "%s: %s" % [_txt("Deck", "المجموعة", "Mazo"), _deck_label(s)]
		_color_button(b, _side_color(s).darkened(0.1), 15)


## Origenes de mazo: por defecto, activo, guardados en el dispositivo (.ydc) y los del juego.
func _deck_sources() -> Array:
	var out: Array = []
	out.append({"kind": "default"})
	out.append({"kind": "active"})
	var dir := Paths.save_dir.path_join("decks")
	if DirAccess.dir_exists_absolute(dir):
		var files := Array(DirAccess.get_files_at(dir))
		files.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		for f: String in files:
			if f.get_extension().to_lower() == "ydc":
				out.append({"kind": "ydc", "path": dir.path_join(f), "label": f.get_basename()})
	var presets: Dictionary = load("res://scenes/duel/rival_deck_choice.gd").PRESET_DECKS
	for g in ["yugi", "kaiba", "joey"]:
		for raw: Variant in presets.get(g, []):
			var e: Dictionary = raw
			var p := str(e.get("path", ""))
			if not load("res://scenes/duel/rival_deck_choice.gd").is_available(p):
				continue
			out.append({"kind": "json", "path": p, "label": "[%s] %s" % [g, _txt(str(e.get("en", "")), str(e.get("ar", "")), str(e.get("es", "")))]})
	return out


func _open_deck_picker(side: int) -> void:
	_close_deck_picker()
	var layer := ColorRect.new()
	layer.color = Color(0.05, 0.08, 0.16, 0.97)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	_deck_overlay = layer
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 14)
	layer.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	if _rtl:
		page.layout_direction = Control.LAYOUT_DIRECTION_RTL
	margin.add_child(page)
	page.add_child(_label(_txt("Deck for %s" % _side_name(side), "مجموعة %s" % _side_name(side), "Mazo de %s" % _side_name(side)), 24, Color(1, 1, 1)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	sc.add_child(box)
	for src: Dictionary in _deck_sources():
		var b := Button.new()
		var kind := str(src.get("kind", ""))
		var text := str(src.get("label", ""))
		if kind == "default":
			text = _txt("Default deck (original)", "المجموعة الافتراضية (الأصلية)", "Mazo por defecto (original)")
		elif kind == "active":
			text = _txt("Active deck (from the deck editor)", "المجموعة النشطة (من محرر المجموعات)", "Mazo activo (del editor)")
		elif kind == "ydc":
			text = "📁 " + text
		else:
			text = "🃏 " + text
		b.text = text
		b.clip_text = true
		b.custom_minimum_size = Vector2(0, 54)
		_color_button(b, Color(0.20, 0.30, 0.55), 16)
		_tap(b, _pick_deck.bind(side, src))
		box.add_child(b)
	var close := Button.new()
	close.text = _txt("Back", "رجوع", "Volver")
	close.custom_minimum_size = Vector2(0, 56)
	_color_button(close, Color(0.33, 0.40, 0.56), 19)
	_tap(close, _close_deck_picker)
	page.add_child(close)


func _close_deck_picker() -> void:
	if is_instance_valid(_deck_overlay):
		_deck_overlay.queue_free()
	_deck_overlay = null


func _pick_deck(side: int, src: Dictionary) -> void:
	_deck_src[side] = src
	_close_deck_picker()
	_update_deck_buttons()
	_update_slots()
	_status.text = _txt("%s deck: %s" % [_side_name(side), _deck_label(side)], "مجموعة %s: %s" % [_side_name(side), _deck_label(side)], "Mazo de %s: %s" % [_side_name(side), _deck_label(side)])


## El mazo elegido como {main, side, fusion}, o {} para usar el de defecto del duelo.
func _load_deck(side: int) -> Dictionary:
	var src: Dictionary = _deck_src[side]
	var raw: Variant = null
	match str(src.get("kind", "default")):
		"active":
			var decks: Dictionary = SaveData.data.get("decks", {})
			raw = decks.get("yugi", {})
		"ydc":
			raw = Ydc.load(str(src.get("path", "")))
		"json":
			# preset_deck covers both kinds of preset path: a file in the data pack, and a preset that
			# names a ladder deck (RivalDeckChoice.PRESET_PREFIX).
			raw = load("res://scenes/duel/rival_deck_choice.gd").preset_deck(str(src.get("path", "")))
	if not (raw is Dictionary) or (raw as Dictionary).get("main", []).is_empty():
		return {}
	var d: Dictionary = raw
	return {"main": Array(d.get("main", [])), "side": Array(d.get("side", [])), "fusion": Array(d.get("fusion", []))}


func _card_name_by_id(id: int) -> String:
	for card: Dictionary in CardDB.cards:
		if int(card.get("internal_id", 0)) == id:
			return _card_name(card)
	return str(id)


func _card_name(card: Dictionary) -> String:
	# Nombre en el idioma del juego; CardDB.text aplica el pack de traducciones
	# (p.ej. nombres arabes de translations/arabic-cards.json) con resaca a eng/spa.
	return CardDB.text(card, "names")


func _filter_label(options: Array, id: String) -> String:
	for o: Dictionary in options:
		if str(o.get("id", "")) == id:
			return str(o.get("label", id))
	return id


func _update_filter_btns() -> void:
	if _type_btn != null:
		_type_btn.text = _filter_label(CardDB.type_filter_options(Assets.lang), _type_filter)
	if _race_btn != null:
		_race_btn.text = _filter_label(CardDB.race_filter_options(Assets.lang), _race_filter)


func _cycle_filter(is_type: bool) -> void:
	var options: Array = CardDB.type_filter_options(Assets.lang) if is_type else CardDB.race_filter_options(Assets.lang)
	var cur := _type_filter if is_type else _race_filter
	var idx := 0
	for i in options.size():
		if str((options[i] as Dictionary).get("id", "")) == cur:
			idx = i
			break
	var nxt := str((options[(idx + 1) % options.size()] as Dictionary).get("id", "all"))
	if is_type:
		_type_filter = nxt
	else:
		_race_filter = nxt
	_update_filter_btns()
	_refresh(_pending_query)


func _on_search_changed(query: String) -> void:
	_pending_query = query
	_search_timer.start()


func _build_index() -> void:
	if not _index.is_empty():
		return
	for card: Dictionary in CardDB.cards:
		var cid := int(card.get("internal_id", 0))
		if cid < 0:
			continue
		_index.append([cid, _card_name(card), card])
	# Todas las cartas; las de PINNED_IDS (reportadas como rotas) van primero, luego por id.
	_index.sort_custom(func(a: Array, b: Array) -> bool:
		var pa := PINNED_IDS.has(int(a[0]))
		var pb := PINNED_IDS.has(int(b[0]))
		if pa != pb:
			return pa
		return int(a[0]) < int(b[0]))


func _refresh(query: String, limit := MAX_RESULTS) -> void:
	_build_index()
	_list_clear()
	_more_btn = null
	_shown_limit = limit
	var q := CardDB.normalize_search_text(query.strip_edges())
	var shown := 0
	var total := 0
	var is_id := q.is_valid_int()
	for entry: Array in _index:
		var cid := int(entry[0])
		var card: Dictionary = entry[2]
		if q != "" and not ((is_id and cid == int(q)) or CardDB.matches_search(card, q)):
			continue
		if (_type_filter != "all" or _race_filter != "all") and not CardDB.matches_filters(card, "", "all", _type_filter, "all", _race_filter):
			continue
		total += 1
		if shown < limit:
			_list_add("%s  ·  #%d" % [str(entry[1]), cid], cid)
			shown += 1
	if total > shown:
		_more_btn = Button.new()
		_more_btn.text = _txt("Show more (%d left)" % (total - shown), "عرض المزيد (باقي %d)" % (total - shown), "Mostrar más (faltan %d)" % (total - shown))
		_more_btn.custom_minimum_size = Vector2(0, ROW_HEIGHT)
		_color_button(_more_btn, Color(0.33, 0.40, 0.56), 18)
		var qq := query
		var lim := limit + MAX_RESULTS
		_tap(_more_btn, func() -> void: _refresh(qq, lim))
		_list_box.add_child(_more_btn)
	_status.text = _txt("%d cards" % total, "%d بطاقة" % total, "%d cartas" % total)


func _trace_status_path() -> String:
	return Paths.storage_dir.path_join("joey_chain_trace.txt")


## The diagnostic writes into the app's private storage. Android players cannot reach that
## folder, so Android opens the system save picker; desktop players get the full path on screen
## and in the clipboard.
func _on_trace() -> void:
	var src := _trace_status_path()
	if not FileAccess.file_exists(src):
		_status.text = _txt("No trace yet. Start the chain test first.", "لا يوجد ملف تتبع بعد. ابدأ اختبار السلسلة أولاً.", "Aún no hay rastro. Empieza la prueba de cadena primero.")
		return
	if OS.has_feature("android"):
		var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		var err := DisplayServer.file_dialog_show(
			_txt("Save trace", "حفظ التتبع", "Guardar rastro"),
			docs,
			"joey_chain_trace.txt",
			false,
			DisplayServer.FILE_DIALOG_MODE_SAVE_FILE,
			PackedStringArray(["*.txt"]),
			_on_trace_saved
		)
		if err != OK:
			_status.text = _txt("Could not open Android's save picker. Trace: %s" % src, "تعذر فتح نافذة الحفظ في Android. الملف: %s" % src, "No se pudo abrir el selector de guardado de Android. Rastro: %s" % src)
		return
	DisplayServer.clipboard_set(src)
	_status.text = _txt("Trace file: %s (path copied)" % src, "ملف التتبع: %s (تم نسخ المسار)" % src, "Archivo de rastro: %s (ruta copiada)" % src)


func _on_trace_saved(ok: bool, selected_paths: Array, _filter_index: int) -> void:
	if not ok:
		_status.text = _txt("Trace not saved.", "لم يتم حفظ التتبع.", "Rastro no guardado.")
		return
	if selected_paths.is_empty():
		_status.text = _txt("No save location was chosen.", "لم يتم اختيار مكان للحفظ.", "No se eligió una ubicación.")
		return
	var data := FileAccess.get_file_as_bytes(_trace_status_path())
	if data.is_empty():
		_status.text = _txt("Trace is empty or unreadable.", "ملف التتبع فارغ أو غير قابل للقراءة.", "El rastro está vacío o no se puede leer.")
		return
	var out := FileAccess.open(str(selected_paths[0]), FileAccess.WRITE)
	if out == null:
		_status.text = _txt("Could not write the trace to the chosen location.", "تعذر كتابة ملف التتبع في المكان المختار.", "No se pudo escribir el rastro en la ubicación elegida.")
		return
	out.store_buffer(data)
	out.close()
	_status.text = _txt("Trace saved. Send joey_chain_trace.txt in Telegram.", "تم حفظ التتبع. أرسل joey_chain_trace.txt في Telegram.", "Rastro guardado. Envía joey_chain_trace.txt por Telegram.")


func _on_start() -> void:
	var opts := {}
	for s2 in [0, 1]:
		var key := "p" if s2 == 0 else "o"
		var entries: Array = []
		var mz := 0
		var sz := 5
		for fi in range(_field[s2].size()):
			if mz < MON_MAX:
				var fc := int(_field_c[s2][fi]) if fi < _field_c[s2].size() else 0
				var how := str(_field_how[s2][fi]) if fi < _field_how[s2].size() else "place"
				entries.append({"card": int(_field[s2][fi]), "zone": mz, "c": fc, "how": how})
				mz += 1
		for si in range(_st[s2].size()):
			if sz >= 10:
				break
			var id := int(_st[s2][si])
			var sc := int(_st_c[s2][si]) if si < _st_c[s2].size() else 1
			if _is_field_spell(id):
				entries.append({"card": id, "zone": 10, "c": 0})
			else:
				entries.append({"card": id, "zone": sz, "c": sc})
				sz += 1
		if not entries.is_empty():
			opts["field_" + key] = entries
		if not _grave[s2].is_empty():
			opts["grave_" + key] = _grave[s2].duplicate()
		if not _fusion[s2].is_empty():
			opts["fusion_" + key] = _fusion[s2].duplicate()
		if not _top[s2].is_empty():
			opts["top_" + key] = _top[s2].duplicate()
		if not _hand[s2].is_empty():
			opts["hand_" + key] = _hand[s2].duplicate()
		var deck := _load_deck(s2)
		if not deck.is_empty():
			opts["deck_" + key] = deck
	if _lp_o.text.strip_edges().is_valid_int():
		opts["lp_o"] = int(_lp_o.text.strip_edges())
	if _lp_p.text.strip_edges().is_valid_int():
		opts["lp_p"] = int(_lp_p.text.strip_edges())
	opts["game"] = _opp_game
	if _hot_seat and _hot_seat_supported():
		opts["hot_seat"] = true
	Game.open_card_effect_test(opts)
