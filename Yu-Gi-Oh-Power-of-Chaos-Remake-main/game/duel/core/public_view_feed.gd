class_name PublicViewFeed
extends RefCounted
## Throttled, coalesced emitter of PublicView snapshots for spectators.
##
## Two rules, both load bearing:
##
## 1. Nothing is emitted unless an observer is attached, and the relay is what says so
##    ("watch_attached"). An unknown packet type reaching an old client ends that client's duel
##    (duel_port_f.gd:2112), so this gate is what keeps a build without watching support, or a
##    relay that does not know the type, from ever seeing one.
##
## 2. At most one snapshot per min_interval_ms, and only when something changed since the last
##    one. A chain that emits forty commands is one snapshot, not forty, and the relay caps a
##    frame at 64 KB (MAX_PACKET_BYTES in relay-server/server.js).
##
## 3. Mientras hay espectadores, el emisor late (KIND_BEAT, dos bytes, una vez por segundo) aunque el
##    tablero no cambie. Un tablero quieto y un emisor muerto se ven igual desde fuera, y sin el latido
##    un espectador no puede saber si lo que mira es de ahora: el visor marcaria "congelado" cada vez
##    que un duelo se queda pensando, o no lo marcaria nunca. El latido significa "sigo aqui y no ha
##    cambiado nada".
##
## The source and the sink are injected, so the harness drives this with a real engine and a
## recording sink and no socket: see tests/duel_harness/public_view_feed_probe.gd.

## Tipos que salen del anfitrion hacia el relevo, en el cable de control 0xfe0x y fuera del rango del
## motor: el relevo los reparte solo a los espectadores.
const KIND_SNAPSHOT := 0xfe10
const KIND_BEAT := 0xfe11
## 10 snapshots a second is well past what a board can visibly change at, and keeps a long chain
## to a handful of frames.
const MIN_INTERVAL_MS := 100
## Under the relay's 64 KB frame, with room for the packet header and for a board that grows.
const MAX_BYTES := 60000
## Cada cuanto late el emisor con espectadores enganchados.
const HEARTBEAT_MS := 1000

var min_interval_ms := MIN_INTERVAL_MS
var sent := 0
## Ticks that arrived while the interval had not elapsed: the work a coalesce saved.
var coalesced := 0
var too_big := 0
## Snapshots refused because they were not a board: a count that arrived as a list, a face-down zone
## that arrived with an identity, a player without zones. Never sent.
var refused := 0
var _last_refusal := ""
var _source: Callable
var _sink: Callable
## Latidos enviados: prueba de que el emisor sigue vivo con un tablero quieto.
var beats := 0
var _dirty := false
var _last_ms := -1000000
var _last_beat_ms := -1000000
var _last_payload := ""


## `source` returns the snapshot Dictionary (PublicView.snapshot). `sink(kind, payload)` returns true
## when it was handed to the wire; `kind` is KIND_SNAPSHOT (payload is the JSON text) or KIND_BEAT
## (empty payload).
func _init(source: Callable, sink: Callable) -> void:
	_source = source
	_sink = sink


## The state may have changed. Cheap: it only sets a flag.
func mark() -> void:
	_dirty = true


## One poll. `observers` is the count the relay last reported; 0 emits nothing at all.
func tick(now_ms: int, observers: int) -> bool:
	if observers <= 0 or not _source.is_valid() or not _sink.is_valid():
		return false
	var beat: bool = _heartbeat(now_ms)
	if not _dirty:
		return beat
	if now_ms - _last_ms < min_interval_ms:
		coalesced += 1
		return beat
	return _emit(now_ms) or beat


## Ignores the interval: the end of a match should not leave a spectator on a stale board.
func flush(now_ms: int, observers: int) -> bool:
	if observers <= 0 or not _source.is_valid() or not _sink.is_valid():
		return false
	if not _dirty:
		return false
	return _emit(now_ms)


func _heartbeat(now_ms: int) -> bool:
	if now_ms - _last_beat_ms < HEARTBEAT_MS:
		return false
	if not bool(_sink.call(KIND_BEAT, "")):
		return false
	_last_beat_ms = now_ms
	beats += 1
	return true


func _emit(now_ms: int) -> bool:
	_dirty = false
	_last_ms = now_ms
	var snap: Variant = _source.call()
	if not (snap is Dictionary):
		return false
	var problem: String = shape_problem(snap)
	if problem != "":
		# Fail closed. The emitter is the last place before the wire, and a spectator draws whatever
		# arrives: a refused frame leaves the board frozen, which someone will report, while a
		# malformed or leaking frame leaves a wrong board on someone else's screen and nothing says so.
		refused += 1
		if problem != _last_refusal:
			_last_refusal = problem
			push_warning("PublicViewFeed refused a snapshot: " + problem)
		return false
	var payload: String = JSON.stringify(snap)
	if payload == _last_payload:
		# Nothing the spectator can see changed. A snapshot per command would still cost a frame.
		return false
	if payload.length() > MAX_BYTES:
		too_big += 1
		return false
	_last_payload = payload
	if not bool(_sink.call(KIND_SNAPSHOT, payload)):
		# Not delivered (socket gone, or the relay has not paired us): try again on the next tick.
		_dirty = true
		return false
	sent += 1
	return true


## "" when the snapshot is safe to put on the wire, else the reason it is not. The serialiser is the
## whitelist; this is the shape check behind it, and it is deliberately narrow: it does not decide
## what a spectator may see, it refuses anything it cannot read as a board.
static func shape_problem(snap: Dictionary) -> String:
	var players: Variant = snap.get("players", null)
	if not (players is Array) or (players as Array).size() != 2:
		return "players is not a two-entry array"
	for i in (players as Array).size():
		var pl: Variant = (players as Array)[i]
		if not (pl is Dictionary):
			return "player %d is not a dictionary" % i
		for key in ["hand", "deck", "banished", "fusion"]:
			var n: Variant = (pl as Dictionary).get(key, null)
			if not (n is int) or int(n) < 0:
				return "player %d %s is %s, must be a count" % [i, key, str(n)]
		var grave: Variant = (pl as Dictionary).get("grave", null)
		if not (grave is Array):
			return "player %d grave is not an array" % i
		for v: Variant in (grave as Array):
			if not (v is int):
				return "player %d grave holds %s, must be a card id" % [i, str(v)]
		var zones: Variant = (pl as Dictionary).get("zones", null)
		if not (zones is Array):
			return "player %d zones is not an array" % i
		for z: Variant in (zones as Array):
			if not (z is Dictionary):
				return "player %d has a zone that is not a dictionary" % i
			if not ((z as Dictionary).get("z", null) is int):
				return "player %d has a zone without an index" % i
			var at: int = int((z as Dictionary).get("z", -1))
			if not ((z as Dictionary).get("occupied", null) is bool):
				return "player %d zone %d has no occupied flag" % [i, at]
			if not bool((z as Dictionary).get("occupied", false)):
				continue
			if not ((z as Dictionary).get("face_up", null) is bool):
				return "player %d zone %d has no face_up flag" % [i, at]
			if bool((z as Dictionary).get("face_up", false)):
				var id: Variant = (z as Dictionary).get("id", null)
				if not (id is int) or int(id) <= 0:
					return "player %d zone %d is face up without a card id" % [i, at]
			else:
				for hidden_key in ["id", "atk", "def"]:
					if (z as Dictionary).has(hidden_key):
						return "player %d zone %d is face down and carries '%s'" % [i, at, hidden_key]
	return ""
