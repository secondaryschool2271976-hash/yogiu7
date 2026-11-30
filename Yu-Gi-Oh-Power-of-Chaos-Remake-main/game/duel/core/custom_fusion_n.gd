class_name CustomFusionN
extends RefCounted
## Fusions with 4 or more materials (ExtraCardEffects.EXTRA_FUSION_N). The native engine pays 3 slots at most, so the
## native flow (Polymerization / Fusion Gate) is offered the first 3 materials and the rest are paid here, right
## after the Fusion Monster is summoned, with the same destination as the native ones (Fusion Gate banishes,
## Polymerization sends to the GY). Extra materials are picked automatically: hand first, then the weakest monsters.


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
	var spec: int = int(recipe[0])
	var banish: bool = bool(CustomDuelOps.state(duel).get("fusion_gate", false))
	CustomDuelOps.state(duel)["fusion_gate"] = false
	var hands: Array = []
	for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var hx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
		if ExtraCardEffects.spec_match(duel.cards, hx, spec, false, 0) == 1:
			hands.append(hi)
	var fields: Array = []
	for zz in 5:
		if zz == z:
			continue
		var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if zx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and ExtraCardEffects.spec_match(duel.cards, zx, spec, true, 0) == 1:
			fields.append(zz)
	fields.sort_custom(func(a, b): return CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, a)) < CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, b)))
	var pick_hand: Array = []
	var pick_field: Array = []
	for hi in hands:
		if pick_hand.size() + pick_field.size() < need:
			pick_hand.append(hi)
	for zz in fields:
		if pick_hand.size() + pick_field.size() < need:
			pick_field.append(zz)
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
