extends Node2D
## Visor de repeticiones del duelo ("Repeticion" y "Tutorial" del submenu de duelo).
##
## Ejecuta las .ydr originales con el nucleo portado (duel/core) y dibuja el estado despues de
## cada comando: campo, manos, LP, fase y los textos de los tutoriales. La cola de presentación
## reproduce los recursos originales y detiene el motor durante cada secuencia visual.
##
## 4379d0: modo4 cancela con la accion0; modo5 sale con entrada de teclado/raton.
## El motor y la presentacion avanzan a ritmo nativo (NativeClock.HZ); al terminar vuelven al titulo.

const FIELD_X := 230
## COLORREF de Joey41be80: nombre101010, tipo1e49b4, descripcion/ATK0b586e.
## Yugi y Kaiba conservan los colores claros de su panel oscuro.
const DETAIL_COLORS := {
	"yugi": {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff", "stats": "#ffff00"},
	"kaiba": {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff", "stats": "#ffff00"},
	"joey": {"name": "#101010", "type": "#8f2c0b", "body": "#2b1d03", "stats": "#3b2704"},
}
const CARD_SIZE := DuelGeometry.FIELD_SIZE
const JoeyPile = preload("res://scenes/duel/joey_pile.gd")
## The green dot on the Extra Deck pile and on the card that has the route (see extra_mark.gd).
const ExtraMark = preload("res://scenes/duel/extra_mark.gd")
const HAND_SIZE := DuelGeometry.HAND_SIZE
const PHASE_NAMES := ["dr", "st", "m1", "ba", "m2", "en"]
const PHASES := ["Robo", "Espera", "Principal 1", "Batalla", "Principal 2", "Final"]
const PHASES_AR := ["السحب", "الاستعداد", "الرئيسية 1", "المعركة", "الرئيسية 2", "النهاية"]
const PHASES_EN := ["Draw", "Standby", "Main 1", "Battle", "Main 2", "End"]
const SPEEDS := [0.6, 0.3, 0.12, 0.04]
## El suelo es un criterio de legibilidad, no un limite de renderizado; 10 px es el minimo aceptado actualmente.
const DESC_FONT_FLOOR := 10
## El velo que avisa de que queda texto bajo el borde ocupa una decima parte del recuadro, no un
## alto fijo: el recuadro cambia de alto entre juegos y con la fila de estadisticas, y el aviso
## tiene que tapar la misma proporcion del texto en todos.
const DESC_FADE_SHARE := 0.10
## Comandos del guion de los tutoriales que solo mueven el cursor o esperan: pasan rapido.
const FAST_OPS := [0xeb, 0xec, 0xee, 0xef, 0xf0, 0xf2, 0xf3, 0xf6, 0xf9, 0xfa, 0x12]
const MUSIC := {
	"yugi": ["yugi/voice/stream/stage1.wav", "yugi/voice/stream/tutorial.wav"],
	"kaiba": ["kaiba/voice/stream/m_duel1.wav", "kaiba/voice/stream/m_tuto.wav"],
	"joey": ["joey/voice/stream/m_duel2.wav", "joey/voice/stream/m_duel2.wav"],
}

static var _next_demo := {}

var game: String
var kind: String
var _lesson := 0
var _files: Array[String] = []
var _index := 0
var _duel: Duel
var _dialogs: Array = []
var _replay_clock := 0.0
var _wait := 0.0
var _text := ""
## Paginas pendientes del texto en curso (el original las separa con <HR>).
var _pages: PackedStringArray = []
var _finished := false
var _kaiba_demo := false
## Estado del objeto: +0x15c jugador, +0x160 fase mostrada, +0x164 fundido de la fase actual,
## +0x168 volteo de entrada, +0x16c ficha iluminada (0x4614b0: 0x15c = DAT_005af770,
## 0x160 = -1, 0x164 = 0x100, 0x168 = 0x200, 0x16c = -1).
var _ph_p := 0
var _ph_phase := -1
var _ph_fade := 0x100
var _ph_intro := 0x200
var _ph_drawn := []
var _phase_layer: Node2D
## Kaiba (Kaiba_Pc.exe, objeto 0x463600 con vtable 0x59f9a8, mismo estado +0x15c..+0x16c):
## phase.txt trae ph_b_* (jugador 0) y ph_r_* (jugador 1), tiras de 8 celdas de 29 x 65, en
## x=220, y=69+80k, y ph_mask (indice 12). Posiciones [x, y] leidas del .txt por indice.
var _ph_pos: Array[PackedInt32Array] = []

var _board := Node2D.new()
var _info: Label
var _log: Label
var _visual: Node2D
var _visual_event_pos := 0
var _preview := Sprite2D.new()
## Texto del panel de detalle (FUN_00412410): nombre, [tipo] y descripcion con sus colores.
var _description := RichTextLabel.new()
## Tamano de letra con el que se dibuja la descripcion y si aun asi no cabe (recuadro desplazable).
var _desc_font := 0
var _desc_overflows := false
var _desc_fade: TextureRect
var _detail_reveal := preload("res://core/card_detail_reveal.gd").new()
## "ATK/%4d DEF/%4d" de los monstruos, aparte y abajo a la derecha (0x412410, tamano 0xd).
var _detail_stats := Label.new()
var _detail_icons: Node2D
var _preview_card_id := -1
var _preview_eff_type := 0
var _dna_chosen := 0
var _preview_live_type := -1
var _preview_overlay: Node2D  # card_type_overlay.gd: tipo vivo sobre la cara impresa
var _preview_from_rival_hand := false
var _rival_hand_face_up := false
var _preview_hover_point := Vector2(-9999, -9999)
var _preview_hover_ticks := 0
var _dialog_box: Node2D
## Joey 41b050 llegado del motor en este tick (normal_duel._collect_events).
var _detail_this_tick := false
static var _oriented_hand_textures := {}
static var _native_hand_textures := {}
var _hover_card: Dictionary = {}
var _hit_cards: Array[Dictionary] = []
static var _joey_excluded_masks: Dictionary = {}
static var _shared_add_material: CanvasItemMaterial
var _hand_positions: Dictionary = {}
## Índices de cartas por hueco: la compactación del núcleo no cambia su posición visual.
var _hand_cards := [[], []]
## Recuento con el que se coloca la fila de cada mano: el de la MANO REAL en la memoria del motor.
var _hand_counts := [0, 0]
## El recuento de mano con el que se DIBUJO la fila por ultima vez. El redibujo ligero sale antes de
## reconstruir los sprites, asi que sin esto un cambio de recuento que llegue por esa via no se dibuja
## hasta que otra cosa fuerce un redibujo completo: la carta "todavia no esta", que es el informe del
## jugador. Medido en tests/duel_harness/hand_row_gate_test (F1): memoria 6 -> 7, fila 6 -> 6.
var _drawn_hand_counts := [-1, -1]
## Lo que la fila pedia y lo que dibujo en ESTE redibujo (:1375).
var _layout_rows := [0, 0]
var _drawn_rows := [0, 0]
var _hand_clock := 0.0
## Las manos se recolocan 3/4 por tick: se dibujan mezcladas entre ticks (clave p * 256 + i).
var _hand_blend := NativeBlend.new()
var _hand_sprites: Array = []   # [clave, Sprite2D, posicion del tick]
var _field_visual: Node2D
var _blocked_zones: Node2D
## Lectura de rendimiento: fps, ms por fotograma y reparto entre el tablero, la presentacion,
## el paso del motor y el resto. Solo mide; no cambia lo que se dibuja, ni cuando, ni cuanto
## dura nada. La etiqueta se reescribe una vez por segundo, no una vez por fotograma.
var _perf_label: Label = null
var _perf_last_us := 0
var _perf_board_us := 0
var _perf_pres_us := 0
var _perf_engine_us := 0
var _perf_frames := 0
var _perf_frame_sum := 0
var _perf_board_sum := 0
var _perf_pres_sum := 0
var _perf_engine_sum := 0
var _perf_clock := 0
var _card_stats: DuelCardStats
## Iconos de vinculo con el cursor sobre una carta (FUN_00408360, affect.txt).
var _affect: DuelAffect
## Cristal con agua y LP (FUN_0045d890).
var _life: DuelLifePoints
var _stats_clock := 0.0
var _cursor_visual: Node2D
var _pointer_pos := Vector2.ZERO
var _pointer_pressed := false
var _cursor_context: Array = []
var _tutorial: Node2D

func _setup_presentation(conceal_hand: bool = false) -> void:
	_duel.card_screen_position_query = _native_card_position
	# ATK/DEF de los monstruos (0x410890): sobre las cartas y bajo las animaciones.
	_card_stats = DuelCardStats.new()
	add_child(_card_stats)
	_affect = DuelAffect.new()
	add_child(_affect)
	if _life == null:
		_life = DuelLifePoints.new()
		add_child(_life)
	_life.setup(game)
	_visual = preload("res://scenes/duel/duel_presentation.gd").new(game, conceal_hand)
	_visual.uncollected_events = func() -> bool: return _duel != null and _visual_event_pos < _duel.events.size()
	add_child(_visual)
	_card_stats.setup(_duel, game, _visual.table)
	_affect.setup(_duel, game)
	_card_stats.hides_at = func(pos: Vector2) -> bool: return _visual.hides(pos)
	_visual_event_pos = 0
	_visual.reset(_duel)
	if _field_visual != null: _field_visual.reset(_duel, game)
	if _blocked_zones != null: _blocked_zones.refresh(_duel, 0)
	_visual.native_field_tick = func(tick: int) -> void:
		if _field_visual != null: _field_visual.native_tick(_duel, game, tick)
	_visual.hand_positions = _hand_positions

func _native_card_position(p: int, loc: int, i: int) -> Vector2:
	var count := _duel.m.u8(DuelMem.pl(p) + DuelMem.P_HAND_N)
	if loc == 11:
		if i >= count: return Vector2(525,600 if p == 0 else 0)
		return _hand_positions.get(p * 256 + i, DuelGeometry.hand(p,i,count))
	if loc in DuelCardTable.PILES and _visual != null:
		return _visual.pile_object_position(p, loc, i)
	return DuelGeometry.location(p,loc,i,count)

func _collect_visual_events() -> bool:
	if _visual == null: return false
	var revision: int = _visual.table.revision
	var was_busy: bool = _visual.busy()
	var had_overlays: bool = not _visual.overlays.is_empty()
	var prev_active_mode: String = str(_visual.active.get("mode", ""))
	var prev_active_center: Variant = _visual.active.get("center", Vector2.ZERO)
	_sync_hand_layout()
	while _visual_event_pos < _duel.events.size():
		var event: Dictionary = _duel.events[_visual_event_pos]
		if _tutorial != null: _tutorial.event(event)
		if _tutorial != null and event.get("kind", "") == "tutorial_bubble": _log.hide()
		if _kaiba_demo and event.get("kind", "") == "phase":
			_phase_panel_set(int(event["p"]) & 1, int(event["phase"]))
		_visual.enqueue(event, _duel)
		if kind == "demo": _detail_event(event)
		if _cursor_visual != null: _cursor_visual.event(event, _duel)
		_visual_event_pos += 1
	# Encolar un vuelo o efecto puede ocultar/mostrar cartas de la mesa entre ticks.
	var visual_changed: bool = (was_busy != _visual.busy()) \
		or (had_overlays != (not _visual.overlays.is_empty())) \
		or (prev_active_mode != str(_visual.active.get("mode", ""))) \
		or (prev_active_center != _visual.active.get("center", Vector2.ZERO))
	if revision != _visual.table.revision or visual_changed:
		var table_moved: bool = revision != _visual.table.revision
		_table_revision = _visual.table.revision
		_redraw(not table_moved)
	return _visual.busy() or (_tutorial != null and _tutorial.busy())

## Cuándo un redibujo tiene que REHACER el tablero entero en vez de repintar los sprites que ya hay.
## La referencia tiene un solo `_redraw()` (ref replay_viewer.gd:799) y todos sus disparadores -ref
## :146, y el anfitrion en vivo ref normal_duel.gd:391-396- rehacen el tablero: crear o destruir un
## sprite siempre esta permitido. El camino ligero que anadimos aqui NO puede crear sprites (:1233
## sale antes del borrado y de la creacion de la fila), asi que solo vale mientras un vuelo CONTINUA.
## Si el motivo del redibujo es un cambio de estado -un vuelo que termina, un overlay que se va, la
## mano que cambio de recuento, la cara del rival- el objeto que dejo de estar `moving` necesita
## sprite, y un ligero lo deja sin dibujar hasta el siguiente completo: en un tablero quieto eso es
## un toque, que es lo que el jugador reporta (1.10.5: la mano y la carta que baja).
static func repaint_needs_full(hands_changed: bool, table_changed: bool, visibility_changed: bool, state_changed: bool) -> bool:
	return hands_changed or table_changed or visibility_changed or state_changed


## Lo que se anota como "dibujado" para una fila de la mano al final de un completo: el recuento que
## se dibujo de verdad, o -1 si la fila no se dibujo entera (una carta en vuelo se salta en :1333, o
## la mesa va corta respecto del recuento de la mano). Anotar el recuento completo con una carta sin
## sprite hace que el guardian ligero (:1237) mienta y no vuelva a redibujar esa fila.
static func drawn_row_record(layout_count: int, drawn: int) -> int:
	return layout_count if drawn >= layout_count else -1


func _advance_visual(delta: float) -> bool:
	if _cursor_visual != null: _cursor_visual.advance(delta)
	var hands_changed := _advance_hands(delta)
	# Un redibujo LIGERO no puede crear un sprite: _redraw sale en :1179, antes del borrado y de la
	# creacion de la fila (:1186, :1271/:1282). Pedirlo cuando el recuento de la mano cambio dejaba la
	# carta sin dibujar hasta el siguiente redibujo completo - y con la reparacion de la mesa cerrada
	# (:1652: hay un evento en curso) ese completo podia tardar toda la resolucion. El recuento manda:
	# si cambio, completo; si no, ligero como siempre.
	if _visual == null: return false
	var was_busy: bool = _visual.busy()
	var had_overlays: bool = not _visual.overlays.is_empty()
	var prev_active_empty: bool = _visual.active.is_empty()
	var prev_active_mode: String = str(_visual.active.get("mode", ""))
	var prev_active_center: Variant = _visual.active.get("center", Vector2.ZERO)
	var prev_overlay_count: int = _visual.overlays.size()
	var previous_tick: int = _visual.visual_tick
	_visual.advance(delta)
	var native_advanced: bool = _visual.visual_tick != previous_tick
	if _blocked_zones != null and native_advanced: _blocked_zones.refresh(_duel, _visual.visual_tick)
	var table_changed: bool = _visual.table.revision != _table_revision
	_table_revision = _visual.table.revision
	if game == "joey" and native_advanced and not table_changed:
		for p in 2:
			var pile: Dictionary = _visual.table.piles[p][DuelMem.LOC_BANISH]
			if JoeyPile.excluded_flash(pile, previous_tick) != JoeyPile.excluded_flash(pile, _visual.visual_tick):
				table_changed = true
	var visibility_changed: bool = _visual.hand_face_up(1) != _rival_hand_face_up
	var visual_state_changed: bool = (was_busy != _visual.busy()) \
		or (had_overlays != (not _visual.overlays.is_empty())) \
		or (prev_active_empty != _visual.active.is_empty()) \
		or (prev_active_mode != str(_visual.active.get("mode", ""))) \
		or (prev_active_center != _visual.active.get("center", Vector2.ZERO)) \
		or (prev_overlay_count != _visual.overlays.size())
	# Un cambio de CENTRO no es una transicion: el objeto activo se mueve en cada tick de un vuelo y
	# no crea ni destruye nada, asi que sigue por el camino ligero. Todo lo demas -un vuelo que
	# empieza o termina, un overlay que aparece o se va, la zona activa que cambia, la mano- si lo es.
	var transition_changed: bool = (was_busy != _visual.busy()) \
		or (had_overlays != (not _visual.overlays.is_empty())) \
		or (prev_active_empty != _visual.active.is_empty()) \
		or (prev_active_mode != str(_visual.active.get("mode", ""))) \
		or (prev_overlay_count != _visual.overlays.size())
	if hands_changed or table_changed or visibility_changed or visual_state_changed or (native_advanced and (was_busy or had_overlays)):
		_redraw(not repaint_needs_full(hands_changed, table_changed, visibility_changed, transition_changed))
	_show_hands(_hand_clock)
	if _field_visual != null: _field_visual.show_between(_visual.between())
	# El despacho precede a la cola incluso con otro efecto dibujándose.
	return was_busy and not _duel.animation_request_pending()


## Cartas de la mano entre dos ticks de su recolocacion.
func _show_hands(fraction: float) -> void:
	_hand_blend.fraction = fraction
	for entry: Array in _hand_sprites:
		if is_instance_valid(entry[1]):
			# The row is laid out by _advance_hands, which decays _hand_positions toward the target
			# every tick. entry[2] is where the card was when its sprite was built, so drawing from
			# it freezes the row whenever the sprite is not rebuilt every frame - which is what the
			# light redraw stopped doing. Draw from the live position instead.
			entry[1].position = _hand_blend.at(entry[0], _hand_positions.get(entry[0], entry[2]))
			# EL RECTANGULO DE IMPACTO SE MUEVE CON EL SPRITE, EN ESTA MISMA LINEA Y CON ESTA MISMA
			# POSICION. _hit_cards solo se reconstruia en el redibujo completo (:1186) con la posicion
			# de ESE instante, y la fila se desliza fotograma a fotograma: tras cualquier recolocacion
			# la lista conservaba los rectangulos viejos y una pulsacion resolvia a OTRA carta -medido
			# en tests/duel_harness/hand_press_test: drawn=2522 hit=2521, drawn=2521 hit=2522, tres de
			# cinco huecos-, o sea una carta que no se puede descartar como coste.
			_sync_hit_rect(int(entry[0]), entry[1].position)


## El rectangulo de impacto de un hueco de la mano sigue al sprite: misma posicion, mismo tamano.
## Una sola fuente de geometria (el sprite) y un solo sitio donde se copia (_show_hands).
func _sync_hit_rect(key: int, pos: Vector2) -> void:
	var p: int = key / 256
	var i: int = key % 256
	for card: Dictionary in _hit_cards:
		if int(card.get("loc", -1)) != 11: continue
		if (int(card.get("p", -1)) & 1) != p or int(card.get("i", -1)) != i: continue
		var size: Vector2 = (card["rect"] as Rect2).size
		card["rect"] = Rect2(pos - size / 2, size)
		return


## Repeticiones y lecciones avanzan manos, presentacion y puntero por ticks enteros; entre
## ticks se dibujan con el reloj de la escena.
func _show_between(fraction: float) -> void:
	if not NativeClock.interpolate: return
	_show_hands(fraction)
	_show_stats(fraction)
	if _visual != null: _visual.show_between(fraction)
	if _field_visual != null: _field_visual.show_between(fraction)
	if _cursor_visual != null: _cursor_visual.show_between(fraction)
	if _tutorial != null: _tutorial.show_between(fraction)

func _setup_cursor() -> void:
	_cursor_visual = preload("res://scenes/duel/duel_cursor_visual.gd").new()
	add_child(_cursor_visual)
	_pointer_pos = get_local_mouse_position() if _kaiba_demo else get_viewport().get_mouse_position()
	if _kaiba_demo and not Rect2(0, 0, 800, 600).has_point(_pointer_pos):
		# La demo empieza con el puntero del campo aun si el raton quedo fuera al entrar.
		_pointer_pos = Vector2(400, 300)
	_pointer_pos = Debug.replay_pointer_position(_pointer_pos)
	_refresh_cursor(true)

func _cursor_action() -> int:
	return -1

func _refresh_cursor(force: bool = false) -> void:
	if _cursor_visual == null: return
	var action := _cursor_action()
	var context: Array = [not _hover_card.is_empty() or action >= 1, action, _pointer_pressed]
	if force or context != _cursor_context:
		_cursor_context = context
		_cursor_visual.update(_pointer_pos, context[0], action, _pointer_pressed)

func _setup_phase_panel() -> void:
	if _phase_layer == null: _phase_layer = Node2D.new()
	add_child(_phase_layer)
	if game in ["kaiba", "joey"]:
		for item in Assets.layout("%s/duel/phase/phase.txt" % game).items:
			_ph_pos.append(Layout.groups(item["value"]))


## 0x460b00 (desde el comando de fase 0x402840): mismo jugador -> fundido de la nueva fase;
## otro jugador -> volteo de todas las fichas.
func _phase_panel_set(p: int, phase: int) -> void:
	if phase == -1:
		_ph_phase = -1
		_ph_p = p
		return
	if _ph_p != p:
		_ph_intro = 0
	_ph_p = p
	_ph_phase = phase
	_ph_fade = 0


## 0x460bb0, una vez por tick nativo.
func _phase_panel_tick() -> void:
	if _ph_intro < 0x200:
		_ph_intro += 8
	elif _ph_fade < 0x100:
		_ph_fade += 4 if _ph_phase == 3 and _ph_fade >= 0x40 and _ph_fade < 0x80 else 8
	elif game == "joey":
		_ph_fade += 8
		if _ph_fade > 0x3ff: _ph_fade = 0x100


## Kaiba 0x4631e0. Tras el volteo cada ficha k es una celda de ph_b_k (jugador 0) o ph_r_k
## (jugador 1): la fase actual recorre las celdas 1-7 con (DAT_005b1d38 >> 2) & 15 < 7 y si no
## se queda en la 1; la ficha iluminada (+0x16c) es la celda 1; el resto, la 0. No hay
## fundido (+0x164 solo retrasa el fin de la animacion). Durante el volteo (+0x168 < 0x200) la
## ficha k, con t = +0x168 - 24k - 64, muestra la tira del jugador anterior hasta t = 0x80 y
## despues la del nuevo; con 0 < t < 0x100 la celda 0 se dibuja recortada por la izquierda
## (0x80 - max(|t - 0x80|, 0x40)) * 17 / 64 px sin moverla y encima va ph_mask una linea
## mas arriba.
func _draw_phase_panel_kaiba(glow: int = -1) -> void:
	if _ph_pos.size() < 12:
		return
	var tick: int = _visual.visual_tick if _visual != null else 0
	var state := [_ph_p, _ph_phase, _ph_intro, glow, (tick >> 2) & 0xf if _ph_intro >= 0x200 else 0]
	if state == _ph_drawn:
		return
	_ph_drawn = state
	for c in _phase_layer.get_children():
		c.free()
	for k in 6:
		if _ph_intro < 0x200:
			var t := _ph_intro - k * 24 - 0x40
			var index := k + 6 * (int(t < 0x80) ^ _ph_p)
			var at := Vector2(_ph_pos[index][0], _ph_pos[index][1])
			if t > 0 and t < 0x100:
				var left := ((0x80 - maxi(absi(t - 0x80), 0x40)) * 0x11) / 64
				_phase_strip(index, at, 0, left)
				var mask := Assets.texture("kaiba/duel/phase/ph_mask.png")
				if mask != null:
					var s := Sprite2D.new()
					s.texture = mask
					s.centered = false
					s.position = at - Vector2(0, 1)
					_phase_layer.add_child(s)
			else:
				_phase_strip(index, at, 0)
			continue
		var index := k + 6 * _ph_p
		var cell := 0
		if k == _ph_phase:
			var c := (tick >> 2) & 0xf
			cell = c + 1 if c < 7 else 1
		elif k == glow:
			cell = 1
		_phase_strip(index, Vector2(_ph_pos[index][0], _ph_pos[index][1]), cell)


## Celda `cell` (de 8) de la tira ph_* de indice `index`, sin sus `left` primeros px.
func _phase_strip(index: int, at: Vector2, cell: int, left := 0) -> void:
	var tex := Assets.texture("kaiba/duel/phase/ph_%s_%s.png" % ["b" if index < 6 else "r", PHASE_NAMES[index % 6]])
	if tex == null:
		return
	var w := tex.get_width() / 8
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(cell * w + left, 0, w - left, tex.get_height())
	s.position = at
	_phase_layer.add_child(s)


func _setup_field() -> void:
	_field_visual = preload("res://scenes/duel/duel_field_visual.gd").new()
	add_child(_field_visual)
	_blocked_zones = preload("res://scenes/duel/duel_blocked_zones.gd").new()
	add_child(_blocked_zones)

func _setup_detail() -> void:
	var detail := Sprite2D.new()
	detail.texture = Assets.texture("%s/duel/detail/detail.png" % game)
	detail.centered = false
	add_child(detail)
	_preview.centered = false
	#41c6d0 blit directo(2,74) Joey; Kaiba412130/Yugi412280 usan(5,72).
	_preview.position = Vector2(2,74) if game == "joey" else DuelGeometry.PREVIEW_RECT.position
	_preview.texture = Assets.texture("common/card/card_ura.png")
	if _preview.texture: _preview.scale = DuelGeometry.PREVIEW_RECT.size / _preview.texture.get_size()
	add_child(_preview)
	# Cara de la carta: el tipo vivo (DNA Surgery) se dibuja sobre la linea impresa.
	_preview_overlay = load("res://scenes/duel/card_type_overlay.gd").new()
	_preview_overlay.visible = false
	_preview.add_child(_preview_overlay)
	var description_scroll := ScrollContainer.new()
	description_scroll.position = Vector2(8, 365)
	# La ultima linea queda para "ATK/%4d DEF/%4d" (se dibuja aparte).
	# Borde derecho del recuadro: el texto acaba en x = 179 (medido en el original). La caja llegaba
	# a 192 y en arabe la linea empieza en el borde derecho, asi que las dos primeras letras caian
	# bajo la columna dorada. Se recorta el ancho para que el inicio de la linea quede dentro.
	var desc_right := 176.0 if game == "joey" else 180.0
	description_scroll.size = Vector2(desc_right - description_scroll.position.x, 161) if game == "joey" else Vector2(desc_right - description_scroll.position.x, 161 - 18)
	description_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	description_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(description_scroll)
	# Aviso de que hay mas texto: un degradado sobre las ultimas filas del recuadro. Sin el, la
	# linea cortada por el borde se lee como el final de la carta, con el ATK/DEF justo debajo.
	# Es un velo del color del fondo, no un marco: no tiene que competir con la ilustracion.
	var fade_gradient := Gradient.new()
	fade_gradient.set_color(0, Color(0.03, 0.04, 0.07, 0.0))
	fade_gradient.set_color(1, Color(0.03, 0.04, 0.07, 0.92))
	var fade_texture := GradientTexture2D.new()
	fade_texture.gradient = fade_gradient
	fade_texture.fill_from = Vector2(0, 0)
	fade_texture.fill_to = Vector2(0, 1)
	fade_texture.width = 1
	fade_texture.height = 32
	_desc_fade = TextureRect.new()
	_desc_fade.texture = fade_texture
	_desc_fade.stretch_mode = TextureRect.STRETCH_SCALE
	# Sin esto el TextureRect impone el alto de su textura (32 px) y el velo tapaba de mas.
	_desc_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_desc_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade_height := desc_fade_height(description_scroll.size.y)
	_desc_fade.size = Vector2(description_scroll.size.x, fade_height)
	_desc_fade.position = Vector2(description_scroll.position.x,
		description_scroll.position.y + description_scroll.size.y - fade_height)
	_desc_fade.visible = false
	add_child(_desc_fade)
	# La barra reordena su maximo un fotograma despues de cambiar el texto, asi que el velo
	# escucha tambien el cambio de rango: con solo value_changed se quedaba apagado.
	description_scroll.get_v_scroll_bar().value_changed.connect(
		func(_value: float) -> void: _update_desc_fade())
	description_scroll.get_v_scroll_bar().changed.connect(_update_desc_fade)
	var native_scroll := preload("res://scenes/duel/duel_detail_scroll.gd").new()
	native_scroll.setup(game, description_scroll)
	add_child(native_scroll)
	var desc_width := int(description_scroll.size.x)
	_description.custom_minimum_size.x = desc_width
	_description.size.x = desc_width
	_description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_description.fit_content = true
	_description.bbcode_enabled = true
	# Componer el parrafo completo evita que las palabras cambien de linea al revelarse.
	_description.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_description.scroll_active = false
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var is_arabic := Assets.lang == "a"
	_description.add_theme_font_size_override("normal_font_size", 14 if is_arabic else 13)
	_description.add_theme_font_size_override("bold_font_size", 15 if is_arabic else 13)
	_description.add_theme_constant_override("line_separation", 3 if is_arabic else 4)
	_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description_scroll.add_child(_description)
	# Medido en el original: el texto acaba en x = 179 (7 px antes de la columna derecha del
	# recuadro) y sus letras ocupan las filas 517-525.
	_detail_stats.position = Vector2(8, 513)
	_detail_stats.size = Vector2(171, 14)
	_detail_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_stats.add_theme_font_size_override("font_size", 12)
	_detail_stats.add_theme_color_override("font_color", Color(DETAIL_COLORS[game]["stats"]))
	_detail_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_detail_stats)
	if Assets.lang != "j":
		var body_font := Assets.ui_font()
		var bold_font := Assets.ui_font(700)
		_description.add_theme_font_override("normal_font", body_font)
		_description.add_theme_font_override("bold_font", bold_font)
		_detail_stats.add_theme_font_override("font", bold_font)
	if game == "joey":
		if Assets.lang != "j":
			_set_joey_detail_fonts()
		_detail_icons = load("res://scenes/duel/duel_detail_icons.gd").new()
		_detail_icons.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_detail_icons)


static func _localized_phases() -> Array:
	if Assets.lang == "a": return PHASES_AR
	if Assets.lang == "s": return PHASES
	return PHASES_EN


func _set_joey_detail_fonts() -> void:
	var body := Assets.ui_font()
	var title := Assets.ui_font(700)
	var is_arabic := Assets.lang == "a"
	var body_size := 14 if is_arabic else 13
	var bold_size := 15 if is_arabic else 13
	_description.add_theme_font_override("normal_font", body)
	_description.add_theme_font_override("bold_font", title)
	_description.add_theme_font_size_override("normal_font_size", body_size)
	_description.add_theme_font_size_override("bold_font_size", bold_size)
	_description.add_theme_constant_override("line_separation", 3 if is_arabic else maxi(3, 19 - ceili(body.get_height(body_size))))
	var stats := Assets.ui_font(700)
	_detail_stats.add_theme_font_override("font", stats)
	_detail_stats.add_theme_font_size_override("font_size", 12)


## True cuando la carta no esta en ninguna zona, mano ni pila de ninguno de los dos asientos, mirando la
## memoria del motor y la mesa. Una fila asi es un indice rancio resuelto contra la tabla del paquete.
func _card_stands_nowhere(id: int) -> bool:
	if _duel == null or id < 0 or id == 0xffff: return true
	if _visual != null: return _visual._activation_side(0, id) == 0
	return _duel.cards.index_of(id) == 0xffff


## Eventos del motor que fijan la carta del panel de detalle (duelo normal y demo).
func _detail_event(data: Dictionary) -> void:
	if data.get("kind", "") == "dna_type":
		_dna_type_popup(int(data["type"]))
		return
	if data.get("kind", "") == "detail":
		# Joey 41b050: los comandos que ponen o activan una carta la muestran en el panel.
		# Una fila que el duelo no tiene en ninguna parte no entra al panel (2026-12-22): el panel ensena la
		# ultima carta y NO se limpia solo, asi que una carta fantasma se queda ahi el resto de la partida -
		# que es lo que se ve en su video de las 20:32, con el panel ensenando una carta que no es suya.
		if _card_stands_nowhere(int(data["card"])): return
		_set_preview(int(data["card"]))
		_detail_this_tick = game == "joey"
	# Yugi/Kaiba: 4029d0 (0x6e, 0x75, 0x76) y 405c10 (0x6f) ponen su carta en el panel con el metodo
	# +0x24 del objeto de detalle (5af76c+0x38), como Joey 41b050; el nucleo los emite como "cmd".
	# Los manejadores portados (0x1e, 0x71, 0x72, 0xa5, 0xdf) emiten "detail" ellos mismos.
	if game in ["yugi", "kaiba"] and data.get("kind", "") == "cmd" and int(data.get("op", 0)) & 0x7fff in [0x6e, 0x6f, 0x75, 0x76]:
		var args: Array = data.get("args", [])
		if not args.is_empty() and int(args[0]) > 0 and not _card_stands_nowhere(int(args[0])):
			_set_preview(int(args[0]))

## Tipo efectivo del monstruo boca arriba bajo el puntero (DNA Surgery lo cambia); 0 si no aplica.
func _effective_type(id: int) -> int:
	if _duel == null or id <= 0 or _hover_card.is_empty(): return 0
	if int(_hover_card.get("id", -1)) != id or int(_hover_card.get("loc", -1)) != 0 or not bool(_hover_card.get("known", false)): return 0
	return _type_at(int(_hover_card.get("p", 0)) & 1, int(_hover_card.get("i", 0)))


## Tipo efectivo del monstruo de la zona z (0-4) del jugador p, segun el motor.
func _type_at(p: int, z: int) -> int:
	if _duel == null or z < 0 or z > 4: return 0
	if game == "joey": return int(_duel.call("joey_effective_type", p, z)) & 0xff
	return int(_duel.call("f545c40", p, z)) & 0x1f


## Marca del tipo efectivo (icono de raza, o su nombre si falta el atlas) sobre una carta del campo.
func _add_type_marker(type_id: int, center: Vector2) -> void:
	if type_id < 1 or type_id > 20: return
	var atlas := Assets.texture("joey/duel/card/icon_syuzoku.png")
	if atlas != null:
		var cell := int(atlas.get_width() / 20)
		var icon := Sprite2D.new()
		var region := AtlasTexture.new()
		region.atlas = atlas
		region.region = Rect2((type_id - 1) * cell, 0, cell, atlas.get_height())
		icon.texture = region
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.scale = Vector2(1.25, 1.25)
		icon.position = center
		_board.add_child(icon)
		return
	var names: Variant = Assets.dialog_texts()
	if names is Array and 500 + type_id < (names as Array).size():
		var label := _label(center - Vector2(30, 8), Vector2(60, 16), 9)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = str(names[500 + type_id])
		label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Aviso breve con el tipo elegido por DNA Surgery; refresca el panel de detalle.
func _dna_type_popup(type_id: int) -> void:
	var names: Variant = Assets.dialog_texts()
	var index := 500 + type_id
	var type_name := str(names[index]) if names is Array and index < (names as Array).size() else str(type_id)
	var prefix := "تم اختيار النوع: " if Assets.lang == "a" else ("Tipo elegido: " if Assets.lang == "s" else "Type chosen: ")
	var banner := _label(Vector2(240, 28), Vector2(540, 32), 16)
	banner.z_index = 95
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	banner.add_theme_constant_override("shadow_offset_x", 1)
	banner.add_theme_constant_override("shadow_offset_y", 1)
	banner.text = prefix + type_name
	_dna_chosen = type_id
	get_tree().create_timer(3.0).timeout.connect(banner.queue_free)
	_preview_eff_type = -1


func _set_preview(id: int, from_rival_hand := false) -> void:
	_preview_from_rival_hand = from_rival_hand and id >= 0
	var eff := _effective_type(id)
	if id == _preview_card_id and eff == _preview_eff_type: return
	_preview_card_id = id
	_preview_eff_type = eff
	_preview_live_type = eff
	_preview.texture = CardDB.card_texture(id) if id >= 0 else Assets.texture("common/card/card_ura.png")
	if _preview.texture: _preview.scale = DuelGeometry.PREVIEW_RECT.size / _preview.texture.get_size()
	var card := CardDB.by_id(id)
	# LIVE NAME (measured on 3502 Hermos): the panel already asks the engine for the live TYPE a few lines up;
	# a card wearing another card's name must show that name and that card's text too, or the panel describes a
	# card the player is not holding. Same shape as the type override: ask the engine, then paint over the record.
	# THE CALL SITE, with the same three gates _effective_type (:483-484) applies, because `i` is a ZONE only when
	# loc == 0: _register_card is given loc 0 and i = z for a monster zone (:1129), loc 5 and i = z - 5 for an S/T
	# zone, and LOC_HAND with i = hand slot (:1184). Without the loc gate a HAND card in slot i would wear the name
	# of the copy sitting in zone i - the resolver would be right and the panel would read the wrong card.
	var _live_nm: int = 0
	if not _hover_card.is_empty() and int(_hover_card.get("id", -1)) == id \
			and int(_hover_card.get("loc", -1)) == 0 and bool(_hover_card.get("known", false)):
		_live_nm = live_name_id(_duel, int(_hover_card.get("p", 0)) & 1, int(_hover_card.get("i", -1)), id)
	if _live_nm > 0 and _live_nm != id:
		var _lc := CardDB.by_id(_live_nm)
		if not _lc.is_empty():
			card = _lc.duplicate()
	if eff > 0 and eff != int(card.get("type_id", 0)) and card.get("category", "") == "monster":
		card = card.duplicate()
		card["type_id"] = eff
	# La cara de la carta tambien refleja el tipo vivo: se cubre la linea impresa y se
	# dibuja el tipo actual; la maquetacion (linea a la derecha) corresponde a la imagen arabiga.
	if _preview_overlay != null:
		if _preview_live_type > 0 and card.get("category", "") == "monster" \
				and _preview_live_type != int(CardDB.by_id(id).get("type_id", 0)):
			var classic := is_instance_valid(LauncherSettings) and LauncherSettings.card_style == "classic"
			var arab := not classic and str(CardDB.by_id(id).get("arab_image", "")) != ""
			_preview_overlay.show_type(_preview_live_type, _preview.texture, arab)
		else:
			_preview_overlay.clear()
	var has_stats: bool = id >= 0 and card.get("category", "") == "monster"
	if _detail_icons != null: _detail_icons.show_card(card if id >= 0 else {})
	_description.text_direction = Control.TEXT_DIRECTION_RTL if Assets.lang == "a" else Control.TEXT_DIRECTION_AUTO
	_description.text = _detail_text(card) if id >= 0 and not card.is_empty() else ""
	_detail_reveal.reset(_description.get_parsed_text(), Assets.lang == "j")
	_description.visible_characters = -1 if Assets.lang == "a" else 0
	if _description.get_parent() is ScrollContainer:
		var scroll := _description.get_parent() as ScrollContainer
		if game == "joey":
			# 41bb40 reserva el renglón de estadísticas solo para monstruos.
			scroll.size.y = 142 if has_stats else 161
		scroll.scroll_vertical = 0
	_detail_stats.text = ""
	if has_stats:
		_detail_stats.text = "ATK/%4s DEF/%4s" % [CardDB.printed_stat(card, false), CardDB.printed_stat(card, true)]
	_fit_description()


## El recuadro mide 143 px de alto y no puede crecer (es la maqueta de la carta: nombre arriba,
## ATK/DEF abajo). Si el texto no cabe se baja la letra hasta DESC_FONT_FLOOR y, si aun no cabe,
## se deja el recuadro desplazable. Medido: 724 de 1938 cartas con texto arabe no caben a 14 px,
## 570 siguen sin caber al suelo de 12, asi que el desplazamiento es camino real y no raro.
func _fit_description() -> void:
	if _description == null:
		return
	var scroll := _description.get_parent() as ScrollContainer
	if scroll == null:
		return
	var base := 14 if Assets.lang == "a" else 13
	var size := base
	while size > DESC_FONT_FLOOR and _desc_height(size) > scroll.size.y:
		size -= 1
	_apply_desc_font(size)
	_desc_overflows = _desc_height(size) > scroll.size.y
	_desc_font = size
	_update_desc_fade()


## Alto del velo para un recuadro dado. La proporcion se mantiene aunque el recuadro cambie.
static func desc_fade_height(box_height: float) -> float:
	return maxf(10.0, roundf(box_height * DESC_FADE_SHARE))


## El velo solo tiene sentido mientras quede texto por debajo; al llegar al final desaparece.
func _update_desc_fade() -> void:
	if _desc_fade == null or _description == null:
		return
	var scroll := _description.get_parent() as ScrollContainer
	if scroll == null:
		return
	var bar := scroll.get_v_scroll_bar()
	var maximum := maxi(0, int(bar.max_value - bar.page))
	_desc_fade.visible = _desc_overflows and int(scroll.scroll_vertical) < maximum


func _desc_height(size: int) -> float:
	_apply_desc_font(size)
	return _description.get_content_height() if _description.has_method("get_content_height") \
			else _description.get_combined_minimum_size().y


func _apply_desc_font(size: int) -> void:
	_description.add_theme_font_size_override("normal_font_size", size)
	_description.add_theme_font_size_override("bold_font_size", size + 1)


## FUN_00412410: nombre, tipo de monstruo y descripcion con los colores del panel nativo.
func _detail_text(card: Dictionary) -> String:
	var colors: Dictionary = DETAIL_COLORS[game]
	var text := "[color=%s][b]%s[/b][/color]\n" % [colors.name, _bb(CardDB.text(card, "names"))]
	if card.get("category", "") == "monster" or Assets.lang == "a":
		text += "[color=%s]%s[/color]\n" % [colors.type, _bb(CardDB.type_text(card))]
	return text + "[color=%s]%s[/color]" % [colors.body, _bb(CardDB.text(card, "descriptions"))]


## The card id whose NAME and TEXT the panel shows for the card in zone z: the printed id, unless the engine says
## that card is currently wearing another card's name (3502 Legendary Knight Hermos, custom_legendary.gd:454). This
## mirrors _effective_type (:484-493) - the panel ASKS the engine, then paints over the printed record, which is how
## DNA Surgery already shows on the card face. Joey returns the printed id: that port carries no name-copy state
## today, so a Joey cell would need its own resolver here rather than a silent zero.
static func live_name_id(duel, p: int, z: int, id: int) -> int:
	if duel == null or id <= 0 or z < 0 or z > 4 or p < 0:
		return id
	if CustomDuelOps.is_joey(duel):
		return id
	var nm: int = CustomLegendary.hermos_name_cid(duel, p & 1, z)
	return nm if nm > 0 and nm != id else id


static func _bb(text: String) -> String:
	return text.replace("[", "[lb]")

## Tabla de objetos de la mesa (DAT_005af738) que dibuja la presentacion; sin presentacion, una
## copia sincronizada con la memoria.
var _plain_table: DuelCardTable
var _plain_table_duel: Duel
## Objetos de la mano en el ultimo reparto (para recolocar cada uno desde donde estaba).
var _hand_objects := [[], []]
var _table_revision := -1

func _table() -> DuelCardTable:
	if _visual != null: return _visual.table
	if _plain_table == null or _plain_table_duel != _duel:
		_plain_table = DuelCardTable.new()
		_plain_table_duel = _duel
	_plain_table.sync(_duel)
	return _plain_table


func _sync_hand_layout() -> bool:
	if _duel == null: return false
	var changed := false
	var table := _table()
	for p in 2:
		var cards: Array[int] = []
		for obj: Dictionary in table.hand[p]: cards.append(int(obj["card"]))
		var count := cards.size()
		# La fila se coloca con el recuento de la MANO REAL (memoria), no con el de la mesa: mientras un
		# vuelo o un robo por efecto estan en el aire la mesa va por detras, asi que contando la mesa la
		# fila se recolocaba en CADA vuelo (3 -> 2 -> 3 -> 4 en un descarte con busqueda de dos) y el
		# jugador veia barajarse su mano; y con la mesa corta el recuento corto pone todas las cartas en
		# la misma x (medido en res://tests/duel_harness/hand_stack_test.tscn: mesa 1, memoria 8 -> un solo sprite,
		# y con la mesa 6 y la memoria 8 -> seis sprites y las dos cartas robadas sin dibujar).
		var layout_count := count
		if _duel != null:
			layout_count = DuelCardTable.memory_hand(_duel, p).size()
		var previous: Array = _hand_cards[p]
		var previous_objects: Array = _hand_objects[p]
		var same_objects: bool = previous_objects.size() == count
		for i in mini(count, previous_objects.size()):
			same_objects = same_objects and is_same(previous_objects[i], table.hand[p][i])
		if cards == previous and same_objects and layout_count == _hand_counts[p]: continue
		changed = true
		# 4422e0 / 4426f0: al quitar o insertar un objeto las demas cartas se recolocan desde
		# donde estaban; las copias identicas mantienen el orden.
		var positions := {}
		var old_hover: int = int(_hover_card.get("i", -1)) if _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 11 else -1
		var new_hover := -1
		var used := {}
		var renamed := {}
		var fresh := []
		for i in count:
			var old_slot := -1
			# Mismo objeto; si la tabla se rehizo, la primera copia libre del mismo id.
			for j in previous_objects.size():
				if is_same(previous_objects[j], table.hand[p][i]) and not used.has(j):
					old_slot = j
					break
			if old_slot < 0:
				for j in previous.size():
					if previous[j] == cards[i] and not used.has(j):
						old_slot = j
						break
			if old_slot >= 0: used[old_slot] = true
			var target := DuelGeometry.hand(p, i, layout_count)
			positions[p * 256 + i] = _hand_positions.get(p * 256 + old_slot, target) if old_slot >= 0 else target
			if old_slot >= 0: renamed[p * 256 + old_slot] = p * 256 + i
			else: fresh.append(p * 256 + i)
			if old_slot >= 0 and old_slot == old_hover: new_hover = i
		_hand_blend.rename(renamed)
		# TRES CONSUMIDORES COMPARTEN LAS CLAVES DE HUECO. `_hand_blend` recibia el mapa; `_hand_sprites`
		# y `_hit_cards` no. Con la fila recolocada, un sprite seguia dibujandose en la posicion de su
		# hueco VIEJO (la fila parece no recolocarse) y la recta de impacto de un hueco devolvia la carta
		# que estaba antes alli -medido en tests/duel_harness/hand_press_test: mismo hueco, sprite 2522,
		# hit 2521-, o sea una pulsacion que entrega al motor la carta equivocada y un descarte que no se
		# puede completar. Se reescriben aqui, con el mismo mapa y con el id de la lista NUEVA.
		for entry: Array in _hand_sprites:
			var old_key: int = int(entry[0])
			if old_key / 256 != p: continue
			if renamed.has(old_key): entry[0] = int(renamed[old_key])
		# NADA SE LIBERA PORQUE UN RECUENTO BAJE: la mesa corta es el estado normal durante un vuelo o un
		# robo por efecto, y liberar los sprites de los huecos que "sobran" era hacer desaparecer cartas
		# que el jugador tiene en la mano. Los que sobran de verdad los retira el redibujo completo, que
		# reconstruye la lista entera.
		var dropped: Array = []
		for card: Dictionary in _hit_cards:
			if int(card.get("loc", -1)) != 11 or (int(card.get("p", -1)) & 1) != p: continue
			var hit_key: int = p * 256 + int(card.get("i", -1))
			if renamed.has(hit_key): card["i"] = int(renamed[hit_key]) % 256
			if int(card.get("i", -1)) >= count: dropped.append(card)
			else: card["id"] = int(cards[int(card["i"])])
		for card: Dictionary in dropped: _hit_cards.erase(card)
		for key in fresh: _hand_blend.cut(key)
		for key in _hand_positions.keys():
			if int(key) / 256 == p: _hand_positions.erase(key)
		_hand_positions.merge(positions)
		_hand_cards[p] = cards
		_hand_counts[p] = layout_count
		_hand_objects[p] = table.hand[p].duplicate()
		if old_hover >= 0:
			if new_hover < 0: _hover_card.clear()
			else: _hover_card["i"] = new_hover
	return changed

func _advance_hands(delta: float) -> bool:
	if _duel == null: return false
	var changed := _sync_hand_layout()
	_hand_clock += NativeClock.ticks(delta)
	# El panel revela por reloj, una vez por fotograma: el tope de ticks no estira el texto.
	_description.visible_characters = -1 if Assets.lang == "a" else _detail_reveal.advance(delta)
	while _hand_clock >= 1:
		_hand_clock -= 1
		_tick_preview_hover()
		# Joey levanta la carta que queda bajo el puntero quieto cuando la mano se recoloca
		# (cotejo del duelo completo, 25-10-2026: tras invocar, la siguiente sube sin mover el raton).
		if game == "joey" and not _hit_cards.is_empty():
			var hover := _hit_card(_pointer_pos)
			if hover != _hover_card:
				_hover_card = hover
				changed = true
		_hand_blend.tick()
		for p in 2:
			var count: int = _hand_counts[p] if _hand_counts[p] > 0 else _hand_cards[p].size()
			for i in count:
				var key := p * 256 + i
				var raised: bool = _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 11 and _hover_card.get("i", -1) == i
				var target := DuelGeometry.hand(p, i, count, raised)
				var previous: Vector2 = _hand_positions.get(key, target)
				var next := target + Vector2(int((previous.x - target.x) * 3) / 4, int((previous.y - target.y) * 3) / 4)
				changed = changed or previous != next
				_hand_positions[key] = next
	return changed

##Jo44dbc0/Ka437e50/Yu4378a0: cuatro consultas inmoviles; el reparto no selecciona.
func _tick_preview_hover() -> void:
	var detail := _detail_this_tick
	_detail_this_tick = false
	if _visual != null and (_visual._shade_on or _visual._shade_c != 0): return
	var classic := game in ["yugi", "kaiba"]
	var preview := -2
	var from_rival_hand := false
	# Yu4378a0/Ka437e50 consultan primero el cuadro y después el tablero.
	if classic and is_instance_valid(_dialog_box):
		preview = _dialog_box.position_preview(_pointer_pos)
		if preview == -2 and _dialog_box.captures_board_hover(_pointer_pos): return
	if preview == -2:
		var hover := _hit_card(_pointer_pos)
		if not hover.is_empty():
			preview = int(hover.id) if hover.known else -1
			from_rival_hand = _is_rival_hand_card(hover)
	# Los clásicos solo observan la posición y avanzan el contador si hay una carta debajo.
	if classic and preview == -2: return
	if _pointer_pos != _preview_hover_point:
		_preview_hover_point = _pointer_pos
		_preview_hover_ticks = 0
	else:
		_preview_hover_ticks += 1
	if _preview_hover_ticks != 4: return
	# Jo44dd00 consulta el puntero antes de 5c0000. El duelo normal de Joey recorre el motor
	# primero y conserva su carta (Red Medicine). Yu/Ka ya consultan en orden nativo.
	if detail: return
	if preview != -2: _set_preview(preview, from_rival_hand)


static func _is_rival_hand_card(card: Dictionary) -> bool:
	return card.get("p", -1) == 1 and card.get("loc", -1) == DuelMem.LOC_HAND

func _hit_card(point: Vector2) -> Dictionary:
	for i in range(_hit_cards.size() - 1, -1, -1):
		var card := _hit_cards[i]
		var rect: Rect2 = card["rect"]
		if not rect.has_point(point): continue
		var mask: Image = card.get("mask")
		if mask == null or mask.get_pixelv(Vector2i((point - rect.position).floor())).a > 0:
			return card
	return {}

func _hit_zone(point: Vector2) -> Dictionary:
	# Selección sobre zonas vacías: mismos centros que el dibujo y el motor.
	for p in 2:
		for z in 11:
			if Rect2(DuelGeometry.zone(p, z, game) - Vector2(39, 48), Vector2(78, 96)).has_point(point):
				return {"p": p, "loc": 0 if z < 5 else 5 if z < 10 else 10, "i": z if z < 5 else z - 5 if z < 10 else 0, "id": 0, "known": false}
	return {}

func _hover_changes_board(card: Dictionary) -> bool:
	if card.is_empty(): return false
	var loc := int(card.get("loc", -1))
	return (loc == 15 and game in ["kaiba", "joey"]) or (game == "joey" and loc == 11)

func _input(event: InputEvent) -> void:
	# A click that landed on the challenge toast belongs to the toast: without this the duel reads the
	# same press as a card click underneath it and the board acts on a button press.
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and is_instance_valid(Online) and Online.invite_toast_covers(event.position):
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_pointer_pos = event.position
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_pointer_pressed = event.pressed
			if event.pressed and _cursor_visual != null: _cursor_visual.click(_pointer_pos, true)
			if game == "kaiba" and int(_hover_card.get("loc", -1)) == 15 and _duel != null:
				_redraw()
	# Un toque llega como pulsacion sin movimiento previo del puntero (el primer evento de un dedo
	# es el toque), y el motor lee el objeto bajo el clic de _hover_card: si la pulsacion no lo
	# refresca, el primer toque se entrega como clic sobre nada y hace falta un segundo toque, que
	# el jugador lee como "el boton necesita varios toques".
	if (event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed)) and _duel != null:
		var hover := _hit_card(event.position)
		if hover != _hover_card:
			var board_dirty := _hover_changes_board(hover) or _hover_changes_board(_hover_card)
			_hover_card = hover
			if board_dirty:
				_redraw()
	if event is InputEventMouseMotion or event is InputEventMouseButton: _refresh_cursor(true)


func _init(game_id: String, what: String) -> void:
	game = game_id
	kind = what


func _ready() -> void:
	var dialogs: Variant = Assets.dialog_texts()
	_dialogs = dialogs if dialogs is Array else []
	if kind.begins_with("lesson:"):
		_lesson = kind.substr(7).to_int()
		_files.append(Paths.data_dir.path_join(game + "/file/tutorial%d.ydr" % _lesson))
		kind = "tutorial"
	if kind.begins_with("file:"):
		# Repeticion guardada elegida en la lista de carga (0x4587d0(3)).
		_files.append(kind.substr(5))
		kind = "replay"
	for g in ([] if kind == "replay" or _lesson > 0 else [game]):
		var dir := Paths.data_dir.path_join(g).path_join("file")
		var names := Array(DirAccess.get_files_at(dir)).filter(
				func(f: String) -> bool: return f.begins_with(kind) and f.ends_with(".ydr"))
		names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		for f in names:
			_files.append(dir.path_join(f))
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	add_child(BuildInfo.make_label(true))
	_setup_detail()
	_setup_field()
	_kaiba_demo = game == "kaiba" and kind == "demo"
	if _kaiba_demo: _setup_phase_panel()
	add_child(_board)
	_setup_cursor()
	_info = _label(Vector2(238, 66), Vector2(552, 26), 12)
	_log = _label(Vector2(238, 276), Vector2(552, 68), 12)
	_log.clip_text = true
	_info.hide()
	_log.hide()
	if kind == "tutorial" and game in ["yugi", "kaiba"]:
		_tutorial = (preload("res://scenes/duel/tutorial_overlay.gd") if game == "yugi" else preload("res://scenes/duel/tutorial_overlay_kaiba.gd")).new()
		add_child(_tutorial)
		_cursor_visual.z_index = 30
		_info.hide()
		_log.hide()
	if _files.is_empty():
		_log.text = "لا توجد إعادات من هذا النوع." if Assets.lang == "a" else ("No hay repeticiones de este tipo en data/." if Assets.lang == "s" else "No replays of this type found.")
		_log.show()
		return
	_index = (int(_next_demo.get(game, 0)) % _files.size()) if kind == "demo" else 0
	if kind == "demo":
		# Demostracion (modo 5): rotulo "DEMOSTRACION" del comando 0x14 (0x43dbe0).
		var label := DuelDemoLabel.new()
		label.setup(game)
		add_child(label)
		_next_demo[game] = _index + 1
	var music: Array = MUSIC.get(game, MUSIC["yugi"])
	Audio.play_music(music[1] if kind == "tutorial" else music[0])
	_start(_index)


func _label(pos: Vector2, size: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", Assets.ui_font())
	l.add_theme_font_size_override("font_size", font_size)
	add_child(l)
	return l


func _start(i: int) -> void:
	if _tutorial != null: _tutorial.reset()
	_pages.clear()
	_duel = Duel.create(Paths.data_dir, game)
	if _duel == null:
		_log.text = "بيانات المبارزة غير مكتملة." if Assets.lang == "a" else ("Faltan datos del duelo." if Assets.lang == "s" else "Duel data is missing.")
		_files.clear()
		return
	# Las preguntas de los tutoriales se responden solas siguiendo el guion
	_duel.auto_answer = Duel.AUTO_SCRIPT
	_duel.game_mode = 6 if kind == "tutorial" else 5 if kind == "demo" else 4
	_duel.start_replay(Ydr.load_file(_files[i]))
	_duel.game_mode = 6 if kind == "tutorial" else 5 if kind == "demo" else 4
	_duel.begin_replay_flow()
	if _kaiba_demo:
		_ph_p = _duel.options & 1
		_draw_phase_panel_kaiba()
	if _visual == null: _setup_presentation()
	else:
		_visual_event_pos = 0
		_visual.reset(_duel)
		if _field_visual != null: _field_visual.reset(_duel, game)
		_card_stats.setup(_duel, game, _visual.table)
		_affect.setup(_duel, game)
	if _duel is JoeyPresentationAdapter:
		var adapter := _duel as JoeyPresentationAdapter
		adapter.presentation_visual = _visual
		_visual.net_fast = int(adapter.game_mode) == int(JoeyPresentationAdapter.GAME_NETWORK)
		adapter.engine.visual_busy_query = Callable(adapter, "query_visual_busy")
		adapter.engine.visual_object_query = Callable(adapter, "query_visual_object").bind(_visual)
	_finished = false
	_hand_positions.clear()
	_hand_cards = [[], []]
	_hand_objects = [[], []]
	_hover_card.clear()
	_set_preview(-1)
	_text = ""
	_wait = 0.0
	_replay_clock = 0.0
	_redraw()


## LP que muestra cada jugador: los de la animacion del cambio de LP mientras dura.
func _shown_lp() -> Array:
	var out := []
	for p in 2:
		var value := _duel.m.u16(DuelMem.pl(p))
		# Inicio Kaiba: op14 precede a op10. El objeto45fa40 ya tiene8000,
		# pero el motor aun conserva cero. Tras op10 vuelven a mandar sus LP,
		# incluidos los escenarios que escriben el valor sin evento visual.
		var initial_kaiba := game == "kaiba" and value == 0 and _duel.executed <= 1 and (_duel.cmd_op() & 0xfff) != 0x10
		if _visual != null and (initial_kaiba or (_visual.active.get("mode", "") == "lp_total" and _visual.active.get("p", -1) == p)):
			value = _visual.displayed_lp[p]
		out.append(value)
	return out


## Avanza a ritmo nativo (NativeClock.HZ) los valores de ATK/DEF que se muestran (DAT_005aed18 = visual_tick).
func _tick_card_stats(delta: float) -> void:
	if _card_stats == null:
		return
	_stats_clock += NativeClock.ticks(delta)
	while _stats_clock >= 1.0:
		_stats_clock -= 1.0
		_card_stats.step(_visual.visual_tick if _visual != null else 0)
		if _affect != null:
			_affect.step(_hover_card)
		if _life != null and _duel != null:
			_life.step(_shown_lp())
	_show_stats(_stats_clock)


func _show_stats(fraction: float) -> void:
	if _affect != null: _affect.show_between(fraction)
	if _life != null: _life.show_between(fraction)


func _process(delta: float) -> void:
	if _duel == null or _files.is_empty(): return
	if kind != "tutorial":
		_replay_clock += NativeClock.ticks(delta)
		while _replay_clock >= 1.0:
			_replay_clock -= 1.0
			_tick_card_stats(1.0 / NativeClock.HZ)
			var presenting := _advance_visual(1.0 / NativeClock.HZ)
			if _kaiba_demo:
				_phase_panel_tick()
				_draw_phase_panel_kaiba()
				# 437f80 habilita el primer paso del motor tras los 16 ticks del barrido.
				if _visual.visual_tick <= 16: continue
			if presenting: continue
			if _finished:
				_leave_replay()
				return
			if not _duel.frame(): _finished = true
			_collect_visual_events()
			_redraw()
		_show_between(_replay_clock)
		return
	_tick_card_stats(delta)
	if _tutorial != null:
		_tutorial.advance(delta)
		if _tutorial.busy():
			if _cursor_visual != null: _cursor_visual.advance(delta)
			return
	if _advance_visual(delta): return
	_wait -= delta
	if _wait > 0.0:
		return
	if not _pages.is_empty():
		_show_page()
		return
	if _finished:
		if _lesson > 0:
			Audio.stop_music()
			Game.open_tutorial(game)
			_files.clear()
			return
		if kind == "replay":
			# Repeticion guardada: al acabar se vuelve al menu de duelo.
			Audio.stop_music()
			Game.open_title(game, "duel")
			_files.clear()
			return
		# como en el original, al terminar pasa a la siguiente
		_index = (_index + 1) % _files.size()
		_start(_index)
	else:
		_step()


## Ejecuta hasta que termina el siguiente comando y redibuja.
func _step() -> void:
	if _tutorial != null and _tutorial.busy(): return
	var before := _duel.executed
	for i in 20000:
		var busy := _duel.frame()
		if _collect_visual_events():
			_redraw()
			return
		if _duel.executed != before and not _duel.is_running():
			break
		if not busy:
			_finished = true
			break
	var op := _duel.cmd_op() & 0xfff
	_wait = SPEEDS[1]
	if op in FAST_OPS:
		_wait *= 0.2
	match op:
		0xed:
			if _tutorial == null:
				_pages = _dialog(_duel.cmd_a())
				_show_page()
		0xf5:
			_log.show() # Diálogo genérico aún provisional, separado de los globos ed.
			_pages = _dialog(_duel.cmd_b())
			_show_page()
		0xf1:
			_wait = _duel.cmd_a() / NativeClock.HZ
		0x04:
			_finished = true
	if _finished:
		_wait = 4.0
		_text += "\n\nFin del duelo."
	_redraw()


## Texto de dlg_text en paginas, sin las marcas de color (@N) ni de formato.
func _dialog(id: int) -> PackedStringArray:
	var pages: PackedStringArray = []
	if id < 0 or id >= _dialogs.size():
		return pages
	var re := RegEx.create_from_string("@[0-9]")
	for page in String(_dialogs[id]).split("<HR>", false):
		page = re.sub(page.replace("<BR>", "\n").replace("\r", ""), "", true).strip_edges()
		if page != "":
			pages.append(page)
	return pages


func _show_page() -> void:
	if _pages.is_empty():
		return
	_text = _pages[0]
	_pages.remove_at(0)
	_wait = 1.0 + _text.length() * 0.04
	_log.text = _text


## light = true refreshes what moves without the table changing (cursor, field effects, blocked
## zones, hand layout) and leaves the zone sprites alone: they are a projection of the table, so they
## only need rebuilding when the table or the hand's visibility changed.
func _redraw(light := false) -> void:
	var perf_t0 := Time.get_ticks_usec()
	_sync_hand_layout()
	_refresh_cursor()
	if _field_visual != null and _duel != null:
		_field_visual.refresh(_duel, game, _visual.visual_tick if _visual != null else 0)
	if _blocked_zones != null and _duel != null:
		_blocked_zones.refresh(_duel, _visual.visual_tick if _visual != null else 0)
	if light:
		# EL RECUENTO ES EL DISPARADOR, LOS FOTOGRAMAS NO. Un redibujo ligero no puede crear un sprite
		# (:1256 sale antes del borrado), asi que si el recuento cambio desde el ultimo dibujo se hace el
		# completo aqui mismo, en el mismo fotograma; si no cambio, sale como siempre.
		if _hand_counts[0] == _drawn_hand_counts[0] and _hand_counts[1] == _drawn_hand_counts[1]:
			return
	_hit_cards.clear()
	for c in _board.get_children():
		# Son nodos de dibujo sin callbacks. Liberarlos aquí evita acumular un tablero
		# por tick en pruebas manuales y al avanzar varias animaciones por fotograma.
		c.free()
	_hand_sprites.clear()
	var m := _duel.m
	var table := _table()
	var rival_face_up: bool = _visual == null or _visual.hand_face_up(1)
	# DNA Surgery boca arriba: cada monstruo boca arriba lleva el icono de su tipo efectivo.
	var dna_cards: Array[Vector2] = []
	for dp in 2:
		for dz in range(5, 10):
			var dobj: Dictionary = table.field[dp][dz]
			if dobj.is_empty() or dobj.has("moving") or int(dobj["card"]) < 0 or not bool(dobj["face"]): continue
			var dcard := CardDB.by_id(int(dobj["card"]))
			var dnames: Variant = dcard.get("names", {})
			if dnames is Dictionary and str((dnames as Dictionary).get("eng", "")) == "DNA Surgery":
				dna_cards.append(DuelGeometry.zone(dp, dz, game))
	var dna_on := not dna_cards.is_empty()
	if not dna_on: _dna_chosen = 0
	var dna_seen := 0
	for p in 2:
		# 410ca0: cada objeto en reposo; los que se mueven los dibuja la presentacion.
		for z in 11:
			var obj: Dictionary = table.field[p][z]
			if obj.is_empty() or obj.has("moving") or int(obj["card"]) < 0:
				continue
			var pos := DuelGeometry.zone(p, z, game)
			var face_up := bool(obj["face"])
			# bit 14 de la palabra: posicion de defensa (va tumbada)
			var defense = z < 5 and bool(obj["defense"])
			_card(int(obj["card"]), pos, CARD_SIZE, face_up, defense, p == 1)
			_register_card(pos, Vector2(CARD_SIZE.y, CARD_SIZE.x) if defense else CARD_SIZE, p, 0 if z < 5 else 5 if z < 10 else 10, z if z < 5 else z - 5 if z < 10 else 0, int(obj["card"]), face_up or p == 0)
			if dna_on and z < 5 and face_up and CardDB.by_id(int(obj["card"])).get("category", "") == "monster":
				var mtype := _type_at(p, z)
				if mtype > 0:
					if dna_seen == 0: dna_seen = mtype
					_add_type_marker(mtype, pos + Vector2(0, -CARD_SIZE.y / 2.0 - 2.0 if not defense else -CARD_SIZE.x / 2.0 - 2.0))
			# Los contadores de la carta los dibuja DuelCardStats (0x4103e0 / 0x410640).
		# 42f0e0: una pila vacia no se dibuja; durante un vuelo sigue la imagen anterior.
		var fusion: Dictionary = table.piles[p][DuelMem.LOC_FUSION]
		if int(fusion["count"]) > 0:
			# Jo44c3e0 ->43c550(p,12,0): existe desde la construccion de la mesa.
			var fusion_top = _pile_position(p, DuelMem.LOC_FUSION, int(fusion["count"]))
			_pile_top_card(p, DuelMem.LOC_FUSION, fusion, fusion_top)
			_register_card(fusion_top, CARD_SIZE, p, 12, int(fusion["count"]) - 1, int(fusion["top"]), p == 0)
			# THE GREEN MARK ON THE SUMMON PILE (2026-12-14). Same resolver the pile menu offers from, gated on the
			# Main phases exactly as the offer is (extra_mark.gd offers()), so the dot cannot be lit while the tap
			# would open nothing. Only the local seat's pile: the opponent's Extra Deck is not this player's to tap.
			if (p == 0 or bool(_duel.hot_seat)) and ExtraMark.offers(_duel, p):
				_board.add_child(ExtraMark.sprite(fusion_top + Vector2(CARD_SIZE.x * 0.5 - 9.0, -CARD_SIZE.y * 0.5 + 9.0)))
		var deck: Dictionary = table.piles[p][DuelMem.LOC_DECK]
		var deck_height := DuelCardTable.ClassicPile.visible_count(deck)
		if deck_height > 0:
			_pile_top_card(p, DuelMem.LOC_DECK, deck, _pile_position(p, DuelMem.LOC_DECK, deck_height))
			# El contador de la baraja propia sube al centro de la pila: la fila de la mano tapa el borde inferior.
			_count(DuelGeometry.DECK[p] + Vector2(0, -36) if p == 0 else DuelGeometry.DECK[p], int(deck["count"]))
		var grave: Dictionary = table.piles[p][DuelMem.LOC_GRAVE]
		# A card still flying into the pile is not in it yet: the presentation reports how many are on the way and
		# the pile draws the rest, with the card BELOW them as its top - the top is the arriving card itself, and
		# drawing it here is the double this change removes. Measured with a second card already in the Graveyard:
		# a top-only version blanked that card for the whole flight (control A, other_visible 1 -> 0 at f2).
		var arriving: int = int(_visual.pile_arrivals(p, DuelMem.LOC_GRAVE)) if _visual != null and _visual.has_method("pile_arrivals") else 0
		var grave_shown := maxi(0, int(grave["count"]) - arriving)
		if grave_shown > 0:
			var shown: Dictionary = grave
			if arriving > 0:
				shown = grave.duplicate()
				shown["top"] = DuelCardTable._pile_top_below(_duel, p, DuelMem.LOC_GRAVE, grave_shown)
			var grave_top = _pile_position(p, DuelMem.LOC_GRAVE, grave_shown)
			_pile_top_card(p, DuelMem.LOC_GRAVE, shown, grave_top)
			_register_card(grave_top, CARD_SIZE, p, 14, grave_shown - 1, int(shown["top"]), true)
			_count(JoeyPile.base_position(p, 14) if game == "joey" else DuelGeometry.GRAVE[p], int(grave["count"]))
		if game in ["kaiba", "yugi"] and int(table.piles[p][DuelMem.LOC_BANISH]["count"]) > 0:
			_excluded_pile(p, int(table.piles[p][DuelMem.LOC_BANISH]["count"]))
		if game == "joey" and int(table.piles[p][DuelMem.LOC_BANISH]["count"]) > 0:
			_draw_joey_excluded_pile(p, table.piles[p][DuelMem.LOC_BANISH])
		# 441d90: ambas manos centradas525, parcialmente fuera de los bordes600/0.
		# La fila se COLOCA con el recuento de la memoria (_hand_counts, :786, que es memory_hand) pero
		# aqui se DIBUJA lo que la mesa tiene. Durante un vuelo la mesa va por detras de la memoria -lo
		# dice :740-, asi que _hand_counts[p] queda por encima de table.hand[p].size() y el indice
		# :1251 leia fuera del array una vez por redibujo: "Invalid access of index N on a base object
		# of type: 'Array'", y Godot cortaba _redraw ahi, saltandose la mano del rival y el resto de la
		# funcion en ese fotograma. Medido en tests/board_vs_state_cell (HANDCOUNTS): 86 fotogramas por
		# corrida con la memoria por delante, hasta 2 cartas, y 7 errores de indice. El recuento de
		# memoria sigue mandando en la POSICION (:1254 usa layout_n), que es lo que evita el baile.
		var layout_n: int = _hand_counts[p] if _hand_counts[p] > 0 else table.hand[p].size()
		# Lo que esta fila dibuja DE VERDAD, para anotarlo al final (:1375) y no mentir al guardian.
		_layout_rows[p] = layout_n
		_drawn_rows[p] = 0
		# UNA SOLA FUENTE POR FILA. Mientras la mesa va por detras de la memoria -lo normal durante un
		# vuelo, un robo por efecto, o con la reparacion de :1652 cerrada- los indices de las dos NO se
		# corresponden si la carta que falta salio del MEDIO (descarte, tributo): el indice i de una no
		# es el indice i de la otra. Con los recuentos en desacuerdo se dibuja la fila ENTERA de la
		# memoria -para que la carta dibujada y el id del impacto salgan de la misma lista-; cuando
		# coinciden, de la mesa, como antes. Nunca una mezcla por indice, y el limite es el tamano de la
		# fuente elegida, asi que no vuelve el "Invalid access of index N" que el limite de :1259 vino a
		# parar.
		var mem_row: Array = DuelCardTable.memory_hand(_duel, p) if _duel != null else []
		var draw_from_mem: bool = _duel != null and mem_row.size() != table.hand[p].size()
		var hand_n: int = mem_row.size() if draw_from_mem else mini(layout_n, table.hand[p].size())
		var known := p == 0 or rival_face_up
		# El duelo normal reutiliza kind "demo", con la visibilidad decidida por su motor.
		var face_up: bool = known and (p == 0 or kind != "demo" or (_visual != null and _visual.hidden_hand))
		for i in hand_n:
			var obj: Dictionary = mem_row[i] if draw_from_mem else table.hand[p][i]
			if obj.has("moving"): continue
			var hid := int(obj["card"])
			var pos: Vector2 = _hand_positions.get(p * 256 + i, DuelGeometry.hand(p, i, layout_n))
			var sprite := _card(hid, pos, HAND_SIZE, face_up, false, p == 1)
			if sprite != null:
				_drawn_rows[p] += 1
				sprite.position = _hand_blend.at(p * 256 + i, pos)
				_hand_sprites.append([p * 256 + i, sprite, pos])
				# Joey rodea la carta levantada con card_waku#l (108x153, 4 px por lado): visible
				# en todas las capturas del original con el puntero sobre la mano (25-10-2026).
				if game == "joey" and _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 11 and _hover_card.get("i", -1) == i:
					var frame := Sprite2D.new()
					frame.texture = Assets.texture("joey/duel/card/card_waku#l.png")
					if frame.texture != null:
						frame.centered = false
						frame.offset = Vector2(-54, -76)
						frame.position = sprite.position
						_board.add_child(frame)
						_hand_sprites.append([p * 256 + i, frame, pos])
			_register_card(pos, HAND_SIZE, p, DuelMem.LOC_HAND, i, hid, known)
	if dna_on:
		var chosen := _dna_chosen if _dna_chosen > 0 else dna_seen
		for dpos in dna_cards:
			_add_type_marker(chosen, dpos + Vector2(0, -CARD_SIZE.y / 2.0 - 2.0))
	if _rival_hand_face_up != rival_face_up:
		_rival_hand_face_up = rival_face_up
		if not rival_face_up and _preview_from_rival_hand: _set_preview(-1)
		var hover := _hit_card(_pointer_pos)
		if _is_rival_hand_card(hover):
			_hover_card = hover
			_preview_hover_ticks = 0
	var turn := m.u16(0xa133f2)
	var phase := (turn >> 1) & 7
	if _info.visible and not _files.is_empty():
		var phases := _localized_phases()
		var phase_label: String = phases[phase] if phase < phases.size() else "-"
		if Assets.lang == "a":
			_info.text = "%s  %d/%d · الدور: %s · %s" % [_files[_index].get_file().get_basename(), _index + 1, _files.size(), "الخصم" if (turn & 1) != 0 else "اللاعب", phase_label]
		elif Assets.lang == "s":
			_info.text = "%s  %d/%d · Turno: %s · %s" % [_files[_index].get_file().get_basename(), _index + 1, _files.size(), "rival" if (turn & 1) != 0 else "jugador", phase_label]
		else:
			_info.text = "%s  %d/%d · Turn: %s · %s" % [_files[_index].get_file().get_basename(), _index + 1, _files.size(), "rival" if (turn & 1) != 0 else "player", phase_label]
	_log.text = _text
	_drawn_hand_counts[0] = drawn_row_record(_layout_rows[0], _drawn_rows[0])
	_drawn_hand_counts[1] = drawn_row_record(_layout_rows[1], _drawn_rows[1])
	_perf_board_us += Time.get_ticks_usec() - perf_t0

## Un fotograma empieza aqui: cierra el anterior y, cada segundo, reescribe la etiqueta.
func _perf_tick() -> void:
	var now := Time.get_ticks_usec()
	if _perf_last_us != 0:
		_perf_frame_sum += now - _perf_last_us
		_perf_board_sum += _perf_board_us
		_perf_pres_sum += _perf_pres_us
		_perf_engine_sum += _perf_engine_us
		_perf_frames += 1
	_perf_last_us = now
	_perf_board_us = 0
	_perf_pres_us = 0
	_perf_engine_us = 0
	if _perf_clock == 0:
		_perf_clock = now
		return
	if now - _perf_clock < 1000000: return
	_perf_flush(now)


## Un paso del motor, cronometrado donde ocurre. Devuelve lo mismo que Duel.frame().
func _perf_engine_step() -> bool:
	var t := Time.get_ticks_usec()
	var alive := _duel.frame()
	_perf_engine_us += Time.get_ticks_usec() - t
	return alive


func _perf_flush(now: int) -> void:
	if _perf_frames <= 0:
		_perf_clock = now
		return
	var n := float(_perf_frames)
	var frame_ms := _perf_frame_sum / n / 1000.0
	var board_ms := _perf_board_sum / n / 1000.0
	var pres_ms := _perf_pres_sum / n / 1000.0
	var engine_ms := _perf_engine_sum / n / 1000.0
	var other_ms := maxf(0.0, frame_ms - board_ms - pres_ms - engine_ms)
	if _perf_label != null:
		_perf_label.text = "%.0f fps  %.1f ms\nb%.1f p%.1f e%.1f r%.1f" % [
			float(Engine.get_frames_per_second()), frame_ms, board_ms, pres_ms, engine_ms, other_ms]
	_perf_clock = now
	_perf_frames = 0
	_perf_frame_sum = 0
	_perf_board_sum = 0
	_perf_pres_sum = 0
	_perf_engine_sum = 0


func _pile_top_card(p: int, loc: int, pile: Dictionary, center: Vector2) -> void:
	var face := bool(pile.get("face", loc == DuelMem.LOC_GRAVE))
	var flip := int(pile.get("animation_state", 0)) == 7
	var counter := int(pile.get("animation_counter", 0))
	var sprite = _card(int(pile["top"]), center, CARD_SIZE, face != (flip and counter >= 128), false, p == 1)
	if sprite != null and flip:
		sprite.scale.x *= absf(DuelVisualMath.cos_fx(counter) / 65536.0)


func _label_on_board(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", Assets.ui_font())
	l.add_theme_font_size_override("font_size", font_size)
	_board.add_child(l)
	return l


## FUN_0042f0e0 (solo mazo 0xd y cementerio 0xe): FUN_004604f0 escribe el numero de cartas con
## duel_fonts (cuadro 0 de duel/font/number.txt: 11 glifos de 6 x 8) de derecha a izquierda con
## paso 7, desde x = centro + 7 y con la parte de arriba en el borde inferior de la carta.
func _pile_position(p: int, loc: int, count: int) -> Vector2:
	var textures := [Assets.texture("%s/duel/card/deck.png" % game), Assets.texture("%s/duel/card/deck_shadow.png" % game), Assets.texture("%s/duel/card/grave.png" % game)]
	if game == "joey": return JoeyPile.draw(_board, textures, p, loc, count)
	return preload("res://scenes/duel/classic_pile.gd").draw(_board, textures, p, loc, count)

func _count(center: Vector2, n: int, centered := false) -> void:
	var font := Assets.texture("%s/duel/font/duel_fonts.png" % game)
	if font == null:
		return
	var glyph := int(font.get_width() / 11)
	var x := int(center.x) + 7
	var y := int(center.y) + 36
	if centered:
		x = int(center.x) + str(absi(n)).length() * 7 / 2
		y = int(center.y) - 1 - font.get_height() / 2
	var v := absi(n)
	while true:
		x -= 7
		var s := Sprite2D.new()
		s.texture = font
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2((v % 10) * glyph, 0, glyph, font.get_height())
		s.position = Vector2(x, y)
		_board.add_child(s)
		v /= 10
		if v == 0:
			break


## Kaiba 42f950: boton de excluidas, sin rotacion, contador centrado (4628b0).
func _excluded_pile(p: int, count: int) -> void:
	var center := DuelGeometry.location(p, 15)
	var hover: bool = _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 15
	# Kaiba ships the excluded-pile art; Yugi and Joey have none of their own (only joey/kaiba have
	# jyogai_*). The live table inherits this drawing (normal_duel extends this scene), so in a Yugi duel
	# the button borrows Kaiba's art. If that art is ever missing, fall back to the mode's own grave card
	# so the banished pile is still visible instead of silently disappearing with its count.
	var tex := Assets.texture("kaiba/duel/card/jyogai_%s%d.png" % ["ji" if p == 0 else "ai", 3 if hover and _pointer_pressed else 1])
	if tex == null:
		tex = Assets.texture("%s/duel/card/grave.png" % game)
	if tex != null:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.position = center
		_board.add_child(sprite)
		if hover:
			var add := Sprite2D.new()
			add.texture = tex
			add.position = center
			add.modulate = Color(1, 1, 1, 0.25)
			if _shared_add_material == null:
				_shared_add_material = CanvasItemMaterial.new()
				_shared_add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			add.material = _shared_add_material
			_board.add_child(add)
	_count(center, count, true)
	_register_card(center, tex.get_size() if tex != null else CARD_SIZE, p, 15, 0, 0, false)


## Joey 43d670/43d4d0: deck.txt da el punto activo de cada imagen de excluidas.
func _draw_joey_excluded_pile(p: int, pile: Dictionary) -> void:
	var center: Vector2 = DuelGeometry.JOEY_EXCLUDED[p]
	var layout := Assets.layout("joey/duel/card/deck.txt")
	var normal := 3 + 2 * p
	var acknowledged: bool = (
		_duel is JoeyPresentationAdapter
		and (_duel as JoeyPresentationAdapter).focused_excluded_player == p
		and _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == DuelMem.LOC_BANISH
	)
	var flashing := _visual != null and JoeyPile.excluded_flash(pile, _visual.visual_tick)
	var index := normal + int(acknowledged or flashing)
	var texture := Assets.texture("joey/duel/card/" + layout.resource(index))
	if texture == null: return
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = center - Vector2(layout.position(index))
	_board.add_child(sprite)
	_count(center, int(pile["count"]), true)
	var hit_index := 3 + 3 * p
	if not _joey_excluded_masks.has(p):
		var base := Assets.texture("joey/duel/card/" + layout.resource(hit_index))
		if base != null: _joey_excluded_masks[p] = base.get_image()
		else: return
	var mask: Image = _joey_excluded_masks[p]
	var half := Vector2(mask.get_size()) / 2
	_register_card(center - Vector2(layout.position(hit_index)) + half, half * 2, p, DuelMem.LOC_BANISH, 0, 0, false, mask)


func _register_card(pos: Vector2, size: Vector2, p: int, loc: int, i: int, id: int, known: bool, mask: Image = null) -> void:
	if _visual != null and _visual.hides(pos):
		# 413420 sigue localizando la carta ya colocada mientras 43e280 dibuja su destello.
		if _visual.active.get("kind", "") != "hand_set" or _visual.active.get("center") != pos: return
	var card := {"rect": Rect2(pos - size / 2, size), "p": p, "loc": loc, "i": i, "id": id, "known": known}
	if mask != null: card["mask"] = mask
	_hit_cards.append(card)

## Todas las posiciones de cartas son absolutas, compartidas con hitboxes y animaciones.
func _card(card_id: int, center: Vector2, size: Vector2, face_up: bool, sideways: bool,
		flipped: bool) -> Sprite2D:
	if _visual != null and _visual.hides(center): return null
	# A escala 1 (800x600) se dibuja como el original: minis nativas y cache de mano de
	# 41f130. Reducir el arte completo con filtro lineal y sin mipmaps produce aliasing en
	# reversos y pilas (cotejo de inicio de duelo de Joey, 25-10-2026). Con la ventana
	# ampliada se conserva el arte completo para no perder detalle.
	var render_scale := maxf(get_viewport().get_final_transform().get_scale().y, (Engine.get_main_loop() as SceneTree).root.get_stretch_transform().get_scale().y)
	if render_scale <= 1.0:
		return _native_card(card_id, center, size, face_up, sideways, flipped)
	# Boca arriba en el campo: cara completa (200x290) en vez de la mini de 50x72, que al
	# ampliar la ventana se ve borrosa (el arte de la mini son ~37x40 px). Los reversos y las
	# pilas siguen con la mini: ahi el arte no se ve y ahorra memoria.
	var mini := size == CARD_SIZE and not (face_up and card_id >= 0)
	var tex: Texture2D = CardDB.card_texture(card_id, mini) if face_up and card_id >= 0 \
			else Assets.texture("common/mini/card_ura.png" if mini else "common/card/card_ura.png")
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.scale = size / tex.get_size()
	s.position = center
	s.rotation = (PI / 2 if sideways else 0.0) + (PI if flipped else 0.0)
	if size == HAND_SIZE and not sideways:
		# Mantener la orientacion y el anclaje nativos, sin reducir la imagen.
		if flipped:
			var key := tex.get_instance_id()
			if not _oriented_hand_textures.has(key):
				var image: Image = tex.get_image().duplicate()
				image.flip_x()
				image.flip_y()
				_oriented_hand_textures[key] = ImageTexture.create_from_image(image)
			s.texture = _oriented_hand_textures[key]
		s.rotation = 0
		s.centered = false
		s.offset = Vector2(-50,-72) / s.scale
	_board.add_child(s)
	return s


## Ruta nativa a escala 1: mini de 50x72 en el campo y cache de mano de 41f130.
func _native_card(card_id: int, center: Vector2, size: Vector2, face_up: bool, sideways: bool,
		flipped: bool) -> Sprite2D:
	var mini := size == CARD_SIZE
	var tex: Texture2D = CardDB.card_texture(card_id, mini) if face_up and card_id >= 0 \
			else Assets.texture("common/mini/card_ura.png" if mini else "common/card/card_ura.png")
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	# La cache de mano es una textura propia: el id permite reconocer la carta dibujada.
	s.set_meta("card", card_id if face_up else -1)
	#41f130 cachea la carta grande a escala0x8000 con muestreo discreto.
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = size / tex.get_size()
	s.position = center
	s.rotation = (PI / 2 if sideways else 0.0) + (PI if flipped else 0.0)
	if size == HAND_SIZE and not sideways:
		#41f130 crea primero la orientacion0/180 y despues la cache a0x8000.
		var key := "%s:%s:%s" % [game, tex.get_instance_id(), flipped]
		if not _native_hand_textures.has(key):
			var image: Image = tex.get_image().duplicate()
			if game == "joey":
				# Joey toma el pixel par (2x, 2y) del arte en su orientacion y gira despues la mano
				# rival: asi coinciden las dos manos con las capturas del duelo completo
				# (25-10-2026). Con Image.resize(NEAREST), pixel impar, ~12 % de la mano era distinto.
				# Kaiba (D24) ya coincide con el muestreo anterior; Yugi no tiene cotejo de la mano.
				var cache := Image.create(100, 145, false, image.get_format())
				for y in 145:
					for x in 100:
						cache.set_pixel(x, y, image.get_pixel(mini(x * 2, image.get_width() - 1), mini(y * 2, image.get_height() - 1)))
				image = cache
			if flipped:
				image.flip_x()
				image.flip_y()
			if game != "joey": image.resize(100, 145, Image.INTERPOLATE_NEAREST)
			_native_hand_textures[key] = ImageTexture.create_from_image(image)
		s.texture = _native_hand_textures[key]
		s.scale = Vector2.ONE
		s.rotation = 0
		s.centered = false
		s.offset = Vector2(-50, -72)
	_board.add_child(s)
	return s


func _leave_replay() -> void:
	_files.clear()
	Audio.stop_music()
	Game.open_title(game, "duel")


func _unhandled_input(event: InputEvent) -> void:
	var key_pressed: bool = event is InputEventKey and event.pressed and not event.echo
	var button_pressed: bool = event is InputEventMouseButton and event.pressed
	if kind == "demo" and (key_pressed or button_pressed):
		_leave_replay()
		get_viewport().set_input_as_handled()
		return
	if kind == "replay":
		if event.is_action_pressed("ui_cancel"):
			_leave_replay()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or (button_pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		Audio.stop_music()
		if _lesson > 0: Game.open_tutorial(game)
		else: Game.open_title(game, "duel")
	elif _tutorial != null and ((event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventKey
			and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER])):
		_tutorial.accept()
		get_viewport().set_input_as_handled()
