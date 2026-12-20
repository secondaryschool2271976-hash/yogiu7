extends Node2D
const NATIVE_SORT := preload("res://core/native_card_sort.gd")
const CARD_LIMITS := preload("res://core/native_card_limits.gd")
const NORMAL_DUEL := preload("res://scenes/duel/normal_duel.gd")
var _name_ranks := {}
var _deck_criteria := {"main": "default", "side": "default", "fusion": "default"}
var _sort_properties := PackedByteArray()
## Construccion de Deck.
##
## Los recursos salen de los scripts de deck_c/ (kabegami, kaban_list, kaban_detail,
## kaban_bar, font, btn_*, kbtn_*, filter*, export, import...), pero casi ninguno lleva
## coordenadas: el motor las tiene en el codigo. Medidas de Yugi (decompilado y capturas de
## la traza partida_20261008_160134):
## - panel izquierdo en x=0; fondo central en217 (Y459c10, Ka45d523, Jo46e7c2);
## - bolsa: 4538a0 la coloca en 0x2ac + DAT_005af83c, con DAT_005af83c = 0 plegada y -100
##   desplegada; el constructor (457ae0/458410) la deja plegada al entrar. La barra de la
##   derecha no se mueve (captura: x = 769 plegada); el boton de ventana alterna;
## - mazo principal, Side y Fusion: geometria de Y44b3e0 (DECK_ZONES); con 40 cartas, 4 filas
##   de 10 desde (262, 23) con paso 39 y 95; Side en y = 413 y Fusion en y = 520;
## - bolsa (44b8c0/455720): miniatura en (687 + DAT_005af83c, 39 + 76 r) anclada arriba a la
##   izquierda; 7 filas visibles. DESVIO DELIBERADO del original: el nativo dibuja la miniatura
##   al 70 % de la casilla (35x50) y muestra 10 filas. El dueno pidio ver las cartas mas grandes
##   porque tiene la vista corta (14 Dec 21:15), y 50x72 es el mayor tamano que cabe en la
##   columna de la bolsa sin mover el marco de mapa de bits ni la columna de cifras; con 72 de
##   alto el paso sube a 76 y solo caben 7 filas. Si alguien "restaura" el 70 %, devuelve el
##   defecto que el dueno reporto;
## - contadores centrados en las casillas de cada fondo (COUNTER_CENTERS), en el orden
##   normal, efecto, magia, trampa, ritual, total, Side y Fusion. Las tapas de color de cada tubo
##   (kbtn_*) filtran la bolsa por ese tipo; la del total (f_all) quita el filtro;
## - bolsa plegada solo ATK/DEF, desplegada nombre, ATK/DEF, atributo, tipo y nivel
##   (posiciones aproximadas, de la miniatura de Kaiba); las cartas sin copias libres se
##   ven translucidas (alfa 0x6e, 44c8a0);
## - cabecera desplegada: etiqueta del filtro (icon_syurui) y orden (icon_sort, abre la
##   ventana w_filter_small con Nombre/Tipo/ATK/Atributo/DEF/Nivel).
## Topes por zona (0x59bc78): escena 8 = 80/15/15, intercambio = 95/30/15. Mazo valido
## para salir: 40-80 y Side hasta 15. Limites y variantes de 53fd30/448e80;
## Joey usa 5be190/4673b0 (docs/duel/LIMITES_EDITOR.md).
##
## Raton y teclado (objeto mazo 0x45a7d0, una vez por tick nativo y solo sin ventanas
## abiertas): no hay clic simple que anada cartas. Pulsar el izquierdo sobre una carta la
## agarra en el mismo tick y se arrastra; soltarla en otra zona la mueve (45a310). Zona por
## la posicion del raton (0x4472b0). Detalle en docs/duel/INTERCAMBIO_BALANCE.md.
##
## Modo intercambio (escena 10 de 0x464220, init 0x459b00 con 0x450390(1) = kaban_swap.txt;
## update 0x459c10): entre los duelos de un torneo, sin bolsa; solo se pasan cartas entre el
## mazo y el Side. Fondo central kabegami (item 0) en x = 0xd9 y kabegami_r (item 0x12) en
## x = 800 - ancho. Al volver: Y448ca0/Ka44a220/Jo4671b0 exige balance0; valido -> el
## mazo pasa a ser el activo (0x448d20) y 0x437f40(2) + escena 7 (janken); si no, aviso 4
## (swapdeckerror) y unable.
## Flechas de intercambio (solo indicador: 459c10 no las pulsa): Y44ee60(800-ancho,280),
## Ka450330(798-ancho,298), Jo476e80(800-ancho,295). Fundido Kaiba16 ticks; Joey
## salida10/entrada15+10. Composición interna cotejada en swap_surface_test.

const CENTER_X := 210.0
const CardMotion := preload("res://core/deck_card_motion.gd")
## Bolsa (4538a0: 0x2ac + DAT_005af83c). La barra de desplazamiento no se mueve.
const KABAN_X := {false: 684.0, true: 584.0}     # bolsa plegada / desplegada
const RIGHT_X := {false: 769.0, true: 769.0}

const CARD_W := 50
const CARD_H := 72
## Colocacion de las zonas del mazo (Y44b3e0, Ka44c940, Jo466290; desplazamientos de zona a 0
## en el constructor Y459ec0): [izquierda, arriba, derecha, abajo, filas, maximo sin apretar].
## Con hasta "maximo" cartas el paso es (ancho/2 + hueco) / 10; si hay mas, Yugi y Kaiba usan
## hueco * filas / cartas y Joey hueco / ((cartas - 1) / filas). Hueco = derecha - izquierda -
## ancho de la carta; se salta de fila cuando el desplazamiento supera el hueco. La bolsa
## (prioridad 2000) tapa las cartas del mazo (prioridad 1..n) al desplegarse.
const DECK_ZONES := {
	"yugi": {"main": [262, 23, 680, 379, 4, 40], "side": [262, 413, 692, 513, 1, 10],
		"fusion": [262, 520, 692, 621, 1, 10]},
	"kaiba": {"main": [262, 23, 676, 379, 4, 40], "side": [262, 413, 688, 513, 1, 10],
		"fusion": [262, 520, 688, 621, 1, 10]},
	"joey": {"main": [262, 23, 670, 379, 4, 40], "side": [262, 412, 670, 512, 1, 10],
		"fusion": [262, 515, 670, 616, 1, 10]},
}
const ZONES := ["main", "side", "fusion"]
const BAG := 3

## 0x4472b0: zonas por la posicion del raton.
const ZONE_LEFT := 217      # 0xd9
const ZONE_BAG_X := 680     # 0x2a8 (+ DAT_005af83c fuera del intercambio)
const ZONE_MAIN_Y := 391    # 0x187
const ZONE_SIDE_Y := 500
## 0x59bc78: topes por zona; fila 0 escena 8, fila 1 intercambio.
const ZONE_CAP := [[80, 15, 15], [95, 30, 15]]

## Centros de las casillas oscuras de kabegami_c (Kaiba: kabegami_c_2), con el fondo
## colocado en (217, 0). Las filas de tipos tienen paso 47, no 46; los tres fondos
## tienen distintas posiciones para el total, Side y Fusion.
const COUNTER_CENTERS := {
	"yugi": [Vector2(238, 87), Vector2(238, 134), Vector2(238, 181),
		Vector2(238, 228), Vector2(238, 275), Vector2(239, 367),
		Vector2(239, 473), Vector2(239, 579)],
	"kaiba": [Vector2(233, 84), Vector2(233, 131), Vector2(233, 178),
		Vector2(233, 225), Vector2(233, 272), Vector2(233, 361),
		Vector2(233, 467), Vector2(233, 571)],
	"joey": [Vector2(235, 88), Vector2(235, 135), Vector2(235, 182),
		Vector2(235, 229), Vector2(235, 276), Vector2(235, 363),
		Vector2(235, 469), Vector2(235, 575)],
}
## Superficies de dos casillas: Y44fdf0, Ka451850, Jo463470.
## Coordenadas acreditadas por glifos bitmap de las capturas retail.
const COUNTER_TOP := {
	"yugi": [248, 80, 357, 463, 569], "kaiba": [244, 78, 355, 461, 565],
	"joey": [244, 78, 353, 459, 565],
}
## Filtros pequenos de la cabecera de la bolsa.
const FILTER_BUTTONS := ["kbtn_all", "kbtn_nor", "kbtn_eff", "kbtn_fus", "kbtn_mag", "kbtn_trp", "kbtn_rit"]
## PE Y59bcd0 / Ka59eda8 / Jo5db6a0; 4538a0 mueve estos7 objetos.
const FILTER_BUTTON_POS := {
	"yugi": [Vector2(623,6), Vector2(652,6), Vector2(678,6), Vector2(705,6), Vector2(652,18), Vector2(678,18), Vector2(705,18)],
	"kaiba": [Vector2(627,6), Vector2(652,6), Vector2(677,6), Vector2(702,6), Vector2(652,18), Vector2(677,18), Vector2(702,18)],
	"joey": [Vector2(628,9), Vector2(653,9), Vector2(678,9), Vector2(703,9), Vector2(653,21), Vector2(678,21), Vector2(703,21)],
}

## 44b8c0/455720: fila r de la bolsa con centro (687 + W/2, 39 + 76 r + H/2) relativo a
## DAT_005af83c; la miniatura ocupa la casilla entera (44c6a0 chocaba al 70 % porque el nativo
## dibujaba al 70 %; ahora el arte y la caja de choque son el mismo rectangulo).
const BAG_X := 687
const BAG_Y := 39
const TRUNK_PITCH := 76
const TRUNK_ROWS := 7
const THUMB := Vector2(50, 72)
const STATS_RIGHT_COLLAPSED := 74.0        # 44ce00: cache en680, x54 + cuatro glifos6.

## Filtros en el orden de la tira icon_syurui_? (TODOS, NORMAL, EFECTO, FUSION, CONJURO,
## TRAMPA, RITUAL) y su grupo de CardDB.
const FILTERS := ["all", "normal", "effect", "fusion", "spell", "trap", "ritual"]
## La estrella de favoritos va sobre la carta grande, 24x24, en la esquina superior izquierda del
## ARTE de la carta, no en la del marco exterior: el dueno lo corrigio con una captura en la que
## marco en rojo el interior de la ilustracion (13 Dec 11:43). La esquina superior izquierda es
## ademas la que el ojo alcanza primero con la interfaz en arabe, y el nombre se lee desde la
## derecha, asi que ahi no tapa texto.
## El desplazamiento esta en pixeles de la CARA de la carta (200x290, la misma medida a la que se
## dibuja: no hay escala), medido sobre la cara arabe del pack: ahi el arte empieza en x=26, y=66.
## En la cara original (escaneo distinto) el arte empieza unos 14 px mas a la derecha, y la
## estrella cae igualmente dentro del arte.
const FAV_STAR_SIZE := 24.0
const FAV_STAR_INSET := Vector2(24, 62)
## La estrella de favoritos es un solo Control para las dos listas de la casa (esta pantalla y el
## selector de mazos): un unico dibujo y un unico gesto.
const FavStarLib = preload("res://core/favorite_star.gd")
## Ordenes; posicion en la tira icon_sort (ABC, hacha, escudo, persona, colores, sol, cartas)
const SORTS := ["default", "name", "type", "atk", "attribute", "def", "level"]
const SORT_ICON := {"name": 0, "atk": 1, "def": 2, "type": 3, "attribute": 4, "level": 5, "default": 6}
## Botones de la ventana de orden (filters_btn_*), posiciones medidas en w_filter_small
const SORT_BUTTONS := [
	["name", "filters_btn_nam", Vector2(71, 13)], ["type", "filters_btn_typ", Vector2(224, 13)],
	["atk", "filters_btn_atk", Vector2(71, 46)], ["attribute", "filters_btn_atr", Vector2(208, 46)],
	["def", "filters_btn_def", Vector2(71, 81)], ["level", "filters_btn_lev", Vector2(224, 81)],
]
## Tablas nativas Y59bd50, Ka59ee28, Jo5db720; orden Nombre,Tipo,ATK,Atributo,DEF,Nivel.
const SORT_POS := {
	"yugi": [Vector2(71,13),Vector2(224,13),Vector2(71,46),Vector2(208,46),Vector2(71,81),Vector2(224,81)],
	"kaiba": [Vector2(34,30),Vector2(212,30),Vector2(34,63),Vector2(212,63),Vector2(34,96),Vector2(212,96)],
	"joey": [Vector2(38,23),Vector2(209,23),Vector2(38,61),Vector2(209,61),Vector2(38,99),Vector2(209,99)],
}

const BIG_CARD_POS := Vector2(7, 89)
const TEXT_BOX := {
	"yugi": Rect2(8, 381, 178, 162), "kaiba": Rect2(8, 384, 179, 157), "joey": Rect2(4, 378, 192, 163),
}
## Colores del texto de detalle: los del motor (etiquetas <FONT color> del ejecutable).
## Joey tiene el panel claro, asi que va en oscuro.
const TEXT_COLORS := {
	"yugi": {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff", "stats": "#ffff00"},
	"kaiba": {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff", "stats": "#ffff00"},
	# Jo46f1d0: COLORREF007e3510/0000007e/00101010/00101010.
	"joey": {"name": "#10357e", "type": "#7e0000", "body": "#101010", "stats": "#101010"},
}
## Color del nombre en la bolsa desplegada (papel en Yugi, franjas oscuras en Kaiba y Joey)
const TRUNK_NAME_COLOR := {"yugi": Color8(70, 30, 10), "kaiba": Color.WHITE, "joey": Color.YELLOW}

const MAIN_MIN := 40
const MAIN_MAX := 80
const SIDE_MAX := 15
const SWAP_ARROW_EDGE := {"yugi": Vector2(800, 280), "kaiba": Vector2(798, 298), "joey": Vector2(800, 295)}
const MAX_COPIES := CARD_LIMITS.MAX_COPIES
## IDs CARD_ID (los mismos que .ydc), extraidos de las tablas del PE.
const OLD_FORBIDDEN := CARD_LIMITS.OLD_FORBIDDEN
const OLD_LIMITED := CARD_LIMITS.OLD_LIMITED
const JOEY_FORBIDDEN := CARD_LIMITS.JOEY_FORBIDDEN
const JOEY_LIMITED := CARD_LIMITS.JOEY_LIMITED
## 448e80/44a400/4673b0: las versiones alternativas comparten copias.
const COPY_VARIANTS := CARD_LIMITS.COPY_VARIANTS
const FADED := Color(1, 1, 1, 0x6e / 255.0)   # 44c8a0: alfa 0x6e
const DECKS_DIR := "decks"
## Cursor del raton (objeto DAT_005af868, +0x114): recurso 0xd ("over") si el destino no vale.
const CURSOR_OVER := 0xd

var game: String
var _dir := ""
var _scripts := {}                 # nombre de script -> Layout
var _deck := {"main": [], "side": [], "fusion": []}
var _trunk: Array[Dictionary] = []  # cartas usables que se tienen
var _view: Array[Dictionary] = []   # la bolsa tras filtro y orden
var _filter := "all"
var _sort := "default"
var _expanded := false
var _bag_progress := 0             # Y4538a0 +11c: 0..256, 25 por tick
var _bag_direction := 0            # +118: 1 abre, 2 cierra
var _bag_flights: Array[Dictionary] = []  # 4551b0: objeto temporal, prioridad3000
var _replacement := {}              # 457270 estados1..3: mazo pendiente tras importar
var _replacement_phase := 0
var _trunk_scroll := 0
var _nav_region := 0
var _nav_indices := [0,0,0,0,0]
var _nav_hold_age := 0
var _nav_keys_held := {}
var _focus := "trunk"              # "trunk", "deck" o "none" (navegacion con flechas)
var _trunk_cursor := 0
var _deck_cursor := {"zone": "main", "index": 0}
var _hover := ""                   # boton bajo el raton
var _pressed := ""
var _modal: Node = null
var _new_rows := {}                 # 44f920/447ed0/44ea60: estado NEW por fila
var _dirty := false
var _swap := false
## El editor esta editando el dike online (SaveData.online_deck()), no el activo de una edicion.
## Cada escritura va a su clave: una edicion nunca se lleva una edicion del dike online.
var _online := false
var _swap_initial_main := 0
var _swap_transition: RefCounted = preload("res://scenes/deck_editor/swap_arrow_transition.gd").new()
var _swap_surface_cache := {}
var _detail_flip = preload("res://core/editor_card_flip.gd").new()
var _detail_card := {}             # carta mostrada en el panel izquierdo
var _trunk_sprites: Array[Sprite2D] = []   # fondo de la bolsa, sombra y barra (se mueven)
var _deck_layer := Node2D.new()   # cartas del mazo, por debajo de la bolsa

# --- estado del raton del original (objeto mazo DAT_005af824) ---------------------------
## Cada carta del mazo lleva un identificador propio (paralelo a _deck) para que marcas,
## carta retenida y animaciones la sigan al reordenar. Las filas de la bolsa usan -(id+1).
var _uids := {"main": [], "side": [], "fusion": []}
var _next_uid := 1
var _marks := {}                   # +0x44: claves marcadas
var _held := 0                     # DAT_005af834 / +0xcc4: carta retenida (0 = ninguna)
var _grab := 0                     # DAT_005af82c: carta senalada o agarrada
var _toggle := false               # +0xcc0
var _dragging := false             # DAT_005af829
## Historesis del toque: una pulsacion no levanta la carta hasta que el puntero recorre
## DRAG_SLOP px. Sin esto, un toque con temblor soltaba la carta en la zona vecina.
const DRAG_SLOP := 8.0
var _drag_pending := false         # pulsacion sin confirmar (todavia no es arrastre)
var _drag_origin := Vector2.ZERO   # donde empezo esa pulsacion
var _animating := false            # DAT_005af828: alguna carta se movia en el tick anterior
var _sel_zone := -1                # +0xcac: zona de la seleccion
var _src_zone := -1                # +0x224: zona de origen del arrastre
var _src_index := -1               # +0x220
var _anchor := {"zone": -1, "index": -1}   # +0x1c8 / +0x1c0 (Shift+clic)
var _rect_state := 0               # +0xb2c: rectangulo de seleccion (0..4)
var _rect_active := false
var _rect_start := Vector2.ZERO
var _rect := Rect2()
var _over_zone := -99              # +0x970: ultima zona evaluada para el cursor
var _cursor_over := false
var _offsets := {}                 # +0x94/+0x98: desfase carta - raton al agarrar
var _pos := {}                     # uid -> centro actual (+0x60/+0x64)
var _anim := {}                    # uid -> {from, to, v} (4474a0, 8 pasos)
var _bag_clone := {}               # 455720: copia translucida en la fila de la bolsa
var _held_phase := 0               # +0x124: pulso del marco de la carta retenida
## El original avanza +0x124 en cada dibujo, y dibuja una vez por tick: aqui los dibujos de un
## fotograma parten de _held_phase y el tick siguiente se queda con lo que avanzaron.
var _pulse_phase := 0
## Cartas que se recolocan (4474a0, 8 pasos) mezcladas entre ticks, por uid.
var _blend := NativeBlend.new()
var _undo: Array = []              # 4523a0/4532f0
var _undo_at := 0
var _still := 0                    # +0x5924 (+0x4f8 en el intercambio)
var _last_mouse := Vector2(-1, -1)
var _mouse := Vector2(-1000, -1000)
var _deck_frame: Sprite2D
var _file_dialog: Node
var _latch := {"lp": false, "rp": false, "lr": false, "rr": false}
var _keys_down := {}               # teclas pulsadas en este tick
var _key_override := {}            # pruebas: Key -> mantenida
var _clock := 0.0
var _glide := {}
var _cursor = preload("res://scenes/duel/duel_cursor_visual.gd").new()

var _font_big: DigitFont
var _font_big_red: DigitFont
var _font_small: DigitFont
var _font_stats: DigitFont
var _font_level: DigitFont
var _text_font: Font
var _trunk_name_font: Font
var _detail := RichTextLabel.new()
var _detail_reveal: RefCounted = preload("res://core/card_detail_reveal.gd").new()
var _stats := Label.new()
var _deck_source := Label.new()
var _detail_clip: Control
var _detail_scroll: NativeScrollBar
var _trunk_bar: NativeScrollBar
var _detail_height := 0
var _leaving := false
var _new_badge_tex: Texture2D = null
var _search_query := ""
## Query and filter/sort signature the current _view was built from. While the new query only
## extends it and the filters are unchanged, the walk can start from _view instead of the trunk;
## on a backspace, a clear or any filter change it starts from the trunk again.
var _view_query := ""
var _view_filter_key := ""
var _filter_attr := "all"
var _filter_type := "all"
var _filter_sub := "all"
var _filter_race := "all"
var _filter_attr_multi: Array[String] = []
var _filter_type_multi: Array[String] = []
var _filter_sub_multi: Array[String] = []
var _filter_race_multi: Array[String] = []
var _search_btn: Button
## Related-cards view: the card the player asked about, and the ids that name it. _related_on is
## the switch because 0 is a real internal_id in this pool (index 816, Blue-Eyes White Dragon).
var _related_on := false
var _related_anchor := 0
var _related_ids := {}
var _related_btn: Button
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
var _filter_sub_btn: Button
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
var _search_selected_id := -1
var _search_selected_key := 0
## Pestana المفضلة del filtro: ensena solo las cartas marcadas y se combina con el resto.
var _fav_only := false
var _filter_fav_btn: Button
var _fav_star: Control
var _add_card_btn: Button
var _selected_trunk_id := -1


func _init(game_id: String, mode := "edit") -> void:
	game = game_id
	_swap_transition.variant = game_id
	_swap = mode == "swap"
	_online = mode == "online"
	_dir = "%s/deck_c/" % game


const LOCALIZED_SCRIPTS := ["dlg_export_ok", "dlg_export_cancel", "dlg_import_ok", "dlg_import_cancel"]
const DeckCodeLib = preload("res://core/deck_code.gd")
const ImportPickerLib = preload("res://scenes/deck_editor/deck_import_picker.gd")
var _code_deck_name := ""

func _script(name: String) -> Layout:
	if not _scripts.has(name):
		if name in LOCALIZED_SCRIPTS:
			_scripts[name] = Assets.layout("%s%s_?.txt" % [_dir, name])
		else:
			_scripts[name] = Assets.layout(_dir + name + ".txt")
	return _scripts[name]


func _ready() -> void:
	_text_font = Assets.ui_font()
	_trunk_name_font = Assets.ui_font(700)
	# Y457ae0 (constructor de la bolsa) pone a 0 el estado y el progreso del despliegue
	# (+0x118/+0x11c) y Y458410 a 0 DAT_005af83c: se entra siempre con la bolsa plegada.
	_expanded = false
	_mouse = PlatformInput.cursor # el raton nativo conserva la posicion entre escenas.
	# 456e70/458940/463d60 construyen la vista de bolsa con criterio1 (nombre).
	_sort = "name"
	_load_deck()
	_swap_initial_main = _deck["main"].size()
	_build_trunk()
	_build_static()
	if not _swap:
		_trunk_bar = NativeScrollBar.new(game, "kaban_bar")
		# Constructores Y455990/Ka457460/Jo46dfa0, no la bolsa que se desplaza.
		_trunk_bar.position = {"yugi": Vector2(777, 49), "kaiba": Vector2(780, 52), "joey": Vector2(775, 50)}[game]
		_trunk_bar.track = 466 if game == "joey" else 503
		_trunk_bar.step = 5 if game == "joey" else 3
		if _trunk_bar._textures.size() > 2 and _trunk_bar._textures[2] != null:
			_trunk_bar._thickness = _trunk_bar._textures[2].get_width()
		_trunk_bar.scrolled.connect(func(value: int): _trunk_scroll = value)
		add_child(_trunk_bar)
	var font: Layout = _script("font")
	_font_big = DigitFont.new(_tex(font.resource(0)), null, "", null, 9 if game == "joey" else 10)
	_font_big_red = DigitFont.new(_tex(font.resource(1)), null, "", null, 9 if game == "joey" else 10)
	_font_small = DigitFont.new(_tex(font.resource(2)), null, "", null, 9)
	_font_stats = DigitFont.new(_tex(font.resource(5)), _tex(_script("kaban_list").resource(4)), "/", "06", 6)
	_build_detail()
	if not _swap:
		_build_fav_star()
		_build_search_bar()
	_apply_view()
	_refresh_deck_source()
	_sync_uids()
	_relayout(true)
	if _swap:
		_focus = "deck"
		_move_deck_zone(0)
		_show_detail(_deck_card())
	else:
		# Y45a7d0: la carta senalada (DAT_005af82c) sale de la que hay bajo el puntero y
		# empieza nula, asi que el panel muestra el reverso y la bolsa no lleva marco.
		_focus = "none"
		_show_detail({})
	_cursor.z_index = 4000
	add_child(_cursor)
	if not _swap:
		var kabegami: Layout = _script("kabegami")
		var new_idx: int = kabegami.index_of("kabegami/new_anime_?.bmp")
		if new_idx >= 0:
			_new_badge_tex = _tex(kabegami.resource(new_idx))
	# El primer dibujado de esta pantalla tiene que salir con las caras puestas.
	_warm_open_faces()
	_start_editor_music.call_deferred()


## Caras que el primer dibujado de esta pantalla necesita, decodificadas antes de dibujar.
##
## El cargador diferido se corta a los 7000 us de decodificacion por fotograma, y una mini cuesta
## ~2.9 ms: son dos o tres caras por fotograma para las 42 que pide esta pantalla (32 del mazo y las
## 10 filas visibles de la bolsa). Medido el 2026-12-13 en el tip (540x960, primer arranque), primer
## dibujado a 193 ms y ultima cara nueva a 1150 ms, con 13 de 30 fotogramas dibujados mostrando el
## reverso mientras llegaban. Calentarlas aqui cuesta 123 ms una sola vez, dentro de la apertura, y
## la pantalla aparece completa: no mueve el trabajo a otra pantalla, lo cobra antes de dibujar.
##
## Diagnostico: la sonda res://tests/perf_probe/face_warm_probe.gd la apaga (--warm=off) para la
## corrida de control, igual que Assets.card_defer_budget_override sirve a su sonda.
static var warm_faces_on_open := true


func _warm_open_faces() -> void:
	if not warm_faces_on_open:
		return
	var seen := {}
	for zone in ZONES:
		for id in _deck[zone]:
			var i := int(id)
			if seen.has(i):
				continue
			seen[i] = true
			CardDB.card_texture(i, true)
	for row in _bag_rows():
		var i := int(_view[_trunk_scroll + row]["internal_id"])
		if seen.has(i):
			continue
		seen[i] = true
		CardDB.card_texture(i, true)


func _start_editor_music() -> void:
	if not is_inside_tree() or _leaving:
		return
	Audio.play_music("%s/voice/stream/%s" % [game, "kaban.wav" if game == "yugi" else "m_kaban.wav"])


func _save_initial_deck_ydc() -> void:
	if not is_inside_tree() or _swap:
		return
	# El espejo del dike activo es un archivo mas en la carpeta de dikes: si el jugador importo un dike con
	# ese nombre, este guardado lo pisaria con el dike activo.
	if (SaveData.data.get("user_imported_decks", {}) as Dictionary).has(SaveData.ACTIVE_DECK_MIRROR):
		return
	Ydc.save(_decks_dir().path_join(SaveData.ACTIVE_DECK_MIRROR + ".ydc"), _deck, SaveData.deck_file_header())


# --- datos ---------------------------------------------------------------------------------

func _load_deck() -> void:
	var saved: Dictionary = SaveData.online_deck() if _online else SaveData.deck(game)
	var draft: Variant = SaveData.data.get("deck_drafts", {}).get(_draft_key())
	if not _swap and draft is Dictionary:
		saved = draft
	for zone in ["main", "side", "fusion"]:
		var ids: Array = []
		for id in saved.get(zone, []):
			ids.append(int(id))
		_deck[zone] = ids
		_deck_criteria[zone] = _stored_criterion(zone)
	if _online:
		# El duelo online no manda side (lan_connect.gd:_deck_packet lleva principal y fusion), asi que
		# el dike online no tiene zona de side: dejarla en pantalla seria un control que no hace nada.
		_deck["side"] = []
	if not _swap and not _online:
		# 458610 ->436e80: Deck.ydc activo tambien figura en el catalogo publico (diferido para no trabar la apertura en movil).
		_save_initial_deck_ydc.call_deferred()
	_sort_deck()


func _build_trunk() -> void:
	_trunk.clear()
	# El dike online no ofrece las cartas que solo existen para el juego offline: la compuerta las
	# rechaza igual, pero un dike que no se puede jugar no deberia poder construirse por accidente.
	var offline_only: Array = CardDB.offline_only_ids() if _online else []
	for card in CardDB.usable_in(game):
		if _online and offline_only.has(int(card.get("internal_id", 0))):
			continue
		if not CardDB.is_holdable(card, game, SaveData.data.get("native_system", {})):
			continue
		if CardDB.has_card_art(card) and SaveData.card_count(int(card["internal_id"])) > 0 and CardDB.is_released(card):
			_trunk.append(card)


## Aplica filtro y orden a la bolsa, conservando la carta seleccionada si sigue visible.
func _apply_view() -> void:
	var current := _trunk_card()
	var filter_key := "%s|%s|%s|%s|%s|%s|%s|%s" % [_filter, _filter_value("attr"), _filter_value("type"), _filter_value("sub"), _filter_value("race"), _sort, "fav" if _fav_only else "", "rel" if _related_on else ""]
	var source: Array = _trunk
	var narrowed := filter_key == _view_filter_key and _view_query != "" and _search_query.begins_with(_view_query)
	if narrowed:
		source = _view.duplicate()
	_view.clear()
	for card in source:
		if _related_on and not _related_ids.has(int(card.get("internal_id", 0))):
			continue
		if (_filter == "all" or CardDB.group_of(card) == _filter_group(_filter)) and CardDB.matches_filters(card, _search_query, _filter_value("attr"), _filter_value("type"), _filter_value("sub"), _filter_value("race")) \
				and (not _fav_only or SaveData.is_favorite(SaveData.FAVORITE_CARD, "", int(card["internal_id"]))):
			_view.append(card)
	if _sort != "default":
		_sort_records(_view, func(card): return _native_sort_key(card, _sort))
	_view_query = _search_query
	_view_filter_key = filter_key
	_trunk_cursor = maxi(0, _view.find(current)) if not current.is_empty() else 0
	_trunk_scroll = clampi(_trunk_cursor - TRUNK_ROWS / 2, 0, maxi(0, _view.size() - TRUNK_ROWS))
	_update_search_button_label()


func _filter_group(filter: String) -> int:
	match filter:
		"normal":
			return CardDB.Group.NORMAL
		"effect":
			return CardDB.Group.EFFECT
		"fusion":
			return CardDB.Group.FUSION
		"spell":
			return CardDB.Group.SPELL
		"trap":
			return CardDB.Group.TRAP
	return CardDB.Group.RITUAL


## Orden alfabetico dependiente del idioma para todas las cartas (~1400).
func _native_sort_key(card: Dictionary, criterion: String) -> int:
	var index := int(card.get("index", 0))
	var kind := int(card.get("type_id", 0))
	match criterion:
		"name":
			return CardDB.name_sort_rank(card)
		"type": return kind
		"attribute":
			if _sort_properties.is_empty():
				_sort_properties = CardDB.prop_bytes_with_extras(FileAccess.get_file_as_bytes(Assets.resolve("common/bin/card_prop.bin")))
			return _sort_properties.decode_u32(index * 4) >> 29 if index * 4 + 4 <= _sort_properties.size() else 0
		"atk": return -_native_deck_atk(card)
		"def": return 0 if kind in [21,22,23] else -(4000 if kind == 24 else int(card.get("defense", 0)))
		"level": return 0 if kind in [21,22,23] else -(10 if kind == 24 else int(card.get("level", 0)))
	return _native_deck_group(card)

func _sort_records(items: Array, key: Callable, first := 0, last := -1) -> void:
	if game == "joey": NATIVE_SORT.sort_joey(items, key, first, last)
	else: NATIVE_SORT.sort_records(items, key, first, last)


func _trunk_order(a: Dictionary, b: Dictionary) -> bool:
	return _native_sort_key(a, _sort) < _native_sort_key(b, _sort)


func _copies_used(id: int) -> int:
	var n := 0
	for zone in _deck:
		n += _deck[zone].count(id)
	return n


func _remaining(id: int) -> int:
	return SaveData.card_count(id) - _copies_used(id)


## Ordena cada zona y lleva con cada carta su identificador.
func _sort_deck(zones: Array = ZONES) -> void:
	_sync_uids()
	for zone in zones:
		var selected: String = _deck_criteria[zone]
		# 44ae70 mueve registros (ID,cantidad,offset), luego expande las copias.
		var records: Array = []
		var by_id := {}
		for i in _deck[zone].size():
			var id: int = _deck[zone][i]
			if not by_id.has(id):
				by_id[id] = {"card": CardDB.by_id(id), "id": id, "uids": []}
				records.append(by_id[id])
			by_id[id].uids.append(_uids[zone][i])
		if selected == "name":
			_sort_records(records, func(r): return _native_sort_key(r.card, "name"))
		else:
			_sort_records(records, func(r): return _native_deck_group(r.card))
			var first := 0
			while first < records.size():
				var last := first
				while last + 1 < records.size() and _native_deck_group(records[last + 1].card) == _native_deck_group(records[first].card): last += 1
				var criterion := "atk" if selected == "default" else "name"
				_sort_records(records, func(r): return _native_sort_key(r.card, criterion), first, last)
				first = last + 1
			if selected != "default":
				var monster_end := -1
				while monster_end + 1 < records.size() and _native_deck_group(records[monster_end + 1].card) <= 6: monster_end += 1
				if monster_end >= 1:
					_sort_records(records, func(r): return _native_sort_key(r.card, selected), 0, monster_end)
		_deck[zone] = []
		_uids[zone] = []
		for record in records:
			for uid in record.uids:
				_deck[zone].append(record.id)
				_uids[zone].append(uid)


## Las pruebas (y la importacion) sustituyen _deck entero: se rehacen los identificadores.
func _sync_uids() -> void:
	for zone in _deck:
		if _uids[zone].size() != _deck[zone].size():
			_uids[zone] = []
			for i in _deck[zone].size():
				_uids[zone].append(_next_uid)
				_next_uid += 1


func _deck_order(a: int, b: int) -> bool:
	var ca := CardDB.by_id(a)
	var cb := CardDB.by_id(b)
	# 44fd40/Ka4517a0/Jo4633d0: grupo7, despues ATK2 dentro de cada grupo.
	var ga := _native_deck_group(ca)
	var gb := _native_deck_group(cb)
	if ga != gb:
		return ga < gb
	return _native_deck_atk(ca) > _native_deck_atk(cb)


## 541950: clase2bits, hechizos7/trampas8/tipo23=9; excepciones por CARD_ID.
func _native_deck_group(card: Dictionary) -> int:
	var id := int(card.get("internal_id", -1))
	if id == 0x776:
		return 3
	if id in [0x777, 0x778]:
		return 1
	match int(card.get("type_id", 0)):
		21: return 8
		22: return 7
		23: return 9
	return int(card.get("kind_bits", 0))


## 445810/446d30: tipo21..23=0, tipo24=4000; resto bits ATK*10.
func _native_deck_atk(card: Dictionary) -> int:
	var kind := int(card.get("type_id", 0))
	if kind in [21, 22, 23]:
		return 0
	return 4000 if kind == 24 else int(card.get("atk", 0))


func _trunk_card() -> Dictionary:
	return _view[_trunk_cursor] if _trunk_cursor < _view.size() else {}


func _save_settings() -> void:
	var settings: Dictionary = SaveData.data.get_or_add("settings", {})
	settings["deck_sort"] = _sort
	_store_criteria()


## The per-zone deck sort choice (name, type, ...) is kept in the save so that reopening the editor
## does not re-sort the deck back to "default" (which looked like the arrangement was lost).
func _store_criteria() -> void:
	var settings: Dictionary = SaveData.data.get_or_add("settings", {})
	var all_crit: Variant = settings.get("deck_criteria", {})
	if not all_crit is Dictionary:
		all_crit = {}
	(all_crit as Dictionary)[game] = _deck_criteria.duplicate()
	settings["deck_criteria"] = all_crit


func _stored_criterion(zone: String) -> String:
	var settings: Variant = SaveData.data.get("settings", {})
	if not settings is Dictionary:
		return "default"
	var all_crit: Variant = (settings as Dictionary).get("deck_criteria", {})
	if not all_crit is Dictionary:
		return "default"
	var mine: Variant = (all_crit as Dictionary).get(game, {})
	if not mine is Dictionary:
		return "default"
	var v: Variant = (mine as Dictionary).get(zone, "default")
	return str(v) if v is String else "default"


# --- construccion --------------------------------------------------------------------------

func _tex(resource: String) -> Texture2D:
	return Assets.texture(_dir + resource)


func _script_tex(script: String, index: int) -> Texture2D:
	return _tex(_script(script).resource(index))


func _build_static() -> void:
	var list: Layout = _script("kaban_list")
	if _swap:
		var kabegami: Layout = _script("kabegami")
		# Ka45b7ff/45b80f selecciona21 (kabegami_c), no0 (kabegami_c_2).
		# Y459c10 y Jo4763d2/4763d7 usan0.
		_add_sprite(_tex(kabegami.resource(21 if game == "kaiba" else 0)), Vector2(217, 0))
		var right := _tex(kabegami.resource(0x12))
		if right != null:
			_add_sprite(right, Vector2(800 - right.get_width(), 0))
		_add_sprite(_script_tex("kaban_swap", 0), Vector2.ZERO)
		add_child(_deck_layer)   # sin bolsa: el mazo lo dibuja _draw_swap
		return
	# Y459c10, Ka45d523/45d5a7/45d64a y Jo46e7c2: fondo en(217,0).
	_add_sprite(_tex(_script("kabegami").resource(0)), Vector2(217, 0))
	if game == "kaiba":
		# Ka45d579: YGA del tramo derecho del marco, antes de cartas y bolsa.
		_deck_frame = _add_sprite(_tex(_script("kabegami").resource(20)), Vector2(375, 0))
	# las cartas del mazo van entre el fondo y la bolsa, que las tapa al desplegarse
	_deck_layer.show_behind_parent = true
	_deck_layer.draw.connect(func() -> void: _draw_deck(_deck_layer))
	add_child(_deck_layer)
	for i in [0, 3, 1]:   # bolsa, sombra, barra: se recolocan al plegar/desplegar
		# Joey declara una sombra ausente; se conserva el sprite opcional nulo.
		if game == "joey" and i == 3 and not Assets.exists(_dir + list.resource(i)):
			continue
		var s := _add_sprite(_tex(list.resource(i)), Vector2.ZERO)
		if s != null:
			s.set_meta("part", i)
			_trunk_sprites.append(s)
	_add_sprite(_tex(_script("kaban_detail").resource(0)), Vector2.ZERO)
	_place_trunk()
	_build_deck_source()



## Que mazo jugara el proximo duelo offline. Lo resuelve normal_duel.resolve_offline_player_deck,
## el mismo que usa el duelo, asi que lo que se lee aqui es lo que se juega. El editor es el
## unico almacen del mazo offline: si no es valido, el duelo no empieza y se dice aqui.
func _build_deck_source() -> void:
	# El texto arabe sube mas que el latino: con la caja en y=5 se le cortaba la parte de arriba en la
	# pantalla, justo en el aviso que dice que carta se pasa del limite.
	_deck_source.position = Vector2(216, 16)
	_deck_source.size = Vector2(384, 20)
	_deck_source.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck_source.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_deck_source.add_theme_font_override("font", _text_font)
	_deck_source.add_theme_font_size_override("font_size", 13)
	_deck_source.add_theme_color_override("font_color", Color(1.0, 0.97, 0.85))
	_deck_source.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_deck_source.add_theme_constant_override("outline_size", 4)
	add_child(_deck_source)
	_refresh_deck_source()


func _refresh_deck_source() -> void:
	if _swap or _deck_source == null:
		return
	var active: Dictionary = SaveData.data.get("decks", {}).get(game, {})
	var sel: Dictionary = NORMAL_DUEL.resolve_offline_player_deck(active, game)
	if str(sel.get("kind", "")) == "active":
		_deck_source.text = "مجموعتك النشطة" if Assets.lang == "a" else ("Tu mazo activo" if Assets.lang == "s" else "Active deck")
	elif str(sel.get("kind", "")) == "copy_limit":
		# El mazo no arranca por copias de mas: se dice la carta y por cuanto, no el tamano del mazo.
		_deck_source.text = NORMAL_DUEL.deck_refusal_text(game, active, true)
	else:
		var n: int = active.get("main", []).size()
		_deck_source.text = (("لا يمكن بدء المبارزة: المجموعة %d بطاقة (المطلوب 40 إلى 80)" % n) if Assets.lang == "a" else (("El duelo no puede empezar: el mazo tiene %d cartas (40 a 80)" % n) if Assets.lang == "s" else ("Duel can't start: deck has %d cards (40 to 80)" % n)))
	_deck_source.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT


func _place_trunk() -> void:
	if _deck_frame != null:
		_deck_frame.region_enabled = true
		_deck_frame.region_rect = Rect2(-_bag_shift(), 0, _deck_frame.texture.get_width() + _bag_shift(), 600)
	var kx := _kaban_x()
	for s in _trunk_sprites:
		match int(s.get_meta("part")):
			0:
				s.position = Vector2(kx - 4, 0) # cache44d0c0/46ddb0 en680, separado del control684.
			3:
				s.position = Vector2(RIGHT_X[_expanded] - 4, 0) # sombra fija765, vtable+4c.
			1:
				s.position = Vector2(RIGHT_X[_expanded], 0)


func _add_sprite(tex: Texture2D, pos: Vector2) -> Sprite2D:
	if tex == null:   # p. ej. Joey no trae la sombra kaban_kage
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = pos
	s.show_behind_parent = true   # el _draw() (cartas, cifras) va encima
	add_child(s)
	return s


func _build_detail() -> void:
	var box: Rect2 = TEXT_BOX[game].grow(-4)
	var bold := Assets.ui_font(700)
	_detail.position = box.position
	_detail.size = box.size - Vector2(0, 16)
	_detail.bbcode_enabled = true
	_detail.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_detail.scroll_active = false
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.custom_minimum_size.x = _detail.size.x
	_detail.clip_contents = true
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var is_arabic := Assets.lang == "a"
	_detail.add_theme_font_override("normal_font", _text_font)
	_detail.add_theme_font_override("bold_font", bold)
	_detail.add_theme_font_size_override("normal_font_size", 14 if is_arabic else 13)
	_detail.add_theme_font_size_override("bold_font_size", 15 if is_arabic else 13)
	_detail.add_theme_constant_override("line_separation", 3 if is_arabic else 5)
	add_child(_detail)
	_stats.position = Vector2(box.position.x, box.end.y - 15)
	_stats.size = Vector2(box.size.x, 15)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats.add_theme_font_override("font", _text_font)
	_stats.add_theme_font_size_override("font_size", 12)
	_stats.add_theme_color_override("font_color", Color(TEXT_COLORS[game]["stats"]))
	add_child(_stats)
	if game in ["yugi", "kaiba", "joey"]:
		# Y455b70, Ka457640, Jo46ee40: rectangulo y barra propios.
		var native_box := _native_detail_box()
		_detail_clip = Control.new()
		_detail_clip.position = native_box.position
		_detail_clip.size = native_box.size
		_detail_clip.clip_contents = true
		_detail_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_detail_clip)
		_detail.reparent(_detail_clip)
		_detail.position = Vector2.ZERO
		_detail.custom_minimum_size.x = native_box.size.x
		_detail.size = native_box.size
		_detail.fit_content = true
		_detail.clip_contents = false
		var stats_height := 14 if game == "joey" else 13
		_stats.position = Vector2(native_box.position.x, native_box.end.y - stats_height)
		_stats.size = Vector2(native_box.size.x, stats_height)
		_detail_scroll = NativeScrollBar.new(game, "detail_bar")
		_detail_scroll.position = {"yugi": Vector2(191, 382),
			"kaiba": Vector2(193, 383), "joey": Vector2(191, 391)}[game]
		_detail_scroll.track = {"yugi": 134, "kaiba": 137, "joey": 110}[game]
		_detail_scroll.step = 19
		_detail_scroll.scrolled.connect(func(value: int): _detail.position.y = -value)
		add_child(_detail_scroll)
		_build_add_card_button(native_box)


func _native_detail_box() -> Rect2:
	return {"yugi": Rect2(12, 387, 170, 153),
		"kaiba": Rect2(17, 390, 163, 150),
		"joey": Rect2(17, 390, 163, 148)}.get(game, Rect2(12, 387, 170, 153))


func _build_add_card_button(native_box: Rect2) -> void:
	if _swap:
		return
	var is_arabic := Assets.lang == "a"
	var normal_bg := Color(0.08, 0.30, 0.22, 0.96)
	var hover_bg := Color(0.12, 0.42, 0.30, 0.98)
	var pressed_bg := Color(0.06, 0.24, 0.17, 1.0)
	var border_col := Color(0.90, 0.74, 0.34, 0.98)
	if game == "kaiba":
		border_col = Color(0.36, 0.78, 0.96, 0.98)
	elif game == "joey":
		border_col = Color(0.92, 0.68, 0.30, 0.98)
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = normal_bg
	normal_style.border_color = border_col
	normal_style.set_border_width_all(2)
	normal_style.set_corner_radius_all(6)
	normal_style.content_margin_left = 8
	normal_style.content_margin_right = 8
	normal_style.content_margin_top = 2
	normal_style.content_margin_bottom = 2
	var hover_style := normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = hover_bg
	hover_style.border_color = Color(1.0, 0.90, 0.52, 1.0) if game != "kaiba" else Color(0.62, 0.90, 1.0, 1.0)
	var pressed_style := normal_style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = pressed_bg
	var disabled_style := normal_style.duplicate() as StyleBoxFlat
	disabled_style.bg_color = Color(0.14, 0.15, 0.18, 0.85)
	disabled_style.border_color = Color(0.45, 0.45, 0.48, 0.75)

	_add_card_btn = Button.new()
	_add_card_btn.position = Vector2(native_box.position.x + 2.0, native_box.end.y - 26.0)
	_add_card_btn.size = Vector2(native_box.size.x - 4.0, 26.0)
	_add_card_btn.z_index = 2550
	_add_card_btn.focus_mode = Control.FOCUS_NONE
	_add_card_btn.visible = false
	_add_card_btn.text = "+ إضافة" if is_arabic else ("+ Añadir" if Assets.lang == "s" else "+ Add")
	_add_card_btn.add_theme_font_override("font", _trunk_name_font)
	_add_card_btn.add_theme_font_size_override("font_size", 14 if is_arabic else 13)
	_add_card_btn.add_theme_color_override("font_color", Color(0.98, 0.97, 0.90, 1.0))
	_add_card_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88, 1.0))
	_add_card_btn.add_theme_color_override("font_pressed_color", Color(0.90, 0.98, 0.92, 1.0))
	_add_card_btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.62, 0.64, 0.85))
	_add_card_btn.add_theme_stylebox_override("normal", normal_style)
	_add_card_btn.add_theme_stylebox_override("hover", hover_style)
	_add_card_btn.add_theme_stylebox_override("pressed", pressed_style)
	_add_card_btn.add_theme_stylebox_override("disabled", disabled_style)
	_add_card_btn.pressed.connect(_on_add_card_pressed)
	add_child(_add_card_btn)


func _sync_detail_box_layout() -> void:
	if _detail_scroll == null or _detail_clip == null:
		return
	var native_box := _native_detail_box()
	var stats_height := 14 if game == "joey" else 13
	var btn_reserve := 29 if (_add_card_btn != null and _add_card_btn.visible) else 0
	var is_monster := str(_detail_card.get("category", "")) == "monster"
	var stats_reserve := (15 if game == "joey" else 14) if is_monster else 0
	_stats.position = Vector2(native_box.position.x, native_box.end.y - stats_height - btn_reserve)
	_stats.size = Vector2(native_box.size.x, stats_height)
	var new_h := maxi(24, int(native_box.size.y) - btn_reserve - stats_reserve)
	if int(_detail_clip.size.y) != new_h:
		_detail_clip.size.y = new_h
		_detail.size.x = native_box.size.x
		_detail_height = -1


func _refresh_add_card_button() -> void:
	if _add_card_btn == null:
		return
	var card_id := _selected_trunk_id
	# Id 0 es una carta (Blue-Eyes): con `card_id > 0` el panel de detalle no la mostraba.
	var can_show = (not _swap) and (_modal == null) and card_id >= 0 and int(_detail_card.get("internal_id", -1)) == card_id
	_add_card_btn.visible = can_show
	if can_show:
		var card := CardDB.by_id(card_id)
		var dest := 2 if CardDB.group_of(card) == CardDB.Group.FUSION else 0
		var allowed := (not card.is_empty()) and _remaining(card_id) > 0 and _capacity_ok(dest, 1) and _rule_ok(card_id, BAG, dest)
		_add_card_btn.disabled = not allowed
	_sync_detail_box_layout()


func _on_add_card_pressed() -> void:
	if _swap or _modal != null or _animating or _replacement_phase != 0:
		return
	var id := _selected_trunk_id
	if id <= 0:
		return
	var card := CardDB.by_id(id)
	if card.is_empty():
		return
	var dest := 2 if CardDB.group_of(card) == CardDB.Group.FUSION else 0
	if _remaining(id) <= 0 or not _capacity_ok(dest, 1) or not _rule_ok(id, BAG, dest):
		Audio.play_sfx("%s/voice/internal/unable.wav" % game)
		_refresh_add_card_button()
		return
	var start := Vector2(BIG_CARD_POS.x + 88.0, BIG_CARD_POS.y + 145.0)
	for r in _bag_rows():
		if _key_id(_bag_key(r)) == id:
			start = _bag_center(r)
			break
	SaveData.mark_seen(id)
	_clear_selection()
	_toggle = false
	_dragging = false
	_bag_clone = {}
	_move_one(-(id + 1), BAG, dest, start, false)
	_undo.resize(_undo_at)
	_undo.append({"from": BAG, "to": dest, "ids": [id]})
	_undo_at = _undo.size()
	_relayout()
	_dirty = true
	_autosave_deck()
	Audio.play_sfx("%s/voice/internal/card_move.wav" % game)
	_refresh_add_card_button()
	queue_redraw()
	_deck_layer.queue_redraw()


## 45a7d0 refuses input while a card is in flight (`_animating`), and that is right for a PRESS:
## the drop target is still being decided. A tap is not a drop. Refusing it too made a tap that
## landed while any card was still gliding disappear whole - no selection, no badge, no panel - and
## the next tap, a moment later, worked (measured 13 Dec: panel unchanged and _selected_trunk_id
## still -1). _hit_at already skips the cards that are mid-flight, so a tap on one of those finds
## nothing and returns on its own.
func handle_mobile_card_tap(local: Vector2) -> void:
	if _modal != null or _replacement_phase != 0:
		return
	var hit := _hit_at(local)
	if hit.is_empty():
		return
	var key: int = hit["key"]
	var src: int = hit["zone"]
	var id := _key_id(key)
	SaveData.mark_seen(id)
	_search_selected_id = -1
	_search_selected_key = 0
	_clear_selection()
	_toggle = false
	_dragging = false
	_bag_clone = {}
	_sel_zone = src
	if src == BAG:
		_selected_trunk_id = id
		_trunk_cursor = clampi(_trunk_scroll + int(hit["index"]), 0, maxi(0, _view.size() - 1))
		_focus = "trunk"
	else:
		_selected_trunk_id = -1
		_deck_cursor = {"zone": ZONES[src], "index": int(hit["index"])}
		_focus = "deck"
	_grab = key
	_show_detail(CardDB.by_id(id))
	_refresh_add_card_button()
	Audio.play_sfx("%s/voice/internal/cursor.wav" % game)
	queue_redraw()


func _build_search_bar() -> void:
	var btns := _buttons()
	var blocked: Array[Rect2] = []
	var min_btn_y := 56.0
	for bname in ["btn_back", "btn_load", "btn_save"]:
		if btns.has(bname):
			var brect: Rect2 = btns[bname]["rect"]
			if brect.size.x > 0.0 and brect.size.y > 0.0:
				blocked.append(brect)
				min_btn_y = minf(min_btn_y, brect.position.y)
	# Replace the top-left "DECK CONSTRUCTION" title text with the search/filter button,
	# keeping btn_back, btn_load (Import), and btn_save (Export) completely unobstructed.
	var header_h := clampf(min_btn_y - 6.0, 26.0, 38.0)
	var chosen := Rect2(4.0, 4.0, 208.0, header_h)
	var overlaps_header := false
	for b in blocked:
		if chosen.intersects(b):
			overlaps_header = true
			break
	if overlaps_header:
		var fallback_candidates: Array[Rect2] = [
			Rect2(4.0, 4.0, 208.0, maxf(24.0, min_btn_y - 6.0)),
			Rect2(226.0, 4.0, 152.0, 28.0),
			Rect2(4.0, 566.0, 208.0, 30.0),
		]
		for cand in fallback_candidates:
			var hit := false
			for b in blocked:
				if cand.intersects(b):
					hit = true
					break
			if not hit:
				chosen = cand
				break
	var is_arabic := Assets.lang == "a"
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

	_search_box = HBoxContainer.new()
	_search_box.position = chosen.position
	_search_box.size = chosen.size
	_search_box.z_index = 2500
	_search_box.add_theme_constant_override("separation", 4)
	_search_edit = LineEdit.new()
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_search_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_arabic else HORIZONTAL_ALIGNMENT_LEFT
	_search_edit.text_direction = Control.TEXT_DIRECTION_RTL if is_arabic else Control.TEXT_DIRECTION_AUTO
	_search_edit.clear_button_enabled = false
	_search_edit.add_theme_font_override("font", _text_font)
	_search_edit.add_theme_font_size_override("font_size", 13)
	_search_edit.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90, 1.0))
	_search_edit.add_theme_color_override("font_placeholder_color", Color(0.75, 0.72, 0.64, 0.85))
	_search_edit.add_theme_color_override("caret_color", Color(1.0, 0.88, 0.45, 1.0))
	_search_edit.add_theme_stylebox_override("normal", normal_box)
	_search_edit.add_theme_stylebox_override("focus", focus_box)
	_search_edit.text_changed.connect(_on_search_changed)
	_search_edit.text_submitted.connect(_on_search_submitted)
	_search_ok = Button.new()
	_search_ok.text = "موافق" if is_arabic else "OK"
	_search_ok.custom_minimum_size = Vector2(44 if is_arabic else 34, chosen.size.y)
	_search_ok.focus_mode = Control.FOCUS_NONE
	_search_ok.add_theme_font_override("font", _trunk_name_font)
	_search_ok.add_theme_font_size_override("font_size", 12)
	_search_ok.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 1.0))
	_search_ok.add_theme_stylebox_override("normal", ok_box)
	_search_ok.add_theme_stylebox_override("hover", ok_box)
	_search_ok.add_theme_stylebox_override("pressed", ok_box)
	_search_ok.pressed.connect(func() -> void: _confirm_search(_search_edit.text))
	_search_clear = Button.new()
	_search_clear.text = "×"
	_search_clear.custom_minimum_size = Vector2(24, chosen.size.y)
	_search_clear.focus_mode = Control.FOCUS_NONE
	_search_clear.visible = false
	_search_clear.add_theme_font_override("font", _trunk_name_font)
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
	# Hide the persistent box so it never overlaps native UI; clicking/tapping empty space opens _search_popup
	_search_box.visible = false
	add_child(_search_box)
	# The placeholder is set after the field is in the tree: set at creation it costs ~69 ms of Arabic
	# shaping per field on this build, set here it costs 0.09 ms. Measured 13 Dec (see rig-notes).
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

	var trigger_bg := Color(0.08, 0.11, 0.20, 1.0)
	var trigger_border := Color(0.90, 0.74, 0.34, 1.0)
	var trigger_hover_bg := Color(0.14, 0.20, 0.34, 1.0)
	if game == "kaiba":
		trigger_bg = Color(0.07, 0.14, 0.22, 1.0)
		trigger_border = Color(0.36, 0.76, 0.96, 1.0)
		trigger_hover_bg = Color(0.12, 0.24, 0.36, 1.0)
	elif game == "joey":
		trigger_bg = Color(0.15, 0.10, 0.08, 1.0)
		trigger_border = Color(0.92, 0.68, 0.30, 1.0)
		trigger_hover_bg = Color(0.24, 0.16, 0.12, 1.0)
	var trigger_box := StyleBoxFlat.new()
	trigger_box.bg_color = trigger_bg
	trigger_box.border_color = trigger_border
	trigger_box.set_border_width_all(2)
	trigger_box.set_corner_radius_all(6)
	trigger_box.content_margin_left = 8
	trigger_box.content_margin_right = 8
	trigger_box.content_margin_top = 2
	trigger_box.content_margin_bottom = 2
	var trigger_hover: StyleBoxFlat = trigger_box.duplicate() as StyleBoxFlat
	trigger_hover.bg_color = trigger_hover_bg
	trigger_hover.border_color = Color(1.0, 0.90, 0.52, 1.0)
	_search_btn = Button.new()
	_search_btn.position = chosen.position
	_search_btn.size = chosen.size
	_search_btn.z_index = 2550
	_search_btn.focus_mode = Control.FOCUS_NONE
	_search_btn.icon = CardDB.make_magnifying_glass_icon(16, Color(1.0, 0.90, 0.50, 1.0))
	_search_btn.expand_icon = false
	_search_btn.visible = not _swap
	_search_btn.add_theme_font_override("font", _trunk_name_font)
	_search_btn.add_theme_font_size_override("font_size", 13)
	_search_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80, 1.0))
	_search_btn.add_theme_stylebox_override("normal", trigger_box)
	_search_btn.add_theme_stylebox_override("hover", trigger_hover)
	_search_btn.add_theme_stylebox_override("pressed", trigger_hover)
	_search_btn.pressed.connect(_toggle_search_popup)
	add_child(_search_btn)

	_search_popup = PanelContainer.new()
	_search_popup.position = Vector2(226, 42)
	_search_popup.custom_minimum_size = Vector2(436, 208)
	_search_popup.size = Vector2(436, 208)
	_search_popup.z_index = 2600
	_search_popup.visible = false
	_search_popup.add_theme_stylebox_override("panel", popup_box)
	var popup_col := VBoxContainer.new()
	popup_col.add_theme_constant_override("separation", 8)
	_search_popup.add_child(popup_col)
	var popup_title := Label.new()
	popup_title.text = "بحث وفلترة البطاقات" if is_arabic else ("Buscar y filtrar cartas" if Assets.lang == "s" else "Search & Filter Cards")
	popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_title.add_theme_font_override("font", _trunk_name_font)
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
	_popup_edit.add_theme_font_override("font", _text_font)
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
	_popup_clear.add_theme_font_override("font", _trunk_name_font)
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
	_popup_ok.add_theme_font_override("font", _trunk_name_font)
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
	_popup_cancel.add_theme_font_override("font", _trunk_name_font)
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

	_popup_edit.placeholder_text = "اكتب اسم البطاقة..." if is_arabic else ("Nombre de carta..." if Assets.lang == "s" else "Type card name...")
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
	_filter_attr_btn.add_theme_font_override("font", _text_font)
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
	_filter_type_btn.add_theme_font_override("font", _text_font)
	_filter_type_btn.add_theme_font_size_override("font_size", 12)
	_filter_type_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_filter_type_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_filter_type_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_filter_type_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_filter_type_btn.pressed.connect(func() -> void: _toggle_filter_dropdown("type"))

	_filter_sub_btn = Button.new()
	_filter_sub_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_sub_btn.custom_minimum_size = Vector2(146, 32)
	_filter_sub_btn.clip_text = true
	_filter_sub_btn.focus_mode = Control.FOCUS_NONE
	_filter_sub_btn.add_theme_font_override("font", _text_font)
	_filter_sub_btn.add_theme_font_size_override("font_size", 12)
	_filter_sub_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_filter_sub_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_filter_sub_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_filter_sub_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_filter_sub_btn.pressed.connect(func() -> void: _toggle_filter_dropdown("sub"))
	popup_col.add_child(_filter_sub_btn)

	_filter_race_btn = Button.new()
	_filter_race_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_race_btn.custom_minimum_size = Vector2(146, 32)
	_filter_race_btn.clip_text = true
	_filter_race_btn.focus_mode = Control.FOCUS_NONE
	_filter_race_btn.add_theme_font_override("font", _text_font)
	_filter_race_btn.add_theme_font_size_override("font_size", 12)
	_filter_race_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_filter_race_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_filter_race_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_filter_race_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_filter_race_btn.pressed.connect(func() -> void: _toggle_filter_dropdown("race"))
	popup_col.add_child(_filter_race_btn)

	# Pestana المفضلة: una fila mas del mismo panel de filtros, con el mismo estilo que las otras
	# cuatro. No abre desplegable: se enciende y se apaga, y filtra junto con la busqueda y el resto.
	_filter_fav_btn = Button.new()
	_filter_fav_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_fav_btn.custom_minimum_size = Vector2(146, 32)
	_filter_fav_btn.clip_text = true
	_filter_fav_btn.focus_mode = Control.FOCUS_NONE
	_filter_fav_btn.add_theme_font_override("font", _text_font)
	_filter_fav_btn.add_theme_font_size_override("font_size", 12)
	_filter_fav_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_filter_fav_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_filter_fav_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_filter_fav_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_filter_fav_btn.pressed.connect(_toggle_favorites_filter)
	popup_col.add_child(_filter_fav_btn)

	# Related cards, Master Duel style: narrow the bag to the cards whose text names the card in
	# the left panel. Same row shape as the favorites toggle; pressing it again puts the bag back.
	_related_btn = Button.new()
	_related_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_related_btn.custom_minimum_size = Vector2(146, 32)
	_related_btn.clip_text = true
	_related_btn.focus_mode = Control.FOCUS_NONE
	_related_btn.add_theme_font_override("font", _text_font)
	_related_btn.add_theme_font_size_override("font_size", 12)
	_related_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86, 1.0))
	_related_btn.add_theme_stylebox_override("normal", _filter_opt_normal_style)
	_related_btn.add_theme_stylebox_override("hover", _filter_opt_hover_style)
	_related_btn.add_theme_stylebox_override("pressed", _filter_opt_active_style)
	_related_btn.pressed.connect(_toggle_related_view)
	popup_col.add_child(_related_btn)

	_popup_reset = Button.new()
	_popup_reset.text = "إعادة" if is_arabic else ("Reset" if Assets.lang != "s" else "Limpiar")
	_popup_reset.custom_minimum_size = Vector2(68, 32)
	_popup_reset.focus_mode = Control.FOCUS_NONE
	_popup_reset.add_theme_font_override("font", _trunk_name_font)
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
	add_child(_search_popup)

	var dropdown_box: StyleBoxFlat = popup_box.duplicate() as StyleBoxFlat
	dropdown_box.bg_color = Color(0.05, 0.07, 0.13, 0.98)
	dropdown_box.content_margin_left = 10
	dropdown_box.content_margin_right = 10
	dropdown_box.content_margin_top = 8
	dropdown_box.content_margin_bottom = 10
	_filter_dropdown_panel = PanelContainer.new()
	_filter_dropdown_panel.position = Vector2(226, 176)
	_filter_dropdown_panel.custom_minimum_size = Vector2(436, 0)
	_filter_dropdown_panel.size = Vector2(436, 188)
	_filter_dropdown_panel.z_index = 2650
	_filter_dropdown_panel.visible = false
	_filter_dropdown_panel.add_theme_stylebox_override("panel", dropdown_box)
	var dropdown_col := VBoxContainer.new()
	dropdown_col.add_theme_constant_override("separation", 6)
	_filter_dropdown_panel.add_child(dropdown_col)
	_filter_dropdown_title = Label.new()
	_filter_dropdown_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_filter_dropdown_title.add_theme_font_override("font", _trunk_name_font)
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
		_create_filter_option_button()
	add_child(_filter_dropdown_panel)
	_update_filter_button_labels()
	_update_search_button_label()


func _create_filter_option_button() -> Button:
	var idx: int = _filter_option_buttons.size()
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(198, 34)
	btn.clip_text = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", _text_font)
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
	var base := "بحث وفلترة" if is_arabic else ("Buscar y filtrar" if Assets.lang == "s" else "Search & Filter")
	var active := not _search_query.is_empty() or not _filter_attr_multi.is_empty() or not _filter_type_multi.is_empty() or not _filter_sub_multi.is_empty() or not _filter_race_multi.is_empty() or _filter_attr != "all" or _filter_type != "all" or _filter_sub != "all" or _filter_race != "all" or _fav_only or _related_on
	_search_btn.text = ("%s (%d)" % [base, _view.size()]) if active else base
	_update_related_button()


## The related toggle carries the count while the bag is narrowed, and greys out when there is no
## card in the panel to ask about.
func _update_related_button() -> void:
	if _related_btn == null:
		return
	var is_arabic := Assets.lang == "a"
	var base := "مرتبطة" if is_arabic else ("Relacionadas" if Assets.lang == "s" else "Related")
	_related_btn.text = ("%s (%d)" % [base, _view.size()]) if _related_on else base
	_related_btn.disabled = _detail_card.is_empty() and not _related_on
	_related_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0) if _related_on else Color(0.98, 0.95, 0.86, 1.0))


## Pressed with no related view open: the bag becomes the cards that name the card in the left
## panel. Pressed while it is open: the whole bag comes back.
func _toggle_related_view() -> void:
	if _related_on:
		_clear_related()
		return
	if _detail_card.is_empty():
		return
	var related: Array[Dictionary] = CardDB.related_cards(_detail_card)
	_related_ids.clear()
	for other: Dictionary in related:
		_related_ids[int(other.get("internal_id", 0))] = true
	_related_on = true
	_related_anchor = int(_detail_card.get("internal_id", 0))
	# The related view is its own answer: search text and filters go neutral so the count on the
	# button is the related set and not a leftover query narrowing it.
	_search_query = ""
	if _search_edit != null:
		_search_edit.text = ""
	if _popup_edit != null:
		_popup_edit.text = ""
	_filter_attr = "all"
	_filter_type = "all"
	_filter_sub = "all"
	_filter_race = "all"
	_filter_attr_multi.clear()
	_filter_type_multi.clear()
	_filter_sub_multi.clear()
	_filter_race_multi.clear()
	_fav_only = false
	_update_filter_button_labels()
	_refresh_filtered_view()
	_update_search_button_label()


func _clear_related() -> void:
	if not _related_on:
		return
	_related_on = false
	_related_anchor = 0
	_related_ids.clear()
	_refresh_filtered_view()
	_update_search_button_label()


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
		"sub": return _filter_sub_multi
		"race": return _filter_race_multi
	return []


func _filter_value(mode: String) -> Variant:
	var multi := _filter_multi(mode)
	if not multi.is_empty():
		return multi
	match mode:
		"attr": return _filter_attr
		"type": return _filter_type
		"sub": return _filter_sub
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
	if _filter_sub_btn != null:
		var sub_open: bool = dropdown_open and _filter_dropdown_mode == "sub"
		var sub_arrow: String = "▴" if sub_open else "▾"
		var sub_label: String = _filter_button_text(CardDB.subtype_filter_options(Assets.lang), _filter_sub, _filter_sub_multi)
		_filter_sub_btn.text = ("%s  %s" % [sub_arrow, sub_label]) if is_arabic else ("%s  %s" % [sub_label, sub_arrow])
		var sub_style: StyleBoxFlat = _filter_opt_active_style if (not _filter_sub_multi.is_empty() or _filter_sub != "all" or sub_open) else _filter_opt_normal_style
		_filter_sub_btn.add_theme_stylebox_override("normal", sub_style)
	if _filter_race_btn != null:
		var race_open: bool = dropdown_open and _filter_dropdown_mode == "race"
		var race_arrow: String = "▴" if race_open else "▾"
		var race_label: String = _filter_button_text(CardDB.race_filter_options(Assets.lang), _filter_race, _filter_race_multi)
		_filter_race_btn.text = ("%s  %s" % [race_arrow, race_label]) if is_arabic else ("%s  %s" % [race_label, race_arrow])
		var race_style: StyleBoxFlat = _filter_opt_active_style if (not _filter_race_multi.is_empty() or _filter_race != "all" or race_open) else _filter_opt_normal_style
		_filter_race_btn.add_theme_stylebox_override("normal", race_style)
	if _filter_fav_btn != null:
		var fav_label: String = "المفضلة" if is_arabic else ("Favoritos" if Assets.lang == "s" else "Favourites")
		_filter_fav_btn.text = "%s  %s (%d)" % ["★" if _fav_only else "☆", fav_label, SaveData.favorite_count(SaveData.FAVORITE_CARD, "")]
		_filter_fav_btn.add_theme_stylebox_override("normal", _filter_opt_active_style if _fav_only else _filter_opt_normal_style)
		_filter_fav_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62, 1.0) if _fav_only else Color(0.98, 0.95, 0.86, 1.0))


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
	elif mode == "sub":
		options = CardDB.subtype_filter_options(Assets.lang)
		current_id = _filter_sub
	elif mode == "race":
		options = CardDB.race_filter_options(Assets.lang)
		current_id = _filter_race
	var selected_ids := _filter_multi(mode)
	if _filter_dropdown_title != null:
		if mode == "attr":
			_filter_dropdown_title.text = "اختر السمة" if is_arabic else ("Seleccionar atributo" if Assets.lang == "s" else "Select Attribute")
		elif mode == "sub":
			_filter_dropdown_title.text = "اختر نوع السحر / الفخ" if is_arabic else ("Seleccionar tipo de Mágica/Trampa" if Assets.lang == "s" else "Select Spell / Trap Type")
		elif mode == "race":
			_filter_dropdown_title.text = "اختر نوع الوحش" if is_arabic else ("Seleccionar tipo de monstruo" if Assets.lang == "s" else "Select Monster Type")
		else:
			_filter_dropdown_title.text = "اختر النوع" if is_arabic else ("Seleccionar tipo" if Assets.lang == "s" else "Select Card Type")
	while _filter_option_buttons.size() < options.size():
		_create_filter_option_button()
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
		"sub": _filter_sub = "all" if selected.is_empty() else (selected.back() if opt_id != "all" else "all")
		"race": _filter_race = "all" if selected.is_empty() else (selected.back() if opt_id != "all" else "all")
	return selected


func _type_allows_race(type_id: String) -> bool:
	return type_id in ["monster", "normal", "effect", "fusion", "ritual", "flip"]


func _prune_incompatible_subtypes() -> void:
	var type_ids := _selected_filter_ids("type")
	if type_ids.is_empty():
		return
	var compatible: Array[String] = []
	for sub_id: String in _filter_sub_multi:
		var category := sub_id.get_slice(":", 0)
		if type_ids.has(category):
			compatible.append(sub_id)
	_filter_sub_multi = compatible
	if _filter_sub_multi.is_empty():
		_filter_sub = "all"
	elif not _filter_sub_multi.has(_filter_sub):
		_filter_sub = _filter_sub_multi.back()


func _clear_race_filter() -> void:
	_filter_race = "all"
	_filter_race_multi.clear()


func _clear_subtype_filter() -> void:
	_filter_sub = "all"
	_filter_sub_multi.clear()


func _select_filter_option(opt_id: String) -> void:
	var mode: String = _filter_dropdown_mode
	if mode == "attr":
		var attrs := _toggle_filter_selection(mode, opt_id)
		if not attrs.is_empty() and _filter in ["spell", "trap"]:
			_filter = "all"
	elif mode == "type":
		var types := _toggle_filter_selection(mode, opt_id)
		if not types.is_empty() and _filter != "all":
			_filter = "all"
		_prune_incompatible_subtypes()
		if not types.is_empty():
			var allows_race := false
			for type_id: String in types:
				if _type_allows_race(type_id):
					allows_race = true
					break
			if not allows_race:
				_clear_race_filter()
	elif mode == "sub":
		var subs := _toggle_filter_selection(mode, opt_id)
		if not subs.is_empty():
			_filter_type = "all"
			_filter_type_multi.clear()
			_clear_race_filter()
			if _filter != "all":
				_filter = "all"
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
			_clear_subtype_filter()
			if _filter in ["spell", "trap"]:
				_filter = "all"
	else:
		return
	_open_filter_dropdown(mode)
	_refresh_filtered_view()
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


func _toggle_search_popup() -> void:
	if _search_popup != null and _search_popup.visible:
		_close_search_popup()
	else:
		_open_search_popup()


func _refresh_filtered_view() -> void:
	_search_selected_id = -1
	_search_selected_key = 0
	_apply_view()
	_trunk_scroll = 0
	_trunk_cursor = 0
	if _trunk_bar != null:
		_trunk_bar.set_range(_view.size() - TRUNK_ROWS)
		_trunk_bar.set_value(0)
	if not _view.is_empty():
		_show_detail(_view[0])
	# Las caras de las filas visibles y la del panel, antes de que se dibujen: solo lo que no estaba
	# ya en cache.
	var page_ids: Array = []
	for row in _bag_rows():
		page_ids.append(int(_view[_trunk_scroll + row]["internal_id"]))
	CardDB.warm_faces(page_ids, _detail_id())


func _reset_search_and_filters() -> void:
	_filter_attr = "all"
	_filter_type = "all"
	_filter_sub = "all"
	_filter_race = "all"
	_filter_attr_multi.clear()
	_filter_type_multi.clear()
	_filter_sub_multi.clear()
	_filter_race_multi.clear()
	_fav_only = false
	_related_on = false
	_related_anchor = 0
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
	if not new_text.is_empty() and _related_on:
		_related_on = false
		_related_anchor = 0
		_related_ids.clear()
	_search_query = CardDB.normalize_search_text(new_text)
	if _search_clear != null:
		_search_clear.visible = not new_text.is_empty()
	if _popup_clear != null:
		_popup_clear.visible = not new_text.is_empty()
	_refresh_filtered_view()


func _on_search_submitted(text: String) -> void:
	_confirm_search(text)


func _confirm_search(raw_text: String) -> void:
	_sync_search_text(raw_text, _search_popup != null and _search_popup.visible)
	if _view.is_empty() and _filter != "all" and (not _search_query.is_empty() or not _filter_attr_multi.is_empty() or not _filter_type_multi.is_empty() or not _filter_sub_multi.is_empty() or not _filter_race_multi.is_empty() or _filter_attr != "all" or _filter_type != "all" or _filter_sub != "all" or _filter_race != "all"):
		for card in _trunk:
			if CardDB.matches_filters(card, _search_query, _filter_value("attr"), _filter_value("type"), _filter_value("sub"), _filter_value("race")):
				_filter = "all"
				_apply_view()
				break
	_close_search_popup()
	if not _view.is_empty():
		var matched: Dictionary = _view[0]
		var matched_id := int(matched.get("internal_id", -1))
		_clear_selection()
		_held = 0
		_trunk_scroll = 0
		_trunk_cursor = 0
		_nav_indices[2] = 0
		_focus = "trunk"
		_sel_zone = BAG
		_search_selected_id = matched_id
		_search_selected_key = _bag_key(0)
		_selected_trunk_id = matched_id
		_grab = _search_selected_key
		if _trunk_bar != null:
			_trunk_bar.set_range(_view.size() - TRUNK_ROWS)
			_trunk_bar.set_value(0)
		_show_detail(matched)
		_refresh_add_card_button()
		Audio.play_sfx("%s/voice/internal/decide.wav" % game)
	else:
		_search_selected_id = -1
		_search_selected_key = 0
		_selected_trunk_id = -1
		_refresh_add_card_button()
	_update_search_button_label()


func _open_search_popup() -> void:
	if _swap or _modal != null or _search_popup == null:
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
	_search_selected_id = -1
	_search_selected_key = 0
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
	if _swap or _modal != null:
		return false
	if _add_card_btn != null and _add_card_btn.visible:
		if _add_card_btn.get_rect().grow(6.0).has_point(scene_pos):
			if event.pressed:
				if _add_card_btn.disabled:
					Audio.play_sfx("%s/voice/internal/unable.wav" % game)
				else:
					_on_add_card_pressed()
			return true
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
		if _filter_sub_btn != null and _popup_control_rect(_filter_sub_btn).grow(4.0).has_point(scene_pos):
			if event.pressed:
				_toggle_filter_dropdown("sub")
			return true
		if _filter_type_btn != null and _popup_control_rect(_filter_type_btn).grow(4.0).has_point(scene_pos):
			if event.pressed:
				_toggle_filter_dropdown("type")
			return true
		if _filter_race_btn != null and _popup_control_rect(_filter_race_btn).grow(4.0).has_point(scene_pos):
			if event.pressed:
				_toggle_filter_dropdown("race")
			return true
		if _filter_fav_btn != null and _popup_control_rect(_filter_fav_btn).grow(4.0).has_point(scene_pos):
			if event.pressed:
				_toggle_favorites_filter()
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

# --- favoritos: la estrella de la carta grande y la pestana المفضلة del filtro --------------

## La carta que el panel esta ensenando, o -1.
func _detail_id() -> int:
	return int(_detail_card.get("internal_id", -1))


## La estrella va en la esquina superior izquierda de la carta grande (BIG_CARD_POS, 200x290).
func _fav_star_rect() -> Rect2:
	return Rect2(BIG_CARD_POS + FAV_STAR_INSET, Vector2(FAV_STAR_SIZE, FAV_STAR_SIZE))


## Solo con una carta de verdad en el panel y con el cambio de carta ya terminado: durante el giro
## la carta se estrecha hasta una linea y la estrella quedaria flotando fuera de ella.
func _fav_star_visible() -> bool:
	if _swap or _modal != null or _detail_id() < 0:
		return false
	var visual: Dictionary = _detail_flip.frame()
	return int(visual.get("width", 0)) >= 200 and int(visual.get("id", -1)) >= 0


## El Control que dibuja la estrella. Es el mismo que usa el selector de mazos: un solo dibujo y
## un solo gesto para los dos sitios. Como Control que es, su toque se queda en el (un clic que
## baja en la estrella no llega al editor), y salirse del blanco lo cancela.
func _build_fav_star() -> void:
	_fav_star = FavStarLib.new()
	_fav_star.name = "FavStar"
	_fav_star.size = Vector2(FAV_STAR_SIZE, FAV_STAR_SIZE)
	_fav_star.position = _fav_star_rect().position
	_fav_star.visible = false
	_fav_star.toggled.connect(_on_fav_star_toggled)
	add_child(_fav_star)


## La estrella sigue a la carta que se ve, y al estado guardado: no hay estado propio que pueda
## quedarse atras.
func _refresh_fav_star() -> void:
	if _fav_star == null:
		return
	var shown := _fav_star_visible()
	_fav_star.visible = shown
	_fav_star.position = _fav_star_rect().position
	if shown:
		_fav_star.on = SaveData.is_favorite(SaveData.FAVORITE_CARD, "", _detail_id())


func _on_fav_star_toggled(on: bool) -> void:
	var id := _detail_id()
	if id < 0:
		return
	SaveData.set_favorite(SaveData.FAVORITE_CARD, "", id, on)
	_update_filter_button_labels()
	if _fav_only:
		# La pestana ensena solo las marcadas: la que acaba de salir se va de la lista.
		_refresh_filtered_view()
	Audio.play_sfx("%s/voice/internal/%s.wav" % [game, "decide" if on else "cursor"])
	_last_draw_signature = ""
	queue_redraw()


func _toggle_favorites_filter() -> void:
	_fav_only = not _fav_only
	_close_filter_dropdown()
	_update_filter_button_labels()
	_refresh_filtered_view()
	_update_search_button_label()
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)
	_last_draw_signature = ""
	queue_redraw()


## Estado vacio de la pestana: palabras, no una rejilla vacia. Va sobre la columna de la bolsa,
## que es la lista que se queda sin filas.
func _draw_favorites_empty() -> void:
	var is_arabic: bool = Assets.lang == "a"
	var lines: Array = ["لا توجد", "بطاقات في", "المفضلة"] if is_arabic else (
			["Sin favoritos", "todavía"] if Assets.lang == "s" else ["No favourite", "cards yet"])
	var kx := _kaban_x() - 4.0
	var plate := Rect2(kx, 232.0, RIGHT_X[_expanded] - kx, 92.0)
	draw_rect(plate, Color(0.05, 0.07, 0.13, 0.86), true)
	draw_rect(plate, Color(0.84, 0.68, 0.34, 0.80), false, 1.5)
	var font := Assets.ui_font(700)
	var size := 12
	var step := 21.0
	var top: float = plate.position.y + 24.0
	for i in lines.size():
		var ty: float = top + float(i) * step
		draw_string(font, Vector2(plate.position.x + 1.0, ty + 1.0), str(lines[i]),
				HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, size, Color(0, 0, 0, 0.55))
		draw_string(font, Vector2(plate.position.x, ty), str(lines[i]),
				HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, size, Color(1.0, 0.96, 0.82, 1.0))


func _update_detail_scroll() -> void:
	if _detail_scroll == null: return
	var height := _detail.get_content_height()
	var target_h := maxf(_detail_clip.size.y, float(height) + 16.0)
	if absf(_detail.size.x - _detail_clip.size.x) > 0.5 or absf(_detail.size.y - target_h) > 0.5:
		_detail.size = Vector2(_detail_clip.size.x, target_h)
	if height != _detail_height:
		_detail_height = height
		_detail_scroll.set_range(height - int(_detail_clip.size.y))


func _show_detail(card: Dictionary) -> void:
	if card == _detail_card:
		_refresh_add_card_button()
		return
	if _detail_scroll != null and card != _detail_card:
		_detail.position.y = 0
		_detail_scroll.set_value(0)
		_detail_height = -1
	_detail_flip.request(int(card.get("internal_id", -1)))
	_detail_card = card
	if card.is_empty():
		_detail.text = ""
		_detail_reveal.reset("", false)
		_detail.visible_characters = 0
		_stats.text = ""
		_refresh_add_card_button()
		queue_redraw()
		return
	var c: Dictionary = TEXT_COLORS[game]
	_detail.text_direction = Control.TEXT_DIRECTION_RTL if Assets.lang == "a" else Control.TEXT_DIRECTION_AUTO
	var detail_bb = "[color=%s][b]%s[/b][/color]\n" % [c["name"], CardDB.text(card, "names").replace("[", "[lb]")]
	# 412410 solo incluye la linea de tipo para monstruos (tipo nativo1..20).
	if str(card.get("category", "")) == "monster" or Assets.lang == "a":
		detail_bb += "[color=%s]%s[/color]\n" % [c["type"], CardDB.type_text(card).replace("[", "[lb]")]
	detail_bb += "[color=%s]%s[/color]" % [c["body"], CardDB.text(card, "descriptions").replace("[", "[lb]")]
	_detail.text = detail_bb
	_detail_reveal.reset(_detail.get_parsed_text(), Assets.lang == "j")
	_detail.visible_characters = -1 if Assets.lang == "a" else 0
	_stats.text = "ATK/%4s DEF/%4s" % [CardDB.printed_stat(card, false), CardDB.printed_stat(card, true)] \
			if str(card.get("category", "")) == "monster" else ""
	SaveData.mark_seen(int(card["internal_id"]))
	_refresh_add_card_button()
	queue_redraw()


# --- geometria -------------------------------------------------------------------------

func _kaban_x() -> float:
	return KABAN_X[false] + _bag_shift()


## DAT_005af83c: 0 con la bolsa plegada, -100 desplegada.
func _bag_shift() -> int:
	return -(mini(128, _bag_progress) * 100 / 128)


## Y4538a0/Ka455350: 11 ticks completos; el desplazamiento acaba al sexto.
func _advance_bag() -> void:
	if _bag_direction == 0:
		return
	_bag_progress = clampi(_bag_progress + (25 if _bag_direction == 1 else -25), 0, 256)
	if _bag_progress in [0, 256]:
		_bag_direction = 0
	_place_trunk()


## 0x4472b0: 3 bolsa, -1 panel izquierdo, 0 principal, 1 Side, 2 Fusion. En el intercambio
## (+0x96c = 1) el limite de la bolsa no se desplaza.
func _zone_at(p: Vector2) -> int:
	var x := int(p.x)
	var y := int(p.y)
	if x > ZONE_BAG_X + (0 if _swap else _bag_shift()):
		return BAG
	if x < ZONE_LEFT:
		return -1
	if _online and y >= ZONE_MAIN_Y and y < ZONE_SIDE_Y:
		# Dike online: no hay zona de side, asi que esa banda no es zona de nada. Devolver -1 la deja
		# inerte: ni se coge ni se suelta una carta donde nadie la lee.
		return -1
	if y < ZONE_MAIN_Y:
		return 0
	return 1 if y < ZONE_SIDE_Y else 2


## Paso horizontal y vertical de una zona y cartas por fila (Y44b3e0 guarda estas en +0x1d4
## para la zona principal: hueco / paso + 1).
func _row_layout(zone: String) -> Dictionary:
	var z: Array = DECK_ZONES.get(game, DECK_ZONES["yugi"])[zone]
	var count: int = maxi(1, _deck[zone].size())
	# 45b6e0 +4a50: el margen derecho pasa a-100 al desplegar (las tres zonas).
	var gap: int = z[2] - z[0] - CARD_W - (100 if _expanded and not _swap else 0)
	var rows: int = z[4]
	var pitch: int
	if count <= z[5]:
		pitch = (CARD_W / 2 + gap) / 10
	elif game == "joey":
		pitch = gap / maxi(1, (count - 1) / rows)
	else:
		pitch = gap * rows / count
	pitch = maxi(1, pitch)
	var row_pitch: int = 0 if rows == 1 else ((rows - 1) / 2 + z[3] - z[1] - CARD_H) / (rows - 1)
	return {"pitch": pitch, "row_pitch": row_pitch, "per_row": gap / pitch + 1, "gap": gap}


## Esquina superior izquierda de destino de la carta index de la zona (44b3e0).
func _deck_card_pos(zone: String, index: int) -> Vector2:
	var z: Array = DECK_ZONES.get(game, DECK_ZONES["yugi"])[zone]
	var l := _row_layout(zone)
	var per_row: int = l["per_row"]
	return Vector2(z[0] + (index % per_row) * int(l["pitch"]), z[1] + (index / per_row) * int(l["row_pitch"]))


## +0x1d4: cartas por fila del mazo principal.
func _per_row() -> int:
	return _row_layout("main")["per_row"]


## Recoloca las cartas (44b8c0 -> 44b3e0): las que cambian de sitio se deslizan.
func _relayout(instant := false) -> void:
	_sync_uids()
	for zone in ZONES:
		var uids: Array = _uids[zone]
		for i in uids.size():
			var uid: int = uids[i]
			var to := _deck_card_pos(zone, i) + Vector2(CARD_W / 2, CARD_H / 2)
			if instant or not _pos.has(uid):
				_pos[uid] = to
				_anim.erase(uid)
			elif _anim.has(uid):
				if _anim[uid]["to"] != to:
					_anim[uid] = {"from": _pos[uid], "to": to, "v": 0}
			elif _pos[uid] != to:
				_anim[uid] = {"from": _pos[uid], "to": to, "v": 0}


## 4474a0 estado 0: +0x20 por tick hasta 0x100 con T[v/2 - 0x80] (coseno, 5325a0).
func _advance_anims() -> void:
	_animating = false
	for uid in _anim.keys():
		var a: Dictionary = _anim[uid]
		if a.has("mode"):
			CardMotion.tick(a)
			_pos[uid] = a.center
			if a.done and a.mode == 1:
				_anim.erase(uid)
			_animating = _animating or not a.done
			continue
		a["v"] += 0x20
		# 4474a0/4484f0/46b090 comparan la posicion del tick anterior.
		# Un salto corto puede llegar por truncado antes del octavo tick.
		if a["v"] >= 0x100 or _pos[uid] == a["to"]:
			_pos[uid] = a["to"]
			_anim.erase(uid)
		else:
			_pos[uid] = DuelVisualMath.interpolate_fx(a["from"], a["to"],
					DuelVisualMath.cos_fx(int(a["v"]) / 2 - 0x80))
			_animating = true
	for i in range(_bag_flights.size() - 1, -1, -1):
		var flight: Dictionary = _bag_flights[i]
		flight.v += 0x20
		if flight.v >= 0x100:
			_bag_flights.remove_at(i)
		else:
			flight.center = DuelVisualMath.interpolate_fx(flight.from, Vector2(900, 300),
				DuelVisualMath.cos_fx(int(flight.v) / 2 - 0x80))
		_animating = true


func _card_center(z: int, index: int) -> Vector2:
	var uid: int = _uids[ZONES[z]][index]
	return _pos.get(uid, _deck_card_pos(ZONES[z], index) + Vector2(CARD_W / 2, CARD_H / 2))


## Centro de la fila r de la bolsa.
func _bag_center(row: int) -> Vector2:
	var origin := Vector2(691, 40) if game == "joey" else Vector2(BAG_X, BAG_Y)
	return origin + Vector2(_bag_shift() + CARD_W / 2, row * _trunk_pitch() + CARD_H / 2)

func _trunk_pitch() -> int:
	# Joey usaba 55 (su kaban es 1 px mas corto). Con la miniatura a 72 de alto las dos tienen
	# que ser la misma: el icono de limite y la fila dibujan con este numero.
	return TRUNK_PITCH


func _trunk_pos(row: int) -> Vector2:
	return _bag_center(row) - Vector2(CARD_W / 2, CARD_H / 2)


## 44c6a0: caja completa centrada en el mazo; en la bolsa el 70 % desde arriba a la izquierda.
func _hit_box(z: int, center: Vector2) -> Rect2:
	var corner := center - Vector2(CARD_W / 2, CARD_H / 2)
	if z == BAG:
		return Rect2(corner, THUMB)
	return Rect2(corner, Vector2(CARD_W, CARD_H))


func _bag_rows() -> int:
	return 0 if _swap else clampi(_view.size() - _trunk_scroll, 0, TRUNK_ROWS)


func _bag_key(row: int) -> int:
	return -(int(_view[_trunk_scroll + row]["internal_id"]) + 1)


## Carta bajo el puntero: se recorren las zonas 0..3 en orden y gana la ultima que choca
## (bucle de 45a7d0).
func _hit_at(p: Vector2) -> Dictionary:
	var hit := {}
	for z in 3:
		for i in _deck[ZONES[z]].size():
			var uid: int = _uids[ZONES[z]][i]
			if _anim.has(uid) and not _anim[uid].get("done", false): continue # 44c6a0 rechaza actividad.
			if _hit_box(z, _card_center(z, i)).has_point(p):
				hit = {"key": _uids[ZONES[z]][i], "zone": z, "index": i}
	for r in _bag_rows():
		# 4474a0 con contador256 proyecta target+shift a +60 antes del choque44c6a0.
		if _hit_box(BAG, _bag_center(r)).has_point(p):
			hit = {"key": _bag_key(r), "zone": BAG, "index": r}
	return hit


func _key_id(key: int) -> int:
	if key < 0:
		return -key - 1
	for z in ZONES:
		var i: int = _uids[z].find(key)
		if i != -1:
			return _deck[z][i]
	return -1


func _key_zone(key: int) -> int:
	if key < 0:
		return BAG
	for z in 3:
		if _uids[ZONES[z]].has(key):
			return z
	return -1


## Botones con su rectangulo en pantalla e imagenes On/Push.
func _buttons() -> Dictionary:
	var out := {}
	if _swap:
		var l: Layout = _script("btn_back")
		var swap_on: Texture2D = _tex(l.resource(0)) if l != null and l.items.size() > 0 else null
		var swap_push: Texture2D = _tex(l.resource(1)) if l != null and l.items.size() > 1 else swap_on
		var swap_pos: Vector2 = Vector2(l.position(0)) if l != null and l.items.size() > 0 else Vector2.ZERO
		out["btn_back"] = {"rect": Rect2(swap_pos, swap_on.get_size() if swap_on != null else Vector2.ZERO),
				"on": swap_on, "push": swap_push}
		var arrow := _script_tex("kaban_swap", 2)
		if arrow != null:
			out["swap_arrow"] = {"rect": Rect2(SWAP_ARROW_EDGE[game] - Vector2(arrow.get_width(), 0), arrow.get_size()),
					"on": null, "push": null}
		return out
	for name in ["btn_back", "btn_load", "btn_save"]:
		var l: Layout = _script(name)
		var btn_on: Texture2D = _tex(l.resource(0)) if l != null and l.items.size() > 0 else null
		var btn_push: Texture2D = _tex(l.resource(1)) if l != null and l.items.size() > 1 else btn_on
		var btn_pos: Vector2 = Vector2(l.position(0)) if l != null and l.items.size() > 0 else Vector2.ZERO
		out[name] = {"rect": Rect2(btn_pos, btn_on.get_size() if btn_on != null else Vector2.ZERO),
				"on": btn_on, "push": btn_push}
	if _bag_progress != 0:
		for i in FILTER_BUTTONS.size():
			var control_y := -40 + maxi(0, _bag_progress - 128) * 40 / 128
			var native_pos: Vector2 = FILTER_BUTTON_POS[game][i] + Vector2(100 + _bag_shift(), control_y)
			out[FILTER_BUTTONS[i]] = _cap_button(FILTER_BUTTONS[i], native_pos)
	var win := _script_tex("kbtn_win", 0)
	# Y453b17, Ka4555c7, Jo46d197: el boton tiene su propio origen por variante.
	var win_offset: Vector2 = {"yugi": Vector2(0, 1), "kaiba": Vector2(4, 4), "joey": Vector2(4, 8)}[game]
	out["kbtn_win"] = {"rect": Rect2(Vector2(_kaban_x(), 0) + win_offset, win.get_size() if win != null else Vector2.ZERO), "on": win,
			"push": _script_tex("kbtn_win", 1)}
	if _bag_progress != 0:
		var control_y := -40 + maxi(0, _bag_progress - 128) * 40 / 128
		out["filter_label"] = {"rect": Rect2(_kaban_x() + 46, 4 + control_y, 90, 22), "on": null, "push": null}
		out["sort"] = {"rect": Rect2(_kaban_x() + 146, control_y, 30, 31), "on": null, "push": null}
	return out


func _cap_button(script: String, pos: Vector2) -> Dictionary:
	var on := _script_tex(script, 0)
	return {"rect": Rect2(pos, on.get_size() if on != null else Vector2.ZERO), "on": on, "push": _script_tex(script, 1)}


# --- dibujo -----------------------------------------------------------------------------

func _draw() -> void:
	if _swap:
		_draw_swap()
		return
	_draw_counters()
	_draw_trunk_header()
	# sin carta senalada, el reverso (card_ura)
	_draw_detail_card()
	var buttons := _buttons()
	for name in buttons:
		var b: Dictionary = buttons[name]
		var active := _filter_of_button(name) == _filter and _filter != "all"
		var tex: Texture2D = b["push"] if (_pressed == name or active) else (b["on"] if _hover == name else null)
		if tex != null:
			draw_texture(tex, b["rect"].position)
	if Assets.lang == "a":
		_draw_ar_labels(buttons)
		_draw_ar_title()
	_draw_top(self)
	_draw_rect_selection()


## Arabic labels over the baked English art of the header controls (رجوع / استيراد / تصدير).
## The plaque covers the word only: the frame, the arrows and the medallions stay visible.
## Hit areas are untouched, because this only draws; it adds no control.
const AR_BTN_LABEL := {"btn_back": "رجوع", "btn_load": "استيراد", "btn_save": "تصدير"}
const AR_BTN_INNER := {
	"btn_back": Rect2(0.22, 0.20, 0.56, 0.58),
	"btn_load": Rect2(0.09, 0.14, 0.82, 0.72),
	"btn_save": Rect2(0.09, 0.14, 0.82, 0.72),
}


func _draw_ar_labels(buttons: Dictionary) -> void:
	for name in AR_BTN_INNER:
		if not buttons.has(name):
			continue
		var r: Rect2 = buttons[name]["rect"]
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var f: Rect2 = AR_BTN_INNER[name]
		var box := Rect2(r.position + Vector2(r.size.x * f.position.x, r.size.y * f.position.y),
				Vector2(r.size.x * f.size.x, r.size.y * f.size.y))
		_ar_plaque(box, AR_BTN_LABEL[name], clampi(int(box.size.y * 0.66), 10, 17))


func _ar_plaque(r: Rect2, label: String, size: int) -> void:
	_ar_plaque_tinted(r, label, size, Color(0.06, 0.09, 0.16), Color(1, 0.96, 0.80),
			Color(0.58, 0.48, 0.24, 0.72))


func _ar_plaque_tinted(r: Rect2, label: String, size: int, fill: Color, ink: Color,
		border: Color) -> void:
	draw_rect(r, fill, true)
	draw_rect(r, border, false, 1.5)
	var font := Assets.ui_font(700)
	var ty: float = r.position.y + (r.size.y + font.get_ascent(size) - font.get_descent(size)) / 2.0
	# Shadow opposite to the ink: light text on a dark plaque, dark text on a light one.
	var shadow := Color(1, 1, 1, 0.30) if ink.get_luminance() < 0.35 else Color(0, 0, 0, 0.55)
	draw_string(font, Vector2(r.position.x + 1, ty + 1), label, HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x, size, shadow)
	draw_string(font, Vector2(r.position.x, ty), label, HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x, size, ink)


## Baked "DECK CONSTRUCTION" title of the editor. Yugi and joey end up with the Arabic search box
## over it; kaiba's plate is taller than that box, so the English word stays on screen in an Arabic
## UI. Cover the word with the skin's own plate colour and print the Arabic title in its place.
## Ratios of the window, measured on kaiba at 720x1280: the word sits at (10,43)-(187,78) inside a
## plate that runs (8,26)-(190,88). Drawing only: no Control is added and no hit area moves.
const AR_TITLE_BAND := {"kaiba": Rect2(0.0111, 0.0203, 0.2556, 0.0500)}
const AR_TITLE_LABEL := "بناء الديك"


func _draw_ar_title() -> void:
	if not AR_TITLE_BAND.has(game):
		return
	var f: Rect2 = AR_TITLE_BAND[game]
	var vs := get_viewport_rect().size
	var box := Rect2(vs.x * f.position.x, vs.y * f.position.y,
			vs.x * f.size.x, vs.y * f.size.y)
	# The plate is brushed metal, not a flat swatch: a shallow vertical gradient plus a hairline
	# inset keeps the cover reading as part of the plate instead of a rectangle pasted on it.
	var light := Color(0.953, 0.988, 1.000)
	var dark := Color(0.906, 0.941, 0.980)
	var strips := 12
	for i in strips:
		var t := float(i) / float(strips - 1)
		var strip := Rect2(box.position.x, box.position.y + box.size.y * float(i) / float(strips),
				box.size.x, box.size.y / float(strips) + 1.0)
		draw_rect(strip, light.lerp(dark, t), true)
	draw_rect(box.grow(-1.0), Color(0.686, 0.714, 0.765, 0.85), false, 1.0)
	_ar_plaque_tinted(box, AR_TITLE_LABEL, clampi(int(box.size.y * 0.62), 11, 20),
			Color(0, 0, 0, 0), Color(0.20, 0.21, 0.24), Color(0.55, 0.58, 0.64, 0.85))


## Y44ed00/44ed90, Ka450150/4501e0 y Jo476d20/476db0: la flecha refleja
## el balance de cartas movidas, independiente de la carta senalada.
func _swap_balance() -> int:
	return _deck["main"].size() - _swap_initial_main

func _swap_valid() -> bool:
	return _swap_balance() == 0

func _swap_arrow_index() -> int:
	var balance := _swap_balance()
	if game == "joey" and balance == 0: return -1 # 476e80 omite superficie nueva.
	return 2 if balance > 0 else 4 if balance < 0 else 3

func _draw_swap() -> void:
	_draw_deck(self)
	_draw_counters()
	if not _detail_card.is_empty():
		_draw_detail_card()
	var buttons := _buttons()
	var back: Dictionary = buttons["btn_back"]
	var tex: Texture2D = back["push"] if _pressed == "btn_back" else (back["on"] if _hover == "btn_back" else null)
	if tex != null:
		draw_texture(tex, back["rect"].position)
	if Assets.lang == "a":
		_draw_ar_labels(buttons)
	var index := _swap_arrow_index()
	if game in ["kaiba", "joey"]:
		_draw_swap_composition(self)
	elif game == "yugi":
		# La flecha de intercambio es un fotograma del pack (kaban_swap, entrada 2). Sin el no hay
		# composicion que dibujar; sin esta guarda cada fotograma levantaba
		# "Cannot call method 'get_width' on a null value" en la linea de get_width.
		var arrow_frame := _script_tex("kaban_swap", 2)
		if arrow_frame != null:
			var width := arrow_frame.get_width()
			var blend: NativeBlend = _swap_transition.blend
			for layer in _swap_transition.layers(game, width):
				var key := [_swap_transition.generation, layer.slot]
				if layer.get("kind", "") == "alpha":
					draw_rect(Rect2(layer.position, arrow_frame.get_size()), Color(0, 0, 0, float(layer.alpha) / 255.0))
					continue
				if layer.get("kind", "") == "number":
					var strip := _tex(_script("font").resource(layer.index))
					if strip == null: continue
					var pitch := 23 if layer.index == 12 else 21
					draw_texture_rect_region(strip, Rect2(layer.position, Vector2(pitch, strip.get_height())), Rect2((layer.value - 1) * pitch, 0, pitch, strip.get_height()))
					continue
				draw_texture(_script_tex("kaban_swap", layer.index), blend.at(key + ["p"], layer.position),
					Color(1, 1, 1, blend.at(key + ["a"], float(layer.alpha)) / 255.0))
	elif index >= 0:
		draw_texture(_script_tex("kaban_swap", index), buttons["swap_arrow"]["rect"].position)
	_draw_top(self)
	_draw_rect_selection()


func _draw_swap_composition(canvas: CanvasItem) -> void:
	# Kaiba y Joey pasan por aqui con la misma entrada 2 de kaban_swap: sin el fotograma no hay
	# composicion, y sin esta guarda cada fotograma levantaba el mismo error de null.
	var frame := _script_tex("kaban_swap", 2)
	if frame == null:
		return
	var width := frame.get_width()
	var commands: Array = _swap_transition.composition(game, width)
	for command: Dictionary in commands:
		if game == "kaiba" and command.kind == "number": continue
		var at: Vector2 = _swap_transition.blend.at([_swap_transition.generation, command.key], command.position)
		var tint := Color(1, 1, 1, float(command.alpha)/255.0)
		if command.kind == "number":
			var strip := _tex(_script("font").resource(12))
			if strip == null: continue
			var pitch := int(command.pitch)
			canvas.draw_texture_rect_region(strip, Rect2(at, Vector2(pitch, strip.get_height())),
				Rect2((int(command.value)-1)*pitch, 0, pitch, strip.get_height()), tint)
			continue
		var texture := _script_tex("kaban_swap", int(command.index))
		if texture == null: continue
		if game == "kaiba" and command.has("group"):
			var numbers: Array = commands.filter(func(op: Dictionary) -> bool: return op.kind == "number" and op.group == command.group)
			if not numbers.is_empty():
				var number: Dictionary = numbers[0]
				var cache_key := Vector2i(int(command.index), int(number.value))
				if not _swap_surface_cache.has(cache_key):
					# El original compone cifra y fondo ANTES de aplicar el alfa de superficie.
					var image := texture.get_image()
					image.convert(Image.FORMAT_RGBA8)
					var strip_tex := _tex(_script("font").resource(12))
					if strip_tex == null: continue
					var strip := strip_tex.get_image()
					strip.convert(Image.FORMAT_RGBA8)
					image.blend_rect(strip, Rect2i((int(number.value)-1)*24, 0, 24, strip.get_height()), Vector2i(number.position-command.position))
					_swap_surface_cache[cache_key] = ImageTexture.create_from_image(image)
				texture = _swap_surface_cache[cache_key]
		var bounds: Array = command.get("rect", [])
		if bounds.is_empty(): canvas.draw_texture(texture, at, tint)
		else:
			var region := Rect2(int(bounds[0]), int(bounds[1]), int(bounds[2])-int(bounds[0]), int(bounds[3])-int(bounds[1]))
			var clipped := region.intersection(Rect2(Vector2.ZERO, texture.get_size()))
			if clipped.has_area():
				canvas.draw_texture_rect_region(texture, Rect2(at+clipped.position-region.position, clipped.size), clipped, tint)


func _draw_detail_card() -> void:
	var visual: Dictionary = _detail_flip.frame()
	if visual.width <= 0: return
	draw_texture_rect(CardDB.card_texture(int(visual.id)),
		Rect2(visual.x, BIG_CARD_POS.y, visual.width, 290), false,
		Color(1, 1, 1, float(visual.alpha) / 255.0))


func _filter_of_button(name: String) -> String:
	return {"kbtn_all": "all", "kbtn_nor": "normal", "kbtn_eff": "effect", "kbtn_fus": "fusion",
		"kbtn_mag": "spell", "kbtn_trp": "trap", "kbtn_rit": "ritual"}.get(name, "")


## Recurso k de kabegami.txt: 2-5 waku_l_4..1, 6-9 wakug_l, 10-13 waku_s, 14-17 wakug_s.
func _waku(k: int) -> Texture2D:
	var kinds := ["waku_l", "wakug_l", "waku_s", "wakug_s"]
	return _tex("kabegami/%s_%d.bmp" % [kinds[clampi((k - 2) / 4, 0, 3)], 4 - (k - 2) % 4])


## 44c7d0: marco de seleccion (recurso iVar1 + 2, 3 pixeles por fuera de la carta). Sin
## retener, iVar1 = 2; la carta retenida late con T[(fase & 0xff) - 0x80] * 4 (tope 3) mas
## `base`, y con `pulse` avanza la fase 0x19 (+0x124) y suma 4.
func _draw_waku(canvas: CanvasItem, center: Vector2, base: int, pulse: bool, key: int) -> void:
	var k := 2
	if key == _held or (pulse and _search_selected_id >= 0 and _key_id(key) == _search_selected_id):
		if pulse:
			_pulse_phase += 0x19
			base += 4
		var p := mini(3, (DuelVisualMath.cos_fx((_pulse_phase & 0xff) - 0x80) << 2) >> 16)
		k = p + base
	var tex := _waku(k + 2)
	if tex != null:
		canvas.draw_texture(tex, center - Vector2(CARD_W / 2, CARD_H / 2) - Vector2(3, 3))


## Prioridad de dibujo (+0xc, 4474a0): mazo 1..n, las marcadas o agarradas 1999 si hay
## carta retenida, bolsa 2004.. y lo arrastrado +3000 en raton + desfase (44c8a0).
func _deck_entries() -> Dictionary:
	var low := []
	var mid := []
	var top := []
	for z in 3:
		for i in _deck[ZONES[z]].size():
			var key: int = _uids[ZONES[z]][i]
			var entry := {"key": key, "zone": z, "id": _deck[ZONES[z]][i]}
			if _is_moved(key) and _dragging:
				entry["center"] = _mouse + _offsets.get(key, Vector2.ZERO)
				top.append(entry)
				continue
			entry["center"] = _blend.at(key, _card_center(z, i))
			if _is_moved(key):
				if _held != 0:
					mid.append(entry)
					continue
			low.append(entry)
	return {"low": low, "mid": mid, "top": top}


## Cartas del mazo bajo la bolsa (en _deck_layer, o en el propio nodo en el intercambio).
func _draw_deck(canvas: CanvasItem) -> void:
	var e := _deck_entries()
	for entry in e["low"] + e["mid"]:
		_draw_deck_card(canvas, entry)



## Bolsa y, encima de todo, lo que se arrastra.
func _draw_top(canvas: CanvasItem) -> void:
	var top: Array = _deck_entries()["top"]
	if not _swap:
		_draw_trunk(top)
		_draw_trunk_limits(canvas)
	for e in top:
		if e["zone"] == BAG:
			_draw_bag_card(e, false)
		else:
			_draw_deck_card(canvas, e)
	for flight in _bag_flights:
		canvas.draw_texture(CardDB.card_texture(flight.id, true, true),
			_blend.at(["bag_flight", flight.uid], flight.center) - Vector2(CARD_W / 2, CARD_H / 2))


func _draw_deck_card(canvas: CanvasItem, e: Dictionary) -> void:
	var center: Vector2 = e["center"]
	var motion: Dictionary = _anim.get(e.key, {})
	if motion.get("mode", 0) == 2:
		canvas.draw_set_transform(center, int(motion.draw_rotation) * PI / 256.0,
			Vector2.ONE * float(motion.scale) / 65536.0)
		canvas.draw_texture(CardDB.card_texture(e["id"], true, true), -Vector2(CARD_W / 2, CARD_H / 2))
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var tex: Texture2D = CardDB.card_texture(e["id"], true, true)
	if Assets.card_defer_pending():
		tex = Assets.texture("common/mini/card_ura.png")
	canvas.draw_texture(tex, center - Vector2(CARD_W / 2, CARD_H / 2), _card_tint(e))
	if _marks.has(e["key"]):
		_draw_waku(canvas, center, 0, false, e["key"])
	elif e["key"] == _held:
		_draw_waku(canvas, center, 0, true, e["key"])
	elif _search_selected_id >= 0 and int(e["id"]) == _search_selected_id:
		_draw_waku(canvas, center, 0, true, e["key"])


## 44c8a0: base y suma0x50 antes de la carta siguiente. Las miniaturas son opacas;
## multiplicar su RGB reproduce la suma sobre si mismas y conserva la oclusion nativa.
func _card_tint(e: Dictionary) -> Color:
	if _anim.has(e.key): return Color.WHITE
	if _search_selected_id >= 0 and int(e.id) == _search_selected_id:
		var match_strength := 1.0 + 80.0 / 255.0
		return Color(match_strength, match_strength, match_strength, 1)
	if not (_marks.has(e.key) or e.key == _grab): return Color.WHITE
	if e.zone == BAG and (_remaining(e.id) <= 0 or e.key != _grab): return Color.WHITE
	var strength := 1.0 + 80.0 / 255.0
	return Color(strength, strength, strength, 1)


## Fila de la bolsa o carta arrastrada desde ella, al 70 %.
func _draw_bag_card(e: Dictionary, faded: bool) -> void:
	var center: Vector2 = e["center"]
	var id: int = e["id"]
	draw_texture_rect(CardDB.card_texture(id, true, true), Rect2(center - Vector2(CARD_W / 2, CARD_H / 2), THUMB),
			false, FADED if faded else _card_tint(e))
	if faded:
		if _marks.has(e["key"]):
			_draw_waku(self, center, 8, true, e["key"])
		elif _search_selected_id >= 0 and e["key"] == _search_selected_key:
			_draw_waku(self, center, 8, true, e["key"])
		elif _selected_trunk_id > 0 and id == _selected_trunk_id:
			_draw_waku(self, center, 8, false, e["key"])
	elif e["key"] == _held:
		_draw_waku(self, center, 8, true, e["key"])
	elif _search_selected_id >= 0 and e["key"] == _search_selected_key:
		_draw_waku(self, center, 8, true, e["key"])
	elif _selected_trunk_id > 0 and id == _selected_trunk_id:
		_draw_waku(self, center, 8, false, e["key"])


func _draw_counters() -> void:
	var positions: Array = COUNTER_TOP[game]
	var groups := [0, 0, 0, 0, 0]
	for id in _deck["main"]:
		var g := CardDB.group_of(CardDB.by_id(id))
		if g < groups.size():
			groups[g] += 1
	for g in groups.size():
		_font_big.draw_right(self, _counter_text(groups[g]), Vector2(positions[0], positions[1] + g * 47))
	var total: int = _deck["main"].size()
	var total_font := _font_big if total >= MAIN_MIN else _font_big_red
	total_font.draw_right(self, _counter_text(total), Vector2(positions[0], positions[2]))
	if not _online:
		_font_big.draw_right(self, _counter_text(_deck["side"].size()), Vector2(positions[0], positions[3]))
	_font_big.draw_right(self, _counter_text(_deck["fusion"].size()), Vector2(positions[0], positions[4]))

func _counter_text(value: int) -> String:
	return "%02d" % value if game == "joey" else str(value)


## Filas de la bolsa. Las que se arrastran se anaden a `dragged` (se dibujan luego, encima).
func _draw_trunk(dragged: Array) -> void:
	if _new_badge_tex == null:
		var kabegami: Layout = _script("kabegami")
		var new_idx := kabegami.index_of("kabegami/new_anime_?.bmp")
		if new_idx >= 0:
			_new_badge_tex = _tex(kabegami.resource(new_idx))
	var new_tex := _new_badge_tex
	var new_h := new_tex.get_height() / 5.0 if new_tex != null else 0.0
	var kx := _kaban_x()
	for row in _bag_rows():
		var i := _trunk_scroll + row
		var card: Dictionary = _view[i]
		var id := int(card["internal_id"])
		var key := _bag_key(row)
		var center := _bag_center(row)
		var pos := _trunk_pos(row)
		var left := _remaining(id)
		var entry := {"key": key, "zone": BAG, "id": id, "center": center}
		if _dragging and _is_moved(key):
			# 455720: queda una copia en la fila, translucida si no quedan mas copias libres
			_draw_bag_card(entry, _bag_clone.get("faded", false) if _bag_clone.get("key") == key else false)
			dragged.append({"key": key, "zone": BAG, "id": id,
					"center": _mouse + _offsets.get(key, Vector2.ZERO)})
		else:
			_draw_bag_card(entry, left <= 0)
		if left > 0:
			_font_small.draw_right(self, str(left), pos + Vector2(THUMB.x, THUMB.y - 14))
		if _bag_progress != 0:
			_draw_trunk_details(card, pos)
		elif str(card.get("category", "")) == "monster":
			# Centradas en el arte (39 + 36 = 75 en yugi/kaiba, 40 + 36 = 76 en joey), 16 px
			# entre las dos, que es la separacion que ya tenian.
			_font_stats.draw_right(self, str(int(card.get("atk", 0))), Vector2(kx + STATS_RIGHT_COLLAPSED, (68 if game == "joey" else 67) + row * _trunk_pitch()))
			_font_stats.draw_right(self, str(int(card.get("defense", 0))), Vector2(kx + STATS_RIGHT_COLLAPSED, (84 if game == "joey" else 83) + row * _trunk_pitch()))
		if not SaveData.is_seen(id) and new_tex != null:
			var state: Dictionary = _new_rows.get(row, {"frame": 0, "alpha": 0})
			var src := Rect2(0, int(state.frame) * new_h, new_tex.get_width(), new_h)
			draw_texture_rect_region(new_tex, Rect2(Vector2((688 if game == "joey" else 684) + _bag_shift(), (55 if game == "joey" else 54) + row * _trunk_pitch()), src.size),
				src, Color(1, 1, 1, float(state.alpha) / 255.0))
	if _view.is_empty() and _fav_only:
		_draw_favorites_empty()



## Bolsa desplegada: nombre, ATK/DEF, atributo, tipo y nivel (iconos de font.txt).
func _draw_trunk_details(card: Dictionary, thumb_pos: Vector2) -> void:
	# 44ce00: el cache de la bolsa empieza cuatro pixeles antes de kaban.bmp.
	var cache_x := _kaban_x() - 4
	var row_y := thumb_pos.y - (40 if game == "joey" else 39)
	var name_size := 14 if game == "joey" else 13
	var name_color: Color = TRUNK_NAME_COLOR[game]
	if game == "joey": name_color = Color8(244,0,0) if _copy_limit(int(card.get("internal_id", 0))) == 0 else Color8(255,218,71)
	# La columna de texto empieza 15 px mas a la derecha porque el arte crecio 15 (35 -> 50), y el
	# ancho baja otros 15 para que el nombre siga terminando donde terminaba (762 en yugi/kaiba).
	draw_string(_trunk_name_font, Vector2(cache_x + 67, row_y + 48 + _trunk_name_font.get_ascent(name_size)), str(CardDB.text(card, "names")),
			HORIZONTAL_ALIGNMENT_LEFT, 122 if game == "joey" else 115, name_size, name_color)
	var number_y := row_y + (67 if game == "joey" else 68)
	if str(card.get("category", "")) == "monster":
		_font_stats.draw_right(self, str(int(card.get("atk", 0))), Vector2(cache_x + 90, number_y))
		_font_stats.draw(self, "/", Vector2(cache_x + 90, number_y))
		_font_stats.draw_right(self, str(int(card.get("defense", 0))), Vector2(cache_x + 120, number_y))
	_draw_trunk_icons(self,card,thumb_pos)


## Y457ae0/4538a0, Ka4595b0/455350 y Jo46bae0/46cee0: atlas y posiciones nativos.
func _trunk_icon_ops(card: Dictionary, thumb_pos: Vector2) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _sort_properties.is_empty():
		_sort_properties = CardDB.prop_bytes_with_extras(FileAccess.get_file_as_bytes(Assets.resolve("common/bin/card_prop.bin")))
	var index := int(card.get("index", 0))
	if index * 4 + 4 > _sort_properties.size():
		return result
	var prop := _sort_properties.decode_u32(index*4)
	var kind := (prop >> 20) & 31
	var attribute := 9 if kind == 21 else 8 if kind == 22 else prop >> 29
	var subtype := (prop >> 17) & 7 if kind in [21,22] else 0
	var origin := Vector2(_kaban_x()-4, thumb_pos.y-(40 if game == "joey" else 39))
	# +15 en x: la miniatura pasa de 35 a 50 de ancho (misma razon que la columna del nombre).
	result.append({"font":7,"index":attribute-1,"pitch":16,"position":origin+Vector2(129 if game == "joey" else 127,66)})
	if kind > 0 and kind < 21:
		result.append({"font":8,"index":kind-1,"pitch":16,"position":origin+Vector2(145 if game == "joey" else 143,66)})
		result.append({"font":-1,"index":0,"pitch":19,"position":origin+Vector2(161 if game == "joey" else 159,66)})
		result.append({"font":6,"index":((prop >> 25)&15)-1,"pitch":14 if game == "yugi" else 11,"position":origin+Vector2(178,68 if game == "yugi" else 70)})
	elif subtype > 0:
		result.append({"font":9,"index":subtype-1,"pitch":16,"position":origin+Vector2(145 if game == "joey" else 143,66)})
	return result


func _draw_trunk_icons(canvas: CanvasItem, card: Dictionary, thumb_pos: Vector2) -> void:
	for op: Dictionary in _trunk_icon_ops(card,thumb_pos):
		var texture := _tex(_script("font").resource(int(op.font))) if int(op.font)>=0 else _script_tex("kaban_list",5)
		if texture == null or int(op.index) < 0: continue
		var src := Rect2(int(op.index)*int(op.pitch),0,int(op.pitch),texture.get_height())
		if src.position.x < 0.0 or src.end.x > texture.get_width() or src.end.y > texture.get_height():
			continue
		canvas.draw_texture_rect_region(texture,Rect2(op.position,src.size),src)


## Joey46d980 consulta5be190; 46fe30 recorta icon_seigen en celdas16×16.
## 46ddb0 coloca el objeto sobre la miniatura; conserva el límite aunque no queden copias.
func _trunk_limit_icons() -> Array[Dictionary]:
	var icons: Array[Dictionary] = []
	if game != "joey" or _swap:
		return icons
	for row in _bag_rows():
		var id := int(_view[_trunk_scroll + row]["internal_id"])
		var limit := _copy_limit(id)
		if limit == MAX_COPIES:
			continue
		icons.append({"row": row, "id": id,
			"rect": Rect2(690 + _bag_shift(), 38 + row * _trunk_pitch(), 16, 16),
			"src": Rect2(limit * 16, 0, 16, 16)})
	return icons


func _draw_trunk_limits(canvas: CanvasItem) -> void:
	if game != "joey" or _swap:
		return
	var strip := _tex(_script("font").resource(14))
	if strip == null:
		return
	for icon: Dictionary in _trunk_limit_icons():
		canvas.draw_texture_rect_region(strip, icon.rect, icon.src)


func _draw_icon(strip: Texture2D, index: int, size: int, pos: Vector2) -> void:
	if strip == null or index < 0 or (index + 1) * size > strip.get_width():
		return
	draw_texture_rect_region(strip, Rect2(pos, Vector2(size, strip.get_height())),
			Rect2(index * size, 0, size, strip.get_height()))


## Fondo: Joey46ddb0 recorre39px; Y44d0c0/Ka44e610 recorre40 y acaba enY2.
func _trunk_header_background_y() -> int:
	var travel := 39 if game == "joey" else 40
	return -travel + maxi(0, _bag_progress - 128) * travel / 128 + (0 if game == "joey" else 2)


func _draw_trunk_header() -> void:
	if _bag_progress == 0:
		return
	var control_y := -40 + maxi(0, _bag_progress - 128) * 40 / 128
	var font: Layout = _script("font")
	# 44d0c0/44e610/46ddb0: fondo con gemas, fijo en620; los botones son capas On/Push.
	draw_texture(_script_tex("kaban_list", 2), Vector2(620, _trunk_header_background_y()))
	var sort_strip := _tex(font.resource(11))  # icon_sort: 14 iconos de 30
	if sort_strip != null:
		var active: int = SORT_ICON[_sort]
		var sw := sort_strip.get_width() / 14.0
		draw_texture_rect_region(sort_strip, Rect2(Vector2(_kaban_x() + 146, control_y), Vector2(sw, sort_strip.get_height())),
				Rect2(active * sw, 0, sw, sort_strip.get_height()))


## 453560: rectangulo con las lineas de deck_c/line.txt (blancas de 1 pixel).
func _draw_rect_selection() -> void:
	if not _rect_active or _rect.size.x <= 0 or _rect.size.y <= 0:
		return
	var line_x := _script_tex("line", 0)
	var line_y := _script_tex("line", 1)
	if line_x == null or line_y == null:
		return
	var r := _rect
	draw_texture_rect_region(line_x, Rect2(r.position, Vector2(r.size.x, 1)), Rect2(0, 0, r.size.x, 1))
	draw_texture_rect_region(line_x, Rect2(Vector2(r.position.x, r.end.y), Vector2(r.size.x, 1)), Rect2(0, 0, r.size.x, 1))
	draw_texture_rect_region(line_y, Rect2(r.position, Vector2(1, r.size.y)), Rect2(0, 0, 1, r.size.y))
	draw_texture_rect_region(line_y, Rect2(Vector2(r.end.x, r.position.y), Vector2(1, r.size.y)), Rect2(0, 0, 1, r.size.y))


func _process(delta: float) -> void:
	if _swap: _swap_transition.advance(delta)
	_clock += NativeClock.ticks(delta)
	# El panel revela por reloj, una vez por fotograma: el tope de ticks no estira el texto.
	_detail.visible_characters = -1 if Assets.lang == "a" else _detail_reveal.advance(delta)
	while _clock >= 1.0:
		_clock -= 1.0
		_blend.tick()
		_native_tick()
	_blend.fraction = _clock
	_cursor.advance(delta)
	_pulse_phase = _held_phase
	if _trunk_bar != null:
		_trunk_bar.set_range(_view.size() - TRUNK_ROWS)
		_trunk_bar.set_value(_trunk_scroll)
	var show_search := (not _swap) and (_modal == null)
	if _search_box != null:
		_search_box.visible = false
		if not show_search and _search_edit != null and _search_edit.has_focus():
			_search_edit.release_focus()
			DisplayServer.virtual_keyboard_hide()
	if _search_btn != null:
		_search_btn.visible = show_search
	_refresh_add_card_button()
	_refresh_fav_star()
	_update_detail_scroll()
	_cursor.update(_mouse, _cursor_over, CURSOR_OVER, PlatformInput.mouse_pressed(MOUSE_BUTTON_LEFT))
	if _draws_live() or _draw_signature() != _last_draw_signature or Assets.card_face_generation() != _last_face_generation:
		_last_draw_signature = _draw_signature()
		_last_face_generation = Assets.card_face_generation()
		queue_redraw()
		_deck_layer.queue_redraw()


# --- redibujado solo cuando hay algo que dibujar distinto -------------------------------
## Un dibujado de esta pantalla cuesta varios milisegundos y, con la pantalla quieta, el
## fotograma sale identico al anterior: medido en la 4.7.2 con la pantalla abierta y sin
## tocar nada, 130 dibujados seguidos sin un solo pixel distinto en 5.5 s. El original
## dibuja una vez por tick y aqui se dibujaba una vez por fotograma, siempre.
## Se dibuja cuando algo vivo se esta moviendo, o cuando cambia la firma de lo que _draw lee.
var _last_draw_signature := ""


## Una cara que el presupuesto por fotograma rechazo no esta en el fotograma ya dibujado: el
## dibujado siguiente la trae, pero solo si alguien lo pide. Sin esta linea la pantalla se
## quedaba con los marcos vacios hasta que el jugador movia el raton o hacia scroll (medido:
## 3-6 de 104 caras dibujadas con arte, y las mismas despues de 240 fotogramas quietos).
var _last_face_generation := -1


## Algo en movimiento: mientras dure, el fotograma siguiente no es identico y se dibuja.
func _draws_live() -> bool:
	if _swap or _leaving or _modal != null:
		return true
	if _animating or not _anim.is_empty() or not _glide.is_empty():
		return true
	if _bag_direction != 0 or _replacement_phase != 0 or not _bag_flights.is_empty():
		return true
	if _dragging or _rect_state != 0 or _held != 0:
		return true
	if not _swap_surface_cache.is_empty() and _swap:
		return true
	return false


## Lo que _draw lee, en una cadena. Si no cambia y no hay nada vivo, el dibujado seria igual.
func _draw_signature() -> String:
	var parts := PackedStringArray()
	parts.append(str(_view.size()))
	parts.append(str(_trunk_scroll))
	parts.append(str(_trunk_cursor))
	parts.append(str(_deck_cursor))
	parts.append(str(_focus))
	parts.append(str(_hover))
	parts.append(str(_pressed))
	parts.append(str(_held))
	parts.append(str(_grab))
	parts.append(str(_marks))
	parts.append(str(_toggle))
	parts.append(str(_dragging))
	parts.append(str(_sel_zone))
	parts.append(str(_rect_state))
	parts.append(str(_rect))
	parts.append(str(_pulse_phase))
	parts.append(str(_held_phase))
	parts.append(str(_selected_trunk_id))
	parts.append(str(_detail_card))
	# El panel dibuja la cara desde _detail_flip.frame(): su id, su ancho y su alfa son parte
	# de lo que _draw lee. Sin este termino el cambio de carta grande avanza su contador y nadie
	# pide el fotograma, asi que la cara anterior se queda dibujada hasta el siguiente toque
	# (medido 13 Dec: la cara nueva solo aparecia al segundo toque).
	parts.append(str(_detail_flip.frame()))
	parts.append(str(_detail.visible_characters))
	parts.append(str(_view_query))
	parts.append(str(_view_filter_key))
	parts.append(str(_search_query))
	parts.append(str(_search_selected_id))
	parts.append(str(_search_selected_key))
	parts.append(str(_search_box != null and _search_box.visible))
	parts.append(str(_add_card_btn != null and _add_card_btn.visible))
	parts.append(str(_trunk_bar.value if _trunk_bar != null else -1.0))
	parts.append(str(_detail_scroll.value if _detail_scroll != null else -1.0))
	parts.append(str(_cursor.pointer_position))
	parts.append(str(_cursor_over))
	parts.append(str(_mouse))
	parts.append(str(_bag_progress))
	parts.append(str(_bag_clone))
	parts.append(str(_deck))
	parts.append(str(_new_rows))
	parts.append(str(_nav_region))
	parts.append(str(_nav_indices))
	parts.append(str(_nav_hold_age))
	parts.append(str(_leaving))
	parts.append(str(_fav_only))
	parts.append(str(SaveData.is_favorite(SaveData.FAVORITE_CARD, "", _detail_id())))
	parts.append(str(Assets.lang))
	return "|".join(parts)


# --- edicion ----------------------------------------------------------------------------

func _deck_card() -> Dictionary:
	var ids: Array = _deck[_deck_cursor["zone"]]
	var idx: int = int(_deck_cursor["index"])
	return CardDB.by_id(ids[idx]) if idx >= 0 and idx < ids.size() else {}


func _deck_valid(deck: Dictionary) -> bool:
	var main: int = deck["main"].size()
	return main >= MAIN_MIN and main <= MAIN_MAX and deck["side"].size() <= SIDE_MAX


func _autosave_deck() -> void:
	if _swap or not _deck_valid(_deck):
		return
	if _online:
		SaveData.set_online_deck(_deck.duplicate(true))
	else:
		SaveData.set_deck(game, _deck.duplicate(true))
	_store_criteria()
	SaveData.data.get_or_add("deck_drafts", {}).erase(_draft_key())
	SaveData.save()
	_dirty = false
	# La linea del mazo dice si el duelo puede arrancar; al quitar la copia de mas tiene que decirlo ya.
	_refresh_deck_source()


## Si la escena se cierra de golpe (p. ej. se acepta un desafio online) con un mazo aun no valido, la edicion se guarda como borrador
## y se recupera al reabrir el editor, en vez de perderse. El mazo guardado no cambia.
func _exit_tree() -> void:
	if _swap or _leaving or not _dirty or _deck_valid(_deck):
		return
	SaveData.data.get_or_add("deck_drafts", {})[_draft_key()] = _deck.duplicate(true)
	SaveData.save()


func _leave() -> void:
	if _leaving:
		return
	if _swap:
		if not _swap_valid():
			_message("swapdeckerror", "dlg_text_ok")
			return
		_leaving = true
		set_process(false)
		SaveData.set_deck(game, _deck.duplicate(true))
		SaveData.save()
		Audio.play_sfx("%s/voice/internal/decide.wav" % game)   # 0x10000001
		Game.after_swap(game)
		return
	if not _deck_valid(_deck):
		_message("deckerror", "dlg_ok_ok_derr")
		return
	_leaving = true
	set_process(false)
	if _online:
		SaveData.set_online_deck(_deck.duplicate(true))
	else:
		SaveData.set_deck(game, _deck.duplicate(true))
	SaveData.data.get_or_add("deck_drafts", {}).erase(_draft_key())
	_dirty = false
	_save_settings()
	SaveData.save()
	Audio.play_sfx("%s/voice/internal/return.wav" % game)
	if _online:
		Game.close_online_deck_editor()
	else:
		Game.open_title(game, "deck")


func _set_filter(filter: String) -> void:
	_filter = filter
	_apply_view()
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


func _toggle_window() -> void:
	# 447800 elige cerrar siempre que +11c sea distinto de cero, incluso a mitad.
	_bag_direction = 2 if _bag_progress != 0 else 1
	_expanded = _bag_direction == 1
	_relayout()
	# Y447800/Ka448850/Jo46cea0 piden card_open al abrir o cerrar la bolsa.
	Audio.play_sfx("%s/voice/internal/card_open.wav" % game)


# --- reglas del original -------------------------------------------------------------------

## Y53fd30/Ka542400 leen bit0 de +1178; Jo5be190 lee byte +10ee.
func _copy_limit(id: int) -> int:
	return CARD_LIMITS.copy_limit(game, id, SaveData.data.get("native_system", {}))


## Cuenta todas las zonas del ID propio, pero solo main/side de sus variantes
## (las dos parejas de Fusion cuentan la variante solo en Fusion).
func _copy_limit_used(id: int) -> int:
	var used := _copies_used(id)
	for variants in COPY_VARIANTS:
		if id not in variants:
			continue
		for other in variants:
			if other == id:
				continue
			if id in [14, 2014, 68, 2068]:
				used += _deck.fusion.count(other)
			else:
				used += _deck.main.count(other) + _deck.side.count(other)
		return used
	return used

## 449450: si la carta id puede pasar de la zona src a dest.
func _rule_ok(id: int, src: int, dest: int) -> bool:
	if src == dest:
		return false
	if _online and dest == 1:
		return false
	if dest != BAG and not (src in [0, 1, 2] and dest in [0, 1, 2]):
		# 448e80: copias en el mazo por debajo del limite (53fd30).
		if _copy_limit_used(id) >= _copy_limit(id):
			return false
	# 541950 == 2: las fusiones solo van a Fusion o a la bolsa; el resto a cualquiera salvo Fusion.
	# Las zonas que admite cada clase salen de CardDB.deck_zones_of: la misma tabla con la que la
	# carga de un codigo de dike rechaza una carta fuera de sitio.
	var zones: Array = CardDB.deck_zones_of(CardDB.by_id(id))
	if dest == BAG:
		return true
	if dest < 0 or dest >= ZONES.size():
		# Sin zona de destino no se mueve nada (_capacity_ok ya la rechaza); se responde lo mismo
		# que antes para no cambiar el conteo que ve _drop.
		return not zones.has("fusion")
	return ZONES[dest] in zones


## 448090: caben `count` cartas mas en dest.
func _capacity_ok(dest: int, count: int) -> bool:
	if dest == -1:
		return false
	if _online and dest == 1:
		return false
	if dest == BAG:
		return true
	return _deck[ZONES[dest]].size() + count <= ZONE_CAP[1 if _swap else 0][dest]


func _is_moved(key: int) -> bool:
	return key != 0 and (_marks.has(key) or key == _grab)


## Cartas de la zona z que se moverian (marcadas o la agarrada), en orden de la lista.
func _moved_keys(z: int) -> Array:
	var out := []
	if z == BAG:
		for r in _bag_rows():
			if _is_moved(_bag_key(r)):
				out.append(_bag_key(r))
	elif z >= 0:
		for key in _uids[ZONES[z]]:
			if _is_moved(key):
				out.append(key)
	return out


## 448bb0: borra marcas de las zonas del mazo, la carta retenida y el ancla.
func _clear_selection() -> void:
	_held = 0
	_anchor = {"zone": -1, "index": -1}
	for key in _marks.keys():
		if key > 0:
			_marks.erase(key)


## 45a310: mueve a dest las cartas marcadas o agarradas de la zona de origen.
func _drop(dest: int, by_mouse: bool, shift: bool) -> void:
	var src := _src_zone
	var keys := _moved_keys(src)
	var count := 0
	for key in keys:
		if _rule_ok(_key_id(key), src, dest):
			count += 1
	var fits := _capacity_ok(dest, count)
	if _swap and not _swap_balance_ok(dest, count):
		return
	if not fits:
		return
	var moved := []
	for key in keys:
		var id := _key_id(key)
		if not _rule_ok(id, src, dest):
			continue
		_marks.erase(key)
		var start: Vector2
		if by_mouse:
			start = _mouse + _offsets.get(key, Vector2.ZERO)
		elif src == BAG:
			start = _bag_center(_bag_row_of(key))
		else:
			start = _pos.get(key, Vector2.ZERO)
		_move_one(key, src, dest, start, not by_mouse)
		moved.append(id)
	if moved.is_empty():
		return
	_undo.resize(_undo_at)
	_undo.append({"from": src, "to": dest, "ids": moved})
	_undo_at = _undo.size()
	_relayout()
	if not shift:
		_held = 0
	_dirty = true
	if _swap:
		_swap_transition.set_balance(_swap_balance())
	else:
		_autosave_deck()
	Audio.play_sfx("%s/voice/internal/card_move.wav" % game)


## 45a280: en el intercambio no se va a la bolsa y el balance no pasa de 15; si no cabe,
## 4597a0(6) = aviso 15deckerror (tabla 0x459abc -> 456800 con el indice 3 de 0x5aa230).
func _swap_balance_ok(dest: int, count: int) -> bool:
	if dest == BAG:
		return false
	# +0xb0 crece al pasar cartas fuera del principal: es -_swap_balance().
	var balance := -_swap_balance() + (count if dest != 0 else -count)
	if balance < 16 and balance > -16:
		return true
	_message("15deckerror", "dlg_ok_ok_chgerr")
	_cursor_over = false
	return false


func _bag_row_of(key: int) -> int:
	for r in _bag_rows():
		if _bag_key(r) == key:
			return r
	return 0


## 455860: una carta a dest. Desde la bolsa nace una carta nueva; a la bolsa desaparece.
func _move_one(key: int, src: int, dest: int, start: Vector2, fly_to_bag := false) -> void:
	var id := _key_id(key)
	var uid := key
	if src != BAG:
		var i: int = _uids[ZONES[src]].find(key)
		if i < 0:
			return
		_deck[ZONES[src]].remove_at(i)
		_uids[ZONES[src]].remove_at(i)
	else:
		uid = _next_uid
		_next_uid += 1
	if dest == BAG:
		if fly_to_bag:
			_bag_flights.append({"uid": uid, "id": id, "from": start, "center": start, "v": 0})
		_pos.erase(uid)
		_anim.erase(uid)
		return
	# 455600: anadir invalida el criterio del destino, sin reordenarlo.
	_deck_criteria[ZONES[dest]] = "default"
	_deck[ZONES[dest]].append(id)
	_uids[ZONES[dest]].append(uid)
	_pos[uid] = start
	_anim.erase(uid)


## 45a560: deshacer (redo = false) o rehacer el ultimo movimiento, sin reglas ni sonido.
func _undo_step(redo: bool) -> void:
	var e: Dictionary
	var from: int
	var to: int
	if redo:
		if _undo_at >= _undo.size():
			return
		e = _undo[_undo_at]
		_undo_at += 1
		from = e["from"]
		to = e["to"]
	else:
		if _undo_at == 0:
			return
		_undo_at -= 1
		e = _undo[_undo_at]
		from = e["to"]
		to = e["from"]
	for k in e["ids"].size():
		var id: int = e["ids"][k]
		var start := Vector2(900, 300)
		var key := -(int(id) + 1)
		if from != BAG:
			# 45a560 enumera las copias y toma la primera de las N ultimas
			# del grupo consecutivo restante; asi conserva su orden visual.
			var remaining := 0
			for next in range(k + 1, e["ids"].size()):
				if int(e["ids"][next]) != id: break
				remaining += 1
			var matches: Array[int] = []
			for slot in _deck[ZONES[from]].size():
				if int(_deck[ZONES[from]][slot]) == id: matches.append(slot)
			var i: int = matches[matches.size() - 1 - remaining] if matches.size() > remaining else -1
			if i == -1:
				continue
			key = _uids[ZONES[from]][i]
			start = _pos.get(key, start)
		_move_one(key, from, to, start, true)
	_relayout()
	_dirty = true
	if _swap:
		_swap_transition.set_balance(_swap_balance())
	else:
		_autosave_deck()


## Mueve la carta index de la zona como Intro + flecha sobre ella (45a310 sin raton).
func _move_card(zone: String, index: int, dest: int) -> void:
	_sync_uids()
	_src_zone = ZONES.find(zone)
	_src_index = index
	_grab = _uids[zone][index]
	_drop(dest, false, false)
	_clear_selection()


## Ventana de orden. Con `at`, 4597a0(5, 400, 300) -> 455380: centrada en ese punto, sin
## sonido al abrir y con el puntero llevado al primer boton.
func _open_sort(at := Vector2(-1, -1)) -> void:
	var bg := _script_tex("filter", 0)
	var pos := Vector2(800 - 31 - 385, 32)
	if at.x >= 0 and bg != null:
		pos = Vector2(int(at.x) - bg.get_width() / 2, int(at.y) - bg.get_height() / 2)
	var d := PocDialog.new(bg, pos)
	d.cancel_id = "cancel"
	for i in SORT_BUTTONS.size():
		var b: Array = SORT_BUTTONS[i]
		var location: Vector2 = SORT_POS.get(game, SORT_POS.yugi)[i]
		d.add_button(b[0], location, _script_tex(b[1], 0), _script_tex(b[1], 1))
	d.closing.connect(func(id: String) -> void:
		Audio.play_sfx("%s/voice/internal/%s.wav" % [game, "return" if id == "cancel" else "decide"]))
	d.closed.connect(func(id: String) -> void:
		_modal = null
		if id != "cancel":
			if at.x < 0: _sort = id
			var changed: Array = []
			for zone in ZONES:
				if _deck_criteria[zone] != id:
					_deck_criteria[zone] = id
					changed.append(zone)
			_sort_deck(changed)
			_relayout()
			_apply_view())
	if at.x < 0:
		Audio.play_sfx("%s/voice/internal/decide.wav" % game)
	_open_modal(d)
	if at.x >= 0 and preload("res://core/duel_input.gd").pointer_motion(game):
		# 45fff0 (opcion DAT_005aed20+0xef5, activa por defecto)
		var first: Texture2D = _script_tex(SORT_BUTTONS[0][1], 0)
		var first_half := first.get_size() / 2.0 if first != null else Vector2.ZERO
		_glide = {"from": _mouse, "delta": pos + SORT_POS.get(game, SORT_POS.yugi)[0] + first_half - _mouse,
				"k": 0, "at": _mouse}


## 45fff0/51d610: el puntero va al destino en 6 pasos con frenada en coseno; se abandona si
## el jugador mueve el raton.
func _glide_step() -> void:
	if _glide.is_empty():
		return
	if not preload("res://core/duel_input.gd").pointer_motion(game):
		_glide = {}
		return
	if _mouse.distance_to(_glide["at"]) > 1.0:
		_glide = {}
		return
	_glide["k"] += 1
	var f = DuelVisualMath.cos_fx(0x80 * int(_glide["k"]) / 6 - 0x80)
	var d: Vector2 = _glide["delta"]
	var at: Vector2 = _glide["from"] + Vector2((int(d.x) * f) >> 16, (int(d.y) * f) >> 16)
	_glide["at"] = at
	_mouse = at
	PointerGlide.note(at)
	if is_inside_tree() and PointerGlide.may_warp():
		get_viewport().warp_mouse(at)
	if _glide["k"] >= 6:
		_glide = {}


# --- ventanas modales -----------------------------------------------------------------------

func _open_modal(dialog: Node) -> void:
	if dialog is PocDialog: dialog.enable_native_editor()
	_modal = dialog
	_hover = ""
	_pressed = ""
	add_child(dialog)
	if dialog is PocDialog: dialog.sync_native_visibility()


## Aviso de una sola imagen con boton OK (deckerror, 15deckerror, success...).
func _message(bg_script: String, ok_script: String, top_left := Vector2(-1, -1),
		lines := PackedStringArray(), on_close := Callable()) -> void:
	Audio.play_sfx("%s/voice/internal/%s.wav" % [game, "decide" if bg_script == "success" else "unable"])
	var bg_tex := _script_tex(bg_script, 0)
	if bg_tex == null:
		if on_close.is_valid():
			on_close.call()
		return
	var d: PocDialog
	if bg_script == "warning":
		d = preload("res://scenes/deck_editor/deck_warning_dialog.gd").new(bg_tex, top_left, lines, game)
	else:
		d = PocDialog.new(bg_tex, top_left)
		d.lines = lines
	var ok: Layout = _script(ok_script)
	var ok_pos: Vector2 = Vector2(ok.position(0)) if ok != null and ok.items.size() > 0 else Vector2(120, 120)
	var ok_on: Texture2D = _tex(ok.resource(0)) if ok != null and ok.items.size() > 0 else null
	var ok_push: Texture2D = _tex(ok.resource(1)) if ok != null and ok.items.size() > 1 else ok_on
	d.add_button("ok", ok_pos, ok_on, ok_push)
	d.text_rect = Rect2(54, 44, 236, 100)
	d.closed.connect(func(_id: String) -> void:
		_modal = null
		if on_close.is_valid():
			on_close.call())
	_open_modal(d)


func _decks_dir() -> String:
	return Paths.save_dir.path_join(DECKS_DIR)


## Clave de guardado a la que pertenece lo que se esta editando. El dike online tiene la suya, asi que
## un borrador o un guardado del editor online nunca escribe en el dike activo de una edicion.
func _draft_key() -> String:
	return "online" if _online else game


## Importar un .ydc desde el editor. En el editor del dike online el archivo se guarda y la coleccion
## se completa, pero NO se convierte en el dike activo de ninguna edicion: el dike online vive aparte y
## el activo de la edicion es el del jugador offline.
func _import_ydc(path: String, custom_name: String, defer_save: bool, ready_made: bool) -> Dictionary:
	return SaveData.import_ydc_to_all_games(path, custom_name, defer_save, ready_made,
			"" if _online else game, not _online)


func _deck_files() -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(_decks_dir()):
		return out
	# Solo los mazos del jugador. El launcher deja en esta carpeta copias de los mazos preparados
	# (ruleta de conjuntos y predefinidos de Yugi/Kaiba/Joey) y esos no son mazos importados: van en
	# la pestana de mazos preparados, no en la de mazos importados.
	out = SaveData.imported_deck_file_names(DirAccess.get_files_at(_decks_dir()))
	# Lo importado o guardado mas recientemente va primero: entre los ~50 mazos preparados del
	# juego, un mazo nuevo quedaba enterrado en orden alfabetico y parecia que no se importaba.
	var arr: Array = Array(out)
	var stamps := {}
	for n: String in arr:
		stamps[n] = FileAccess.get_modified_time(_decks_dir().path_join(n + ".ydc"))
	arr.sort_custom(func(a: String, b: String) -> bool:
		if stamps[a] != stamps[b]:
			return int(stamps[a]) > int(stamps[b])
		return a.naturalnocasecmp_to(b) < 0)
	return PackedStringArray(arr)


## Importar: lista grande con seleccion multiple (reemplaza la ventana pequena del original,
## donde un toque en la fila equivocada importaba ese mazo al instante).
func _open_import_picker(notice := "", notice_code := "", start_imported := false) -> void:
	var picker: CanvasLayer = preload("res://scenes/deck_editor/deck_import_picker.gd").new()
	var ready_decks: Array[Dictionary] = []
	# Etiquetas de los conjuntos listos: con ese nombre exacto el juego escribe su copia en
	# saves/decks/, asi que sirven para marcar las que dejaron versiones anteriores.
	var ready_names := PackedStringArray()
	for key: String in ReadyDecks.keys():
		var rd := ReadyDecks.deck(key)
		ready_names.append(ReadyDecks.label(key))
		# Sin la estrella decorativa que llevaba delante: el conjunto de fuentes del juego no
		# dibuja ese caracter (sale un cuadro vacio) y, desde que la lista tiene estrellas de
		# favoritos de verdad, un cuadro roto al lado de una estrella se lee como si la estrella
		# no se dibujara. Solo cambia el rotulo: la clave del conjunto es "path" y el nombre con
		# el que el juego reconoce sus copias (ready_names) ya se tomaba sin la estrella.
		ready_decks.append({"path": ReadyDecks.PREFIX + key, "label": "%s    (%d)" % [ReadyDecks.label(key), (rd["main"] as Array).size() + (rd["fusion"] as Array).size()]})
	for entry: Dictionary in RivalDeckChoice.available_presets(game):
		# Weak decks (starter decks and the "easy" tier beginner decks) are not offered as ready decks.
		if str(entry.get("tier", "")) == "easy":
			continue
		var lbl := str(entry.get("ar", "")) if Assets.lang == "a" else (str(entry.get("es", "")) if Assets.lang == "s" else str(entry.get("en", "")))
		if lbl == "":
			lbl = str(entry.get("path", "")).get_file().get_basename()
		var pj: Variant = Assets.read_json(str(entry.get("path", "")))
		var n_cards := 0
		if pj is Dictionary:
			for z: String in ["main", "side", "fusion"]:
				n_cards += (pj.get(z, []) as Array).size()
		ready_names.append(lbl)
		ready_decks.append({"path": entry.get("path", ""), "label": "%s    (%d)" % [lbl, n_cards] if n_cards > 0 else lbl, "name": lbl})
	# Una copia de conjunto listo que ya este en saves/decks/ (de una version anterior) se marca
	# aqui: la pestana de importados es solo para los mazos que el jugador trajo el mismo.
	if SaveData.mark_ready_made_decks(ready_names):
		SaveData.save()
	picker.setup(_decks_dir(), SaveData.user_imported_deck_names(_deck_files()), ready_decks, notice, notice_code, _deck_codes(), start_imported)
	_modal = picker
	_hover = ""
	_pressed = ""
	picker.cancelled.connect(func() -> void:
		_modal = null
		Audio.play_sfx("%s/voice/internal/return.wav" % game))
	picker.browse_external.connect(func() -> void:
		_modal = null
		picker.queue_free()
		_open_external_ydc_picker())
	picker.confirmed.connect(func(names: PackedStringArray) -> void:
		_modal = null
		_import_many(names))
	picker.save_current_requested.connect(func() -> void:
		_modal = null
		picker.queue_free()
		_open_save_deck_code_dialog())
	picker.recover_by_code_requested.connect(func() -> void:
		_modal = null
		picker.queue_free()
		_open_recover_deck_code_dialog())
	picker.delete_requested.connect(func(names: PackedStringArray) -> void:
		_modal = null
		_delete_imported_decks(names))
	picker.add_code_requested.connect(func(deck_name: String) -> void:
		_modal = null
		picker.queue_free()
		_open_add_code_dialog(deck_name))
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)
	add_child(picker)


## Los mazos marcados se guardan todos (y sus cartas pasan a la coleccion); el primero de la
## lista queda abierto en el editor. Se importa en orden inverso para que el primero sea el activo.
func _import_many(raw_names: PackedStringArray) -> void:
	var refused: Dictionary = {}
	# Built-in ready decks come as "preset:<resource path>": write each to a temp .ydc and import it
	# like any other deck; imported ones are plain file names from the decks folder.
	var names := PackedStringArray()
	for n: String in raw_names:
		if not n.begins_with("preset:"):
			names.append(n)
			continue
		var rpath := n.trim_prefix("preset:")
		var pj: Variant = ReadyDecks.deck(rpath.trim_prefix(ReadyDecks.PREFIX)) if rpath.begins_with(ReadyDecks.PREFIX) else Assets.read_json(rpath)
		if not (pj is Dictionary):
			continue
		var label := rpath.get_file().get_basename()
		if rpath.begins_with(ReadyDecks.PREFIX):
			label = ReadyDecks.label(rpath.trim_prefix(ReadyDecks.PREFIX))
		for entry: Dictionary in RivalDeckChoice.available_presets(game):
			if str(entry.get("path", "")) == rpath:
				var l := str(entry.get("ar", "")) if Assets.lang == "a" else (str(entry.get("es", "")) if Assets.lang == "s" else str(entry.get("en", "")))
				if l != "":
					label = l
		var tmp := Paths.save_dir.path_join("_ready_tmp.ydc")
		var deck := {}
		for z: String in ["main", "side", "fusion"]:
			var ints: Array = []
			for v: Variant in pj.get(z, []):
				ints.append(int(v))
			deck[z] = ints
		if Ydc.save(tmp, deck, SaveData.deck_file_header()):
			# ready_made: la copia va a la pestana de conjuntos listos, no a la de importados.
			var res := _import_ydc(tmp, label, true, true)
			if bool(res.get("ok", false)):
				names.append(str(res.get("name", label)))
			elif str(res.get("error", "")) == "deck_refused":
				refused = res
		DirAccess.remove_absolute(tmp)
	if not refused.is_empty():
		_message("warning", "dlg_ok_ok_derr", Vector2(-1, -1), PackedStringArray([_import_refusal_text(refused)]))
	if names.is_empty():
		return
	for i in range(names.size() - 1, 0, -1):
		# No cap on the number of decks. Write the profile once at the end, not once per deck.
		_import_ydc(_decks_dir().path_join(names[i] + ".ydc"), names[i], true, false)
	SaveData.save()
	_import(names[0])


## Guardar el dike abierto en el editor como dike importado: nombre + codigo opcional.
## Sin codigo queda local (funciona sin internet); con codigo el relay guarda el codigo unico.
func _open_save_deck_code_dialog() -> void:
	var main_ids: Variant = _deck.get("main", [])
	if main_ids == null or main_ids.size() == 0:
		_message("warning", "dlg_ok_ok_derr")
		return
	var d: CanvasLayer = preload("res://scenes/deck_editor/deck_code_dialog.gd").new()
	d.setup("save", _suggested_deck_name())
	_modal = d
	d.cancelled.connect(func() -> void:
		_modal = null
		Audio.play_sfx("%s/voice/internal/return.wav" % game))
	d.submitted.connect(_save_deck_with_code)
	add_child(d)
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


func _open_recover_deck_code_dialog() -> void:
	var d: CanvasLayer = preload("res://scenes/deck_editor/deck_code_dialog.gd").new()
	d.setup("recover")
	_modal = d
	d.cancelled.connect(func() -> void:
		_modal = null
		Audio.play_sfx("%s/voice/internal/return.wav" % game))
	d.submitted.connect(_recover_deck_by_code)
	add_child(d)
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


func _suggested_deck_name() -> String:
	var base := "ديك جديد" if Assets.lang == "a" else ("Mazo nuevo" if Assets.lang == "s" else "New deck")
	var n := 1
	while FileAccess.file_exists(_decks_dir().path_join("%s %d.ydc" % [base, n])):
		n += 1
	return "%s %d" % [base, n]


func _safe_deck_name(raw: String) -> String:
	var out := ""
	for ch: String in raw.strip_edges():
		if ch.is_valid_identifier() or ch.is_valid_int() or ch in " -_()." or ch.unicode_at(0) > 127:
			out += ch
	return out.strip_edges().substr(0, 40)


func _unique_deck_name(raw: String) -> String:
	var base := _safe_deck_name(raw)
	if base == "":
		base = "ديك مستورد" if Assets.lang == "a" else ("Mazo importado" if Assets.lang == "s" else "Imported deck")
	var deck_name := base
	var n := 2
	while FileAccess.file_exists(_decks_dir().path_join(deck_name + ".ydc")):
		deck_name = "%s %d" % [base, n]
		n += 1
	return deck_name


func _deck_tables():
	var tables = preload("res://duel/core/card_tables.gd").new()
	if not tables.load_from(Paths.data_dir):
		return null
	return tables


func _code_status(text: String, is_error: bool) -> void:
	var dlg = _modal
	if dlg != null and is_instance_valid(dlg) and dlg.has_method("set_status"):
		dlg.set_status(text, is_error)
		if dlg.has_method("set_busy"):
			dlg.set_busy(false)
		# Un fallo no cierra el dialogo ni lo deja muerto: se corrige lo escrito y se reintenta.
		if is_error and dlg.has_method("allow_retry"):
			dlg.allow_retry()


func _close_code_dialog() -> void:
	var dlg = _modal
	_modal = null
	if dlg != null and is_instance_valid(dlg):
		dlg.queue_free()


## Guarda el dike con su codigo. El codigo se publica ANTES de escribir nada: si esta tomado
## o no hay internet, no se guarda ningun dike y el dialogo lo dice con palabras.
func _save_deck_with_code(deck_name: String, code: String) -> void:
	var clean := _safe_deck_name(deck_name)
	if clean == "":
		_code_status("اكتب اسماً للديك", true)
		return
	var tables = _deck_tables()
	if tables == null:
		_code_status("تعذر قراءة بطاقات اللعبة", true)
		return
	var bad: Array = DeckCodeLib.unresolved_ids(_deck, tables)
	if not bad.is_empty():
		_code_status("هذا الديك فيه بطاقات غير موجودة في نسختك: %s" % DeckCodeLib.describe(bad), true)
		return
	if code == "":
		var reason := ""
		var dlg0 = _modal
		if dlg0 != null and is_instance_valid(dlg0) and "code_error" in dlg0:
			reason = str(dlg0.code_error)
		_finish_deck_save(clean, "", reason)
		return
	var dlg = _modal
	if dlg != null and is_instance_valid(dlg) and dlg.has_method("set_status"):
		dlg.set_status("جارٍ حفظ الكود على الخادم…", false)
		if dlg.has_method("set_busy"):
			dlg.set_busy(true)
	var res: Dictionary = await Online.publish_deck_code(code, clean, DeckCodeLib.payload(_deck))
	if bool(res.get("ok", false)):
		_finish_deck_save(clean, code)
		return
	# El codigo nunca bloquea el guardado: se guarda el dike sin codigo y se dice el motivo.
	_finish_deck_save(clean, "", _publish_error_text(str(res.get("error", ""))))


func _finish_deck_save(deck_name: String, code: String, warning := "") -> void:
	var path := _decks_dir().path_join(deck_name + ".ydc")
	if not Ydc.save(path, _deck, SaveData.deck_file_header(true)):
		_code_status("تعذر حفظ ملف الديك", true)
		return
	var res: Dictionary = _import_ydc(path, deck_name, true, false)
	if not bool(res.get("ok", false)):
		_code_status("تعذر إضافة الديك إلى الديكات المستوردة", true)
		return
	if code != "":
		_set_deck_code(deck_name, code)
	SaveData.save()
	_autosave_deck()
	_close_code_dialog()
	if warning != "":
		_open_import_picker("تم حفظ الديك بدون كود — " + warning, "", true)
	elif code == "":
		_open_import_picker("تم حفظ الديك:", deck_name, true)
	else:
		_open_import_picker("تم حفظ الديك، كوده:", code, true)


## Codigos ya publicados por nombre de dike: {nombre: codigo}.
func _deck_codes() -> Dictionary:
	return SaveData.data.get_or_add("deck_codes", {})


func _set_deck_code(deck_name: String, code: String) -> void:
	_deck_codes()[deck_name] = code


func _publish_error_text(err: String) -> String:
	if err == "code_taken":
		return "هذا الكود موجود بالفعل، استخدم كود آخر"
	if err == "invalid_code":
		return "الكود غير صالح: استخدم 4 إلى 12 حرفاً أو رقماً"
	if err == "invalid_deck":
		return "هذا الديك لا يمكن مشاركته"
	return "يجب الاتصال بالانترنت"


## Poner un codigo a un dike importado que no lo tiene. Si falla, el dike queda como estaba.
func _open_add_code_dialog(deck_name: String) -> void:
	var d: CanvasLayer = preload("res://scenes/deck_editor/deck_code_dialog.gd").new()
	d.setup("add")
	_code_deck_name = deck_name
	_modal = d
	d.cancelled.connect(func() -> void:
		_modal = null
		Audio.play_sfx("%s/voice/internal/return.wav" % game))
	d.submitted.connect(_add_code_to_deck)
	add_child(d)
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


func _add_code_to_deck(_unused: String, code: String) -> void:
	var deck_name := _code_deck_name
	var path := _decks_dir().path_join(deck_name + ".ydc")
	var deck := Ydc.load(path)
	if deck.is_empty():
		_code_status("تعذر قراءة ملف الديك", true)
		return
	var dlg = _modal
	if dlg != null and is_instance_valid(dlg) and dlg.has_method("set_status"):
		dlg.set_status("جارٍ حفظ الكود على الخادم…", false)
		if dlg.has_method("set_busy"):
			dlg.set_busy(true)
	var res: Dictionary = await Online.publish_deck_code(code, deck_name, DeckCodeLib.payload(deck))
	if not bool(res.get("ok", false)):
		_code_status(_publish_error_text(str(res.get("error", ""))), true)
		return
	_set_deck_code(deck_name, code)
	SaveData.save()
	_close_code_dialog()
	_open_import_picker("تم إضافة الكود للديك:", code, true)


## Entrada por codigo: se valida cada id contra el paquete instalado ANTES de escribir el .ydc.
## Un id ausente se nombra y no se importa nada.
##
## Todo fallo empieza por la misma frase ("فشل استرداد الكود") y sigue con el motivo, para que
## pulsar استرداد nunca sea a ciegas: el jugador distingue su propio tecleo de un fallo del
## servidor, y de un dike que no se puede traer entero.
func _recover_failure_text(reason: String) -> String:
	return "فشل استرداد الكود: " + reason


func _recover_deck_by_code(_deck_name: String, code: String) -> void:
	var dlg = _modal
	if dlg != null and is_instance_valid(dlg) and dlg.has_method("set_status"):
		dlg.set_status("جارٍ البحث عن الكود…", false)
		if dlg.has_method("set_busy"):
			dlg.set_busy(true)
	var res: Dictionary = await Online.fetch_deck_code(code)
	if not bool(res.get("ok", false)):
		var err := str(res.get("error", ""))
		if err == "code_not_found":
			_code_status(_recover_failure_text("لا يوجد ديك بهذا الكود.\nتأكد من كتابته كما وصلك."), true)
		elif err == "invalid_code":
			_code_status(_recover_failure_text("الخادم لم يقبل شكل الكود.\nالكود من %d إلى %d حرفاً أو رقماً" % [DeckCodeLib.CODE_MIN, DeckCodeLib.CODE_MAX]), true)
		elif err == "network_error":
			_code_status(_recover_failure_text("لا اتصال بالخادم.\nهذه مشكلة اتصال وليست خطأ في الكود. تحقق من الإنترنت وحاول مرة أخرى."), true)
		else:
			_code_status(_recover_failure_text("لم يأتِ رد من الخادم.\nهذه مشكلة في الخادم وليست خطأ في الكود. حاول مرة أخرى بعد قليل."), true)
		return
	var report: Dictionary = DeckCodeLib.deck_from_json_report(res.get("deck", null))
	var deck: Dictionary = report.get("deck", {})
	if deck.is_empty():
		var why := str(report.get("error", ""))
		_code_status(_recover_failure_text(why if why != "" else "هذا الكود لا يحتوي ديكاً صالحاً."), true)
		return
	var tables = _deck_tables()
	if tables == null:
		_code_status(_recover_failure_text("تعذر قراءة بطاقات اللعبة."), true)
		return
	var bad: Array = DeckCodeLib.unresolved_ids(deck, tables)
	if not bad.is_empty():
		_code_status(_recover_failure_text("هذا الديك فيه بطاقات غير موجودة في نسختك: %s" % DeckCodeLib.describe(bad)), true)
		return
	# Resolver no basta: el importador tira en silencio lo que no se puede jugar, y el jugador
	# se queda con un dike al que le faltan cartas sin que nadie se lo diga.
	var unplayable: Array = DeckCodeLib.unplayable_ids(deck, Callable(SaveData, "is_playable_card"))
	if not unplayable.is_empty():
		_code_status(_recover_failure_text("هذا الديك فيه بطاقات لا يمكن لعبها في نسختك: %s" % DeckCodeLib.describe(unplayable)), true)
		return
	var deck_name := _unique_deck_name(str(res.get("name", "")))
	var path := _decks_dir().path_join(deck_name + ".ydc")
	if not Ydc.save(path, deck, SaveData.deck_file_header(true)):
		_code_status(_recover_failure_text("تعذر حفظ ملف الديك."), true)
		return
	var imported: Dictionary = _import_ydc(path, deck_name, true, false)
	if not bool(imported.get("ok", false)):
		_code_status(_recover_failure_text("تعذر إضافة الديك إلى الديكات المستوردة."), true)
		return
	# El dike recuperado es del jugador, y la lista tiene que saberlo. Sin esta marca un nombre que
	# coincida con uno de los mazos del propio juego se escribe en disco y la lista lo esconde para
	# siempre: import_ydc_to_all_games solo anota user_imported_decks cuando el nombre llega vacio
	# (impl/save_impl.gd:1288-1291) y un codigo siempre trae nombre, asi que el archivo quedaba
	# sujeto a los filtros de imported_deck_file_names (:1632-1640, prefijos Set_/Ready_/Yugi_/
	# Kaiba_/Joey_) y de user_imported_deck_names (:1414-1429, el espejo "Deck" y ready_made_decks,
	# que mark_ready_made_decks rellena en cada apertura del panel con los nombres del juego).
	SaveData.data.get_or_add("user_imported_decks", {})[deck_name] = true
	SaveData.save()
	_close_code_dialog()
	_open_import_picker("تم استرداد الديك بالكود:", code, true)


## Borrar dikes importados: se van el archivo y sus datos, y el aviso dice cuantos se fueron.
## El dike activo del juego no se toca: borrar de la lista no es perder la partida en curso.
func _delete_imported_decks(names: PackedStringArray) -> void:
	var removed := 0
	for n: String in names:
		if SaveData.delete_imported_deck(n, true):
			removed += 1
	SaveData.save()
	var total := names.size()
	var notice := ""
	if removed == total:
		notice = "تم حذف الديك" if total == 1 else "تم حذف %s" % ImportPickerLib.count_text(total)
	elif removed == 0:
		notice = "تعذر حذف الديك" if total == 1 else "تعذر حذف %s" % ImportPickerLib.count_text(total)
	else:
		notice = "تم حذف %s وتعذر حذف الباقي" % ImportPickerLib.count_text(removed)
	_open_import_picker(notice, "", true)


func _open_file_dialog(mode: String) -> void:
	if mode == "import":
		_open_import_picker()
		return
	var bg := _script_tex(mode, 0)
	var dlg_script: Script = preload("res://scenes/deck_editor/deck_file_dialog.gd")
	var d: Node = dlg_script.new(
			bg, mode, _deck_files(), _script_tex(mode, 1), _script_tex(mode, 2), game)
	d.keep_after_confirm = mode == "export"
	if mode == "import":
		d.browse_external_ydc.connect(_open_external_ydc_picker)
	elif mode == "export":
		d.export_external_ydc.connect(_open_external_ydc_exporter)
	_file_dialog = d
	var ok: Layout = _script("dlg_%s_ok" % mode)
	var cancel: Layout = _script("dlg_%s_cancel" % mode)
	d.add_button("ok", Vector2(ok.position(0)), _tex(ok.resource(0)), _tex(ok.resource(1)))
	d.add_button("cancel", Vector2(cancel.position(0)), _tex(cancel.resource(0)), _tex(cancel.resource(1)))
	d.closed.connect(func(id: String) -> void:
		if id == "ok" and mode == "export":
			_export(d.chosen_name)
			return
		_modal = null
		_file_dialog = null
		if id == "ok":
			_import(d.chosen_name)
		else:
			Audio.play_sfx("%s/voice/internal/return.wav" % game))
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)
	_open_modal(d)


func _open_external_ydc_picker() -> void:
	var picker := FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray([
		"*.ydc,*.ydk,*.YDC,*.YDK;Deck files (YDC/YDK);application/octet-stream",
		"*.ydc,*.YDC;YDC Deck File;application/octet-stream",
		"*.ydk,*.YDK;YDK Deck File;text/plain",
		"*.*;All files;*/*"])
	add_child(picker)
	picker.files_selected.connect(func(selected_paths: PackedStringArray) -> void:
		picker.queue_free()
		_import_external_many(selected_paths))
	picker.canceled.connect(func() -> void:
		picker.queue_free())
	picker.popup_file_dialog()


## Varios archivos a la vez: se importan todos y el editor abre el primero.
func _import_external_many(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	var decks: Array = []
	for path: String in paths:
		var res := _import_ydc(path, "", false, false)
		if not bool(res.get("ok", false)):
			if str(res.get("error", "")) == "deck_refused":
				_message("warning", "dlg_ok_ok_derr", Vector2(-1, -1), PackedStringArray([_import_refusal_text(res)]))
			else:
				_import_error(0x1029, "dlg_ok_ok_derr")
			return
		decks.append(res["deck"])
		# Se comprueba el archivo en disco: la lista de mazos importados oculta las copias de mazos
		# preparados, asi que un archivo importado con ese nombre no apareceria en ella.
		if not FileAccess.file_exists(_decks_dir().path_join(str(res.get("name", "")) + ".ydc")):
			_import_error(0x1029, "dlg_ok_ok_derr")
			return
	if decks.is_empty():
		return
	if is_instance_valid(_file_dialog):
		_file_dialog.queue_free()
	_file_dialog = null
	_modal = null
	_accept_import(decks[0])


func _open_external_ydc_exporter() -> void:
	var exporter := FileDialog.new()
	exporter.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	exporter.access = FileDialog.ACCESS_FILESYSTEM
	exporter.use_native_dialog = true
	var suggested := "Deck.ydc"
	if is_instance_valid(_file_dialog) and _file_dialog.get("_name") is LineEdit:
		var typed: String = str(preload("res://scenes/deck_editor/deck_file_dialog.gd")._clean((_file_dialog.get("_name") as LineEdit).text))
		if typed != "":
			suggested = typed + ".ydc"
	exporter.current_file = suggested
	exporter.filters = PackedStringArray(["*.ydc;YDC Deck File;application/octet-stream"])
	add_child(exporter)
	exporter.file_selected.connect(func(selected_path: String) -> void:
		exporter.queue_free()
		var res := SaveData.export_ydc_deck(selected_path, game, _deck)
		if bool(res.get("ok", false)):
			_autosave_deck()
			_message("success", "dlg_ok_ok_export", Vector2(-1, -1), PackedStringArray(), func():
				if is_instance_valid(_file_dialog):
					_file_dialog.queue_free()
				_file_dialog = null)
		else:
			Audio.play_sfx("%s/voice/internal/unable.wav" % game)
			_resume_file_dialog())
	exporter.canceled.connect(func() -> void:
		exporter.queue_free())
	exporter.popup_file_dialog()


func _export(name: String, confirmed := false) -> void:
	var path := _decks_dir().path_join(name + ".ydc")
	if FileAccess.file_exists(path) and not confirmed:
		var d := PocDialog.new(_script_tex("overwrite", 0))
		var ok: Layout = _script("dlg_ow_ok")
		var cancel: Layout = _script("dlg_ow_cancel")
		d.add_button("ok", Vector2(ok.position(0)), _tex(ok.resource(0)), _tex(ok.resource(1)))
		d.add_button("cancel", Vector2(cancel.position(0)), _tex(cancel.resource(0)), _tex(cancel.resource(1)))
		d.closed.connect(func(id: String) -> void:
			_modal = null
			if id == "ok":
				_export(name, true)
			else:
				_resume_file_dialog())
		_open_modal(d)
		return
	if Ydc.save(path, _deck, SaveData.deck_file_header()):
		_autosave_deck()
		_message("success", "dlg_ok_ok_export", Vector2(-1,-1), PackedStringArray(), func():
			if is_instance_valid(_file_dialog): _file_dialog.queue_free()
			_file_dialog = null)
	else:
		Audio.play_sfx("%s/voice/internal/unable.wav" % game)
		_resume_file_dialog()


func _resume_file_dialog() -> void:
	if not is_instance_valid(_file_dialog): return
	_modal = _file_dialog
	_file_dialog.set("confirming", false)
	var name_edit: Variant = _file_dialog.get("_name")
	if name_edit is LineEdit:
		name_edit.mouse_filter = Control.MOUSE_FILTER_STOP


## 436bf0 -> 540450: carga incluso mazos incompletos; las cartas retiradas generan
## un aviso. 45ba80 caso4 recoge el mazo anterior solo al aceptar ese aviso.
func _import(name: String) -> void:
	var path := _decks_dir().path_join(name + ".ydc")
	var deck := Ydc.load(path)
	if deck.is_empty() or deck.main.size() > MAIN_MAX or deck.side.size() > SIDE_MAX or deck.fusion.size() > 15:
		_import_error(0x1029, "dlg_ok_ok_derr")
		return
	var head := Ydc.header(path)
	var expected := SaveData.deck_file_header()
	if head.size() != 8 or not Ydc.header_matches(head, expected):
		var cross := _import_ydc(path, name, false, false)
		if bool(cross.get("ok", false)):
			_accept_import(cross["deck"])
			return
	var cleaned: Dictionary = preload("res://core/native_deck_import.gd").filter(deck, game, SaveData.data.collection, _copy_limit, COPY_VARIANTS, CardDB.by_id)
	if not cleaned.removed.is_empty():
		var cross := _import_ydc(path, name, false, false)
		if bool(cross.get("ok", false)):
			_accept_import(cross["deck"])
			return
	_import_ydc(path, name, false, false)
	_accept_import(cleaned.deck)

## Texto de un import rechazado porque el dike trae cartas que esta version no tiene o no puede
## jugar. Se dicen los ids: el dike no entra a medias, y el jugador sabe que le sobra.
func _import_refusal_text(res: Dictionary) -> String:
	var lines := PackedStringArray(["لم يتم الاستيراد:"])
	var unknown: Array = res.get("unknown", [])
	if not unknown.is_empty():
		lines.append("بطاقات غير موجودة في نسختك (كود تالف): %s" % DeckCodeLib.describe(unknown))
	var unplayable: Array = res.get("unplayable", [])
	if not unplayable.is_empty():
		lines.append("بطاقات موجودة لكن نسختك لا تستطيع لعبها: %s" % DeckCodeLib.describe(unplayable))
	var overflow: Dictionary = res.get("overflow", {})
	for zone: String in ["main", "fusion", "side"]:
		if not overflow.has(zone):
			continue
		var part: Dictionary = overflow[zone]
		var zone_name: String = {"main": "الديك الرئيسي", "fusion": "ديك الدمج", "side": "الديك الجانبي"}[zone]
		lines.append("%s فيه %d بطاقة والحد %d" % [zone_name, int(part.get("cards", 0)), int(part.get("cap", 0))])
	return "\n".join(lines)


func _import_error(message_id: int, ok_script: String) -> void:
	var labels: Variant = Assets.dialog_texts()
	var text := str(labels[message_id]) if labels != null and message_id < labels.size() else ""
	_message("warning", ok_script, Vector2(-1, -1), PackedStringArray([text]))

func _accept_import(deck: Dictionary) -> void:
	_begin_replacement(deck)
	_clear_selection()
	_marks.clear()
	_undo.clear()
	_undo_at = 0
	_dirty = true
	_deck_cursor = {"zone": "main", "index": 0}
	_autosave_deck()
	Audio.play_sfx("%s/voice/internal/decide.wav" % game)


## Y45ba80 inicia +1cc=1; 457270 recoge las cartas antiguas antes de recargar.
func _begin_replacement(deck: Dictionary) -> void:
	_replacement = deck.duplicate(true)
	_replacement_phase = 1
	_sync_uids()
	_anim.clear()
	for z in 3:
		for uid in _uids[ZONES[z]]:
			_anim[uid] = CardMotion.gather(_pos[uid], _gather_center(z))

func _gather_center(zone: int) -> Vector2:
	var limits: Array = DECK_ZONES[game][ZONES[zone]]
	return Vector2(262 + (int(limits[2]) - 262 + _bag_shift()) / 2,
		(int(limits[3]) - int(limits[1])) / 2 + int(limits[1]))

func _replacement_tick() -> void:
	if _replacement_phase == 0:
		return
	for a in _anim.values():
		if a.has("mode") and not a.done:
			return
	if _replacement_phase == 1:
		# 457270 caso2 solo pasa a3; la recarga ocurre en la siguiente actualizacion.
		_replacement_phase = 2
		return
	_anim.clear()
	for z in 3:
		var zone: String = ZONES[z]
		_deck[zone] = _replacement.get(zone, []).duplicate()
		_uids[zone] = []
		# 457270 caso3 -> 456e70 -> 44fd40: grupo/ATK y criterio0.
		_deck_criteria[zone] = "default"
	_sort_deck()
	_relayout(true)
	_sort = "name"
	_view.clear()
	_build_trunk()
	_apply_view()
	_trunk_scroll = 0
	_trunk_cursor = 0
	# 457270 conserva el panel de detalle y limpia solo la seleccion fisica.
	_grab = 0
	_marks.clear()
	for z in 3:
		var zone: String = ZONES[z]
		for uid in _uids[zone]:
			_anim[uid] = CardMotion.settle(_gather_center(z), _pos[uid])
			_pos[uid] = _gather_center(z)
	_replacement = {}
	_replacement_phase = 0
	_autosave_deck()


# --- entrada ----------------------------------------------------------------------------

## Teclas mantenidas (0x538710). Las pruebas las fijan con _key_override.
func _key_held(key: Key) -> bool:
	if _key_override.has(key):
		return _key_override[key]
	return PlatformInput.key_pressed(key)


## Tabla 0x45c700: Shift 0xd, Ctrl 0xe, cancelar 0xc (Esc o Insert), Intro 6.
func _shift() -> bool:
	return _key_held(KEY_SHIFT)


func _ctrl() -> bool:
	return _key_held(KEY_CTRL)


func _cancel_held() -> bool:
	return _key_held(KEY_ESCAPE) or _key_held(KEY_INSERT)


func _enter_held() -> bool:
	return _key_held(KEY_ENTER) or _key_held(KEY_KP_ENTER)


func _key_pressed(key: Key) -> bool:
	return _keys_down.has(key)


## La posicion del raton se sigue aunque haya una ventana abierta (el cursor es propio).
func _input(event: InputEvent) -> void:
	if Game.has_active_root_dialog():
		return
	if event is InputEventKey:
		if (_search_edit != null and _search_edit.has_focus()) or (_popup_edit != null and _popup_edit.has_focus()):
			_nav_keys_held.clear()
			return
		var code: int = event.keycode if event.keycode != 0 else event.physical_keycode
		var native_key: bool = int(preload("res://core/duel_input.gd").slots(event, game)) != 0 or code in [KEY_SHIFT, KEY_CTRL, KEY_PAGEUP, KEY_PAGEDOWN, KEY_KP_SUBTRACT, KEY_KP_ADD]
		if event.pressed and native_key: _nav_keys_held[code] = true
		else: _nav_keys_held.erase(code)
	if event is InputEventMouse:
		_mouse = event.position
	# Onda del clic del puntero global (0x460120, +0x119 en 0x40c8c0), tambien con un cuadro
	# abierto.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cursor.click(event.position, true)


func _unhandled_input(event: InputEvent) -> void:
	if Game.has_active_root_dialog():
		return
	if _modal != null:
		return
	if _add_card_btn != null and _add_card_btn.visible and event is InputEventMouseButton:
		var add_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
		if _add_card_btn.get_rect().has_point(add_pos):
			return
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
			var key_ev2: InputEventKey = event as InputEventKey
			if key_ev2.pressed and key_ev2.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				_confirm_search(_search_edit.text)
				get_viewport().set_input_as_handled()
			elif key_ev2.pressed and key_ev2.keycode == KEY_ESCAPE:
				_search_edit.release_focus()
				DisplayServer.virtual_keyboard_hide()
				get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			var click_pos2: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
			if _search_box == null or not _search_box.get_rect().has_point(click_pos2):
				_search_edit.release_focus()
				DisplayServer.virtual_keyboard_hide()
				get_viewport().set_input_as_handled()
				return
	if _search_box != null and _search_box.visible and event is InputEventMouseButton:
		var local_btn: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
		if _search_box.get_rect().has_point(local_btn):
			return
	if _trunk_bar != null and _trunk_bar.handle(event):
		get_viewport().set_input_as_handled()
		return
	if _detail_scroll != null:
		if _detail_scroll.handle(event):
			get_viewport().set_input_as_handled()
			return
		# Y4478c0/Ka448910/Jo46f230: rueda solo a la izquierda de224.
		var step := 0
		if event is InputEventMouseButton and event.pressed and event.position.x < 224:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP: step = -19
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: step = 19
		if step != 0 and _detail_scroll.maximum > 0:
			_detail_scroll.set_value(_detail_scroll.value + step)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion:
		_mouse = event.position
		_hover = _button_at(event.position)
		return
	if event is InputEventMouseButton:
		_on_mouse_button(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_keys_down[event.keycode] = true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		# 434450: accion6 activa el boton solo con el puntero dentro de su rectangulo.
		var pointed := _button_at(_mouse)
		if pointed != "":
			_click_button(pointed)
			return
	if _enter_held():
		return   # Intro mantenido: las flechas mueven la carta senalada (45a7d0)
	if _navigate_event(event):
		return
	if _swap:
		return
	elif event.is_action_pressed("pc_filter"):
		_set_filter(FILTERS[wrapi(FILTERS.find(_filter) + 1, 0, FILTERS.size())])
	elif event.is_action_pressed("pc_sort"):
		_open_sort()
	elif event.is_action_pressed("pc_window"):
		if _nav_region == 4:
			_set_focus("deck")
		_toggle_window()


## 44bb30:+1d8, despues12 repite y retrocede a9 (cada4 ticks).
func _navigation_repeat() -> void:
	if _modal != null or _enter_held() or (_search_edit != null and _search_edit.has_focus()) or (_popup_edit != null and _popup_edit.has_focus()):
		_nav_hold_age = 0
		return
	var held := not _nav_keys_held.is_empty()
	# 45c990 muestrea grupos mantenidos, incluso si se pulsaron antes de entrar.
	var native: Script = preload("res://core/duel_input.gd")
	var defaults: Array = native.JOEY_DEFAULTS if game == "joey" else native.DEFAULTS
	var bindings: Dictionary = native.options(game).get("keys", {})
	for slot in defaults.size():
		for key in bindings.get(str(slot), defaults[slot]): held = held or _key_held(int(key))
	for key in [KEY_SHIFT, KEY_CTRL, KEY_PAGEUP, KEY_PAGEDOWN, KEY_KP_SUBTRACT, KEY_KP_ADD]:
		held = held or _key_held(key)
	_nav_hold_age = ((_nav_hold_age + 1) & 255) if held else 0
	if _nav_hold_age <= 12: return
	_nav_hold_age = 9
	for slot in [1, 2, 3, 4]:
		var group: Array = bindings.get(str(slot), defaults[slot])
		var fresh := false
		for key in group: fresh = fresh or _key_pressed(int(key))
		if fresh: continue # 44bb30 combina pulsacion/repeticion con OR, no dos movimientos.
		for key in group:
			if _key_held(int(key)):
				var event := InputEventKey.new()
				event.keycode = int(key)
				event.physical_keycode = int(key)
				event.pressed = true
				_navigate_event(event)
				break


## 447220/447260: cinco regiones, con saltos asimetricos de intercambio/bolsa.
func _change_nav_region(backwards: bool) -> void:
	if backwards:
		_nav_region = wrapi(_nav_region - 1, 0, 5)
		if _swap and _nav_region == 0: _nav_region = 1
		if _bag_shift() == 0 and _nav_region == 4: _nav_region = 3
	else:
		_nav_region = (_nav_region + 1) % 5
		if (_swap and _nav_region == 2) or (_bag_shift() == 0 and _nav_region == 4): _nav_region = 0
	if _nav_region == 1 and not (_swap and backwards) and _deck["main"].is_empty() and _deck["side"].is_empty() and _deck["fusion"].is_empty():
		_change_nav_region(backwards)
		return
	_set_focus(["header", "deck", "trunk", "win", "filters"][_nav_region])

func _navigate_event(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo: return false
	var native_slots: int = preload("res://core/duel_input.gd").slots(event, game)
	if (native_slots & (1 << (19 if game == "joey" else 11))) != 0:
		_change_nav_region(event.shift_pressed)
		return true
	var code: int = event.keycode if event.keycode != 0 else event.physical_keycode
	if code == KEY_KP_SUBTRACT:
		if _nav_region == 4: _set_focus("deck")
		_toggle_window()
		return true
	if code in [KEY_PAGEUP, KEY_PAGEDOWN] and _focus == "trunk" and not _swap:
		_trunk_scroll = clampi(_trunk_scroll + (-1 if code == KEY_PAGEUP else 1) * (5 if game == "joey" else 3), 0, maxi(0, _view.size() - TRUNK_ROWS))
		_trunk_cursor = _trunk_scroll + _nav_indices[2]
		_selected_trunk_id = int(_trunk_card().get("internal_id", -1))
		_show_detail(_trunk_card())
		return true
	var horizontal := -1 if native_slots & (1 << 3) else (1 if native_slots & (1 << 4) else 0)
	var vertical := -1 if native_slots & (1 << 1) else (1 if native_slots & (1 << 2) else 0)
	if horizontal == 0 and vertical == 0: return false
	if _focus == "none": _set_focus("header")
	if _focus == "deck":
		if horizontal != 0: _move_deck_horizontal(horizontal)
		else: _move(vertical)
	elif _focus == "trunk":
		if horizontal != 0:
			_trunk_scroll = clampi(_trunk_scroll + horizontal * (5 if game == "joey" else 3), 0, maxi(0, _view.size() - TRUNK_ROWS))
			_trunk_cursor = _trunk_scroll + _nav_indices[2]
			_selected_trunk_id = int(_trunk_card().get("internal_id", -1))
			_show_detail(_trunk_card())
			_keyboard_pointer()
		else:
			var row: int = _trunk_cursor - _trunk_scroll
			var desired := row + vertical
			row = clampi(desired, 0, TRUNK_ROWS - 1)
			if desired != row:
				_trunk_scroll = clampi(_trunk_scroll + vertical, 0, maxi(0, _view.size() - TRUNK_ROWS))
			_trunk_cursor = _trunk_scroll + row
			_selected_trunk_id = int(_trunk_card().get("internal_id", -1))
			_show_detail(_trunk_card())
			_keyboard_pointer()
		_nav_indices[2] = _trunk_cursor - _trunk_scroll
	else:
		var region := 4 if _focus == "filters" else 0
		if _focus != "win":
			_nav_indices[region] = wrapi(_nav_indices[region] + horizontal + vertical, 0, 7 if region == 4 else (1 if _swap else 3))
		_keyboard_pointer()
	return true


func _on_mouse_button(event: InputEventMouseButton) -> void:
	_mouse = event.position
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and not _swap:
			var step := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			var pointed := _button_at(event.position)
			if pointed == "filter_label" or _over_filter_button_column(event.position):
				_set_filter(FILTERS[wrapi(FILTERS.find(_filter) + step, 0, FILTERS.size())])
			else:
				_trunk_scroll = clampi(_trunk_scroll + step, 0, maxi(0, _view.size() - TRUNK_ROWS))
		return
	if event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	var left := event.button_index == MOUSE_BUTTON_LEFT
	# pulsados y soltados del tick (vt+0x14 / vt+0x30 del objeto raton DAT_005af864)
	if event.pressed:
		_latch["lp" if left else "rp"] = true
	else:
		_latch["lr" if left else "rr"] = true
	if not event.pressed:
		if _pressed != "" and _pressed == _button_at(event.position):
			_click_button(_pressed, not left)
		_pressed = ""
		return
	var button := _button_at(event.position)
	if button != "":
		_pressed = button


func _set_focus(focus: String) -> void:
	_focus = focus
	var regions := ["header", "deck", "trunk", "win", "filters"]
	if regions.has(focus): _nav_region = regions.find(focus)
	if focus == "deck":
		_selected_trunk_id = -1
		if _deck[_deck_cursor["zone"]].is_empty():
			_move_deck_zone(1)
	elif focus == "trunk" and not _swap:
		_selected_trunk_id = int(_trunk_card().get("internal_id", -1))
	else:
		_selected_trunk_id = -1
	_show_detail(_trunk_card() if focus == "trunk" else _deck_card())
	_keyboard_pointer()
	Audio.play_sfx("%s/voice/internal/cursor.wav" % game)


func _move(step: int) -> void:
	if _focus == "trunk" and not _swap:
		_trunk_cursor = clampi(_trunk_cursor + step, 0, maxi(0, _view.size() - 1))
		if _trunk_cursor < _trunk_scroll:
			_trunk_scroll = _trunk_cursor
		elif _trunk_cursor >= _trunk_scroll + TRUNK_ROWS:
			_trunk_scroll = _trunk_cursor - TRUNK_ROWS + 1
		_selected_trunk_id = int(_trunk_card().get("internal_id", -1))
		_show_detail(_trunk_card())
	else:
		var zone: String = _deck_cursor["zone"]
		# ASM44bd8b: el stride+1d4 es comun a las tres zonas.
		var target: int = _deck_cursor["index"] + step * _per_row()
		if target >= 0 and target < _deck[zone].size():
			_deck_cursor["index"] = target
		else:
			_deck_cursor["index"] = 0
			_move_deck_zone(step)
		_show_detail(_deck_card())
	_keyboard_pointer()
	Audio.play_sfx("%s/voice/internal/cursor.wav" % game)


func _move_deck_horizontal(step: int) -> void:
	var ids: Array = _deck[_deck_cursor["zone"]]
	var target: int = _deck_cursor["index"] + step
	if ids.is_empty():
		return
	# 44bb30 caso1: derecha/izquierda envuelven dentro de la zona.
	_deck_cursor["index"] = wrapi(target, 0, ids.size())
	_show_detail(_deck_card())
	_keyboard_pointer()
	Audio.play_sfx("%s/voice/internal/cursor.wav" % game)


## 44bb30 lleva el puntero a esquina(+2,alto-2), bolsa(707+shift,67+56r).
func _keyboard_pointer() -> void:
	if not preload("res://core/duel_input.gd").pointer_motion(game):
		return
	var target: Vector2
	if _focus in ["header", "win", "filters"]:
		var name: String = ["btn_back", "btn_load", "btn_save"][_nav_indices[0]] if _focus == "header" else ("kbtn_win" if _focus == "win" else FILTER_BUTTONS[_nav_indices[4]])
		var buttons := _buttons()
		if not buttons.has(name): return
		var bounds: Rect2 = buttons[name].rect
		target = bounds.position + Vector2(int(bounds.size.x) / 2, int(bounds.size.y) / 2)
	elif _focus == "trunk":
		target = Vector2((711 if game == "joey" else 707) + _bag_shift(), (68 if game == "joey" else 67) + (_trunk_cursor - _trunk_scroll) * _trunk_pitch())
	else:
		if _deck[_deck_cursor.zone].is_empty():
			return
		target = _deck_card_pos(_deck_cursor.zone, _deck_cursor.index) + Vector2(2, CARD_H - 2)
	_glide = {"from": _mouse, "delta": target - _mouse, "k": 0, "at": _mouse}


## Pasa a la zona siguiente/anterior con cartas (principal -> side -> fusion).
func _move_deck_zone(step: int) -> void:
	var zones := ["main", "side", "fusion"]
	var i = zones.find(_deck_cursor["zone"])
	for n in range(1, 3):
		var z: String = zones[wrapi(i + step * n, 0, 3)]
		if not _deck[z].is_empty():
			_deck_cursor = {"zone": z, "index": 0}
			return


func _over_filter_button_column(pos: Vector2) -> bool:
	var buttons := _buttons()
	var column := Rect2()
	var found := false
	for name in FILTER_BUTTONS:
		if not buttons.has(name):
			continue
		var rect: Rect2 = buttons[name]["rect"]
		column = rect if not found else column.merge(rect)
		found = true
	return found and column.has_point(pos)


func _button_at(pos: Vector2) -> String:
	var buttons := _buttons()
	for name in buttons:
		if name == "swap_arrow":
			continue   # 459c10 solo dibuja la flecha
		if buttons[name]["rect"].has_point(pos):
			return name
	for name in ["btn_back", "btn_load", "btn_save", "kbtn_win", "filter_label", "sort"]:
		if buttons.has(name) and (buttons[name]["rect"] as Rect2).grow(5).has_point(pos):
			return name
	return ""


func _click_button(name: String, right := false) -> void:
	match name:
		"btn_back":
			_leave()
		"btn_save":
			_open_file_dialog("export")
		"btn_load":
			_open_file_dialog("import")
		"kbtn_win":
			_toggle_window()
		"kbtn_all":
			_set_filter("all")
		"filter_label":
			_set_filter(FILTERS[wrapi(FILTERS.find(_filter) + (-1 if right else 1), 0, FILTERS.size())])
		"sort":
			_open_sort()
		_:
			var filter := _filter_of_button(name)
			if filter != "":
				# pulsar el filtro activo lo quita
				_set_filter("all" if filter == _filter else filter)


# --- tick nativo (45b6e0 / 459c10 -> 45a7d0) ---------------------------------------------

func _native_tick() -> void:
	if _modal is PocDialog: _modal.native_tick()
	_navigation_repeat()
	_held_phase = _pulse_phase
	_advance_bag()
	_replacement_tick()
	_glide_step()
	# 45b6e0: con el raton quieto, al 4.o tick (+0x5924) muestra la carta senalada; 459c10
	# (+0x4f8) en cuanto esta quieto y hay carta senalada.
	if _replacement_phase == 0 and _mouse == _last_mouse:
		var still := _still
		_still += 1
		if _grab != 0 and (_swap or still == 3):
			var id := _key_id(_grab)
			if id >= 0 and int(_detail_card.get("internal_id", -1)) != id:
				_show_detail(CardDB.by_id(id))
	else:
		_still = 0
	_last_mouse = _mouse
	if _modal == null:
		_deck_tick()
	_latch = {"lp": false, "rp": false, "lr": false, "rr": false}
	_keys_down.clear()
	_advance_anims()
	_advance_new()
	_detail_flip.tick()


## 0x45a7d0: raton y teclado del mazo en un tick.
func _deck_tick() -> void:
	if _replacement_phase != 0:
		return
	var pos := _mouse
	var lp: bool = _latch["lp"]
	var rp: bool = _latch["rp"]
	var lr: bool = _latch["lr"]
	var rr: bool = _latch["rr"]
	var shift := _shift()
	var ctrl := _ctrl()
	var cancel := _cancel_held()
	var zone := _zone_at(pos)
	if _held == 0:
		_grab = 0
	# Un toque no es un arrastre: la carta no se levanta hasta salir de DRAG_SLOP, y si se
	# suelta antes, no hay arrastre que soltar (ni reordenar) en el tick del soltado.
	if _drag_pending:
		if pos.distance_to(_drag_origin) > DRAG_SLOP:
			_drag_pending = false
			_dragging = true
		elif lr or rr:
			_drag_pending = false
	# Ctrl+Z deshace (con Shift rehace) y Ctrl+Y rehace (45a560)
	if not _animating and ctrl:
		if _key_pressed(KEY_Z):
			_undo_step(shift)
		elif _key_pressed(KEY_Y):
			_undo_step(true)
	var hit := _hit_at(pos)
	if not _dragging and not hit.is_empty() and _held == 0:
		_grab = hit["key"]
	var was_dragging := _dragging
	var just_held := false
	if lp and not _animating:
		if hit.is_empty():
			# hueco: empieza el rectangulo (fuera de la bolsa) y sin Ctrl borra la seleccion
			if zone != BAG:
				_rect_state = 1
				if not ctrl:
					_sel_zone = zone
			_toggle = false
			if zone in [0, 1, 2]:
				if not ctrl:
					_selected_trunk_id = -1
					_clear_selection()
					_refresh_add_card_button()
				elif _held != 0:
					_marks[_held] = true
					_held = 0
		else:
			_search_selected_id = -1
			_search_selected_key = 0
			var key: int = hit["key"]
			var src: int = hit["zone"]
			SaveData.mark_seen(_key_id(key))
			_selected_trunk_id = _key_id(key) if src == BAG else -1
			if _sel_zone != zone:
				_clear_selection()
			if not ctrl:
				_sel_zone = zone
			if src == BAG:
				# desde la bolsa hace falta alguna copia libre y no llevar Shift
				var free := _remaining(_key_id(key))
				if free != 0 and not shift:
					_drag_pending = true
					_drag_origin = pos
				_bag_clone = {"key": key, "faded": free < 2}
			elif not shift and not ctrl:
				_drag_pending = true
				_drag_origin = pos
			_src_zone = src
			_src_index = hit["index"]
			if not shift and not ctrl and key == _grab:
				if _marks.is_empty() and _held == 0:
					_held = key
					just_held = true
					_anchor = {"zone": src, "index": hit["index"]}
			if key != _held:
				_toggle = false
			if shift and src != BAG:
				_range_select(hit, was_dragging)
				if _held != 0 and not just_held:
					_marks[_held] = true
					_held = 0
			elif not ctrl or src == BAG:
				# sobre una no marcada: se borran las marcas y se agarra solo esa
				if not was_dragging and _held != key and not _marks.has(key):
					_clear_selection()
					_held = key
					_grab = key
					_anchor = {"zone": src, "index": hit["index"]}
					_show_detail(CardDB.by_id(_key_id(key)))
				_refresh_add_card_button()
			elif not was_dragging and _sel_zone == src:
				# Ctrl+clic alterna la marca
				if _held != 0 and not just_held:
					_marks[_held] = true
					_held = 0
				if _marks.has(key):
					_marks.erase(key)
				else:
					_marks[key] = true
				_dragging = false
				_show_detail(CardDB.by_id(_key_id(key)))
	if cancel:
		_held = 0
		_toggle = false
		_clear_selection()
	if not _animating and _enter_held() and not hit.is_empty():
		_enter_move(hit, shift)
	if lr:
		# soltar sobre la propia carta retenida alterna +0xcc0 (sigue retenida)
		if not hit.is_empty() and hit["key"] == _held:
			_toggle = not _toggle
		if not _toggle:
			_held = 0
		_dragging = false
		_bag_clone = {}
		_rect_state = 3
	if rp or _key_pressed(KEY_KP_ADD):
		if not _animating:
			if _held == 0 and not _dragging and _rect_state == 0:
				_open_sort(Vector2(400, 300))
			else:
				# cancelar: suelta todo sin sonido
				_held = 0
				_dragging = false
				_clear_selection()
				_rect_state = 3
				_toggle = false
	_update_cursor(zone, was_dragging, cancel)
	if not rp and not lp and not rr and not lr:
		if not _animating and _held != 0 and ctrl and _key_pressed(KEY_A):
			_select_all()
	if lr and _src_zone != -1 and _src_zone != zone and zone != -1:
		if (shift and _src_zone == BAG and _held != 0 and _bag_free(_src_index) != 0) or was_dragging:
			_drop(zone, true, shift)
			_toggle = false
			if _src_zone == BAG:
				_grab = 0
			_refresh_add_card_button()
	if lp:
		# 44c8a0: desfase carta - raton de lo que se arrastra, al pulsar
		for key in _moved_keys(_src_zone):
			var center: Vector2 = _bag_center(_bag_row_of(key)) if key < 0 else _pos.get(key, Vector2.ZERO)
			_offsets[key] = center - pos
	_rect_tick(pos, ctrl)


func _bag_free(row: int) -> int:
	if row < 0 or row >= _bag_rows():
		return 0
	return _remaining(_key_id(_bag_key(row)))


## Shift+clic: marca desde el ancla (+0x1c0) hasta la carta, en la zona de esta.
func _range_select(hit: Dictionary, was_dragging: bool) -> void:
	if was_dragging:
		return
	var same_zone: bool = _held != 0 and hit["key"] != _held and _key_zone(_held) == hit["zone"]
	if not (same_zone or (_anchor["index"] != -1 and _held == 0)):
		return
	for key in _uids[ZONES[_src_zone]]:
		_marks.erase(key)
	var uids: Array = _uids[ZONES[hit["zone"]]]
	var from: int = _anchor["index"]
	if from < 0 or from >= uids.size():
		return
	var to: int = hit["index"]
	for i in range(mini(from, to), maxi(from, to) + 1):
		_marks[uids[i]] = true


## Ctrl+A con una carta retenida: marca toda la zona del ancla.
func _select_all() -> void:
	var z: int = _anchor["zone"]
	if z == BAG:
		for r in _bag_rows():
			_marks[_bag_key(r)] = true
	elif z >= 0:
		for key in _uids[ZONES[z]]:
			_marks[key] = true
	_marks[_held] = true
	_rect_state = 3
	_toggle = false
	_held = 0


## Intro mantenido + flecha (0x538770): izquierda principal, arriba Side, derecha Fusion,
## abajo bolsa, con la carta bajo el puntero.
func _enter_move(hit: Dictionary, shift: bool) -> void:
	var dest := -1
	if _key_pressed(KEY_LEFT):
		dest = 0
	if _key_pressed(KEY_UP):
		dest = 1
	if _key_pressed(KEY_RIGHT):
		dest = 2
	if _key_pressed(KEY_DOWN):
		dest = BAG
	if dest == -1:
		return
	SaveData.mark_seen(_key_id(hit["key"]))
	_src_index = hit["index"]
	_src_zone = hit["zone"]
	if hit["zone"] != BAG or _remaining(_key_id(hit["key"])) != 0:
		_drop(dest, false, shift)
	_clear_selection()


## Cursor "over" si lo agarrado no puede ir a la zona del puntero; se evalua solo al
## cambiar de zona (+0x970) y con la primera carta que se mueve.
func _update_cursor(zone: int, was_dragging: bool, cancel: bool) -> void:
	if not was_dragging:
		_cursor_over = false
		return
	if _over_zone == zone:
		return
	var src := _src_zone
	var keys := _moved_keys(src)
	var over := cancel
	if not keys.is_empty():
		over = true
		if zone != src and _capacity_ok(zone, keys.size()) and _rule_ok(_key_id(keys[0]), src, zone):
			over = false
	if _swap:
		var balance := -_swap_balance() + (keys.size() if zone != 0 else -keys.size())
		over = over or zone == BAG or balance > 15 or balance < -15
	_cursor_over = over and zone != src
	_over_zone = zone


## 453560: rectangulo de seleccion (+0xb2c: 1 empezar, 2 activo, 3 terminar, 4 con marcas).
func _rect_tick(pos: Vector2, ctrl: bool) -> void:
	var x := int(pos.x)
	var y := int(pos.y)
	var right := 679 + (0 if _swap else _bag_shift())
	if _rect_active:
		x = clampi(x, ZONE_LEFT, right)
		y = clampi(y, 0, 599)
		_rect = Rect2(_rect_start, Vector2.ZERO).expand(Vector2(x, y))
		_rect_mark(ctrl)
	if _rect_state == 1:
		if x > ZONE_LEFT and x < right:
			_rect_start = Vector2(x, y)
			_rect = Rect2(_rect_start, Vector2.ZERO)
			_rect_active = true
			_rect_state = 2
		else:
			_rect_state = 0
	elif _rect_state == 3:
		_rect_active = false
		_rect_state = 4 if _marks.keys().any(func(k): return k > 0) else 0


## Marca las cartas de la zona de la seleccion que tocan el rectangulo; sin Ctrl las demas
## se desmarcan. El ancho util de cada carta llega hasta la siguiente (la ultima de cada
## fila usa el ancho entero); en vertical solo se miran tres casos, como el original.
func _rect_mark(ctrl: bool) -> void:
	var z := _sel_zone
	if z < 0 or z > 2:
		return
	var uids: Array = _uids[ZONES[z]]
	var per_row := _per_row() if z == 0 else uids.size()
	var l := int(_rect.position.x)
	var r := int(_rect.end.x)
	var t := int(_rect.position.y)
	var b := int(_rect.end.y)
	var in_row := 0
	for i in uids.size():
		var c := _card_center(z, i)
		var width := CARD_W
		in_row += 1
		if i == uids.size() - 1 or in_row == per_row:
			in_row = 0
		else:
			width = int(_card_center(z, i + 1).x) - int(c.x)
		if not ctrl:
			_marks.erase(uids[i])
		var left := int(c.x) - CARD_W / 2
		var right := left + width
		var top := int(c.y) - CARD_H / 2
		var bottom := int(c.y) + CARD_H / 2
		var horizontal := (l < left and left < r) or (l < right and right < r) \
				or (left < l and l < right) or (left < r and r < right)
		var vertical := (t < top and top < b) or (t < bottom and bottom < b) or (top < t and t < bottom)
		if horizontal and vertical:
			_marks[uids[i]] = true


## 44f920 crea el objeto de fila; 447ed0 baja5 de2 en2 y avanza al llegar0.
## 44ea60 dibuja con fase0..255 (paso4); no se modifica al interpolar/redibujar.
func _advance_new() -> void:
	var active := {}
	if _swap:
		return
	for row in _bag_rows():
		var id := int(_view[_trunk_scroll + row]["internal_id"])
		if SaveData.is_seen(id):
			continue
		active[row] = true
		var a: Dictionary
		if not _new_rows.has(row):
			a = {"frame": 0, "counter": 5, "phase": 0, "alpha": 0, "age": 0}
			_new_rows[row] = a
		else:
			a = _new_rows[row]
			if a.counter == 0:
				a.counter = 5
				a.frame = (int(a.frame) + 1) % 5
			else:
				a.counter = maxi(0, int(a.counter) - 2)
		var phase: int = a.phase
		a.alpha = 255
		if phase < 64:
			a.alpha = DuelVisualMath.cos_fx(phase * 2 - 128) >> 8
		elif phase >= 192:
			a.alpha = DuelVisualMath.cos_fx((phase - 192) * 2) >> 8
		a.phase = (phase + 4) & 255
		a.age = int(a.get("age", 0)) + 1
		# One full native blink cycle is enough to consider the card seen. Mark it in
		# memory only; the existing deck-editor leave path persists it with the save.
		if int(a.age) >= 64:
			SaveData.mark_seen(id)
	for row in _new_rows.keys():
		if not active.has(row):
			_new_rows.erase(row)
