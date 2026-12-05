class_name CustomFusionN
extends RefCounted
## Fusions with 4 or more materials (ExtraCardEffects.EXTRA_FUSION_N). The native engine pays 3 slots at most, so the
## native flow (Polymerization / Fusion Gate) is offered the first 3 materials and the rest are paid here, right
## after the Fusion Monster is summoned, with the same destination as the native ones (Fusion Gate banishes,
## Polymerization sends to the GY). Extra materials are picked automatically: hand first, then the weakest monsters.


## True if card index `ix` fills at least one of the remaining material slots.
static func _slot_match(cards, ix: int, slot_specs: Array, on_field: bool) -> bool:
	for k in slot_specs.size():
		if ExtraCardEffects.spec_match(cards, ix, int(slot_specs[k]), on_field, 0) == 1:
			return true
	return false


## Index of the first unfilled slot that card `ix` fills, or -1.
static func _free_slot(cards, ix: int, slot_specs: Array, filled: Array, on_field: bool) -> int:
	for k in slot_specs.size():
		if filled.has(k):
			continue
		if ExtraCardEffects.spec_match(cards, ix, int(slot_specs[k]), on_field, 0) == 1:
			return k
	return -1


## Called when a monster is Special Summoned to (p, z). No-op unless it is a 4+ material fusion that came from a
## recorded fusion check.
static func on_special_summon(duel, p: int, z: int, cid: int) -> void:
	if not ExtraCardEffects.EXTRA_FUSION_N.has(cid):
		return
	var mats: Array = CustomDuelOps.take_fusion_check(duel, p, cid)
	if mats.is_empty():
		return
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_N[cid]
	var need: int = recipe.size() - mats.size()
	if need <= 0:
		return
	# One spec per material slot: recipe[mats.size() + k]. A uniform recipe (Five-Headed Dragon, Exodia) fills
	# exactly as before, because every slot accepts every candidate.
	var slot_specs: Array = []
	for k in range(mats.size(), recipe.size()):
		slot_specs.append(int(recipe[k]))
	var banish: bool = bool(CustomDuelOps.state(duel).get("fusion_gate", false))
	CustomDuelOps.state(duel)["fusion_gate"] = false
	var hands: Array = []
	for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var hx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
		if _slot_match(duel.cards, hx, slot_specs, false):
			hands.append([hi, hx])
	var fields: Array = []
	for zz in 5:
		if zz == z:
			continue
		var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if zx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and _slot_match(duel.cards, zx, slot_specs, true):
			fields.append([zz, zx])
	fields.sort_custom(func(a, b): return CustomDuelOps.base_atk(duel, int(a[1])) < CustomDuelOps.base_atk(duel, int(b[1])))
	var pick_hand: Array = []
	var pick_field: Array = []
	var filled: Array = []
	for cand: Array in hands:
		if pick_hand.size() + pick_field.size() >= need:
			break
		var kh: int = _free_slot(duel.cards, int(cand[1]), slot_specs, filled, false)
		if kh >= 0:
			filled.append(kh)
			pick_hand.append(int(cand[0]))
	for cand: Array in fields:
		if pick_hand.size() + pick_field.size() >= need:
			break
		var kf: int = _free_slot(duel.cards, int(cand[1]), slot_specs, filled, true)
		if kf >= 0:
			filled.append(kf)
			pick_field.append(int(cand[0]))
	for zz: int in pick_field:
		if banish:
			CustomDuelOps.banish_zone(duel, p, zz)
		else:
			CustomDuelOps.send_zone_to_gy(duel, p, zz)
	pick_hand.sort()
	pick_hand.reverse()
	for hi: int in pick_hand:
		if banish:
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi)
		else:
			CustomDuelOps.discard_hand_slot(duel, p, hi)
