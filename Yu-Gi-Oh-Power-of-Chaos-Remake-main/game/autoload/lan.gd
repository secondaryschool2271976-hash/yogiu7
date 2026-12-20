extends Node
## Sesion LAN del port (D17). Sustituye el DirectPlay 8 de igual a igual de Joey
## (443650 crea CLSID_DirectPlay8Peer; 443790 hospeda, 4437f0/443840 enumeran, 443860 se une,
## 443aa0 recibe, 443e60 envia, 4438d0 cierra) por transporte moderno de Godot que funciona igual
## en PC y Android:
##   - ENetMultiplayerPeer (UDP con entrega fiable y ordenada) para los mensajes del juego.
##   - Descubrimiento por UDP: el anfitrion anuncia la partida por difusion y responde por unicast
##     a las consultas de los invitados (lo que en DirectPlay hacia EnumHosts).
## No se busca interoperar con el ejecutable original: se conservan sus mensajes (tipo u16 +
## datos, 0xf0xx en el duelo y 0xfc64-0xfc67 en el janken), cuando los envia cada lado y el
## contador de paquetes en curso de Joey (5bd0f0), no el cable de DirectPlay.
##
## Contrato con el original:
##   send(paquete)        443e40/443e60: el paquete empieza por el tipo u16 (little endian).
##   receive()            444140: saca el siguiente paquete recibido o devuelve vacio.
##   players()            DAT_005f3234+0x44 (444220 compara con 2): jugadores en la sesion.
##   is_host              DAT_005f3234+0x41 (444210): el anfitrion envia la semilla (5bdb40).
##   close()              4438d0/444230: cierra la sesion.
##   terminated           0xffff0016 (DPN_MSGID_TERMINATE_SESSION): 443aa0 guarda el error en
##                        DAT_005f3230; a partir de ahi players() ya no vale 2.

## Puerto del juego. DirectPlay usaba 2302-2400 y 6073 (el original no fija uno propio).
const GAME_PORT := 47624
## El anfitrion escucha consultas aqui y responde por unicast (sirve tambien en Android, donde
## algunas redes filtran la difusion recibida).
const QUERY_PORT := 47625
## Los anuncios periodicos del anfitrion van a este puerto por difusion.
const BEACON_PORT := 47626
## Si el puerto esta ocupado (otra instancia en el mismo equipo) se prueba el siguiente.
const PORT_TRIES := 8
const MAGIC := "POCLAN2"
## Version del protocolo de red. SUBIR en cada version que cambie paquetes o reglas de sincronizacion: dos compilaciones con
## numeros distintos se rechazan al conectar (mensaje "version_mismatch"). Las compilaciones antiguas no la envian (saludo con
## MAGIC): las nuevas las rechazan, y como el saludo nuevo usa HELLO_MAGIC las antiguas tambien rechazan a las nuevas.
## 5: the summoner now sends its summon descriptor (0xf05a) and the receiver inverts the owner; an older receiver would mis-own it.
## 6: .80 refuses to play against .79 and earlier (user decision): every build before .80 sent 5, so any peer on 5 is rejected with version_mismatch on both sides.
const PROTOCOL_VERSION := 6
const HELLO_MAGIC := "POCLAN3"
## READ THIS BEFORE ADDING A MESSAGE TYPE. An unknown packet type does not get ignored: the engine
## port treats it as a lost session (duel/core/duel_port_f.gd:2347, "Tipo desconocido: se avisa al
## rival y la sesion se da por perdida"), and the relay forwards binary frames verbatim, so ONE frame
## of a type an older build has never seen ends that duel instantly. Two consequences:
##   - A new control frame (a "still here" beat, a resume token, anything) cannot simply be sent: it
##     must be gated on the peer's PROTOCOL_VERSION, which arrives in the HELLO greeting (parts[3],
##     read at _on_hello) and is stored in peer_build for exactly this kind of decision.
##   - The comment above says a mismatch is REJECTED; the code does not (see _on_hello, VERSION-WARN):
##     a mismatched peer is warned and played. So a new build can pair with an old one, and any frame
##     the old one does not know is what actually kills the session. That is the trap: the obvious
##     fix (a heartbeat packet) makes a drop more likely on a mixed-version night, not less.
## Saludo propio del port: nombre y juego de cada lado. En DirectPlay lo daba el mensaje de
## creacion de jugador (0xffff0007, nombre en +0x50/+0x60 del objeto de sesion). Va fuera del
## rango del juego.
const HELLO := 0xfe01
## Control del cable, fuera de los mensajes del motor. El ACK confirma consumo
## por la aplicacion, antes de desconectar ENet y retirar sus colas internas.
const CLOSE_NOTICE := 0xfe02
const CLOSE_ACK := 0xfe03
## Aviso de quien se da la victoria por tiempo agotado del rival, antes de cerrar: el otro lado lo cuenta como derrota y no
## como "rival desconectado" (que daba victoria a los dos).
const FORFEIT_NOTICE := 0xfe04
## El rival se rindio: la victoria es nuestra.
const SURRENDER_NOTICE := 0xfe06
## El rival concede por tiempo agotado (se cerro su turno hasta el umbral). Se distingue de la
## rendicion porque el jugador que gana tiene que leer "se le acabo el tiempo", no "se rindio".
const TIMEOUT_NOTICE := 0xfe07
## Chat entre los jugadores del duelo: u16 tipo + UTF-8 del texto, ya saneado y
## limitado por el emisor; se vuelve a sanear al recibir. Requiere
## PROTOCOL_VERSION 3: una compilacion antigua lo meteria en la cola del motor.
const CHAT := 0xfe05
const CHAT_MAX_LEN := 200
const CHAT_MIN_INTERVAL_MS := 2000
## Espectadores: la vista publica que el anfitrion manda al rele para que la reparta. Es un tipo
## reservado del cable de control (0xfe0x), fuera del rango del motor: el rele lo intercepta y
## nunca lo reenvia al rival. Solo se emite cuando el rele confirma un observador enganchado
## ("watch_attached"), asi que una compilacion o un rele que no conocen la funcion no ven nunca
## este paquete. Un tipo desconocido que llegue al rival le termina la partida
## (duel_port_f.gd:2112), y esa es justo la razon del cerrojo.
const PUBLIC_VIEW := 0xfe10
## Latido del emisor: dos bytes que significan "sigo aqui y el tablero no ha cambiado". El relevo lo
## reparte como la instantanea, solo a los espectadores.
const PUBLIC_VIEW_BEAT := 0xfe11
const CLOSE_TIMEOUT_MS := 5000
const ONLINE_PING_EVERY := 10.0
const ONLINE_CONNECT_TIMEOUT_MS := 60000
## Reintentos al conectar con el rele: la instancia gratuita de Render se
## duerme entre sesiones y el primer intento puede fallar o expirar.
const ONLINE_CONNECT_MAX_ATTEMPTS := 3
const ONLINE_CONNECT_RETRY_DELAY_MS := 2000
## Un anfitrion desaparece de la lista si no se le oye en este tiempo (segundos).
const SESSION_TIMEOUT := 3.0
const ANNOUNCE_EVERY := 0.5
## Tipos que cuentan como paquetes en curso (5bd0f0, bits 21-24 de a58260).
const COUNTED := [0xf002, 0xf003, 0xf041, 0xf042, 0xf043, 0xf051, 0xf052, 0xf053, 0xf054, 0xf055,
		0xf056, 0xf05a, 0xf05b, 0xf071, 0xf073, 0xf081, 0xf082, 0xf091, 0xf092, 0xf0a1, 0xf0a2]

## Eleccion de un jugador en un efecto propio: u16 tipo, u16 secuencia, s32 respuesta, s32 valor.
const CUSTOM_PICK := 0xf0c0
## Respuestas recibidas aun no consumidas: secuencia -> [respuesta, valor].
var custom_inbox := {}

enum State { IDLE, HOSTING, BROWSING, JOINING, CONNECTED, CLOSED, CLOSING }
enum Transport { ENET, RELAY }

signal sessions_changed
signal connected
signal session_lost
signal room_code_ready(code: String)
signal chat_received(sender: String, text: String)
## Cuantos espectadores tiene la sala (lo dice el rele). La escena del duelo lo dibuja en la linea
## que separa los dos campos y el emisor de vista publica no manda nada mientras sea 0.
signal watch_count_changed(count: int)

var state := State.IDLE
var transport := Transport.ENET
var is_host := false
var game := ""
var local_name := ""
var remote_name := ""
## La version del rival tal como vino en su saludo, o vacio si su compilacion no la manda: el
## saludo de 4 campos es el de cualquier cliente anterior a este, y contra el se juega igual. Se
## lee SOLO del cable; una compilacion vieja nunca la envia, asi que vacio significa "no lo se",
## no "es la misma que la mia".
var peer_build := ""
var online_url := ""
var room_code := ""
var online_pool := "competitive"
## true when this session is a duel between friends: a challenge sent to, or accepted from, a
## player in my friend list. Friend duels award no ranked points. Matchmaking, a typed room code and
## a challenge between non-friends all leave it false and do score.
var friend_duel := false
var status_error := ""
var status_detail := ""
var peer_left_reason := ""
## Disconnect window (no rejoin exists): the scene sets grace_until_msec when it starts the countdown that precedes the
## forfeit win; in_grace() is true until then. peer_left_msec / last_peer_packet_msec time the relay's peer_left and the
## last game packet from the rival. Ten seconds is the owner's rule (voice note, 2026-12-11): a dropped player gets about
## ten seconds and then the survivor is declared the winner. It is not an instant win and not an open-ended wait.
const PEER_GRACE_MSEC := 10000
var grace_until_msec := 0
var peer_left_msec := 0
var last_peer_packet_msec := 0
## true si el rival aviso de que se dio la victoria por tiempo agotado (FORFEIT_NOTICE).
var peer_forfeited := false
## Cierres automaticos que el rival declara en su reclamacion. -1 = la reclamacion no traia cuenta
## (cliente anterior a este arreglo), que es un caso distinto de una cuenta de 0.
var peer_auto_ends := -1
## true si el rival se rindio (SURRENDER_NOTICE).
var peer_surrendered := false
## true si el rival concedio por tiempo agotado (TIMEOUT_NOTICE).
var peer_timed_out := false
## Partidas encontradas al buscar: {name, game, address, port, seen}.
var sessions: Array[Dictionary] = []
## Contador de paquetes en curso de Joey (5bd0f0): +1 al enviar, -1 al recibir los tipos de
## COUNTED. 4 bits con signo, como en a58260.
var in_flight := 0
## Error de la sesion (DAT_005f3230); distinto de 0 tras perderla.
var error := 0
## Sesion terminada por el otro lado, por error de red o por close().
var terminated := false
## Puerto ENet elegido por el anfitrion.
var game_port := GAME_PORT
## Ultima direccion a la que se llamo con join() (para mensajes y pruebas).
var joined_address := ""

var _peer: ENetMultiplayerPeer
var _ws: WebSocketPeer
var _ws_opened := false
var _ws_role_sent := false
var _ws_paired := false
## Observadores enganchados a esta sala. 0 = nadie mira: no se emite ni un byte de vista publica.
var observer_count := 0
## Emisor de la vista publica (duel/core/public_view_feed.gd); null fuera de un duelo.
var _public_view_feed: PublicViewFeed = null
var _ws_claim_code := ""
var _ws_ping_clock := 0.0
var _ws_ping_sent_msec := 0
## RTT medido en ms (-1 = aun sin medicion). En ENet sale del propio ENet
## (ACK de transporte de cada comando fiable); en el rele, del par ping/pong
## de control cada ONLINE_PING_EVERY segundos. No cambia ningun paquete.
var rtt_msec := -1
var _rtt_samples := 0
var _rtt_sum := 0
var _rtt_max := 0
var _rtt_log_clock := 0.0
var _enet_rtt_clock := 0.0
var _ws_connect_deadline := 0
var _ws_connect_attempt := 0
var _ws_retry_not_before := 0
var _chat_last_send_msec := 0
var _ws_last_rx_msec := 0
var _lost_pending := false
## When the pending loss was first seen by _poll; 0 while none. Bounds the wait for the application to drain _incoming.
var _lost_seen_msec := 0
const LOST_DRAIN_MAX_MSEC := 1500
var _close_requested := false
var _close_notice_sent := false
var _remote_close_requested := false
var _close_ack_sent := false
var _close_ack_received := false
var _disconnect_queued := false
var _close_deadline := 0
var _close_timed_out := false
## --lan-log: traza de la sesion en la consola (pruebas con dos instancias).
var _verbose := false
var _remote_peer := 0
var _hello_sent := false
var _hello_received := false
var _incoming: Array[PackedByteArray] = []
## Paquetes del juego entregados a la aplicacion (el reloj del duelo en red lo usa como
## senal de que el rival sigue jugando).
var received_packets := 0
## Paquetes que este lado puso en el cable (relay o ENet). Se manda con la fila de caida: un lado que
## envio 300 paquetes y recibio 3 no se cayo en el mismo sitio que uno que no movio ninguno.
var packets_sent := 0
## Cuando el relay emparejo la sala (0 = nunca). La fila de caida informa cuanto duro la sesion.
var _ws_paired_msec := 0
## Una sola fila por sesion: _finish_close puede entrar dos veces por el mismo corte.
var _drop_reported := false
var _query: PacketPeerUDP
var _discovery: PacketPeerUDP
var _announce_clock := 0.0
var _clock := 0.0


static func default_relay_url() -> String:
	return str(ProjectSettings.get_setting("online_duel/relay_url", "")).strip_edges()


static func normalize_relay_url(raw: String) -> String:
	var url: String = raw.strip_edges()
	if url == "":
		return ""
	if url.begins_with("https://"):
		url = "wss://" + url.substr(8)
	elif url.begins_with("http://"):
		url = "ws://" + url.substr(7)
	elif not url.begins_with("wss://") and not url.begins_with("ws://"):
		url = "wss://" + url
	while url.ends_with("/"):
		url = url.substr(0, url.length() - 1)
	return url


static func normalize_room_code(raw: String) -> String:
	var out: String = ""
	var cleaned: String = raw.strip_edges().to_upper()
	for i in cleaned.length():
		var code: int = cleaned.unicode_at(i)
		if code >= 0x0660 and code <= 0x0669:
			out += char(48 + (code - 0x0660))
		elif code >= 0x06F0 and code <= 0x06F9:
			out += char(48 + (code - 0x06F0))
		else:
			var ch: String = cleaned.substr(i, 1)
			if (ch >= "0" and ch <= "9") or (ch >= "A" and ch <= "Z"):
				out += ch
	return out.substr(0, 12)


func is_online() -> bool:
	return transport == Transport.RELAY


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_verbose = OS.get_cmdline_user_args().has("--lan-log")
	# La red se atiende antes que las escenas: lo recibido en un fotograma ya esta en la cola
	# cuando el motor la consulta.
	process_priority = -100


func _exit_tree() -> void:
	# Solo si hay algo abierto: avisar al rival antes de salir del juego.
	if _peer != null or _ws != null or _discovery != null or _query != null:
		_finish_close(false)


## 443790: crea la sesion como anfitrion con el nombre del jugador.
func host(player_name: String, game_id: String) -> int:
	_finish_close(false)
	_reset(player_name, game_id)
	_peer = ENetMultiplayerPeer.new()
	var err := ERR_CANT_CREATE
	for i in PORT_TRIES:
		err = _peer.create_server(GAME_PORT + i, 1)
		if err == OK:
			game_port = GAME_PORT + i
			break
		_peer = ENetMultiplayerPeer.new()
	if err != OK:
		_peer = null
		return err
	_peer.peer_connected.connect(_on_peer_connected)
	_peer.peer_disconnected.connect(_on_peer_disconnected)
	is_host = true
	state = State.HOSTING
	# Consultas de los invitados. Si el puerto esta ocupado por otro anfitrion del mismo equipo
	# se sigue anunciando por difusion.
	_query = PacketPeerUDP.new()
	if _query.bind(QUERY_PORT) != OK:
		_query = null
	_discovery = PacketPeerUDP.new()
	_discovery.set_broadcast_enabled(true)
	_discovery.bind(0)
	_announce_clock = ANNOUNCE_EVERY
	return OK


## 4437f0/443840: empieza a buscar partidas en la red local.
func browse(player_name: String, game_id: String) -> int:
	_finish_close(false)
	_reset(player_name, game_id)
	_discovery = PacketPeerUDP.new()
	_discovery.set_broadcast_enabled(true)
	# Escuchar los anuncios; si otra instancia del equipo ya tiene el puerto, basta con las
	# respuestas a las consultas, que llegan al puerto propio.
	if _discovery.bind(BEACON_PORT) != OK:
		_discovery = PacketPeerUDP.new()
		_discovery.set_broadcast_enabled(true)
		var err := _discovery.bind(0)
		if err != OK:
			_discovery = null
			return err
	state = State.BROWSING
	_announce_clock = ANNOUNCE_EVERY
	return OK


## 443860: se une a la partida elegida. La conexion termina en segundo plano: players() pasa a
## 2 cuando los dos lados se han saludado.
func join(address: String, port: int) -> int:
	_finish_close(false)
	_reset(local_name, game)
	_close_discovery()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(address, port)
	if err != OK:
		_peer = null
		return err
	_peer.peer_connected.connect(_on_peer_connected)
	_peer.peer_disconnected.connect(_on_peer_disconnected)
	is_host = false
	joined_address = address
	state = State.JOINING
	return OK


func _resolve_pool(pool: String) -> String:
	var p: String = pool.strip_edges().to_lower()
	if p in ["competitive", "sandbox"]:
		return p
	if is_instance_valid(Online):
		return Online.effective_pool()
	return "competitive"


## Crea una sala online en el servidor WebSocket (p. ej. Render) y espera codigo + rival.
func host_online(server_url: String, player_name: String, game_id: String, pool := "") -> int:
	var url: String = normalize_relay_url(server_url)
	if url == "":
		status_error = "missing_url"
		return ERR_INVALID_PARAMETER
	_finish_close(false)
	_reset(player_name, game_id)
	transport = Transport.RELAY
	online_url = url
	online_pool = _resolve_pool(pool)
	joined_address = url
	is_host = true
	_ws = WebSocketPeer.new()
	_ws.outbound_buffer_size = 65536
	_ws.inbound_buffer_size = 65536
	var err: int = _ws.connect_to_url(url)
	if err != OK:
		_ws = null
		status_error = "connect_failed"
		terminated = true
		return err
	state = State.HOSTING
	_ws_connect_deadline = Time.get_ticks_msec() + ONLINE_CONNECT_TIMEOUT_MS
	_log("online host [%s] -> %s" % [online_pool, url])
	return OK


## Se une a una sala online usando el codigo de 6 digitos generado por el anfitrion.
func join_online(server_url: String, code: String, player_name: String, game_id: String, pool := "") -> int:
	var url: String = normalize_relay_url(server_url)
	var clean_code: String = normalize_room_code(code)
	if url == "":
		status_error = "missing_url"
		return ERR_INVALID_PARAMETER
	if clean_code == "":
		status_error = "missing_code"
		return ERR_INVALID_PARAMETER
	_finish_close(false)
	_reset(player_name, game_id)
	transport = Transport.RELAY
	online_url = url
	room_code = clean_code
	online_pool = _resolve_pool(pool)
	joined_address = url
	is_host = false
	_ws = WebSocketPeer.new()
	_ws.outbound_buffer_size = 65536
	_ws.inbound_buffer_size = 65536
	var err: int = _ws.connect_to_url(url)
	if err != OK:
		_ws = null
		status_error = "connect_failed"
		terminated = true
		return err
	state = State.JOINING
	_ws_connect_deadline = Time.get_ticks_msec() + ONLINE_CONNECT_TIMEOUT_MS
	_log("online join %s [%s] -> %s" % [clean_code, online_pool, url])
	return OK


## Une a una sala reservada por matchmaking usando claimCode (orden libre anfitrion/invitado).
func claim_online_match(server_url: String, code: String, as_host: bool, player_name: String, game_id: String, pool := "") -> int:
	var clean_code: String = normalize_room_code(code)
	if not as_host:
		return join_online(server_url, clean_code, player_name, game_id, pool)
	var url: String = normalize_relay_url(server_url)
	if url == "" or clean_code == "":
		status_error = "missing_url" if url == "" else "missing_code"
		return ERR_INVALID_PARAMETER
	_finish_close(false)
	_reset(player_name, game_id)
	transport = Transport.RELAY
	online_url = url
	room_code = clean_code
	online_pool = _resolve_pool(pool)
	_ws_claim_code = clean_code
	joined_address = url
	is_host = true
	_ws = WebSocketPeer.new()
	_ws.outbound_buffer_size = 65536
	_ws.inbound_buffer_size = 65536
	var err: int = _ws.connect_to_url(url)
	if err != OK:
		_ws = null
		status_error = "connect_failed"
		terminated = true
		return err
	state = State.HOSTING
	_ws_connect_deadline = Time.get_ticks_msec() + ONLINE_CONNECT_TIMEOUT_MS
	_log("online claim host %s [%s] -> %s" % [clean_code, online_pool, url])
	return OK


## 4438d0: deja de anunciar y solicita cierre fiable. La cola final pertenece
## al motor: se entrega antes de confirmar el cierre, sin demoras artificiales.
func close() -> void:
	_close_discovery()
	if _close_requested:
		return
	var has_link: bool = (_ws != null and _ws_paired) if transport == Transport.RELAY else (_peer != null)
	if has_link and _remote_peer != 0 and state in [State.CONNECTED, State.CLOSING]:
		_close_requested = true
		_begin_closing()
		# Si el rival ya solicito cierre, su ACK basta; no crear otro intercambio.
		if is_host or not _remote_close_requested:
			_send_close_notice()
		return
	_finish_close(false)


func _begin_closing() -> void:
	state = State.CLOSING
	if _close_deadline == 0:
		_close_deadline = Time.get_ticks_msec() + CLOSE_TIMEOUT_MS


## Antes de cerrar por tiempo agotado del rival: el rival no cuenta nuestro cierre como victoria suya.
func send_forfeit_claim(auto_ends: int) -> void:
	var has_link: bool = (_ws != null and _ws_paired) if transport == Transport.RELAY else (_peer != null)
	if has_link and _remote_peer != 0 and state == State.CONNECTED:
		_send_control(FORFEIT_NOTICE, auto_ends)


## Rendicion voluntaria: avisa al rival antes de cerrar para que cuente como victoria suya.
func send_timeout_concede() -> void:
	var has_link: bool = (_ws != null and _ws_paired) if transport == Transport.RELAY else (_peer != null)
	if has_link and _remote_peer != 0 and state == State.CONNECTED:
		_send_control(TIMEOUT_NOTICE)


func send_surrender() -> void:
	var has_link: bool = (_ws != null and _ws_paired) if transport == Transport.RELAY else (_peer != null)
	if has_link and _remote_peer != 0 and state == State.CONNECTED:
		_send_control(SURRENDER_NOTICE)


func _send_close_notice() -> void:
	if not _close_notice_sent:
		_close_notice_sent = true
		_send_control(CLOSE_NOTICE)


func _send_control(kind: int, value := -1) -> void:
	var packet := PackedByteArray()
	packet.resize(4 if value >= 0 else 2)
	packet.encode_u16(0, kind)
	if value >= 0:
		# Carga opcional. Un cliente anterior solo lee los dos primeros bytes, asi que añadirla no
		# cambia el significado del aviso para el.
		packet.encode_u16(2, clampi(value, 0, 0xffff))
	_put_raw_packet(packet)


func _put_raw_packet(packet: PackedByteArray) -> bool:
	if transport == Transport.RELAY:
		if _ws == null or not _ws_paired or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			return false
		if _ws.send(packet, WebSocketPeer.WRITE_MODE_BINARY) == OK:
			packets_sent += 1
			return true
		return false
	if _peer == null or _remote_peer == 0:
		return false
	_peer.set_transfer_mode(MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	_peer.set_transfer_channel(0)
	_peer.set_target_peer(_remote_peer)
	return _peer.put_packet(packet) == OK


func _send_hello() -> void:
	var payload := PackedByteArray()
	payload.resize(2)
	payload.encode_u16(0, HELLO)
	# El quinto campo es la version de ESTA compilacion, y va al final a proposito: un cliente
	# anterior lee parts[2] y parts[3] y solo exige size>=4, asi que ignora lo que venga detras.
	# Sin salto de linea en el valor: el sello es una sola palabra con guiones.
	payload.append_array(("%s\n%s\n%s\n%d\n%s" % [HELLO_MAGIC, game, local_name, PROTOCOL_VERSION,
		BuildInfo.text().strip_edges().replace("\n", " ")]).to_utf8_buffer())
	if _put_raw_packet(payload):
		_hello_sent = true


## TEST-ONLY: with LAN_TRACE=1 in the environment, one line per step of the close path, so a rig run can show
## which branch a client took. Inert (prints nothing) unless the variable is set; no behaviour change.
func _trace(what: String) -> void:
	if OS.has_environment("LAN_TRACE"):
		print("[lantrace %d] %s state=%d terminated=%s lost_pending=%s peer_left=[%s] close_req=%s remote_close=%s" % [Time.get_ticks_msec(), what, state, str(terminated), str(_lost_pending), peer_left_reason, str(_close_requested), str(_remote_close_requested)])


func _finish_close(lost: bool) -> void:
	_trace("finish_close lost=%s" % str(lost))
	# The one path that used to write nothing. A duel whose link dies never reaches the result screen
	# (Game.lan_lost -> open_title), so the local match log has no row for it and nothing anywhere
	# counted a drop. The row is sent BEFORE the socket is torn down, from state that is still here:
	# who I was, which room, how long the room lived, what I sent and received, and why the relay or
	# my own link said it ended. A finished duel does not come through here with lost=true, so this
	# cannot turn into a counter for the duels that did not drop.
	if lost:
		report_drop("")
	_close_discovery()
	if _peer != null:
		_peer.close()
		_peer = null
	if _ws != null:
		if _ws.get_ready_state() in [WebSocketPeer.STATE_CONNECTING, WebSocketPeer.STATE_OPEN]:
			_ws.close(1000, "closed")
		_ws = null
	_ws_opened = false
	_ws_role_sent = false
	_ws_paired = false
	_ws_ping_clock = 0.0
	_ws_connect_deadline = 0
	_remote_peer = 0
	_lost_pending = false
	if state != State.IDLE:
		state = State.CLOSED
	terminated = true
	# Preserve _incoming until the application receives the last native packet.
	if lost:
		error = 0x80158160
		session_lost.emit()


## 444220: jugadores en la sesion (el propio cuenta). Vale 2 con el saludo hecho.
func players() -> int:
	if terminated:
		return 0
	if transport == Transport.RELAY:
		if _ws == null:
			return 0
	elif _peer == null:
		return 0
	return 2 if state in [State.CONNECTED, State.CLOSING] else 1


func active() -> bool:
	return players() == 2


## 443e40/443e60: envia un paquete (tipo u16 + datos) al otro jugador, fiable y en orden.
## 5bd0f0(tipo, 1) cuenta los tipos que esperan respuesta.
func _note_rtt(sample: int) -> void:
	if sample <= 0:
		return
	rtt_msec = sample
	_rtt_samples += 1
	_rtt_sum += sample
	_rtt_max = maxi(_rtt_max, sample)
	_log("rtt muestra: %d ms" % sample)


func rtt_avg_msec() -> int:
	if _rtt_samples == 0:
		return -1
	return int(round(_rtt_sum / float(_rtt_samples)))


func rtt_max_msec() -> int:
	return _rtt_max if _rtt_samples > 0 else -1


func send(packet: PackedByteArray) -> bool:
	if packet.size() >= 2:
		_count(packet.decode_u16(0), 1)
		_log("envia %x (%d bytes)" % [packet.decode_u16(0), packet.size()])
		NetLatencyTrace.mark("tx:%x" % packet.decode_u16(0))
	if _remote_peer == 0 or terminated or state == State.CLOSING:
		return false
	return _put_raw_packet(packet)


## Saca la respuesta del rival con esa secuencia ([respuesta, valor]) o [] si aun no llego.
func take_custom(seq: int) -> Array:
	_poll()
	if not custom_inbox.has(seq):
		return []
	var r: Array = custom_inbox[seq]
	custom_inbox.erase(seq)
	return r


## Quita controles y limita el largo: defensa propia aunque el emisor ya sanea.
static func sanitize_chat(text: String) -> String:
	var out := ""
	for ch in text.strip_edges():
		var c: int = ch.unicode_at(0)
		if c < 0x20 or c == 0x7f:
			continue
		out += ch
		if out.length() >= CHAT_MAX_LEN:
			break
	return out


## Envia un mensaje de chat al rival (una vez cada CHAT_MIN_INTERVAL_MS; el
## texto vacio o saneado a vacio no se envia).
func send_chat(text: String) -> bool:
	var clean := sanitize_chat(text)
	if clean == "" or state != State.CONNECTED:
		return false
	var now := Time.get_ticks_msec()
	if now - _chat_last_send_msec < CHAT_MIN_INTERVAL_MS:
		return false
	_chat_last_send_msec = now
	return send_message(CHAT, clean.to_utf8_buffer())


## Ayuda: arma tipo + datos y lo envia.
func send_message(kind: int, payload := PackedByteArray()) -> bool:
	var packet := PackedByteArray()
	packet.resize(2)
	packet.encode_u16(0, kind & 0xffff)
	packet.append_array(payload)
	return send(packet)


## --- Espectadores: vista publica -------------------------------------------------------------

## La escena del duelo entrega aqui de donde sale la vista publica (normalmente
## func() -> Dictionary: return PublicView.snapshot(_duel)). Sin fuente no se emite nada.
func set_public_view_source(source: Callable) -> void:
	_public_view_feed = PublicViewFeed.new(source, _send_public_view)


## Fin del duelo: una ultima instantanea para que el espectador no se quede con un tablero viejo.
func clear_public_view_source() -> void:
	if _public_view_feed != null:
		flush_public_view()
	_public_view_feed = null


## El estado pudo cambiar (sale un comando de la cola). Solo marca; el envio lo decide el tick.
func mark_public_view_dirty() -> void:
	if _public_view_feed != null:
		_public_view_feed.mark()


func flush_public_view() -> void:
	if _public_view_feed != null:
		_public_view_feed.flush(Time.get_ticks_msec(), observer_count)


func _tick_public_view() -> void:
	if _public_view_feed == null:
		return
	_public_view_feed.tick(Time.get_ticks_msec(), observer_count)


## PUBLIC_VIEW va por el cable de control y el rele lo reparte a los observadores, nunca al rival.
## Se niega a enviar si el rele no ha confirmado un observador o si la sala no esta emparejada.
## Por que no puede salir una instantanea ahora mismo, o "" si puede. Dos candados independientes: el
## interruptor del anfitrion ("pueden verme") y el contador que confirma el relevo. Devuelve el motivo
## para que una prueba pueda distinguirlos: "false" a secas no dice cual de los dos cerro la puerta.
func public_view_block_reason() -> String:
	if not LauncherSettings.allow_watch:
		return "watch_off"
	if observer_count <= 0:
		return "no_observers"
	if not _ws_paired or _ws == null:
		return "no_relay"
	if _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return "relay_closed"
	return ""


## PUBLIC_VIEW y PUBLIC_VIEW_BEAT van por el cable de control y el relevo los reparte a los
## observadores, nunca al rival.
func _send_public_view(kind: int, payload: String) -> bool:
	if public_view_block_reason() != "":
		return false
	var body := payload.to_utf8_buffer()
	var packet := PackedByteArray()
	packet.resize(2 + body.size())
	packet.encode_u16(0, kind)
	for i in body.size():
		packet[2 + i] = body[i]
	return _put_raw_packet(packet)


## 444140: saca el siguiente paquete recibido; vacio si no hay. Descuenta los paquetes en curso
## como 5bd2d0 tras leer (5bd0f0(tipo, 0)).
func receive() -> PackedByteArray:
	_poll()
	if _incoming.is_empty():
		return PackedByteArray()
	var packet: PackedByteArray = _incoming.pop_front()
	_count(packet.decode_u16(0), 0)
	_log("recibe %x (%d bytes)" % [packet.decode_u16(0), packet.size()])
	NetLatencyTrace.mark("rx:%x" % packet.decode_u16(0))
	return packet


## Reencola al frente paquetes leidos antes de la transicion de escena (p. ej. janken).
func requeue_packets(packets: Array[PackedByteArray]) -> void:
	for i in range(packets.size() - 1, -1, -1):
		_incoming.push_front(packets[i])


## Reencola paquetes ya extraidos con receive() restaurando el contador in_flight.
func requeue_received_packets(packets: Array[PackedByteArray]) -> void:
	for i in range(packets.size() - 1, -1, -1):
		var packet: PackedByteArray = packets[i]
		if packet.size() >= 2:
			_count(packet.decode_u16(0), 1)
		_incoming.push_front(packet)


## 5bdad0 (parte de red): hay paquetes propios sin respuesta.
func waiting() -> bool:
	return in_flight > 0


func _count(kind: int, sending: int) -> void:
	if not COUNTED.has(kind & 0xffff):
		return
	var value := in_flight + (1 if sending != 0 else -1)
	# Campo de 4 bits con signo (bits 21-24): -8..7.
	in_flight = ((value + 8) & 15) - 8


func _log(text: String) -> void:
	if _verbose:
		print("[lan %s] %s" % ["anfitrion" if is_host else "invitado", text])


func _reset(player_name: String, game_id: String) -> void:
	custom_inbox = {}
	transport = Transport.ENET
	online_url = ""
	room_code = ""
	online_pool = "competitive"
	friend_duel = false
	status_error = ""
	status_detail = ""
	peer_left_reason = ""
	grace_until_msec = 0
	peer_left_msec = 0
	last_peer_packet_msec = 0
	peer_forfeited = false
	peer_auto_ends = -1
	peer_surrendered = false
	peer_timed_out = false
	_ws_opened = false
	_ws_role_sent = false
	_ws_paired = false
	observer_count = 0
	_public_view_feed = null
	_ws_claim_code = ""
	_ws_ping_clock = 0.0
	_ws_connect_deadline = 0
	_ws_connect_attempt = 0
	_ws_retry_not_before = 0
	_chat_last_send_msec = 0
	_ws_last_rx_msec = 0
	_ws_paired_msec = 0
	_drop_reported = false
	packets_sent = 0
	_lost_pending = false
	_close_requested = false
	_close_notice_sent = false
	_remote_close_requested = false
	_close_ack_sent = false
	_close_ack_received = false
	_disconnect_queued = false
	_close_deadline = 0
	_close_timed_out = false
	local_name = PlayerName.cap(player_name)
	game = game_id
	remote_name = ""
	peer_build = ""
	sessions.clear()
	in_flight = 0
	error = 0
	terminated = false
	_hello_sent = false
	_hello_received = false
	_incoming.clear()
	_remote_peer = 0
	game_port = GAME_PORT
	joined_address = ""
	_ws_ping_sent_msec = 0
	rtt_msec = -1
	_rtt_samples = 0
	_rtt_sum = 0
	_rtt_max = 0
	_rtt_log_clock = 0.0
	_enet_rtt_clock = 0.0


func _close_discovery() -> void:
	if _query != null:
		_query.close()
		_query = null
	if _discovery != null:
		_discovery.close()
		_discovery = null


func _process(delta: float) -> void:
	_clock += delta
	_poll()
	if transport == Transport.RELAY and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws_ping_clock += delta
		if _ws_ping_clock >= ONLINE_PING_EVERY:
			_ws_ping_clock = 0.0
			_ws_ping_sent_msec = Time.get_ticks_msec()
			_ws.send_text('{"type":"ping"}')
	if state == State.CONNECTED:
		if transport == Transport.ENET and _peer != null and _remote_peer != 0:
			_enet_rtt_clock += delta
			if _enet_rtt_clock >= 1.0:
				_enet_rtt_clock = 0.0
				var ep := _peer.get_peer(_remote_peer)
				if ep != null:
					_note_rtt(int(ep.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
		_rtt_log_clock += delta
		if _rtt_log_clock >= 30.0:
			_rtt_log_clock = 0.0
			if _rtt_samples > 0:
				_log("rtt: actual %d ms, media %d ms, max %d ms (%d muestras)" % [rtt_msec, rtt_avg_msec(), rtt_max_msec(), _rtt_samples])
	if _discovery == null and _query == null:
		return
	_announce_clock += delta
	if _announce_clock >= ANNOUNCE_EVERY:
		_announce_clock = 0.0
		if state == State.HOSTING and _remote_peer == 0:
			_announce()
		elif state == State.BROWSING:
			_ask()
	_read_discovery()
	if state == State.BROWSING:
		var before := sessions.size()
		sessions = sessions.filter(func(s: Dictionary) -> bool: return _clock - float(s["seen"]) < SESSION_TIMEOUT)
		if sessions.size() != before:
			sessions_changed.emit()


func _handle_game_packet(packet: PackedByteArray) -> void:
	var kind: int = packet.decode_u16(0)
	last_peer_packet_msec = Time.get_ticks_msec()
	if kind == HELLO:
		_on_hello(packet)
		return
	if kind == FORFEIT_NOTICE:
		peer_forfeited = true
		peer_auto_ends = packet.decode_u16(2) if packet.size() >= 4 else -1
		return
	if kind == SURRENDER_NOTICE:
		peer_surrendered = true
		return
	if kind == TIMEOUT_NOTICE:
		peer_timed_out = true
		return
	if kind == CLOSE_NOTICE:
		_remote_close_requested = true
		if not _close_requested and peer_left_reason == "":
			peer_left_reason = "remote_close"
		_begin_closing()
		if is_host:
			_send_close_notice()
		return
	if kind == CLOSE_ACK:
		_close_ack_received = true
		return
	if kind == CHAT:
		var chat_text := sanitize_chat(packet.slice(2).get_string_from_utf8())
		if chat_text != "":
			chat_received.emit(remote_name, chat_text)
		return
	if kind == CUSTOM_PICK:
		# Eleccion del rival en un efecto propio (CustomDuelOps): no es un paquete del motor.
		if packet.size() >= 12:
			custom_inbox[int(packet.decode_u16(2))] = [packet.decode_s32(4), packet.decode_s32(8)]
		return
	received_packets += 1
	_incoming.append(packet)


func _poll() -> void:
	if transport == Transport.RELAY:
		_poll_relay()
		return
	if _peer == null:
		return
	# ENet signals run inside poll(). Always retain queued application packets
	# before processing disconnection; close controls are reliable and ordered.
	_peer.poll()
	while _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		var packet := _peer.get_packet()
		if from != _remote_peer or packet.size() < 2:
			continue
		_handle_game_packet(packet)
	if _lost_pending:
		if _incoming.size() > 0 and Time.get_ticks_msec() % 1000 < 20:
			_trace("stuck: lost_pending incoming=%d" % _incoming.size())
		if _lost_drain_done(): _lose()
		return
	if state == State.CLOSING:
		if _remote_close_requested and not _close_ack_sent and _incoming.is_empty():
			_send_control(CLOSE_ACK)
			_close_ack_sent = true
		# peer_disconnect_later waits for ENet's reliable outgoing queue. The
		# explicit ACK also proves the remote application consumed the payload,
		# so ENetMultiplayerPeer's client close cannot discard an unread f003.
		# Only the ENet server initiates the physical disconnect. Simultaneous
		# native close requests must not produce two concurrent disconnects.
		if is_host and _close_notice_sent and _close_ack_received and _incoming.is_empty() and not _disconnect_queued:
			_disconnect_queued = true
			_peer.get_peer(_remote_peer).peer_disconnect_later()
			_peer.host.flush()
		if Time.get_ticks_msec() >= _close_deadline:
			_close_timed_out = true
			_finish_close(true)
		return
	# El invitado no llego a conectar (anfitrion desaparecido o lleno).
	if state == State.JOINING and _remote_peer == 0 \
			and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_lose()


## Reintenta la conexion WebSocket con el rele (Render duerme la instancia
## gratuita): hasta ONLINE_CONNECT_MAX_ATTEMPTS intentos con una pausa corta.
## Devuelve true mientras el reintento este en curso o programado.
func _retry_ws_connect() -> bool:
	if transport != Transport.RELAY or _ws_opened or _ws_paired:
		return false
	if _ws_connect_attempt >= ONLINE_CONNECT_MAX_ATTEMPTS - 1:
		return false
	var now := Time.get_ticks_msec()
	if _ws_retry_not_before == 0:
		_ws_retry_not_before = now + ONLINE_CONNECT_RETRY_DELAY_MS
	if now < _ws_retry_not_before:
		return true
	_ws_retry_not_before = 0
	_ws_connect_attempt += 1
	if _ws != null and _ws.get_ready_state() in [WebSocketPeer.STATE_CONNECTING, WebSocketPeer.STATE_OPEN]:
		_ws.close()
	_ws = WebSocketPeer.new()
	_ws.outbound_buffer_size = 65536
	_ws.inbound_buffer_size = 65536
	var err: int = _ws.connect_to_url(joined_address)
	if err != OK:
		_ws = null
		return false
	_ws_connect_deadline = Time.get_ticks_msec() + ONLINE_CONNECT_TIMEOUT_MS
	_log("reintento conexion online %d/%d -> %s" % [_ws_connect_attempt + 1, ONLINE_CONNECT_MAX_ATTEMPTS, joined_address])
	return true


func _poll_relay() -> void:
	if _ws == null:
		return
	_ws.poll()
	var ws_state: int = _ws.get_ready_state()
	if ws_state == WebSocketPeer.STATE_CONNECTING:
		if _ws_connect_deadline > 0 and Time.get_ticks_msec() >= _ws_connect_deadline:
			if not _retry_ws_connect():
				status_error = "timeout"
				_finish_close(true)
		return
	if ws_state == WebSocketPeer.STATE_OPEN:
		_ws_opened = true
		if _ws_last_rx_msec == 0:
			_ws_last_rx_msec = Time.get_ticks_msec()
		if not _ws_role_sent:
			_ws_role_sent = true
			var req: Dictionary = {
				"type": "host" if is_host else "join",
				"game": game,
				"name": local_name,
				"pool": online_pool,
				# El interruptor "pueden verme" viaja con la conexion: el relevo decide con el si la
				# sala entra en la lista y si acepta un espectador, y aqui se vuelve a leer antes de
				# emitir. Un cliente no puede abrir la sala de un jugador que lo tiene apagado.
				"allowWatch": LauncherSettings.allow_watch
			}
			if is_instance_valid(Online) and Online.token != "":
				req["token"] = Online.token
			if is_host and _ws_claim_code != "":
				req["claimCode"] = _ws_claim_code
			elif not is_host:
				req["code"] = room_code
			_ws.send_text(JSON.stringify(req))
	while _ws != null and _ws.get_available_packet_count() > 0:
		_ws_last_rx_msec = Time.get_ticks_msec()
		var packet: PackedByteArray = _ws.get_packet()
		if _ws.was_string_packet():
			_on_relay_control(packet.get_string_from_utf8())
		elif _ws_paired and packet.size() >= 2:
			_handle_game_packet(packet)
	_tick_public_view()
	if _ws == null:
		return
	if state == State.CONNECTED and _ws_paired and not _close_requested and not _remote_close_requested and not _lost_pending:
		if _ws_last_rx_msec > 0 and Time.get_ticks_msec() - _ws_last_rx_msec > 35000:
			status_error = "timeout"
			if peer_left_reason == "":
				peer_left_reason = "local_timeout"
			_lose()
			return
	if ws_state == WebSocketPeer.STATE_CLOSING or ws_state == WebSocketPeer.STATE_CLOSED:
		if not _ws_opened and not _ws_paired and _retry_ws_connect():
			return
		if not _ws_opened and status_error == "":
			status_error = "connect_failed"
		if _ws_paired:
			if peer_left_reason == "" and not (_close_requested or _remote_close_requested):
				peer_left_reason = "local_disconnect"
			_lost_pending = true
		else:
			_finish_close(not (_close_requested or _remote_close_requested))
			return
	if _lost_pending:
		if _incoming.size() > 0 and Time.get_ticks_msec() % 1000 < 20:
			_trace("stuck: lost_pending incoming=%d" % _incoming.size())
		if _lost_drain_done():
			_lose()
		return
	if state == State.CLOSING:
		if _remote_close_requested and not _close_ack_sent and _incoming.is_empty():
			_send_control(CLOSE_ACK)
			_close_ack_sent = true
		if is_host and _close_notice_sent and _close_ack_received and _incoming.is_empty() and not _disconnect_queued:
			_disconnect_queued = true
			_ws.close(1000, "done")
		if Time.get_ticks_msec() >= _close_deadline:
			_close_timed_out = true
			_finish_close(true)


func _on_relay_control(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed
	var kind: String = str(msg.get("type", ""))
	match kind:
		"hosted":
			room_code = str(msg.get("code", ""))
			var h_pool: String = str(msg.get("pool", ""))
			if h_pool in ["competitive", "sandbox"]:
				online_pool = h_pool
			_log("sala online lista: %s [%s]" % [room_code, online_pool])
			room_code_ready.emit(room_code)
		"ready":
			var code_val: String = str(msg.get("code", ""))
			if code_val != "":
				room_code = code_val
			var r_pool: String = str(msg.get("pool", ""))
			if r_pool in ["competitive", "sandbox"]:
				online_pool = r_pool
			_ws_paired = true
			_ws_paired_msec = Time.get_ticks_msec()
			_remote_peer = 1
			# Who the opponent is, kept where the match log reads it. The room's ready message carries
			# the name and, from the relay that sends it, the id; without the id record_online_match
			# refuses the row (online_service.gd:951), which is why a hosted duel used to leave no
			# history at all. A relay that predates the field sends no id and the row is simply lost.
			var opp_name: String = str(msg.get("opponent", ""))
			var opp_id: String = str(msg.get("opponentId", ""))
			if is_instance_valid(Online):
				if opp_name != "":
					Online.opponent_name = opp_name
				if opp_id != "":
					Online.opponent_id = opp_id
			_log("rival online emparejado (%s #%s)" % [opp_name, opp_id])
			_send_hello()
		"peer_left":
			peer_left_reason = str(msg.get("reason", "peer_left"))
			if peer_left_reason == "":
				peer_left_reason = "peer_left"
			peer_left_msec = Time.get_ticks_msec()
			_log("rival online desconectado (%s)" % peer_left_reason)
			_lost_pending = true
		"watch_attached":
			# El rele dice cuantos observadores tiene la sala. Es lo unico que abre el grifo de la
			# vista publica: sin este mensaje no sale ni un byte.
			var watchers_before: int = observer_count
			observer_count = maxi(0, int(msg.get("count", 0)))
			if watchers_before <= 0 and observer_count > 0:
				# El primer espectador entra a mitad de partida: tiene que recibir el tablero de ahora,
				# no el siguiente cambio. Sin esto el visor se queda en blanco hasta que alguien juega,
				# y con el latido encendido se ve "en vivo" y vacio, que es peor que no ver nada.
				mark_public_view_dirty()
				flush_public_view()
			_log("observadores: %d" % observer_count)
			watch_count_changed.emit(observer_count)
		"error":
			status_error = str(msg.get("code", "error"))
			var exp_pool: String = str(msg.get("expectedPool", ""))
			status_detail = exp_pool if exp_pool != "" else str(msg.get("expectedGame", ""))
			if status_error == "account_banned":
				status_detail = str(msg.get("caseId", ""))
			_log("error online: %s (%s)" % [status_error, status_detail])
			_finish_close(true)
		"pong":
			if _ws_ping_sent_msec > 0:
				_note_rtt(Time.get_ticks_msec() - _ws_ping_sent_msec)
				_ws_ping_sent_msec = 0


func _on_peer_connected(id: int) -> void:
	if _remote_peer != 0:
		# Partida de dos: el anfitrion rechaza a un tercero (create_server ya limita a uno).
		_peer.disconnect_peer(id)
		return
	_remote_peer = id
	_log("conectado %d" % id)
	_close_discovery()
	_send_hello()


func _on_hello(packet: PackedByteArray) -> void:
	var parts := packet.slice(2).get_string_from_utf8().split("\n")
	# Sin quinto campo el rival es anterior a la version en el saludo: no se sabe su version y se
	# juega igual. Esto NO se toca en la rama de abajo porque ahi ya se decidio el saludo.
	peer_build = parts[4].strip_edges() if parts.size() >= 5 else ""
	if parts.size() >= 3 and parts[0] == MAGIC and parts[1] == game:
		# Compilacion antigua (saludo sin version): se acepta y se avisa. El usuario pidio que una
		# version nueva pueda jugar contra una vieja; el rechazo se cambio por un aviso (ver VERSION-WARN).
		_log("VERSION-WARN rival con protocolo antiguo (sin numero), actual %d" % PROTOCOL_VERSION)
		remote_name = parts[2]
		_hello_received = true
		state = State.CONNECTED
		connected.emit()
		return
	if parts.size() >= 4 and parts[0] == HELLO_MAGIC and parts[1] == game and parts[3] != str(PROTOCOL_VERSION):
		# Aviso, no rechazo: una version nueva debe poder jugar contra una vieja.
		_log("VERSION-WARN protocolo distinto: rival %s, propia %d" % [parts[3], PROTOCOL_VERSION])
	if parts.size() < 4 or parts[0] != HELLO_MAGIC or parts[1] != game:
		# Otro programa u otro juego: no es un rival valido.
		_log("saludo invalido: %s" % str(parts))
		_lost_pending = true
		return
	remote_name = parts[2]
	_log("saludo de %s" % remote_name)
	_hello_received = true
	state = State.CONNECTED
	connected.emit()


## Rechaza al rival por version distinta: la sesion se cierra antes de `connected`, sin duelo.
func _reject_version(remote_version: String) -> void:
	status_error = "version_mismatch"
	status_detail = remote_version
	_lost_pending = true


func _on_peer_disconnected(id: int) -> void:
	_log("desconectado %d (rival %d)" % [id, _remote_peer])
	_trace("peer_disconnected")
	if id == _remote_peer:
		_lost_pending = true


## 0xffff0016 en 443aa0: DAT_005f3230 = 0x80158160 y la sesion deja de valer.
## One row per socket end that produced no result. Called from _finish_close(lost) and, for the case
## that has no socket event at all, from the duel's stall clock (reason "opponent_silent"). Fire and
## forget: the post must never change what the duel does, and a relay that lacks the route answers 404.
func report_drop(reason_override: String) -> void:
	if _drop_reported or transport != Transport.RELAY or not _ws_paired:
		return
	_drop_reported = true
	var why: String = reason_override.strip_edges()
	if why == "":
		why = peer_left_reason
	if why == "":
		why = "local_lost"
	var lasted: int = -1
	if _ws_paired_msec > 0:
		lasted = maxi(0, Time.get_ticks_msec() - _ws_paired_msec)
	var focused := true
	if is_instance_valid(Online):
		focused = Online.app_focused
	var fields: Dictionary = {
		"role": "host" if is_host else "guest",
		"room": room_code,
		"build": BuildInfo.text().strip_edges().replace("\n", " "),
		"reason": why,
		"ms": lasted,
		"sent": packets_sent,
		"received": received_packets,
		"focused": focused,
		"game": game,
		"pool": online_pool
	}
	_log("fila de caida: %s" % JSON.stringify(fields))
	if is_instance_valid(Online):
		Online.report_online_drop(fields)


## True while the 30 s disconnect window runs: the session is already terminated but the duel still counts the rival as
## coming back, so waits on his answers must not auto-answer.
func in_grace() -> bool:
	return grace_until_msec > 0 and Time.get_ticks_msec() < grace_until_msec


## Relay reasons that open the window. remote_close (the rival chose to leave), local_* (my own link) and surrender do not.
func grace_eligible() -> bool:
	return peer_left_reason in ["disconnected", "error", "timeout"] and not peer_surrendered and not peer_forfeited and not peer_timed_out


## Window start: the last moment the rival's link was known alive, not the moment this side was told. The owner's rule
## is ten seconds for the player who dropped, and a window that starts at the relay's notice spends the relay's own
## detection delay out of those ten - the dropped player gets less than he was promised. So it starts at his last packet.
## One exception, because "last packet" is not "last alive": a rival who was thinking when his link died can have been
## silent for longer than the whole window, and starting there would hand the survivor an instant win. In that case the
## window starts one length before the notice, which is the earliest start that still gives the dropped player his ten.
func grace_start_msec() -> int:
	if last_peer_packet_msec <= 0:
		return peer_left_msec
	# If his last packet is older than the whole window, his link died somewhere we cannot see: he may
	# have been thinking. Start at the notice so he still gets his ten seconds instead of losing at once.
	if peer_left_msec - last_peer_packet_msec > PEER_GRACE_MSEC:
		return peer_left_msec
	return last_peer_packet_msec


## True when the session may end: the application drained _incoming, or it has not for LOST_DRAIN_MAX_MSEC. _finish_close keeps
## _incoming, so receive() still hands out the remaining packets after terminated is set.
func _lost_drain_done() -> bool:
	if _incoming.is_empty():
		return true
	if _lost_seen_msec == 0:
		_lost_seen_msec = Time.get_ticks_msec()
	return Time.get_ticks_msec() - _lost_seen_msec >= LOST_DRAIN_MAX_MSEC


func _lose() -> void:
	_lost_pending = false
	_lost_seen_msec = 0
	_trace("lose")
	if terminated:
		return
	_log("sesion terminada")
	_finish_close(not (_close_requested or _remote_close_requested))


func _beacon_payload() -> PackedByteArray:
	return ("%s\n%s\n%d\n%s" % [MAGIC, game, game_port, local_name]).to_utf8_buffer()


## Anfitrion: anuncio por difusion (y por la interfaz local, para dos instancias en un equipo).
func _announce() -> void:
	var payload := _beacon_payload()
	for target in _broadcast_targets():
		_discovery.set_dest_address(target, BEACON_PORT)
		_discovery.put_packet(payload)


## Invitado: consulta a los anfitriones; responden por unicast al puerto de origen.
func _ask() -> void:
	var payload := ("%s\n%s\n?" % [MAGIC, game]).to_utf8_buffer()
	for target in _broadcast_targets():
		_discovery.set_dest_address(target, QUERY_PORT)
		_discovery.put_packet(payload)


func _broadcast_targets() -> PackedStringArray:
	var targets := PackedStringArray(["255.255.255.255", "127.0.0.1"])
	# Difusion dirigida de cada red IPv4 privada: algunos sistemas no sacan 255.255.255.255 por
	# todas las interfaces.
	for address in IP.get_local_addresses():
		if address.count(".") != 3 or address.begins_with("127.") or address.begins_with("169.254."):
			continue
		var octets := address.split(".")
		var directed := "%s.%s.%s.255" % [octets[0], octets[1], octets[2]]
		if not targets.has(directed):
			targets.append(directed)
	return targets


func _read_discovery() -> void:
	if _query != null:
		while _query.get_available_packet_count() > 0:
			var data := _query.get_packet()
			var parts := data.get_string_from_utf8().split("\n")
			if parts.size() >= 3 and parts[0] == MAGIC and parts[1] == game and parts[2] == "?" \
					and state == State.HOSTING and _remote_peer == 0:
				_query.set_dest_address(_query.get_packet_ip(), _query.get_packet_port())
				_query.put_packet(_beacon_payload())
	if _discovery == null:
		return
	while _discovery.get_available_packet_count() > 0:
		var data := _discovery.get_packet()
		var address := _discovery.get_packet_ip()
		if state != State.BROWSING:
			continue
		var parts := data.get_string_from_utf8().split("\n")
		if parts.size() < 4 or parts[0] != MAGIC or parts[1] != game or not parts[2].is_valid_int():
			continue
		_found(parts[3], address, int(parts[2]))


func _found(host_name: String, address: String, port: int) -> void:
	for s in sessions:
		if int(s["port"]) == port and (s["address"] == address or s["name"] == host_name and _same_machine(s["address"], address)):
			s["seen"] = _clock
			return
	sessions.append({"name": host_name, "game": game, "address": address, "port": port, "seen": _clock})
	sessions_changed.emit()


## La misma partida puede oirse por 127.0.0.1 y por la IP de la red: es la misma.
func _same_machine(a: String, b: String) -> bool:
	var local := IP.get_local_addresses()
	return (a == "127.0.0.1" or local.has(a)) and (b == "127.0.0.1" or local.has(b))
