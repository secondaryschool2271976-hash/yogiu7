extends RefCounted
## Effect-driven Fusion Summon from the Extra Deck, with the material sources chosen by the caller.
##
## ONE PRIMITIVE FOR ONE PRINTED CLAUSE. "Fusion Summon 1 Fusion Monster from your Extra Deck, using monsters from
## your hand or field as Fusion Material" is printed on more than one card (3688 Destiny HERO - Dusktopia clause 1,
## 3700 Dark Fusion), and each of them used to need its own copy of the same four steps. The cards differ only in
## WHERE the materials may come from (a list of pile locations, plus the controller's face-up field monsters, which
## every one of them allows), WHERE the materials end up (Graveyard or banished), WHICH recipe table answers for the
## target, and WHAT rider runs after the summon lands. Those four are the parameters; nothing here is per-card.
##
## NOTHING IN THIS FILE NAMES A CARD. A caller passes its own recipe reader and its own target filter, so the next
## card with this clause is a call site, not a copy.
##
## THE SUMMON IS A REAL FUSION SUMMON: record_fusion_check is written and mf_keep is held across the summon, which is
## what makes CustomDuelOps.special_summon_from_pile treat it as a Fusion Summon instead of a plain Special Summon
## (custom_duel_ops.gd:3990 reads exactly that flag). That function is the tree's one place a card lands on the field
## from a pile: it replicates the move to the peer (:4020), sets the replicated fusion flag (:4016) and raises the
## summon trigger (:4041). So a monster summoned through this file fires its own on-Fusion-Summon clause.
##
## SOURCE ENTRY SHAPE, as sources() returns it: [loc, index, card_idx], where loc 0 means the controller's field and
## index is the zone, and any other loc is the pile location with index as the pile index. The zone arm is tried
## before the piles for every slot, so a material that is on the field is used from the field.

const CustomDuelOpsRef := preload("res://duel/core/custom_duel_ops.gd")


## Recipe for a fusion target, from the pool's own table. Callers with a second table (Dark Fusion's 3653/3666 rows
## live beside that card, not in EXTRA_FUSION_RECIPES) pass their own reader instead.
static func pool_recipe(fid: int) -> Array:
	return ExtraCardEffects.fusion_materials(fid)


## Does card `ix` satisfy recipe slot `spec`? -1 from spec_match means "spec is a plain card id", which is compared
## directly; that is the same rule the engine's own material swap uses (duel_port_k.gd:724 _k_fusion_swap_material).
static func match_spec(duel, ix: int, spec: int, on_field: bool, first_ix: int) -> bool:
	var sm: int = ExtraCardEffects.spec_match(duel.cards, ix, spec, on_field, first_ix)
	if sm >= 0:
		return sm == 1
	return CustomDuelOpsRef.raw_id(duel, ix) == spec


## One card per recipe slot, or [] when the recipe cannot be paid right now. The field is searched before the piles
## for every slot, and a card already used for an earlier slot is never used twice.
static func sources(duel, p: int, recipe: Array, locs: Array, deck_slots := 0) -> Array:
	if recipe.is_empty():
		return []
	var out: Array = []
	var used: Array = []
	var first_idx: int = 0
	# deck_slots: how many material slots may be filled from the DECK. OFF BY DEFAULT (0), and when it is 0 this
	# function is byte-for-byte the one 3688 and 3700 already call. It exists for the printed shape "if you control
	# X, you can use 1 monster from the Deck as Fusion Material" (29062925 Face Card Fusion): ONE slot, not the whole
	# recipe, so passing LOC_DECK in `locs` would let every material come from the Deck and be a wrong effect.
	var deck_used: int = 0
	for spec: int in recipe:
		var found: Array = []
		for zz in 5:
			var zx: int = CustomDuelOpsRef.zone_idx(duel, p, zz)
			var zk: String = "z:%d" % zz
			if zx != 0 and not (zk in used) and CustomDuelOpsRef.is_face_up(duel, p, zz) and match_spec(duel, zx, spec, true, first_idx):
				found = [0, zz, zx]
				used.append(zk)
				break
		if found.is_empty():
			for loc: int in locs:
				if not found.is_empty():
					break
				for i in CustomDuelOpsRef.pile_count(duel, p, loc):
					var cx: int = CustomDuelOpsRef.pile_idx(duel, p, loc, i)
					var k: String = "%d:%d" % [loc, i]
					if not (k in used) and match_spec(duel, cx, spec, false, first_idx):
						found = [loc, i, cx]
						used.append(k)
						break
		if found.is_empty() and deck_slots > deck_used:
			for i in CustomDuelOpsRef.pile_count(duel, p, CustomDuelOpsRef.LOC_DECK):
				var dx: int = CustomDuelOpsRef.pile_idx(duel, p, CustomDuelOpsRef.LOC_DECK, i)
				var dk: String = "%d:%d" % [CustomDuelOpsRef.LOC_DECK, i]
				if not (dk in used) and match_spec(duel, dx, spec, false, first_idx):
					found = [CustomDuelOpsRef.LOC_DECK, i, dx]
					used.append(dk)
					deck_used += 1
					break
		if found.is_empty():
			return []
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	return out


## The Extra Deck cards this call could summon right now, in pile order. `filter_of` is the caller's own target rule
## (Dark Fusion's "Fiend" for example) and is optional: pass an empty Callable to accept every target.
static func targets(duel, p: int, recipe_of: Callable, locs: Array, filter_of: Callable = Callable(), deck_slots := 0) -> Array:
	var out: Array = []
	for fi in CustomDuelOpsRef.pile_count(duel, p, CustomDuelOpsRef.LOC_FUSION):
		var fidx: int = CustomDuelOpsRef.pile_idx(duel, p, CustomDuelOpsRef.LOC_FUSION, fi)
		var fid: int = CustomDuelOpsRef.raw_id(duel, fidx)
		if filter_of.is_valid() and not bool(filter_of.call(duel, fidx, fid)):
			continue
		var rec: Array = recipe_of.call(fid)
		if rec.is_empty() or sources(duel, p, rec, locs, deck_slots).size() != rec.size():
			continue
		out.append(fid)
	return out


## Can the caller summon anything at all? A card asks this before it offers the player the effect.
static func can(duel, p: int, recipe_of: Callable, locs: Array, filter_of: Callable = Callable(), deck_slots := 0) -> bool:
	return not targets(duel, p, recipe_of, locs, filter_of, deck_slots).is_empty()


## Let the player pick the target out of the Extra Deck, then fuse it. `on_done` receives the zone the monster
## landed in, or -1 when nothing was summoned; it is where a card's own rider goes ("your opponent cannot target it
## with card effects this turn").
static func resolve(duel, p: int, recipe_of: Callable, locs: Array, dest: int, filter_of: Callable = Callable(), on_done: Callable = Callable(), deck_slots := 0) -> void:
	var pred: Callable = func(d, idx, _i) -> bool:
		var fid: int = CustomDuelOpsRef.raw_id(d, idx)
		# A LOCKED TARGET IS NOT OFFERED: a summon the lock would refuse must not be shown as a choice.
		if CustomDuelOpsRef.fusion_target_refused(d, p, fid):
			return false
		if filter_of.is_valid() and not bool(filter_of.call(d, idx, fid)):
			return false
		var rec: Array = recipe_of.call(fid)
		return not rec.is_empty() and sources(d, p, rec, locs, deck_slots).size() == rec.size()
	CustomDuelOpsRef.choose_pile_then(duel, p, CustomDuelOpsRef.LOC_FUSION, pred, true, func(fi: int) -> void:
		var z: int = -1
		if fi >= 0:
			z = fuse(duel, p, fi, recipe_of, locs, dest, deck_slots)
		if on_done.is_valid():
			on_done.call(z))


## Consume the materials, record the fusion, summon. Returns the zone the monster landed in, or -1.
## Field zones are cleared before any pile index moves, because a pile move renumbers the pile and a zone does not;
## pile sources are then consumed from the highest index down so the remaining indices stay valid.
static func fuse(duel, p: int, fi: int, recipe_of: Callable, locs: Array, dest: int, deck_slots := 0) -> int:
	var fidx: int = CustomDuelOpsRef.pile_idx(duel, p, CustomDuelOpsRef.LOC_FUSION, fi)
	if fidx == 0:
		return -1
	var fid: int = CustomDuelOpsRef.raw_id(duel, fidx)
	# BEFORE ANY MATERIAL MOVES (2026-12-25). The refusal used to happen inside special_summon_from_pile, which is
	# after this function has already sent every material to the Graveyard - measured on lane_3406_pair.json: the
	# player lost 3947/3948/3949 for a summon that was never going to happen.
	if CustomDuelOpsRef.fusion_target_refused(duel, p, fid):
		return -1
	var rec: Array = recipe_of.call(fid)
	if rec.is_empty():
		return -1
	var srcs: Array = sources(duel, p, rec, locs, deck_slots)
	if srcs.size() != rec.size():
		return -1
	var mat_idxs: Array = []
	for src: Array in srcs:
		mat_idxs.append(int(src[2]))
	for src: Array in srcs:
		if int(src[0]) != 0:
			continue
		if dest == CustomDuelOpsRef.LOC_BANISH:
			CustomDuelOpsRef.banish_zone(duel, p, int(src[1]))
		else:
			CustomDuelOpsRef.send_zone_to_gy(duel, p, int(src[1]))
	var pile_srcs: Array = []
	for src: Array in srcs:
		if int(src[0]) != 0:
			pile_srcs.append(src)
	pile_srcs.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	for src: Array in pile_srcs:
		if dest == CustomDuelOpsRef.LOC_BANISH:
			CustomDuelOpsRef.banish_from_pile(duel, p, int(src[0]), int(src[1]))
		else:
			CustomDuelOpsRef.move_pile_card(duel, p, int(src[0]), int(src[1]), p, dest)
	var sfi: int = CustomDuelOpsRef.find_pile_index_by_id(duel, p, CustomDuelOpsRef.LOC_FUSION, fid)
	if sfi < 0:
		return -1
	CustomDuelOpsRef.record_fusion_check(duel, p, fid, mat_idxs)
	CustomDuelOpsRef.state(duel)["mf_keep"] = true
	var z: int = CustomDuelOpsRef.special_summon_from_pile(duel, p, CustomDuelOpsRef.LOC_FUSION, sfi, p)
	CustomDuelOpsRef.state(duel)["mf_keep"] = false
	return z
