class_name SpectateClient
extends RefCounted
## Spectator side of a live duel: connects to the relay as an observer, asks for a room and receives
## the public snapshots the host emits (duel/core/public_view.gd). No engine, no DuelMem, no deck: just
## the dictionary the host chose to publish.
##
## The one judgement this file makes is when the board stops being trustworthy. The host beats once a
## second while anyone is watching (PublicViewFeed.KIND_BEAT), so "nothing arrived" is not the same as
## "nothing changed": a quiet duel beats, a dead emitter does not. After STALE_MS without either, the
## state becomes STALE and the view must say so on the board. A frozen board that looks live is worse
## than a closed one: the watcher argues with a friend about a duel that ended two minutes ago.

signal state_changed(state: int)
signal snapshot_arrived(snap: Dictionary)
signal ended(reason: String)

enum State {
	IDLE,          ## nothing started
	CONNECTING,    ## socket opening, watch not sent yet
	WATCHING,      ## attached, and the board is current (a snapshot or a beat arrived recently)
	STALE,         ## attached, but nothing has arrived for STALE_MS: the board on screen is old
	ENDED,         ## the relay closed the watch (match over, watching off, no such room)
	UNSUPPORTED,   ## the relay does not know "watch": a server without the spectator patch
}

const STALE_MS := 3000
const CONNECT_TIMEOUT_MS := 8000
const KIND_SNAPSHOT := 0xfe10
const KIND_BEAT := 0xfe11

var state := State.IDLE
var url := ""
var room_code := ""
var game := ""
var host_name := ""
var guest_name := ""
var spectator_count := 0
var live := false
var ended_reason := ""
## The last board received. Empty until the first snapshot arrives.
var last_snapshot: Dictionary = {}
var snapshot_msec := 0
## Last time anything at all arrived (snapshot or beat). Staleness is measured from here.
var alive_msec := 0
var snapshots := 0
var beats := 0
## Si el relevo manda latido: -1 sin saber (aun no ha contestado), 0 no, 1 si. Un relevo anterior al
## latido contesta a "watch" y reparte instantaneas pero nunca manda el latido, y sin esta bandera el
## visor daria por congelada cada partida tranquila, que es peor que no funcionar: parece que va.
var beat_supported := -1

var _ws: WebSocketPeer = null
var _deadline := 0
var _watch_sent := false
var _display_name := "Spectator"


func connect_to(relay_url: String, code: String, display_name: String) -> int:
	close()
	url = relay_url
	room_code = code
	_display_name = PlayerName.cap(display_name)
	if url == "" or room_code == "":
		ended_reason = "missing_room"
		_set_state(State.ENDED)
		return ERR_INVALID_PARAMETER
	_ws = WebSocketPeer.new()
	_ws.outbound_buffer_size = 65536
	_ws.inbound_buffer_size = 65536
	var err: int = _ws.connect_to_url(url)
	if err != OK:
		_ws = null
		ended_reason = "connect_failed"
		_set_state(State.ENDED)
		return err
	_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	_set_state(State.CONNECTING)
	return OK


## Call once a frame. `now_ms` is the caller's clock so a probe can drive it.
func poll(now_ms: int) -> void:
	if _ws == null:
		return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if now_ms > _deadline:
				_fail("timeout")
		WebSocketPeer.STATE_OPEN:
			if not _watch_sent:
				_watch_sent = true
				_ws.send_text(JSON.stringify({
					"type": "watch",
					"code": room_code,
					"name": _display_name,
				}))
			while _ws.get_available_packet_count() > 0:
				var packet: PackedByteArray = _ws.get_packet()
				if _ws.was_string_packet():
					_on_control(packet.get_string_from_utf8(), now_ms)
				else:
					_on_binary(packet, now_ms)
		WebSocketPeer.STATE_CLOSED:
			_fail("disconnected")
			return
	_advance(now_ms)


## El juicio de frescura, separado del socket para que una prueba pueda mover el reloj sin red.
## Sin latido no hay forma de saber si el silencio es una partida tranquila o un emisor muerto: se
## deja el estado en WATCHING y el visor dice "sin latido". Afirmar CONGELADO ahi seria inventar, y un
## visor que da por muerta cada partida tranquila parece que funciona mientras miente.
func _advance(now_ms: int) -> void:
	if beat_supported == 0:
		if state == State.STALE:
			_set_state(State.WATCHING)
		return
	if state == State.WATCHING and now_ms - alive_msec > STALE_MS:
		_set_state(State.STALE)
	elif state == State.STALE and now_ms - alive_msec <= STALE_MS:
		_set_state(State.WATCHING)


func close() -> void:
	if _ws != null:
		_ws.close()
		_ws = null
	_watch_sent = false


## True when the relay does not beat and the board has gone quiet: the age is real but it cannot be
## called frozen, because nothing proves the emitter is gone.
func quiet_without_beat(now_ms: int) -> bool:
	return beat_supported == 0 and alive_msec > 0 and now_ms - alive_msec > STALE_MS


## How long the board on screen has gone without news, in ms.
func stale_for(now_ms: int) -> int:
	if alive_msec <= 0:
		return 0
	return maxi(0, now_ms - alive_msec)


func _on_control(text: String, now_ms: int) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed
	match str(msg.get("type", "")):
		"watching":
			game = str(msg.get("game", game))
			host_name = str(msg.get("host", ""))
			guest_name = str(msg.get("guest", ""))
			spectator_count = int(msg.get("count", 0))
			live = bool(msg.get("live", false))
			beat_supported = 1 if bool(msg.get("beat", false)) else 0
			alive_msec = now_ms
			_set_state(State.WATCHING)
		"watch_ended":
			ended_reason = str(msg.get("reason", "match_ended"))
			_set_state(State.ENDED)
			ended.emit(ended_reason)
		"error":
			var code: String = str(msg.get("code", ""))
			var text_message: String = str(msg.get("message", ""))
			if code == "bad_request" and text_message.contains("Unknown message type"):
				# A relay without the spectator patch. The viewer must say that, not hang.
				ended_reason = "unsupported_relay"
				_set_state(State.UNSUPPORTED)
				ended.emit(ended_reason)
			else:
				ended_reason = code if code != "" else "refused"
				_set_state(State.ENDED)
				ended.emit(ended_reason)


func _on_binary(packet: PackedByteArray, now_ms: int) -> void:
	if packet.size() < 2:
		return
	var kind: int = packet.decode_u16(0)
	if kind == KIND_BEAT:
		beats += 1
		alive_msec = now_ms
		if state == State.STALE:
			_set_state(State.WATCHING)
		return
	if kind != KIND_SNAPSHOT:
		return
	var body: Variant = JSON.parse_string(packet.slice(2).get_string_from_utf8())
	if not (body is Dictionary):
		return
	last_snapshot = body
	snapshot_msec = now_ms
	alive_msec = now_ms
	snapshots += 1
	if state != State.WATCHING:
		_set_state(State.WATCHING)
	snapshot_arrived.emit(last_snapshot)


func _fail(reason: String) -> void:
	ended_reason = reason
	close()
	_set_state(State.ENDED)
	ended.emit(ended_reason)


func _set_state(next: int) -> void:
	if state == next:
		return
	state = next
	state_changed.emit(state)
