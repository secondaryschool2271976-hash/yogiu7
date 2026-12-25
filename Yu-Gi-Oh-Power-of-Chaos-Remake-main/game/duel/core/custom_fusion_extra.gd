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
static func sources(duel, p: int, recipe: Array, locs: Array, deck_slots := 0, include_opp_field := false) -> Array:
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
		# EITHER FIELD (4011 Super Polymerization: "using monsters from either field as Fusion Material"). OFF BY
		# DEFAULT so every existing caller is byte-for-byte unchanged. The entry carries a FOURTH element - whose
		# zone it is - because the material leaves THAT player's field, not the activator's.
		if found.is_empty() and include_opp_field:
			var opp_f: int = 1 - (p & 1)
			for zz in 5:
				var oz: int = CustomDuelOpsRef.zone_idx(duel, opp_f, zz)
				var ok: String = "oz:%d" % zz
				if oz != 0 and not (ok in used) and CustomDuelOpsRef.is_face_up(duel, opp_f, zz) and match_spec(duel, oz, spec, true, first_idx):
					found = [0, zz, oz, opp_f]
					used.append(ok)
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
static func targets(duel, p: int, recipe_of: Callable, locs: Array, filter_of: Callable = Callable(), deck_slots := 0, include_opp_field := false) -> Array:
	var out: Array = []
	for fi in CustomDuelOpsRef.pile_count(duel, p, CustomDuelOpsRef.LOC_FUSION):
		var fidx: int = CustomDuelOpsRef.pile_idx(duel, p, CustomDuelOpsRef.LOC_FUSION, fi)
		var fid: int = CustomDuelOpsRef.raw_id(duel, fidx)
		if filter_of.is_valid() and not bool(filter_of.call(duel, fidx, fid)):
			continue
		var rec: Array = recipe_of.call(fid)
		if rec.is_empty() or sources(duel, p, rec, locs, deck_slots, include_opp_field).size() != rec.size():
			continue
		out.append(fid)
	return out


## Can the caller summon anything at all? A card asks this before it offers the player the effect.
static func can(duel, p: int, recipe_of: Callable, locs: Array, filter_of: Callable = Callable(), deck_slots := 0, include_opp_field := false) -> bool:
	return not targets(duel, p, recipe_of, locs, filter_of, deck_slots, include_opp_field).is_empty()


## Let the player pick the target out of the Extra Deck, then fuse it. `on_done` receives the zone the monster
## landed in, or -1 when nothing was summoned; it is where a card's own rider goes ("your opponent cannot target it
## with card effects this turn").
static func resolve(duel, p: int, recipe_of: Callable, locs: Array, dest: int, filter_of: Callable = Callable(), on_done: Callable = Callable(), deck_slots := 0, include_opp_field := false) -> void:
	var pred: Callable = func(d, idx, _i) -> bool:
		var fid: int = CustomDuelOpsRef.raw_id(d, idx)
		# A LOCKED TARGET IS NOT OFFERED: a summon the lock would refuse must not be shown as a choice.
		if CustomDuelOpsRef.fusion_target_refused(d, p, fid):
			return false
		if filter_of.is_valid() and not bool(filter_of.call(d, idx, fid)):
			return false
		var rec: Array = recipe_of.call(fid)
		return not rec.is_empty() and sources(d, p, rec, locs, deck_slots, include_opp_field).size() == rec.size()
	CustomDuelOpsRef.choose_pile_then(duel, p, CustomDuelOpsRef.LOC_FUSION, pred, true, func(fi: int) -> void:
		var z: int = -1
		if fi >= 0:
			z = fuse(duel, p, fi, recipe_of, locs, dest, deck_slots, include_opp_field)
		if on_done.is_valid():
			on_done.call(z))


## Every legal source for ONE recipe slot, in the same order sources() searches: the controller's face-up field zones
## first, then the piles in `locs`. `used` holds the keys already taken ("z:<zone>" for the field, "<loc>:<i>" for a
## pile, see src_key). This exists so a caller can ASK the player for each slot instead of taking the first legal card:
## his rule of 2026-12-20 is that a card with a choice asks, and a silent first-match is the defect that rule stops.
static func candidates(duel, p: int, spec: int, used: Array, first_ix: int, locs: Array) -> Array:
	var out: Array = []
	for zz in 5:
		var zx: int = CustomDuelOpsRef.zone_idx(duel, p, zz)
		var zk: String = "z:%d" % zz
		if zx != 0 and not (zk in used) and CustomDuelOpsRef.is_face_up(duel, p, zz) and match_spec(duel, zx, spec, true, first_ix):
			out.append([0, zz, zx])
	for loc: int in locs:
		for i in CustomDuelOpsRef.pile_count(duel, p, loc):
			var cx: int = CustomDuelOpsRef.pile_idx(duel, p, loc, i)
			var k: String = "%d:%d" % [loc, i]
			if not (k in used) and match_spec(duel, cx, spec, false, first_ix):
				out.append([loc, i, cx])
	return out


## The key candidates()/sources() use for `used`.
static func src_key(src: Array) -> String:
	if int(src[0]) == 0:
		return "z:%d" % int(src[1])
	return "%d:%d" % [int(src[0]), int(src[1])]


## Consume EXACTLY these sources and summon `fid` from the Extra Deck.
##
## `fusion_summon` is what separates the two printed shapes. TRUE (the default, and every existing caller's path) is a
## real Fusion Summon: record_fusion_check is written and mf_keep is held across the summon, so
## special_summon_from_pile treats it as a fusion and the card fires its own on-Fusion-Summon clause. FALSE is a
## Special Summon by the card's own procedure: Phantom of Yubel (4016) prints "Must be Special Summoned (from your
## Extra Deck) by shuffling...", NOT "Must be Fusion Summoned", so it must NOT be recorded as a fusion. The flag lives
## here, in the file whose whole job is a real Fusion Summon, rather than as an exception inside the contact path where
## every card is one.
##
## `dest` is where the materials go. LOC_GRAVE and LOC_BANISH are the two the existing callers use; LOC_DECK is the
## printed "into the Deck/Extra Deck" of 4016 and is a SPIN, so the Deck is shuffled afterwards.
static func fuse_srcs(duel, p: int, fid: int, srcs: Array, dest: int, fusion_summon := true) -> int:
	# BEFORE ANY MATERIAL MOVES: a target the gates refuse must not cost the player a single card.
	if CustomDuelOpsRef.fusion_target_refused(duel, p, fid):
		return -1
	var mat_idxs: Array = []
	for src: Array in srcs:
		mat_idxs.append(int(src[2]))
	# Field zones are cleared before any pile index moves, because a pile move renumbers the pile and a zone does not;
	# pile sources are then consumed from the highest index down so the remaining indices stay valid.
	for src: Array in srcs:
		if int(src[0]) != 0:
			continue
		match dest:
			CustomDuelOpsRef.LOC_DECK:
				CustomDuelOpsRef.spin_zone(duel, p, int(src[1]))
			CustomDuelOpsRef.LOC_BANISH:
				# A material taken from the OPPONENT's field (4011) leaves THAT field: src[3] is the owner, and
				# every entry the existing callers produce has no fourth element.
				CustomDuelOpsRef.banish_zone(duel, (int(src[3]) if src.size() > 3 else p), int(src[1]))
			_:
				CustomDuelOpsRef.send_zone_to_gy(duel, (int(src[3]) if src.size() > 3 else p), int(src[1]))
	var pile_srcs: Array = []
	for src: Array in srcs:
		if int(src[0]) != 0:
			pile_srcs.append(src)
	pile_srcs.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	for src: Array in pile_srcs:
		match dest:
			CustomDuelOpsRef.LOC_DECK:
				CustomDuelOpsRef.move_pile_card(duel, p, int(src[0]), int(src[1]), p, CustomDuelOpsRef.LOC_DECK)
			CustomDuelOpsRef.LOC_BANISH:
				CustomDuelOpsRef.banish_from_pile(duel, p, int(src[0]), int(src[1]))
			_:
				CustomDuelOpsRef.move_pile_card(duel, p, int(src[0]), int(src[1]), p, dest)
	if dest == CustomDuelOpsRef.LOC_DECK:
		CustomDuelOpsRef.shuffle_deck(duel, p)
	var sfi: int = CustomDuelOpsRef.find_pile_index_by_id(duel, p, CustomDuelOpsRef.LOC_FUSION, fid)
	if sfi < 0:
		return -1
	if fusion_summon:
		CustomDuelOpsRef.record_fusion_check(duel, p, fid, mat_idxs)
		CustomDuelOpsRef.state(duel)["mf_keep"] = true
	var z: int = CustomDuelOpsRef.special_summon_from_pile(duel, p, CustomDuelOpsRef.LOC_FUSION, sfi, p)
	if fusion_summon:
		CustomDuelOpsRef.state(duel)["mf_keep"] = false
	return z


## Consume the materials, record the fusion, summon. Returns the zone the monster landed in, or -1.
## The body moved into fuse_srcs when 4016 needed to name its own sources. Every caller of fuse() passes the same
## arguments it always did and reaches the same path, with fusion_summon true - the default, unchanged behaviour.
static func fuse(duel, p: int, fi: int, recipe_of: Callable, locs: Array, dest: int, deck_slots := 0, include_opp_field := false) -> int:
	var fidx: int = CustomDuelOpsRef.pile_idx(duel, p, CustomDuelOpsRef.LOC_FUSION, fi)
	if fidx == 0:
		return -1
	var fid: int = CustomDuelOpsRef.raw_id(duel, fidx)
	var rec: Array = recipe_of.call(fid)
	if rec.is_empty():
		return -1
	var srcs: Array = sources(duel, p, rec, locs, deck_slots, include_opp_field)
	if srcs.size() != rec.size():
		return -1
	return fuse_srcs(duel, p, fid, srcs, dest, true)
