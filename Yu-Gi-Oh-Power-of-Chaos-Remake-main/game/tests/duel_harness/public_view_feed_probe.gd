extends Node
const JsonNumbers := preload("res://tests/duel_harness/json_numbers.gd")
## Real-engine cell for PublicViewFeed: a live Core duel, the real serialiser, a recording sink.
##
## public_view_probe.gd proves the whitelist against a hand-built memory state. This one proves
## the plumbing on a duel the engine actually dealt: the hidden ids are read out of the live
## memory (both hands, both decks, and a card the engine stores face down) rather than assumed,
## and every packet the feed emits has to come back clean.
##
## Run (needs the extracted data folder, see docs/online-duel-testing.md):
##   godot --headless --path <game dir> res://tests/duel_harness/public_view_feed_probe.tscn \
##       -- --data=/tmp/data
## Exit 1 means a check failed.

var _failures := 0
var _packets: Array[String] = []
## Latidos recibidos en el sink: dos bytes que solo dicen "sigo aqui y no ha cambiado nada".
var _beats := 0
## Every id that must never reach a spectator, read out of the live duel memory in _ready().
var _hidden: Array = []
## Packets a feed with a deliberately broken source managed to send. Must stay empty.
var _refused_packets: Array[String] = []
var _duel: Duel


func _ready() -> void:
	var data := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data = arg.substr("--data=".length())
	if data == "":
		printerr("PUBLICVIEW_FEED needs --data=<extracted data dir>")
		get_tree().quit(2)
		return
	_duel = Duel.create(data, "yugi")
	if _duel == null:
		printerr("PUBLICVIEW_FEED Duel.create failed on " + data)
		get_tree().quit(2)
		return

	# Two decks of known cards, then let the engine deal.
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		for i in 40:
			main.append(2521 + (i % 2))
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	_duel.start_normal(decks, 0, 1234)
	var guard := 0
	while guard < 400 and (_hand_n(0) == 0 or _hand_n(1) == 0):
		_duel.frame()
		guard += 1
	_check("both hands are dealt", _hand_n(0) > 0 and _hand_n(1) > 0, true)

	# A set card and a face-up monster, exactly as the engine stores them: the card index in the
	# low 12 bits of the zone entry and the flags at +6 (bit 0 defense, bit 1 face up). The set
	# card comes out of player 0's hand, so its id is genuinely hidden; the face-up one is a card
	# no pile holds, so its id is public and must survive.
	var m: DuelMem = _duel.m
	var set_index: int = m.u32(DuelMem.pl(0) + DuelMem.P_HAND) & 0xfff
	var open_index: int = _duel.cards.index_of(2870)
	if set_index == 0 or open_index <= 0:
		printerr("PUBLICVIEW_FEED could not place the field cards")
		get_tree().quit(2)
		return
	m.set_u16(DuelMem.zone(0, 0), set_index)
	m.set_u16(DuelMem.zone(0, 0) + PublicView.ZONE_FLAGS, 0)  # attack position, face down
	m.set_u16(DuelMem.zone(0, 1), open_index)
	m.set_u16(DuelMem.zone(0, 1) + PublicView.ZONE_FLAGS, 2)  # attack position, face up

	_hidden = []
	_hidden.append_array(_pile_ids(0, DuelMem.P_HAND, DuelMem.P_HAND_N))
	_hidden.append_array(_pile_ids(1, DuelMem.P_HAND, DuelMem.P_HAND_N))
	_hidden.append_array(_pile_ids(0, DuelMem.P_DECK, DuelMem.P_DECK_N))
	_hidden.append_array(_pile_ids(1, DuelMem.P_DECK, DuelMem.P_DECK_N))
	_hidden.append(int(_duel.cards.id_of(set_index)))
	print("PUBLICVIEW_FEED hidden ids read from live memory: %d (hands %d+%d, decks %d+%d)" % [
		_hidden.size(), _hand_n(0), _hand_n(1),
		m.u8(DuelMem.pl(0) + DuelMem.P_DECK_N), m.u8(DuelMem.pl(1) + DuelMem.P_DECK_N)])

	var feed := PublicViewFeed.new(func() -> Dictionary: return PublicView.snapshot(_duel), _sink)

	# 1. Nobody watching: twenty marks and twenty ticks emit nothing at all.
	var now := 1000
	for i in 20:
		feed.mark()
		feed.tick(now, 0)
		now += 16
	_check("no observer means no packet", _packets.size(), 0)
	_check("no observer means no heartbeat", _beats, 0)

	# 2. One observer, a visible change every 16 ms for 480 ms: the feed must coalesce, not send
	#    one frame per change.
	for i in 30:
		m.set_u16(DuelMem.pl(0) + DuelMem.P_LP, 8000 - i * 10)
		feed.mark()
		feed.tick(now, 1)
		now += 16
	_check("a 480 ms burst is coalesced", feed.sent <= 7 and feed.sent >= 3, true)
	_check("coalescing actually happened", feed.coalesced >= 20, true)
	_check("one packet per send", _packets.size(), feed.sent)

	# 3. The end of the match is not left on a stale board.
	var before := feed.sent
	feed.mark()
	feed.flush(now, 1)
	_check("flush ignores the interval", feed.sent, before + 1)
	feed.mark()
	feed.flush(now, 0)
	_check("flush with no observer sends nothing", feed.sent, before + 1)

	# 3b. El latido: con espectadores y un tablero quieto, el emisor sigue diciendo que esta vivo. Sin
	#     esto, un duelo que se queda pensando y un emisor muerto se ven igual desde fuera.
	var beats_before: int = feed.beats
	for i in 80:
		feed.tick(now, 1)
		now += 16
	_check("a quiet board still beats", feed.beats > beats_before, true)
	_check("the beats reached the sink", _beats, feed.beats)
	var beats_idle: int = feed.beats
	for i in 80:
		feed.tick(now, 0)
		now += 16
	_check("no beat without an observer", feed.beats, beats_idle)

	# 4. Every packet that ever left has to come back clean, and the audit has to be able to say
	#    no: two controls (one int, one float, because JSON gives numbers back as floats) must be
	#    caught before the real packets are believed.
	var control_int := PublicView.snapshot(_duel)
	control_int["debug_hand"] = _hidden[0]
	_check("audit catches a leak written as an int", _audit(JSON.stringify(control_int)).size() > 0, true)
	var control_float := PublicView.snapshot(_duel)
	control_float["debug_hand"] = float(_hidden[0])
	_check("audit catches a leak written as a float", _audit(JSON.stringify(control_float)).size() > 0, true)
	var control_public := PublicView.snapshot(_duel)
	control_public.erase("players")
	_check("audit catches a snapshot that lost the board", _audit(JSON.stringify(control_public)).size() > 0, true)

	# 4b. The counts mutation: a hand count that arrives as a list. The audit must catch it and the
	#     feed must refuse to put it on the wire. A spectator that received it would draw a pile it
	#     cannot read, and the emitter is the last place before the wire.
	var bad_count: Dictionary = PublicView.snapshot(_duel)
	var bad_players: Array = (bad_count["players"] as Array).duplicate(true)
	bad_players[0]["hand"] = _pile_ids(0, DuelMem.P_HAND, DuelMem.P_HAND_N)
	bad_count["players"] = bad_players
	_check("the audit catches a hand count written as a list", _audit(JSON.stringify(bad_count)).size() > 0, true)
	var bad_feed := PublicViewFeed.new(func() -> Dictionary: return bad_count, _sink_refused)
	bad_feed.mark()
	bad_feed.tick(now, 1)
	_check("a hand count written as a list is refused", bad_feed.refused, 1)
	_check("and nothing reached the wire", _refused_packets.size(), 0)

	# 4c. The same for the leak the whitelist exists to stop: a face-down zone that arrives with an
	#     identity. The serialiser is the first line, the emitter is the last one, and it fails
	#     closed: a frozen board is a bug report, a wrong board is a leak.
	var bad_hidden: Dictionary = PublicView.snapshot(_duel)
	var hidden_players: Array = (bad_hidden["players"] as Array).duplicate(true)
	for entry: Variant in (hidden_players[0]["zones"] as Array):
		if entry is Dictionary and bool(entry.get("occupied", false)) and not bool(entry.get("face_up", true)):
			entry["id"] = _hidden[0]
			break
	bad_hidden["players"] = hidden_players
	var bad_feed2 := PublicViewFeed.new(func() -> Dictionary: return bad_hidden, _sink_refused)
	bad_feed2.mark()
	bad_feed2.tick(now + 1000, 1)
	_check("a face-down zone carrying an identity is refused", bad_feed2.refused, 1)
	_check("and nothing reached the wire for it either", _refused_packets.size(), 0)

	# 4d. Controls for the number handling itself. The defect was a walk that inspected nothing, so
	#     the control that matters is the one that shows the old walk inspecting nothing.
	var parsed: Variant = JSON.parse_string(JSON.stringify(PublicView.snapshot(_duel)))
	_check("an is-int-only walk sees no number in parsed JSON", _ints_only(parsed), 0)
	var nums: Array = []
	JsonNumbers.collect_numbers(parsed, nums)
	_check("the normalising walk sees the board", nums.size() > 0, true)
	_check("3 and 3.0 are the same number", JsonNumbers.same(3, 3.0), true)
	_check("[2749] and [2749.0] are the same list", JsonNumbers.same([2749], [2749.0]), true)
	_check("a real difference still reports", JsonNumbers.same([2749], [2750]), false)
	_check("a count and a list are not the same", JsonNumbers.same(3, [3]), false)

	for i in _packets.size():
		var fails := _audit(_packets[i])
		for f in fails:
			_fail("packet %d: %s" % [i, f])

	# The host scene is not loaded by this probe, so nothing else here would notice if the edit
	# broke it. load() forces compilation of the file we patched.
	_check("the patched normal_duel.gd compiles", load("res://scenes/duel/normal_duel.gd") != null, true)

	print("PUBLICVIEW_FEED packets=%d coalesced=%d too_big=%d failures=%d" % [
		feed.sent, feed.coalesced, feed.too_big, _failures])
	print("PUBLICVIEW_FEED_VERDICT %s" % ("PASS" if _failures == 0 else "FAIL"))
	get_tree().quit(0 if _failures == 0 else 1)


## The assertions every packet has to survive, in one place so the controls use the same code.
func _audit(text: String) -> PackedStringArray:
	var fails := PackedStringArray()
	if text.length() > PublicViewFeed.MAX_BYTES:
		fails.append("is %d bytes, over the cap" % text.length())
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		fails.append("does not parse as JSON")
		return fails
	var snap: Dictionary = parsed
	var ints: Array = []
	_all_ints(snap, ints)
	var leaked: Array = []
	for id in _hidden:
		if ints.has(int(id)):
			leaked.append(int(id))
	if not leaked.is_empty():
		fails.append("leaks %d hidden ids (first %s)" % [leaked.size(), str(leaked[0])])
	if not ints.has(2870):
		fails.append("lost the face-up card 2870")
	var zone0 := _zone(snap, 0, 0)
	var zone1 := _zone(snap, 0, 1)
	if zone0.get("occupied") != true or zone0.get("face_up") != false:
		fails.append("the set card is not shown as an occupied face-down zone")
	if zone0.has("id") or zone0.has("atk") or zone0.has("def"):
		fails.append("the set card carries an identity")
	if int(zone1.get("id", 0)) != 2870:
		fails.append("the face-up card is missing its id")
	return fails


func _sink(kind: int, payload: String) -> bool:
	if kind == PublicViewFeed.KIND_BEAT:
		_beats += 1
	else:
		_packets.append(payload)
	return true


func _hand_n(p: int) -> int:
	return _duel.m.u8(DuelMem.pl(p) + DuelMem.P_HAND_N)


func _pile_ids(p: int, off: int, count_off: int) -> Array:
	var m: DuelMem = _duel.m
	var base: int = DuelMem.pl(p)
	var n: int = m.u8(base + count_off)
	var out: Array = []
	for i in n:
		out.append(int(_duel.cards.id_of(m.u32(base + off + i * 4) & 0xfff)))
	return out


func _zone(snap: Dictionary, p: int, z: int) -> Dictionary:
	var players: Variant = snap.get("players", null)
	if not (players is Array) or (players as Array).size() <= p:
		return {}
	var zones: Variant = (players as Array)[p].get("zones", null)
	if not (zones is Array):
		return {}
	for entry in zones:
		if entry is Dictionary and int(entry.get("z", -1)) == z:
			return entry
	return {}


func _check(label: String, got: Variant, want: Variant) -> void:
	if JsonNumbers.same(got, want):
		print("  ok   %s" % label)
	else:
		_fail("%s is %s, expected %s" % [label, str(got), str(want)])


func _fail(text: String) -> void:
	_failures += 1
	print("  !!   %s" % text)


## Number handling lives in json_numbers.gd: a parsed number is a float, and a walk gated on
## `is int` sees none of them.
func _all_ints(value: Variant, into: Array) -> void:
	JsonNumbers.collect_numbers(value, into)


## The bug this probe shipped with, kept as a control: this is what the first audit walk did.
func _ints_only(value: Variant) -> int:
	var n := 0
	if value is int:
		n += 1
	elif value is Dictionary:
		for k in (value as Dictionary).keys():
			n += _ints_only(value[k])
	elif value is Array:
		for v in (value as Array):
			n += _ints_only(v)
	return n


func _sink_refused(kind: int, payload: String) -> bool:
	# Un latido no es una instantanea: lo que la prueba mira es que no salga un tablero.
	if kind == PublicViewFeed.KIND_SNAPSHOT:
		_refused_packets.append(payload)
	return true
