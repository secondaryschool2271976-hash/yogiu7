extends Node2D
## Lista de cartas (coleccion). Yugi: clase de 0x45f680 (list/list_scene.txt), un tick nativo
## por vuelta de 0x45f840:
##   45e510 carta o boton bajo el puntero | 45e890 teclas (llevan el puntero, 4600f0)
##   443640 objetos (panel de detalle 45fa60) | 45de60 clic | dibujo: panel, 45f060 filtros,
##   45f120 titulo/Back/flechas/paginas, 45ec70 cuadricula (y avance del volteo), 45f2b0 tasa.
##
## list_scene: 0 titulo | 1-2 Back (normal, senalado) | 3-4 cifras de pagina (centro)
##             5-8 flechas izq. (senalada, pulsada), der. (senalada, pulsada): el fondo ya las
##             trae, solo se dibujan al senalarlas | 9 marco de la carta senalada (su posicion
##             es la de la cuadricula) | 10 NEW (5 fotogramas) | 11 tasa (esquina sup. der.)
##             | 12 simbolos "/.%" (anchos 11, 5, 20) | 13-15 filtro "solo", 16-18 "todas"
##             (apagado, senalado, activo)
## list_detail: 0 fondo (posicion de la carta grande) | 1-2 texto (sup. izq., inf. der.)
##             | 3 linea sobre ATK/DEF (X) | 4 barra de desplazamiento
##
## Las cartas son los indices 1..0x45a cuyo CARD_Pack.bin cae en la mascara del juego,
## ordenados por CARD_Sort_<idioma>.bin (0x45e3a0); 50 por pagina en 10x5.

const PER_PAGE := 50                 # 0x32
var _narrow_query := ""
var _narrow_filter_key := ""
const COLS := 10
const ROWS := 5
const PITCH := Vector2i(0x37, 0x57)
const MINI := Vector2i(50, 72)       # 0x5af730/0x5af734
## 0x45e890 y 0x4117a0 (0x538770): 1 arriba, 2 abajo, 3 izquierda, 4 derecha, 6 decidir,
## 0xc cancelar, 0xf/0x10 RePag/AvPag (tabla de 0x45c700).
const KEYS := {KEY_UP: 1, KEY_KP_8: 1, KEY_DOWN: 2, KEY_KP_2: 2, KEY_LEFT: 3, KEY_KP_4: 3,
	KEY_RIGHT: 4, KEY_KP_6: 4, KEY_ENTER: 6, KEY_KP_ENTER: 6, KEY_ESCAPE: 0xc, KEY_INSERT: 0xc,
	KEY_KP_0: 0xc, KEY_PAGEUP: 0xf, KEY_PAGEDOWN: 0x10}
const SORT_LANG := {"a": "eng", "s": "spa", "e": "eng", "g": "ger", "f": "fra", "i": "ita", "j": "jpn"}
## Panel de detalle (Yugi 45fa60, Kaiba 461c00, Joey 47cbe0) sobre la clase 412c50: colores
## 0xBBGGRR de nombre, tipo, descripcion y ATK/DEF (412410 los escribe como
## <FONT color="#RRGGBB">). Kaiba no los cambia y quedan los de 412b30.
const DETAIL_COLORS := {
	"yugi": {"name": "#101010", "type": "#612a00", "body": "#4b2f1a", "stats": "#612a00"},
	"kaiba": {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff", "stats": "#ffff00"},
	"joey": {"name": "#201824", "type": "#5e2715", "body": "#2b1d03", "stats": "#3b2704"},
}
## Alto de la linea de ATK/DEF (+0x15c): Kaiba 0xd + 2, Joey el de su clase base.
const STATS_HEIGHT := {"yugi": 0xd, "kaiba": 0xf, "joey": 0xe}
## Kaiba 45fae0: el alto del texto cuenta 6 px mas (sus mascaras tapan arriba y abajo).
const TEXT_EXTRA := {"yugi": 0, "kaiba": 6, "joey": 0}
## Paso de las cifras de pagina (460730): Kaiba pasa 0xc; Yugi y Joey 0 = ancho del glifo.
const PAGE_ADVANCE := {"yugi": 0, "kaiba": 0xc, "joey": 0}
const SCROLL_STEP := 0x13            # 45f560 +0x60
const MUSIC := {
	"yugi": "yugi/voice/stream/kaban.wav",
	"kaiba": "kaiba/voice/stream/m_kaban.wav",
	"joey": "joey/voice/stream/m_kaban.wav",
}

var game: String
var _scene: Layout
var _detail: Layout
var _dir := ""
var _tex: Array[Texture2D] = []

var _cards: Array[Dictionary] = []   # +0x410 (como diccionarios de CardDB)
var _owned_count := 0                # +0x3f8
var _total_all := 0
var _pages := 1                      # +0x400
var _all := false                    # +0x404: mascara de 540430 en vez de 540410
var _has_other := false              # +0x405: hay cartas obtenidas fuera de "solo"
var _page := -1                      # +0x3ec (45f680 lo deja en -1)
var _prev_page := -1                 # +0x3f0
var _flip := 0                       # +0x408: +-0x100 hacia 0 de 8 en 8
var _hover := -9                     # +0x3f4
var _rest := 0                       # +0x3d0
var _last := Vector2i(-1, -1)        # +0x3dc/+0x3e0
var _started := false                # +0x3d8
var _joey_title := 0                 # 47ed50: contador local, dos MT al byte bajo 16
var _ar_title_rect := Rect2()        # rect del arte del titulo que en arabe no se dibuja
var _kaiba_open := 0                 # 4613d0: 0..184 en pasos8 (24 ticks)
var _origin := Vector2i.ZERO         # +0x3e4/+0x3e8
var _detail_card := 0                # +0x10 del panel: indice (0 = reverso)
var _shown_card := -1                # +0x14

var _mouse := Vector2(-1, -1)
# True when the last mouse event came from the mobile pointer (synthetic touch), not from a
# real mouse. A finger resting on a card is not a hover: without this, a drag that pauses for
# four ticks opened the card under the finger.
var _mouse_is_touch := false
var _released := false
var _keys := {}
var _clock := 0.0
var _left_down := false
var _ops: Array = []
var _layer := 0                      # capa de la orden siguiente (ver _draw_ops)
var _layers: Array[Node2D] = []
var _blend := NativeBlend.new()
var _sort_key := PackedInt32Array()
var _by_index := {}

var _page_font: DigitFont
var _rate_font: DigitFont
var _text := RichTextLabel.new()
var _detail_reveal: RefCounted = preload("res://core/card_detail_reveal.gd").new()
var _stats := Label.new()
## Alto REAL de la linea de ATK/DEF, medido al montar el panel: la tabla trae 13 px pero el Label
## no baja de su minimo (23 a 12 px) y colgaba fuera del recuadro. Ver _setup_detail.
var _stats_height := 0
var _text_clip := Control.new()
var _scroll: NativeScrollBar
var _text_rect := Rect2i()           # +0x160..+0x16c del panel
var _text_top_padding := 0
var _search_query := ""
var _filter_attr := "all"
var _filter_type := "all"
var _filter_race := "all"
var _filter_attr_multi: Array[String] = []
var _filter_type_multi: Array[String] = []
var _filter_race_multi: Array[String] = []
var _search_btn: Button
var _search_box: HBoxContainer
var _search_edit: LineEdit
var _search_ok: Button
var _search_clear: Button
var _search_popup: PanelContainer
var _popup_edit: LineEdit
var _popup_ok: Button
var _popup_clear: Button
var _popup_cancel: Button
var _filter_attr_btn: Button
var _filter_type_btn: Button
var _filter_race_btn: Button
var _filter_dropdown_panel: PanelContainer
var _filter_dropdown_title: Label
var _filter_dropdown_grid: GridContainer
var _filter_dropdown_mode: String = ""
var _filter_option_buttons: Array[Button] = []
var _filter_option_ids: Array[String] = []
var _filter_opt_normal_style: StyleBoxFlat
var _filter_opt_hover_style: StyleBoxFlat
var _filter_opt_active_style: StyleBoxFlat
var _popup_reset: Button
var _syncing_search := false
var _search_selected_slot := -1
## Related-cards view: the card the player asked "what depends on this" about, and the set of ids that
## answer it. Non-zero anchor = the grid is showing only those cards; 0 = ordinary list.
## 0 is a real internal_id in this pool (index 816, Blue-Eyes White Dragon), so the on/off switch
## cannot be the anchor: _related_on carries the state and the anchor is only the card it is about.
var _related_on := false
var _related_anchor := 0
var _related_name := ""
var _related_ids := {}
var _related_btn: Button
var _cursor = preload("res://scenes/duel/duel_cursor_visual.gd").new()


func _init(game_id: String) -> void:
	game = game_id
	_dir = "%s/list/" % game


func _ready() -> void:
	_scene = Assets.layout(_dir + "list_scene.txt")
	_detail = Assets.layout(_dir + "list_detail.txt")
	for i in _scene.items.size():
		_tex.append(Assets.texture(_dir + _scene.resource(i)))
	_origin = _num(_scene, 9)
	var page_tex: Texture2D = _tex[3] if _tex.size() > 3 else null
	var rate_tex: Texture2D = _tex[11] if _tex.size() > 11 else null
	_page_font = DigitFont.new(page_tex, null, "", null, page_tex.get_width() / 10 if page_tex != null else 10)
	_rate_font = DigitFont.new(rate_tex, null, "", null, rate_tex.get_width() / 10 if rate_tex != null else 10)
	# El pool vive en CardDB.cards y un parche que reescribe card_db.gd lo deja vacio: la
	# recarga esta en CardDB.ensure_loaded(), pero aqui se lee el CAMPO, asi que se pide antes.
	if CardDB.cards.is_empty():
		CardDB.ensure_loaded()
	for card: Dictionary in CardDB.cards:
		_by_index[int(card.get("index", 0))] = card
	_load_sort_key()
	_build_detail()
	for which in [1, 2]:
		_layers.append(_Layer.new(self, which))
		add_child(_layers.back())
	_build_search_bar()
	_mouse = get_local_mouse_position()
	_cursor.z_index = 200
	add_child(_cursor)
	_cursor.update(_mouse, false)
	_rebuild()
	_has_other = _owns_outside_only()
	_set_page(0, true)
	Audio.play_music(MUSIC[game])


## XXXYYY de una linea (el motor divide entre 1000).
static func _num(layout: Layout, i: int) -> Vector2i:
	if layout == null or i < 0 or i >= layout.items.size():
		return Vector2i.ZERO
	var v := int(str(layout.value(i)))
	return Vector2i(v / 1000, v % 1000)


func _size(i: int) -> Vector2i:
	return Vector2i(_tex[i].get_size()) if i >= 0 and i < _tex.size() and _tex[i] != null else Vector2i.ZERO


func _load_sort_key() -> void:
	var lang_code: String = str(SORT_LANG.get(Assets.lang, "eng"))
	var path := Assets.resolve("common/bin/card_sort%s.bin" % lang_code)
	if path == "":
		path = Assets.resolve("common/bin/card_sorteng.bin")
	if path == "":
		path = Assets.resolve("common/bin/card_sortspa.bin")
	if path == "":
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	_sort_key.resize(bytes.size() / 2)
	for i in _sort_key.size():
		_sort_key[i] = bytes.decode_u16(i * 2)


# --- lista (0x45e3a0, 0x45ddb0) --------------------------------------------------------------

## Muestra todas las cartas unificadas (1400: 771 originales + 629 adicionales).
func _mask(_all: bool) -> int:
	return CardDB.ALL_PACK_BITS


func _rebuild() -> void:
	var mask := _mask(_all)
	# Snapshot the previous result BEFORE _cards is cleared: the prefix shortcut below narrows from it.
	var prev_cards: Array = _cards.duplicate()
	_cards.clear()
	_owned_count = 0
	_total_all = 0
	var packed := PackedInt64Array()
	var raw: Array[Dictionary] = []
	# Prefix shortcut (same shape as deck_editor.gd's _apply_view): when the new query only extends the
	# previous one and the filters are unchanged, a card that was not in the previous result cannot match,
	# so matches_filters and the sort rank are skipped for it. The counters above still run over the whole
	# pool because they are query-independent. Measured 13 Dec.
	var fkey := "%s|%s|%s|%s|%s|%s" % [_filter_value("attr"), _filter_value("type"), _filter_value("sub"), _filter_value("race"), str(_all), str(_related_on)]
	var narrowed := _search_query != "" and _narrow_query != "" and fkey == _narrow_filter_key and _search_query.begins_with(_narrow_query)
	var allow := {}
	if narrowed:
		for prev: Dictionary in prev_cards:
			allow[int(prev.get("internal_id", 0))] = true
	# El pool vive en CardDB.cards y un parche que reescribe card_db.gd lo deja vacio: la
	# recarga esta en CardDB.ensure_loaded(), pero aqui se lee el CAMPO, asi que se pide antes.
	if CardDB.cards.is_empty():
		CardDB.ensure_loaded()
	for card: Dictionary in CardDB.cards:
		var idx := int(card.get("index", 0))
		if not CardDB.is_holdable(card, game, SaveData.data.get("native_system", {})):
			continue
		if idx >= 1 and card.get("image") != null and (int(card.get("pack", 0)) & mask) != 0:
			_total_all += 1
			if _owned(card):
				_owned_count += 1
			if narrowed and not allow.has(int(card.get("internal_id", 0))):
				continue
			if not CardDB.matches_filters(card, _search_query, _filter_value("attr"), _filter_value("type"), "all", _filter_value("race")):
				continue
			if _related_on and not _related_ids.has(int(card.get("internal_id", 0))):
				continue
			var pos := raw.size()
			raw.append(card)
			var k: int = CardDB.name_sort_rank(card)
			packed.append((k << 20) | pos)
	packed.sort()
	_cards.resize(packed.size())
	for i in packed.size():
		_cards[i] = raw[int(packed[i] & 0xFFFFF)]
	_pages = maxi(1, (_cards.size() + PER_PAGE - 1) / PER_PAGE)
	_narrow_query = _search_query
	_narrow_filter_key = fkey


func _key_of(card: Dictionary) -> int:
	return CardDB.name_sort_rank(card)


func _owns_outside_only() -> bool:
	var only := _mask(false)
	var all := _mask(true)
	if only == all:
		return false
	# El pool vive en CardDB.cards y un parche que reescribe card_db.gd lo deja vacio: la
	# recarga esta en CardDB.ensure_loaded(), pero aqui se lee el CAMPO, asi que se pide antes.
	if CardDB.cards.is_empty():
		CardDB.ensure_loaded()
	for card: Dictionary in CardDB.cards:
		var i := int(card.get("index", 0))
		if i >= 1 and _owned(card):
			var pack := int(card.get("pack", 0))
			if (pack & all) != 0 and (pack & only) == 0:
				return true
	return false


func _owned(card: Dictionary) -> bool:
	return SaveData.card_count(int(card.get("internal_id", 0))) > 0


## 0x45de20
func _set_page(page: int, forward: bool) -> void:
	_prev_page = _page
	_page = page
	_flip = 0x100 if forward else -0x100


## Carta que se ve en la posicion `i` de la lista: el reverso (0) si no se tiene.
func _shown_at(i: int) -> int:
	if i < 0 or i >= _cards.size():
		return -1
	return int(_cards[i]["index"]) if _owned(_cards[i]) else 0


# --- tick (0x45f840) -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_cursor.advance(delta)
	_clock = minf(_clock + NativeClock.ticks(delta), 4.0)
	while _clock >= 1.0:
		_clock -= 1.0
		_tick(delta)
		_released = false
		_keys.clear()
		if not is_inside_tree():
			return
	_blend.fraction = _clock
	queue_redraw()
	for layer in _layers:
		layer.queue_redraw()


func _tick(delta: float) -> void:
	# El panel revela por reloj: el tope de ticks por fotograma no puede estirar el texto.
	_text.visible_characters = -1 if Assets.lang == "a" else _detail_reveal.advance(delta)
	_update_detail_scroll_range()
	_glide_step()
	_blend.tick()
	_ops.clear()
	_ar_title_rect = Rect2()
	if not _started:
		if _search_box != null:
			_search_box.visible = false
		if game == "kaiba":
			_frame_kaiba_open()
			_kaiba_open += 8
			if _kaiba_open >= 192:
				_kaiba_open = 256
				_started = true
				if _search_box != null:
					_search_box.visible = true
				_warp(0x33)
			return
		# 0x45f510: primer tick, el puntero va a la flecha derecha y se dibuja sin entrada.
		_started = true
		if _search_box != null:
			_search_box.visible = true
		_warp(0x33)
		_update_detail()
		_frame()
		return
	_hover_step()
	_keys_step()
	_update_detail()
	var leave := false
	if _key(6) or _released:
		leave = _click()
		_update_detail()
	_frame()
	if leave or _key(preload("res://core/duel_input.gd").cancel_slot(game)):
		_leave()


func _glide_step() -> void:
	var at := PointerGlide.step(self, _mouse)
	if at != _mouse:
		_mouse = at
		_cursor.update(at, false, -1, _left_down)


func _key(code: int) -> bool:
	return _keys.has(code)


## 0x45e510
func _hover_step() -> void:
	var p := Vector2i(PointerGlide.hover(_mouse))
	if p == _last:
		_rest += 1
		if _rest == 4 and not _mouse_is_touch and _hover >= 0 and _hover < PER_PAGE:
			var shown := _shown_at(_page * PER_PAGE + _hover)
			if shown >= 0:
				_detail_card = shown
	else:
		_rest = 0
	_last = p
	_hover = _hit(p)


func _hit(p: Vector2i) -> int:
	if _has_other:
		if _inside(p, 13): return -3
		if _inside(p, 16): return -2
	if _inside(p, 1): return -1
	if _inside(p, 5): return 0x32
	if _inside(p, 7): return 0x33
	var d := p - _origin
	if d.x >= 0 and d.y >= 0:
		var col := d.x / PITCH.x
		var row := d.y / PITCH.y
		if col < COLS and row < ROWS and d.x % PITCH.x < MINI.x and d.y % PITCH.y < MINI.y:
			return col + row * COLS
	return -9


## 0x45e4a0
func _inside(p: Vector2i, i: int) -> bool:
	if i < 0 or i >= _tex.size():
		return false
	return Rect2i(_num(_scene, i), _size(i)).has_point(p)


## 0x45e890
func _keys_step() -> void:
	if game == "joey":
		_keys_step_joey()
		return
	var h := _hover
	if h == -3:
		if _key(4): _warp(-1)
		if _key(2): _warp(-2)
	elif h == -2:
		if _key(4): _warp(-1)
		if _key(1): _warp(-3)
		if _key(2): _warp(8)
	elif h < 0:
		if _key(3): _warp(-3)
		if _key(4): _warp(-1)
		if _key(1): _warp(-1)
		if _key(2): _warp(9)
	elif h < PER_PAGE:
		_keys_step_cards(h)
	else:
		if _key(3): _warp(0x32)
		if _key(4): _warp(0x33)
		if _key(1): _warp(0x31 if _hover != 0x32 else 0x28)
		if _key(2): _warp(-1)


## Joey 47e280: los filtros estan abajo ("todas" a la izquierda, "solo" a la derecha).
func _keys_step_joey() -> void:
	var h := _hover
	if h == -3:
		if _key(3): _warp(0x33)
		if _key(1): _warp(49)
	elif h == -2:
		if _key(4): _warp(0x32)
		if _key(1): _warp(40)
	elif h < 0:
		if _key(4): _warp(-1)
		if _key(1): _warp(-1)
		if _key(2): _warp(9)
	elif h < PER_PAGE:
		_keys_step_cards(h)
	elif h == 0x33:
		if _key(3): _warp(0x32)
		if _key(4): _warp(-3)
		if _key(1): _warp(0x31)
	else:
		if _key(3): _warp(-2)
		if _key(4): _warp(0x33)
		if _key(1): _warp(0x28)


func _keys_step_cards(h: int) -> void:
	if _key(3): h -= 1
	if _key(4): h += 1
	if _key(1): h -= 10
	if _key(2): h += 10
	if h < 0:
		h = -1
	elif h > PER_PAGE - 1:
		h = int(h % 10 > 4) + 0x32
	if h != _hover:
		_warp(h)


## 0x45e7c0 -> 0x45e750 / 0x4600f0: centro del boton o de la carta.
func _warp(target: int) -> void:
	var item := -1
	if _has_other and target == -3:
		item = 13
	elif _has_other and target == -2:
		item = 16
	elif target < 0:
		item = 1
	elif target < PER_PAGE:
		var at := _origin + Vector2i(target % 10, target / 10) * PITCH + MINI / 2
		PointerGlide.request(_mouse, Vector2(at))
		return
	elif target == 0x32:
		item = 5
	elif target == 0x33:
		item = 7
	if item >= 0:
		PointerGlide.request(_mouse, Vector2(_num(_scene, item) + _size(item) / 2))


## 0x45de60: true = salir.
func _click() -> bool:
	if _flip != 0:
		return false
	if _all:
		if _hover == -3:
			_search_selected_slot = -1
			_set_page(-1, true)
			_decide()
	elif _hover == -2:
		_search_selected_slot = -1
		_set_page(-1, true)
		_decide()
	if _hover == -1:
		_decide()
		return true
	if _hover >= 0 and _hover < PER_PAGE:
		_search_selected_slot = -1
		var i := _page * PER_PAGE + _hover
		if i >= 0 and i < _cards.size() and _owned(_cards[i]):
			_detail_card = int(_cards[i].get("index", 0))
			SaveData.mark_seen(int(_cards[i].get("internal_id", 0)))
	elif _hover == 0x32:
		_search_selected_slot = -1
		if _page >= 1:
			_set_page(_page - 1, false)
			_decide()
	elif _hover == 0x33:
		_search_selected_slot = -1
		if _page < _pages - 1:
			_set_page(_page + 1, true)
			_decide()
	return false


func _decide() -> void:
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)   # 0x10000001


var _leaving := false

## 0x45f780 guarda. La vuelta al título usa el barrido 532390(0x13, 0x10, 0, 0x100).
func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	set_process(false)
	SaveData.save()
	Game.open_title(game, "list")


# --- panel de detalle (0x45fa60 sobre 0x412c50) ------------------------------------------------

func _build_detail() -> void:
	var tl := _num(_detail, 1)
	var br := _num(_detail, 2)
	_text_rect = Rect2i(tl.x + 3, tl.y + 1, br.x - 5 - (tl.x + 3), br.y - (tl.y + 1))
	if _text_rect.size.x <= 20 or _text_rect.size.y <= 20:
		_text_rect = Rect2i(14, 390, 168, 150)
	# La mascara superior de Kaiba cubre seis filas del rectangulo nativo.
	# Reservarlas evita que el nombre empiece detras de la cabecera DESCRIPCION.
	_text_top_padding = TEXT_EXTRA[game]
	_text_clip.position = Vector2(_text_rect.position) + Vector2(0, _text_top_padding)
	_text_clip.size = Vector2(_text_rect.size) - Vector2(0, _text_top_padding)
	_text_clip.clip_contents = true
	_text_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text_clip)
	var font := Assets.ui_font()
	var bold := Assets.ui_font(700)
	_text.bbcode_enabled = true
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.scroll_active = false
	_text.fit_content = true
	_text.clip_contents = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.position = Vector2.ZERO
	_text.custom_minimum_size.x = _text_rect.size.x
	_text.size = _text_clip.size
	var is_arabic := Assets.lang == "a"
	_text.add_theme_constant_override("line_separation", 3 if is_arabic else 4)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_override("normal_font", font)
	_text.add_theme_font_override("bold_font", bold)
	_text.add_theme_font_size_override("normal_font_size", 14 if is_arabic else 13)
	_text.add_theme_font_size_override("bold_font_size", 15 if is_arabic else 13)
	_text_clip.add_child(_text)
	_stats.add_theme_font_override("font", font)
	_stats.add_theme_font_size_override("font_size", 12)
	_stats.add_theme_color_override("font_color", Color(DETAIL_COLORS[game]["stats"]))
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats.size = Vector2(_text_rect.size.x, STATS_HEIGHT[game])
	# La tabla trae 13 px (0xd), pero Godot limita el Label a su tamano minimo -23 px a 12- y lo
	# colgaba 10 px por debajo del recuadro, con el recorte del texto 1 px por encima de su borde:
	# la ultima linea visible quedaba partida por la mitad y el ATK/DEF encima de ella. Se reserva
	# el alto REAL y la linea se coloca dentro del recuadro.
	_stats_height = maxi(STATS_HEIGHT[game], int(ceil(_stats.size.y)))
	_stats.position = Vector2(_text_rect.position.x, _text_rect.end.y - _stats_height)
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stats)
	# Kaiba 45fee0: mascaras de arriba y abajo (list_detail 5 y 6) encima del texto.
	if game == "kaiba":
		for i in [5, 6]:
			var mask := Sprite2D.new()
			mask.texture = Assets.texture(_dir + _detail.resource(i))
			mask.centered = false
			mask.position = Vector2(_num(_detail, i))
			add_child(mask)
	_scroll = NativeScrollBar.new(game, "list/detail_scroll")
	_scroll.position = Vector2(_num(_detail, 4))
	_scroll.step = SCROLL_STEP
	_scroll.scrolled.connect(func(value: int): _text.position.y = -value)
	add_child(_scroll)


## El buscador (z_index 110) flota sobre el titulo. La placa tapa el arte entero, tambien el tramo que el
## buscador tapa; el rotulo se centra solo en el tramo que el buscador deja libre, medido sobre la placa que
## de verdad se dibuja y no sobre el ancho del arte ingles.
func _ar_title_span(title: Rect2) -> Rect2:
	var left: float = title.position.x
	var right: float = title.end.x
	if _search_btn != null and _search_btn.visible:
		var pill_left: float = _search_btn.position.x
		var pill_right: float = pill_left + _search_btn.size.x
		if _related_btn != null and _related_btn.visible:
			pill_right = maxf(pill_right, _related_btn.position.x + _related_btn.size.x)
		# El buscador flota sobre el titulo: el rotulo va en el trozo mas ancho que deja libre, a la
		# izquierda (yugi, joey) o a la derecha (kaiba, donde el buscador cae sobre el principio).
		if pill_left - left >= right - pill_right:
			right = minf(right, pill_left - 4.0)
		else:
			left = maxf(left, pill_right + 4.0)
	return Rect2(Vector2(left, title.position.y), Vector2(maxf(24.0, right - left), title.size.y))


func _build_search_bar() -> void:
	var r_pos := _num(_scene, 7)
	var r_size := _size(7)
	var l_pos := _num(_scene, 5)
	var h := 28.0
	var x := maxf(602.0, float(r_pos.x + r_size.x + 8))
	var w := 792.0 - x
	if w < 145.0:
		x = 228.0
		w = maxf(150.0, float(l_pos.x) - 236.0)
	var y := clampf(float(r_pos.y) + (float(r_size.y) - h) * 0.5, 536.0, 566.0)
	var is_arabic := Assets.lang == "a"
	var font := Assets.ui_font()
	var normal_box := StyleBoxFlat.new()
	normal_box.bg_color = Color(0.08, 0.10, 0.16, 0.92)
	normal_box.border_color = Color(0.84, 0.68, 0.34, 0.92)
	normal_box.set_border_width_all(1)
	normal_box.set_corner_radius_all(6)
	normal_box.content_margin_left = 8
	normal_box.content_margin_right = 8
	normal_box.content_margin_top = 2
	normal_box.content_margin_bottom = 2
	var focus_box: StyleBoxFlat = normal_box.duplicate() as StyleBoxFlat
	focus_box.border_color = Color(1.0, 0.86, 0.44, 1.0)
	focus_box.set_border_width_all(2)
	_search_box = HBoxContainer.new()
	_search_box.position = Vector2(x, y)
	_search_box.size = Vector2(w, h)
	_search_box.z_index = 50
	_search_box.add_theme_constant_override("separation", 4)
	# Hide persistent box so it never overlaps native UI; clicking/tapping empty space opens _search_popup
	_search_box.visible = false
	_search_edit = LineEdit.new()
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_search_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_arabic else HORIZONTAL_ALIGNMENT_LEFT
	_search_edit.text_direction = Control.TEXT_DIRECTION_RTL if is_arabic else Control.TEXT_DIRECTION_AUTO
	_search_edit.clear_button_enabled = false
	_search_edit.add_theme_font_override("font", font)
	_search_edit.add_theme_font_size_override("font_size", 13)
	_search_edit.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90, 1.0))
	_search_edit.add_theme_color_override("font_placeholder_color", Color(0.75, 0.72, 0.64, 0.85))
	_search_edit.add_theme_color_override("caret_color", Color(1.0, 0.88, 0.45, 1.0))
	_search_edit.add_theme_stylebox_override("normal", normal_box)
	_search_edit.add_theme_stylebox_override("focus", focus_box)
	_search_edit.text_changed.connect(_on_search_changed)
	_search_edit.text_submitted.connect(_on_search_submitted)
	var ok_box := StyleBoxFlat.new()
	ok_box.bg_color = Color(0.14, 0.34, 0.22, 0.95)
	ok_box.border_color = Color(0.88, 0.72, 0.36, 0.95)
	ok_box.set_border_width_all(1)
	ok_box.set_corner_radius_all(6)
	var btn_box := StyleBoxFlat.new()
	btn_box.bg_color = Color(0.32, 0.14, 0.14, 0.92)
	btn_box.border_color = Color(0.84, 0.68, 0.34, 0.92)
	btn_box.set_border_width_all(1)
	btn_box.set_corner_radius_all(6)
	_search_ok = Button.new()
	_search_ok.text = "موافق" if is_arabic else "OK"
	_search_ok.custom_minimum_size = Vector2(42 if is_arabic else 32, h)
	_search_ok.focus_mode = Control.FOCUS_NONE
	_search_ok.add_theme_font_override("font", Assets.ui_font(700))
	_search_ok.add_theme_font_size_override("font_size", 12)
	_search_ok.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 1.0))
	_search_ok.add_theme_stylebox_override("normal", ok_box)
	_search_ok.add_theme_stylebox_override("hover", ok_box)
	_search_ok.add_theme_stylebox_override("pressed", ok_box)
	_search_ok.pressed.connect(func() -> void: _confirm_search(_search_edit.text))
	_search_clear = Button.new()
	_search_clear.text = "×"
	_search_clear.custom_minimum_size = Vector2(24, h)
	_search_clear.focus_mode = Control.FOCUS_NONE
	_search_clear.visible = false
	_search_clear.add_theme_font_override("font", Assets.ui_font(700))
	_search_clear.add_theme_font_size_override("font_size", 15)
	_search_clear.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72, 1.0))
	_search_clear.add_theme_stylebox_override("normal", btn_box)
	_search_clear.add_theme_stylebox_override("hover", btn_box)
	_search_clear.add_theme_stylebox_override("pressed", btn_box)
	_search_clear.pressed.connect(_clear_search)
	if is_arabic:
		_search_box.add_child(_search_clear)
		_search_box.add_child(_search_ok)
		_search_box.add_child(_search_edit)
	else:
		_search_box.add_child(_search_edit)
		_search_box.add_child(_search_ok)
		_search_box.add_child(_search_clear)
	add_child(_search_box)
	# The placeholder is set after the field is in the tree: set at creation it costs ~70 ms of Arabic
	# shaping on this field, set here it costs 0.09 ms. Measured 13 Dec on the card list (rig-notes).
	_search_edit.placeholder_text = "ابحث عن بطاقة..." if is_arabic else ("Buscar carta..." if Assets.lang == "s" else "Search card...")

	var popup_box := StyleBoxFlat.new()
	popup_box.bg_color = Color(0.06, 0.08, 0.14, 0.96)
	popup_box.border_color = Color(0.92, 0.74, 0.34, 0.98)
	popup_box.set_border_width_all(2)
	popup_box.set_corner_radius_all(10)
	popup_box.content_margin_left = 12
	popup_box.content_margin_right = 12
	popup_box.content_margin_top = 10
	popup_box.content_margin_bottom = 10

	var trigger_box := StyleBoxFlat.new()
	trigger_box.bg_color = Color(0.08, 0.12, 0.22, 0.94)
	trigger_box.border_color = Color(0.90, 0.74, 0.34, 0.96)
	trigger_box.set_border_width_all(1)
	trigger_box.set_corner_radius_all(7)
	trigger_box.content_margin_left = 8
	trigger_box.content_margin_right = 8
	trigger_box.content_margin_top = 2
	trigger_box.content_margin_bottom = 2
	var trigger_hover: StyleBoxFlat = trigger_box.duplicate() as StyleBoxFlat
	trigger_hover.bg_color = Color(0.14, 0.21, 0.35, 0.98)
	trigger_hover.border_color = Color(1.0, 0.88, 0.48, 1.0)
	_search_btn = Button.new()
	_search_btn.position = Vector2(226, 8)
	_search_btn.size = Vector2(126, 28)
	_search_btn.z_index = 110
	_search_btn.focus_mode = Control.FOCUS_NONE
	_search_btn.icon = CardDB.make_magnifying_glass_icon(16, Color(1.0, 0.90, 0.50, 1.0))
	_search_btn.expand_icon = false
	_search_btn.add_theme_font_override("font", Assets.ui_font(700))
	_search_btn.add_theme_font_size_override("font_size", 13)
	_search_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80, 1.0))
	_search_btn.add_theme_stylebox_override("normal", trigger_box)
	_search_btn.add_theme_stylebox_override("hover", trigger_hover)
	_search_btn.add_theme_stylebox_override("pressed", trigger_hover)
	_search_btn.pressed.connect(_toggle_search_popup)
	add_child(_search_btn)

	# The related-cards pill sits right of the search pill: it acts on the card shown in the detail
	# panel and turns the grid into "everything that depends on this card" (Master Duel's related
	# cards). Pressing it again puts the full list back.
	_related_btn = Button.new()
	_related_btn.position = Vector2(358, 8)
	_related_btn.size = Vector2(112, 28)
	_related_btn.z_index = 110
	_related_btn.focus_mode = Control.FOCUS_NONE
	_related_btn.clip_text = true
	_related_btn.add_theme_font_override("font", Assets.ui_font(700))
	_related_btn.add_theme_font_size_override("font_size", 13)
	_related_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80, 1.0))
	_related_btn.add_theme_stylebox_override("normal", trigger_box)
	_related_btn.add_theme_stylebox_override("hover", trigger_hover)
	_related_btn.add_theme_stylebox_override("pressed", trigger_hover)
	_related_btn.pressed.connect(_toggle_related_view)
	_related_btn.visible = false
	add_child(_related_btn)

	_search_popup = PanelContainer.new()
	_search_popup.position = Vector2(226, 40)
	_search_popup.custom_minimum_size = Vector2(436, 170)
	_search_popup.size = Vector2(436, 170)
	_search_popup.z_index = 120
	_search_popup.visible = false
	_search_popup.add_theme_stylebox_override("panel", popup_box)
	var popup_col := VBoxContainer.new()
	popup_col.add_theme_constant_override("separation", 8)
	_search_popup.add_child(popup_col)
	var popup_title := Label.new()
	popup_title.text = "بحث وفلترة البطاقات" if is_arabic else ("Buscar y filtrar cartas" if Assets.lang == "s" else "Search & Filter Cards")
	popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_title.add_theme_font_override("font", Assets.ui_font(700))
	popup_title.add_theme_font_size_override("font_size", 14)
	popup_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	popup_col.add_child(popup_title)
	var popup_row := HBoxContainer.new()
	popup_row.add_theme_constant_override("separation", 6)
	popup_col.add_child(popup_row)
	_popup_edit = LineEdit.new()
	_popup_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_popup_edit.custom_minimum_size = Vector2(180, 34)
	_popup_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_arabic else HORIZONTAL_ALIGNMENT_LEFT
	_popup_edit.text_direction = Control.TEXT_DIRECTION_RTL if is_arabic else Control.TEXT_DIRECTION_AUTO
	_popup_edit.clear_button_enabled = false
	_popup_edit.add_theme_font_override("font", font)
	_popup_edit.add_theme_font_size_override("font_size", 14)
	_popup_edit.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90, 1.0))
	_popup_edit.add_theme_color_override("font_placeholder_color", Color(0.75, 0.72, 0.64, 0.85))
	_popup_edit.add_theme_color_override("caret_color", Color(1.0, 0.88, 0.45, 1.0))
	_popup_edit.add_theme_stylebox_override("normal", normal_box)
	_popup_edit.add_theme_stylebox_override("focus", focus_box)
	_popup_edit.text_changed.connect(_on_popup_search_changed)
	_popup_edit.text_submitted.connect(_on_search_submitted)
	_popup_clear = Button.new()
	_popup_clear.text = "×"
	_popup_clear.custom_minimum_size = Vector2(32, 34)
	_popup_clear.focus_mode = Control.FOCUS_NONE
	_popup_clear.visible = false
	_popup_clear.add_theme_font_override("font", Assets.ui_font(700))
	_popup_clear.add_theme_font_size_override("font_size", 16)
	_popup_clear.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72, 1.0))
	_popup_clear.add_theme_stylebox_override("normal", btn_box)
	_popup_clear.add_theme_stylebox_override("hover", btn_box)
	_popup_clear.add_theme_stylebox_override("pressed", btn_box)
	_popup_clear.pressed.connect(func() -> void: _clear_search(true))
	_popup_ok = Button.new()
	_popup_ok.text = "موافق" if is_arabic else "OK"
	_popup_ok.custom_minimum_size = Vector2(60, 34)
	_popup_ok.focus_mode = Control.FOCUS_NONE
	_popup_ok.add_theme_font_override("font", Assets.ui_font(700))
	_popup_ok.add_theme_font_size_override("font_size", 13)
	_popup_ok.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 1.0))
	_popup_ok.add_theme_stylebox_override("normal", ok_box)
	_popup_ok.add_theme_stylebox_override("hover", ok_box)
	_popup_ok.add_theme_stylebox_override("pressed", ok_box)
	_popup_ok.pressed.connect(func() -> void: _confirm_search(_popup_edit.text))
	_popup_cancel = Button.new()
	_popup_cancel.text = "إغلاق" if is_arabic else ("Cerrar" if Assets.lang == "s" else "Close")
	_popup_cancel.custom_minimum_size = Vector2(56, 34)
	_popup_cancel.focus_mode = Control.FOCUS_NONE
	_popup_cancel.add_theme_font_override("font", Assets.ui_font(700))
	_popup_cancel.add_theme_font_size_override("font_size", 13)
	_popup_cancel.add_theme_color_override("font_color", Color(1.0, 0.90, 0.84, 1.0))
	_popup_cancel.add_theme_stylebox_override("normal", btn_box)
	_popup_cancel.add_theme_stylebox_override("hover", btn_box)
	_popup_cancel.add_theme_stylebox_override("pressed", btn_box)
	_popup_cancel.pressed.connect(_close_search_popup)
	if is_arabic:
		popup_row.add_child(_popup_cancel)
		popup_row.add_child(_popup_ok)
		popup_row.add_child(_popup_clear)
		popup_row.add_child(_popup_edit)
	else:
		popup_row.add_child(_popup_edit)
		popup_row.add_child(_popup_clear)
		popup_row.add_child(_popup_ok)
		popup_row.add_child(_popup_cancel)

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	popup_col.add_child(filter_row)
	_filter_opt_normal_style = StyleBoxFlat.new()
	_filter_opt_normal_style.bg_color = Color(0.10, 0.13, 0.22, 0.96)
	_filter_opt_normal_style.border_color = Color(0.76, 0.62, 0.32, 0.92)
	_filter_opt_normal_style.set_border_width_all(1)
	_filter_opt_normal_style.set_corner_radius_all(6)
	_filter_opt_normal_style.content_margin_left = 8
	_filter_opt_normal_style.content_margin_right = 8
	_filter_opt_normal_style.content_margin_top = 4
	_filter_opt_normal_style.content_margin_bottom = 4
	_filter_opt_hover_style = _filter_opt_normal_style.duplicate() as StyleBoxFlat
	_filter_opt_hover_style.bg_color = Color(0.16, 0.22, 0.36, 0.98)
	_filter_opt_hover_style.border_color = Color(0.95, 0.80, 0.42, 1.0)
	_filter_opt_active_style = _filter_opt_normal_style.duplicate() as StyleBoxFlat
	_filter_opt_active_style.bg_color = Color(0.18, 0.30, 0.50, 0.98)
	_filter_opt_active_style.border_color = Color(1.0, 0.86, 0.42, 1.0)
	_filter_opt_active_style.set_border_width_all(2)

	_filter_attr_btn = Button.new()
	_filter_attr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_attr_btn.custom_minimum_size = Vector2(146, 32)
	_filter_attr_btn.clip_text = true
	_filter_attr_btn.focus_mode = Control.FOCUS_NONE
	_filter_attr_btn.add_theme_font_override("font", font)
	_filter_attr_btn.add_theme_font_size_override("font_size", 12)
	_filter_attr_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_filter_attr_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_filter_attr_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_filter_attr_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_filter_attr_btn.pressed.connect(func() -> void: _toggle_filter_dropdown("attr"))

	_filter_type_btn = Button.new()
	_filter_type_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_type_btn.custom_minimum_size = Vector2(146, 32)
	_filter_type_btn.clip_text = true
	_filter_type_btn.focus_mode = Control.FOCUS_NONE
	_filter_type_btn.add_theme_font_override("font", font)
	_filter_type_btn.add_theme_font_size_override("font_size", 12)
	_filter_type_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_filter_type_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_filter_type_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_filter_type_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_filter_type_btn.pressed.connect(func() -> void: _toggle_filter_dropdown("type"))

	_filter_race_btn = Button.new()
	_filter_race_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_race_btn.custom_minimum_size = Vector2(146, 32)
	_filter_race_btn.clip_text = true
	_filter_race_btn.focus_mode = Control.FOCUS_NONE
	_filter_race_btn.add_theme_font_override("font", font)
	_filter_race_btn.add_theme_font_size_override("font_size", 12)
	_filter_race_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_filter_race_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_filter_race_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_filter_race_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_filter_race_btn.pressed.connect(func() -> void: _toggle_filter_dropdown("race"))

	_popup_reset = Button.new()
	_popup_reset.text = "إعادة" if is_arabic else ("Reset" if Assets.lang != "s" else "Limpiar")
	_popup_reset.custom_minimum_size = Vector2(68, 32)
	_popup_reset.focus_mode = Control.FOCUS_NONE
	_popup_reset.add_theme_font_override("font", Assets.ui_font(700))
	_popup_reset.add_theme_font_size_override("font_size", 12)
	_popup_reset.add_theme_color_override("font_color", Color(1.0, 0.92, 0.78, 1.0))
	_popup_reset.add_theme_stylebox_override("normal", btn_box)
	_popup_reset.add_theme_stylebox_override("hover", btn_box)
	_popup_reset.add_theme_stylebox_override("pressed", btn_box)
	_popup_reset.pressed.connect(_reset_search_and_filters)
	if is_arabic:
		filter_row.add_child(_popup_reset)
		filter_row.add_child(_filter_type_btn)
		filter_row.add_child(_filter_attr_btn)
	else:
		filter_row.add_child(_filter_attr_btn)
		filter_row.add_child(_filter_type_btn)
		filter_row.add_child(_popup_reset)
	popup_col.add_child(_filter_race_btn)
	add_child(_search_popup)
	# The placeholder is set after the popup is in the tree: set at creation it costs ~70 ms of Arabic
	# shaping on this field too, set here it costs 0.2 ms. Measured 13 Dec on the card list (rig-notes).
	_popup_edit.placeholder_text = "اكتب اسم البطاقة..." if is_arabic else ("Nombre de carta..." if Assets.lang == "s" else "Type card name...")

	var dropdown_box: StyleBoxFlat = popup_box.duplicate() as StyleBoxFlat
	dropdown_box.bg_color = Color(0.05, 0.07, 0.13, 0.98)
	dropdown_box.content_margin_left = 10
	dropdown_box.content_margin_right = 10
	dropdown_box.content_margin_top = 8
	dropdown_box.content_margin_bottom = 10
	_filter_dropdown_panel = PanelContainer.new()
	_filter_dropdown_panel.position = Vector2(226, 174)
	_filter_dropdown_panel.custom_minimum_size = Vector2(436, 0)
	_filter_dropdown_panel.size = Vector2(436, 188)
	_filter_dropdown_panel.z_index = 130
	_filter_dropdown_panel.visible = false
	_filter_dropdown_panel.add_theme_stylebox_override("panel", dropdown_box)
	var dropdown_col := VBoxContainer.new()
	dropdown_col.add_theme_constant_override("separation", 6)
	_filter_dropdown_panel.add_child(dropdown_col)
	_filter_dropdown_title = Label.new()
	_filter_dropdown_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_filter_dropdown_title.add_theme_font_override("font", Assets.ui_font(700))
	_filter_dropdown_title.add_theme_font_size_override("font_size", 13)
	_filter_dropdown_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	dropdown_col.add_child(_filter_dropdown_title)
	_filter_dropdown_grid = GridContainer.new()
	_filter_dropdown_grid.columns = 2
	_filter_dropdown_grid.add_theme_constant_override("h_separation", 6)
	_filter_dropdown_grid.add_theme_constant_override("v_separation", 6)
	dropdown_col.add_child(_filter_dropdown_grid)
	_filter_option_buttons.clear()
	_filter_option_ids.clear()
	for i in 8:
		_create_filter_option_button(font)
	add_child(_filter_dropdown_panel)
	_update_filter_button_labels()
	_update_search_button_label()


func _create_filter_option_button(font: Font) -> Button:
	var idx: int = _filter_option_buttons.size()
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(198, 34)
	btn.clip_text = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88, 1.0))
	btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	btn.pressed.connect(_on_filter_dropdown_item_pressed.bind(idx))
	_filter_dropdown_grid.add_child(btn)
	_filter_option_buttons.append(btn)
	_filter_option_ids.append("all")
	return btn


func _update_search_button_label() -> void:
	if _search_btn == null:
		return
	var is_arabic := Assets.lang == "a"
	var base := "بحث" if is_arabic else ("Buscar" if Assets.lang == "s" else "Search")
	var active := not _search_query.is_empty() or not _filter_attr_multi.is_empty() or not _filter_type_multi.is_empty() or not _filter_race_multi.is_empty() or _filter_attr != "all" or _filter_type != "all" or _filter_race != "all"
	_search_btn.text = ("%s (%d)" % [base, _cards.size()]) if active else base
	_update_related_button()


## The related pill: hidden until there is a card to ask about, and it carries the count while the
## grid is narrowed to that card's related set.
func _update_related_button() -> void:
	if _related_btn == null:
		return
	var is_arabic := Assets.lang == "a"
	var base := "مرتبطة" if is_arabic else ("Relacionadas" if Assets.lang == "s" else "Related")
	_related_btn.text = ("%s (%d)" % [base, _cards.size()]) if _related_on else base
	_related_btn.visible = _started and (_related_on or _detail_card > 0)


## Pressed with no related view open: narrow the grid to the cards that name the card in the detail
## panel. Pressed while it is open: put the whole list back.
func _toggle_related_view() -> void:
	if _related_on:
		_clear_related()
		return
	var card: Dictionary = _by_index.get(_detail_card, {}) if _detail_card > 0 else {}
	if card.is_empty():
		return
	var anchor := int(card.get("internal_id", 0))
	var related: Array[Dictionary] = CardDB.related_cards(card)
	_related_ids.clear()
	for other: Dictionary in related:
		_related_ids[int(other.get("internal_id", 0))] = true
	_related_on = true
	_related_anchor = anchor
	_related_name = CardDB.text(card, "names")
	# A related view is its own answer: the search box and the filters go back to neutral so the count
	# on the pill is the related set and not a leftover query narrowing it.
	_search_query = ""
	_narrow_query = ""
	if _search_edit != null:
		_search_edit.text = ""
	if _popup_edit != null:
		_popup_edit.text = ""
	_filter_attr = "all"
	_filter_type = "all"
	_filter_race = "all"
	_filter_attr_multi.clear()
	_filter_type_multi.clear()
	_filter_race_multi.clear()
	_update_filter_button_labels()
	_apply_search_filters()


func _clear_related() -> void:
	if not _related_on:
		return
	_related_on = false
	_related_anchor = 0
	_related_name = ""
	_related_ids.clear()
	_apply_search_filters()


func _filter_option_label(options: Array[Dictionary], target_id: String) -> String:
	for opt: Dictionary in options:
		if str(opt.get("id", "")) == target_id:
			return str(opt.get("label", ""))
	if not options.is_empty():
		return str(options[0].get("label", ""))
	return ""


func _filter_multi(mode: String) -> Array[String]:
	match mode:
		"attr": return _filter_attr_multi
		"type": return _filter_type_multi
		"race": return _filter_race_multi
	return []


func _filter_value(mode: String) -> Variant:
	var multi := _filter_multi(mode)
	if not multi.is_empty():
		return multi
	match mode:
		"attr": return _filter_attr
		"type": return _filter_type
		"race": return _filter_race
	return "all"


func _filter_button_text(options: Array[Dictionary], base_id: String, multi: Array[String]) -> String:
	if multi.size() > 1:
		return ("%d محدد" % multi.size()) if Assets.lang == "a" else (("%d sel." % multi.size()) if Assets.lang == "s" else ("%d selected" % multi.size()))
	if multi.size() == 1:
		return _filter_option_label(options, multi[0])
	return _filter_option_label(options, base_id)


func _update_filter_button_labels() -> void:
	var is_arabic: bool = Assets.lang == "a"
	var dropdown_open: bool = _has_open_filter_dropdown()
	if _filter_attr_btn != null:
		var attr_open: bool = dropdown_open and _filter_dropdown_mode == "attr"
		var attr_arrow: String = "▴" if attr_open else "▾"
		var attr_label: String = _filter_button_text(CardDB.attribute_filter_options(Assets.lang), _filter_attr, _filter_attr_multi)
		_filter_attr_btn.text = ("%s  %s" % [attr_arrow, attr_label]) if is_arabic else ("%s  %s" % [attr_label, attr_arrow])
		var attr_style: StyleBoxFlat = _filter_opt_active_style if (not _filter_attr_multi.is_empty() or _filter_attr != "all" or attr_open) else _filter_opt_normal_style
		_filter_attr_btn.add_theme_stylebox_override("normal", attr_style)
	if _filter_type_btn != null:
		var type_open: bool = dropdown_open and _filter_dropdown_mode == "type"
		var type_arrow: String = "▴" if type_open else "▾"
		var type_label: String = _filter_button_text(CardDB.type_filter_options(Assets.lang), _filter_type, _filter_type_multi)
		_filter_type_btn.text = ("%s  %s" % [type_arrow, type_label]) if is_arabic else ("%s  %s" % [type_label, type_arrow])
		var type_style: StyleBoxFlat = _filter_opt_active_style if (not _filter_type_multi.is_empty() or _filter_type != "all" or type_open) else _filter_opt_normal_style
		_filter_type_btn.add_theme_stylebox_override("normal", type_style)
	if _filter_race_btn != null:
		var race_open: bool = dropdown_open and _filter_dropdown_mode == "race"
		var race_arrow: String = "▴" if race_open else "▾"
		var race_label: String = _filter_button_text(CardDB.race_filter_options(Assets.lang), _filter_race, _filter_race_multi)
		_filter_race_btn.text = ("%s  %s" % [race_arrow, race_label]) if is_arabic else ("%s  %s" % [race_label, race_arrow])
		var race_style: StyleBoxFlat = _filter_opt_active_style if (not _filter_race_multi.is_empty() or _filter_race != "all" or race_open) else _filter_opt_normal_style
		_filter_race_btn.add_theme_stylebox_override("normal", race_style)


func _has_open_filter_dropdown() -> bool:
	return _filter_dropdown_panel != null and _filter_dropdown_panel.visible


func _open_filter_dropdown(mode: String) -> void:
	if _filter_dropdown_panel == null or _filter_dropdown_grid == null:
		return
	if _popup_edit != null:
		_popup_edit.release_focus()
	DisplayServer.virtual_keyboard_hide()
	_filter_dropdown_mode = mode
	_filter_dropdown_grid.columns = 3 if mode == "race" else 2
	var is_arabic: bool = Assets.lang == "a"
	var options: Array[Dictionary] = CardDB.type_filter_options(Assets.lang)
	var current_id: String = _filter_type
	if mode == "attr":
		options = CardDB.attribute_filter_options(Assets.lang)
		current_id = _filter_attr
	elif mode == "race":
		options = CardDB.race_filter_options(Assets.lang)
		current_id = _filter_race
	var selected_ids := _filter_multi(mode)
	if _filter_dropdown_title != null:
		if mode == "attr":
			_filter_dropdown_title.text = "اختر السمة" if is_arabic else ("Seleccionar atributo" if Assets.lang == "s" else "Select Attribute")
		elif mode == "race":
			_filter_dropdown_title.text = "اختر نوع الوحش" if is_arabic else ("Seleccionar tipo de monstruo" if Assets.lang == "s" else "Select Monster Type")
		else:
			_filter_dropdown_title.text = "اختر النوع" if is_arabic else ("Seleccionar tipo" if Assets.lang == "s" else "Select Card Type")
	var font: Font = Assets.ui_font()
	while _filter_option_buttons.size() < options.size():
		_create_filter_option_button(font)
	for i in _filter_option_buttons.size():
		var btn: Button = _filter_option_buttons[i]
		if i < options.size():
			var opt: Dictionary = options[i]
			var opt_id: String = str(opt.get("id", "all"))
			var opt_label: String = str(opt.get("label", ""))
			_filter_option_ids[i] = opt_id
			btn.text = opt_label
			btn.custom_minimum_size = Vector2(130.0 if mode == "race" else 198.0, 34)
			btn.visible = true
			var selected: bool = (selected_ids.is_empty() and opt_id == current_id) or selected_ids.has(opt_id)
			btn.add_theme_stylebox_override("normal", _filter_opt_active_style if selected else _filter_opt_normal_style)
			btn.add_theme_stylebox_override("hover", _filter_opt_active_style if selected else _filter_opt_hover_style)
			btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62, 1.0) if selected else Color(0.96, 0.94, 0.88, 1.0))
		else:
			btn.visible = false
	if _search_popup != null:
		_filter_dropdown_panel.position = Vector2(_search_popup.position.x, _search_popup.position.y + _search_popup.size.y + 4.0)
	_filter_dropdown_panel.visible = true
	_filter_dropdown_panel.reset_size()
	# El panel crece con la lista y se abre bajo la ventana de busqueda: los 22 tipos de monstruo
	# en tres columnas son 361 px, y en el editor de mazos su borde inferior caia en 653 de un
	# lienzo de 600, asi que la ultima fila - el id 24, «زعيم» - nacia FUERA de la pantalla. Este
	# panel no lleva ScrollContainer, asi que no habia nada que bajar: el jugador veia la lista
	# cortada y el tipo no existia para el. Se sube lo justo para que quepa entero; si aun asi no
	# cupiera, el borde superior se queda dentro y el resto lo corta el lienzo como hasta ahora,
	# asi que una lista que ya cabia no se mueve ni un pixel.
	var canvas := get_viewport().get_visible_rect()
	var panel_end: float = _filter_dropdown_panel.position.y + _filter_dropdown_panel.size.y
	if panel_end > canvas.end.y - 4.0:
		_filter_dropdown_panel.position.y = maxf(canvas.position.y + 4.0, canvas.end.y - 4.0 - _filter_dropdown_panel.size.y)
	_update_filter_button_labels()
	Audio.play_sfx("%s/voice/internal/cursor.wav" % game)


func _close_filter_dropdown() -> void:
	_filter_dropdown_mode = ""
	if _filter_dropdown_panel != null:
		_filter_dropdown_panel.visible = false
	_update_filter_button_labels()


func _toggle_filter_dropdown(mode: String) -> void:
	if _has_open_filter_dropdown() and _filter_dropdown_mode == mode:
		_close_filter_dropdown()
		Audio.play_sfx("%s/voice/internal/cursor.wav" % game)
	else:
		_open_filter_dropdown(mode)


func _on_filter_dropdown_item_pressed(idx: int) -> void:
	if idx < 0 or idx >= _filter_option_ids.size():
		return
	_select_filter_option(_filter_option_ids[idx])


func _selected_filter_ids(mode: String) -> Array[String]:
	return CardDB._filter_values(_filter_value(mode))


func _toggle_filter_selection(mode: String, opt_id: String) -> Array[String]:
	var selected := _filter_multi(mode)
	if opt_id == "all":
		selected.clear()
	else:
		var at := selected.find(opt_id)
		if at >= 0:
			selected.remove_at(at)
		else:
			selected.append(opt_id)
	match mode:
		"attr": _filter_attr = "all" if selected.is_empty() else (selected.back() if opt_id != "all" else "all")
		"type": _filter_type = "all" if selected.is_empty() else (selected.back() if opt_id != "all" else "all")
		"race": _filter_race = "all" if selected.is_empty() else (selected.back() if opt_id != "all" else "all")
	return selected


func _type_allows_race(type_id: String) -> bool:
	return type_id in ["monster", "normal", "effect", "fusion", "ritual", "flip", "fusion_mat", "fusion_mat_generic"]


func _clear_race_filter() -> void:
	_filter_race = "all"
	_filter_race_multi.clear()


func _select_filter_option(opt_id: String) -> void:
	var mode: String = _filter_dropdown_mode
	if mode == "attr":
		_toggle_filter_selection(mode, opt_id)
	elif mode == "type":
		var types := _toggle_filter_selection(mode, opt_id)
		if not types.is_empty():
			var allows_race := false
			for type_id: String in types:
				if _type_allows_race(type_id):
					allows_race = true
					break
			if not allows_race:
				_clear_race_filter()
	elif mode == "race":
		var races := _toggle_filter_selection(mode, opt_id)
		if not races.is_empty():
			var type_ids := _selected_filter_ids("type")
			var allows_race := type_ids.is_empty()
			for type_id: String in type_ids:
				if _type_allows_race(type_id):
					allows_race = true
					break
			if not allows_race:
				_filter_type = "all"
				_filter_type_multi.clear()
	else:
		return
	_open_filter_dropdown(mode)
	_apply_search_filters()
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


func _toggle_search_popup() -> void:
	if _search_popup != null and _search_popup.visible:
		_close_search_popup()
	else:
		_open_search_popup()


func _apply_search_filters() -> void:
	_search_selected_slot = -1
	_rebuild()
	_page = 0
	_prev_page = -1
	_flip = 0
	if not _cards.is_empty():
		var first := _shown_at(0)
		_detail_card = first if first >= 0 else 0
	else:
		_detail_card = 0
	# Las caras de esta pagina y la del panel, decodificadas antes de que se dibujen: con la tecla
	# solo se decodifica lo que no estaba ya en cache (las paginas consecutivas se solapan).
	var page_ids: Array = []
	for slot in PER_PAGE:
		var idx := _shown_at(_page * PER_PAGE + slot)
		if idx > 0 and _by_index.has(idx):
			page_ids.append(int(_by_index[idx].get("internal_id", 0)))
	CardDB.warm_faces(page_ids, _detail_card if _detail_card > 0 else -1)
	_update_detail()
	_update_search_button_label()


func _reset_search_and_filters() -> void:
	_filter_attr = "all"
	_filter_type = "all"
	_filter_race = "all"
	_filter_attr_multi.clear()
	_filter_type_multi.clear()
	_filter_race_multi.clear()
	_related_on = false
	_related_anchor = 0
	_related_name = ""
	_related_ids.clear()
	_close_filter_dropdown()
	_clear_search(true)
	_update_filter_button_labels()
	_update_search_button_label()


func _on_search_changed(new_text: String) -> void:
	_sync_search_text(new_text, false)


func _on_popup_search_changed(new_text: String) -> void:
	_sync_search_text(new_text, true)


func _sync_search_text(new_text: String, from_popup: bool) -> void:
	if _syncing_search:
		return
	_syncing_search = true
	if from_popup and _search_edit != null and _search_edit.text != new_text:
		_search_edit.text = new_text
	elif not from_popup and _popup_edit != null and _popup_edit.text != new_text:
		_popup_edit.text = new_text
	_syncing_search = false
	# A typed query replaces a related view: the two are different answers to different questions.
	if not new_text.is_empty() and _related_on:
		_related_on = false
		_related_anchor = 0
		_related_name = ""
		_related_ids.clear()
	_search_query = CardDB.normalize_search_text(new_text)
	if _search_clear != null:
		_search_clear.visible = not new_text.is_empty()
	if _popup_clear != null:
		_popup_clear.visible = not new_text.is_empty()
	if new_text.is_empty():
		_search_selected_slot = -1
	_apply_search_filters()


func _on_search_submitted(text: String) -> void:
	_confirm_search(text)


func _confirm_search(raw_text: String) -> void:
	_sync_search_text(raw_text, _search_popup != null and _search_popup.visible)
	_close_search_popup()
	if not _cards.is_empty():
		var target_i := 0
		for i in _cards.size():
			if _owned(_cards[i]):
				target_i = i
				break
		_page = target_i / PER_PAGE
		_prev_page = _page
		_flip = 0
		_search_selected_slot = target_i % PER_PAGE
		var shown := _shown_at(target_i)
		_detail_card = shown if shown >= 0 else 0
		_update_detail()
		_decide()
	else:
		_search_selected_slot = -1
	_update_search_button_label()


func _open_search_popup() -> void:
	if not _started or _search_popup == null:
		return
	_close_filter_dropdown()
	_syncing_search = true
	if _popup_edit != null and _search_edit != null:
		_popup_edit.text = _search_edit.text
	_syncing_search = false
	if _popup_clear != null and _popup_edit != null:
		_popup_clear.visible = not _popup_edit.text.is_empty()
	_search_popup.visible = true
	if _popup_edit != null:
		_popup_edit.grab_focus()
		_popup_edit.caret_column = _popup_edit.text.length()
		DisplayServer.virtual_keyboard_show(_popup_edit.text)
	Audio.play_sfx("%s/voice/internal/cursor.wav" % game)


func _close_search_popup() -> void:
	_close_filter_dropdown()
	if _search_popup != null:
		_search_popup.visible = false
	if _popup_edit != null:
		_popup_edit.release_focus()
	if _search_edit != null:
		_search_edit.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _clear_search(keep_popup := false) -> void:
	_search_selected_slot = -1
	if _search_edit != null:
		_search_edit.text = ""
	if _popup_edit != null:
		_popup_edit.text = ""
	_on_search_changed("")
	if keep_popup and _search_popup != null and _search_popup.visible and _popup_edit != null:
		_popup_edit.grab_focus()
		_popup_edit.caret_column = 0
		DisplayServer.virtual_keyboard_show("")
		return
	if _search_edit != null:
		_search_edit.release_focus()
	if _popup_edit != null:
		_popup_edit.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _popup_control_rect(ctrl: Control) -> Rect2:
	var pos := Vector2.ZERO
	var cur: Node = ctrl
	while cur != null and cur != self:
		if cur is Control:
			pos += (cur as Control).position
		cur = cur.get_parent()
	return Rect2(pos, ctrl.size)


func handle_mobile_search_touch(event: InputEventScreenTouch, scene_pos: Vector2) -> bool:
	if _search_btn != null and _search_btn.visible:
		if _search_btn.get_rect().grow(6.0).has_point(scene_pos):
			if event.pressed:
				_toggle_search_popup()
			return true
	if _search_popup != null and _search_popup.visible:
		if _has_open_filter_dropdown():
			for i in _filter_option_buttons.size():
				var opt_btn: Button = _filter_option_buttons[i]
				if opt_btn != null and opt_btn.visible and _popup_control_rect(opt_btn).grow(4.0).has_point(scene_pos):
					if event.pressed:
						_on_filter_dropdown_item_pressed(i)
					return true
			if _filter_dropdown_panel.get_rect().grow(6.0).has_point(scene_pos):
				return true
		if _filter_attr_btn != null and _popup_control_rect(_filter_attr_btn).grow(4.0).has_point(scene_pos):
			if event.pressed:
				_toggle_filter_dropdown("attr")
			return true
		if _filter_type_btn != null and _popup_control_rect(_filter_type_btn).grow(4.0).has_point(scene_pos):
			if event.pressed:
				_toggle_filter_dropdown("type")
			return true
		if _filter_race_btn != null and _popup_control_rect(_filter_race_btn).grow(4.0).has_point(scene_pos):
			if event.pressed:
				_toggle_filter_dropdown("race")
			return true
		if _has_open_filter_dropdown() and not _search_popup.get_rect().grow(6.0).has_point(scene_pos):
			if event.pressed:
				_close_filter_dropdown()
			return true
		if _popup_reset != null and _popup_control_rect(_popup_reset).grow(6.0).has_point(scene_pos):
			if event.pressed:
				_reset_search_and_filters()
			return true
		if _popup_ok != null:
			var pop_ok_rect: Rect2 = _popup_control_rect(_popup_ok).grow(6.0)
			if pop_ok_rect.has_point(scene_pos):
				if event.pressed:
					_confirm_search(_popup_edit.text if _popup_edit != null else "")
				return true
		if _popup_cancel != null:
			var pop_cancel_rect: Rect2 = _popup_control_rect(_popup_cancel).grow(6.0)
			if pop_cancel_rect.has_point(scene_pos):
				if event.pressed:
					_close_search_popup()
				return true
		if _popup_clear != null and _popup_clear.visible:
			var pop_clear_rect: Rect2 = _popup_control_rect(_popup_clear).grow(6.0)
			if pop_clear_rect.has_point(scene_pos):
				if event.pressed:
					_close_filter_dropdown()
					_clear_search(true)
				return true
		if _search_popup.get_rect().grow(6.0).has_point(scene_pos):
			if event.pressed:
				_close_filter_dropdown()
				if _popup_edit != null:
					_popup_edit.grab_focus()
					_popup_edit.caret_column = _popup_edit.text.length()
					DisplayServer.virtual_keyboard_show(_popup_edit.text)
			return true
		if event.pressed:
			_close_search_popup()
			return true
		return true
	if _search_box == null or not _search_box.visible or _search_edit == null:
		return false
	if _search_ok != null:
		var ok_rect := _popup_control_rect(_search_ok).grow(6.0)
		if ok_rect.has_point(scene_pos):
			if event.pressed:
				_confirm_search(_search_edit.text)
			return true
	if _search_clear != null and _search_clear.visible:
		var clear_rect := _popup_control_rect(_search_clear).grow(6.0)
		if clear_rect.has_point(scene_pos):
			if event.pressed:
				_clear_search()
			return true
	var box_rect := _search_box.get_rect().grow(6.0)
	if box_rect.has_point(scene_pos):
		if event.pressed:
			_search_edit.grab_focus()
			_search_edit.caret_column = _search_edit.text.length()
			DisplayServer.virtual_keyboard_show(_search_edit.text)
		return true
	if event.pressed and _search_edit.has_focus():
		_search_edit.release_focus()
		DisplayServer.virtual_keyboard_hide()
		return true
	return false


static func _is_monster(card: Dictionary) -> bool:
	return str(card.get("category", "")) == "monster"


## 0x45e090/0x4117a0 y 0x412410/0x4118a0: rueda en toda la pantalla y RePag/AvPag desplazan el
## texto; al cambiar de carta se rehace el texto y la barra vuelve arriba.
func _update_detail() -> void:
	if _key(0xf): _scroll.set_value(_scroll.value - SCROLL_STEP)
	elif _key(0x10): _scroll.set_value(_scroll.value + SCROLL_STEP)
	if _detail_card == _shown_card:
		return
	_shown_card = _detail_card
	var card: Dictionary = _by_index.get(_detail_card, {}) if _detail_card > 0 else {}
	var text := ""
	_stats.text = ""
	if not card.is_empty():
		text = "[color=%s][b]%s[/b][/color]\n" % [DETAIL_COLORS[game]["name"], _bb(CardDB.text(card, "names"))]
		if _is_monster(card):
			text += "[color=%s]%s[/color]\n" % [DETAIL_COLORS[game]["type"], _bb(CardDB.type_text(card))]
			_stats.text = "ATK/%4s DEF/%4s" % [CardDB.printed_stat(card, false), CardDB.printed_stat(card, true)]
		elif Assets.lang == "a":
			text += "[color=%s]%s[/color]\n" % [DETAIL_COLORS[game]["type"], _bb(CardDB.type_text(card))]
		text += "[color=%s]%s[/color]" % [DETAIL_COLORS[game]["body"], _bb(CardDB.text(card, "descriptions"))]
	_text.text_direction = Control.TEXT_DIRECTION_RTL if Assets.lang == "a" else Control.TEXT_DIRECTION_AUTO
	_text.text = text
	_detail_reveal.reset(_text.get_parsed_text(), Assets.lang == "j")
	_text.visible_characters = -1 if Assets.lang == "a" else 0
	var clip_h: int = _text_rect.size.y - _text_top_padding
	if _is_monster(card):
		clip_h -= 1 + _stats_height
		# Con el alto real reservado el recorte todavia puede partir una linea por la mitad, y media
		# linea se lee como texto roto, asi que el borde se baja al paso real de las lineas: el alto
		# del contenido entre las lineas que tiene, no get_line_height -en arabe el interlineado de
		# 3 px lo deja en 20.07, y con 21 el borde partia la novena linea 7 px-. El sobrante se
		# recupera desplazando.
		var pitch: float = float(_text.get_content_height()) / maxf(1.0, float(_text.get_line_count()))
		if pitch > 1.0:
			clip_h = int(floor(float(clip_h) / pitch) * pitch)
	_text_clip.size.y = clip_h
	_text.position.y = 0
	_scroll.set_value(0)
	_update_detail_scroll_range()
	_update_related_button()


func _update_detail_scroll_range() -> void:
	if _scroll == null or _text == null:
		return
	var content_h := int(_text.get_content_height())
	var target_h := maxf(_text_clip.size.y, float(content_h) + 16.0)
	if absf(_text.size.x - float(_text_rect.size.x)) > 0.5 or absf(_text.size.y - target_h) > 0.5:
		_text.size = Vector2(_text_rect.size.x, target_h)
	# El margen de la mascara ya esta descontado del area visible, una sola vez.
	_scroll.set_range(maxi(0, content_h + TEXT_EXTRA[game] - _text_top_padding - int(_text_clip.size.y)))


static func _bb(text: String) -> String:
	return text.replace("[", "[lb]")


# --- ordenes de dibujo de un tick -------------------------------------------------------------

func _op(tex: Texture2D, rect: Rect2, src := Rect2(), alpha := 1.0, add := false, key: Variant = null) -> void:
	if tex == null:
		return
	if add:
		_layer = 1
	elif _layer == 1:
		_layer = 2
	_ops.append({"tex": tex, "rect": rect, "src": src, "alpha": alpha, "layer": _layer, "key": key})


func _put(i: int, at: Vector2i) -> void:
	if i < _tex.size() and _tex[i] != null:
		# El arte del titulo (atlas 0) trae la palabra inglesa dibujada dentro de la pagina: no hay
		# variante "a" que lo sustituya. En arabe no se dibuja: debajo esta la misma pagina del fondo
		# (fondo19 va primero), asi que quitar la orden deja la pagina limpia y el rotulo va encima.
		if i == 0 and Assets.lang == "a":
			_ar_title_rect = Rect2(Vector2(at), _tex[0].get_size())
			return
		_op(_tex[i], Rect2(Vector2(at), _tex[i].get_size()))


func _frame() -> void:
	_layer = 0
	_frame_detail()
	_frame_filters()
	_frame_buttons()
	_frame_grid()
	_frame_rate()


## 4613d0/416490: tres vistas aparecen por contornos; no se atiende entrada.
func _frame_kaiba_open() -> void:
	_layer = 0
	# ASM4613dd..461428: fondo19 en0,0 y titulo0 en coordenada de layout.
	_put(19, Vector2i.ZERO)
	_put(0, _num(_scene, 0))
	_frame_filters()
	_put(1 + int(_hover == -1), _num(_scene, 1))
	if _kaiba_open > 64:
		_put(20, _num(_scene, 20))
	if _kaiba_open > 128:
		_put(21, _num(_scene, 21))
	var stage := mini(2, _kaiba_open / 64)
	var sources := [Rect2i(753, 185, 23, 31), Rect2i(752, 237, 26, 32), Rect2i(752, 290, 26, 32)]
	var targets := [Rect2i(0, 376, 239, 224), Rect2i(0, 67, 237, 332), Rect2i(220, 82, 580, 500)]
	if _kaiba_open & 16:
		_put(22 + stage, _num(_scene, 22 + stage))
	var weight := (_kaiba_open & 63) * 4
	for delay in [0, 32, 64]:
		if weight > delay:
			var a: Rect2i = sources[stage]
			var b: Rect2i = targets[stage]
			var t: int = weight - delay
			var from := Vector2i((a.position.x * (256 - t) + b.position.x * t) / 256,
				(a.position.y * (256 - t) + b.position.y * t) / 256)
			var end := Vector2i((a.end.x * (256 - t) + b.end.x * t) / 256,
				(a.end.y * (256 - t) + b.end.y * t) / 256)
			_ops.append({"outline": Rect2(from, end - from), "layer": 0})


## 0x45e110 + composicion de la carta grande (0x45e090 -> 49c770) + 0x4479b0 (linea de ATK/DEF).
func _frame_detail() -> void:
	if _detail == null or _detail.items.is_empty():
		return
	# El fondo del pack se llama `list_bg.bmp`, sin el "?" de idioma que si llevan los demas recursos, y
	# Assets.resolve solo sustituye "?". Por eso la version arabe del fondo no la encuentra el cargador y se
	# prueba aqui: si el pack trae `list_bg_a` se usa, y si no, el fondo de siempre. Solo en arabe, porque
	# el ingles y las demas lenguas siguen leyendo la palabra que trae el arte original.
	var bg_rel: String = _dir + _detail.resource(0)
	if Assets.lang == "a":
		var ar_rel: String = _dir + String(_detail.resource(0)).get_basename() + AR_BG_SUFFIX
		if Assets.resolve(ar_rel) != "":
			bg_rel = ar_rel
	var bg := Assets.texture(bg_rel)
	if bg != null:
		_op(bg, Rect2(Vector2.ZERO, bg.get_size()))
	var big: Texture2D = CardDB.card_texture(int(_by_index[_detail_card].get("internal_id", 0))) \
			if _by_index.has(_detail_card) else Assets.texture("common/card/card_ura.png")
	if big != null:
		_op(big, Rect2(Vector2(_num(_detail, 0)), big.get_size()))
	var card: Dictionary = _by_index.get(_detail_card, {}) if _detail_card > 0 else {}
	if _is_monster(card) and _detail.items.size() > 3:
		var line := Assets.texture(_dir + _detail.resource(3))
		if line != null:
			_op(line, Rect2(Vector2(int(str(_detail.value(3))), _text_rect.end.y - STATS_HEIGHT[game] - 1), line.get_size()))


## 0x45f060
func _frame_filters() -> void:
	if not _has_other:
		return
	var only := 2 if not _all else int(_hover == -3)
	_put(13 + only, _num(_scene, 13 + only))
	var all := 2 if _all else int(_hover == -2)
	_put(16 + all, _num(_scene, 16 + all))


## 0x45f120
func _frame_buttons() -> void:
	if game == "joey":
		_frame_joey_title()
	else:
		_put(0, _num(_scene, 0))
	_put(1 + int(_hover == -1), _num(_scene, 1))
	if _hover == 0x32 and _page > 0:
		_put(5 + int(_left_down), _num(_scene, 5))
	if _hover == 0x33 and _page < _pages - 1:
		_put(7 + int(_left_down), _num(_scene, 7))
	var page := _page if _page >= 0 else _prev_page
	_number_centered(_page_font, page + 1, _num(_scene, 3), PAGE_ADVANCE[game])
	_number_centered(_page_font, _pages, _num(_scene, 4), PAGE_ADVANCE[game])


## 47ed50/ASM47ed6e..ee04: tabla de 32 valores en pila, 8 por forma.
func _frame_joey_title() -> void:
	const PATTERN := [0,0,0,0,0,0,0,0, 2,2,0,1,0,1,0,1,
		1,0,1,0,1,0,1,0, 2,2,2,2,0,2,1,2]
	_joey_title += 1
	if (_joey_title & 255) == 16:
		var shape := UiRandom.draw() & 3
		var pause := UiRandom.draw() & 127
		_joey_title += shape * 256 + pause
	# El rotulo arabe necesita el rect del titulo en todos los ticks: aqui el titulo no pasa por _put(0) en
	# cada frame (va rotando entre las tres texturas del neon), asi que se toma del layout, no del op dibujado.
	if Assets.lang == "a" and _tex.size() > 0 and _tex[0] != null:
		_ar_title_rect = Rect2(Vector2(_num(_scene, 0)), _tex[0].get_size())
	var frame := 0
	if (_joey_title & 255) < 16:
		var value: int = PATTERN[((_joey_title >> 1) & 127) + ((_joey_title >> 8) & 3) * 8]
		if value != 0:
			frame = 18 + value
	_put(frame, _num(_scene, frame))
	if frame == 0 and _tex.size() > 19 and _tex[19] != null:
		var alpha := mini(255, (DuelVisualMath.cos_fx(Game.native_tick * 8 - 128) >> 9) + 128)
		_op(_tex[19], Rect2(Vector2(_num(_scene, 19)), _tex[19].get_size()),
			Rect2(), alpha / 255.0)


## 0x45ec70: cada casilla gira 180 grados con su propio retraso; antes de la mitad muestra la
## pagina anterior (+0x3f0) y despues la nueva. Al acabar el giro hacia la pagina -1 se cambia
## el filtro y se vuelve a la pagina 0.
func _frame_grid() -> void:
	var new_tex: Texture2D = _tex[10] if _tex.size() > 10 else null
	var frames := maxi(1, int(str(_scene.value(10))))
	for row in ROWS:
		for col in COLS:
			var v := 0
			if _flip < 0:
				v = _flip - (row * 0x780 + col * 0x1440) / 0x140
			else:
				v = (-0xb640 - row * 0x780 + col * 0x1440) / 0x140 - _flip
			var u := v + 0x100
			var page := _prev_page
			if u > 0x40:
				u = 0x40
				page = _page
			elif u < 0:
				u = 0
			elif u > 0x1f:
				page = _page
			var slot := row * COLS + col
			var shown := _shown_at(page * PER_PAGE + slot)
			if shown < 0:
				continue
			var tex := _mini(shown)
			var cx := _origin.x + col * PITCH.x + MINI.x / 2
			var cy := _origin.y + row * PITCH.y + MINI.y / 2
			if (u & 0x3f) == 0:
				var tl := Vector2(cx - MINI.x / 2, cy - MINI.y / 2)
				_op(tex, Rect2(tl, Vector2(MINI)), Rect2(), 1.0, false, ["card", slot])
				if _hover == slot or (_page >= 0 and slot == _search_selected_slot):
					# vtable +0xac con 0x40: copia aditiva de la carta y el marco card_waku_s.
					_op(tex, Rect2(tl, Vector2(MINI)), Rect2(), 64.0 / 255.0, true)
					_put(9, Vector2i(tl) - Vector2i(4, 4))
				if shown > 0 and _by_index.has(shown) and not SaveData.is_seen(int(_by_index[shown].get("internal_id", 0))):
					_frame_new(new_tex, frames, row, col)
			else:
				var p := DuelVisualMath.cos_fx((u * 4) & 0x1ff) * MINI.x
				var s := -1 if p < 0 else 0
				var w := ((p >> 16) ^ s) - s
				var lift := (DuelVisualMath.cos_fx((u * 4 - 0x80) & 0x1ff) << 5) >> 16
				_op(tex, Rect2(cx - w / 2, cy - lift - MINI.y / 2, w, MINI.y), Rect2(), 1.0, false,
						["card", slot])
	if _flip != 0:
		_flip -= 8 if _flip > 0 else -8
		if _flip == 0 and _page < 0:
			_all = not _all
			_rebuild()
			_set_page(0, true)


func _mini(index: int) -> Texture2D:
	if index > 0 and _by_index.has(index):
		return CardDB.card_texture(int(_by_index[index].get("internal_id", 0)), true, true)
	return Assets.texture("common/mini/card_ura.png")


## 0x45ea90: ciclo de 64 ticks (entra en 16, se queda 32, sale en 16); fotograma cada 4 ticks.
## Va a la izquierda de la carta: el original resta y suma la mitad del ancho del NEW.
func _frame_new(tex: Texture2D, frames: int, row: int, col: int) -> void:
	if tex == null:
		return
	var tick := Game.native_tick
	var a := (tick * 4) & 0xff
	var alpha := 0x100
	if a < 0x40:
		alpha = DuelVisualMath.cos_fx((a * 2 - 0x80) & 0x1ff) >> 8
	elif a > 0xc0:
		alpha = DuelVisualMath.cos_fx((a * 2 + 0x80) & 0x1ff) >> 8
	var w := tex.get_width()
	var h := tex.get_height() / frames
	var frame := (tick >> 2) % frames
	var at := Vector2(_origin.x + MINI.x / 2 - w / 2 + col * PITCH.x, _origin.y + MINI.y / 2 + row * PITCH.y - h / 2)
	_op(tex, Rect2(at, Vector2(w, h)), Rect2(0, frame * h, w, h), alpha / 256.0, false, ["new", row * COLS + col])


## 0x45f2b0: cada 0x40 ticks alterna "obtenidas/total" y el tanto por mil "xx.x%". Los
## simbolos suben (alto simbolos - alto cifras) / 2.
func _frame_rate() -> void:
	if _tex.size() <= 12 or _tex[11] == null or _tex[12] == null:
		return
	var right := _num(_scene, 11)
	var widths := Layout.groups(_scene.value(12), 2)   # "/", ".", "%"
	if widths.size() < 3:
		return
	var sym: Texture2D = _tex[12]
	var lift := -((sym.get_height() - _tex[11].get_height()) / 2)
	var y := right.y
	var all_total := _total_all if _total_all > 0 else _cards.size()
	var total := maxi(1, all_total)
	if (Game.native_tick & 0x40) != 0:
		var x := _number_right(_rate_font, all_total, right.x, y) - widths[0]
		_op(sym, Rect2(x, y + lift, widths[0], sym.get_height()), Rect2(0, 0, widths[0], sym.get_height()))
		_number_right(_rate_font, _owned_count, x, y)
		return
	var permille := _owned_count * 1000 / total
	var x := right.x - widths[2]
	var pct_from: int = int(widths[0]) + int(widths[1])
	_op(sym, Rect2(x, y + lift, widths[2], sym.get_height()), Rect2(pct_from, 0, widths[2], sym.get_height()))
	x = _number_right(_rate_font, permille % 10, x, y) - widths[1]
	_op(sym, Rect2(x, y + lift, widths[1], sym.get_height()), Rect2(widths[0], 0, widths[1], sym.get_height()))
	_number_right(_rate_font, permille / 10, x, y)


## 0x4604f0: cifras de derecha a izquierda acabando en `right`; devuelve el borde izquierdo.
## `advance` 0 = el ancho del glifo.
func _number_right(font: DigitFont, value: int, right: int, top: int, advance := 0) -> int:
	if font == null or font.digits == null:
		return right
	var n := absi(value)
	var gw := int(font.glyph_width)
	var step := advance if advance > 0 else gw
	var h := font.digits.get_height()
	while true:
		right -= step
		_op(font.digits, Rect2(right, top, gw, h), Rect2((n % 10) * gw, 0, gw, h))
		n /= 10
		if n == 0:
			break
	return right


## 0x460730: centrado con la mitad entera del ancho y del alto.
func _number_centered(font: DigitFont, value: int, center: Vector2i, advance := 0) -> void:
	if font == null or font.digits == null:
		return
	var digits := str(absi(value)).length()
	var w := digits * (advance if advance > 0 else int(font.glyph_width))
	_number_right(font, value, center.x + w / 2, center.y - font.digits.get_height() / 2, advance)


func _draw() -> void:
	_draw_ops(self, 0)
	_draw_ar_plates(self)


## El atlas de esta pantalla es solo ingles: no hay variante "a" de list_name ni de back_*, asi que en arabe
## se dibuja el arte ingles y el jugador lee "CARD LIST" y "Back". Se tapa con una placa del color de la
## propia pagina y se escribe el rotulo arabe encima. Los rects salen del op que el atlas dibuja de verdad,
## no de la coordenada del layout: vale para los tres juegos y para cualquier tamano de ventana.
const AR_LIST_TITLE := "قائمة البطاقات"
const AR_LIST_BACK := "رجوع"
const AR_BG_SUFFIX := "_a.bmp"     # unico sitio donde se nombra la variante arabe del fondo

## Titulo: no se tapa, se quita. El arte ingles no se dibuja en arabe y queda la pagina del fondo, asi que
## el rotulo va sobre arte vivo y su color es por superficie, no uno solo para los tres juegos.
##   fill    color del rotulo, elegido contra el arte que queda debajo (contraste medido, no a ojo)
##   outline filete fino del color opuesto: el fondo del titulo es una textura con luz y sombra, y el rotulo
##           tiene que leerse sobre el tramo mas claro y el mas oscuro del mismo trozo
const AR_TITLE := {
	"yugi": {"size": 26, "fill": Color8(46, 30, 12), "outline": Color8(255, 248, 226)},
	"kaiba": {"size": 24, "fill": Color8(26, 40, 66), "outline": Color8(232, 244, 255)},
	"joey": {"size": 24, "fill": Color8(255, 248, 226), "outline": Color8(28, 14, 6)},
}

## Back: cada juego es un objeto distinto, no una palabra sobre papel (yugi: palabra abajo a la izquierda y
## flecha encima; kaiba: boton con marco azul y su brillo; joey: cartel de crema inclinado sobre ladrillo).
## Medido de cada sprite del pack:
##   rect    bbox de la tinta de la palabra / tamano del sprite
##   rot     angulo del borde superior del cartel; 0 en yugi y kaiba, que van rectos. Metodo: pixel de crema
##           mas alto por columna en el 60% central del sprite y ajuste de recta (si alguien duda del angulo,
##           ese es el metodo para comprobarlo, no el ojo)
##   fill    mediana RGB de un anillo FUERA de los glifos: tinta dilatada 3 px excluida, caja +4 px, alpha>200.
##           Con los glifos dentro la mediana seria 121/185/202 en vez de 232/117/230 y la placa de yugi
##           saldria marron oscuro sobre papel claro. La dilatacion va como fraccion del sprite (0.031 = 3 px
##           en 96), no 3 px fijos, para que mida lo mismo a 720 y a 1080
##   feather lados difuminados; kaiba ninguno, porque su palabra va dentro de un marco con borde limpio y
##           difuminarlo emborrona el marco. La flecha y el marco no se tocan: la placa no los pisa
const AR_BACK := {
	"yugi": {"rect": Rect2(0.073, 0.415, 0.677, 0.585), "rot": 0.0, "fill": Color8(232, 174, 106),
			"feather": [true, true, true, true], "size": 18},
	"kaiba": {"rect": Rect2(0.109, 0.167, 0.782, 0.476), "rot": 0.0, "fill": Color8(117, 170, 215),
			"feather": [false, false, false, false], "size": 14},
	"joey": {"rect": Rect2(0.093, 0.194, 0.851, 0.505), "rot": -12.09, "fill": Color8(230, 215, 196),
			"feather": [true, true, true, true], "size": 18},
}


func _draw_ar_plates(canvas: CanvasItem) -> void:
	if Assets.lang != "a" or _tex.size() < 2:
		return
	var title := Rect2()
	var back := Rect2()
	for op: Dictionary in _ops:
		if int(op["layer"]) != 0 or op["tex"] == null:
			continue
		if op["tex"] == _tex[0] and title == Rect2():
			title = op["rect"]
		elif back == Rect2() and (op["tex"] == _tex[1] or (_tex.size() > 2 and op["tex"] == _tex[2])):
			back = op["rect"]
	if _ar_title_rect != Rect2():
		var spec_t: Dictionary = AR_TITLE.get(game, AR_TITLE["yugi"])
		_ar_label(canvas, _ar_title_span(_ar_title_rect), AR_LIST_TITLE, int(spec_t["size"]),
				spec_t["fill"], spec_t["outline"])
	if back != Rect2():
		var spec: Dictionary = AR_BACK.get(game, AR_BACK["yugi"])
		var frac: Rect2 = spec["rect"]
		var r := Rect2(back.position + Vector2(frac.position.x * back.size.x, frac.position.y * back.size.y),
				Vector2(frac.size.x * back.size.x, frac.size.y * back.size.y))
		_ar_plate(canvas, r, r, AR_LIST_BACK, int(spec["size"]), spec["fill"], spec["feather"], float(spec["rot"]))


func _ar_plate(canvas: CanvasItem, plate: Rect2, text_rect: Rect2, label: String, size: int, fill: Color,
		feather: Array, rot_deg: float) -> void:
	canvas.draw_rect(plate, fill, true)
	_ar_feather(canvas, plate, fill, feather)
	var font := Assets.ui_font(700)
	var center: Vector2 = text_rect.get_center()
	canvas.draw_set_transform(center, deg_to_rad(rot_deg), Vector2.ONE)
	var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var dy: float = (font.get_ascent(size) - font.get_descent(size)) * 0.5
	canvas.draw_string(font, Vector2(-w * 0.5, dy), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill.darkened(0.62))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Rotulo sin placa: el texto va sobre el arte de la pagina, con un filete del color opuesto para que se
## lea tanto en el tramo claro como en el oscuro del mismo fondo.
func _ar_label(canvas: CanvasItem, text_rect: Rect2, label: String, size: int, fill: Color, outline: Color) -> void:
	var font := Assets.ui_font(700)
	var center: Vector2 = text_rect.get_center()
	canvas.draw_set_transform(center, 0.0, Vector2.ONE)
	var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var dy: float = (font.get_ascent(size) - font.get_descent(size)) * 0.5
	var at := Vector2(-w * 0.5, dy)
	canvas.draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, outline)
	canvas.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, fill)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Difuminado hacia fuera, un lado por booleano y en bandas de alfa decreciente: la placa se funde con el
## arte en los lados donde el sprite continua, y en kaiba no se dibuja nada porque ahi manda el marco.
func _ar_feather(canvas: CanvasItem, r: Rect2, fill: Color, sides: Array) -> void:
	var band: float = maxf(1.0, r.size.y * 0.06)
	for i in 5:
		var grow: float = band * float(i + 1) / 5.0
		var c := Color(fill.r, fill.g, fill.b, 0.45 * (1.0 - float(i) / 5.0))
		if bool(sides[0]):
			canvas.draw_rect(Rect2(r.position.x - grow, r.position.y - grow, r.size.x + grow * 2.0, grow), c, true)
		if bool(sides[1]):
			canvas.draw_rect(Rect2(r.position.x - grow, r.end.y, r.size.x + grow * 2.0, grow), c, true)
		if bool(sides[2]):
			canvas.draw_rect(Rect2(r.position.x - grow, r.position.y, grow, r.size.y), c, true)
		if bool(sides[3]):
			canvas.draw_rect(Rect2(r.end.x, r.position.y, grow, r.size.y), c, true)


## Godot no cambia la mezcla por orden de dibujo: lo aditivo va en una capa hija y lo que se
## dibuja despues (marco, NEW, tasa) en otra encima, en el mismo orden que el original.
func _draw_ops(canvas: CanvasItem, layer: int) -> void:
	for op: Dictionary in _ops:
		if op["layer"] != layer:
			continue
		if op.has("outline"):
			var r: Rect2 = op.outline
			canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color.WHITE)
			canvas.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Color.WHITE)
			canvas.draw_rect(Rect2(r.position, Vector2(1, r.size.y)), Color.WHITE)
			canvas.draw_rect(Rect2(r.end.x - 1, r.position.y, 1, r.size.y), Color.WHITE)
			continue
		var rect: Rect2 = op["rect"]
		if op["key"] != null:
			rect = _blend.at(op["key"], rect)
		var color := Color(1, 1, 1, op["alpha"])
		if op["key"] is Array and op["key"][0] == "new":
			color.a = _blend.at([op["key"], "a"], op["alpha"])
		if op["src"] == Rect2():
			canvas.draw_texture_rect(op["tex"], rect, false, color)
		else:
			canvas.draw_texture_rect_region(op["tex"], rect, op["src"], color)


class _Layer extends Node2D:
	var list: Node2D
	var layer := 0

	func _init(owner_list: Node2D, which: int) -> void:
		list = owner_list
		layer = which
		if which == 1:
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = mat

	func _draw() -> void:
		list._draw_ops(self, layer)


# --- entrada ---------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _search_btn != null and _search_btn.visible and event is InputEventMouseButton:
		var trigger_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
		if _search_btn.get_rect().has_point(trigger_pos):
			return
	if _search_popup != null and _search_popup.visible:
		if event is InputEventKey:
			var key_ev: InputEventKey = event as InputEventKey
			if key_ev.pressed and key_ev.keycode == KEY_ESCAPE:
				if _has_open_filter_dropdown():
					_close_filter_dropdown()
				else:
					_close_search_popup()
				get_viewport().set_input_as_handled()
			elif key_ev.pressed and key_ev.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				_confirm_search(_popup_edit.text if _popup_edit != null else "")
				get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton:
			var mb_ev: InputEventMouseButton = event as InputEventMouseButton
			var click_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * mb_ev.position
			if _has_open_filter_dropdown() and _filter_dropdown_panel.get_rect().has_point(click_pos):
				return
			if _search_popup.get_rect().has_point(click_pos):
				return
			if mb_ev.pressed:
				if _has_open_filter_dropdown():
					_close_filter_dropdown()
				else:
					_close_search_popup()
				get_viewport().set_input_as_handled()
			return
	if _search_edit != null and _search_edit.has_focus():
		if event is InputEventKey:
			if event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				_confirm_search(_search_edit.text)
				get_viewport().set_input_as_handled()
			elif event.pressed and event.keycode == KEY_ESCAPE:
				_search_edit.release_focus()
				DisplayServer.virtual_keyboard_hide()
				get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed:
			var click_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
			if _search_box == null or not _search_box.get_rect().has_point(click_pos):
				_search_edit.release_focus()
				DisplayServer.virtual_keyboard_hide()
				get_viewport().set_input_as_handled()
				return
	if _search_box != null and _search_box.visible and event is InputEventMouseButton:
		var local_btn: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
		if _search_box.get_rect().has_point(local_btn):
			return
	if _scroll.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse:
		_mouse = get_global_transform_with_canvas().affine_inverse() * event.position
		_mouse_is_touch = bool(event.get_meta("platform_touch", false))
		_left_down = PlatformInput.mouse_pressed(MOUSE_BUTTON_LEFT)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_left_down = event.pressed
			if event.pressed:
				_cursor.click(_mouse, true)
			else:
				_released = true   # vtable +0x38 de DAT_005af864: el boton se suelta
		_cursor.update(_mouse, false, -1, _left_down)
		if event is InputEventMouseButton and event.pressed:
			# 0x4117a0: la rueda desplaza el texto del detalle este donde este el puntero.
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_scroll.set_value(_scroll.value - SCROLL_STEP)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_scroll.set_value(_scroll.value + SCROLL_STEP)
	elif event is InputEventKey and event.pressed and not event.echo:
		var input: Script = preload("res://core/duel_input.gd")
		var groups: int = input.slots(event, game)
		for code in [1, 2, 3, 4, 6, input.cancel_slot(game)]:
			if groups & (1 << code):
				_keys[code] = true
		# RePag/AvPag son23/24 en Joey (4797e0),15/16 en Yugi; el panel consume
		# las teclas fisicas de4117a0, por lo que conserva sus codigos internos.
		var key: int = event.keycode if event.keycode != 0 else event.physical_keycode
		if key in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_keys[KEYS[key]] = true
	get_viewport().set_input_as_handled()
