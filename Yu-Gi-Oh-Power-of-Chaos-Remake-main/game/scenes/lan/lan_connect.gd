extends Node2D
## Duelo LAN de Joey (D17): pantalla de conexion. Escena del original con constructor 420310
## (lan_duel/connect.txt, musica 0x20000003 = m_kaban.wav), update 4207d0 y dibujo 421630.
## El transporte (DirectPlay en el original) es el autoload Lan (ENet + descubrimiento UDP).
##
## Estados (+0x9c), contador (+0xa4), sentido de la persiana (+0xa0):
##   0 inicio, puntero al campo del nombre (420590(0)).
##   1 nombre: se escribe (44e900); Decidir o clic en el interruptor con nombre -> 2.
##   2 la persiana baja de y=-550 a y=-320 en 32 ticks y el interruptor sube (5dabb8).
##   3 Anfitrion / Invitado (443650 crea la sesion): clic o Decidir -> 4.
##   4 la persiana baja a 0 (o vuelve a -320 si +0xa0 < 0) en 32 ticks -> 5 (o 3).
##   5 anfitrion: 443790 (hospedar) -> 7; invitado: 4437f0 (buscar) -> 6. Fallo -> 4 hacia atras.
##   6 lista de partidas (443840): elegir y unirse (443860) -> 7. Cancelar -> 4 hacia atras.
##   7 espera de rival (444220 == 2), nombres, modo 3 (44bee0) y sincronia de mazos y semilla
##     (5bdb40); despues, escena 7 (janken). Sin sesion -> 8.
##   8 cierra la sesion y vuelve al titulo (escena 4).
## Cancelar en los estados 1 y 3 vuelve al titulo (escena 2).

signal finished(next: String)

const DIR := "joey/lan_duel/"
## 5dabb8: inicio de cada fotograma de switch.bmp (tira de 5) para el estado del interruptor.
const SWITCH_FRAMES := [0, 36, 64, 88, 108]
## 44e900: el nombre admite hasta 0x14 caracteres.
## 5bdb40: pasos de la sincronia en los bits 0-2 de a58260.
enum Sync { SEND_DECK, WAIT_DECK, SEED, DONE }
## El tema del dialogo trae la fuente de la app: la de por defecto no tiene glifos arabes.
const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")

var game := "joey"
var auto_online := false
var _layout: Layout
var _tex: Array[Texture2D] = []
var _state := 0          # +0x9c
var _dir := 0            # +0xa0
var _t := 0              # +0xa4
var _shutter := 0        # +0xcc (y de la persiana, negativa)
var _choice := -1        # +0xd4: 1 anfitrion, 0 invitado, -1 ninguno
var _row := -1           # +0xd0 fila de la lista
var _leaving := ""       # +0xd8: escena siguiente
var _sync := Sync.SEND_DECK
var _sync_flags := 0     # a58260: 8 mazo recibido, 0x10 semilla recibida
var _sync_error := false # a577fa & 0x20
## El dike online no se puede jugar: hay un aviso en pantalla y la sala no sigue (ni manda el dike).
var _deck_refused := false
var _local_deck := {}
var _rival_deck := {}
## Gate del dike del RIVAL cuando trae una carta que solo existe para el juego offline.
var _rival_deck_refusal := {}
var _seed := -1
var _cards: CardTables
var _name := LineEdit.new()
var _font: Font
var _clock := 0.0
var _clicked := false
var _cancel := false
var _keys := {}
var _mouse := Vector2(-1, -1)
var _cursor = preload("res://scenes/duel/duel_cursor_visual.gd").new()
var _online_overlay: CanvasLayer = null
var _minimal_online_ui := false
var _deferred_packets: Array[PackedByteArray] = []


func _init(game_id := "joey") -> void:
	game = game_id


func _ready() -> void:
	add_child(BuildInfo.make_label())
	_font = Assets.ui_font(700)
	_minimal_online_ui = auto_online
	if not _minimal_online_ui:
		_layout = Assets.layout(DIR + "connect.txt")
		for i in _layout.items.size():
			# null.bmp solo lleva coordenadas (persiana, campo del nombre...).
			var resource := _layout.resource(i)
			_tex.append(null if resource.to_lower() == "null.bmp" else Assets.texture(DIR + resource))
		# 420310: +0xcc = -(y de la persiana) => arriba del todo, asomando por abajo.
		_shutter = -_pos(1).y
		_setup_name()
		_mouse = get_local_mouse_position()
		add_child(_cursor)
		_cursor.update(_mouse, false)
	_cards = CardTables.new()
	_cards.load_from(Paths.data_dir)
	if game == "joey" and Paths.has_game("joey"):
		Audio.play_music("joey/voice/stream/m_kaban.wav")
	elif game == "kaiba" and Paths.has_game("kaiba"):
		Audio.play_music("kaiba/voice/stream/m_jyank.wav")
	elif game == "yugi" and Paths.has_game("yugi"):
		Audio.play_music("yugi/voice/stream/install.wav")
	if auto_online and Lan.is_online() and not Lan.terminated and Lan.state not in [Lan.State.IDLE, Lan.State.CLOSED]:
		if not _minimal_online_ui:
			_name.release_focus()
			_shutter = -_pos(11).y
		_choice = 1 if Lan.is_host else 0
		_state = 7
		_t = 2 if Lan.players() == 2 else 0
	else:
		Lan.close()
	if DisplayServer.get_name() != "headless" and not auto_online and not _minimal_online_ui:
		_online_overlay = preload("res://scenes/lan/online_overlay.gd").new()
		_online_overlay.setup(game, _name.text, func(player_name: String) -> void:
			_name.text = player_name)
		_online_overlay.match_ready.connect(_on_online_match_ready)
		get_tree().root.add_child.call_deferred(_online_overlay)


func _exit_tree() -> void:
	if _online_overlay != null and is_instance_valid(_online_overlay):
		_online_overlay.queue_free()
		_online_overlay = null


func has_online_modal() -> bool:
	return _online_overlay != null and is_instance_valid(_online_overlay) and bool(_online_overlay.call("is_modal_open"))


func is_online_button_visible() -> bool:
	return _leaving == "" and _online_overlay != null and is_instance_valid(_online_overlay) and bool(_online_overlay.call("button_visible"))


func online_button_rect() -> Rect2:
	if _online_overlay != null and is_instance_valid(_online_overlay):
		return _online_overlay.call("button_rect")
	return Rect2()


func open_online_modal() -> void:
	if _online_overlay != null and is_instance_valid(_online_overlay):
		_name.release_focus()
		_online_overlay.call("open_modal", _name.text)


func close_online_modal_if_open() -> bool:
	if has_online_modal():
		_online_overlay.call("close_modal")
		return true
	return false


func _on_online_match_ready() -> void:
	_name.release_focus()
	_choice = 1 if Lan.is_host else 0
	_shutter = -_pos(11).y
	_state = 7
	_t = 2
	_sync = Sync.SEND_DECK
	_sync_flags = 0
	_sync_error = false
	_sound("decide")


## Campo del nombre: 44e420/44e900/44ed60 del original. Un LineEdit muestra el teclado en
## pantalla en Android; va sin marco sobre el recuadro blanco de 2p_duel.
func _setup_name() -> void:
	var empty := StyleBoxEmpty.new()
	empty.set_content_margin_all(0)
	for style in ["normal", "focus", "read_only"]:
		_name.add_theme_stylebox_override(style, empty)
	_name.add_theme_font_override("font", _font)
	_name.add_theme_font_size_override("font_size", 16)
	_name.add_theme_color_override("font_color", Color.BLACK)
	_name.add_theme_color_override("caret_color", Color.BLACK)
	_name.add_theme_color_override("font_uneditable_color", Color.BLACK)
	PlayerName.enforce_live(_name)
	_name.context_menu_enabled = false
	_name.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	var at := _pos(4)
	var span := _pos(5)
	_name.position = Vector2(at)
	_name.size = Vector2(span.x, 0)
	_name.position.y = at.y + span.y / 2.0 - _name.get_combined_minimum_size().y / 2.0
	var saved_name: String = PlayerName.cap(str(SaveData.data.get("lan", {}).get("name", "")))
	if saved_name == "" and is_instance_valid(Online) and Online.display_name != "":
		saved_name = Online.display_name
	_name.text = saved_name
	_name.text_submitted.connect(func(_t: String) -> void: _keys[6] = true)
	add_child(_name)


func _pos(index: int) -> Vector2i:
	return _layout.position(index)


func _size(index: int) -> Vector2i:
	var tex := _tex[index]
	return Vector2i(tex.get_size()) if tex != null else Vector2i.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if Game.has_active_root_dialog():
		return
	if _minimal_online_ui:
		if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
			_cancel = true
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var pt: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			if Rect2(310, 355, 180, 42).has_point(pt):
				_cancel = true
				get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse:
		_mouse = get_global_transform_with_canvas().affine_inverse() * event.position
		_cursor.update(_mouse, false, -1, PlatformInput.mouse_pressed(MOUSE_BUTTON_LEFT))
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_clicked = true
				_cursor.click(_mouse, true)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_cancel = true
	elif event is InputEventKey and event.pressed and not event.echo:
		# 5664a0: 1 arriba, 2 abajo, 3 izquierda, 4 derecha, 6 decidir, 0x14 cancelar.
		var code: int = {KEY_UP: 1, KEY_DOWN: 2, KEY_LEFT: 3, KEY_RIGHT: 4, KEY_ENTER: 6,
				KEY_KP_ENTER: 6, KEY_SPACE: 6, KEY_ESCAPE: 0x14, KEY_BACKSPACE: 0x14}.get((event as InputEventKey).keycode, 0)
		if code == 0x14 and _name.has_focus():
			return
		if code != 0:
			_keys[code] = true
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if Game.has_active_root_dialog() or _minimal_online_ui:
		return
	# Con el campo enfocado el LineEdit se queda las teclas: las de mover y salir siguen siendo
	# del original.
	if _name.has_focus() and event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key in [KEY_UP, KEY_DOWN, KEY_ESCAPE]:
			_keys[{KEY_UP: 1, KEY_DOWN: 2, KEY_ESCAPE: 0x14}[key]] = true
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and _name.has_focus() \
			and not Rect2(_name.position, _name.size).has_point(get_local_mouse_position()):
		_name.release_focus()


## Joey room password gate (OnlineRoomGate): while its prompt is open the state machine waits and drops input.
var _gate_pending := false
var _gate_cleared := false


func _process(delta: float) -> void:
	if _gate_pending:
		_clicked = false
		_cancel = false
		_keys.clear()
		queue_redraw()
		return
	if has_online_modal():
		if not _minimal_online_ui and _name.has_focus():
			_name.release_focus()
		if not _minimal_online_ui:
			_name.editable = false
		return
	if not _minimal_online_ui:
		_cursor.advance(delta)
	_clock = minf(_clock + NativeClock.ticks(delta), 4.0)
	while _clock >= 1.0 and _leaving == "":
		_clock -= 1.0
		_step()
		_clicked = false
		_cancel = false
		_keys.clear()
	if not _minimal_online_ui:
		_name.editable = _state <= 1
	queue_redraw()


func _key(code: int) -> bool:
	return _keys.has(code)


func _decide() -> bool:
	return _clicked or _key(6)


func _back() -> bool:
	return _cancel or _key(0x14)


func _sound(name: String) -> void:
	if game == "joey" and Paths.has_game("joey"):
		Audio.play_sfx("joey/voice/internal/%s.wav" % name)


## 420590: lleva el puntero a una opcion (0 nombre, 1 interruptor, 2/3 anfitrion/invitado,
## 4+ filas de la lista) con el deslizamiento de teclado (47fc80).
func _warp(target: int) -> void:
	var at := Vector2.ZERO
	match target:
		0:
			at = Vector2(_pos(4) + _pos(5))
		1:
			at = Vector2(_pos(6).x + _size(6).x / 2, _pos(6).y + _switch_frame_height(4) / 2 + SWITCH_FRAMES[4])
		2, 3:
			var i := 9 if target == 2 else 10
			at = Vector2(_pos(1).x + _pos(i).x + _size(i).x / 2, _pos(i).y + _shutter + _size(i).y / 2)
		_:
			var row := target - 4
			if row >= Lan.sessions.size():
				return
			at = Vector2(_pos(1).x + _pos(14).x + _size(14).x / 2, _pos(14).y + _shutter + _size(14).y * row + _size(14).y / 2)
	PointerGlide.request(_mouse, at, game)


func _glide_step() -> void:
	var at := PointerGlide.step(self, _mouse)
	if at != _mouse:
		_mouse = at
		_cursor.update(at, false)


func _step() -> void:
	_glide_step()
	var mx := int(_mouse.x)
	var my := int(_mouse.y)
	match _state:
		0:
			_state = 1
			_dir = 0
			_t = 0
			_warp(0)
			# 44e900 escribe en el campo desde el principio (en Android abre el teclado).
			_name.grab_focus()
			_name.caret_column = _name.text.length()
		1:
			if _key(1): _warp(0)
			elif _key(2): _warp(1)
			# Clic en el recuadro: el campo toma el foco (44ecd0 pone el cursor de texto).
			var field := Rect2(Vector2(_pos(4)), Vector2(_pos(5).x, maxf(_pos(5).y, _name.size.y)))
			if _clicked and field.grow(4).has_point(_mouse):
				_name.grab_focus()
				_clicked = false
			var on_switch := Rect2(Vector2(_pos(6)), Vector2(_size(6))).has_point(_mouse)
			if (on_switch and _clicked) or _key(6):
				var text := PlayerName.cap(_name.text)
				if text != "":
					_name.release_focus()
					_name.text = text
					var lan: Dictionary = SaveData.data.get("lan", {})
					lan["name"] = text
					SaveData.data["lan"] = lan
					SaveData.save()
					_state = 2
					_t = 0
					_sound("decide")
			if _back() and not _name.has_focus():
				_leave("title", "return")
		2:
			# Persiana de -550 a -320 con la tabla de cosenos (a52ee8, paso 8 de 512).
			var top := _pos(1).y
			var mid := _pos(7).y
			_shutter = ((0x10000 - DuelVisualMath.cos_fx((_t & 0x3f) * 8)) * (top - mid) >> 17) - top
			_t += 1
			if _t > 0x1f:
				_state = 3
				_t = 0
		3:
			if _t == 0:
				_t = 1
				_warp(2)
			if _key(3): _warp(2); _sound("cursor")
			elif _key(4): _warp(3); _sound("cursor")
			_choice = -1
			for i in 2:
				var index := 9 + i
				var r := Rect2(Vector2(_pos(1).x + _pos(index).x, _pos(index).y + _shutter), Vector2(_size(index)))
				if r.has_point(_mouse):
					_choice = int(i == 0)
					if _decide():
						_state = 4
						_dir = 0
						_t = 0
						_sound("decide")
			if _back() and _state == 3:
				_leave("title", "return")
		4:
			var mid := _pos(7).y
			var bottom := _pos(11).y
			var from := mid if _dir >= 0 else bottom
			var to := bottom if _dir >= 0 else mid
			_shutter = ((0x10000 - DuelVisualMath.cos_fx((_t * 8) & 0x1ff)) * (from - to) >> 17) - from
			_t += 1
			if _t > 0x1f:
				_state = 5 if _dir >= 0 else 3
				_t = 0
				_dir = 0
		5:
			if _choice == 1 and not _gate_cleared:
				# Hosting a Joey room asks for the password first. Wrong/empty/cancel: back to Host / Guest.
				_gate_pending = true
				OnlineRoomGate.ask(self, game, func(ok: bool, _message: String) -> void:
					_gate_pending = false
					if ok:
						_gate_cleared = true
					else:
						_reverse())
				if not _gate_cleared:
					return
			_gate_cleared = false
			var err := Lan.browse(PlayerName.cap(_name.text), game) if _choice == 0 else Lan.host(PlayerName.cap(_name.text), game)
			if err == OK:
				_state = 6 if _choice == 0 else 7
				_t = 0
				_row = -1
			else:
				push_warning("LAN: no se pudo %s (%s)" % ["buscar partidas" if _choice == 0 else "crear la partida", error_string(err)])
				_reverse()
		6:
			_list_step(mx, my)
		7:
			_wait_step()
		8:
			Lan.close()
			_leave("title", "")


## 4207d0 estado 4 con +0xa0 = -1: la persiana vuelve a -320 (Anfitrion / Invitado).
func _reverse() -> void:
	_state = 4
	_dir = -1
	_t = 0


func _list_step(_mx: int, _my: int) -> void:
	if _back():
		Lan.close()
		_reverse()
		_sound("return")
		return
	_row = -1
	var at := Vector2(_pos(1).x + _pos(14).x, _pos(14).y + _shutter)
	var height := _size(14).y
	for i in Lan.sessions.size():
		if Rect2(at + Vector2(0, height * i), Vector2(_size(14))).has_point(_mouse):
			_row = i
	var count := Lan.sessions.size()
	if _row + 1 < count and _key(2):
		_warp(_row + 5)
		_sound("cursor")
	elif _row - 1 >= 0 and _key(1):
		_warp(_row + 3)
		_sound("cursor")
	if _row >= 0 and _decide():
		var target: Dictionary = Lan.sessions[_row]
		# Joining a Joey room asks for the password first. Wrong/empty/cancel: stay on the list, no join.
		_gate_pending = true
		OnlineRoomGate.ask(self, game, func(ok: bool, _message: String) -> void:
			_gate_pending = false
			if ok:
				_join_session(target), true)


func _join_session(target: Dictionary) -> void:
	if Lan.join(str(target["address"]), int(target["port"])) == OK:
		_state = 7
		_t = 0
		_sound("decide")


func _wait_step() -> void:
	if _deck_refused:
		return
	match _t:
		0:
			# 5bdb20: sincronia a cero.
			_sync = Sync.SEND_DECK
			_sync_flags = 0
			_sync_error = false
			_t = 1
		1:
			if _back():
				Lan.close()
				if auto_online:
					_state = 8
					_t = 0
				else:
					_reverse()
					_sound("return")
				return
			if Lan.terminated:
				# La conexion del invitado no llego a establecerse.
				if Lan.status_error == "version_mismatch":
					Online.show_top_notice(Online.version_mismatch_text())
				if auto_online:
					_state = 8
					_t = 0
				else:
					_reverse()
				return
			if Lan.players() == 2:
				_t = 2
		2:
			# 44bee0(3, 0): modo de duelo LAN; los nombres quedan en Lan (5f3264/5f3274).
			Game.duel_mode = 3
			if Lan.is_online():
				# El dike online se comprueba ANTES de mandarlo: el paquete viaja como indices de la tabla
				# de cartas (ver _deck_packet), asi que un dike invalido no se puede arreglar despues.
				# La siembra de una sola vez ocurre aqui tambien: quien nunca abrio el editor entra con una
				# copia de su dike de la edicion, que es de donde arranca y luego se separa.
				SaveData.seed_online_deck_from(game)
				var gate: Dictionary = OnlineDeckGate.check(SaveData.online_deck(), _cards, CardDB.offline_only_ids())
				if not bool(gate.get("ok", false)):
					_deck_refused = true
					_refuse_online_deck(gate)
					return
			_local_deck = _deck_to_send()
			_t = 3
		3:
			if _sync_step():
				_t = 4
			if _sync_error:
				_state = 8
				_t = 0
		4:
			if not _deferred_packets.is_empty():
				Lan.requeue_packets(_deferred_packets)
				_deferred_packets.clear()
			Game.lan_local_deck = _local_deck.duplicate(true)
			Game.lan_rival_deck = _rival_deck
			Game.lan_seed = _seed
			_leave("janken", "")


## 5bdb40 con la parte de 5bd2d0 que se usa en la sala: 0xf004 mazo, 0xf005 semilla.
## Devuelve true al terminar.
func _sync_step() -> bool:
	if _sync == Sync.DONE:
		return true
	if not _sync_receive():
		return true
	match _sync:
		Sync.SEND_DECK:
			Lan.send(_deck_packet(_local_deck))
			_sync = Sync.WAIT_DECK
		Sync.WAIT_DECK:
			if (_sync_flags & 8) != 0:
				_sync = Sync.SEED
		Sync.SEED:
			if Lan.is_host:
				# 5bd2a0: semilla de la sesion (44b9c0) en dos mitades.
				_seed = randi() & 0x7fffffff
				var payload := PackedByteArray()
				payload.resize(4)
				payload.encode_u16(0, _seed & 0xffff)
				payload.encode_u16(2, (_seed >> 16) & 0xffff)
				Lan.send_message(0xf005, payload)
				_sync = Sync.DONE
			elif (_sync_flags & 0x10) != 0:
				_sync = Sync.DONE
	return false


## 5bd2d0 en la sala: drena los paquetes disponibles sin abortar si llega el inicio de janken
## antes de que el otro lado termine la sincronia (p. ej. PC rapido frente a Android).
func _sync_receive() -> bool:
	for _i in 8:
		var packet := Lan.receive()
		if packet.size() < 2:
			if Lan.active():
				return true
			_sync_error = true
			return false
		var kind := packet.decode_u16(0)
		match kind:
			0xf000:
				pass
			0xf004:
				_rival_deck = _deck_from_packet(packet)
				# El dike del rival pasa por la MISMA comprobacion que el propio: una carta que solo
				# existe para el juego offline no puede entrar en un duelo online, y el cliente que la
				# lleva puede estar modificado. Se rechaza la sala antes de empezar, no se repara.
				var rival_gate: Dictionary = OnlineDeckGate.check(_rival_deck, _cards, CardDB.offline_only_ids())
				if not bool(rival_gate.get("ok", false)):
					# De QUIEN es el dike que no vale. El aviso de abajo no puede ser el mismo en los dos
					# casos: cuando el que falla es el del RIVAL, el jugador no puede arreglarlo, y mandarle
					# al editor de SU dike le dice que arregle uno que esta bien.
					rival_gate["side"] = "rival"
					_rival_deck_refusal = rival_gate
					_deck_refused = true
					_refuse_online_deck.call_deferred(rival_gate)
					return false
				_sync_flags |= 8
			0xf005:
				_seed = packet.decode_u16(2) | (packet.decode_u16(4) << 16)
				_sync_flags |= 0x10
			0xef00:
				_sync_error = true
				return false
			_:
				if kind >= 0xfc64 and kind <= 0xfc67:
					_deferred_packets.append(packet)
					continue
				Lan.send_message(0xef00, PackedByteArray([0, 0, 0, 0, 0, 0]))
				_sync_error = true
				return false
	return true


## Mazo propio del duelo. Online es SIEMPRE el dike online (SaveData.online_deck()), nunca el activo
## de la edicion; el duelo LAN de siempre usa el activo si es valido (como normal_duel) y si no el
## inicial del juego.
func _deck_to_send() -> Dictionary:
	if Lan.is_online():
		var online: Dictionary = SaveData.online_deck()
		return {"main": PackedInt32Array(online.get("main", [])),
				"fusion": PackedInt32Array(online.get("fusion", []))}
	var active: Dictionary = SaveData.data.get("decks", {}).get(game, {})
	if active.get("main", []).size() >= 40 and active.get("main", []).size() <= 80:
		return {"main": PackedInt32Array(active.get("main", [])), "fusion": PackedInt32Array(active.get("fusion", []))}
	var original: Variant = Assets.read_json("%s/file/starter_deck.json" % game)
	if original is Dictionary:
		return {"main": PackedInt32Array(original.get("main", [])), "fusion": PackedInt32Array(original.get("fusion", []))}
	return {"main": PackedInt32Array(), "fusion": PackedInt32Array()}


## 5bd210: 0xf004, cuentas (principal en el byte bajo, fusion en el alto) y las cartas como
## las guarda el mazo de la partida (indices de la tabla de cartas).
func _deck_packet(deck: Dictionary) -> PackedByteArray:
	var main: PackedInt32Array = deck.get("main", PackedInt32Array())
	var fusion: PackedInt32Array = deck.get("fusion", PackedInt32Array())
	var n := mini(main.size(), 80)
	var k := mini(fusion.size(), 15)
	var packet := PackedByteArray()
	packet.resize(4 + (n + k) * 2)
	packet.encode_u16(0, 0xf004)
	packet.encode_u16(2, (k << 8) | n)
	for i in n:
		packet.encode_u16(4 + i * 2, _cards.index_of(main[i]))
	for i in k:
		packet.encode_u16(4 + (n + i) * 2, _cards.index_of(fusion[i]))
	return packet


func _deck_from_packet(packet: PackedByteArray) -> Dictionary:
	return deck_from_packet(packet, _cards)


## El dike del rival tal como llega por el cable: indices de la tabla DEL QUE LO MANDA, traducidos
## con la tabla de ESTE lado. Un indice que esta tabla no alcanza sale como el centinela de "no hay
## carta" (card_tables.gd:163-167), y eso es lo unico que el portero de 0xf004 puede rechazar; un
## indice que si alcanza pero apunta a otra carta es silencioso y juega la carta equivocada.
## Estatico y con las tablas como parametro para que una celda pueda medir ESTE paso con tablas de
## mentira: sin sala, sin paquete de datos y sin las dos mitades del cable.
static func deck_from_packet(packet: PackedByteArray, tables) -> Dictionary:
	var n := packet[2] if packet.size() > 2 else 0
	var k := packet[3] if packet.size() > 3 else 0
	var main := PackedInt32Array()
	var fusion := PackedInt32Array()
	for i in n:
		if 4 + i * 2 + 1 < packet.size():
			main.append(tables.id_of(packet.decode_u16(4 + i * 2) & 0xfff))
	for i in k:
		if 4 + (n + i) * 2 + 1 < packet.size():
			fusion.append(tables.id_of(packet.decode_u16(4 + (n + i) * 2) & 0xfff))
	return {"main": main, "side": PackedInt32Array(), "fusion": fusion}


## Aviso de dike online invalido, con las dos salidas: arreglarlo o volver. La sala se cierra: el rival
## ve caer la sesion y vuelve al menu, que es mejor que entrar a una partida con otro dike.
func _refuse_online_deck(gate: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 200
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = DialogTheme.theme()
	layer.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = DialogTheme.SURFACE
	panel_style.border_color = DialogTheme.GOLD
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	panel_style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var label := Label.new()
	label.text = _online_deck_refusal_text(gate)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(500, 0)
	label.add_theme_font_size_override("font_size", 17)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	# El boton de editar solo existe cuando el dike que falla es el MIO: el del rival no se arregla
	# desde este telefono. Y la sesion se cierra en LAS DOS salidas, tambien al volver: antes,
	# "volver" dejaba la sala abierta y el rival esperando un dike que este lado ya no iba a mandar.
	var rival_side := str(gate.get("side", "")) == "rival"
	if not rival_side:
		var edit := Button.new()
		edit.text = _online_deck_button_text("edit")
		edit.custom_minimum_size = Vector2(210, 38)
		edit.pressed.connect(func() -> void:
			Lan.close()
			Game.duel_mode = 0
			Game.open_online_deck_editor(game))
		row.add_child(edit)
	var back := Button.new()
	back.text = _online_deck_button_text("back")
	back.custom_minimum_size = Vector2(120, 38)
	back.pressed.connect(func() -> void:
		Lan.close()
		finished.emit(""))
	row.add_child(back)


func _online_deck_refusal_text(gate: Dictionary) -> String:
	var reason := str(gate.get("reason", ""))
	var main_count := int(gate.get("main", 0))
	var ids_raw: Variant = gate.get("ids", [])
	var list := DeckCode.describe(ids_raw if ids_raw is Array else [])
	if str(gate.get("side", "")) == "rival":
		return _online_rival_deck_refusal_text(reason, main_count, list)
	if Assets.lang == "a":
		match reason:
			"empty": return "لا يوجد ديك أونلاين بعد. اعمل ديك أونلاين (من 40 إلى 80 ورقة) وبعدين جرّب تاني."
			"size": return "ديك الأونلاين لازم يكون من 40 إلى 80 ورقة في الديك الأساسي، وعندك %d. افتح ديك الأونلاين وعدّله." % main_count
			"fusion": return "ديك الأونلاين فيه ديك دمج أكبر من 15 ورقة. افتح ديك الأونلاين وقلّله."
			"unresolved": return "ديك الأونلاين فيه بطاقات نسختك ما تعرفهاش: %s. شيلها من ديك الأونلاين." % list
			_: return "ديك الأونلاين مش صالح لبدء مبارزة أونلاين."
	if Assets.lang == "s":
		match reason:
			"empty": return "Todavia no hay mazo online. Arma uno (de 40 a 80 cartas) y vuelve a intentarlo."
			"size": return "El mazo online necesita entre 40 y 80 cartas en el principal, y tiene %d. Abre el mazo online y ajustalo." % main_count
			"fusion": return "El mazo online lleva mas de 15 cartas de fusion. Abre el mazo online y reduce la fusion."
			"unresolved": return "El mazo online tiene cartas que esta version no reconoce: %s. Quitalas del mazo online." % list
			_: return "El mazo online no sirve para empezar un duelo online."
	match reason:
		"empty": return "There is no online deck yet. Build one (40 to 80 cards) and try again."
		"size": return "Your online deck needs 40 to 80 cards in the main deck, and it has %d. Open the online deck and fix it." % main_count
		"fusion": return "Your online deck has more than 15 fusion cards. Open the online deck and trim the fusion deck."
		"unresolved": return "Your online deck names cards this version cannot read: %s. Remove them from the online deck." % list
		_: return "Your online deck can't start an online duel."


## El dike que no se puede jugar es el del RIVAL. El jugador no puede arreglarlo y no tiene por que
## saber que el problema esta al otro lado, asi que esta frase no le manda al editor de SU dike: dice
## de quien es, que el duelo no empieza, y la unica salida que tiene (actualizar, o jugar contra
## alguien de su misma version). La version del rival se nombra cuando el saludo la trae; un rival
## anterior a 2.2.4 no la manda, y entonces el aviso lo dice en vez de inventarla.
func _online_rival_deck_refusal_text(reason: String, main_count: int, list: String) -> String:
	var text := ""
	if Assets.lang == "a":
		match reason:
			"unresolved":
				text = "مبارزة الخصم فيها بطاقات النسخة اللي عندك ما تعرفهاش: %s.\nالمبارزة مش هتبدأ، ومفيش حاجة تتصلح من عندك. الخصم غالبًا على نسخة أحدث — حدّث اللعبة، أو العب مع حد على نفس نسختك." % list
			"offline_only":
				text = "مبارزة الخصم فيها بطاقة مش مسموحة في الأونلاين: %s.\nالمبارزة مش هتبدأ، ومفيش حاجة تتصلح من عندك." % list
			"empty":
				text = "الخصم بعت مبارزة من غير ديك.\nالمبارزة مش هتبدأ، ومفيش حاجة تتصلح من عندك. اطلب منه يظبط ديك الأونلاين ويرجع يعزمك."
			"size":
				text = "ديك الخصم فيه %d ورقة في الأساسي، ومبارزة الأونلاين من 40 لـ 80.\nالمبارزة مش هتبدأ." % main_count
			"fusion":
				text = "ديك الخصم فيه دمج أكتر من 15 ورقة.\nالمبارزة مش هتبدأ."
			_:
				text = "ديك الخصم مش صالح لمبارزة أونلاين.\nالمبارزة مش هتبدأ."
	elif Assets.lang == "s":
		match reason:
			"unresolved":
				text = "El mazo del rival tiene cartas que esta version no reconoce: %s.\nEl duelo no puede empezar y no hay nada que arreglar de tu lado. Lo mas probable es que el rival este en una version mas nueva: actualiza el juego, o juega contra alguien en tu misma version." % list
			"offline_only":
				text = "El mazo del rival lleva una carta que no vale en online: %s.\nEl duelo no puede empezar y no hay nada que arreglar de tu lado." % list
			"empty":
				text = "El rival mando un duelo sin mazo.\nEl duelo no puede empezar y no hay nada que arreglar de tu lado. Pidele que arme su mazo online y te vuelva a invitar."
			"size":
				text = "El mazo del rival tiene %d cartas en el principal, y el duelo online va de 40 a 80.\nEl duelo no puede empezar." % main_count
			"fusion":
				text = "El mazo del rival lleva mas de 15 cartas de fusion.\nEl duelo no puede empezar."
			_:
				text = "El mazo del rival no sirve para un duelo online.\nEl duelo no puede empezar."
	else:
		match reason:
			"unresolved":
				text = "The rival's deck has cards this version cannot read: %s.\nThe duel cannot start, and there is nothing to fix on your side. The rival is most likely on a newer build: update the game, or play against someone on your build." % list
			"offline_only":
				text = "The rival's deck has a card that is not allowed online: %s.\nThe duel cannot start, and there is nothing to fix on your side." % list
			"empty":
				text = "The rival sent a duel with no deck.\nThe duel cannot start, and there is nothing to fix on your side. Ask them to build their online deck and invite you again."
			"size":
				text = "The rival's deck has %d cards in the main deck, and an online duel is 40 to 80.\nThe duel cannot start." % main_count
			"fusion":
				text = "The rival's deck has more than 15 fusion cards.\nThe duel cannot start."
			_:
				text = "The rival's deck cannot be used in an online duel.\nThe duel cannot start."
	var peer := ""
	var raw: Variant = Lan.get("peer_build")
	if raw is String:
		peer = (raw as String).strip_edges()
	if Assets.lang == "a":
		text += "\n" + (("نسخة الخصم: %s." % peer) if peer != "" else "نسخة الخصم مش معروفة (أقدم من 2.2.4).")
	elif Assets.lang == "s":
		text += "\n" + (("Version del rival: %s." % peer) if peer != "" else "La version del rival no se conoce (anterior a 2.2.4).")
	else:
		text += "\n" + (("Rival's build: %s." % peer) if peer != "" else "The rival's build is not known (older than 2.2.4).")
	return text


func _online_deck_button_text(which: String) -> String:
	if Assets.lang == "a":
		return "افتح ديك الأونلاين" if which == "edit" else "رجوع"
	if Assets.lang == "s":
		return "Abrir mazo online" if which == "edit" else "Volver"
	return "Open online deck" if which == "edit" else "Back"


func _leave(next: String, sound: String) -> void:
	if _online_overlay != null and is_instance_valid(_online_overlay):
		_online_overlay.queue_free()
		_online_overlay = null
	if sound != "":
		_sound(sound)
	_leaving = next
	finished.emit(next)


# --- dibujo (421630) -----------------------------------------------------------------------

func _blit(index: int, at: Vector2, source := Rect2()) -> void:
	var tex := _tex[index]
	if tex == null:
		return
	if source.has_area():
		draw_texture_rect_region(tex, Rect2(at, source.size), source)
	else:
		draw_texture(tex, at)


func _switch_frame_height(frame: int) -> int:
	var next: int = SWITCH_FRAMES[frame + 1] if frame + 1 < SWITCH_FRAMES.size() else _size(6).y
	return next - SWITCH_FRAMES[frame]


func _draw() -> void:
	if _minimal_online_ui:
		draw_rect(Rect2(0, 0, 800, 600), Color(0.05, 0.03, 0.09))
		draw_rect(Rect2(130, 180, 540, 240), Color(0.10, 0.07, 0.15), true)
		draw_rect(Rect2(130, 180, 540, 240), Color(0.95, 0.78, 0.30), false, 2.0)
		var gtitle: String = str(Game.TITLES.get(game, game))
		var rname: String = Lan.remote_name.strip_edges()
		var title: String = ("مبارزة أونلاين ضد %s" % rname if rname != "" else ("مبارزة أونلاين · %s" % gtitle)) if Assets.lang == "a" else (("Online Duel vs %s" % rname) if rname != "" else ("Online Duel · %s" % gtitle))
		var msg: String = "جاري مزامنة المجموعات وبدء المبارزة..." if Assets.lang == "a" else ("Sincronizando mazos..." if Assets.lang == "s" else "Syncing decks & starting duel...")
		var sub: String = "إلغاء / Cancel" if Assets.lang == "a" else "Cancel (ESC)"
		var tw: float = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var mw: float = _font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var sw: float = _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(_font, Vector2(400.0 - tw * 0.5, 250.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.85, 0.35))
		draw_string(_font, Vector2(400.0 - mw * 0.5, 305.0), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.96, 0.92, 0.82))
		draw_rect(Rect2(310, 355, 180, 38), Color(0.28, 0.10, 0.12), true)
		draw_rect(Rect2(310, 355, 180, 38), Color(0.85, 0.45, 0.40), false, 1.5)
		draw_string(_font, Vector2(400.0 - sw * 0.5, 380.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.98, 0.90, 0.86))
		return
	_blit(0, Vector2.ZERO)
	# Persiana (y negativa: baja desde arriba).
	var shutter_x := _pos(1).x
	_blit(1, Vector2(shutter_x, _shutter))
	# Interruptor: fotograma 4 en reposo, 3..0 al confirmar el nombre.
	var frame := 4
	if _state == 2:
		frame = 3 - mini(_t / 2, 3)
	elif _state > 2:
		frame = 0
	var top: int = SWITCH_FRAMES[frame]
	_blit(6, Vector2(_pos(6).x, _pos(6).y + top), Rect2(0, top, _size(6).x, _switch_frame_height(frame)))
	if _choice >= 0:
		var index := 9 if _choice == 1 else 10
		_blit(index, Vector2(shutter_x + _pos(index).x, _pos(index).y + _shutter))
	if _state > 4:
		if _choice == 0:
			_draw_sessions(shutter_x)
		elif _state == 7:
			_blit(12, Vector2(_pos(12)))
	if _state == 1:
		_blit(3, Vector2(_pos(3)))
	elif _state == 3:
		_blit(8, Vector2(_pos(8)))


func _draw_sessions(shutter_x: int) -> void:
	var at := Vector2(shutter_x + _pos(14).x, _pos(14).y + _shutter)
	var row := _size(14)
	if Lan.sessions.is_empty():
		_blit(13, Vector2(_pos(13)))
		return
	for i in Lan.sessions.size():
		var y := at.y + row.y * i
		if i == _row and _state == 6:
			_blit(14, Vector2(at.x, y))
		# 544b20(0x12)/544b70(700): 18 px en negrita, centrado en la fila.
		var text := str(Lan.sessions[i]["name"])
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var base := y + row.y / 2.0 + _font.get_ascent(18) / 2.0 - 2.0
		draw_string(_font, Vector2(at.x + (row.x - width) / 2.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
