class_name Duel
extends DuelCmds
## Motor de duelo: preparacion de la partida y ejecucion de comandos.
##
## Uso para reproducir una repeticion:
##     var duel := Duel.create(data_dir)
##     duel.start_replay(Ydr.load_file(ruta))
##     duel.run_until_idle()

const DeckCodeLib = preload("res://core/deck_code.gd")
const IMAGE_FILE := "common/duel/yugi_image.bin"

## DAT_005af770 / DAT_005af774: opciones y semilla de la partida (cabecera del .ydr).
var options := 0
var seed := 0

## Test visibility: the image file this duel ACTUALLY loaded. create() falls back to IMAGE_FILE
## when the per-game image is missing, so rules_game alone cannot prove which engine is running.
var loaded_image_path := ""

## Texto del rechazo cuando un mazo no se puede cargar; vacio = el duelo empezo.
##
## Un duelo sin cartas no es lo que nadie quiso, y hasta hoy se llegaba a el por dos caminos
## silenciosos: un dike que nombra cartas que el paquete no trae (abajo, _load_deck) y un dike
## que llega vacio desde el guardado. En los dos casos la partida arrancaba con las pilas a
## cero y el jugador leia una derrota sobre un tablero vacio. Ahora NO arranca: este texto es
## lo que el jugador lee (normal_duel.gd _show_deck_refusal), con el nombre de la carta.
var deck_refusal := ""
## De QUIEN era el mazo que no se pudo cargar: 0 = el mio, 1 = el del rival, -1 = ninguno. El motivo
## solo no basta: la frase que se le ensena al jugador no es la misma si el que falla es el suyo
## (se arregla en el editor) que si es el del rival (no se arregla desde este telefono).
var deck_refusal_player := -1


func hand_face_up(p: int) -> bool:
	return f5450e0(p) != 0


## Carga tablas de cartas e imagen de datos. Devuelve null si falta algo en data/.
static func create(data_dir: String, game_id: String = "yugi") -> Duel:
	if game_id not in ["yugi", "kaiba", "joey"]:
		push_error("Version de duelo desconocida: " + game_id)
		return null
	if game_id == "joey":
		return load("res://scenes/duel/joey_presentation_adapter.gd").create_native(data_dir)
	var tables := CardTables.new()
	if not tables.load_from(data_dir):
		return null
	var image_path := data_dir.path_join("common/duel/kaiba_image.bin") if game_id == "kaiba" else data_dir.path_join(IMAGE_FILE)
	if not FileAccess.file_exists(image_path):
		image_path = data_dir.path_join(IMAGE_FILE)
		if not FileAccess.file_exists(image_path):
			image_path = data_dir.path_join("common/duel/kaiba_image.bin")
	var image := FileAccess.get_file_as_bytes(image_path)
	if image.is_empty():
		return null
	var duel := Duel.new(tables)
	duel.rules_game = game_id
	duel.native_version = 100
	if not duel.m.load_image(image):
		return null
	duel.loaded_image_path = image_path
	return duel


## Prepara una repeticion como el original (0x4371a0 -> 0x4388b0): mazos, opciones y semilla
## de la cabecera, modo repeticion y barajado inicial.
func start_replay(replay: Ydr) -> void:
	game_mode = GAME_REPLAY
	native_version = replay.duel_version
	options = replay.options
	seed = replay.seed
	for p in 2:
		_load_deck(p, replay.decks[p])
	_incoming = replay.commands.duplicate()
	_incoming_pos = 0
	f5418a0(options, seed)


## Prepara una partida normal con los mismos mazos, opciones y semilla que el original.
## Todavia requiere completar las rutinas de efectos y decisiones marcadas sin portar.
## Duelo en red (D17, juego 3 de 5418a0): como start_normal, con el bit 8 de a16180 puesto por
## 539a60 y `transport` como `net`. Los dos lados usan la misma semilla (f005 de la sala) y se
## ven a si mismos como jugador 0; `decks[1]` es el mazo que mando el rival con f004.
func start_network(decks: Array[Dictionary], opts: int, rand_seed: int, transport: Object) -> void:
	net = transport
	start_normal(decks, opts, rand_seed, GAME_NETWORK)


func start_normal(decks: Array[Dictionary], opts: int, rand_seed: int, mode := GAME_NORMAL) -> void:
	assert(decks.size() == 2, "La partida necesita dos mazos")
	game_mode = mode
	native_version = 100
	options = opts
	seed = rand_seed
	_incoming.clear()
	_incoming_pos = 0
	recorded.clear()
	events.clear()
	headless_detached.clear()
	mismatches.clear()
	unported_calls.clear()
	ui_pending.clear()
	_ui_answer = -1
	dialog_open = {}
	list_open = {}
	executed = 0
	deck_refusal = ""
	deck_refusal_player = -1
	for p in 2:
		var refusal := _load_deck(p, decks[p])
		if refusal != "" and deck_refusal == "":
			deck_refusal = refusal
			deck_refusal_player = p
	if deck_refusal != "":
		# El unico comportamiento nuevo: con un mazo que no se puede cargar el duelo no
		# empieza (f5418a0 no se llama). Un mazo legal recorre las mismas lineas de antes.
		_record_deck_refusal(deck_refusal)
		return
	f5418a0(options, seed)


## Escenario de prueba (herramienta de desarrollo, no existe en el original): se aplica justo
## despues de start_normal(), antes del reparto. `hands[p]` son ids de carta que se suben al
## tope del mazo ya barajado en orden de robo (las cinco primeras forman la mano inicial y la
## sexta es el primer robo). `field[p]` son {"card": id, "zone": z, "c": c} que se colocan
## con el comando 0xf4 de los guiones de tutorial (FUN_00403760, sin grabarlo): zona 0-4
## monstruo con posicion c % 10 (0 ataque, 1 defensa) y boca abajo si c >= 10; zona 5-9
## magia/trampa boca abajo si c != 0; 10 magia de campo. Devuelve los avisos (cartas que no
## estaban en el mazo, etc.).
func apply_scenario(scenario: Dictionary) -> PackedStringArray:
	var warnings: PackedStringArray = []
	var hands: Array = scenario.get("hands", [])
	for p in mini(hands.size(), 2):
		var deck := DuelMem.pl(p) + DuelMem.P_DECK
		var count := m.u8(DuelMem.pl(p) + DuelMem.P_DECK_N)
		var top := 0
		for wanted in hands[p]:
			var found := -1
			for k in range(top, count):
				if cards.id_of(m.u16(deck + k * 4) & 0xfff) == int(wanted):
					found = k
					break
			if found < 0:
				warnings.append("jugador %d: la carta 0x%x no esta en el mazo" % [p, int(wanted)])
				continue
			var a := m.u32(deck + top * 4)
			m.set_u32(deck + top * 4, m.u32(deck + found * 4))
			m.set_u32(deck + found * 4, a)
			top += 1
		# `top[p]`: cartas que se roban despues de la mano inicial (posiciones 5, 6, ... del mazo), en ese orden.
		var tops: Array = scenario.get("top", [])
		if p < tops.size() and not (tops[p] as Array).is_empty():
			var hand_n := top
			var target := maxi(5, hand_n)
			for wanted in tops[p]:
				if target >= count:
					break
				var found_t := -1
				for k in range(hand_n, count):
					if k >= 5 and k < target:
						continue
					if cards.id_of(m.u16(deck + k * 4) & 0xfff) == int(wanted):
						found_t = k
						break
				if found_t < 0:
					warnings.append("jugador %d: la carta 0x%x no esta en el mazo (top)" % [p, int(wanted)])
					continue
				var a_t := m.u32(deck + target * 4)
				m.set_u32(deck + target * 4, m.u32(deck + found_t * 4))
				m.set_u32(deck + found_t * 4, a_t)
				target += 1
			top = target
		# Reservar las cartas del cementerio al fondo antes del reparto. Si la mano no esta
		# fijada, el robo aleatorio podia consumirlas y dejar incompleto el escenario.
		var grave: Array = scenario.get("grave", [])
		var reserved := 0
		if p < grave.size():
			for wanted in grave[p]:
				for k in range(top, count - reserved):
					if cards.id_of(m.u16(deck + k * 4) & 0xfff) != int(wanted): continue
					var end := count - 1 - reserved
					var value := m.u32(deck + end * 4)
					m.set_u32(deck + end * 4, m.u32(deck + k * 4))
					m.set_u32(deck + k * 4, value)
					reserved += 1
					break
	# El reparto empieza con el comando 0x10, que vacia el campo: las cartas se colocan cuando
	# el reparto ha terminado (ver frame()).
	_scenario_field.clear()
	# `grave[p]`: cartas del mazo que van al cementerio tras el reparto con el comando 0x67
	# (FUN_00549550), que busca la entrada por su valor (ver _place_scenario_field).
	_scenario_grave.clear()
	var graves: Array = scenario.get("grave", [])
	for p in mini(graves.size(), 2):
		for wanted in graves[p]:
			_scenario_grave.append(PackedInt32Array([p, int(wanted)]))
	_scenario_lp = scenario.get("lp", []).duplicate()
	var field: Array = scenario.get("field", [])
	for p in mini(field.size(), 2):
		for entry: Dictionary in field[p]:
			# how: 0 = colocar con 0xf4 (sin invocacion, el camino de siempre), 1 = invocar de verdad.
			var how := 1 if str(entry.get("how", "place")) == "summon" else 0
			_scenario_field.append(PackedInt32Array([(p << 15) | 0xf4, int(entry.get("zone", 0)), int(entry["card"]), int(entry.get("c", 0)), how]))
	return warnings


## Comandos 0xf4 del escenario pendientes de colocar tras el reparto.
var _scenario_field: Array[PackedInt32Array] = []
## Monstruos del escenario que se invocan de verdad (how == "summon"), uno por frame.
var _scenario_summon: Array[PackedInt32Array] = []
## Frames the scenario field has waited on the placement gate. Only read by the one diagnostic in
## _place_scenario_field; it changes nothing.
var _scenario_field_frames := 0
const SCENARIO_FIELD_WARN_FRAMES := 120
## LP del escenario que se fijan tras el reparto (el comando 0x10 los pone a 8000).
var _scenario_lp: Array = []
## Cartas [jugador, id] del escenario que pasan del mazo al cementerio tras el reparto.
var _scenario_grave: Array[PackedInt32Array] = []


## Coloca el campo del escenario en cuanto el reparto ha terminado (estado del turno >= 2,
## cola vacia y ningun comando en curso). Los comandos se ejecutan en el flujo normal.
func _place_scenario_field() -> void:
	# DIAGNOSTIC ONLY (no behaviour change). A field entry that is never placed is completely silent today:
	# apply_scenario warns for a hand card it cannot find in the deck and for nothing else, so a rig or a cell sees an
	# empty board with no line saying why. This counts the frames the scenario field spends waiting on the gate and
	# raises ONE printerr at SCENARIO_FIELD_WARN_FRAMES. Nothing is retried, dropped or reordered by it, and this
	# function is reached only from scenario setup (apply_scenario queues, frame() calls it).
	var pending: bool = not (_scenario_field.is_empty() and _scenario_grave.is_empty() and _scenario_lp.is_empty() and _scenario_summon.is_empty())
	if not pending:
		_scenario_field_frames = 0
		return
	if m.u8(0xa16180) < 2 or is_running() or m.u16(DuelMem.QUEUE_COUNT) != 0:
		_scenario_field_frames += 1
		if _scenario_field_frames == SCENARIO_FIELD_WARN_FRAMES and not _scenario_field.is_empty():
			var c0: PackedInt32Array = _scenario_field[0]
			printerr("!! SCENARIO FIELD NOT PLACED after %d frames: card %d was declared for player %d zone %d and is still queued (state 0xa16180=%d running=%s queue=%d). Diagnostic only: nothing was retried or dropped, and %d frames is a report threshold, not a timeout." % [SCENARIO_FIELD_WARN_FRAMES, int(c0[2]), int(c0[0]) >> 15, int(c0[1]), m.u8(0xa16180), str(is_running()), m.u16(DuelMem.QUEUE_COUNT), SCENARIO_FIELD_WARN_FRAMES])
		return
	# Online the state byte reaches 2 before the network deal has run (it waits for the rival's deck), and the deal's
	# command 0x10 then wipes the GY and field just placed. Wait for both opening hands (the deal is finished) first.
	if game_mode == GAME_NETWORK and (m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N) == 0 or m.u8(DuelMem.pl(1) + DuelMem.P_HAND_N) == 0):
		return
	for p in mini(_scenario_lp.size(), 2):
		m.set_u16(DuelMem.pl(p), clampi(int(_scenario_lp[p]), 1, 0xffff))
	_scenario_lp.clear()
	var used := {}
	for g in _scenario_grave:
		var p := g[0]
		var deck := DuelMem.pl(p) + DuelMem.P_DECK
		var found := -1
		for k in m.u8(DuelMem.pl(p) + DuelMem.P_DECK_N):
			if not used.has(p * 256 + k) and cards.id_of(m.u16(deck + k * 4) & 0xfff) == g[1]:
				found = k
				break
		if found < 0:
			push_warning("Escenario: jugador %d: la carta 0x%x no esta en el mazo" % [p, g[1]])
			continue
		used[p * 256 + found] = true
		var entry := m.u32(deck + found * 4)
		# El comando lleva el id de la carta en los 12 bits bajos (el manejador lo pasa a indice).
		var queued := m.u16(DuelMem.QUEUE_COUNT)
		enqueue((p << 15) | 0x67, (entry & 0xf000) | (f401a70(entry & 0xfff) & 0xfff), (entry >> 16) & 0xffff, 0)
		# 0x67 also implements real Deck sends. Exclude only this setup command, not every 0x67.
		if g[1] == 3187 and m.u16(DuelMem.QUEUE_COUNT) == queued + 1:
			var seeds: Dictionary = CustomDuelOps.state(self).get_or_add("shadow_mist_gy_seeds", {})
			seeds[executed + queued + 1] = true
	_scenario_grave.clear()
	for c in _scenario_field:
		if int(c[4]) == 0:
			enqueue(c[0], c[1], c[2], c[3])
		else:
			_scenario_summon.append(c)
	_scenario_field.clear()
	_scenario_summon_step()


## Invoca de verdad los monstruos del escenario que lo pidieron, uno por frame y solo cuando el
## motor esta quieto (si no, la invocacion anterior sigue resolviendo y dos descriptores se pisan).
## Esto es lo que separa a la pantalla de prueba de una mentira: una carta colocada con 0xf4 no
## pasa por ninguna invocacion, asi que su disparador de invocacion no se activa y en el tablero
## hay un estado que un duelo real no puede producir.
func _scenario_summon_step() -> void:
	if _scenario_summon.is_empty():
		return
	if is_running() or m.u16(DuelMem.QUEUE_COUNT) != 0 or not dialog_open.is_empty() or not list_open.is_empty():
		return
	var c: PackedInt32Array = _scenario_summon[0]
	_scenario_summon.remove_at(0)
	var p := int(c[0]) >> 15
	if _scenario_summon_card(p & 1, int(c[1]), int(c[2]), int(c[3])):
		return
	# El motor la rechazo (no se puede invocar asi, o no hay sitio). No se inventa el tablero: se
	# dice y se coloca como antes, para que la pantalla siga ensenando la carta que el pidio.
	printerr("!! SCENARIO SUMMON REFUSED: card %d for player %d zone %d could not be summoned; it was PLACED instead (no summon trigger fires for it)" % [int(c[2]), p & 1, int(c[1])])
	enqueue((p << 15) | 0xf4, int(c[1]), int(c[2]), int(c[3]))


## Pone la carta en el campo por la ruta real: invocacion normal por el descriptor del motor
## (f57c800, el mismo que llama el menu de la mano) o invocacion especial por la primitiva que
## usan todos los efectos (CustomDuelOps.special_summon_from_pile). La carta tiene que estar en
## una pila: se busca en la mano, en el mazo (se mueve a la mano) o, para las del Extra Deck, en
## el mazo de fusion. `pos` es el byte c del escenario: 0 ataque, 1 defensa, +10 boca abajo.
func _scenario_summon_card(p: int, z: int, id: int, pos: int) -> bool:
	var def_pos := (pos % 10) == 1
	var face_up := pos < 10
	# Nivel 5+ pide tributos, y el escenario no los paga: invocarla de normal seria un monstruo
	# gratis en el campo, otra mentira. Va por la ruta especial, que es una invocacion de verdad.
	var special := CustomCardEffects.normal_tribute_requirement_state(self, p, id) > 0 \
			or _scenario_is_extra_deck(id)
	if special:
		var loc := CustomDuelOps.LOC_FUSION
		var i: int = CustomDuelOps.find_pile_index_by_id(self, p, loc, id)
		if i < 0:
			loc = CustomDuelOps.LOC_HAND
			i = _scenario_hand_slot(p, id)
			if i < 0:
				i = _scenario_card_to_hand(p, id)
		if i < 0:
			return false
		return CustomDuelOps.special_summon_from_pile(self, p, loc, i, p, face_up, def_pos, z) >= 0
	var slot := _scenario_hand_slot(p, id)
	if slot < 0:
		slot = _scenario_card_to_hand(p, id)
	if slot < 0:
		return false
	# KNOWN GAP, SAID OUT LOUD: f57c800's fourth argument is the engine's packed position word and neither
	# 0x10 (defense) nor 0x80/0x90 (face-down) changed the zone bytes in a measured run (four values, all
	# landed +6=0x2 attack face-up). Until the packing is decoded, a summoned monster arrives in attack
	# position, so a "defense" or "face-down" choice in the screen is NOT honoured on this route. Saying it
	# here is the point: the screen must not show a face-up attacker where the player asked for a set card.
	if pos != 0:
		printerr("!! SCENARIO SUMMON POSITION NOT HONOURED: card %d asked for c=%d (defense/face-down) and arrives in attack position" % [id, pos])
	f57c800(p, slot, z, 0, 1)
	return true


func _scenario_hand_slot(p: int, id: int) -> int:
	return CustomDuelOps.find_pile_index_by_id(self, p, CustomDuelOps.LOC_HAND, id)


## Mueve la carta del mazo a la mano y devuelve su hueco (-1 si no esta en el mazo).
func _scenario_card_to_hand(p: int, id: int) -> int:
	var i: int = CustomDuelOps.find_pile_index_by_id(self, p, CustomDuelOps.LOC_DECK, id)
	if i < 0:
		return -1
	CustomDuelOps.move_pile_card(self, p, CustomDuelOps.LOC_DECK, i, p, CustomDuelOps.LOC_HAND)
	return _scenario_hand_slot(p, id)


func _scenario_is_extra_deck(id: int) -> bool:
	var index := cards.index_of(id)
	return index >= 0 and CustomDuelOps.is_extra_deck_monster(self, index)


## FUN_00436900 (lectura): ids del archivo -> indices en 0xa112c0, rellenando con ceros.
func _load_deck(p: int, deck: Dictionary) -> String:
	var at := DuelMem.DECKS + p * DuelMem.DECK_SIZE
	m.clear(at, DuelMem.DECK_SIZE)
	# index_of() no devuelve -1 (card_tables.gd:100): un id que el paquete no trae cae en
	# el indice de una carta BASE y el dike se cargaria con la carta equivocada, sin error.
	# Un dike que nombre cartas ausentes se rechaza aqui y se dicen los ids.
	var unresolved: Array = DeckCodeLib.unresolved_ids(deck, cards)
	if not unresolved.is_empty():
		push_error("_load_deck: jugador %d: el dike nombra cartas que este paquete no trae: %s" % [p, DeckCodeLib.describe(unresolved)])
		return _deck_refusal_text(unresolved, false)
	var main: PackedInt32Array = deck["main"]
	# Un mazo vacio (guardado que no devuelve nada) tampoco es un duelo: la misma negativa, con
	# su propia frase, en vez de repartir cero cartas y perder.
	if main.is_empty():
		push_error("_load_deck: jugador %d: el mazo llega vacio" % p)
		return _deck_refusal_text([], true)
	var fusion: PackedInt32Array = deck["fusion"]
	var side: PackedInt32Array = deck["side"]
	m.set_u16(at + 0xdc, main.size())
	for i in mini(main.size(), 80):
		m.set_u16(at + i * 2, cards.index_of(main[i]))
	m.set_u16(at + 0xe0, fusion.size())
	for i in mini(fusion.size(), 15):
		m.set_u16(at + 0xbe + i * 2, cards.index_of(fusion[i]))
	m.set_u16(at + 0xde, side.size())
	for i in mini(side.size(), 15):
		m.set_u16(at + 0xa0 + i * 2, cards.index_of(side[i]))
	return ""


## Marca en disco cada vez que un duelo NO arranca por el mazo. No se le ensena al jugador: es
## para que la proxima vez haya un numero en vez de una historia. Hasta hoy no se guardaba nada
## del shape del duelo (solo wins/losses/draws por juego), asi que un duelo con los mazos a cero
## era indistinguible de una derrota normal y no se podia contar hacia atras.
## user://deck_refusal.log, una linea por rechazo: fecha, modo y el motivo.
func _record_deck_refusal(text: String) -> void:
	var path := "user://deck_refusal.log"
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s\tmode=%d\t%s" % [Time.get_datetime_string_from_system(true), game_mode, text])
	f.close()


## EL MOTIVO, NO LA FRASE. El motor no habla el idioma del jugador ni conoce los nombres de las
## cartas: aqui solo se dice QUE paso ("empty", o "unresolved:<ids>") y quien lo lee compone la
## frase (normal_duel.gd _show_deck_error_text, que es donde viven CardDB y PatchFetch). Una
## referencia directa a un autoload desde este archivo la rechaza el estatico del proyecto, y con
## razon: duel.gd tiene que correr sin UI.
func _deck_refusal_text(unresolved: Array, empty: bool) -> String:
	if empty:
		return "empty"
	var ids := PackedStringArray()
	for cid: Variant in unresolved:
		ids.append(str(int(cid)))
	return "unresolved:" + ",".join(ids)


func f5418a0(opts: int, rand_seed: int) -> int:
	m.clear(0xa114a0, 0x18)
	rng.srand(rand_seed)
	f541850(opts)
	match game_mode:
		0, 1, 3:
			m.set_u32(0xa114b4, m.u32(0xa114b4) & 0xffffcfff)
		4:
			m.set_u32(0xa114b4, (m.u32(0xa114b4) & 0xffffdfff) | 0x1000)
		5, 6:
			m.set_u32(0xa114b4, m.u32(0xa114b4) | 0x3000)
	f539a60()
	return 0


## FUN_00541850
func f541850(opts: int) -> int:
	m.clear(0xa114a0, 0x18)
	f53b6f0()
	m.set_u32(0xa114b0, m.u32(0xa114b0) ^ ((m.u32(0xa114b0) ^ opts) & 1))
	f53db10(MODE_HOT_SEAT if hot_seat and game_mode == GAME_NORMAL else 0)
	return 0


## FUN_0053b6f0: limpia el estado del duelo.
func f53b6f0() -> int:
	_animation_request.clear()
	ui_target_selection_mask = 0
	m.clear(0xa16180, 8)
	m.clear(0xa11940, 0x1af8)
	m.clear(0xa161a0, 0x34)
	m.clear(0xa11620, 0x308)
	m.clear(0xa16178, 6)
	m.clear(0xa14f20, 0x814)
	m.clear(0xa15be0, 0x14)
	m.clear(0xa15c00, 0x574)
	m.clear(0xa15740, 0x490)
	m.clear(0xa114c0, 0x150)
	CustomCardEffects.on_duel_reset(self)
	return 0


## FUN_0053db10: tabla de estados del turno (0x5aa704 normal, 0x5aa730 con el bit 9).
func f53db10(kind: int) -> int:
	if kind != 1:
		m.set_u32(0xa0faf8, 0x5aa704)
		m.set_u32(0xa114b4, (m.u32(0xa114b4) & 0xfffff1ff) | ((kind & 3) << 10))
		return 0
	m.set_u32(0xa114b4, m.u32(0xa114b4) | 0x200)
	m.set_u32(0xa0faf8, 0x5aa730)
	return 0


## FUN_00539a60: carga y baraja los mazos (primero el del jugador que empieza).
func f539a60() -> int:
	var network := 1 if game_mode == GAME_NETWORK else 0
	m.set_u16(0xa16180, m.u16(0xa16180) ^ (((network << 8) ^ m.u16(0xa16180)) & 0x100))
	var first := m.u32(0xa114b0) & 1
	f542b50(first)
	f5426d0(first, 8)
	f542b50(1 - first)
	f5426d0(1 - first, 8)
	return 0


## Estados 0 y 1 del turno en modo repeticion (FUN_0053d970 y FUN_0053b790): fija el jugador
## del turno y pide el primer comando de la repeticion.
func begin_replay_flow() -> void:
	if f53d970() == 0:
		return
	m.set_u8(0xa16180, 1)
	# 53b790 / Kaiba53de80 devuelve 0 y fija estado8 si empieza la CPU.
	# Reutilizar los manejadores conserva esa rama y el consumo de la cola.
	if f53b790() != 0:
		m.set_u8(0xa16180, 2)


## Ejecuta fotogramas (la parte de reglas de FUN_0053dbf0) hasta que no queda nada en la cola
## ni en la repeticion. `max_frames` evita bucles infinitos si un manejador no termina.
func run_until_idle(max_frames := 1000000) -> bool:
	for i in max_frames:
		if not frame():
			return unported_calls.is_empty()
	return false


## Un fotograma del duelo: ejecuta comandos y, como el original, comprueba la victoria en
## cada fotograma (FUN_0053d730(0), que tambien fija banderas). Devuelve true si hay trabajo.
func frame() -> bool:
	ui_target_selection_mask = 0
	if game_mode == GAME_NORMAL or game_mode == GAME_NETWORK:
		# Una rutina pendiente no puede simularse como exito en una partida interactiva.
		if not unported_calls.is_empty():
			return false
		# Eleccion del rival en un efecto propio (duelo en red): el duelo espera su respuesta.
		if game_mode == GAME_NETWORK and CustomDuelOps.net_wait_tick(self):
			return true
		if game_mode == GAME_NETWORK and CustomDuelOps.net_hand_act_tick(self):
			return true
		_place_scenario_field()
		var active := f53dbf0() == 0
		CustomCardEffects.on_phase_tick(self, m.u8(0xa133f2) & 1, (m.u8(0xa133f2) >> 1) & 7)
		return active
	var busy := exec_commands()
	f53d730(0)
	CustomCardEffects.on_phase_tick(self, m.u8(0xa133f2) & 1, (m.u8(0xa133f2) >> 1) & 7)
	return busy


## Comprobacion de victoria (FUN_0053d730 con param 1): 0 sin decidir, 1 gana el jugador 0,
## 2 gana el jugador 1, 3 empate; es lo que el estado 9 emite como argumento del comando 0x04
## (menos uno).
func winner() -> int:
	f53d730(1)
	var w := (m.u16(0xa133f2) & 0x60) >> 5
	if w == 0:
		var cw := CustomCardEffects.check_win(self)
		if cw >= 0:
			return cw + 1
	return w
