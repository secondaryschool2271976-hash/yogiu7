extends Node2D
signal background_shade_changed(alpha: float, band_progress: float)
const FieldEffects = preload("res://scenes/duel/duel_field_visual.gd")
const BasicEffects = preload("res://scenes/duel/duel_basic_effects.gd")
const SpecialEffects = preload("res://scenes/duel/duel_special_effects.gd")
const PortraitEffects = preload("res://scenes/duel/duel_portrait_effects.gd")
const StartShade = preload("res://scenes/duel/duel_start_shade.gd")
const ClassicPile = preload("res://scenes/duel/classic_pile.gd")
## Presentación determinista: consume eventos, sin escribir memoria ni usar el RNG del duelo.
## El dueño avanza este reloj y detiene el motor mientras haya una secuencia activa.
const SIZE := DuelGeometry.FIELD_SIZE
## Pick mark (2026-12-10): after an Activate pick the board shows nothing for 11 of the 17 frames
## between the pick and the effect starting (four gaps, 2+3+4+2 = 0.367 s at 30 Hz; 1.18 s of rig wall
## time between the flight ending and the effect). This keeps the picked card outlined for that window.
## It does not make the engine faster: the frame count of the window is unchanged.
const PICK_MARK_MS := 6000
## Ceiling on the mark's total life, measured from the pick. The refresh while a card is in flight
## must not be able to hold the outline forever: a move is 8 animation frames stretched to 14 ticks
## at ANIM_SLOW (1.25), which is about 5.9 s on the slowest rig measured here (0.42 s/frame), so 3x
## that leaves room for a legitimate flight plus its hold and still clears a stuck one inside 18 s.
const PICK_MARK_CEILING_MS := 18000
var _pick_mark_center := Vector2.ZERO
var _pick_mark_size := SIZE
var _pick_mark_until := 0
var _pick_mark_armed_at := 0
var _pick_mark_armed := false
## Capa del retrato de reaccion, sobre las cifras de dano (capa 100 en duel_basic_effects).
const PORTRAIT_Z := 110
var game: String
var hidden_hand: bool
var pending: Array[Dictionary] = []
var overlays: Array[Dictionary] = []
var active: Dictionary = {}
## Lo que va del tick actual al siguiente, 0..1, para el dibujo de las formas que _interpolate no
## puede suavizar (solo lleva posicion, escala y rotacion, no los vertices de un poligono).
var render_sub := 0.0
## Optional gate: while this returns true the native phase plate is still drawing, so a queued card
## animation must not start over it. Set by the screen that owns the panel; unset means no gate.
var phase_gate_fn: Callable = Callable()
## Set when a queued item was held by the gate. The completion path that calls _begin() is
## edge-triggered (it runs once, when an item finishes), so without this retry a held item never
## starts again: measured 2026-12-10, two items sat in pending for 10+ frames with the plate done.
var _gate_held := false
var frame := 0
## Sub-tick fraction for the three slowed card motions. Their clock runs at 1/ANIM_SLOW or
## 1/ANIM_SLOW, so part of a tick is spent without a new engine frame and the previous frame would be
## drawn again (8 frames over 10 ticks at 0.8, measured in tests/anim_pace). Drawing between two
## ticks removes the repeated draw without touching the constant the user asked for. At a whole tick
## (0.0) every formula below reduces to the integer one, so the frame the native engine draws is
## drawn identically; only the frames between ticks are new.
var _draw_frac := 0.0
var _deck_draw_sprite: Sprite2D
## HIDES QUEUE-BOUND (2026-12-20, «الورقة بتتسحب وفي دور السحب بتتسحب تاني»): the destination hand slot of a draw
## stays dark from the moment its event is ENQUEUED until the flight lands. `hide` alone only covers the frames the
## flight is ACTIVE, and a draw queued behind the turn banner waits ~92 frames there - measured on
## tests/duel_draw_turn_probe.gd, the card at rest in the hand at f5, the flight starting at f97, the slot dark only
## from f97. An entry is removed the frame its event becomes active (the event's own `hide` takes over) and again when
## it finishes, so a dropped event cannot leave a slot dark.
var _standing_hides: Array = []
## ARRIVALS TO A PILE (2026-12-20, «الكارت بيختفي وبعدين بيروح الجراف»): while a card is flying into a pile the
## pile must not draw it yet. The destroy writes the Graveyard before it presents the motion (duel_port_a.gd:588
## then :592), and the pile draws its top from memory, so the pile showed the card from the frame memory changed
## and the flight then arrived on top of it (measured: pile copy at f2, flight from f8, two copies for 20 frames).
## Same lifetime as the standing hide: added at enqueue, dropped when the event finishes, cleared on reset.
var _pending_arrivals: Array = []
var _clock := 0.0
## Online (Joey network duel): a long queue of moves (hand discards/draws) runs faster (x8 while a move/draw/discard flight is playing) so multi-card effects do not lag.
var net_fast := false
## A control change whose flight has ended but whose engine memory has not caught up yet. The engine
## presents "zone_move" in step 1 of 0x83 and copies the zones in step 2, so the landing frame sees the
## OLD zone still occupied and the NEW one still empty; _reconcile_control_move() read memory at that
## one frame, did nothing, and the board kept the stale image until the idle resync. Measured in the
## real offline scene: 44 ticks (1.5 s) with the card drawn on the side it had already left. This watch
## re-checks the two zones for a bounded stretch after the landing.
var _ctl_watch: Dictionary = {}
const CTL_WATCH_TICKS := 40
const NET_FAST_FACTOR := 1.0
## Tribute Summon online: the tribute mark release, the flight to the zone and the set/summon flash are included.
const NET_FAST_MODES: Array[String] = ["move", "sacrifice_release", "set", "summon", "special", "special_summon", "flip", "change_position", "joey_summon", "joey_summon_exit"]
## Offline: the duel waits for a character voice line to finish before the NEXT action starts (the
## animation itself is not slowed). VOICE_WAIT_CAP is only the safety stop for a clip that never ends,
## in ticks at 30/s. It was 15 (0.5 s), which let every bundled line (1-2 s) be overrun by the next
## action. 150 = 5 s, above the longest bundled line (2.00 s). Raise it if a longer dub is added.
## Online never waits (net_skip_voice_wait clears wait_voice in _begin).
const VOICE_WAIT_CAP := 150
## Online (any engine): every event plays faster, not only the move/summon modes above. The duel
## scene freezes the engine while an event plays, so this is the whole difference between an online
## action and an offline one. Must stay 1.0: online animations keep the offline speed (user rule).
const ONLINE_RATE := 1.0
## Online: effect activation / chain / confirmation events play fast. The engine is frozen while they
## run, so their length is the wait the player feels between activating an effect and its confirmation.
## Draws, flips, moves and summons play at native speed (NET_FAST_FACTOR 1.0).
const NET_EFFECT_RATE := 4.0
## Online: the LP counter is a wait the player sits through after the hit, but the number has to
## stay readable, so it gets its own rate instead of NET_EFFECT_RATE. 2.0 halves the count: 3000
## damage goes from 62 frames (2.07 s) to 31 frames (1.03 s). One-line tuning knob.
const LP_RATE := 2.0
## Online: the activation flash ("card_effect") is the one effect event that is a visual, not a wait.
## NET_EFFECT_RATE 4.0 times the scene's 1.65 online delta made it 6.6x native (17 + 33 frames in about
## 8 ticks), so it was gone before it could be read. NET_FLASH_SPEED is its speed against native, delta
## included (1.0 = same as offline, 6.6 = old). One-line knob. Only this mode changes; chain/confirm waits stay 4x.
const NET_FLASH_SPEED := 1.5
const NET_FLASH_MODES: Array[String] = ["card_effect"]
const NET_EFFECT_MODES: Array[String] = ["card_effect", "chain_wait", "marker_wait", "wait", "battle_result"]
## Card animation pacing (draw, move, flip), offline and online. The original engine's frame counts are
## kept; the clock runs 1/ANIM_SLOW as fast while one of these plays, so an 8 frame flight takes 14 ticks
## at 1.75. One-line tuning knob: 1.0 = native engine speed, higher = slower. Lowered 1.75 -> 1.25 (user: offline card movement too slow). It applies offline AND online (clock_scale_for has no offline-only branch). Summon, set, chain, effect and
## response pacing are NOT affected. A draw is queued as mode "move".
const ANIM_SLOW := 1.25
## A flip gets its own scale. It shares mode "move" with a placement? No: a flip is queued as mode
## A flip takes the same ANIM_SLOW as a placement: the player reads it as the card turning over
## rather than as a card arriving. FLIP_SLOW (2.2) was removed on 2026-12-10 and a flip is back to
## ANIM_SLOW, 8 frames -> 10 ticks at 30 Hz, the 1.3.5 value. FLIP_SLOW came from c91344e0, which
## introduced 2.2 to slow a DRAW; the flip was never measured ("bounded, not measured": a set
## monster could not be flipped by the probe) and 2.2 was arithmetic picked to land 18 ticks. When
## 7503f01b put the draw back on ANIM_SLOW after the user reported 1.4.2 drawing slower, the flip
## kept 2.2 with no measured defect behind it, which made every flip 1.80x slower than 1.3.5.
const ANIM_SLOW_MODES: Array[String] = ["move", "flip", "change_position"]
## Online: normal_duel multiplies every frame delta by this before the presentation sees it
## (`vis_delta := _delta * (1.65 if _lan else 1.0)`). A card move cancels it below so an online
## draw runs frame for frame like the offline one. Keep it equal to that multiplier.
const ONLINE_MOVE_DELTA := 1.65
## Online: a voice object waits for its clip to finish (Audio.sfx_finished). Hold a short beat
## instead so a 3 s line does not stall the turn; the clip keeps playing on its own.
const ONLINE_VOICE_FRAMES := 20
var net_rate := 1.0
var net_online := false


## EXPERIMENT (default off): true when the only thing playing is effect/chain/confirm events, so the
## duel scene may keep stepping the engine meanwhile. Moves, flips, summons, battle and sacrifice
## visuals still freeze the engine as before.
func only_effect_events_playing() -> bool:
	if not overlays.is_empty() or not _sacrifice.is_empty() or _battle["state"] != 0:
		return false
	if active.is_empty() and pending.is_empty():
		return false
	if not active.is_empty() and not (String(active.get("mode", "")) in NET_EFFECT_MODES):
		return false
	for e in pending:
		if not (String(e.get("mode", "")) in NET_EFFECT_MODES):
			return false
	return true
var net_skip_voice_wait := false
## Set by the scene: true while the engine has presentation events the scene has not handed over yet. A remote packet
## (or any effect run outside the frame loop) changes engine memory before its events are collected; the idle
## self-heal must not paint that change on the table first (the summoned monster showed before its summon).
var uncollected_events := Callable()


## Called by the duel scene when the match is online (relay or LAN).
## Pacing rule (user, 6:01 PM): online, card animation speed (draw, flip, card movement) must be the
## natural offline speed. Only execution and response waits - effect activation, chain, confirmations -
## may run fast. So this is the single place that decides how fast an event plays:
##   offline                  -> 1.0 (native, unchanged)
##   online, effect/chain/wait -> NET_EFFECT_RATE
##   online, anything else     -> 1.0 (native, same as offline)
static func clock_scale_for(online: bool, fast: bool, active_mode: String, pending_mode: String, flip_like: bool = false) -> float:
	# flip_like is kept in the signature so the call sites do not change; a flip is no longer
	# paced differently from any other card motion.
	var slow: float = ANIM_SLOW
	var mode := active_mode if active_mode != "" else pending_mode
	if mode == "":
		return 1.0
	if online and (mode in NET_FLASH_MODES):
		return NET_FLASH_SPEED / ONLINE_MOVE_DELTA
	if online and (mode in NET_EFFECT_MODES):
		return NET_EFFECT_RATE
	if online and mode == "lp_total":
		# The damage count, not the animation: it is the tail the player waits through.
		return LP_RATE
	if online and mode == "move":
		# Cancel the scene's online delta for card moves only: 1.65 x (1/ANIM_SLOW)/1.65 =
		# 1/ANIM_SLOW, exactly the offline draw. Flip and change_position keep the plain value.
		return (1.0 / slow) / ONLINE_MOVE_DELTA
	if mode in ANIM_SLOW_MODES:
		return 1.0 / slow
	if not online and fast and (mode in NET_FAST_MODES):
		return NET_FAST_FACTOR
	return 1.0


## True for the items the user named as too fast: a draw (deck -> hand) and a flip. A placement
## flight (hand -> field zone) is also mode "move" and must keep ANIM_SLOW.
## True only for a flip. A deck-to-hand draw used to answer true here as well; it answers false now
## so a draw is paced by ANIM_SLOW like every other move, which is what the player had in 1.4.1.
static func _flip_like(item: Dictionary) -> bool:
	return String(item.get("mode", "")) == "flip"


## Called by the pointer the moment the player commits an Activate pick. Anchors on the hand card
## under the tap; _tick_pick_mark moves the outline to the field zone when the flight starts.
func pick_mark(point: Vector2) -> void:
	var duel = _duel_ref
	var found := false
	if duel != null:
		for p in 2:
			var count := int(duel.m.u8(DuelMem.pl(p) + 2))
			for i in count:
				var pos: Vector2 = hand(p, i, count)
				if pos.distance_to(point) <= 60.0:
					_pick_mark_center = pos
					_pick_mark_size = DuelGeometry.HAND_SIZE
					found = true
					break
			if found: break
	if not found and duel != null:
		var hit := _field_zone_at(duel, point)
		if hit.size() == 2:
			_pick_mark_center = hit[0]
			_pick_mark_size = hit[1]
			found = true
	if not found:
		_pick_mark_center = point
		_pick_mark_size = DuelGeometry.HAND_SIZE
	_pick_mark_until = Time.get_ticks_msec() + PICK_MARK_MS
	_pick_mark_armed_at = Time.get_ticks_msec()
	_pick_mark_armed = true


## The field zone under the point, as [centre, drawn size], or [] when the point is not on one.
## A field card is drawn at FIELD_SIZE, sideways when it is in defence, so both orientations are
## tested and the outline follows the one that matched. The tap is a press point on the card and not
## the zone centre: anchoring on it drew a 108x153 box (HAND_SIZE + 8) on a 50x72 card, leaving the
## card in the lower-left corner of the outline with an empty zone above it (measured 2026-12-10).
func _field_zone_at(duel, point: Vector2) -> Array:
	var near: Array = []
	var near_d := 60.0
	for p in 2:
		for z in 11:
			var c: Vector2 = zone(p, z)
			var sideways := (int(duel.m.u8(DuelMem.zone(p, z) + 6)) & 1) == 1
			var size: Vector2 = Vector2(SIZE.y, SIZE.x) if sideways else SIZE
			if Rect2(c - size / 2.0, size).has_point(point):
				return [c, size]
			var d := c.distance_to(point)
			if d <= near_d:
				near_d = d
				near = [c, size]
	return near


## Hard clear: the mark never outlives PICK_MARK_MS, so a missing card_effect (disconnect, cancel,
## error) cannot leave a card highlighted forever. The deadline is a bound, not a schedule: it has to
## be well clear of the real window (0.57 s at 30 Hz) because a slow renderer stretches that window.
func _tick_pick_mark() -> void:
	if not _pick_mark_armed:
		return
	var mode := String(active.get("mode", ""))
	# The hold is measured from when the outline lands, not from when the flight began: a slow renderer
	# stretches the flight, and the deadline used to run out mid-air, so on that rig the outline never
	# reached the destination zone at all (measured 2026-12-10 at 0.4 s/frame). Refreshing here while
	# the card is in flight keeps the number where it is and gives a slow rig the same visible hold as
	# a fast one. The bound still holds everywhere else: the deadline only stops counting while the
	# card is actually moving.
	if mode == "move":
		_pick_mark_until = Time.get_ticks_msec() + PICK_MARK_MS
	if mode in ["card_effect", "multi", "card_effect_special"] or Time.get_ticks_msec() >= _pick_mark_armed_at + PICK_MARK_CEILING_MS or (mode != "move" and Time.get_ticks_msec() >= _pick_mark_until):
		_pick_mark_armed = false
		return
	# The flight itself keeps the outline on the hand slot (measured: the card is visibly flying, so the
	# slot is not "unmarked"); when the destination zone is known the outline moves onto the card there.
	if mode == "move":
		var dst: Array = active.get("dst", [])
		if dst.size() >= 2 and int(dst[1]) < 11:
			var np: Vector2 = zone(int(dst[0]), int(dst[1]))
			if np.distance_to(_pick_mark_center) > 1.0:
				_pick_mark_center = np
				# A card placed in defence lands sideways: follow the orientation it is drawn at
				# instead of always using the attack rect.
				var sideways := _duel_ref != null and (int(_duel_ref.m.u8(DuelMem.zone(int(dst[0]), int(dst[1])) + 6)) & 1) == 1
				_pick_mark_size = Vector2(SIZE.y, SIZE.x) if sideways else SIZE


## Drawn last in the frame so the outline sits on top of the cards. The presentation clears every
## child each frame (_render -> _clear), so this is rebuilt per frame and never held.
func _render_pick_mark() -> void:
	if not _pick_mark_armed:
		return
	var line := Line2D.new()
	line.width = 4.0
	line.default_color = Color(1.0, 0.82, 0.2, 0.95)
	line.closed = true
	line.antialiased = true
	line.z_index = PORTRAIT_Z + 1
	var half: Vector2 = _pick_mark_size / 2.0 + Vector2(4.0, 4.0)
	var c := _pick_mark_center
	line.points = PackedVector2Array([c + Vector2(-half.x, -half.y), c + Vector2(half.x, -half.y), c + Vector2(half.x, half.y), c + Vector2(-half.x, half.y)])
	add_child(line)


func set_online_pacing(on: bool) -> void:
	net_rate = ONLINE_RATE if on else 1.0
	net_online = on
	net_skip_voice_wait = on
var displayed_lp := [-1, -1]
var played: Dictionary = {}
var _chain: Dictionary = {}
var _phase_player := -1
var hand_positions: Dictionary = {}
var visual_tick := 0
## Campo de prioridad nativa negativa: extrae MT antes de Exodia en cada tick.
var native_field_tick := Callable()
var _visual_clock := 0.0
## Interpolacion entre ticks para dibujar a la frecuencia del monitor sin cambiar la velocidad:
## sprites del tick anterior y del actual (textura, posicion, escala, giro, alfa) y tick en que
## se tomo la instantanea actual. En cada fotograma se mezcla del anterior al actual segun la
## fraccion de tick transcurrida; en los ticks enteros se dibuja exactamente el estado nativo.
var _snap_prev: Array = []
var _snap_cur: Array = []
var _snap_tick := -1
var _snap_dirty := true
var _snap_pairs: Array = []
var _blend_ghosts: Array[Sprite2D] = []
var _draw_pointer := Vector2.ZERO
var _draw_game_tick := -1
var _restore_music := ""
var _attack_player := -1
## Efectos de sacrificio vivos (FUN_004650d0), por "jugador:zona": contador +0x14, giro +0x18,
## suelto +0x10, centro, defensa (bit 0x4000 de +0x24) y las 8 posiciones de las estrellas.
var _sacrifice := {}
## Motor del duelo (para seguir la carta de los efectos que acompanan a un objeto visual).
var _duel_ref: Duel
var _ctl_dbg := ""
var _field_mismatch_ticks := 0
var _ctl_dbg_until := -1
## Objetos visuales de las cartas de la mesa (DAT_005af738). Lo que se dibuja sale de aqui, no
## de la memoria del motor: el objeto llega antes de que el comando escriba la zona (405950
## paso 4), sigue en su zona cuando 0x78 la vacia, y la pila solo cambia de imagen al llegar.
var table := DuelCardTable.new()
## Zonas cuyo indice logico retiro el nucleo (0x78 / Joey 405020) mientras el objeto sigue.
var _field_detached: Dictionary = table.detached
## Ultimo valor del comando 0x11 (0x4359a0 compara con +0x1c).
var _field_value := -1
## Objeto de batalla (DAT_005af6f0, 0x40d4c0): estado +0x10, contador +0x14, jugador +0x18 y
## atacante +0x1c. 0 fuera de la batalla, 1 fase de batalla (0x40ce80/0x40cbe0), 2 atacante
## elegido (0x40cc00), 3 apuntando (0x40cc30), 4 ataque (0x40cc40), 6/7 resultado (0x40cca0).
var _battle := {"state": 0, "counter": 0, "p": 0, "zone": -1}
## Posicion del raton (la usa el estado 3).
var pointer := Vector2.ZERO

func _init(game_id: String, conceal_hand: bool = false) -> void:
	game = game_id
	hidden_hand = conceal_hand
	z_index = 50

func reset(duel: Duel) -> void:
	if _duel_ref != null and _duel_ref != duel and _duel_ref.card_visual_query == Callable(self, "card_object_index"):
		_duel_ref.card_visual_query = Callable()
		_duel_ref.card_objects_busy_query = Callable()
	_duel_ref = duel
	duel.card_visual_query = Callable(self, "card_object_index")
	if game in ["yugi", "kaiba"]:
		duel.card_objects_busy_query = card_objects_busy
	table.sync(duel)
	_field_value = -1
	_battle = {"state": 0, "counter": 0, "p": 0, "zone": -1}
	_phase_was_battle = false
	_lp_number = {}
	_shade_on = false
	_shade_c = 0
	_start_banner_shade = false
	_shade_draw_c = 0
	_shade_shown = [0, 0]
	_shade_shown_tick = -1
	_start_banner_last_draw = false
	end_banner = ""
	_finish_music()
	pending.clear()
	overlays.clear()
	_standing_hides.clear()
	_pending_arrivals.clear()
	active.clear()
	_chain.clear()
	_sacrifice.clear()
	_phase_player = -1
	_attack_player = -1
	frame = 0
	_clock = 0
	visual_tick = 0
	_visual_clock = 0
	_snap_prev.clear()
	_snap_cur.clear()
	_snap_pairs.clear()
	_snap_tick = -1
	PortraitEffects.reset_duel_state(duel)
	for p in 2:
		# Ka45fa40 inicializa +24 del objeto visual en8000 antes del comando10.
		# El motor sigue en cero; se respetan LP explicitos de escenarios/reanudacion.
		var core_lp = duel.m.u16(DuelMem.pl(p))
		displayed_lp[p] = 8000 if game == "kaiba" and duel.executed == 0 and core_lp == 0 else core_lp
	_clear()

## Indice +0x10 que consulta el nucleo; no confundir imagen retenida y zona logica.
## Las pilas existen aunque esten vacias (412f20); una zona vacia no tiene objeto (413170).
func card_object_index(p: int, loc: int) -> int:
	if _duel_ref == null: return -1
	return table.object_index(_duel_ref, p, loc)

func card_objects_busy(include_piles := false) -> bool:
	if table.objects_busy() or active.get("from_mailbox", false): return true
	for event: Dictionary in pending:
		if event.get("from_mailbox", false): return true
	if include_piles:
		for piles: Dictionary in table.piles:
			for pile: Dictionary in piles.values():
				if pile.has("animation_state"): return true
	return false

func joey_objects_busy() -> bool:
	if busy(): return true
	# El rotulo de fase es el objeto propio de 481040 (espera 4812b0): mientras se desvanece no
	# ocupa los efectos. Contarlo retrasaba ~5 ticks el comando siguiente (0xe6 -> 0xce al
	# invocar tras la fase principal; cotejo del duelo completo, 25-10-2026).
	for overlay in overlays:
		if overlay["event"].get("mode", "") != "phase_native": return true
	return false

## 41cee0: indices de mano; campo suma indice, salvo fallback o copia separada.
func joey_card_object_exists(p: int, loc: int, i: int) -> bool:
	if _duel_ref == null: return false
	if loc == 11:
		return i >= 0 and i < table.hand[p].size()
	if loc < 11:
		# Joey 405020 copia el objeto a una ranura aparte (i > 15) hasta su salida.
		if loc + i > 10 and i > 15: return _field_detached.has("%d:%d" % [p, loc])
		return card_object_index(p, loc + i if loc + i < 11 else loc) >= 0
	return false

## Efectos de Joey cuyo objeto deja avanzar al motor en el tick en que su contador llega al fin:
## invocar (44f630). Los de batalla y los movimientos ya terminaban a tiempo (con la regla general
## salian un tick antes: 0x31, 0x33, 0x34, 0x61, 0xce); con el recuento de LP la reaccion siguiente
## se adelantaba (duelo de trampas, fotograma 3242).
func _joey_counted(effect: Dictionary) -> bool:
	if effect.is_empty() or effect.get("wait_voice", false) or effect.has("native_turn"):
		return false
	return String(effect.get("mode", "")) == "summon"


func busy() -> bool:
	# 4054b0 no espera la explosion en el contador del paso 2; en el paso 5
	# 403c70 si consulta el objeto 439930 hasta que termina su contador.
	if game in ["yugi", "kaiba"] and _duel_ref != null and (_duel_ref.cmd_op() & 0xfff) == 0x7a and _duel_ref.step() == 5:
		for overlay in overlays:
			if overlay["event"].get("kind", "") == "cmd7a" and int(overlay["frame"]) < int(overlay["event"]["native_lifetime"]) - 1: return true
	# Y405d10/Ka405fd0 cuentan ocho ticks y mueven el objeto mientras sigue vivo el efecto.
	# Solo el paso 4 consulta Y403c70/Ka403fa0 para esperar su final.
	if game in ["yugi", "kaiba"] and active.get("kind", "") == "special_summon" and _duel_ref != null and _duel_ref.step() in [2, 3]:
		return false
	if active.get("kind", "") == "token" and active.get("defer_object", false) and _duel_ref.step() in [1, 2]:
		return false
	if game == "yugi" and active.get("kind", "") == "destroy_effect" and _duel_ref != null and _duel_ref.step() in [2, 3]:
		return false
	# Los objetos se actualizan antes de consultar 403c70: en el tick que
	# alcanza el umbral el motor ya puede terminar el paso 4.
	# Kaiba igual (mismo orden objetos/motor; cotejo por valores, 30-10-2026: cada 0x43 iba +2/+3).
	if game in ["yugi", "kaiba"] and active.get("kind", "") in ["special_summon", "destroy_effect"] and _duel_ref != null and _duel_ref.step() == 4 and frame >= int(active.get("frames", 0)) - 1:
		return false
	if game in ["yugi", "kaiba"] and active.get("mode", "") == "lp_total" and _duel_ref != null and (_duel_ref.cmd_op() & 0xfff) in [0x42, 0x43] and _duel_ref.step() == 4 and frame >= int(active.get("frames", 0)) - 1:
		return false
	# Joey 44dd00 tambien actualiza los objetos antes que el motor (5c0000): al invocar, el motor
	# ya avanza el tick en que el contador llega a su fin. Sin esto cada invocacion retrasaba un
	# tick el comando siguiente (cotejo de los tres duelos, 27-10-2026: 0x6f 26 de 26).
	# phase_native ya descuenta ese tick en su espera.
	if game == "joey" and pending.is_empty() and not _start_banner_shade and _joey_counted(active) and frame >= int(active.get("frames", 0)) - 1:
		return false
	if game == "yugi" and active.get("mode", "") == "sacrifice_release" and _duel_ref != null and _duel_ref.step() == 2:
		var mark: Dictionary = _sacrifice.get(active["key"], {})
		if not mark.is_empty() and int(mark["counter"]) >= 0xf0: return false
	return not active.is_empty() or not pending.is_empty() or (_start_banner_shade and _shade_moving())

func zone(p: int, z: int) -> Vector2:
	return DuelGeometry.zone(p, z, game)

func hand(p: int, i: int, count: int) -> Vector2:
	return hand_positions.get(p * 256 + i, DuelGeometry.hand(p, i, count))

func packed_position(value: int, duel: Duel) -> Vector2:
	if ((value >> 1) & 15) == 11: return hand(value & 1, (value >> 5) & 511, duel.m.u8(DuelMem.pl(value & 1) + 2))
	var loc := (value >> 1) & 15
	if loc in DuelCardTable.PILES:
		return pile_object_position(value & 1, loc, (value >> 5) & 511)
	return DuelGeometry.packed(value, duel)

func pile_object_position(p: int, loc: int, index: int) -> Vector2:
	if loc == DuelMem.LOC_BANISH:
		return DuelGeometry.JOEY_EXCLUDED[p] if game == "joey" else DuelGeometry.location(p, loc)
	var count := int(table.piles[p][loc]["count"])
	if game == "joey": return preload("res://scenes/duel/joey_pile.gd").object_position(p, loc, index, count)
	return preload("res://scenes/duel/classic_pile.gd").object_position(p, loc, index, count)

## Whether the card a presentation command names has anything to activate, read from the card row the engine
## already loaded - never from a flag on the command, which is serialized into the replay records and sent to
## the peer, so a flag added here would be lost on playback and on the other client.
##
## False only for a MONSTER of the Normal class (prop bits 18-19: 0 normal, 1 effect, 2 fusion, 3 ritual) that
## no custom effect table handles. A card the table cannot resolve keeps the old presentation: hiding a real
## activation is worse than drawing one too many.
static func activation_applies(duel: Duel, card_id: int) -> bool:
	var index: int = duel.cards.index_of_exact(card_id)
	if index < 0:
		return true
	var ctype: int = duel.cards.type_of(index)
	if ctype <= 0 or ctype >= 0x15:
		return true
	if ((duel.cards.prop(index) >> 18) & 3) != 0:
		return true
	# A Normal Monster the custom layer gives an effect to does have something to activate.
	return CustomCardEffects.handles(card_id)


## Whether the card a presentation command names stands anywhere on this board: a zone of either side, a hand, or a
## grave. The normalizer's own fallback for a card it cannot find is a 200x290 card at (525, 300), the middle of the
## board - that is the phantom the player reported, so a flash for a card that is nowhere is dropped instead.
##
## A native activation may legitimately have left its zone already (duel_basic_effects.gd:135 says so), which is why
## a zone is not the only place that counts: a resolved Spell is in the grave, an activated Trap is still in its S/T
## zone, and a monster's effect is on the field. The index is read exactly as the normalizer reads it, sentinel
## included, so this test and that fallback can never disagree about which card the command names.
static func card_is_present(duel: Duel, card_id: int) -> bool:
	var index: int = duel.cards.index_of(card_id)
	if index < 0 or index > 0xfff:
		return false
	for p in 2:
		for z in 11:
			if (duel.m.u16(DuelMem.zone(p, z)) & 0xfff) == index: return true
		# A HAND ONLY COUNTS WHEN THE PLAYER CAN SEE IT. Nothing in the rival's hidden hand is on screen, so nothing
		# in it can be "activating" for him - and he plays offline against the CPU, whose hand is hidden. The source is
		# the ENGINE's own hand-visibility function (Duel.hand_face_up -> f5450e0, duel_port_c.gd:273; the Joey
		# adapter answers it from joey_player_flags[p] & 8, :501), NOT this file's :1869: that one is presentation
		# state and could be told a hand is open by the same memory that produced the phantom.
		if duel.hand_face_up(p):
			var hand_count: int = int(duel.m.u8(DuelMem.pl(p) + DuelMem.P_HAND_N))
			for k in hand_count:
				if (duel.m.u16(DuelMem.pl(p) + DuelMem.P_HAND + k * 4) & 0xfff) == index: return true
		if duel.f544a00(p, card_id) != 0: return true
	return false


## A card sitting in ANY hand, visible or hidden. card_is_present refuses a hidden hand on purpose (:512-520);
## this asks the narrower question the activation exception needs: was the card taken off the field at all, or is
## it still in somebody's hand? A card in a hand was not what 0x78 removed from a zone.
static func card_in_a_hand(duel: Duel, card_id: int) -> bool:
	var index: int = duel.cards.index_of(card_id)
	if index < 0 or index > 0xfff:
		return false
	for p in 2:
		var hand_count: int = int(duel.m.u8(DuelMem.pl(p) + DuelMem.P_HAND_N))
		for k in hand_count:
			if (duel.m.u16(DuelMem.pl(p) + DuelMem.P_HAND + k * 4) & 0xfff) == index: return true
	return false


func enqueue(e: Dictionary, duel: Duel) -> void:
	var kind: String = e.get("kind", "")
	var p: int = int(e.get("p", 0)) & 1
	if kind == "lp_change":
		# Y45d840/Ka45f510: con una cantidad de combate retenida solo se libera el contador.
		if _lp_number.is_empty():
			var sound := "damage" if int(e.amount) < 0 else "life_up"
			Audio.play_sfx("%s/voice/internal/%s.wav" % [game, sound])
		return
	if kind == "lp_popup":
		# Dano de combate: la cifra retenida la pone battle_result sobre la carta;
		# el popup suelto (zona 7) es solo para dano de efectos. Sin este filtro un
		# golpe monstruo contra monstruo mostraba el numero dos veces.
		if not _lp_number.has(p) and _battle_damage_zone(p) == -2:
			_lp_number[p] = {"zone": -1, "amount": int(e.amount), "start": visual_tick}
		return
	if kind == "lp_popup_clear":
		_lp_number.erase(p)
		_clear_pending_battle_damage(p)
		return
	if kind == "grave_top":
		if int(table.piles[p][DuelMem.LOC_GRAVE]["count"]) <= 0: return
		e = e.merged({"kind": "pile_top", "loc": DuelMem.LOC_GRAVE}, true)
		kind = "pile_top"
	if kind == "deck_top":
		var pile: Dictionary = table.piles[p][DuelMem.LOC_DECK]
		pile["top"] = DuelCardTable.memory_pile(duel, p, DuelMem.LOC_DECK)["top"]
		table.revision += 1
		return
	if kind == "pile_highlight":
		if game in ["yugi", "kaiba"]: ClassicPile.start(table.piles[p][e["loc"]], 8)
		return
	if kind == "pile_flip":
		if game in ["yugi", "kaiba"]:
			pending.append(e.merged({"mode": "pile_flip", "frames": 8,
				"center": pile_object_position(p, e["loc"], 1)}))
			if active.is_empty(): _begin()
		return
	if kind == "pile_top":
		var loc := int(e["loc"])
		if table.piles[p].has(loc):
			var center := pile_object_position(p, loc, 1)
			pending.append({"kind":kind, "mode":kind, "p":p, "loc":loc, "card":int(e.card),
				"before":int(table.piles[p][loc].top), "center":center, "hide":[center], "frames":8})
			if active.is_empty(): _begin()
		return
	# Setter absoluto de LP del objeto nativo; no inicia una cuenta animada.
	if kind == "lp_set":
		displayed_lp[p] = int(e["value"])
		return
	if kind == "table_sync":
		if not active.is_empty() or not pending.is_empty():
			pending.append({"kind": "table_sync", "mode": "table_sync", "frames": 0})
			return
		table.sync_from_memory(duel)
		for lp_p in 2:
			displayed_lp[lp_p] = duel.m.u16(DuelMem.pl(lp_p))
		_render_frame()
		return
	if kind == "summon_special":
		Audio.play_sfx("%s/voice/internal/reborn.wav" % game)
		if not active.is_empty() or not pending.is_empty():
			pending.append({"kind": "table_sync", "mode": "table_sync", "frames": 0})
			return
		table.sync_from_memory(duel)
		_render_frame()
		return
	if kind == "zone_clear":
		if not active.is_empty() or not pending.is_empty():
			pending.append({"kind": "zone_clear", "mode": "zone_clear", "frames": 0})
			return
		table.sync_from_memory(duel)
		_render_frame()
		return
	if kind in ["joey_field_shuffle", "joey_hand_shuffle"]:
		var effect := e.duplicate(true)
		effect["centers"] = {}
		for i in e["objects"]:
			effect["centers"][i] = hand(p,i,duel.m.u8(DuelMem.pl(p)+DuelMem.P_HAND_N)) if kind == "joey_hand_shuffle" else zone(p,i)
		effect["mode"] = kind
		effect["native_lifetime"] = 32 # 418b60: state5 counter512 decrements16.
		effect = BasicEffects.normalize(effect, duel)
		overlays.append({"event":effect, "frame":0})
		played[kind] = played.get(kind, 0) + 1
		if not active.is_empty() or not pending.is_empty():
			pending.append({"kind": kind + "_sync", "mode": kind + "_sync", "p": p, "objects": e["objects"].duplicate(), "frames": 0})
		elif kind == "joey_field_shuffle":
			# Las cartas se barajan entre los objetos de esas zonas: cada uno toma la de memoria.
			for z in e["objects"]:
				if int(z) < 11 and not table.field[p][int(z)].is_empty():
					table.field[p][int(z)]["card"] = duel.f401a70(duel.m.u32(DuelMem.zone(p, int(z))) & 0xfff)
		else:
			# C6 changes images in the existing slot objects. Moving those objects
			# by card ID would make the hand reflow cross unrelated positions.
			var mem_hand := DuelCardTable.memory_hand(duel, p)
			for i in range(mini(table.hand[p].size(), mem_hand.size())):
				table.hand[p][i]["card"] = int(mem_hand[i]["card"])
			table.revision += 1
		_render_frame()
		return
	if kind == "card_replace":
		var loc: int = e["loc"]
		var i: int = e["i"]
		if loc < 11:
			# Joey: el objeto de la zona cambia de carta sin moverse (40ff60).
			var z := loc + i if loc + i < 11 else loc
			if not table.field[p][z].is_empty(): table.field[p][z]["card"] = e["card"]
		_render_frame()
		return
	if kind == "joey_relocate_appear":
		var effect := e.duplicate(true)
		effect["mode"] = "special"
		effect["native_lifetime"] = 41 # 4500e0: +8, vivo mientras <321.
		effect = BasicEffects.normalize(effect, duel)
		overlays.append({"event":effect, "frame":0})
		played["special"] = played.get("special", 0) + 1
		Audio.play_sfx("%s/voice/internal/reborn.wav" % game)
		_render_frame()
		return
	if kind == "tutorial_place":
		var z := int(e["zone"])
		table.place(p, z, 0, {"card": int(e["card"]), "face": bool(e["face"]),
			"defense": bool(e["defense"]), "owner": p})
		return
	if kind == "token_place":
		var word := int(e["destination_word"])
		var destination := _word_loc(word)
		table.place(destination[0], destination[1], destination[2], {"card": int(e["card"]),
			"face": (word & 0x8000) != 0, "defense": (word & 0x4000) != 0, "owner": destination[0]})
		return
	if kind == "joey_object_place":
		# Joey 40d840 -> 41d160 (buzón tipo 5): el objeto aparece en su zona, sin vuelo.
		var z := int(e["zone"])
		var obj := DuelCardTable.memory_zone(duel, p, z)
		if obj.is_empty():
			obj = {"card": int(e["card"]), "face": bool(e["face"]), "defense": z < 5 and bool(e["defense"]), "owner": p}
		table.place(p, z, 0, obj)
		return
	if kind == "special_summon_place":
		_place_special(e)
		if active.get("kind", "") == "special_summon": active["object_placed"] = true
		return
	if e.get("from_mailbox", false) and e.get("instant", false):
		# 407cb0/414810 cambia la referencia aunque siga dibujándose otro efecto.
		var source = _word_loc(int(e["source_word"]))
		var word := int(e["destination_word"])
		var destination := _word_loc(word)
		var obj := table.take(duel, source[0], source[1], source[2])
		if obj.is_empty(): return
		if source[1] in DuelCardTable.PILES and not int(e.get("card", -1)) in [-1, 0xffff]:
			obj["card"] = int(e["card"])
		var loc: int = destination[1]
		if loc in DuelCardTable.PILES and int(obj["card"]) >= 0x780 and int(obj["card"]) < 2000: return
		obj["face"] = (word & 0x8000) != 0
		obj["defense"] = loc < 5 and (word & 0x4000) != 0
		table.place(destination[0], loc, destination[2], obj)
		if loc in DuelCardTable.PILES:
			table.land(destination[0], loc, loc != DuelMem.LOC_DECK or destination[2] == 0)
		return
	if kind == "field_detach":
		# 0x78 / Joey 405020 retiran el indice logico; el objeto visual sigue en la zona hasta
		# que un comando lo mueva (0x7a, 0xb5...). La tabla no cambia mientras ese comando exista.
		var dkey := "%d:%d" % [p, e["zone"]]
		_field_detached[dkey] = int(e.get("card", -1))
		# Pero el detach es una promesa de que un movimiento viene detras, y quien la hace es el op:
		# change_control llama a f570790 (el 0x78) y acto seguido presenta el "move" del mismo objeto
		# (custom_duel_ops.gd:4429 y :4431), asi que el movimiento ya esta en la cola cuando este
		# detach se maneja. Si no hay nada en la cola para este objeto, la promesa no se puede
		# cumplir: la zona se limpia ahora en vez de esperar al contador de 90 ticks.
		if not _move_claims(p, int(e["zone"]), int(e.get("card", -1))):
			# Solo se limpia la carta que este detach nombra. La zona puede llevar ya el reemplazo
			# colocado despues del detach: medido en tests/drawn_faces/place_order, limpiar por indice
			# borraba la carta nueva y la zona se quedaba vacia 39 muestras, hasta su land (f39).
			var dz: int = int(e["zone"])
			var held: Dictionary = table.field[p][dz]
			if held.is_empty() or int(held.get("card", -1)) == int(e.get("card", -1)):
				table.field[p][dz] = {}
				table.revision += 1
			_field_detached.erase(dkey)
		return
	if kind == "field_remove":
		table.take(duel, p, int(e["zone"]), 0)
		return
	var d: Dictionary = e.duplicate(true)
	d["mode"] = kind
	d["frames"] = 8 # 410030: +0x20 hasta0x100.
	d["center"] = zone(p, clampi(int(e.get("zone", 0)), 0, 10))
	if kind == "cmd32":
		_attack_player = p
		return
	if kind == "phase" and int(e.get("phase", -1)) == 3: _attack_player = p
	# FUN_00402840: la fase 3 activa el objeto de batalla (0x40ce80) y salir de ella lo apaga
	# (0x40cbd0); el evento sigue luego a la rama de retratos.
	if kind == "phase": _battle_event(kind, e, p)
	# 0xe9 (fusion): antes del efecto, el paso 0 de 0x406450 / 0x406710 pide una reaccion
	# (vacia en Yugi; reaction12 en Kaiba).
	if kind == "cmd" and e.get("op", 0) == 0xe9:
		var reaction := PortraitEffects.normalize(d.merged({"game": game}), duel)
		if not reaction.is_empty():
			pending.append(reaction)
			if active.is_empty(): _begin()
		return # El efecto se crea desde el paso 1 del nucleo, tras esta reaccion.
	if kind in ["reaction_destroy", "reaction_flip", "reaction_lp", "reaction_card", "reaction_activation", "phase"] or (kind == "cmd" and e.get("op", 0) in [0x07, 0xad, 0xe6]):
		d["game"] = game
		if kind == "phase":
			# 0x460b00 -> 0x460a10: mismo jugador y fase de batalla: battle_turn.wav (0x10000011).
			if _phase_player == p and int(e.get("phase", -1)) == 3:
				d["sound_file"] = "battle_turn"
			if _phase_player >= 0 and _phase_player != p:
				pending.append(PortraitEffects.normalize({"kind": "next_turn", "p": _phase_player, "game": game}, duel))
				if game in ["yugi", "kaiba"]:
					# 460bb0 (Kaiba igual): con otro jugador el panel cuenta +0x168 hasta 0x200 (64 ticks) antes de
					# la fase y 460b80 espera todo ese tramo; el dibujo del cambio dura 48.
					pending.append({"mode": "wait", "frames": 16, "center": Vector2(525, 300)})
			_phase_player = p
		d = PortraitEffects.normalize(d, duel)
		if d.is_empty(): return
		# Kaiba 406250 (0x72): el bust-up de la carta activada tampoco retiene el comando (Ka64 y
		# magic_active en ticks seguidos en el cotejo por valores de la tanda variada).
		if ((game == "yugi" and d.get("cmd_c5", false)) or (game == "kaiba" and d.get("cmd_72", false))) 				and d.get("mode", "") == "portrait_native":
			# 405950 paso 0 (402610): el bust-up de la magia activada desde la mano no retiene el
			# comando; en el cotejo del duelo completo (30-10-2026) 0xc5 dura 14 ticks con el retrato
			# aun en pantalla. Sigue dibujandose como capa; en ese cotejo desaparece hacia los 30 ticks.
			d["native_lifetime"] = 30
			d["frames"] = 1
			d["wait_voice"] = false
		if d.get("mode", "") == "phase_native" and game in ["yugi", "kaiba", "joey"]:
			# 402840 espera a 460b80 (Kaiba igual: sin esta regla cada fase llegaba 17 ticks tarde en el
			# cotejo de su duelo completo, 29-10-2026): contador +0x164 > 0x7f (16 ticks; 24 en batalla, que sube
			# de 4 en 4 entre 0x40 y 0x80). El panel sigue hasta 0x100 sin bloquear.
			# Joey 4812b0 (desde 404920) libera igual con +0x14c > 0x7f, que 481370 sube de 8 en 8
			# (de 4 en 4 en batalla); el cotejo del duelo completo (25-10-2026) lo confirma.
			d["native_lifetime"] = d["frames"]
			# El primer avance del rótulo ocurre en el tick que lo crea. Al llegar a 0x80
			# se libera la orden, pero el rótulo sigue dibujándose hasta 0x100.
			d["frames"] = 24 if int(d.get("phase", 0)) == 3 else 16
			if game in ["joey", "kaiba"]: d["frames"] = int(d["frames"]) - 1
		pending.append(d)
		if active.is_empty(): _begin()
		return
	_battle_event(kind, e, p)
	match kind:
		"fusion":
			d["frames"] = SpecialEffects.timings("fusion", d)
			# Kaiba 43f2c0/43f3cc: solo el Dragon definitivo (17b) inicia m_ulti.
			# El resto no activa sonido en el constructor; la musica vuelve via bgm.
			if game == "kaiba" and int(d.get("card", 0)) == 0x17b:
				d["music_once"] = "kaiba/voice/stream/m_ulti.wav"
			if _is_kaiba_demo():
				# 43a460: voces del objeto de fusión en los contadores 0x80 y 0x180.
				d["sounds"] = [[32, "kaiba/voice/internal/ka50.wav"]] if p == 0 else [[96, "kaiba/voice/internal/ka13.wav"]]
			if game == "yugi":
				# 0x439d20 (contador = fotograma * 4): fusion1 en 4 (sonido de modo), fusion2 en
				# 0x180; +0x10 es el jugador (0x43eb90, param_1 de 0x406450): el humano oye
				# Yugi_50 en 0x80, la CPU Yugi_12 en 0x40 y Yugi_13 en 0x180.
				var voices: Array = [[32, "yugi_50"]] if p == 0 else [[16, "yugi_12"], [96, "yugi_13"]]
				d["sounds"] = [[96, "yugi/voice/internal/fusion2.wav"]]
				for v: Array in voices:
					d["sounds"].append([v[0], "yugi/voice/internal/%s.wav" % v[1]])
		"zone_marker":
			# FUN_00465480 (tipo 0, al marcar un sacrificio) crea el efecto, que se queda en
			# 0x80 sobre la carta; FUN_00465550 (tipo 1, comando 0x95) lo suelta o lo crea
			# suelto, y el comando espera a que termine (FUN_00403c40).
			if int(e.get("type", 0)) == 2:
				# FUN_00465640 (comando 0x59): efecto de material de fusion (0x4652d0) sobre la
				# carta de la ubicacion `zone` (codigo 0-15) y posicion `value`, si no existe.
				var loc := int(e.get("zone", 0))
				var index := int(e.get("value", 0))
				var material := table.fusion_material(p, loc, index)
				var fkey := "f:%d:%d:%d" % [p, loc, index]
				if not _sacrifice.has(fkey) and not material.is_empty():
					_sacrifice[fkey] = {"kind": "fusion", "counter": 0, "rot": 0, "release": false,
							"p": p, "hand": loc == DuelMem.LOC_HAND, "object": material}
				return
			var key = "%d:%d" % [p, int(e.get("zone", 0))]
			if not _sacrifice.has(key):
				_sacrifice[key] = _new_sacrifice(p, int(e.get("zone", 0)), duel)
			if int(e.get("type", 0)) == 1:
				pending.append({"mode": "sacrifice_release", "key": key, "frames": 1 << 20, "p": p})
				if active.is_empty(): _begin()
			return
		"zone_marker_clear":
			# FUN_00464cd0: apaga los efectos que no se han soltado.
			for key in _sacrifice.keys():
				if not _sacrifice[key]["release"]: _sacrifice.erase(key)
			return
		"draw":
			d["mode"] = "move"
			d["from_pos"] = DuelGeometry.DECK[p]
			d["to_pos"] = hand(p, maxi(0, duel.m.u8(DuelMem.pl(p) + 2) - 1), duel.m.u8(DuelMem.pl(p) + 2))
			d["hidden"] = hidden_hand and p == 1
			# 548e80: la memoria ya tiene la carta en la mano; el objeto sale del mazo al final.
			d["src"] = [p, DuelMem.LOC_DECK, 0]
			d["dst"] = [p, DuelMem.LOC_HAND, -1]
			# THE CARD IS DRAWN IN THE HAND BEFORE THE FLIGHT ARRIVES (2026-12-18, «انت تحس حركه الكارت بيجي
			# مرتين»): the draw command writes the card into the hand before it presents the motion
			# (duel_cmds.gd:528), so the table, synced from memory, draws it at rest from the first frame while the
			# flight's own copy plays and lands on it - two visible copies of the same card for ten frames, measured
			# on tests/duel_bugs_probe.gd ARM W. The destination slot is hidden for the length of the flight, the
			# same contract the summon and set arms keep (duel_basic_effects.gd:35). A move that carries no
			# native_lifetime leaves no overlay behind (duel_presentation.gd:1714), so the slot is drawn again on
			# the frame the flight lands. Command layer untouched: the memory write is not the defect.
			d["hide"] = [d["to_pos"]]
			d["standing_hide"] = d["to_pos"]
		"move":
			d["from_pos"] = packed_position(e["from"], duel)
			d["to_pos"] = packed_position(e["to"], duel)
			var src_p: int = e["from"] & 1
			d["p"] = src_p
			d["from_angle"] = (PI if src_p == 1 else 0) + (PI / 2 if (e["from"] & 0x4000) else 0)
			d["to_angle"] = (PI if (e["to"] & 1) else 0) + (PI / 2 if (e["to"] & 0x4000) else 0)
			var src_loc: int = (e["from"] >> 1) & 15
			d["hidden"] = hidden_hand and src_p == 1 and src_loc not in [14, 15]
			if src_loc < 11:
				var src_z: int = src_loc + ((e["from"] >> 5) & 511) if src_loc in [0, 5] else src_loc
				if src_z < 11 and (duel.m.u8(DuelMem.zone(src_p, src_z) + 6) & 2): d["hidden"] = false
			if e.has("source_flags"): d["hidden"] = (int(e["source_flags"]) & 2) == 0
			d["src"] = _word_loc(int(e["from"]))
			d["dst"] = _word_loc(int(e["to"]))
			d["dst_face"] = (int(e["to"]) & 0x8000) != 0
			d["dst_defense"] = int(d["dst"][1]) < 5 and (int(e["to"]) & 0x4000) != 0
		"hand_to_monster", "hand_to_spell":
			d["mode"] = "move"
			var count = duel.m.u8(DuelMem.pl(p) + 2)
			var i: int = (e["b"] & 0xff) >> 4
			d["from_pos"] = hand(p, i, count)
			d["to_pos"] = d["center"]
			d["hidden"] = true
			d["from_size"] = DuelGeometry.HAND_SIZE
			d["to_size"] = SIZE
			# 410030 gira la carta durante el mismo vuelo: en 0xc4 el bit 9 de b es la posicion
			# de defensa (va a FUN_005422b0 como bit 0 de las banderas de la zona).
			d["from_angle"] = PI if p == 1 else 0.0
			d["to_angle"] = (PI if p == 1 else 0.0) + (PI / 2 if kind == "hand_to_monster" and (e["b"] & 0x200) else 0.0)
			# 405750 / 405950 paso 1: el objeto de la mano va a la zona con la cara de destino
			# (bit 8 de b); la zona se escribe en el paso 4, despues del vuelo.
			d["src"] = [p, DuelMem.LOC_HAND, i]
			d["dst"] = [p, int(e.get("zone", 0)), 0]
			d["dst_face"] = (e["b"] & 0x100) != 0
			d["dst_defense"] = kind == "hand_to_monster" and (e["b"] & 0x200) != 0
			if (e["b"] & 0x100) == 0 and not e.get("from_mailbox", false):
				pending.append(d.duplicate(true))
				d["mode"] = "set"
				d["frames"] = 22 # 438c20: +12 hasta contador >0x100.
				# Banderas de la zona que pondra el comando: bit 9 de b = defensa (solo
				# monstruos), bit 8 = boca arriba (FUN_005422b0 / FUN_005423a0).
				var defense = 1 if kind == "hand_to_monster" and (e["b"] & 0x200) else 0
				d["flags"] = defense | (((e["b"] >> 8) & 1) << 1)
				d["monster"] = kind == "hand_to_monster"
				d.erase("hide")
		"hand_set":
			# 405750/405950 paso 2: el destello se crea tras la confirmación del vuelo.
			d["mode"] = "set"
			d["frames"] = 22
		"zone_to_grave", "field_to_hand", "field_to_deck", "field_to_banish", "card_to_banish", "zone_to", "zone_lift":
			d["mode"] = "move"
			d["from_pos"] = d["center"]
			var owner = (duel.m.u16(DuelMem.MOVING_CARD) >> 12) & 1
			d["to_pos"] = DuelGeometry.GRAVE[owner]
			if kind == "field_to_hand": d["to_pos"] = hand(owner, duel.m.u8(DuelMem.pl(owner) + 2), duel.m.u8(DuelMem.pl(owner) + 2) + 1)
			if kind == "field_to_deck": d["to_pos"] = DuelGeometry.DECK[owner]
			if kind.contains("banish"): d["to_pos"] = DuelGeometry.location(p, 15)
			if kind == "zone_to" and e.get("b", 0) != 0: d["to_pos"] = DuelGeometry.location(p, 15)
			if kind == "zone_lift":
				var target_p: int = e["b"] & 1
				var target_z: int = e["b"] >> 8
				if target_z < 11: d["to_pos"] = zone(target_p, target_z)
				elif target_z == 13: d["to_pos"] = DuelGeometry.DECK[target_p]
				elif target_z == 14: d["to_pos"] = DuelGeometry.GRAVE[target_p]
				else: d["to_pos"] = DuelGeometry.location(target_p, target_z)
			d["hidden"] = hidden_hand and p == 1 and (duel.m.u8(DuelMem.MOVING_CARD + 6) & 2) == 0
			d["src"] = [p, int(e.get("zone", 0)), 0]
			var dst_p: int = owner
			var dst_loc := DuelMem.LOC_GRAVE
			if kind == "field_to_hand":
				dst_p = owner
				dst_loc = DuelMem.LOC_HAND
			elif kind == "field_to_deck":
				dst_p = owner
				dst_loc = DuelMem.LOC_DECK
			elif kind.contains("banish") or (kind == "zone_to" and e.get("b", 0) != 0):
				dst_p = p
				dst_loc = DuelMem.LOC_BANISH
			elif kind == "zone_lift":
				dst_p = e["b"] & 1
				dst_loc = (e["b"] >> 8) & 255
			d["dst"] = [dst_p, dst_loc, -1 if dst_loc == DuelMem.LOC_HAND else 0]
			if kind == "zone_to_grave": d["standing_arrival"] = {"p": dst_p, "loc": dst_loc}
			if kind == "card_to_banish":
				d["from_pos"] = DuelGeometry.location(p, 0, int(e.get("c", 0)))
				d["src"] = [p, 0, int(e.get("c", 0))]
			if game in ["kaiba", "joey"] and (kind.contains("banish") or (kind == "zone_to" and e.get("b", 0) != 0)):
				d["mode"] = "exclusion"
				d["center"] = d["from_pos"]
				d["sound_file"] = "ignore"
				if kind == "field_to_banish": d["hidden"] = (int(e.get("flags", 0)) & 2) == 0
		"zone_swap":
			d["from_pos"] = zone(e["a"] & 1, e["a"] >> 8)
			d["to_pos"] = zone(e["b"] & 1, e["b"] >> 8)
			d["cards"] = []
			for packed in [e["a"], e["b"]]:
				var at := DuelMem.zone(packed & 1, packed >> 8)
				d["cards"].append({"id": duel.cards.id_of(duel.m.u16(at) & 0xfff), "flags": duel.m.u8(at + 6), "p": packed & 1})
			d["hide"] = [d["from_pos"], d["to_pos"]]
		"cmd84":
			d["mode"] = "move"
			# 0x406c40 -> 0x43ef70(c, b, a) y 0x43a970: una imagen aparte de la carta de equipo
			# (c) va de la zona de a (la carta de equipo) a la de b (el monstruo equipado); las
			# cartas del campo siguen dibujadas.
			d["from_pos"] = packed_position(((e["a"] >> 8) & 15) * 2 | (e["a"] & 1), duel)
			d["to_pos"] = packed_position(((e["b"] >> 8) & 15) * 2 | (e["b"] & 1), duel)
			d["hide"] = []
			d["frames"] = 24 # 43a970: contador+8 hasta0xc0.
		"zone_counter":
			var flags = duel.m.u16(DuelMem.zone(p, e["zone"]) + 6)
			d["value"] = (flags >> 2) & 15 if e.get("counter_type", 3) == 3 else (flags >> 6) & 7
			# El comando espera (0x4138b0) a que el objeto de la carta acabe su estado 3/4:
			# +0x1c de 0x200 a 0 de 0x10 en 0x10 (32 fotogramas). Lo dibuja DuelCardStats.
			d["frames"] = 32
		"flip", "change_position":
			var at = DuelMem.zone(p, e["zone"])
			d["card"] = duel.cards.id_of(duel.m.u16(at) & 0xfff)
			d["flags"] = duel.m.u8(at + 6)
			d["hide"] = [d["center"]]
			d["frames"] = 8
			if game == "yugi" and not d.has("native_target_flags"):
				var requested: int = int(e.get("flags", d["flags"])) & 3
				d["native_target_flags"] = (requested ^ 2) if kind == "flip" else ((requested ^ 1) | (2 if int(e.get("b", 0)) != 0 else 0))
		"shuffle":
			# 438dd0: +8 hasta 0x144 (41 ticks); 43a5c0: (contador/8)%5.
			d["frames"] = 41
			d["center"] = Vector2(525, 300)
		"hand_shuffle":
			d["frames"] = 33
			d["center"] = hand(p, 0, 1)
		"set", "summon", "special":
			# Constructores P nativos; BasicEffects conserva sus formulas y duraciones.
			pass
		"monster_appear", "special_summon", "token":
			d["mode"] = "summon" if kind != "special_summon" else "special"
			d["frames"] = 33 # 438c40: +8, vivo mientras contador <0x101.
		"destroy_effect":
			if e.get("native_pile_destroy", false):
				d["center"] = packed_position((int(e.loc) << 1) | (int(e.slot) << 5) | p, duel)
				if int(e.loc) == 11: d["hand_slot"] = int(e.slot)
			d["frames"] = 26 # 439930: explosión hasta contador 0xd0, +8.
		"card_effect":
			# THE FLASH ASKS WHAT THE CARD IS AND WHERE IT IS (2026-12-18, «دا بتفعل كروت مش موجوده في الملعب ولا
			# الدك اصلا»). Two producers reach this branch and neither validated anything: op 0x72 step 2
			# (duel/core/duel_port_a.gd:740) posts the id the engine's index register holds, and the Joey adapter's
			# event 450260 (scenes/duel/joey_presentation_adapter.gd:805) posts one with native_activation set, which
			# the normalizer turns into exists=true - so the large_activation drop at :1223 can never fire on that
			# path. Measured on 972415ae with tests/duel_harness/card_effect_where_test.gd: a card standing nowhere
			# drew at zone 2's position and at a hand slot through the native shape, and Earthbound Spirit, a Normal
			# Monster on the field, drew the burst through both shapes.
			#
			# Both tests are already this file's on highlight_card, and neither costs a real activation: a card with
			# nothing to activate has no burst, and a card in no zone, no hand and no grave is not on this board. The
			# legitimate cases are arms of the same cell - a located activation draws at its zone, a Spell in the hand
			# draws at the hand, a card in the grave draws at the grave, and a native activation whose card the engine
			# already retired draws because the grave scan finds it.
			var card_id: int = int(e.get("card", 0))
			if not activation_applies(duel, card_id): return
			# THE ZONE THE COMMAND NAMES IS THE CARD'S PLACE. 0x78 takes the index off the zone before the flash is
			# presented, and :694-703 clears the zone with it, so when this runs the card is in no zone, no visible
			# hand and no grave - card_is_present answers false and the activation is dropped one frame after the
			# card was on screen. A card_effect that names a FIELD location carries where the engine had the card,
			# which is the same evidence a zone scan would give. Measured 2026-12-19 on
			# tests/duel_set_activation_cell.tscn ARM detach_first: before, no card_effect on any frame and the
			# card's face never drawn; after, the flash draws at the zone it names.
			var named_loc: int = int(e.get("loc", 11))
			var named_z: int = named_loc + int(e.get("c", 0)) if named_loc in [0, 5] else named_loc
			var named_zone_empty: bool = named_loc < 11 and named_z >= 0 and named_z < 11 \
					and (duel.m.u16(DuelMem.zone(p, named_z)) & 0xfff) == 0
			if not card_is_present(duel, card_id) and not (named_zone_empty and not card_in_a_hand(duel, card_id)): return
			d["frames"] = 33
			var index = duel.cards.index_of(card_id)
			d["monster"] = duel.cards.type_of(index) < 21
			d["center"] = Vector2(525, 300)
		"zone_move":
			d["mode"] = "move"
			var a: int = e.get("from", (int(e.get("zone", 0)) << 8) | p)
			var owner = (duel.m.u16(DuelMem.MOVING_CARD) >> 12) & 1
			var b: int = e.get("to", (14 << 8) | owner)
			d["from_pos"] = zone(a & 1, (a >> 8) & 255)
			d["to_pos"] = DuelGeometry.location(b & 1, (b >> 8) & 255)
			d["hidden"] = (int(e.get("source_flags", duel.m.u8(DuelMem.zone(a & 1, (a >> 8) & 255) + 6))) & 2) == 0
			d["src"] = [a & 1, (a >> 8) & 255, 0]
			d["dst"] = [b & 1, (b >> 8) & 255, -1 if ((b >> 8) & 255) == DuelMem.LOC_HAND else 0]
		"lp_total":
			d["frames"] = int(e.get("count_delay", 32)) + lp_ticks(absi(e["to"] - e["from"]))
			d["center"] = Vector2(110, 36 if p == 1 else 540)
		"cmd7a":
			d["mode"] = "explosion"
		"cmd34":
			d["p"] = _attack_player if _attack_player >= 0 else p
			d["mode"] = "attack"
			d["args"] = [e["a"], 5, 2 - p]
		"cmd11":
			d["mode"] = "field_change"
			d["game"] = game
			# 0x4359a0: solo si cambia el valor suena scene_change.wav (0x10000012).
			if int(e.get("a", -1)) != _field_value:
				d["sound_file"] = "scene_change"
			_field_value = int(e.get("a", -1))
		"highlight_card":
			# 0x407190: activaciones simultaneas sobre cada copia boca arriba.
			# A NORMAL MONSTER HAS NOTHING TO ACTIVATE (2026-12-18, «وحوش عاديه بتظهر اكنها بتتفعل»): the
			# engine raises 0x1e for whatever it wants highlighted and this consumer drew the activation over
			# every face-up copy with no test of what the card can do, so Earthbound Spirit looked as if its
			# effect was activating. The role is read from the card row, never from a flag on the command:
			# the command is serialized into the replay records and sent to the peer.
			if not activation_applies(duel, int(e.get("card", 0))): return
			var index = duel.cards.index_of(int(e.get("card", 0)))
			var subs: Array = []
			for q in 2:
				if not e.get("both", 0) and q != p: continue
				for z in 11:
					var at := DuelMem.zone(q, z)
					if (duel.m.u16(at) & 0xfff) != index or (duel.m.u8(at + 6) & 2) == 0 or (duel.m.u8(at + 0x90) & 1) != 0:
						continue
					var loc := 0 if z < 5 else (5 if z < 10 else 10)
					subs.append(BasicEffects.normalize({"kind": "card_effect", "mode": "card_effect", "p": q, "card": int(e.get("card", 0)), "loc": loc, "c": z - loc if loc < 10 else 0, "center": zone(q, z)}, duel))
			if subs.is_empty(): return
			d["mode"] = "multi"
			d["events"] = subs
			d["frames"] = 0
			for sub: Dictionary in subs:
				d["frames"] = maxi(d["frames"], int(sub.get("frames", 17)))
		"voice", "sound":
			# Voz de la tabla de sonidos 0x5ad3d0 (id 0x1000001e + n = Yugi_(n + 1).wav): "voice"
			# 0x10000044/45 (Yugi_39/40) del comando 0x7f (0x4062b0) cuando la CPU cambia de
			# posicion y "sound" 0x10000047 (Yugi_42) de 0x402d30. Kaiba (tabla 0x5b03d8, Ka01 en
			# 0x21) pide en esos mismos sitios la misma voz: 0x10000047/48 = Ka39/40 (0x406570) y
			# 0x1000004a = Ka42 (0x403060).
			var file := str(e.get("native_sound_file", voice_file(int(e.get("id", 0)))))
			if Audio.voice_disabled("%s/voice/internal/%s.wav" % [game, file]): return
			if kind == "sound" and e.has("native_sound_file"):
				if file != "": Audio.play_sfx("%s/voice/internal/%s.wav" % [game, file])
				return # 5c03d0 no crea un objeto que bloquee el motor.
			if file == "": return
			d["mode"] = "voice"
			d["sound_file"] = file
			d["wait_voice"] = kind == "voice"
			# "voice" es el objeto 0x401bc0 (0x4022f0 al colocar, 0x4062b0 al cambiar de
			# posicion): el duelo espera a que acabe la voz. "sound" (0x402d30, fin de turno
			# 0x402710) llama directo a 0x583e10 y no espera.
			d["frames"] = PortraitEffects.voice_frames(game, file) if kind == "voice" else 1
		"bgm", "music_by_lp":
			# El motor emite IDs de Yugi; cada ejecutable elige su propia tabla y modo.
			var mode := Game.duel_mode if duel.game_mode == 0 else duel.game_mode
			if e.has("native_music_mode"): mode = int(e["native_music_mode"])
			if duel.tutorial_interactive: mode = 6
			d["mode"] = "music"
			d["music"] = preload("res://scenes/duel/duel_music.gd").path(game, mode, [duel.m.u16(DuelMem.pl(0)), duel.m.u16(DuelMem.pl(1))])
			# Con un retrato que pone su musica (music_once: m_sum, m_summon...) activo o pendiente, la
			# pista del duelo vuelve al terminar el retrato (Joey: 33 ticks despues de m_sum en el
			# cotejo por valores de la tanda variada, 30-10-2026).
			var once_waiting: bool = active.get("music_once", "") != "" or pending.any(func(x): return x.get("music_once", "") != "")
			if kind == "music_by_lp" and (game in ["yugi", "kaiba"] or e.has("native_music_mode")) and not once_waiting:
				# Yugi 4376e0 / Kaiba 437c90 cambian la pista dentro del paso 4.
				if _restore_music == "": Audio.play_music(d["music"])
				played["music"] = played.get("music", 0) + 1
				return
			d["frames"] = 1
		"chain_disable":
			# 0x43d9b0 / 0x438db0 / 0x43a4f0: 24 fotogramas; cha_mukou((t / 2) % 6 + 1) sobre la
			# carta, girada 90 grados si esta en defensa.
			d["frames"] = 24
		"destiny_board":
			d["center"] = Vector2(400, 300)
			if game == "kaiba":
				# 406b80 crea un objeto 43e760(...,1) por cada carta encontrada.
				# Cada constructor pide uija_all inmediatamente, sin escalonar el audio.
				d["sounds"] = []
				for card in e.get("cards", []):
					d["sounds"].append([0, "kaiba/voice/internal/uija_all.wav"])
		"cmd":
			var args: Array = e["args"]
			match e["op"]:
				0x08:
					if game in ["yugi", "kaiba"]:
						# 4027e0 (Kaiba igual: sin el parpadeo llegaba 16 ticks antes en su cotejo): el objeto de la carta (413170(a, b & 0xff, b >> 8)) pasa al
						# estado 1 con contador 0x100 (-0x10 por tick, 410030) y el comando espera
						# a que vuelva al reposo (411300); 410ca0 la resalta con el bit 5.
						var bp: int = int(args[0]) & 1
						var bloc: int = int(args[1]) & 0xff
						var bz: int = bloc + (int(args[1]) >> 8) if bloc in [0, 5] else bloc
						if bz > 10 or table.field[bp][bz].is_empty(): return
						d["mode"] = "card_blink"
						d["p"] = bp
						d["zone"] = bz
						d["frames"] = 16
						d["center"] = zone(bp, bz)
					else:
						# Joey404460: bit16 del argumento compuesto b|c<<16 marca zona vacia.
						if (int(args[2]) & 1) == 0: return
						var slot := (int(args[1]) & 255) + (int(args[1]) >> 8)
						if slot >= 10: return
						d["mode"] = "zone_marker_joey"
						d["center"] = zone(int(args[0]) & 1, slot)
						d["frames"] = 15 # contador1..14; al15 libera el comando.
				0xe5:
					if game != "kaiba": return
					# 406ab0 -> 43e760(...,0): fijo sobre magia/trampa, sin viaje ni oscilacion.
					d["mode"] = "destiny_letter"
					d["letter"] = int(args[0]) % 5
					d["source_pos"] = zone(p, 5 + int(args[1]) % 5)
					d["sound_file"] = "uija"
					d["frames"] = 98
				0x33:
					# Yugi/Kaiba (40ccf0/40cf20): el estado 3 cuenta mientras el jugador apunta; sin pasar ese
					# contador el ataque llegaba 8 ticks tarde en sus cotejos de duelo completo (29/30-10-2026).
					if e.get("native_battle", false) or game in ["yugi", "kaiba"]:
						d["native_attack_counter"] = clampi(int(_battle["counter"]), 0, 128)
					# Joey nativo: el atacante es el jugador del propio evento, no el ultimo de fase 3.
					d["p"] = p if e.get("native_battle", false) else (_attack_player if _attack_player >= 0 else p)
					d["mode"] = "attack"
					d["from_pos"] = zone(p, args[0])
					var target_player := int(args[2]) - 1 if args[2] > 0 else 1 - p
					d["to_pos"] = zone(target_player & 1, args[1]) if args[1] < 5 else Vector2(525, 90 if p == 0 else 510)
					d["frames"] = 32 # 40cc40 inicia estado4;40ccf0 suma0x10 hasta>0x1ff.
				0x31:
					d["mode"] = "battle_result"
				0xea:
					# Yugi 402f70 / Kaiba 4032a0 / Joey 408670 limpian el daño retenido de ambos paneles.
					_lp_number.clear()
					_clear_pending_battle_damage(-1)
					return
				0x14:
					d["mode"] = "banner"
					d["asset"] = "duel_start_?"
					d["frames"] = 64
				0x04:
					d["mode"] = "banner"
					d["asset"] = ["duel_win_?", "duel_lose_?", "duel_draw_?"][clampi(args[0], 0, 2)]
					d["frames"] = 64
				0x0a:
					# Yugi4156f0 / Kaiba415690 guardan los cuatro bits de ubicación y omiten
					# números de eslabón que ya tienen objeto. El comando termina en el acto.
					if _chain.has(args[1]): return
					d["mode"] = "chain"
					d["number"] = args[1]
					d["location"] = int(args[0]) & 0xf
					d["counter"] = 0
					d["released"] = false
					_chain[args[1]] = d
					Audio.play_sfx("%s/voice/internal/chain.wav" % game)
					_render_frame()
					return
				0x5a:
					# 402cd0 -> 464ca0: suelta la marca de material de fusion de esa ubicacion
					# (464c30: jugador y codigo + posicion) y espera mientras alguna marca
					# soltada siga viva (464bf0 -> 464b90).
					for key in _sacrifice:
						var m: Dictionary = _sacrifice[key]
						if m.get("kind", "") != "fusion" or int(m["p"]) != p: continue
						var slot := _fusion_mark_slot(m)
						var offset = DuelMem.LOC_HAND if m["hand"] else 0
						if slot >= 0 and slot + offset == int(args[0]) + int(args[1]):
							m["release"] = true
					d = {"mode": "marker_wait", "kind": "cmd", "p": p, "frames": 0x7fffffff}
				0x0b:
					var number: int = args[1]
					# 4151f0: número!=0 selecciona el eslabón; número0 busca jugador/zona.
					if number == 0:
						for n in _chain:
							if _chain[n]["p"] == p and _chain[n]["location"] == args[0]:
								number = n
								break
					if not _chain.has(number): return
					# 4030f0: suelta el eslabon (415120) y espera mientras algun objeto de la
					# cadena entre o salga (4151b0 -> 415130).
					_chain[number]["released"] = true
					d = {"mode": "chain_wait", "kind": "cmd", "p": p, "frames": 0x7fffffff}
				0xe0, 0xe1, 0xe2, 0xe3, 0xe4:
					d["mode"] = "coin" if e["op"] < 0xe2 else "dice"
					d["result"] = args[0]
					d["frames"] = 90
				0xe8:
					return
				0x6f:
					d["mode"] = "summon"
					d["card"] = args[0]
					d["center"] = packed_position((int(args[1]) << 1) | p, duel)
					d["frames"] = 33
				0x73:
					d["mode"] = "card_effect"
					d["card"] = args[0]
					d["monster"] = duel.cards.type_of(duel.cards.index_of(args[0])) < 21
					d["frames"] = 33 # 43e910: -128;438cc0:+16 hasta0x181.
				0x05:
					d["mode"] = "exodia"
					d["frames"] = 180
					if game in ["yugi", "kaiba", "joey"]:
						# 0x43bff0 pide exodia_a..e al empezar cada fase del contador (c = fotograma
						# * 4): 0, 0x13c, 0x1fc, 0x23c y 0x344 (exodia_a ya es el sonido del modo).
						# Kaiba 43c710: mismos umbrales 13c/1fc/23c/344 y paso4.
						d["sounds"] = [[79, "%s/voice/internal/exodia_b.wav" % game], [127, "%s/voice/internal/exodia_c.wav" % game],
								[143, "%s/voice/internal/exodia_d.wav" % game], [209, "%s/voice/internal/exodia_e.wav" % game]]
						# Jo454010: cada pieza tiene su propio sonido (ids13..17).
						if game == "joey":
							for piece in 5: d["sounds"].append([piece * 16, "joey/voice/internal/exodia_a%d.wav" % (piece + 1)])
						if game == "yugi": pending.append(_exodia_hand(p, duel))
				_:
					return
			if d["mode"] not in ["summon", "special", "chain", "zone_marker_joey"]: d["center"] = Vector2(525, 300)
		_:
			return
	if d["mode"] == "move":
		if d.has("source_word"):
			d["src"] = _word_loc(int(d["source_word"]))
			var word := int(d["destination_word"])
			var destination := _word_loc(word)
			if destination[1] != d["dst"][1] or destination[0] != d["dst"][0]:
				d["to_pos"] = packed_position(word, duel)
			d["dst"] = destination
			d["dst_face"] = (word & 0x8000) != 0
			d["dst_defense"] = int(destination[1]) < 5 and (word & 0x4000) != 0
		# Algunos comandos de combate repiten la salida después de vaciar la zona: sin objeto en
		# el origen (se comprueba al empezar) el índice vacío 0xffff no es una carta que vuele.
		if int(d.get("card", 0)) == 0xffff and not d.has("src"): return
		var source: Vector2 = d["from_pos"]
		var target: Vector2 = d["to_pos"]
		for owner in 2:
			if target == DuelGeometry.GRAVE[owner]: d["to_angle"] = PI if owner == 1 else 0.0
		d["from_size"] = DuelGeometry.HAND_SIZE if source.y > 525 or source.y < 75 else SIZE
		d["to_size"] = DuelGeometry.HAND_SIZE if target.y > 525 or target.y < 75 else SIZE
		if d.get("instant", false):
			# Buzon tipo 9 (407880 -> 407cb0 -> 414810): el objeto cambia de lista al instante;
			# un fotograma ya en el destino, sin vuelo ni sonido.
			d["from_pos"] = target
			d["from_size"] = d["to_size"]
			if d.has("to_angle"): d["from_angle"] = d["to_angle"]
			d["frames"] = 1
	if d["mode"] == "field_change": d = FieldEffects.normalize(d, duel)
	d["game"] = game # Las geometrías propias de cada juego se resuelven al normalizar.
	d = BasicEffects.normalize(d, duel)
	# Joey44f630 agrega su efecto sin ocultar el objeto418ef0 ya colocado.
	if d.get("native_base_visible", false) or (d["mode"] == "summon" and d.get("kind", "") == "cmd"): d["hide"] = []
	if d["mode"] == "card_effect" and int(d.get("loc", -1)) < 11:
		var loc: int = d.get("loc", 0)
		var z: int = loc + int(d.get("c", 0)) if loc in [0, 5] else loc
		# Carta cuyo indice ya retiro el nucleo (Man-Eater Bug antes de 7a): el efecto sigue
		# sobre su objeto, que conserva cara y posicion.
		var obj: Dictionary = table.field[p][mini(z, 10)]
		if _field_detached.has("%d:%d" % [p, z]) and not obj.is_empty() and int(obj["card"]) == int(d["card"]):
			var flags := int(obj["defense"]) | (int(obj["face"]) << 1)
			d["flags"] = flags
			d["center"] = zone(p, z)
			d["large_activation"] = false
			d["card_size"] = SIZE
			d["effect_size"] = Vector2(SIZE.y, SIZE.x) if flags & 1 else SIZE
			d["hide"] = [d["center"]]
			d["frames"] = 17
	if d["mode"] == "card_effect" and int(d.get("loc", -1)) == 11 and not d.get("large_activation", true):
		var count = duel.m.u8(DuelMem.pl(p) + 2)
		d["center"] = hand(p, int(d["hand_slot"]), count)
		d["hide"] = [d["center"]]
	# EL DESTELLO DE UNA CARTA QUE NO ESTA DONDE EL COMANDO DICE (2026-12-22, su informe de las 20:32:
	# "بيعرض في الملعب كروت بتتفعل وهي وحوش عاديه مش موجوده في الدك اصلا"). Un card_effect trae el id que
	# nombra el comando, no el objeto que hay en la zona, y hasta hoy se dibujaba igual: en el centro si la
	# zona tenia otra carta, encima de la zona si estaba vacia. Medido en
	# tests/duel_harness/card_effect_where_test en main: 11 de 32 comprobaciones en rojo (armas A, C7, D).
	#   - la carta del rival nombrada en una zona propia se dibujaba encima del campo (D2b, centro 525,248);
	#   - una fila que no esta en ninguna parte del duelo -lo que deja un indice rancio resuelto contra la
	#     tabla del paquete- salia como panel grande en el centro (A1/A3) o encima de una zona vacia (A2).
	# La regla: si la carta NO esta en el sitio que el comando nombra, el destello solo se dibuja cuando es
	# una carta de ESE asiento y se puede ver. Y una mano que el que mira no ve no destella nunca.
	if d["mode"] == "card_effect":
		var act_card := int(d.get("card", -1))
		if int(d.get("loc", -1)) == 11 and not hand_face_up(p):
			return
		# native_activation (joey) fuerza exists=true en el normalizador, asi que su posicion no esta
		# comprobada y pasa por la misma regla.
		if not bool(d.get("at_location", true)) or bool(d.get("native_activation", false)):
			# La excepcion del 2026-12-19: 0x78 saca el indice y el objeto se queda sin destino. La zona
			# quedo vacia y la carta no esta en ninguna parte, pero el comando nombra la zona de la que
			# activo y el detach lo dejo apuntado: ese destello si se dibuja (es el que arreglo esa fecha).
			var act_z: int = int(d.get("loc", -1))
			if act_z in [0, 5]: act_z += int(d.get("c", 0))
			var detached_here: bool = act_z >= 0 and act_z < 11 \
				and int(_field_detached.get("%d:%d" % [p, act_z], -1)) == act_card
			if not detached_here and (_activation_side(p, act_card) != 1 or _only_in_hidden_hand(act_card)):
				return
	if int(d.get("frames", 0)) <= 0: return
	d["game"] = game
	d = SpecialEffects.normalize(d, duel)
	if d["mode"] == "destroy_effect":
		d["native_lifetime"] = 16
		d["frames"] = 4 # 43eb60 libera al64; break438d00 dura256.
	elif d["mode"] == "explosion" and d.get("kind", "") == "cmd7a":
		# 4054b0 no espera a la explosion: su paso 2 cuenta 0x700 en pasos de 0x80 (lo hace el
		# motor) y el paso 3 manda la carta a su destino (buzon tipo 9, sin vuelo) mientras
		# 439930 sigue dibujandola hasta 0xd0.
		d["native_lifetime"] = d["frames"]
		d["frames"] = 1
	if game in ["yugi", "kaiba"] and kind == "draw" and not d.get("from_mailbox", false):
		# 548e80 escribe407830; el siguiente tick407f00 despacha407a60.
		# El vuelo410030 mantiene sus ocho ticks; el buzon añade uno antes de crearlo.
		pending.append({"mode": "wait", "frames": 1, "center": Vector2.ZERO})
	if d.has("standing_hide"): _standing_hides.append(d["standing_hide"])
	if d.has("standing_arrival"): _pending_arrivals.append(d["standing_arrival"])
	pending.append(d)
	if active.is_empty(): _begin()

## Pasos 0-4 de 0x406a30 (comando 0x05, Exodia) antes del efecto 0x43eda0:
## - paso 0: con la CPU suena Yugi_65 (0x1000005e);
## - paso 2: cada 16 fotogramas (subcontador += 0x80, pieza = bits 11-13) busca en la mano la
##   pieza de la tabla 0x59a5cc y crea 0x438df0: la carta sube (CPU: baja) c/4 px y se apaga
##   con alfa 255 - c (update 0x438e90: c += 8, vive mientras c < 0x100; dibujo 0x438eb0);
## - pasos 3-4: esperan a esos objetos y a la voz (objeto 0x401bc0 sin sonido propio).
func _exodia_hand(p: int, duel: Duel) -> Dictionary:
	const PIECES := [0x14, 0x12, 0x10, 0x11, 0x13]
	var q := DuelMem.pl(p) - DuelMem.pl(0)
	var count = duel.m.u8(DuelMem.pl(p) + 2)
	var ghosts: Array = []
	for k in PIECES.size():
		var wanted = duel.cards.index_of(PIECES[k])
		for i in count:
			if (duel.m.u16(0xa11fb8 + q + i * 4) & 0xfff) == wanted:
				ghosts.append({"start": 16 * k, "slot": i, "card": PIECES[k]})
				break
	var frames := 64 + 33
	var d := {"kind": "cmd", "mode": "exodia_hand", "p": p, "ghosts": ghosts, "count": count,
			"center": Vector2(525, 300)}
	if p == 1:
		d["sound_file"] = "yugi_65"
		frames = maxi(frames, PortraitEffects.voice_frames(game, "yugi_65"))
	d["frames"] = frames
	return d


func _render_exodia_hand(frame: int) -> void:
	var p: int = active["p"]
	for g: Dictionary in active["ghosts"]:
		var t = frame - int(g["start"])
		if t < 0 or t >= 31:
			continue
		var c: int = (t + 1) * 8
		var pos = hand(p, int(g["slot"]), int(active["count"])) + Vector2(0, c / 4 if p == 1 else -c / 4)
		var sprite = _card(int(g["card"]), pos, p == 0, DuelGeometry.HAND_SIZE)
		if sprite != null:
			sprite.modulate.a = (255 - c) / 255.0


static func lp_ticks(amount: int) -> int:
	return amount / 100 + (amount % 100) / 10 + amount % 10

## Posiciones de la mesa que un efecto dibuja por su cuenta (temblor, volteo, activacion...).
## Los movimientos no ocultan nada: el objeto ya no esta en su origen (ver `table`).
## How many cards are in flight into this pile right now: the pile's own draw subtracts them (replay_viewer.gd).
func pile_arrivals(p: int, loc: int) -> int:
	var n := 0
	for a: Dictionary in _pending_arrivals:
		if int(a.get("p", -1)) == p and int(a.get("loc", -1)) == loc: n += 1
	return n

func hides(pos: Vector2) -> bool:
	for at in _standing_hides:
		if pos.distance_to(at) < 1: return true
	for overlay: Dictionary in overlays:
		# Un efecto de destruccion oculta la zona de la carta que se fue. Si en esa zona hay OTRA carta puesta
		# (una invocacion en la misma zona mientras la explosion sigue viva), la zona esta ocupada y tiene que
		# dibujarse: el efecto pertenece a la carta que se fue, no a la que llega. Medido 2026-12-15 en
		# tests/drawn_faces/summon_identity3 ARM B: el destroy_effect vive 16-22 fotogramas, ocultaba la zona y
		# la carta nueva no se dibujaba en ninguno de ellos (blank=22 -> 0 con esta linea). La animacion de la
		# destruccion no cambia: cuando la carta se va, la zona queda vacia y el hide sigue haciendo su trabajo.
		if str(overlay["event"].get("mode", "")) == "destroy_effect" and _occupied(pos):
			continue
		if _event_hides(overlay["event"], pos): return true
	if active.get("mode", "") == "battle_result":
		var shake_frame = frame - (32 if active.get("reflection", false) else 0)
		if shake_frame >= 0 and shake_frame < 16:
			for card in active.get("shake_cards", []):
				if pos.distance_to(card["pos"]) < 1: return true
	if active.get("mode", "") == "hand_shuffle" and pos.x >= 230:
		if (active.get("p", 0) == 0 and pos.y >= 527) or (active.get("p", 0) == 1 and pos.y <= 73): return true
	return _event_hides(active, pos)

## Una carta en reposo ocupa esta posicion de la mesa. Los efectos de destruccion ocultan la zona que su carta
## dejo; con otra carta dentro, ocultar es dibujar de menos (medido: summon_identity3 ARM B).
func _occupied(pos: Vector2) -> bool:
	for p in 2:
		for z in 11:
			if pos.distance_to(zone(p, z)) >= 1.0: continue
			var obj: Dictionary = table.field[p][z]
			return not obj.is_empty() and int(obj.get("card", -1)) >= 0 and not obj.has("moving")
	return false


func _event_hides(event: Dictionary, pos: Vector2) -> bool:
	if event.has("hand_slot"):
		var p: int = event.get("p", 0)
		if pos.distance_to(hand(p, int(event["hand_slot"]), table.hand[p].size())) < 1: return true
	if event.get("mode", "") == "multi":
		for sub: Dictionary in event.get("events", []):
			if _event_hides(sub, pos): return true
	for at in event.get("hide", []):
		if pos.distance_to(at) < 1: return true
	return false

## Transiciones del objeto de batalla segun los eventos (se aplican al encolar).
func _battle_event(kind: String, e: Dictionary, p: int) -> void:
	match kind:
		"battle_stop":
			_battle["state"] = 0
			_battle["zone"] = -1
			_clear_unconsumed_lp_numbers()
		"phase":
			if int(e.get("phase", -1)) == 3:
				_battle = {"state": 1, "counter": 0, "p": p, "zone": -1}
			elif _battle["state"] != 0 and _phase_was_battle:
				_battle["state"] = 0
			_phase_was_battle = int(e.get("phase", -1)) == 3
			_clear_unconsumed_lp_numbers()
		"battle_cursor":
			if int(_battle["zone"]) < 0:
				_battle["counter"] = 0
			_battle["state"] = 2
			_battle["zone"] = int(e.get("zone", 0))
		"battle_aim":
			_battle["state"] = 3
		"cmd34":
			# 0x402b30: ataque directo, 0x40cc00(atacante) y 0x40cc40(rival, -1) -> estado 4.
			_battle["state"] = 4
			_battle["zone"] = int(e.get("a", 0))
		"cmd":
			match int(e.get("op", 0)):
				0x33, 0x34:
					_battle["state"] = 4
					_battle["zone"] = int(e["args"][0])
				0x56:
					_battle["state"] = 1
					_battle["counter"] = 0
					_battle["zone"] = -1
					_clear_unconsumed_lp_numbers()
				0x31:
					_battle["state"] = 6


var _phase_was_battle := false
## Número retenido del objeto de LP por jugador: zona, cantidad e inicio del rebote.
var _lp_number := {}


## Zona del combate que daña a `p` segun un battle_result activo o en cola.
## -1: daño directo (se dibuja en la posicion del jugador); -2: ningun combate
## cubre a este jugador (dano de efecto).
func _battle_damage_zone(p: int) -> int:
	var items: Array = []
	if not active.is_empty(): items.append(active)
	items.append_array(pending)
	for item: Dictionary in items:
		if item.get("mode", "") != "battle_result" or not item.has("damage"): continue
		var damages: Array = item["damage"]
		for side in mini(damages.size(), 2):
			if int(damages[side]) == 0: continue
			var recipient: int = int(item.get("defender", side)) if game != "joey" and side != int(item.get("p", 0)) else side
			if (recipient & 1) != (p & 1): continue
			if int(item.get("target_zone", -1)) == -1: return -1
			var z: int = int(item.get("source_zone", 0)) if side == int(item.get("p", 0)) else int(item.get("target_zone", -1))
			if item.get("native_impact", false) and item.has("result_flags") and (int(item["result_flags"][side]) & 0x18) != 0: z = -1
			return z
	return -2


func _clear_unconsumed_lp_numbers() -> void:
	if _lp_number.is_empty():
		return
	var has_lp_event: bool = active.get("mode", "") in ["battle_result", "lp_total"]
	if not has_lp_event:
		for item: Dictionary in pending:
			if item.get("mode", "") in ["battle_result", "lp_total"] or item.get("kind", "") == "lp_total":
				has_lp_event = true
				break
	if not has_lp_event:
		_lp_number.clear()


func _clear_pending_battle_damage(target_p := -1) -> void:
	for item: Dictionary in pending:
		if item.get("mode", "") != "battle_result" or not item.has("damage"):
			continue
		if target_p < 0:
			item.erase("damage")
			continue
		var damages: Array = item["damage"]
		for side in mini(damages.size(), 2):
			var recipient: int = int(item.get("defender", side)) if game != "joey" and side != int(item.get("p", 0)) else side
			if recipient == (target_p & 1):
				damages[side] = 0


func _prune_lp_numbers() -> void:
	if _lp_number.is_empty():
		return
	var idle: bool = active.is_empty() and pending.is_empty()
	var max_age: int = 72 if idle else 180
	for key: Variant in _lp_number.keys():
		var entry: Dictionary = _lp_number[key]
		if visual_tick - int(entry.get("start", visual_tick)) > max_age:
			_lp_number.erase(key)


## Sombreado de pantalla (DAT_005af884, modo 0; FUN_00464490): lo activan el rotulo de inicio
## (0x43d740, se apaga cuando su contador pasa de 0x13f) y el de fin de duelo (0x43d810, se queda).
## Al activarse copia la pantalla oscurecida a la mitad (0x4e2db0 con 0x80) y funde con +0x10 el
## primer fotograma y +0x20 los siguientes hasta 0x100; al apagarse deshace el fundido igual.
var _shade_on := false
## Cartel de fin que queda fijo tras su animacion (la escena de resultado lo retoma).
var end_banner := ""
var _shade_c := 0
## 486290 dibuja el contador de entrada y despues lo incrementa/decrementa.
var _shade_draw_c := 0
var _start_banner_last_draw := false
## Jo44dd00: los objetos de mascara2 solo avanzan con el fundido completamente opaco.
var _start_banner_shade := false
var _start_shade_material := ShaderMaterial.new()
## Sombreado del tick anterior y del actual: entre ticks se dibuja mezclado (_shown_shade).
var _shade_shown := [0, 0]
var _shade_shown_tick := -1


func _tick_shade() -> void:
	_shade_draw_c = _shade_c
	if _shade_on:
		if _shade_c < 0x100: _shade_c = mini(0x100, _shade_c + (0x10 if _shade_c == 0 else 0x20))
	elif _shade_c > 0:
		_shade_c = maxi(0, _shade_c - (0x10 if _shade_c == 0x100 else 0x20))


func _shade_moving() -> bool:
	return _shade_c != (0x100 if _shade_on else 0)


## FUN_0040ccf0 (estado 3): +0x10 por fotograma hasta 0x80.
func _tick_battle() -> void:
	if _battle["state"] == 3 and _battle["counter"] < 0x80:
		_battle["counter"] += 0x10


## FUN_0040ced0: con el objeto activo, atk_icon con alfa 0xa0 sobre cada monstruo del jugador
## que puede atacar (0x571810), salvo el atacante en los estados 3-5; en el estado 3 el del
## atacante gira hacia el raton en proporcion al contador.
func _render_battle() -> void:
	var st: int = _battle["state"]
	if st == 0 or _duel_ref == null:
		return
	var p: int = _battle["p"]
	for i in 5:
		if (_duel_ref.m.u16(DuelMem.zone(p, i)) & 0xfff) == 0:
			continue
		if st >= 3 and st <= 5 and i == int(_battle["zone"]):
			continue
		if hides(zone(p, i)):
			continue
		if _duel_ref.f571810(p, i, 1) != 0:
			BasicEffects._asset(self, "atk_icon", zone(p, i), 0x10000, 0xa0, p << 8)
	if st == 3 and int(_battle["zone"]) >= 0:
		var at = zone(p, int(_battle["zone"]))
		var dir: Vector2 = pointer - at
		var angle := int(atan2(dir.x, -dir.y) * 256.0 / PI)
		BasicEffects._asset(self, "atk_icon", at, 0x10000, 256, (angle * mini(int(_battle["counter"]), 0x80)) / 0x80)


## FUN_004650d0: centro de la zona y 8 estrellas a radio (rand & 31) + 16 cada 64 unidades.
## POSICION DEL MARCADOR: SE RESUELVE AL DIBUJAR, NO AL CREARLO. `zone` llega como a2 + a3
## (duel_port_b.gd:79/86: localizacion + indice), asi que 0..10 son huecos de CAMPO y 11+ son la MANO
## con indice (zone - LOC_HAND). zone() es la funcion de huecos de campo: con 11 calculaba column 6
## sobre un COLUMNS de cinco entradas y devolvia (0,0), asi que cada marca sobre una carta en la mano
## dibujaba el aro en la esquina de la pantalla -medido en tests/duel_harness/sacrifice_mark_test: la
## marca de campo daba stored==live y la de mano daba (0,0)-. Resolverlo aqui, cada fotograma, hace
## imposible ademas que el aro se quede donde la carta estaba.
func _sacrifice_center(p: int, z: int) -> Vector2:
	if z < DuelMem.LOC_HAND:
		return zone(p, z)          # 0..10: huecos de campo, medido correcto, sin tocar.
	var count: int = table.hand[p].size()
	if count <= 0:
		return hand(p, 0, 1)
	return hand(p, clampi(z - DuelMem.LOC_HAND, 0, count - 1), count)  # 11+: mano, indice = z - 11


func _new_sacrifice(p: int, z: int, duel: Duel) -> Dictionary:
	var offsets: Array[Vector2] = []
	for index in 8:
		var radius: int = (PortraitEffects.visual_rand(duel) & 31) + 16
		offsets.append(Vector2((DuelVisualMath.cos_fx(index * 64) * radius) >> 16,
				(DuelVisualMath.cos_fx(index * 64 - 128) * radius) >> 16))
	var defense = z < 5 and (duel.m.u8(DuelMem.zone(p, z) + 6) & 1) != 0
	return {"counter": 0, "rot": 0, "release": false, "p": p, "zone": z,
			"center": _sacrifice_center(p, z), "defense": defense, "offsets": offsets}


## FUN_00464b00, un fotograma: +8 salvo si no esta suelto y ya paso de 0x7f; vive hasta 0x180;
## en 0x88 suena el efecto 0x1000000c (ikenie).
func _tick_sacrifice() -> void:
	for key in _sacrifice.keys():
		var s: Dictionary = _sacrifice[key]
		var fusion: bool = s.get("kind", "") == "fusion"
		if fusion and not s["release"] and _fusion_mark_slot(s) < 0:
			_sacrifice.erase(key)
			continue
		if s["release"] or s["counter"] <= 0x7f:
			s["counter"] += 8
		if s["counter"] == 0x88 and not fusion:
			Audio.play_sfx("%s/voice/internal/ikenie.wav" % game)
		# 464bb0: la marca de fusion vive mientras su contador < 0x180.
		if s["counter"] >= (0x180 if fusion else 0x181):
			_sacrifice.erase(key)


## 4652d0 guarda el objeto elegido. El hueco de la mano puede cambiar al consumir otro material.
func _fusion_mark_slot(s: Dictionary) -> int:
	var cards: Array = table.hand[s["p"]] if s["hand"] else table.field[s["p"]]
	for slot in cards.size():
		if is_same(cards[slot], s["object"]): return slot
	return -1


## FUN_00464fe0 dibuja sobre el objeto mientras siga en la mano o el campo.
func _render_fusion_mark(s: Dictionary) -> void:
	var p: int = s["p"]
	var slot := _fusion_mark_slot(s)
	if slot < 0: return
	var pos = hand(p, slot, table.hand[p].size()) if s["hand"] else zone(p, slot)
	var c: int = s["counter"]
	var after := c - 0x80
	var scale := 0x10000
	var alpha := 0xa0
	if after < 0:
		var wave := DuelVisualMath.cos_fx(after)
		s["rot"] += (wave << 2) >> 16
		scale = c << 9
		alpha = (wave * 0xa0) >> 16
	elif after == 0:
		s["rot"] += 4
	else:
		s["rot"] += ((DuelVisualMath.cos_fx(DuelVisualMath.trunc_div(after, 2) - 0x80) << 2) >> 16) + 4
		scale = 0x10000 if after < 0x80 else after * 0x200
		alpha = (DuelVisualMath.cos_fx(DuelVisualMath.trunc_div(after, 2)) * 0xb0) >> 16
	BasicEffects._asset(self, "fusion_mark", pos, scale, alpha, -int(s["rot"]))


## FUN_00464d30: brillo card_pika_h, eff_set_y girando y estrellas eff_star0/1_y.
func _render_sacrifice(s: Dictionary) -> void:
	var c: int = s["counter"]
	# La posicion se resuelve aqui, con la localizacion guardada en la entrada, para que el aro siga a
	# la carta (y para que una marca de mano no acabe en la esquina): ver _sacrifice_center.
	var center: Vector2 = _sacrifice_center(int(s.get("p", 0)), int(s.get("zone", 0)))
	s["center"] = center
	var def_bit = 1 if s["defense"] else 0
	var after := c - 0x80
	if after > 0:
		var alpha := mini(DuelVisualMath.cos_fx(c - 0x100) >> 8, 0xff)
		var angle: int = def_bit << 7
		var scale := 0x10000
		if after >= 0x80:
			scale = (0x180 - after) * 0x100
			angle = (def_bit - 3) * 0x80 + after * 3
			BasicEffects._asset(self, "card_pika_h", center, scale, alpha / 2, angle - DuelVisualMath.trunc_div(c - 0x100, 2))
		BasicEffects._asset(self, "card_pika_h", center, scale, alpha, angle)
	var set_scale := 0x10000
	var set_alpha := 0x80
	if after < 0:
		var wave := DuelVisualMath.cos_fx(after)
		s["rot"] += (wave << 2) >> 16
		set_scale = c << 9
		set_alpha = (wave << 7) >> 16
	elif after == 0:
		s["rot"] += 4
	else:
		s["rot"] += ((DuelVisualMath.cos_fx(DuelVisualMath.trunc_div(after, 2) - 0x80) << 2) >> 16) + 4
		set_scale = 0x10000 if after < 0x80 else after * 0x200
		set_alpha = (DuelVisualMath.cos_fx(DuelVisualMath.trunc_div(after, 2)) * 0xb0) >> 16
	BasicEffects._asset(self, "eff_set_y", center, set_scale, set_alpha, -int(s["rot"]))
	if after > 0:
		var star_alpha := mini(DuelVisualMath.cos_fx(c - 0x100) >> 8, 0xff)
		var e := after
		for offset: Vector2 in s.get("offsets", []):
			var point: Vector2 = center + offset
			if e >= 0:
				var t := DuelVisualMath.trunc_div(e, 8)
				BasicEffects._asset(self, "eff_star%d_y" % (t & 1), point - Vector2(0, DuelVisualMath.trunc_div(t * t, 16)), 0x10000, star_alpha)
			e -= 0x10


func advance(delta: float) -> void:
	_visual_clock += NativeClock.ticks(maxf(delta, 0))
	var elapsed := int(_visual_clock)
	if elapsed > 0: _start_banner_last_draw = false
	_visual_clock -= elapsed
	visual_tick += elapsed
	_tick_ctl_watch()
	_prune_lp_numbers()
	var field_tick := visual_tick - elapsed
	var clock_scale: float = clock_scale_for(net_online, net_fast, String(active.get("mode", "")), "" if pending.is_empty() else String(pending[0].get("mode", "")), _flip_like(active))
	_tick_pick_mark()
	_clock += NativeClock.ticks(maxf(delta, 0)) * clock_scale
	var stepped := false
	while _clock >= 1 and (not active.is_empty() or not pending.is_empty() or not overlays.is_empty() or not _sacrifice.is_empty() or _battle["state"] != 0 or _shade_moving() or _chains_busy()):
		_clock -= 1
		stepped = true
		if _gate_held and active.is_empty() and not pending.is_empty():
			_begin()
		if field_tick < visual_tick:
			field_tick += 1
			table.tick_piles()
			if native_field_tick.is_valid(): native_field_tick.call(field_tick)
		_tick_sacrifice()
		_tick_battle()
		var start_shade_moving := _start_banner_shade and _shade_moving()
		# 44dd00 actualiza/dibuja la mascara2 antes de486290. En T320 el
		# objeto apaga el sombreado y el mismo tick inicia su cierre256->240.
		var shade_after_object := _start_banner_shade and not start_shade_moving
		if not shade_after_object: _tick_shade()
		if _start_banner_shade and not _shade_on and _shade_c == 0:
			_start_banner_shade = false
			_start_banner_last_draw = true
		if active.get("mode", "") == "sacrifice_release":
			# Yugi464ae0 y Kaiba466ce0 liberan la espera en 0xf8. El efecto sigue dibujándose hasta 0x180.
			var mark: Dictionary = _sacrifice.get(active["key"], {})
			if mark.is_empty() or (game in ["yugi", "kaiba"] and int(mark["counter"]) >= 0xf8):
				active["frames"] = frame
		_tick_chains()
		if active.get("mode", "") == "chain_wait" and not _chains_busy():
			active["frames"] = frame
		if active.get("mode", "") == "marker_wait" and not _markers_busy():
			active["frames"] = frame
		for i in range(overlays.size() - 1, -1, -1):
			overlays[i]["frame"] += 1
			# La caducidad tiene que ser TOTAL: si el evento no trae `native_lifetime`, indexarlo a pelo
			# lanza "Invalid access of property or key 'native_lifetime'" ANTES del remove_at, asi que la
			# entrada no se quita nunca y el error se repite en cada avance. Un overlay que se queda deja
			# `hides()` cierto para sus zonas para siempre, y una carta que memory y la mesa si tienen no
			# se dibuja nunca mas. Medido en tests/board_vs_state_cell (OVERLAYSURVIVE): con la clave el
			# overlay se quita en el avance 16; sin ella seguia puesto tras 60 avances con un error por
			# avance. El defecto usa `frames` (el overlay de :1624 copia un evento que ya lo trae) y 0
			# como ultimo recurso, que lo quita en el primer avance en vez de dejarlo para siempre.
			var life: int = int(overlays[i]["event"].get("native_lifetime", overlays[i]["event"].get("frames", 0)))
			if overlays[i]["frame"] >= life: overlays.remove_at(i)
		if active.is_empty(): continue
		if start_shade_moving: continue
		if frame == 0 and game in ["yugi", "kaiba"] and active.get("mode", "") == "banner" and int(active.get("op", 0)) == 0x14:
			# 438d20/439480 piden start en el primer avance del rótulo, tras abrir el sombreado.
			Audio.play_sfx("%s/voice/internal/start.wav" % game)
		frame += 1
		if active.has("counter_object"):
			var counter_object: Dictionary = active["counter_object"]
			var counter: Vector2i = counter_object["counter_animation"]
			counter.y -= 0x10
			if counter.y == 0: counter_object.erase("counter_animation")
			else: counter_object["counter_animation"] = counter
		# Simular el dibujo nativo de cada tick aunque delta agrupe varios ticks.
		if active.get("mode", "") == "exodia": SpecialEffects.exodia_particles(active, frame)
		if active.get("mode", "") == "joey_summon": PortraitEffects.tick_joey_summon(active, net_skip_voice_wait)
		# 0x439a70: el rotulo de inicio apaga el sombreado cuando su contador (+8) pasa de 0x13f.
		if active.get("mode", "") == "banner" and int(active.get("op", 0)) == 0x14 and frame * 8 > 0x13f:
			_shade_on = false
		# El cartel de RESULTADO (op 0x04) no tenia apagado: solo op 0x14 lo tenia, asi que un cartel de
		# victoria/derrota dejaba _shade_on y _start_banner_shade puestos hasta _visual.reset(). Con eso
		# mask_one_active se quedaba en false (normal_duel.gd:469), la placa de fase dejaba de avanzar,
		# _phase_gate seguia en true (normal_duel.gd:943-946), _begin() retenia toda presentacion que no
		# fuera de fase, pending nunca se vaciaba, presenting seguia en true y todos los relojes de
		# online_turn_timer se congelaban (online_turn_timer.gd:156-158). Se apaga al terminar su propio
		# contador, que es cuando el sombreado ya ha hecho su trabajo.
		# Esta rama apaga SOLO _shade_on: _start_banner_shade lo suelta el sitio de siempre (:1553-1554),
		# que exige not _shade_on y _shade_c == 0 - y _tick_shade ya baja _shade_c cuando la rama entra.
		# Medido: antes de la rama los dos siguen puestos (start_shade=true shade_on=true shade_c=256); con
		# la rama, start_shade=false shade_on=false shade_c=0 en el mismo tick de fin de cartel.
		if active.get("mode", "") == "banner" and int(active.get("op", 0)) == 0x04 and frame >= int(active.get("frames", 64)):
			_shade_on = false
		if shade_after_object: _tick_shade()
		if active.get("mode", "") == "lp_total" and frame > int(active.get("count_delay", 32)):
			var p: int = active["p"]
			var left := int(active["remaining_amount"])
			var step := 100 if absi(left) >= 100 else 10 if absi(left) >= 10 else 1
			var change := mini(step, absi(left)) * signi(left)
			active["remaining_amount"] = left - change
			displayed_lp[p] = maxi(0, int(displayed_lp[p]) + change)
		if _active_finished():
			_finish_objects()
			# 0x43a970: el movimiento del comando 0x84 suena equip.wav al llegar a 0xc0.
			if active.get("kind", "") == "cmd84":
				Audio.play_sfx("%s/voice/internal/equip.wav" % game)
			if active.has("native_lifetime"):
				overlays.append({"event": active.duplicate(true), "frame": frame})
			_finish_music()
			if active.get("mode", "") == "joey_summon":
				var exit := active.duplicate()
				exit["mode"] = "joey_summon_exit"
				exit["frames"] = 9 # 486290:256,240,208,...16; despues restaura el tablero.
				for key in ["sound", "music_once"]: exit.erase(key)
				pending.push_front(exit)
			# El cartel de fin (0x43d810) sigue dibujandose opaco hasta el cambio de escena.
			if active.get("mode", "") == "banner" and int(active.get("op", 0)) == 0x04:
				end_banner = String(active.get("asset", ""))
			if active.has("standing_hide"): _standing_hides.erase(active["standing_hide"])
			if active.has("standing_arrival"): _pending_arrivals.erase(active["standing_arrival"])
			active.clear()
			_clear()
			_begin()
	# La MANO se repara en cuanto no hay nada en la cola de presentacion. No depende del estado de
	# batalla, del sombreado, de una marca de sacrificio ni de una zona separada: esperar a esos gates
	# dejaba la fila corta hasta el siguiente rebuild. Medido en tests/board_vs_state_cell (STALEROW),
	# con la memoria en 4 y la mesa en 2, la fila se quedo en 2 durante todo el estado de batalla y solo
	# volvio al bajar el gate o con un table_sync. Un vuelo de mano en curso sigue excluido, porque
	# active o pending dejan de estar vacios (y THUNDERGAP mide que reparar con un vuelo encolado
	# duplica la carta).
	if active.is_empty() and pending.is_empty() and _duel_ref != null \
			and not (_duel_ref.has_method("busy") and _duel_ref.call("busy")):
		for hp in range(2):
			var mem_hand := DuelCardTable.memory_hand(_duel_ref, hp)
			# A hand that is MISSING a card has the wrong size, so the per-slot repair below could
			# never add it: the board kept drawing the old hand until an unrelated table_sync rebuilt
			# it. Measured on tests/hand_entry: memory at 6 cards, table at 5, for 399 of 400 frames.
			# When the size differs the table's hand is rebuilt from memory - the table has no notion
			# of where a missing card belongs, and memory's order IS the order. The per-slot path stays
			# for the equal-size case, where only a card id can be wrong.
			if table.hand[hp].size() != mem_hand.size():
				table.hand[hp] = mem_hand.duplicate(true)
				table.revision += 1
			else:
				for hi in range(mem_hand.size()):
					if not table.hand[hp][hi].get("moving", false) and int(table.hand[hp][hi].get("card", -1)) != int(mem_hand[hi]["card"]):
						table.hand[hp][hi]["card"] = int(mem_hand[hi]["card"])
						table.revision += 1
	if active.is_empty() and pending.is_empty() and overlays.is_empty() and _sacrifice.is_empty() and _battle["state"] == 0 and not _shade_moving():
		_clock = 0
		if _duel_ref != null and not (_duel_ref.has_method("busy") and _duel_ref.call("busy")) and not table.objects_busy() and table.detached.is_empty():
			for hp in range(2):
				if _field_detached.is_empty():
					for hz in range(11):
						if not table.field[hp][hz].is_empty() and not table.field[hp][hz].get("moving", false):
							var mem_z := DuelCardTable.memory_zone(_duel_ref, hp, hz)
							if not mem_z.is_empty() and int(table.field[hp][hz].get("card", -1)) != int(mem_z["card"]):
								table.field[hp][hz]["card"] = int(mem_z["card"])
								table.revision += 1
		_follow_piles()
		_follow_zones()
		_resync_idle_field()
	else:
		_field_mismatch_ticks = 0
		_follow_piles()
		_follow_zones()
	# El terreno sigue animandose cuando la presentacion no tiene un objeto activo.
	while field_tick < visual_tick:
		field_tick += 1
		table.tick_piles()
		if native_field_tick.is_valid(): native_field_tick.call(field_tick)
	render_sub = clampf(_clock, 0.0, 0.999)
	if elapsed > 0 or stepped: _render_frame()
	else: _draw_between_ticks()
	# Draw travel owns its position clock. Keep the legacy snapshot timing for art,
	# flip width and rotation, but sample the centre every frame, even between snapshots.
	if NativeClock.interpolate and is_instance_valid(_deck_draw_sprite):
		var sub := float(frame) + clampf(_clock, 0.0, 0.999)
		_deck_draw_sprite.position = _move_center(active["from_pos"], active["to_pos"], sub)


func _is_kaiba_demo() -> bool:
	return game == "kaiba" and _duel_ref != null and _duel_ref.game_mode == 5


## 401c60 y 40e920 consultan el audio real; el contador no sustituye esa consulta.
func _active_finished() -> bool:
	# 451980/43a1b0: el objeto desaparece en T320; el sombreado conserva su espera.
	if game in ["yugi", "kaiba", "joey"] and active.get("mode", "") == "banner" and int(active.get("op", 0)) == 0x14: return frame >= 40
	if active.get("mode", "") == "joey_summon": return int(active["counter"]) > 0x1005f
	if active.has("counter_object"): return not active["counter_object"].has("counter_animation")
	if active.has("native_turn"):
		DuelCardTable.field_turn_at(active.native_turn, frame)
		return not DuelCardTable.field_turn_busy(active.native_turn)
	if active.get("wait_voice", false):
		# La demo espera la duración de la voz aunque el dispositivo termine el búfer antes.
		if _is_kaiba_demo() and Audio.level > 0 and frame < int(active.get("frames", 0)):
			return false
		var path: String = active.get("sound", "%s/voice/internal/%s.wav" % [game, active.get("sound_file", "")])
		if active.get("mode", "") == "portrait_native":
			if frame < 33: return false
			# La reaccion no retiene el duelo mas alla del tope: la voz termina en
			# segundo plano mientras el juego continua.
			if frame >= 33 + VOICE_WAIT_CAP: return true
			if active.has("sound_after"):
				if not active.get("sound_after_played", false): return false
				path = active["sound_after"]
			return Audio.sfx_finished(path)
		if frame >= VOICE_WAIT_CAP: return true
		return Audio.sfx_finished(path)
	return frame >= active.get("frames", 0)


# --- objetos de la mesa (0x414190, 0x410030, 0x4135f0) -------------------------------------

func hand_face_up(p: int) -> bool:
	return p == 0 or not hidden_hand or (_duel_ref != null and _duel_ref.hand_face_up(p))


## Cara que se ve de un objeto en una ubicación (bit 15 de su palabra).
func _shown_face(p: int, loc: int, obj: Dictionary) -> bool:
	if loc == DuelMem.LOC_HAND: return hand_face_up(p)
	if loc in [DuelMem.LOC_DECK, DuelMem.LOC_FUSION]: return false
	if loc in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH]: return true
	return bool(obj.get("face", true))


static func _word_loc(word: int) -> Array:
	return [word & 1, (word >> 1) & 15, (word >> 5) & 511]


## Al empezar un movimiento el objeto sale del origen y queda en el destino (o en el hueco de
## vuelo de la pila) marcado como en movimiento: la mesa no lo dibuja y lo dibuja el evento.
func _begin_objects() -> void:
	if _duel_ref == null: return
	var mode: String = active.get("mode", "")
	if mode == "table_sync" or mode == "zone_clear":
		table.sync_from_memory(_duel_ref)
		for lp_p in 2:
			displayed_lp[lp_p] = _duel_ref.m.u16(DuelMem.pl(lp_p))
		table.revision += 1
		return
	if mode == "joey_field_shuffle_sync":
		var sp: int = active["p"]
		for z in active["objects"]:
			if int(z) < 11 and not table.field[sp][int(z)].is_empty():
				table.field[sp][int(z)]["card"] = _duel_ref.f401a70(_duel_ref.m.u32(DuelMem.zone(sp, int(z))) & 0xfff)
		return
	if mode == "joey_hand_shuffle_sync":
		var sp: int = active["p"]
		var mem_hand := DuelCardTable.memory_hand(_duel_ref, sp)
		for i in range(mini(table.hand[sp].size(), mem_hand.size())):
			table.hand[sp][i]["card"] = int(mem_hand[i]["card"])
		table.revision += 1
		return
	if game in ["yugi", "kaiba"]:
		match mode:
			"shuffle": ClassicPile.start(table.piles[active["p"]][DuelMem.LOC_DECK], 5)
			"pile_top": ClassicPile.start(table.piles[active["p"]][active["loc"]], 6, int(active["card"]))
			"pile_flip":
				var loc: int = active["loc"]
				var pile: Dictionary = table.piles[active["p"]][loc]
				if not pile.has("face"): pile["face"] = loc == DuelMem.LOC_GRAVE
				ClassicPile.start(pile, 7)
	if mode in ["move", "exclusion"] and active.has("src"):
		var src: Array = active["src"]
		var dst: Array = active["dst"]
		# Las referencias del buzon consultan45c140 antes de sacar el objeto.
		# Resolver al comenzar, no al encolar: otros vuelos pueden cambiar la pila.
		if src[1] in [12, 13, 14] or (game == "joey" and src[1] == DuelMem.LOC_BANISH):
			active["from_pos"] = pile_object_position(src[0], src[1], src[2])
		if dst[1] in [12, 13, 14] or (game == "joey" and dst[1] == DuelMem.LOC_BANISH):
			active["to_pos"] = pile_object_position(dst[0], dst[1], dst[2])
		if active.get("instant", false): active["from_pos"] = active["to_pos"]
		var obj := table.take(_duel_ref, src[0], src[1], src[2], int(active.get("card", -1)))
		if obj.is_empty() or int(obj.get("card", -1)) < 0:
			# Un vuelo de la mano por buzon cuyo objeto no esta en la mano de la mesa (la mesa va una
			# carta por detras de la memoria) se quedaba con frames=0 y sin objeto: la zona no recibia
			# nada y la carta solo aparecia cuando algo reconstruia la mesa. Si el evento NOMBRA una
			# carta, se vuela esa carta con el objeto de reserva de abajo (que ya existe para el hueco
			# vacio) en vez de abandonar el vuelo. Medido en tests/summon_shot card_2556: take() vacio
			# (mesa 4 / memoria 5, indice 4), frames 8 -> 0, mesa vacia 30 fotogramas.
			if int(active.get("card", -1)) in [-1, 0xffff]:
				# Sin objeto ni carta (salida repetida tras vaciar la zona): nada que mover.
				active["frames"] = 0
				return
			obj = {"card": int(active["card"]), "face": not active.get("hidden", false), "defense": false, "owner": src[0]}
		elif mode == "move" and int(src[1]) < 5:
			# La referencia del movimiento puede omitir la postura de la carta en la zona.
			active["from_angle"] = (PI if src[0] == 1 else 0.0) + (PI / 2 if obj["defense"] else 0.0)
		# Las pilas (mazo, fusión, cementerio, excluidas) solo guardan top en table.piles:
		# al extraer una carta intermedia (ej. 0xd2 desde cementerio o 0xcf desde excluidas),
		# la carta real movida es la indicada por active["card"].
		if src[1] in DuelCardTable.PILES and not int(active.get("card", -1)) in [-1, 0xffff]:
			obj["card"] = int(active["card"])
		# Una carta que sale de la MANO: el objeto del hueco de la mesa puede ser otra carta, porque la
		# mano de la mesa puede ir en otro orden que la memoria (el mismo desajuste que repara :1643).
		# Manda la carta que el motor ya dejo en la zona de destino. Medido en tests/board_vs_state_cell
		# (WRONGPLAY): la zona dibujaba 2555 con 2620 en memoria durante 19 fotogramas, hasta que la
		# reparacion del campo la cambiaba. Solo la mano: en un movimiento de zona la mesa puede ir por
		# delante de la memoria y no hay nada que corregir.
		if int(src[1]) == DuelMem.LOC_HAND and int(dst[1]) < 11 and _duel_ref != null and int(obj.get("card", -1)) >= 0:
			var dst_z: int = mini(int(dst[1]) + int(dst[2]), 10) if int(dst[1]) in [0, 5] else int(dst[1])
			var mem_dst := DuelCardTable.memory_zone(_duel_ref, int(dst[0]) & 1, dst_z)
			if not mem_dst.is_empty() and int(mem_dst["card"]) != int(obj["card"]):
				obj["card"] = int(mem_dst["card"])
		active["card"] = int(obj["card"])
		var dst_loc: int = dst[1]
		if dst_loc in DuelCardTable.PILES and int(obj["card"]) >= 0x780 and int(obj["card"]) < 2000:
			# 407cb0: una ficha que va a una pila no se mueve; 413a40 borra su objeto.
			active["frames"] = 0
			return
		var face_to: bool
		# El bit 15 de la palabra de destino solo decide en el campo: en la mano manda 5450e0
		# (4135f0) y el cementerio y las excluidas se ven boca arriba.
		if active.has("dst_face") and dst[1] < 11: face_to = active["dst_face"]
		elif dst_loc in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH, DuelMem.LOC_HAND]: face_to = true
		elif dst_loc in [DuelMem.LOC_DECK, DuelMem.LOC_FUSION]: face_to = false
		else: face_to = bool(obj.get("face", true))
		var defense: bool = active.get("dst_defense", dst_loc < 5 and bool(obj.get("defense", false)))
		active["face_from"] = _shown_face(src[0], src[1], obj)
		obj["face"] = face_to
		obj["defense"] = defense
		obj["moving"] = true
		active["face_to"] = _shown_face(dst[0], dst_loc, obj)
		if active.get("instant", false): active["face_from"] = active["face_to"]
		active["placed"] = obj
		# La mesa no puede tener mas cartas en la mano que la memoria: si ya las tiene (el self-heal
		# del campo adopto la mano de la memoria antes de que este vuelo llegara), insertar otra vez
		# duplica la carta y la mesa queda por encima de la memoria. Medido en
		# tests/board_vs_state_cell (THUNDERGAP): mesa 6 contra memoria 4 durante 42 fotogramas. Hoy
		# los productores escriben memoria y presentan en la misma llamada
		# (custom_duel_ops.move_pile_card:2973-3003), asi que hoy no se alcanza; la guarda es para el
		# productor que separe las dos cosas.
		if dst_loc == DuelMem.LOC_HAND and _duel_ref != null \
				and table.hand[int(dst[0]) & 1].size() >= DuelCardTable.memory_hand(_duel_ref, int(dst[0]) & 1).size():
			active["hand_already_counted"] = true
		else:
			table.place(dst[0], dst_loc, dst[2], obj)
	elif mode == "zone_counter":
		var obj: Dictionary = table.field[active["p"]][active["zone"]]
		if not obj.is_empty():
			obj["counter_animation"] = Vector2i(int(active["counter_type"]), 0x200)
			active["counter_object"] = obj
	elif mode == "zone_swap" and active.get("from_mailbox", false):
		var source := int(active["source_word"])
		var destination := int(active["destination_word"])
		var left := _word_loc(source)
		var right := _word_loc(destination)
		var first: Dictionary = table.field[left[0]][left[1] + left[2]]
		var second: Dictionary = table.field[right[0]][right[1] + right[2]]
		if first.is_empty() or second.is_empty():
			active["frames"] = 0
		else:
			first["moving"] = true
			second["moving"] = true
			table.place(left[0], left[1], left[2], second)
			table.place(right[0], right[1], right[2], first)
			active["swap_objects"] = [first, second]
	elif mode in ["flip", "change_position"]:
		var obj: Dictionary = table.field[active["p"]][clampi(int(active.get("zone", 0)), 0, 10)]
		if not obj.is_empty():
			active["card"] = int(obj["card"])
			active["flags"] = int(obj["defense"]) | (int(obj["face"]) << 1)
			if active.has("native_target_flags"):
				var turn := DuelCardTable.field_turn(int(active.flags), int(active.native_target_flags), int(active.p))
				active["native_turn"] = turn
				obj["native_turn"] = turn
				var estimate: Dictionary = turn.duplicate()
				while DuelCardTable.field_turn_busy(estimate): DuelCardTable.field_turn_tick(estimate)
				active["frames"] = int(estimate.tick)
			obj["moving"] = true
			active["placed"] = obj


## Al terminar: el objeto queda en reposo; en una pila suma la carta y cambia la imagen.
func _finish_objects() -> void:
	if _duel_ref == null: return
	var mode: String = active.get("mode", "")
	# Arm the control-change watch while `active` still has the move's source and destination. Only a
	# move that crosses players and stays in the monster zones is a control change.
	if mode == "move" and active.has("src") and active.has("dst"):
		var s0: Array = active["src"]
		var d0: Array = active["dst"]
		if (int(s0[0]) & 1) != (int(d0[0]) & 1) and int(s0[1]) < 5 and int(d0[1]) < 5:
			_ctl_watch = {"sp": int(s0[0]) & 1, "sz": int(s0[1]), "dp": int(d0[0]) & 1, "dz": int(d0[1]),
					"until": visual_tick + CTL_WATCH_TICKS, "moved": visual_tick}
	var placed: Dictionary = active.get("placed", {})
	var dirty: bool = not placed.is_empty()
	placed.erase("moving")
	if mode == "pile_top":
		table.piles[active.p][active.loc]["top"] = int(active.card)
		table.revision += 1
		dirty = false
	elif mode in ["move", "exclusion"] and active.has("dst"):
		var dst: Array = active["dst"]
		if dst[1] in DuelCardTable.PILES:
			table.land(dst[0], dst[1], dst[1] != DuelMem.LOC_DECK or int(dst[2]) == 0)
			dirty = false
			if game == "joey" and dst[1] == DuelMem.LOC_BANISH and not placed.is_empty():
				table.piles[dst[0]][dst[1]]["flash_tick"] = visual_tick
				dirty = true
	elif active.has("native_turn") and not placed.is_empty():
		var flags: int = int(active.native_turn.target)
		placed["face"] = (flags & 2) != 0
		placed["defense"] = (flags & 1) != 0
		placed.erase("native_turn")
	elif mode == "flip" and not placed.is_empty():
		placed["face"] = not bool(placed["face"])
	elif mode == "change_position" and not placed.is_empty():
		placed["defense"] = not bool(placed["defense"])
		if active.get("b", 0) != 0: placed["face"] = true
	elif mode == "zone_swap":
		if active.get("from_mailbox", false):
			var swap_objs: Array = active.get("swap_objects", [])
			for obj: Dictionary in swap_objs: obj.erase("moving")
			if not swap_objs.is_empty(): dirty = true
		else:
			var a: int = active["a"]
			var b: int = active["b"]
			var za := mini((a >> 8) & 255, 10)
			var zb := mini((b >> 8) & 255, 10)
			var tmp: Dictionary = table.field[a & 1][za]
			table.field[a & 1][za] = table.field[b & 1][zb]
			table.field[b & 1][zb] = tmp
			dirty = true
	elif mode == "special" and active.get("kind", "") == "special_summon" and not active.get("object_placed", false):
		_place_special(active)
		dirty = false

	elif mode == "summon" and active.get("kind", "") in ["token", "monster_appear"] and not active.get("defer_object", false):
		# 0xa5 / 0x77: el objeto se crea en la zona al terminar el efecto (tipo 5).
		var z = clampi(int(active.get("zone", 0)), 0, 10)
		var face := true
		var defense := false
		if active.get("kind", "") == "token":
			face = int(active.get("face", 1)) != 0
			defense = int(active.get("pos", 0)) != 0
		else:
			face = (int(active.get("a", 0)) & 0x100) != 0
			defense = (int(active.get("a", 0)) & 0x200) != 0
		table.place(active["p"], z, 0, {"card": int(active.get("card", 0)), "face": face, "defense": defense, "owner": active["p"]})
		dirty = false
	if mode == "move" and _reconcile_control_move():
		dirty = true
	if dirty:
		table.revision += 1


## De quien es la carta que un card_effect nombra: 1 = del asiento p, 2 = del otro asiento, 0 = de nadie.
## Se mira la memoria del motor Y la mesa, porque un objeto en vuelo o separado por 0x78 ya no esta en la
## memoria y sigue siendo de su dueno (duel_card_table.detached). El centinela 0xffff (index_of de un id que
## la tabla no tiene) cae en 0, que es el mismo caso que una fila que no esta en ninguna parte.
func _activation_side(p: int, card: int) -> int:
	if _duel_ref == null or card < 0 or card == 0xffff: return 0
	var index: int = _duel_ref.cards.index_of(card)
	if index == 0xffff: return 0
	for q in 2:
		if _seat_holds(q, index, card): return 1 if q == (p & 1) else 2
	return 0


## La carta solo vive en una mano que el que mira no ve: ni en una zona ni en una pila de ninguno de los dos.
## Con ids repetidos (tres copias de la misma carta) la copia visible manda: si hay una copia a la vista, el
## destello es de esa y se dibuja.
func _only_in_hidden_hand(card: int) -> bool:
	if _duel_ref == null or card < 0 or card == 0xffff: return false
	var index: int = _duel_ref.cards.index_of(card)
	if index == 0xffff: return false
	var hidden := false
	for q in 2:
		if hand_face_up(q): continue
		var base: int = DuelMem.pl(q)
		var n: int = int(_duel_ref.m.u8(base + DuelMem.P_HAND_N))
		for i in n:
			if (_duel_ref.m.u16(base + DuelMem.P_HAND + i * 4) & 0xfff) == index:
				hidden = true
				break
		if hidden: break
	if not hidden: return false
	for q in 2:
		if _seat_holds_visible(q, index, card): return false
	return true


## Zonas y pilas (lo que esta a la vista de los dos), en memoria y en la mesa.
func _seat_holds_visible(q: int, index: int, card: int) -> bool:
	var m = _duel_ref.m
	var base: int = DuelMem.pl(q)
	for z in 11:
		if (m.u16(DuelMem.zone(q, z)) & 0xfff) == index: return true
		var obj: Dictionary = table.field[q][z]
		if not obj.is_empty() and int(obj.get("card", -1)) == card: return true
	for pair: Array in [[DuelMem.P_DECK_N, DuelMem.P_DECK], [DuelMem.P_GRAVE_N, DuelMem.P_GRAVE],
			[DuelMem.P_FUSION_N, DuelMem.P_FUSION], [DuelMem.P_BANISH_N, DuelMem.P_BANISH]]:
		var n: int = int(m.u8(base + int(pair[0])))
		for i in n:
			if (m.u16(base + int(pair[1]) + i * 4) & 0xfff) == index: return true
	for loc: int in DuelCardTable.PILES:
		var pile: Dictionary = table.piles[q].get(loc, {})
		if int(pile.get("count", 0)) > 0 and int(pile.get("top", -1)) == card: return true
	for obj: Dictionary in table.inflight[q].values():
		if int(obj.get("card", -1)) == card: return true
	return false


func _seat_holds(q: int, index: int, card: int) -> bool:
	var m = _duel_ref.m
	var base: int = DuelMem.pl(q)
	for z in 11:
		if (m.u16(DuelMem.zone(q, z)) & 0xfff) == index: return true
		var obj: Dictionary = table.field[q][z]
		if not obj.is_empty() and int(obj.get("card", -1)) == card: return true
	var hand_n: int = int(m.u8(base + DuelMem.P_HAND_N))
	for i in hand_n:
		if (m.u16(base + DuelMem.P_HAND + i * 4) & 0xfff) == index: return true
	for obj: Dictionary in table.hand[q]:
		if int(obj.get("card", -1)) == card: return true
	for pair: Array in [[DuelMem.P_DECK_N, DuelMem.P_DECK], [DuelMem.P_GRAVE_N, DuelMem.P_GRAVE],
			[DuelMem.P_FUSION_N, DuelMem.P_FUSION], [DuelMem.P_BANISH_N, DuelMem.P_BANISH]]:
		var n: int = int(m.u8(base + int(pair[0])))
		for i in n:
			if (m.u16(base + int(pair[1]) + i * 4) & 0xfff) == index: return true
	for loc: int in DuelCardTable.PILES:
		var pile: Dictionary = table.piles[q].get(loc, {})
		if int(pile.get("count", 0)) > 0 and int(pile.get("top", -1)) == card: return true
	for obj: Dictionary in table.inflight[q].values():
		if int(obj.get("card", -1)) == card: return true
	return false


## Self-heal of the drawn field: once the presentation has been idle and the table still disagrees with the engine memory
## (a card present in only one of them, or another card or face), the table follows the memory. Covers objects the
## remote-applied packets (op1 summon, op2 control change...) change in memory without any presentation event, and
## ghosts left by moves. Waits ~1.5 s of idle frames so legitimate leads of the table over the memory are not touched;
## a zone with a detached object (0x78 / 405020) waits 10 s.
## The graveyard and banished pile images are pure displays of engine memory, so they follow it on the frame the
## model changes rather than when an effect event gets round to it. Without this the pile keeps drawing a card that
## has already left it until the idle backstop fires, which is 90 frames offline (Gravekeeper's Chief: the summoned
## card stayed drawn in the GY pile for the whole window).
## La zona POSEEIDA por un efecto sigue a la memoria cuando la carta de esa zona CAMBIA: otra carta,
## o vacia. Es la excepcion estrecha a "las zonas pueden ir por delante de la memoria mientras un
## efecto las posee": la posesion vale para la carta que el efecto trajo, no para una carta que el
## modelo ya no tiene ahi. Sin esto el tablero sigue dibujando la cara anterior - la carta que el
## jugador pulsa y que no existe - durante toda la animacion que posee la zona, y eso hace atacar al
## monstruo equivocado. Solo la zona del efecto activo: el resto del campo no cambia de regla.
var _zone_prev: Dictionary = {}

func _follow_zones() -> void:
	if _duel_ref == null or active.is_empty(): return
	var ap: int = int(active.get("p", 0)) & 1
	var az: int = int(active.get("zone", -1))
	if az < 0 or az > 10: return
	var key := "%d:%d" % [ap, az]
	var mem_obj := DuelCardTable.memory_zone(_duel_ref, ap, az)
	var mem_card: int = int(mem_obj.get("card", -1)) if not mem_obj.is_empty() else -1
	var prev: int = int(_zone_prev.get(key, -1))
	_zone_prev[key] = mem_card
	var act: Dictionary = table.field[ap][az]
	if act.has("moving"): return
	var tab_card: int = int(act.get("card", -1)) if not act.is_empty() else -1
	var owned: int = int(active.get("card", -1))
	if mem_card == tab_card: return
	if mem_card >= 0 and mem_card != owned:
		# La zona ha cambiado de carta en la memoria: se dibuja la del modelo, no la del efecto.
		table.field[ap][az] = mem_obj
		table.detached.erase(key)
		table.revision += 1
	elif mem_card < 0 and prev >= 0:
		# La zona tenia una carta y la memoria ya no la tiene: deja de dibujarse.
		table.field[ap][az] = {}
		table.detached.erase(key)
		table.revision += 1


func _follow_piles() -> void:
	if _duel_ref == null: return
	var changed := false
	for pp in 2:
		for pl in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH]:
			if table.inflight[pp].has(pl): continue
			var mem_pile := DuelCardTable.memory_pile(_duel_ref, pp, pl)
			var tab_pile: Dictionary = table.piles[pp][pl]
			if int(tab_pile["count"]) == int(mem_pile["count"]) and int(tab_pile["top"]) == int(mem_pile["top"]): continue
			tab_pile["count"] = int(mem_pile["count"])
			tab_pile["top"] = int(mem_pile["top"])
			changed = true
	if changed:
		table.revision += 1


## DIAGNOSTICO (no cambia el comportamiento): por que _resync_idle_field no comparo la mesa
## este fotograma. `ticks=0` significa tres cosas distintas - puerta cerrada, comparado y limpio,
## o recien reparado - y sin esta linea las tres se leen igual en una captura. Con VERBOSE en
## false solo se escribe cuando la razon cambia; en true, una linea por fotograma.
const RESYNC_DIAG_VERBOSE := false
static var _resync_reason_last := ""

func _resync_diag(reason: String) -> void:
	if not RESYNC_DIAG_VERBOSE and reason == _resync_reason_last: return
	_resync_reason_last = reason
	print("[diag] ctl vis resync reason=%s objects_busy=%s duel_busy=%s inflight=%s detached=%s ticks=%d" % [
		reason, str(table.objects_busy()), str(_duel_ref != null and _duel_ref.has_method("busy") and _duel_ref.call("busy")),
		str([table.inflight[0].keys(), table.inflight[1].keys()]), str(_field_detached.keys()), _field_mismatch_ticks])


## Borra un vuelo a pila que ya no pertenece a ningun evento. `place` lo deja en `inflight`
## (:1641) y `land` lo borra al llegar (:1685); si el evento que lo creo termino sin llegar, la
## entrada se queda y `objects_busy()` la cuenta para siempre. Solo con la presentacion vacia: un
## vuelo vivo pertenece a su evento y borrarlo cortaria el movimiento.
func _clear_stuck_pile_flights() -> void:
	if not (active.is_empty() and pending.is_empty() and overlays.is_empty()):
		return
	# EVERY pile, not only the Graveyard and the banished pile. objects_busy() counts a `moving`
	# object in any pile flight (duel_card_table.gd:50-56), and this cleaner is the only thing that
	# breaks that state while the field heal waits behind the busy return below. Covering two piles
	# out of four left a flight stuck on the Deck or the Fusion pile holding objects_busy() true for
	# good, and then the heal never ran again: measured in tests/board_vs_state_cell (STUCKFLIGHT), a
	# removal heals at advance 90 with the table quiet and with a flight stuck on the Graveyard, and
	# never heals with the same flight stuck on the Deck - the card memory no longer holds is still
	# drawn 120 advances later. Nothing is playing when this runs, so an inflight entry at that moment
	# is a leak on any pile, which is the same reasoning the two-pile list already used.
	for pp in 2:
		for pl in table.inflight[pp].keys():
			table.inflight[pp].erase(pl)
			table.revision += 1
			print("[diag] ctl vis pile inflight leak p%d loc%d cleared with nothing playing" % [pp, pl])


## True when a move already in the queue (or playing) names this object: the detach's promise is
## kept by a command that exists, so the zone waits for it instead of being repaired underneath it.
func _move_claims(p: int, z: int, card: int) -> bool:
	for e in pending:
		if String(e.get("mode", "")) != "move": continue
		if int(e.get("card", -1)) == card: return true
		for k in ["from", "to"]:
			if not e.has(k): continue
			var loc: int = int(e[k])
			if (loc & 1) == p and ((loc >> 1) & 31) == z: return true
	if not active.is_empty() and String(active.get("mode", "")) == "move" and int(active.get("card", -1)) == card:
		return true
	return false


## While a control change's zones do not match engine memory, force them to. Armed at the landing, so
## it never touches the flight (the flight is the animation's own business and is correct); dropped as
## soon as memory agrees or after CTL_WATCH_TICKS, so it cannot fight a later animation. The idle
## resync stays in place as the backstop for every route this does not cover.
func _tick_ctl_watch() -> void:
	if _ctl_watch.is_empty() or _duel_ref == null: return
	var sp: int = int(_ctl_watch["sp"])
	var sz: int = int(_ctl_watch["sz"])
	var dp: int = int(_ctl_watch["dp"])
	var dz: int = int(_ctl_watch["dz"])
	var mem_old := DuelCardTable.memory_zone(_duel_ref, sp, sz)
	var mem_new := DuelCardTable.memory_zone(_duel_ref, dp, dz)
	var changed := false
	if mem_old.is_empty() and not table.field[sp][sz].is_empty():
		table.field[sp][sz] = {}
		table.detached.erase("%d:%d" % [sp, sz])
		changed = true
	if not mem_new.is_empty():
		var obj: Dictionary = table.field[dp][dz]
		if obj.is_empty() or int(obj.get("card", -1)) != int(mem_new["card"]) or obj.has("moving"):
			table.field[dp][dz] = mem_new
			table.detached.erase("%d:%d" % [dp, dz])
			changed = true
	if changed: table.revision += 1
	var done: bool = not changed and not mem_new.is_empty() and visual_tick > int(_ctl_watch["moved"])
	if done or visual_tick >= int(_ctl_watch["until"]):
		_ctl_watch = {}


func _resync_idle_field() -> void:
	if uncollected_events.is_valid() and bool(uncollected_events.call()):
		_field_mismatch_ticks = 0
		_resync_diag("uncollected")
		return
	# Un vuelo a una pila que nunca llego deja su objeto en `inflight` con `moving` puesto
	# (:1637 -> place), y eso es lo que hace table.objects_busy() cierto: la limpieza de fugas de
	# mas abajo (:1846) no se alcanzaba nunca mientras la fuga existia, y _follow_piles (:1788) se
	# saltaba esa pila, asi que la imagen vieja se quedaba para siempre. Se limpia aqui, antes del
	# retorno por "ocupado", para que la fuga no pueda cerrar la puerta que la cura.
	_clear_stuck_pile_flights()
	var duel_busy: bool = _duel_ref != null and _duel_ref.has_method("busy") and _duel_ref.call("busy")
	var objects_busy: bool = table.objects_busy()
	if _duel_ref == null or duel_busy or objects_busy:
		_field_mismatch_ticks = 0
		_resync_diag("no duel" if _duel_ref == null else ("duel busy" if duel_busy else "objects busy"))
		return
	# La memoria manda: una zona que la mesa tiene VACIA y el modelo ya llena no espera al contador de
	# 90 ticks. Ese contador existe para no pelear con una animacion a medio camino; una zona vacia que
	# el modelo ya llena no es una de ellas (un op silencioso, como 0xaa, escribe la zona sin presentar
	# nada y nadie le dice a la mesa que mire: la carta existia y no se dibujaba nunca). Solo cuando no
	# hay ningun efecto activo, para no dibujar una carta debajo de uno que la posee.
	# A detached key (0x78) is a promise that a command will move the object later. When the field is quiet
	# and the model's zone no longer holds that card, the promise was never kept: the move never arrived, and
	# while the key stays the two repairs below skip the zone for good. Drop the key so they can work.
	for dk in _field_detached.keys():
		var dparts: PackedStringArray = str(dk).split(":")
		var dp: int = int(dparts[0])
		var dz: int = int(dparts[1])
		var dobj: Dictionary = table.field[dp][dz]
		var dmem := DuelCardTable.memory_zone(_duel_ref, dp, dz)
		if dobj.is_empty() or dmem.is_empty() or int(dmem["card"]) != int(dobj.get("card", -1)):
			_field_detached.erase(dk)
	if active.is_empty() and pending.is_empty():
		for p in 2:
			for z in 11:
				var empty_act: Dictionary = table.field[p][z]
				if not empty_act.is_empty(): continue
				# 0xfff es el marcador de zona vacia del modelo, no una carta: memory_zone() solo descarta
				# el indice 0 y devuelve el 4095 como si fuera una carta, que se dibuja como tinta que no
				# coincide con ninguna textura.
				var mem_index: int = _duel_ref.m.u16(DuelMem.zone(p, z)) & 0xfff
				if mem_index == 0 or mem_index == 0xfff: continue
				var mem_only := DuelCardTable.memory_zone(_duel_ref, p, z)
				if mem_only.is_empty(): continue
				if _field_detached.has("%d:%d" % [p, z]): continue
				table.field[p][z] = mem_only
				table.revision += 1
	var bad: Array = []
	for p in 2:
		for z in 11:
			var act: Dictionary = table.field[p][z]
			if act.has("moving"):
				continue
			var mem_obj := DuelCardTable.memory_zone(_duel_ref, p, z)
			var differs: bool = mem_obj.is_empty() != act.is_empty()
			if not differs and not mem_obj.is_empty():
				# Comparar solo carta y boca arriba dejaba sin curar un objeto con la carta y la cara
				# correctas pero el dueno o la posicion equivocados: el resync lo certificaba como bueno y
				# quedaba mal para siempre. Se comparan los cuatro campos que devuelve memory_zone.
				differs = int(act.get("card", -1)) != int(mem_obj["card"]) \
					or bool(act.get("face", true)) != bool(mem_obj["face"]) \
					or bool(act.get("defense", false)) != bool(mem_obj["defense"]) \
					or (act.has("owner") and int(act["owner"]) != int(mem_obj["owner"]))
			if differs:
				if _field_detached.has("%d:%d" % [p, z]) and _field_mismatch_ticks < (30 if net_fast else 600):
					continue
				bad.append([p, z, mem_obj])
	# Graveyard / banished pile image: the table's top and count follow the engine memory once idle. A move that
	# reaches the pile after another move already took a card out of it (a monster Tribute Summoned and then
	# revived at once, Gravekeeper's Chief) left the pile showing the card that is now on the field.
	var pile_bad: Array = []
	# Aqui el tablero esta quieto: la presentacion no tiene objeto activo ni en cola y no hay objetos en
	# vuelo (la funcion ya salio antes si algo de eso pasaba). Una entrada de vuelo de pila que siga puesta
	# en este punto es una fuga, no un vuelo: place() la pone y land() la borra al terminar el movimiento, y
	# si el objeto que la puso nunca llego a terminar, las dos lectoras de pila la saltan para siempre y la
	# pila conserva su ultima imagen mientras la memoria y la lista ya la tienen bien.
	var pile_leaks: Array = []
	for pp in 2:
		for pl in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH]:
			if table.inflight[pp].has(pl):
				pile_leaks.append([pp, pl])
	for leak: Array in pile_leaks:
		table.inflight[int(leak[0])].erase(int(leak[1]))
		print("[diag] ctl vis pile inflight leak p", int(leak[0]), " loc", int(leak[1]), " cleared")
	for pp in 2:
		for pl in [DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH]:
			var mem_pile := DuelCardTable.memory_pile(_duel_ref, pp, pl)
			var tab_pile: Dictionary = table.piles[pp][pl]
			if int(tab_pile["count"]) != int(mem_pile["count"]) or int(tab_pile["top"]) != int(mem_pile["top"]):
				pile_bad.append([pp, pl, mem_pile])
	if bad.is_empty() and pile_bad.is_empty():
		_field_mismatch_ticks = 0
		_resync_diag("compared clean")
		return
	_field_mismatch_ticks += 1
	if _field_mismatch_ticks < (4 if net_fast else 90):
		_resync_diag("compared mismatch")
		return
	_field_mismatch_ticks = 0
	var note := ""
	for leak: Array in pile_leaks:
		note += " pile inflight leak p%dloc%d" % [int(leak[0]), int(leak[1])]
	for item: Array in bad:
		var rp: int = item[0]
		var rz: int = item[1]
		var before: Dictionary = table.field[rp][rz]
		note += " p%dz%d %s>%s" % [rp, rz, str(int(before["card"])) if not before.is_empty() else "-", str(int((item[2] as Dictionary)["card"])) if not (item[2] as Dictionary).is_empty() else "-"]
		table.field[rp][rz] = item[2]
		_field_detached.erase("%d:%d" % [rp, rz])
	for item: Array in pile_bad:
		var fixed_pile: Dictionary = table.piles[item[0]][item[1]]
		fixed_pile["count"] = int((item[2] as Dictionary)["count"])
		fixed_pile["top"] = int((item[2] as Dictionary)["top"])
		note += " pile p%d loc%d" % [item[0], item[1]]
	table.revision += 1
	_ctl_dbg = "ctl vis resync" + note
	print("[diag] ", _ctl_dbg)


## A monster that changed side by an effect (Change of Heart, Snatch Steal and their return): once its flight ends the
## old zone must show nothing and the new zone must show the monster, as the engine memory says. Forces both, whatever
## order the move, detach and sync events came in, and leaves a debug line ("ctl vis ...") for screenshots.
func _reconcile_control_move() -> bool:
	if _duel_ref == null or not active.has("src") or not active.has("dst"):
		return false
	var src: Array = active["src"]
	var dst: Array = active["dst"]
	if int(src[1]) > 10 or int(dst[1]) > 10 or (int(src[0]) & 1) == (int(dst[0]) & 1):
		return false
	var sp: int = int(src[0]) & 1
	var dp: int = int(dst[0]) & 1
	var sz: int = mini(int(src[1]) + (int(src[2]) if int(src[1]) in [0, 5] else 0), 10)
	var dz: int = mini(int(dst[1]) + (int(dst[2]) if int(dst[1]) in [0, 5] else 0), 10)
	var changed := false
	var mem_old := DuelCardTable.memory_zone(_duel_ref, sp, sz)
	var mem_new := DuelCardTable.memory_zone(_duel_ref, dp, dz)
	if mem_old.is_empty():
		if not table.field[sp][sz].is_empty():
			table.field[sp][sz] = {}
			changed = true
		_field_detached.erase("%d:%d" % [sp, sz])
	if not mem_new.is_empty():
		var obj: Dictionary = table.field[dp][dz]
		if obj.is_empty() or int(obj.get("card", -1)) != int(mem_new["card"]) or obj.has("moving"):
			table.field[dp][dz] = mem_new
			changed = true
		_field_detached.erase("%d:%d" % [dp, dz])
	var old_obj: Dictionary = table.field[sp][sz]
	var new_obj: Dictionary = table.field[dp][dz]
	_ctl_dbg = "ctl vis old=%s new=%s%s fixed=%s" % [
			str(int(old_obj["card"])) if not old_obj.is_empty() else "-",
			str(int(new_obj["card"])) if not new_obj.is_empty() else "-",
			"(moving)" if new_obj.has("moving") else "", str(changed)]
	print("[diag] ", _ctl_dbg)
	return changed


func _place_special(event: Dictionary) -> void:
	# 0x405d10 paso 3: el objeto pasa al instante de su origen a la zona (tipo 4).
	var a: int = event.get("a", 0)
	var p: int = event["p"]
	var source := a & 15
	var index := (a >> 4) & 15
	# 405d10/405fd0: desde el cementerio, el bit bajo de ese índice selecciona la pila.
	var origin = _word_loc(int(event["source_word"])) if event.has("source_word") else [
		index & 1 if source == DuelMem.LOC_GRAVE else p, source, 1 if source == DuelMem.LOC_GRAVE else index]
	var obj := table.take(_duel_ref, origin[0], origin[1], origin[2])
	obj["card"] = int(event.get("card", obj.get("card", -1)))
	obj["face"] = (a & 0x100) != 0
	obj["defense"] = (a & 0x200) != 0
	# Conserva el dueño de la entrada aunque la carta salga del cementerio del rival.
	obj["owner"] = int(event.get("owner", obj.get("owner", p)))
	table.place(p, (a >> 12) & 15, 0, obj)


func _begin() -> void:
	if pending.is_empty(): return
	# The phase plate animates on its own clock in normal_duel (_ph_intro/_ph_fade), outside this queue.
	# Measured online 2026-12-10 (guest, draw): the plate's own busy test releases at phfade 128 of 256, so
	# the draw's move animation flew while the plate was still fading (phfade 160, 216). The gate holds the
	# card until the plate has actually finished drawing.
	var head: String = String(pending[0].get("mode", ""))
	if head != "phase_native" and head != "portrait_native" and phase_gate_fn.is_valid() and bool(phase_gate_fn.call()):
		_gate_held = true
		return
	_gate_held = false
	active = pending.pop_front()
	if active.has("standing_hide"): _standing_hides.erase(active["standing_hide"])
	frame = 0
	if net_skip_voice_wait and bool(active.get("wait_voice", false)):
		# Online: do not freeze the duel for the whole voice clip, keep a short beat.
		active["wait_voice"] = false
		active["frames"] = mini(int(active.get("frames", 1)), ONLINE_VOICE_FRAMES)
	_begin_objects()
	if active["mode"] == "sacrifice_release":
		if _sacrifice.has(active["key"]): _sacrifice[active["key"]]["release"] = true
	var mode: String = active["mode"]
	if mode in ["next_turn", "banner"]:
		_lp_number.clear()
	var kind: String = active.get("kind", "")
	# La invocacion especial del motor (0x71) coloca el objeto al terminar el efecto (40d840 -> 41d160): mientras
	# dura, la zona esta oculta y no hay carta que dibujar, asi que la carta no aparece hasta el ultimo fotograma.
	# Se coloca al empezar y se deja de ocultar la zona, igual que hacen las operaciones propias de la remake
	# (native_base_visible). Si el motor vuelve a colocarla al final, coloca la misma carta en la misma zona.
	# Ficha diferida (defer_object): el motor la coloca en su paso siguiente, asi que la zona esta oculta y la mesa
	# vacia mientras dura el efecto. Se coloca al empezar, igual que la invocacion especial del motor.
	if mode in ["summon", "special"] and kind == "token" and active.get("defer_object", false) and _duel_ref != null:
		var tz := clampi(int(active.get("zone", 0)), 0, 10)
		var tp := int(active.get("p", 0))
		var tobj := DuelCardTable.memory_zone(_duel_ref, tp, tz)
		if tobj.is_empty():
			tobj = {"card": int(active.get("card", 0)), "face": int(active.get("face", 1)) != 0, "defense": int(active.get("pos", 0)) != 0, "owner": tp}
		table.place(tp, tz, 0, tobj)
		active["hide"] = []
	# "special_by_id" (special_summon_by_id): the card is already written into the zone in memory and there is no
	# pile entry to take it from, so the object is placed at the start of the effect from memory - the same shape
	# as the deferred token above. Without it the zone draws nothing until the table sync queued behind the
	# animation, which is the 7-frame hole measured at frames 0-6.
	# present() overwrites "kind" with its mode argument, so the discriminator is a data flag, not a kind.
	if mode == "special" and bool(active.get("special_by_id", false)) and _duel_ref != null and not active.get("object_placed", false):
		var bz := clampi(int(active.get("zone", 0)), 0, 10)
		var bp := int(active.get("p", 0))
		var bobj := DuelCardTable.memory_zone(_duel_ref, bp, bz)
		if bobj.is_empty():
			var bflags := int(active.get("flags", 0))
			bobj = {"card": int(active.get("card", 0)), "face": (bflags & 2) != 0, "defense": (bflags & 1) != 0, "owner": bp}
		table.place(bp, bz, 0, bobj)
		active["object_placed"] = true
		# ARRIVAL (2026-12-15): the hide is NOT cleared here. The object is placed so the zone has something to hand
		# over to, but the "special" effect draws the card itself for the whole animation and the resting card must
		# not be drawn underneath it. Releasing the hide here is what made a by_id summon show a static card with
		# the effect playing over it (measured by_id hidden_frames=0 before this change).
	if mode == "special" and kind == "special_summon" and _duel_ref != null and not active.get("object_placed", false):
		_place_special(active)
		active["object_placed"] = true
		active["hide"] = []
	# Y40d6c0 / Ka40d8f0 avanzan el retrato en su tick de creación.
	# Y443640 lo hace también tras el paso 2 del volteo 4040f0.
	if kind == "hand_set" or (game == "yugi" and mode == "phase_native") \
			or (mode == "portrait_native" and (
				(game in ["yugi", "kaiba"] and kind == "reaction_lp")
				or (game == "yugi" and kind == "reaction_flip"))):
		frame = 1
	# 5bc700 consume el buzon antes de44dd00->45d040. La carta creada por
	# 40cdb0 recibe418b60 (+32) en esa misma vuelta, antes del primer dibujo.
	# Los eventos del adaptador ya llegan despues de avanzar el reloj visual.
	if game == "joey" and mode == "move" and active.get("native_silent", false) and not active.get("instant", false):
		frame = 1
	if mode == "joey_summon" and DisplayServer.get_name() != "headless":
		var snapshot: Texture2D = preload("res://core/native_snapshot.gd").capture(get_viewport())
		if snapshot != null: active["snapshot"] = snapshot
	played[mode] = played.get(mode, 0) + 1
	if mode == "lp_total": displayed_lp[active["p"]] = active["from"]
	# FUN_0040ccf0 -> FUN_0045d840(-dano, zona, 1): el numero del objeto de LP de cada jugador
	# se queda sobre la carta del combate; el comando de LP (0x404270) no lo mueve mientras esta
	# retenido (+0x30) y lo descuenta alli mismo.
	if mode == "battle_result" and active.has("damage"):
		active["draw_damage"] = false # El objeto de LP conserva las cifras entre comandos.
		for side in 2:
			if int(active["damage"][side]) == 0: continue
			var z: int = active["source_zone"] if side == active["p"] else active["target_zone"]
			if active.get("native_impact", false) and (int(active["result_flags"][side]) & 0x18) != 0: z = -1
			# 40ccf0/40cf20: el segundo daño se coloca en el lado real del objetivo (+20).
			var recipient: int = active["defender"] if game != "joey" and side != active["p"] else side
			_lp_number[recipient] = {"zone": -1 if int(active["target_zone"]) == -1 else z,
				"amount": -int(active["damage"][side]), "start": visual_tick + (32 if active.get("reflection", false) else 0)}
	var settled := false
	if mode == "lp_total":
		active["number_zone"] = _lp_number.get(active["p"], {}).get("zone", -1)
		settled = _lp_number.has(active["p"])
		# Sin cifra retenida pero con combate a la vista (llego antes, o un clear
		# se la llevo): la cantidad se ancla a la carta del combate igualmente en
		# vez de caer a la posicion del jugador como si fuera un ataque directo.
		var battle_zone := _battle_damage_zone(active["p"])
		if battle_zone != -2:
			active["number_zone"] = battle_zone
		active["settled"] = settled
		# 45d840 conserva el popup retenido del combate; 45d750 cuenta el daño
		# completo aunque los LP lleguen a cero antes de terminar el descuento.
		active["remaining_amount"] = int(_lp_number[active["p"]]["amount"]) if settled else int(active.get("amount", int(active["to"]) - int(active["from"])))
		# 45d750 solo descuenta cuando +0x34 (+8 por tick desde que se fija la cifra) llega a
		# 0x100: la cifra del combate ya lleva ese tiempo a la vista y empieza a contar en el acto.
		var delay := int(active.get("count_delay", 32))
		if settled and not active.has("count_delay"): delay = clampi(32 - (visual_tick - int(_lp_number[active["p"]].get("start", visual_tick))), 0, 32)
		active["count_delay"] = delay
		active["frames"] = delay + lp_ticks(absi(int(active["remaining_amount"])))
		_lp_number.erase(active["p"])
	var sound: String = {"move": "card_move", "flip": "card_open", "change_position": "card_move", "shuffle": "card_move", "summon": "card_open", "set": "card_move", "special": "reborn", "destroy_effect": "card_normal_brake", "explosion": "card_attacked_brake", "card_effect": "magic_active", "attack": "attack", "chain": "chain", "coin": "coin", "dice": "dice", "next_turn": "turn_change", "banner": "start", "exodia": "exodia_a", "fusion": "fusion1"}.get(mode, "")
	if mode == "fusion" and game == "kaiba": sound = "" # Sin fusion1 en 43f2c0.
	if mode == "set": sound = "" # Y43e280/Ka43e9b0: el constructor no reproduce audio.
	# Cotejo por valores (30-10-2026): al invocar (0x6f) los tres juegos solo piden card_move (el
	# vuelo desde la mano), y en Yugi el ataque directo (0x34, 402b30) pide attack.wav 12 ticks
	# despues de empezar; el ataque a un monstruo (0x33), al empezar.
	if mode == "summon": sound = "" # Joey igual (mismo cotejo)
	# 4062b0 (0x7f) -> 4077f0: el cambio de posicion pide card_open, no card_move.
	if mode == "change_position" and game in ["yugi", "kaiba"]: sound = "card_open"
	# 0x84 (equipar): solo equip.wav al llegar (43a970), sin card_move al empezar el vuelo.
	if mode == "move" and active.get("kind", "") == "cmd84" and game in ["yugi", "kaiba"]: sound = ""
	if mode == "attack" and game == "yugi" and active.get("kind", "") == "cmd34":
		sound = ""
		active["sounds"] = [[12, "yugi/voice/internal/attack.wav"]]
	if mode == "move" and int(active.get("frames", 0)) == 0: sound = "" # Sin objeto que mover.
	if mode == "move" and active.get("instant", false): sound = "" # 414810 no suena.
	if mode == "exodia" and game == "joey": sound = "" # Jo453b60 no pide exodia_a.
	if mode == "lp_total": sound = "" if settled else "life_up" if active["to"] > active["from"] else "damage"
	if mode == "battle_result" and active.has("damage"):
		# 40ccf0, estado7: damage.wav tambien suena con flags&6 aunque no se pierdan LP.
		# Con reflejo, el impacto espera los32 ticks del estado6 antes de la sacudida.
		var hit: bool = not active.get("shake_cards", []).is_empty()
		var damage := int(active["damage"][0]) != 0 or int(active["damage"][1]) != 0
		if hit or damage:
			active["sounds"] = [[32 if active.get("reflection", false) else 0, "%s/voice/internal/damage.wav" % game]]
	if mode == "banner":
		_shade_on = true
		# Joey 451b80 (fin) prepara el sombreado de 5f3400 igual que 4516a0 (inicio): el cartel
		# espera a que se abra desde el centro (cotejo del duelo normal, 26-10-2026).
		# Yugi 43d740 enciende el sombreado 5af884 igual que Kaiba 43ded0 (cotejo del duelo de Yugi,
		# 28-10-2026: sin el, el rotulo de inicio terminaba 16 ticks antes).
		var op := int(active.get("op", 0))
		# Kaiba 43e010 prepara el mismo fundido antes del cartel final de la demo.
		if (op == 0x14 and game in ["yugi", "kaiba", "joey"]) or (op == 0x04 and (game == "joey" or _is_kaiba_demo())):
			_start_banner_shade = true
			# 44dd00 llama486290 despues de crear el objeto: captura y primer paso16.
			_tick_shade()
		if game in ["yugi", "kaiba"] and int(active.get("op", 0)) == 0x14: sound = ""
		if int(active.get("op", 0)) == 0x04:
			# 0x43d810: con el sombreado suena 0x20000008 (j_win, resultado 0) o 0x20000009 (j_lose).
			sound = ""
			# Kaiba y Joey: m_win / m_lose (ids 0xa/0xb y 9/0xa de sus tablas).
			var win := int(active.get("args", [0])[0]) == 0
			var track := ("j_win" if win else "j_lose") if game == "yugi" else ("m_win" if win else "m_lose")
			Audio.play_music("%s/voice/stream/%s.wav" % [game, track], false)
	if active.get("native_silent", false): sound = ""
	if sound != "": Audio.play_sfx("%s/voice/internal/%s.wav" % [game, sound])
	if active.get("sound_file", "") != "": Audio.play_sfx("%s/voice/internal/%s.wav" % [game, active["sound_file"]])
	if mode == "music" and _restore_music == "":
		Audio.play_music(active["music"])
	if active.get("music_once", "") != "": Audio.play_music(active["music_once"], false)
	if mode in ["summon_portrait", "blueeyes_portrait", "gofu_portrait"]:
		_restore_music = Audio.music_path()
		Audio.play_music(active["sound"])
	elif active.get("sound", "") != "": Audio.play_sfx(active["sound"])
	_render_frame()

## Archivo de voice/internal de una voz que el nucleo (el de Yugi) pide con su id de la tabla
## 0x5ad3d0. Solo para los sitios comprobados en el ejecutable de cada juego (ver "voice").
func voice_file(id: int) -> String:
	var n := (id & 0xffff) - 0x1e
	if n < 0: return ""
	match game:
		"yugi": return "yugi_%02d" % (n + 1)
		"kaiba": return "ka%02d" % (n + 1)
		"joey": return "joey_%02d" % (n + 1)
	return ""

func _finish_music() -> void:
	if active.get("mode", "") == "joey_summon" and _duel_ref != null:
		Audio.play_music(load("res://scenes/duel/duel_music.gd").path(game, _duel_ref.game_mode if _duel_ref.game_mode != 0 else Game.duel_mode, [displayed_lp[0], displayed_lp[1]]))
	if active.get("mode", "") in ["summon_portrait", "blueeyes_portrait", "gofu_portrait"]:
		Audio.stop_music()
		if _restore_music != "": Audio.play_music(_restore_music)
	_restore_music = ""

func _clear() -> void:
	_deck_draw_sprite = null
	for node in get_children(): node.free()
	_blend_ghosts.clear()
	_snap_dirty = true

func _asset(name: String, center: Vector2, scale_factor: float = 1.0, alpha: float = 1.0, rotation_value: float = 0.0, folder: String = "effect") -> Sprite2D:
	var path := "%s/duel/%s/%s.png" % [game, folder, name]
	var texture := Assets.texture(path)
	if texture == null: return null
	var sprite := Sprite2D.new()
	sprite.texture = texture
	# Solo el humo de la explosion y el nombre de la fase se funden entre ticks (_interpolate):
	# en hojas de fotogramas (moneda, dado) y cifras de dano el fundido dejaba dobles.
	if folder == "phase_name" or name.begins_with("expl"): sprite.set_meta("crossfade", true)
	# Las espadas nativas impares evitan suavizar texeles vecinos al centrarse.
	# El ataque de Exodia conserva los texeles de la bola al ampliarla (43c423).
	if name in ["atk_icon", "atk_icon2"] or (folder == "exodia" and name == "exo_ball"):
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = center
	sprite.scale = Vector2.ONE * maxf(0.001, scale_factor)
	sprite.modulate.a = clampf(alpha, 0, 1)
	sprite.rotation = rotation_value
	add_child(sprite)
	return sprite

func _card(id: int, pos: Vector2, face: bool, size: Vector2 = SIZE, angle: float = 0.0) -> Sprite2D:
	var sprite := Sprite2D.new()
	var is_mini := size.x <= 60.0
	sprite.texture = CardDB.card_texture(id, is_mini) if face and id >= 0 else Assets.texture("common/mini/card_ura.png" if is_mini else "common/card/card_ura.png")
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if sprite.texture == null:
		sprite.free()
		return null
	sprite.position = pos
	sprite.scale = size / sprite.texture.get_size()
	sprite.rotation = angle
	add_child(sprite)
	return sprite

## cos_fx sampled between two table entries, for the sub-tick draw above. At a whole angle it
## returns exactly cos_fx(angle), so a whole tick draws what the integer formula draws.
static func _cos_fx_sub(angle: float) -> int:
	return DuelVisualMath.cos_fx_sub(angle)


static func _rotation_between(source: float, target: float, counter: int) -> float:
	var src := roundi(source * 512 / TAU) & 511
	var dst := roundi(target * 512 / TAU) & 511
	if src == dst: return dst * TAU / 512.0
	var offset := counter if (src ^ dst) == 256 else counter / 2 if ((dst - src) & 511) <= 256 else -(counter / 2)
	return ((src + offset) & 511) * TAU / 512.0

func _render_frame() -> void:
	_render()
	_render_pick_mark()
	_draw_pointer = pointer
	if not NativeClock.interpolate: return
	_draw_game_tick = Game.native_tick
	if visual_tick != _snap_tick:
		_snap_prev = _snap_cur
		_snap_tick = visual_tick
	_snap_cur = _snapshot()
	_snap_pairs = _pairs(_snap_prev, _snap_cur)
	_snap_dirty = false
	_interpolate()


## Quien avanza la presentacion por ticks enteros (repeticiones, demostraciones, lecciones) la
## dibuja entre ticks con su propio reloj: `fraction` es lo que le queda hasta el siguiente.
func show_between(fraction: float) -> void:
	_visual_clock = clampf(fraction, 0.0, 0.999999)
	_draw_between_ticks()


func _draw_between_ticks() -> void:
	if not NativeClock.interpolate: return
	# La opacidad del sombreado y el shader del rótulo se calculan en el dibujo.
	if _snap_dirty or _snap_tick != visual_tick or _shade_shown[0] != _shade_shown[1] \
			or (_battle["state"] == 3 and pointer != _draw_pointer):
		_render_frame()
	elif game != "joey" and _draw_game_tick != Game.native_tick \
			and (active.get("mode", "") == "portrait_native" \
				or overlays.any(func(overlay): return overlay["event"].get("mode", "") == "portrait_native")):
		# El reloj global puede avanzar entre dos ticks del duelo.
		_render_frame()
	elif active.get("mode", "") == "battle_result":
		# The battle result draws the reflection crop, the shake and the damage digits from the tick; rebuilt with the
		# fraction so they advance on every drawn frame.
		_render_frame()
	elif active.get("mode", "") == "summon":
		# The summon is rebuilt with the tick's fraction (frac) so the card grows and the rainbow reveals on every drawn
		# frame instead of only when the tick changes.
		_render_frame()
	elif active.get("mode", "") == "next_turn":
		# El rotulo de turno ES un poligono: su forma no viaja en la instantanea que _interpolate
		# mueve, asi que entre ticks se quedaba igual y saltaba en el siguiente. Se reconstruye con
		# la fraccion del reloj (render_sub) para que la forma avance en cada fotograma dibujado.
		_render_frame()
	else:
		_interpolate()


## Lo que le queda hasta el siguiente tick (visual_tick).
func between() -> float:
	return _visual_clock


func _snapshot() -> Array:
	var out := []
	_snapshot_children(self, out)
	return out


## Sprites y poligonos (carta girada de los retratos, destellos, mascaras); los sprites dentro
## de una mascara (destellos del retrato) van en coordenadas de la mascara.
func _snapshot_children(parent: Node, out: Array) -> void:
	for node in parent.get_children():
		if node is Sprite2D:
			# Una region es otra pieza: los trozos de una carta rota comparten textura. Una pieza
			# animada por fotogramas (marcas de cadena) lleva su propia clave: su textura cambia
			# cada tick y otra igual, un tick mas joven, la heredaria.
			var piece: Variant = node.texture
			if node.has_meta("blend_key"): piece = node.get_meta("blend_key")
			elif node.region_enabled: piece = [node.texture, node.region_rect]
			# [6]: lo necesario para volver a dibujarla mientras se desvanece (_fade_out).
			out.append([node, piece, node.position, node.scale, node.rotation, node.modulate.a,
					{"texture": node.texture, "hframes": node.hframes, "vframes": node.vframes, "frame": node.frame,
					"region_enabled": node.region_enabled, "region_rect": node.region_rect,
					"centered": node.centered, "offset": node.offset, "flip_h": node.flip_h, "flip_v": node.flip_v,
					"material": node.material, "modulate": node.modulate, "self_modulate": node.self_modulate,
					"texture_filter": node.texture_filter, "z_index": node.z_index, "top": parent == self,
					"crossfade": node.has_meta("crossfade"),
					"index": node.get_index()}])
		elif node is Polygon2D:
			out.append([node, ["polygon", node.texture, node.polygon.size()], node.position, node.polygon, node.color])
			_snapshot_children(node, out)


## Dibuja el tick anterior mezclado hacia el actual (un tick de retraso, como la interpolacion
## fisica de Godot). Cada sprite se empareja con el del tick anterior de la misma textura que
## estaba mas cerca, sin repetir: el orden de los sprites cambia cuando una carta se destruye o
## llega al cementerio, y emparejar por orden deslizaba una carta hasta la zona de otra.
## Lo que no tiene pareja y lleva la marca "crossfade" (humo y nombre de fase, ver _asset) se
## funde: lo nuevo entra desde transparente y lo que ya no esta sale
## desde como estaba. Sin esto los fotogramas sueltos (humo de la explosion expl3..7, destellos)
## cambiaban de golpe a 30 Hz y, al juntarse las dos copias del nombre de la fase, una
## desaparecia y la otra quedaba a medio fundido durante un fotograma.
func _interpolate() -> void:
	for ghost in _blend_ghosts: ghost.free()
	_blend_ghosts.clear()
	var t := clampf(_visual_clock, 0.0, 1.0)
	if _snap_prev.is_empty():
		return
	var cur := _snap_cur
	var pairs := _snap_pairs
	var paired_prev := {}
	var paired_cur := {}
	for pair in pairs:
		paired_prev[pair[0]] = true
		paired_cur[pair[1]] = true
	# Una pieza que se divide o se junta con su gemela (las dos copias del nombre de la fase)
	# sale o llega desde la posicion de esa gemela; las demas se funden en su sitio.
	for i in cur.size():
		# Solo el primer nivel, como _fade_out: dentro de una mascara (bocas y ojos de los
		# retratos) el fotograma nuevo entraria sin que el anterior saliera y parpadearia.
		if not paired_cur.has(i) and cur[i][0] is Sprite2D and cur[i].size() > 6 and cur[i][6]["top"] and cur[i][6]["crossfade"]:
			var sprite: Sprite2D = cur[i][0]
			var twin := _nearest_twin(cur[i], _snap_prev)
			if not twin.is_empty():
				sprite.position = (twin[2] as Vector2).lerp(cur[i][2], t)
				sprite.scale = (twin[3] as Vector2).lerp(cur[i][3], t)
				sprite.rotation = lerp_angle(twin[4], cur[i][4], t)
			sprite.modulate.a = float(cur[i][5]) * t
	for i in _snap_prev.size():
		if not paired_prev.has(i) and _snap_prev[i].size() > 6:
			_fade_out(_snap_prev[i], 1.0 - t, _nearest_twin(_snap_prev[i], cur), t)
	for pair in pairs:
		var a: Array = _snap_prev[pair[0]]
		var b: Array = cur[pair[1]]
		if b[0] is Polygon2D:
			var polygon: Polygon2D = b[0]
			polygon.position = (a[2] as Vector2).lerp(b[2], t)
			var points := PackedVector2Array()
			for k in (b[3] as PackedVector2Array).size():
				points.append((a[3][k] as Vector2).lerp(b[3][k], t))
			polygon.polygon = points
			polygon.color = (a[4] as Color).lerp(b[4], t)
			continue
		var sprite: Sprite2D = b[0]
		if sprite != _deck_draw_sprite:
			sprite.position = (a[2] as Vector2).lerp(b[2], t)
		sprite.scale = (a[3] as Vector2).lerp(b[3], t)
		sprite.rotation = lerp_angle(a[4], b[4], t)
		sprite.modulate.a = lerpf(a[5], b[5], t)


## Copia del sprite del tick anterior que ya no esta, con su alfa por `weight`. Solo las del
## primer nivel: las de una mascara dependen de un poligono que tambien cambia. _clear la libera.
func _fade_out(entry: Array, weight: float, twin: Array = [], t := 0.0) -> void:
	var props: Dictionary = entry[6]
	if not props["top"] or not props["crossfade"] or weight <= 0.0: return
	var ghost := Sprite2D.new()
	for key in props:
		if key not in ["top", "index", "crossfade"]: ghost.set(key, props[key])
	ghost.position = entry[2] if twin.is_empty() else (entry[2] as Vector2).lerp(twin[2], t)
	ghost.scale = entry[3] if twin.is_empty() else (entry[3] as Vector2).lerp(twin[3], t)
	ghost.rotation = entry[4] if twin.is_empty() else lerp_angle(entry[4], twin[4], t)
	ghost.modulate.a = float(entry[5]) * weight
	add_child(ghost)
	_blend_ghosts.append(ghost)
	move_child(ghost, mini(int(props["index"]), get_child_count() - 1))


## Sprite de `others` con la misma pieza mas cercano a `entry` ([] si no hay).
static func _nearest_twin(entry: Array, others: Array) -> Array:
	var best: Array = []
	var best_distance := INF
	for other: Array in others:
		# La pieza puede ser una textura o una lista [textura, region]: comparar tipos antes, o
		# GDScript corta _interpolate a mitad del fotograma.
		if other.size() < 6 or typeof(other[1]) != typeof(entry[1]) or other[1] != entry[1]: continue
		var distance := (other[2] as Vector2).distance_squared_to(entry[2])
		if distance < best_distance:
			best_distance = distance
			best = other
	return best


## El oscurecido y la franja del inicio cambian 16-32 pasos por tick: sin mezclar, avanzaban
## a saltos de 30 Hz sobre toda la mesa.
func _shown_shade(value: int) -> float:
	if visual_tick != _shade_shown_tick:
		_shade_shown = [_shade_shown[1], value]
		_shade_shown_tick = visual_tick
	_shade_shown[1] = value
	var t := clampf(_visual_clock, 0.0, 1.0)
	if not NativeClock.interpolate or t >= 1.0: return float(value)
	return lerpf(_shade_shown[0], value, t)


## Parejas [indice anterior, indice actual] con la misma textura; cada sprite se usa una vez.
## Ver NativeBlend.pairs.
static func _pairs(prev: Array, cur: Array) -> Array:
	return NativeBlend.pairs(prev, cur)


static func _move_center(from: Vector2, to: Vector2, sub: float) -> Vector2:
	var weight := _cos_fx_sub(minf(sub * 32.0, 256.0) / 2.0 - 128.0)
	return DuelVisualMath.interpolate_fx(from, to, weight)


func _render() -> void:
	_clear()
	# The fraction of the tick already elapsed, for the effect modules that draw between ticks. Same clock as render_sub;
	# a whole tick is 0.0, so a whole tick draws exactly the integer picture.
	var frac: float = 0.0
	if NativeClock.interpolate:
		frac = clampf(_clock, 0.0, 0.999)
	var start_shade_draw := _start_banner_shade or _start_banner_last_draw
	var shade_progress := _shown_shade(_shade_draw_c if start_shade_draw else _shade_c)
	# La ilustracion exterior vive en otro viewport; comparte el estado del dibujo.
	var margin_alpha := 0.5 * shade_progress / 256.0
	if active.get("mode", "") in ["fusion", "exodia"]: margin_alpha = 1.0 - (1.0 - margin_alpha) * 0.5
	background_shade_changed.emit(margin_alpha, shade_progress if start_shade_draw else -1.0)
	if shade_progress > 0:
		var shade := ColorRect.new()
		shade.size = Vector2(800, 600)
		shade.color = Color(0, 0, 0, 0.5 * shade_progress / 256.0)
		if start_shade_draw:
			_start_shade_material.shader = StartShade.shader()
			_start_shade_material.set_shader_parameter("progress", shade_progress)
			shade.material = _start_shade_material
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	if end_banner != "":
		BasicEffects._asset(self, end_banner, Vector2(400, 300))
	_render_chains()
	_render_battle()
	for key in _sacrifice:
		if _sacrifice[key].get("kind", "") == "fusion":
			_render_fusion_mark(_sacrifice[key])
		else:
			_render_sacrifice(_sacrifice[key])
	for overlay in overlays:
		if overlay["event"].get("mode", "") in ["phase_native", "portrait_native"]:
			PortraitEffects.render(self, overlay["event"], overlay["frame"])
		else:
			BasicEffects.render(self, overlay["event"], overlay["frame"])
	_prune_lp_numbers()
	for p in _lp_number:
		var number: Dictionary = _lp_number[p]
		var progress = (visual_tick - int(number["start"])) * 16
		if progress < 0: continue
		var z: int = number["zone"]
		BasicEffects._damage_number(self, number["amount"], zone(p, z) if z >= 0 else zone(p, 7), progress)
	# El comando 0x95 solo espera al efecto de sacrificio, que ya se ha dibujado arriba.
	if active.is_empty() or active["mode"] == "sacrifice_release": return
	if active["mode"] == "multi":
		for sub: Dictionary in active["events"]: BasicEffects.render(self, sub, frame)
		return
	# Sonidos con fotograma propio de los efectos ("sounds": [[fotograma, wav]]), p. ej. fusion.
	if active.has("sounds"): PortraitEffects._timed_sounds(active, frame)
	if active["mode"] == "exodia_hand":
		_render_exodia_hand(frame)
		return
	if SpecialEffects.render(self, active, frame): return
	if BasicEffects.render(self, active, frame, frac): return
	if FieldEffects.render(self, active, frame): return
	if active["mode"] in ["portrait_native", "phase_native", "next_turn", "summon_portrait", "blueeyes_portrait", "gofu_portrait", "joey_summon", "joey_summon_exit"]:
		var before := get_child_count()
		PortraitEffects.render(self, active, frame)
		if active["mode"] == "portrait_native":
			# Retrato de reaccion 0x40f780: prioridad 0xf01 (0x40f80d), por encima del indicador
			# de LP (0x45dc60, 0x180) que dibuja las cifras de dano (capa 100 aqui).
			for i in range(before, get_child_count()):
				var node := get_child(i)
				if node is CanvasItem: (node as CanvasItem).z_index = PORTRAIT_Z
		return
	var mode: String = active["mode"]
	_draw_frac = 0.0
	if NativeClock.interpolate and mode in ANIM_SLOW_MODES:
		_draw_frac = clampf(_clock, 0.0, 0.999)
	var sub: float = float(frame) + _draw_frac
	var t = clampf(sub / active["frames"], 0, 1)
	var center: Vector2 = active.get("center", Vector2.ZERO)
	match mode:
		"zone_marker_joey":
			# 449850: dos marcas contrarrotando con el reloj global de dibujo.
			if frame < 15 and ((frame + 1) & 2) != 0:
				BasicEffects._asset(self, "chinka_mark2", center, 65536, 256, -4 * visual_tick)
				BasicEffects._asset(self, "chinka_mark1", center, 65536, 256, -8 * visual_tick)
		"move":
			var from: Vector2 = active["from_pos"]
			var to: Vector2 = active["to_pos"]
			var size_from: Vector2 = active["from_size"]
			var size_to: Vector2 = active["to_size"]
			if active.get("kind", "") == "cmd84":
				var counter := frame * 8
				var scale_fx := (DuelVisualMath.trunc_div(DuelVisualMath.cos_fx(counter - 128 if counter < 128 else (counter - 128) * 2), 256) + 256) * 64
				var transfer := 0 if counter < 128 else (counter - 128) * 4
				_card(active.get("card", 0), DuelVisualMath.interpolate(from, to, transfer), true, Vector2(200, 290) * scale_fx / 65536.0, PI if (active.get("a", 0) & 1) else 0)
				return
			var angle_from: float = active.get("from_angle", PI if active.get("p", 0) == 1 else 0)
			var angle_to: float = active.get("to_angle", angle_from)
			var counter := roundi(minf(sub * 32.0, 256.0))
			var face: bool = not active.get("hidden", false)
			var squeeze := 1.0
			if active.has("face_from"):
				# 410030: con cara distinta en origen y destino, +0x48 = contador (hacia boca
				# arriba) o 0x100 - contador; 410ca0 dibuja el dorso por debajo de 0x80 y estrecha
				# la carta en horizontal por T[+0x48].
				var flip = counter if bool(active["face_to"]) else 0x100 - counter
				if bool(active["face_from"]) == bool(active["face_to"]): flip = 0x100 if bool(active["face_to"]) else 0
				face = flip >= 0x80
				if bool(active["face_from"]) != bool(active["face_to"]):
					squeeze = absf(DuelVisualMath.cos_fx(flip) / 65536.0)
			var moving = _card(active.get("card", 0), _move_center(from, to, sub), face, size_from.lerp(size_to, t), _rotation_between(angle_from, angle_to, counter))
			if moving:
				moving.z_index = 20
				if active.get("kind", "") == "draw" or active.get("deck_draw", false):
					_deck_draw_sprite = moving
				moving.scale.x *= maxf(squeeze, 0.001)
		"zone_swap":
			var from: Vector2 = active["from_pos"]
			var to: Vector2 = active["to_pos"]
			for i in 2:
				var card: Dictionary = active["cards"][i]
				var weight := DuelVisualMath.cos_fx(frame * 16 - 128)
				var pos := DuelVisualMath.interpolate_fx(from, to, weight) if i == 0 else DuelVisualMath.interpolate_fx(to, from, weight)
				_card(card["id"], pos, (card["flags"] & 2) != 0, SIZE, (PI if card["p"] == 1 else 0) + (PI / 2 if (card["flags"] & 1) else 0))
		"flip", "change_position":
			if active.has("native_turn"):
				var turn: Dictionary = active.native_turn
				DuelCardTable.field_turn_at(turn, frame)
				var phase: int = int(turn.face_phase)
				var folded := 256 - phase if phase > 128 else phase
				var card := _card(active.card, center, phase >= 128, SIZE, int(turn.angle) * TAU / 512.0)
				if card: card.scale.x *= float(DuelVisualMath.cos_fx(folded)) / 65536.0
				return
			var flags: int = active["flags"]
			var angle := PI / 2 if (flags & 1) else 0.0
			if active.get("p", 0) == 1: angle += PI
			if mode == "change_position":
				_card(active["card"], center, (flags & 2) != 0 or active.get("b", 0) != 0, SIZE, _rotation_between(angle, angle + (PI / 2 if (flags & 1) == 0 else -PI / 2), roundi(sub * 32.0)))
			else:
				var sprite = _card(active["card"], center, ((flags & 2) != 0) if t < 0.5 else ((flags & 2) == 0), SIZE, angle)
				if sprite: sprite.scale.x *= absf(_cos_fx_sub(minf(sub * 32.0, 256.0))) / 65536.0
		"card_blink":
			_draw_card_blink(active, 0x100 - frame * 16)
		"chain_disable":
			_asset("cha_mukou%d" % ((frame / 2) % 6 + 1), center, 1.0, 1.0, PI / 2 if active.get("defense", 0) else 0.0, "chain")
		"lp_total":
			_draw_lp_amount(active["p"], int(active["remaining_amount"]))

## FUN_0045d890 (primer bloque): la cantidad pendiente del cambio de LP (+0x28) sobre la
## ubicacion 5, posicion 2 del jugador (0x442130), con damage00 (resta, cuadro 6 de
## duel/font/number.txt) o damage01 (suma, cuadro 7): 12 glifos de 16 x 40, signo + (10) o - (11)
## a la izquierda; centrada en x y en y; va bajando con los LP (FUN_0045d750) hasta 0.
## Tras un combate se queda sobre la carta (zona retenida en _lp_number).
func _draw_lp_amount(p: int, amount: int) -> void:
	if amount == 0:
		return
	# FUN_00460790 con +0x34 * 2 (+0x34 sube 8 por fotograma hasta 0x100): rebote de las cifras;
	# si viene del combate ya ha rebotado y se dibuja quieto.
	var z: int = active.get("number_zone", -1)
	var center := zone(p, z) if z >= 0 else zone(p, 7)
	BasicEffects._damage_number(self, amount, center, 512 if active.get("settled", false) else frame * 16)

func _render_chains() -> void:
	for n in _chain:
		_draw_chain(_chain[n], int(_chain[n]["counter"]))


## 415150: +4 por tick hasta 0x80 (entrada) y ahi se queda; suelto, sigue hasta 0xc0 y muere.
func _tick_chains() -> void:
	for n in _chain.keys():
		var c: Dictionary = _chain[n]
		if c["released"] or int(c["counter"]) < 0x80: c["counter"] = int(c["counter"]) + 4
		if int(c["counter"]) >= 0xc0: _chain.erase(n)


## 410ca0, estado 1: con el bit 5 del contador, copia de la carta sumando luz (vtable +0xac,
## alfa 0x40) y el marco card_waku (#s propio, #s2 del rival; tumbado en defensa).
func _draw_card_blink(e: Dictionary, counter: int) -> void:
	if counter <= 0 or ((counter >> 5) & 1) == 0: return
	var p: int = e["p"]
	var z: int = e["zone"]
	var obj: Dictionary = table.field[p][z]
	if obj.is_empty() or int(obj.get("card", -1)) < 0: return
	var center := zone(p, z)
	var defense = z < 5 and bool(obj.get("defense", false))
	var angle := (PI / 2 if defense else 0.0) + (PI if p == 1 else 0.0)
	var copy = _card(int(obj["card"]), center, bool(obj.get("face", true)), SIZE, angle)
	if copy:
		copy.modulate.a = 64.0 / 255.0
		BasicEffects._additive(copy)
	var owner := int(obj.get("owner", p)) & 1
	var frame_sprite := _asset("card_waku#s2" if owner != 0 else "card_waku#s", center, 1, 1,
			PI / 2 if defense else 0.0, "card")
	if frame_sprite: frame_sprite.z_index = 1


## 464b90: alguna marca de material soltada que aun no ha terminado.
func _markers_busy() -> bool:
	for m in _sacrifice.values():
		if m.get("kind", "") == "fusion" and m["release"]: return true
	return false


## 415130: algun eslabon vivo entrando (contador != 0x80) o saliendo (suelto).
func _chains_busy() -> bool:
	for c in _chain.values():
		if c["released"] or int(c["counter"]) != 0x80: return true
	return false

func _draw_chain(entry: Dictionary, counter: int) -> void:
	if counter == 0: return # 415280 no dibuja en contador0.
	# 415220 -> 442740 (Kaiba): la posición de la mano o pila se consulta al dibujar.
	var p: int = entry["p"]
	var loc: int = entry["location"]
	var center := zone(p, loc) if loc < 11 else packed_position((loc << 1) | p, _duel_ref)
	if loc == 11 and _duel_ref.m.u8(DuelMem.pl(p) + 2) == 0:
		center = Vector2(525, 600 if p == 0 else 0)
	var tick := counter / 4 if counter <= 128 else (counter - 128) / 4
	var index := mini(tick, 25) if counter <= 128 else maxi(1, 15 - tick)
	var asset := "cha_ani_?%02d" % index if index <= 15 else "cha_hyou_?%d" % (index - 15) if index < 25 else "cha_ani_?15"
	var marker := _asset(asset, center + Vector2(0, -16), 1, 1, 0, "chain")
	if marker: marker.set_meta("blend_key", ["chain", entry.get("number", 0), 0])
	var reveal := maxi(0, tick - 16) if counter <= 128 else 16 - tick
	var number := _asset("chain_font", center + Vector2(0, 16), (32 - reveal) / 16.0, clampf((reveal << 4) / 255.0, 0, 1), 0, "chain")
	if number:
		number.set_meta("blend_key", ["chain", entry.get("number", 0), 1])
		number.hframes = 10
		number.frame = clampi(entry.get("number", 0), 0, 9)
