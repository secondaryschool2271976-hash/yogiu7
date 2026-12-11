class_name PublicView
extends RefCounted
## Public (spectator) snapshot of a duel.
##
## THE RULE: this file names every field a spectator may see and reads nothing else. It must
## never be written as "serialise the state and drop the hand", because a player's own client
## also holds hidden information: the opponent's whole deck list arrives on 0xf004, the session
## seed on 0xf005, a whole deck order on 0xf0c3, and the real hand ids on 0xf0c6. A delete pass
## over that state still hands a spectator the opponent's deck list and the deck order.
##
## Hidden, and therefore never read here:
##   - the ids in P_HAND, P_DECK and P_FUSION (their counts are public, the ids are not)
##   - the id of the card in a face-down zone (that the zone is occupied, and its position, are
##     public; the identity is not)
##   - the base ATK/DEF of a face-down card: f546470 hands those back for a set card
##     (duel_port_c.gd:533-538), which is enough to identify it, so it is only called face up
##   - the banished ids: a face-down banish has no per-card flag this file can read, so v1 sends
##     the count only. Extend this comment, not the payload, when that changes.
##
## Two v1 gaps, both deliberate and both in the safe direction (the snapshot shows less, never more):
##   - banished: the count only, no ids, for the reason above.
##   - equips: an equip spell is drawn as the card in its zone, but the monster it is attached to
##     is not drawn, so a spectator sees both cards without the relation. Nothing here reads a
##     guessed equip table to recover it: a wrong guess would attach a card to the wrong monster.
##
## Core engine only. Online duels are yugi/kaiba (ONLINE_GAMES in autoload/online_service.gd),
## which is the Core engine. A Joey engine gets {"error": "unsupported_engine"} instead of a
## partial board, so a spectator never sees a half truth.
##
## Pure on purpose: no autoloads, no Assets, no CardDB, no CustomDuelOps, so it can be tested
## against a hand-built DuelMem with no data pack. See tests/duel_harness/public_view_probe.gd.

const VERSION := 1
## u16 turn-state word (0xa133f2): bit 0 = turn player, bits 1-3 = phase.
const TURN_STATE := 0xa133f2
## u16 turn counter (0xa133f0).
const TURN_NUMBER := 0xa133f0
## Per zone, u16 flags at zone + 6: bit 0 = defense position, bit 1 = face up, bits 2-5 = counters.
const ZONE_FLAGS := 6
const ZONES := 11
const MONSTER_ZONES := 5
const PILE_MAX := 80


static func is_supported(duel) -> bool:
	return duel != null and duel.get("m") is DuelMem


## The whole public board. Everything a spectator is allowed to know is in this dictionary and
## nothing else leaves the machine that calls it.
static func snapshot(duel) -> Dictionary:
	if not is_supported(duel):
		return {"v": VERSION, "error": "unsupported_engine"}
	var m: DuelMem = duel.get("m")
	var state: int = m.u16(TURN_STATE)
	var players: Array = []
	for p in 2:
		players.append(_player(duel, p))
	return {
		"v": VERSION,
		"engine": "core",
		"turn_player": state & 1,
		"phase": (state >> 1) & 7,
		"turn": m.u16(TURN_NUMBER),
		"players": players,
	}


static func _player(duel, p: int) -> Dictionary:
	var m: DuelMem = duel.get("m")
	var base: int = DuelMem.pl(p)
	var zones: Array = []
	for z in ZONES:
		zones.append(_zone(duel, p, z))
	return {
		"lp": m.u16(base + DuelMem.P_LP),
		"hand": m.u8(base + DuelMem.P_HAND_N),
		"deck": m.u8(base + DuelMem.P_DECK_N),
		"fusion": m.u8(base + DuelMem.P_FUSION_N),
		"banished": m.u8(base + DuelMem.P_BANISH_N),
		"grave": _public_pile(duel, p, DuelMem.P_GRAVE, DuelMem.P_GRAVE_N),
		"zones": zones,
	}


## A pile whose contents are public: the grave. Entries are u32 card indices in the low 12 bits.
## Only called for the grave; the hand, deck and fusion deck are read as counts in _player.
static func _public_pile(duel, p: int, off: int, count_off: int) -> Array:
	var m: DuelMem = duel.get("m")
	var base: int = DuelMem.pl(p)
	var n: int = m.u8(base + count_off)
	var out: Array = []
	for i in mini(n, PILE_MAX):
		var entry: int = m.u32(base + off + i * 4)
		if (entry & 0xfff) == 0:
			continue
		out.append(_id_of(duel, entry))
	return out


static func _zone(duel, p: int, z: int) -> Dictionary:
	var m: DuelMem = duel.get("m")
	var at: int = DuelMem.zone(p, z)
	var ix: int = m.u16(at) & 0xfff
	if ix == 0:
		return {"z": z, "occupied": false}
	var flags: int = m.u16(at + ZONE_FLAGS)
	var face_up: bool = (flags & 2) != 0
	var out: Dictionary = {
		"z": z,
		"occupied": true,
		"face_up": face_up,
		"defense": (flags & 1) != 0,
		"counters": (flags >> 2) & 15,
	}
	if not face_up:
		return out
	out["id"] = _id_of(duel, ix)
	if z < MONSTER_ZONES:
		var buf: int = m.local(0x10)
		duel.f546470(p, z, buf)
		out["atk"] = _s32(m.u32(buf + 4))
		out["def"] = _s32(m.u32(buf + 8))
	return out


static func _id_of(duel, entry: int) -> int:
	var cards: Object = duel.get("cards")
	if cards == null:
		return 0
	return int(cards.id_of(entry & 0xfff)) & 0xffff


static func _s32(v: int) -> int:
	return v - 0x100000000 if v >= 0x80000000 else v
