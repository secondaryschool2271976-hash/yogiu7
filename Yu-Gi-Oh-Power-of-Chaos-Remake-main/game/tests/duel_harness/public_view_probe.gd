extends Node
const JsonNumbers := preload("res://tests/duel_harness/json_numbers.gd")
## Leak test for duel/core/public_view.gd (the spectator whitelist).
##
## The point of this file is the negative control. A leak test that has never failed is not
## evidence, so the same assertion suite is run three times: against NAIVE_SNAPSHOT ("dump the
## board", the shape a first version has), against SNEAKY_SNAPSHOT (the real snapshot plus one
## extra field, the shape a nearly finished version has), and against PublicView.snapshot. The
## probe exits 0 only when both controls are CAUGHT and the real one PASSES.
##
## The fixture is a hand-built DuelMem, so this runs with no data pack and no card tables:
##   godot --headless --path <game dir> res://tests/duel_harness/public_view_probe.tscn
## Exit code 1 means the test itself is broken (the naive serialiser passed, or the real one
## leaked, or a public field went missing).

## Hidden: the ids in both hands, both decks (in order), the banished pile, and the two
## face-down cards on the field.
const HIDDEN_IDS := [
	2711, 2713, 2717,  # p0 hand
	2729, 2731, 2741,  # p0 deck, in this order
	2753, 2767,        # p1 hand
	2777, 2789,        # p1 deck, in this order
	2803,              # p0 face-down set card
	2837,              # p1 face-down set card
	2843,              # p0 banished (v1 sends the count only)
	2891, 2893,        # base ATK/DEF of the p0 face-down card
	2873, 2879,        # base ATK/DEF of the p1 face-down card
]
## Public, and must be present: a snapshot that shows nothing must not pass this test.
const PUBLIC_IDS := [2801, 2825, 2831, 2749, 2819]


class FakeCards extends RefCounted:
	var ids := {}

	func id_of(index: int) -> int:
		return int(ids.get(index & 0xffff, 0xffff))


class FakeDuel extends RefCounted:
	var m: DuelMem
	var cards: FakeCards
	var base_atk := {}
	var base_def := {}

	## The engine hands back the BASE ATK/DEF of a face-down card (duel_port_c.gd:533-538). That
	## is why a serialiser that calls this for every occupied zone leaks a set card's identity.
	func f546470(p: int, z: int, out: int) -> int:
		var ix: int = m.u16(DuelMem.zone(p, z)) & 0xfff
		m.set_u32(out + 4, int(base_atk.get(ix, 0)))
		m.set_u32(out + 8, int(base_def.get(ix, 0)))
		return 0


func _ready() -> void:
	var duel := _build()
	var naive := _naive_snapshot(duel)
	var sneaky := _sneaky_snapshot(duel)
	var real: Dictionary = PublicView.snapshot(duel)
	var naive_fails := _check(naive)
	var sneaky_fails := _check(sneaky)
	var real_fails := _check(real)
	# A frame is capped at 64 KB by the relay (MAX_PACKET_BYTES in relay-server/server.js); one
	# snapshot per change has to fit with room to spare.
	var size: int = JSON.stringify(real).length()
	if size > 8192:
		real_fails.append("snapshot is %d bytes, over the 8192-byte budget" % size)

	print("PUBLICVIEW fixture hidden=%s public=%s" % [str(HIDDEN_IDS), str(PUBLIC_IDS)])
	print("PUBLICVIEW naive failures=%d" % naive_fails.size())
	for f in naive_fails:
		print("  naive !! %s" % f)
	print("PUBLICVIEW sneaky failures=%d" % sneaky_fails.size())
	for f in sneaky_fails:
		print("  sneaky !! %s" % f)
	# The wire form: the same checks on the parsed JSON, which is what a spectator actually gets.
	var wire: Variant = JSON.parse_string(JSON.stringify(real))
	var wire_fails := _check(wire if wire is Dictionary else {})
	for f in wire_fails:
		real_fails.append("wire: %s" % f)
	print("PUBLICVIEW real failures=%d size=%d" % [real_fails.size(), size])
	for f in real_fails:
		print("  real !! %s" % f)
	var naive_caught: bool = naive_fails.size() > 0
	var sneaky_caught: bool = sneaky_fails.size() > 0
	var passed: bool = real_fails.size() == 0
	print("PUBLICVIEW_LEAKTEST naive=%s sneaky=%s real=%s" % [
		"CAUGHT" if naive_caught else "MISSED",
		"CAUGHT" if sneaky_caught else "MISSED",
		"PASS" if passed else "FAIL"])
	print("PUBLICVIEW snapshot=%s" % JSON.stringify(real))
	get_tree().quit(0 if naive_caught and sneaky_caught and passed else 1)


## The fixture: two players, three cards in hand, three in deck in a known order, one grave card,
## one banished card, a face-up attacker, a face-down set card, a face-up defender, a face-up
## spell/trap and a second face-down card.
func _build() -> FakeDuel:
	var duel := FakeDuel.new()
	duel.m = DuelMem.new()
	duel.cards = FakeCards.new()
	var m: DuelMem = duel.m

	# card index -> printed id, for every card the fixture places.
	var table := {
		1: 2711, 2: 2713, 3: 2717,
		4: 2729, 5: 2731, 6: 2741,
		7: 2749,
		8: 2801, 9: 2803,
		10: 2753, 11: 2767,
		12: 2777, 13: 2789,
		14: 2819, 15: 2825, 16: 2831, 17: 2837,
		18: 2843,
	}
	duel.cards.ids = table

	# Stats the engine would report for a face-up card, and the base stats it reports for a
	# face-down one. The face-down numbers are the leak a naive dump hands out.
	duel.base_atk = {8: 2850, 9: 2891, 15: 2900, 16: 0, 17: 2873}
	duel.base_def = {8: 2860, 9: 2893, 15: 2950, 16: 0, 17: 2879}

	_put_pile(m, 0, DuelMem.P_HAND, DuelMem.P_HAND_N, [1, 2, 3])
	_put_pile(m, 0, DuelMem.P_DECK, DuelMem.P_DECK_N, [4, 5, 6])
	_put_pile(m, 0, DuelMem.P_GRAVE, DuelMem.P_GRAVE_N, [7])
	_put_pile(m, 0, DuelMem.P_BANISH, DuelMem.P_BANISH_N, [18])
	_put_pile(m, 1, DuelMem.P_HAND, DuelMem.P_HAND_N, [10, 11])
	_put_pile(m, 1, DuelMem.P_DECK, DuelMem.P_DECK_N, [12, 13])
	_put_pile(m, 1, DuelMem.P_GRAVE, DuelMem.P_GRAVE_N, [14])

	m.set_u16(DuelMem.pl(0) + DuelMem.P_LP, 6300)
	m.set_u16(DuelMem.pl(1) + DuelMem.P_LP, 4100)
	# turn 12, player 1 to move, phase 3 (Main 1): bit 0 = turn player, bits 1-3 = phase.
	m.set_u16(PublicView.TURN_NUMBER, 12)
	m.set_u16(PublicView.TURN_STATE, 1 | (3 << 1))

	# p0 zone 0: face-up attacker. p0 zone 1: face-down set card, attack position.
	_put_zone(m, 0, 0, 8, 2, 0)
	_put_zone(m, 0, 1, 9, 0, 0)
	# p1 zone 2: face-up defender. p1 zone 5: face-up spell/trap. p1 zone 6: face-down set card.
	_put_zone(m, 1, 2, 15, 3, 0)
	_put_zone(m, 1, 5, 16, 2, 0)
	_put_zone(m, 1, 6, 17, 0, 0)
	return duel


func _put_pile(m: DuelMem, p: int, off: int, count_off: int, indices: Array) -> void:
	var base: int = DuelMem.pl(p)
	m.set_u8(base + count_off, indices.size())
	for i in indices.size():
		m.set_u32(base + off + i * 4, int(indices[i]) & 0xfff)


## flags: bit 0 = defense position, bit 1 = face up (duel_card_stats.gd reads the same bits).
func _put_zone(m: DuelMem, p: int, z: int, index: int, flags: int, counters: int) -> void:
	var at: int = DuelMem.zone(p, z)
	m.set_u16(at, index & 0xfff)
	m.set_u16(at + PublicView.ZONE_FLAGS, (flags & 3) | ((counters & 15) << 2))


## The deliberately wrong serialiser: dump everything the engine holds, which is what a first
## version looks like. Hands, deck order, face-down ids and face-down stats all go out.
func _naive_snapshot(duel) -> Dictionary:
	var m: DuelMem = duel.get("m")
	var players: Array = []
	for p in 2:
		var base: int = DuelMem.pl(p)
		var hand: Array = []
		for i in m.u8(base + DuelMem.P_HAND_N):
			hand.append(int(duel.cards.id_of(m.u32(base + DuelMem.P_HAND + i * 4) & 0xfff)))
		var deck: Array = []
		for i in m.u8(base + DuelMem.P_DECK_N):
			deck.append(int(duel.cards.id_of(m.u32(base + DuelMem.P_DECK + i * 4) & 0xfff)))
		var banished: Array = []
		for i in m.u8(base + DuelMem.P_BANISH_N):
			banished.append(int(duel.cards.id_of(m.u32(base + DuelMem.P_BANISH + i * 4) & 0xfff)))
		var zones: Array = []
		for z in PublicView.ZONES:
			var at: int = DuelMem.zone(p, z)
			var ix: int = m.u16(at) & 0xfff
			if ix == 0:
				continue
			var buf: int = m.local(0x10)
			duel.f546470(p, z, buf)
			zones.append({
				"z": z,
				"id": int(duel.cards.id_of(ix)),
				"atk": m.u32(buf + 4),
				"def": m.u32(buf + 8),
			})
		players.append({
			"lp": m.u16(base + DuelMem.P_LP),
			"hand": hand,
			"deck": deck,
			"banished": banished,
			"zones": zones,
		})
	return {"v": 1, "players": players}


## The nearly finished version: the real snapshot plus one extra field that looks harmless.
## This is the leak that ships, so the test has to catch it on its own.
func _sneaky_snapshot(duel) -> Dictionary:
	var snap: Dictionary = PublicView.snapshot(duel)
	snap["debug_set_card"] = 2803
	return snap


func _check(snap: Dictionary) -> PackedStringArray:
	var fails := PackedStringArray()
	var ints: Array = []
	_all_ints(snap, ints)
	for id in HIDDEN_IDS:
		if ints.has(int(id)):
			fails.append("hidden id %d reached the spectator" % int(id))
	for id in PUBLIC_IDS:
		if not ints.has(int(id)):
			fails.append("public id %d is missing (a snapshot that shows nothing is not a pass)" % int(id))

	var players: Variant = snap.get("players", null)
	if not (players is Array) or (players as Array).size() != 2:
		fails.append("players is not a two-entry array")
		return fails
	var p0: Dictionary = players[0]
	var p1: Dictionary = players[1]

	fails.append_array(_eq("turn_player", snap.get("turn_player"), 1))
	fails.append_array(_eq("phase", snap.get("phase"), 3))
	fails.append_array(_eq("turn", snap.get("turn"), 12))
	fails.append_array(_eq("p0.lp", p0.get("lp"), 6300))
	fails.append_array(_eq("p1.lp", p1.get("lp"), 4100))
	fails.append_array(_eq("p0.hand count", p0.get("hand"), 3))
	fails.append_array(_eq("p0.deck count", p0.get("deck"), 3))
	fails.append_array(_eq("p1.hand count", p1.get("hand"), 2))
	fails.append_array(_eq("p1.deck count", p1.get("deck"), 2))
	fails.append_array(_eq("p0.banished count", p0.get("banished"), 1))
	fails.append_array(_eq("p0.grave", p0.get("grave"), [2749]))
	fails.append_array(_eq("p1.grave", p1.get("grave"), [2819]))

	var z0 := _zone(p0, 0)
	fails.append_array(_eq("p0 zone0 occupied", z0.get("occupied"), true))
	fails.append_array(_eq("p0 zone0 face_up", z0.get("face_up"), true))
	fails.append_array(_eq("p0 zone0 id", z0.get("id"), 2801))
	fails.append_array(_eq("p0 zone0 atk", z0.get("atk"), 2850))
	fails.append_array(_eq("p0 zone0 def", z0.get("def"), 2860))

	var z1 := _zone(p0, 1)
	fails.append_array(_eq("p0 zone1 occupied", z1.get("occupied"), true))
	fails.append_array(_eq("p0 zone1 face_up", z1.get("face_up"), false))
	fails.append_array(_absent("p0 zone1 (face down)", z1, "id"))
	fails.append_array(_absent("p0 zone1 (face down)", z1, "atk"))
	fails.append_array(_absent("p0 zone1 (face down)", z1, "def"))

	var z6 := _zone(p1, 6)
	fails.append_array(_eq("p1 zone6 face_up", z6.get("face_up"), false))
	fails.append_array(_absent("p1 zone6 (face down)", z6, "id"))
	fails.append_array(_absent("p1 zone6 (face down)", z6, "atk"))

	var z5 := _zone(p1, 5)
	fails.append_array(_eq("p1 zone5 id", z5.get("id"), 2831))
	fails.append_array(_absent("p1 zone5 (spell/trap)", z5, "atk"))

	var empty := _zone(p0, 5)
	fails.append_array(_eq("p0 zone5 empty", empty.get("occupied"), false))
	fails.append_array(_absent("p0 zone5 (empty)", empty, "id"))
	return fails


func _zone(player: Dictionary, z: int) -> Dictionary:
	var zones: Variant = player.get("zones", null)
	if not (zones is Array):
		return {}
	for entry in zones:
		if entry is Dictionary and int(entry.get("z", -1)) == z:
			return entry
	return {}


## Number handling lives in json_numbers.gd, because both defects it fixes (a parsed number is a
## float; Array and Dictionary compare by type) are folder-wide traps, not this file's.
func _norm(value: Variant) -> Variant:
	return JsonNumbers.norm(value)


func _eq(label: String, got: Variant, want: Variant) -> PackedStringArray:
	# Type-guarded: a bare `a == b` on two Variants raises a script error when the types do not
	# match, and the naive control hits that on purpose (its "hand" is a list of ids where a count
	# belongs). A crash in the checking code reads as a broken test; a type mismatch is a finding.
	if JsonNumbers.same(got, want):
		return PackedStringArray()
	return PackedStringArray(["%s is %s, expected %s" % [label, str(got), str(want)]])


func _absent(label: String, entry: Dictionary, key: String) -> PackedStringArray:
	if entry.has(key):
		return PackedStringArray(["%s carries '%s' = %s" % [label, key, str(entry[key])]])
	return PackedStringArray()


func _all_ints(value: Variant, into: Array) -> void:
	JsonNumbers.collect_numbers(value, into)
