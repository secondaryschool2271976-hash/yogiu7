class_name JoeyFlute
extends RefCounted
## The Flute of Summoning Dragon (966) on the Joey engine.
## Joey has no native routine for this card: the hand activation only issued the presentation
## command (0xe6) and stopped, so the card went down and no Dragon ever came out. This effect
## runs instead of that path: pick a Dragon from the hand, Special Summon it, then a second one.
## It reuses the shared custom-effect helpers (hand pick + replicated Special Summon), so the
## moves replicate the same way every custom effect's moves do.

const CARD := 966
const LORD_OF_D := 740


static func handles(cid: int) -> bool:
	return (cid & 0xffff) == CARD


static func _is_dragon(duel, idx: int, _slot := 0) -> bool:
	return CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.ctype(duel, idx) == 1


static func _dragon_in_hand(duel, p: int) -> bool:
	return not CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, _is_dragon).is_empty()


static func _lord_face_up(duel, p: int) -> bool:
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.is_face_up(duel, p, z) \
				and CustomDuelOps.zone_id(duel, p, z) == LORD_OF_D:
			return true
	return false


static func can_activate(duel, p: int) -> bool:
	p &= 1
	return _lord_face_up(duel, p) and _dragon_in_hand(duel, p) \
			and CustomDuelOps.free_monster_zone(duel, p) >= 0


## As many Dragons as possible, up to two, in Attack Position, like the original card.
## spell_zone is the zone the engine placed the activated card in: the spell goes to the
## graveyard once the last summon resolves.
const VERBOSE := false  # per-pick proof logs: hand size + returned index at each pick


static func resolve(duel, p: int, spell_zone := -1) -> void:
	p &= 1
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, _is_dragon, true, func(a: int) -> void:
		if VERBOSE:
			print("  FLUTE pick1 hand=", CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND), " idx=", a, " free_z=", CustomDuelOps.free_monster_zone(duel, p))
		CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, a, p)
		CustomDuelOps.after_queue(duel, func() -> void:
			if CustomDuelOps.free_monster_zone(duel, p) >= 0 and _dragon_in_hand(duel, p):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, _is_dragon, true, func(b: int) -> void:
					if VERBOSE:
						print("  FLUTE pick2 hand=", CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND), " idx=", b, " free_z=", CustomDuelOps.free_monster_zone(duel, p))
					if CustomDuelOps.free_monster_zone(duel, p) >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, b, p)
					_spell_to_grave(duel, p, spell_zone))
			else:
				_spell_to_grave(duel, p, spell_zone)))


static func _spell_to_grave(duel, p: int, spell_zone: int) -> void:
	if spell_zone < 0 or spell_zone > 10:
		return
	if CustomDuelOps.zone_id(duel, p, spell_zone) == CARD:
		CustomDuelOps.send_zone_to_gy(duel, p, spell_zone)
