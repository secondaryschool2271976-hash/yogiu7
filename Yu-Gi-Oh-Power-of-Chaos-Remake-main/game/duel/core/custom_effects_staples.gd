class_name CustomEffectsStaples
extends RefCounted
## Staple batch of 14 Dec 2026: three hand traps and three self-contained board breakers the owner sent as Arabic
## prints. Internal ids are rows 3970-3975 of game/assets/cards/extra_cards.json.
##
## WHAT THIS LAYER CAN AND CANNOT SEE - read before adding a card here.
##
## 1. A card in the HAND is offered to the engine's own chain window: 2823 Gravekeeper's Watcher already responds
##    from the hand on the opponent's turn (custom_effects_monsters_2.gd:1408) and 2847 is a hand Quick effect, so
##    the shape is not new. The SPEED is not: the central validator takes it from the native table, where these ids
##    have no row, and a speed of 1 is refused against any chain link. Every id here is therefore also in
##    CustomDuelOps.CHAIN_RESPONSE_IDS, or it can never be chained.
##
## 2. The chain entry carries NO operation category. "Would add a card from the Deck" (Ash) and "would move a card
##    from the GY" (Belle) cannot be read from the entry the way "is a Spell" can, so each of those two clauses is a
##    CURATED id list below, and every list FAILS CLOSED: an id that is not named is never negated. The derivation of
##    each list is written above it so the next reader can extend it instead of trusting it.
##
## 3. A chain entry's own zone is read exactly the way CustomDuelOps.negate_chain_entry reads it, for both engines,
##    because a second reading of the same bytes is how the two would drift apart.

const IDS: Array[int] = [3970, 3972, 3973, 3974, 3975, 3976, 3977]

const ASH_ID := 3970        # 14558127 Ash Blossom & Joyous Spring
## 59438930 GHOST OGRE IS EXCLUDED BY THE OWNER'S DECISION (2026-12-14, «سيبها برا» - leave it out), NOT FORGOTTEN.
## It is a PSYCHIC monster and this engine's race table is the classic 20 (CardDB.TYPE_NAMES / TYPE_NAMES_AR /
## TYPE_NAMES_EN, ids 1-20 plus 24 for the Divine-Beast), so there is no race id a Psychic card can carry. Printing it
## as another race would be the "two wrong races" defect again, one card later, and adding a 21st race is a product
## decision he has now declined. DO NOT re-propose it without that decision changing: it is excluded on purpose, and
## no art for it ships (an orphaned card face with no row is not a card).
const BELLE_ID := 3972      # 73642296 Ghost Belle & Haunted Mansion
const CALLED_ID := 3973     # 24224830 Called by the Grave
const CROSSOUT_ID := 3974   # 65681983 Crossout Designator
const STORM_ID := 3975      # 14532163 Lightning Storm
const VEILER_ID := 3976     # 97268402 Effect Veiler
const IMPERM_ID := 3977     # 10045474 Infinite Impermanence

## ASH BLOSSOM - "a card or effect is activated that would add a card from the Deck to the hand, Special Summon from
## the Deck, or send a card from the Deck to the GY".
## DERIVED, not guessed: every card in the pool (extra_cards.json descriptions.eng) and every base-set card (the 771
## rows of game/translations/spanish-card-catalog.json, text read from the official database by passcode) was scanned
## for the imperative form of those three actions, with the passive guard that excludes "is Special Summoned from the
## Graveyard" (a trigger that describes a summon rather than performing one). The scan's hits were read one by one.
## FAILS CLOSED: a card whose wording the scan does not recognise is simply not negated. Extend by adding an id with
## the clause that puts it here, the way GY_TARGET_CARDS is kept in custom_effects_traps.gd.
const ASH_DECK_IDS: Array[int] = [
	# base set: add from Deck to hand / Special Summon from Deck
	47, 424, 573, 651, 1040, 1054, 1108, 1109, 1110, 1114, 1115, 1117, 1119, 1120, 1122, 1123, 1212, 1240, 1318,
	# custom pool
	2509, 2523, 2525, 2532, 2539, 2543, 2560, 2582, 2583, 2586, 2588, 2594, 2595, 2596, 2619, 2633, 2634, 2673,
	2685, 2709, 2725, 2746, 2762, 2820, 2844, 2863, 2870, 2896, 2903, 3059, 3061, 3069, 3132, 3134, 3138, 3140,
	3141, 3155, 3156, 3159, 3166, 3174, 3182, 3185, 3187, 3208, 3209, 3212, 3218, 3229, 3237, 3238, 3239, 3248,
	3251, 3252, 3255, 3256, 3259, 3262, 3285, 3288, 3311, 3400, 3401, 3407, 3408, 3504, 3612, 3614, 3622, 3625,
	3687, 3695, 3701, 3708, 3798, 3901, 3903, 3937, 3939, 3942, 3949,
]

## GHOST BELLE - "a card or effect is activated that would move a card from the GY".
## DERIVED the same way as the list above, plus CustomEffectsTraps.GY_TARGET_CARDS, which is the tree's own curated
## population of cards that take a card OUT of the Graveyard (it was built for Hero's Rule 2 against the same missing
## category, so the two lists answer the same question and are kept in step by listing its ids here as well).
## A GY-BANISH COST counts: the cost is paid at activation, so the activation is one that would move a card from the
## GY. FAILS CLOSED for the same reason as above.
const BELLE_GY_IDS: Array[int] = [
	# base set: revival and GY-banish, including the three classic revives by their own wording
	1008, 1095, 1160, 1429, 1513, 1514, 1516,
	# custom pool
	2506, 2507, 2515, 2516, 2526, 2527, 2528, 2532, 2535, 2544, 2569, 2605, 2610, 2612, 2613, 2620, 2621, 2630,
	2646, 2650, 2653, 2657, 2658, 2678, 2687, 2688, 2689, 2691, 2736, 2744, 2766, 2785, 2786, 2793, 2824, 2833,
	2855, 2856, 2866, 2917, 2918, 2957, 2963, 3001, 3005, 3013, 3026, 3042, 3057, 3061, 3062, 3064, 3065, 3067,
	3092, 3100, 3127, 3131, 3133, 3137, 3139, 3141, 3142, 3143, 3158, 3165, 3170, 3181, 3185, 3186, 3207, 3209,
	3219, 3249, 3254, 3256, 3263, 3265, 3269, 3281, 3285, 3289, 3295, 3298, 3315, 3401, 3402, 3403, 3404, 3500,
	3501, 3502, 3504, 3612, 3622, 3628, 3641, 3646, 3709, 3901, 3916, 3936, 3938,
]


static func handles(cid: int) -> bool:
	return cid in IDS


## True for the three Spell cards in this batch (3973 Called by the Grave, 3974 Crossout Designator, 3975 Lightning
## Storm). Read by the facade so the spell-immunity and effect_source paths see them as Spells, not as monsters.
static func is_spell_card(cid: int) -> bool:
	return cid == CALLED_ID or cid == CROSSOUT_ID or cid == STORM_ID


## The zone of the card that owns a chain link. Same bytes, same branches as CustomDuelOps.negate_chain_entry
## (custom_duel_ops.gd:9192), which is the only other reader of them: Core keeps (player | zone << 4) in the u16 at
## +2, Joey keeps a packed ref whose bit 0 is the engine player and bits 1-5 the zone, XORed with bit 14.
static func chain_source_zone(duel, link: int) -> Vector2i:
	if link < 0:
		return Vector2i(-1, -1)
	if CustomDuelOps.is_joey(duel):
		var je: int = link if link >= 0xa55b40 else (0xa55b40 + link * 20)
		var jref: int = duel.m.u16(je + 2)
		return Vector2i(((jref >> 14) & 1) ^ (jref & 1), (jref >> 1) & 31)
	var e: int = link if link >= 0xa15e80 else (0xa15e80 + link * 0x14)
	var flags: int = duel.m.u16(e + 2)
	return Vector2i(flags & 1, (flags >> 4) & 0x3f)


## Ghost Ogre destroys "that card", and only a card that is ON THE FIELD and face up is a legal mark: a hand trap, a
## Graveyard effect or a face-down card has no card on the field to destroy, so it is refused rather than destroyed
## somewhere else.
static func chain_source_is_face_up(duel, link: int) -> bool:
	var pz: Vector2i = chain_source_zone(duel, link)
	if pz.x < 0 or pz.y < 0 or pz.y > 10:
		return false
	if CustomDuelOps.zone_idx(duel, pz.x, pz.y) == 0:
		return false
	if pz.y < 5:
		return true
	return CustomDuelOps.is_face_up(duel, pz.x, pz.y)


## "If you control no face-up cards" (Lightning Storm). Monsters and the Spell/Trap zones, face up only: a Set card is
## not a face-up card, and the Field Zone counts.
static func face_up_card_count(duel, p: int) -> int:
	var n := 0
	for z in 11:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.is_face_up(duel, p, z):
			n += 1
	return n


## NAME LOCK (Called by the Grave, Crossout Designator). One store, keyed by internal id, holding the last turn the
## name may not be activated on; the reader is called at every activation offer (both ports' validators and the custom
## facade), so a locked name cannot be activated by either player from any zone.
static func set_name_lock(duel, cid: int, until_turn: int) -> void:
	if cid <= 0:
		return
	var st: Dictionary = CustomDuelOps.state(duel)
	var locks: Dictionary = st.get_or_add("name_lock", {})
	locks[str(cid)] = until_turn


static func name_lock_refuses(duel, cid: int) -> bool:
	if cid <= 0:
		return false
	var locks: Dictionary = CustomDuelOps.state(duel).get("name_lock", {})
	if locks.is_empty():
		return false
	return int(locks.get(str(cid), -1)) >= CustomDuelOps.turn_number(duel)


## EFFECTS-NEGATED READER. One question - "are the effects of the monster in this zone negated right now" - answered
## from the state that already exists, so that a card which NEGATES an effect has something to write into.
##
## Until now every negation in this tree was a per-site Skill Drain test: `is_skill_drain_active(duel)` is consulted
## inside each card's own arm, and NEXT (3297) already writes the `effects_negated` zone flag that NOTHING reads. So
## "negate its effects until the end of this turn" was a dead write, which is why Effect Veiler, Infinite Impermanence
## and the negation half of Called by the Grave were absent rather than half-built.
##
## TWO SOURCES, one answer: the flag NEXT writes (a boolean, cleared with the zone), and a turn-stamped variant a card
## with an expiry writes. The turn stamp is compared against the current turn, so the negation ends by the clock with
## no cleanup step to forget - the same shape ChallengePenalty.RemoteBackend.verdict uses for a ban.
##
## WHERE IT IS CONSULTED (all three sites, so a native monster and an extra-pool monster answer one question):
##   * CustomCardEffects.can_activate - every extra-pool card, both engines.
##   * duel_port_h.gd f551a40 - every base-set card on Core.
##   * joey_port_y.gd f59dd90 - every base-set card on Joey.
## A monster whose effects are negated cannot activate them; that is the whole of "negate its effects" for the
## activation paths, and it is what the cell for this reader asserts.
static func set_effects_negated(duel, p: int, z: int, until_turn: int) -> void:
	if z < 0 or z >= 5:
		return
	CustomDuelOps.set_zflag_net(duel, p & 1, z, "effects_negated_until", until_turn)


static func effects_negated_at(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	var zf: Dictionary = CustomDuelOps.zflags(duel, p & 1, z)
	if bool(zf.get("effects_negated", false)):
		return true
	return int(zf.get("effects_negated_until", -1)) >= CustomDuelOps.turn_number(duel)


static func can_activate(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	var opp: int = 1 - p
	var ev: String = str(ctx.get("event", "free"))
	var in_hand: bool = loc == CustomDuelOps.LOC_HAND
	var on_st: bool = loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL
	match cid:
		3970, 3972: # Ash Blossom & Joyous Spring, Ghost Belle & Haunted Mansion
			# "When a card or effect is activated ... (Quick Effect): You can discard this card; negate that effect."
			# The responding card is in the hand and the activation belongs to the opponent; that is the whole gate
			# that is readable, and the clause itself is the curated list.
			if not in_hand or ev != "chain_negate":
				return false
			if int(ctx.get("chain_p", -1)) != opp:
				return false
			if not CustomDuelOps.can_hopt(duel, p, cid):
				return false
			var ac_id: int = int(ctx.get("chain_cid", 0))
			if cid == ASH_ID:
				return ac_id in ASH_DECK_IDS
			return ac_id in BELLE_GY_IDS
		3973: # Called by the Grave
			# Quick-Play: "target 1 monster in your opponent's GY". Offered from the hand and from a Set card; whether
			# the engine's own hand window ever offers a Quick-Play is a measurement this file cannot make.
			if not (in_hand or on_st):
				return false
			for gi in CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE):
				var gidx: int = CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gi)
				if gidx != 0 and CustomDuelOps.is_monster(duel, gidx):
					return true
			return false
		3974: # Crossout Designator
			# "Declare 1 card name; banish 1 of that card from your Deck" - the declaration is the whole offer, so the
			# card is legal whenever it can be played at all.
			return in_hand or on_st
		3975: # Lightning Storm
			# "If you control no face-up cards" plus one legal arm of the choice.
			if not (in_hand or on_st):
				return false
			if face_up_card_count(duel, p) != 0:
				return false
			# A FACE-DOWN monster is in face-down Defense Position even though the position bit reads "attack", so the
			# face-up test is part of "Attack Position monster" and not decoration.
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.is_atk_pos(duel, opp, zz):
					return true
			return CustomDuelOps.count_st(duel, opp, true) > 0
		3976: # Effect Veiler
			# "During your opponent's Main Phase (Quick Effect): You can send this card from the hand to the GY, then
			# target 1 face-up Effect Monster your opponent controls". The engine opens no window for a hand card in a
			# quiet Main Phase - its hand window is the chain window - so this card is offered by the phase tick
			# (on_main_phase) rather than by the engine. That is the same shape open_base_summon_window uses.
			if not in_hand:
				return false
			return veiler_target_zone(duel, opp) >= 0
		3977: # Infinite Impermanence
			# A Trap: from the hand only while you control no cards, or face down in the Spell/Trap zone. Either way it
			# needs a face-up monster of the opponent's to target.
			if in_hand:
				if CustomDuelOps.total_field_cards(duel, p) != 0:
					return false
			elif not on_st:
				return false
			if on_st and z >= 5 and z <= 10 and CustomDuelOps.is_face_up(duel, p, z):
				return false
			return imperm_target_zone(duel, opp) >= 0
	return false


static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	var opp: int = 1 - p
	match cid:
		3970, 3972: # Ash Blossom & Joyous Spring, Ghost Belle & Haunted Mansion
			var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)
			if hi < 0:
				return false
			# Discard is the COST: it is paid whether or not the negation lands, so it runs before the entry is read.
			CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
			var link: int = int(ctx.get("target_link", -1))
			if link >= 0:
				CustomDuelOps.negate_chain_entry(duel, link, false)
			CustomDuelOps.mark_hopt(duel, p, cid)
			return true
		3973: # Called by the Grave
			_called_pick(duel, p, opp)
			return true
		3974: # Crossout Designator
			_crossout_declare(duel, p)
			return true
		3975: # Lightning Storm
			_storm_choose(duel, p, opp)
			return true
		3976: # Effect Veiler
			var vhi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)
			var vz: int = veiler_target_zone(duel, opp)
			if vhi < 0 or vz < 0:
				return false
			CustomDuelOps.discard_hand_slot(duel, p, vhi, 1)
			_negate_monster_effects(duel, p, opp, vz, 0)
			return true
		3977: # Infinite Impermanence
			var iz: int = imperm_target_zone(duel, opp)
			if iz < 0:
				return false
			if loc == CustomDuelOps.LOC_HAND:
				var ihi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)
				if ihi < 0:
					return false
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, ihi, p, CustomDuelOps.LOC_GRAVE)
			else:
				# "then, if this card was Set before activation, also negate the effects of all other face-up
				# Spell/Traps currently on the field" - the same column. The board's column IS the zone index, so the
				# card's own zone gives the column. The Spell/Trap half needs a reader for a Spell/Trap's effects,
				# which is a different question from a monster's and is NOT implemented: named in
				# docs/custom-cards-unsupported.md.
				CustomDuelOps.send_zone_to_gy(duel, p, z)
			_negate_monster_effects(duel, p, opp, iz, 0)
			return true
	return false


## Called by the Grave: the player picks the opponent's Graveyard monster. When no list can be drawn (CPU seat,
## headless, no hook) the automatic pick is the highest-ATK monster, which is what choose_pile_card answers.
static func _called_pick(duel, p: int, opp: int) -> void:
	var labels: Array = []
	var tokens: Array = []
	for gi in CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE):
		var gidx: int = CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gi)
		if gidx == 0 or not CustomDuelOps.is_monster(duel, gidx):
			continue
		var gid: int = CustomDuelOps.raw_id(duel, gidx)
		if gid in tokens:
			continue
		tokens.append(gid)
		labels.append(CustomDuelOps.display_name(duel, gid))
	if tokens.is_empty():
		return
	# TWO INDEX SPACES, and this is the defect the 20:18 run found: choose_pile_card and find_pile_index_by_id both
	# answer a PILE index, while raw_id takes a CARD index. The first cut passed the pile index to raw_id, read 0, and
	# returned before the banish - so the card activated, opened no window and did nothing, which is exactly what the
	# run reported ("81 still in the Graveyard"). The pile index is kept as a pile index all the way to the banish.
	var fallback: int = CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true)
	var cb := func(picked: int) -> void:
		var gslot: int = -1
		if picked > 0:
			gslot = CustomDuelOps.find_pile_index_by_id(duel, opp, CustomDuelOps.LOC_GRAVE, picked)
		elif fallback >= 0:
			gslot = fallback
		if gslot < 0 or gslot >= CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE):
			return
		var gid2: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gslot))
		if gid2 <= 0:
			return
		CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, gslot)
		# "until the end of the next turn its effects are negated and neither player can activate cards or effects
		# with that name". The name half is the lock; the "its effects are negated" half is NOT implemented and is
		# named in docs/custom-cards-unsupported.md, because no effect path in this tree reads a per-card negation
		# state (the same gap that stops Effect Veiler and Infinite Impermanence).
		set_name_lock(duel, gid2, CustomDuelOps.turn_number(duel) + 1)
	var title: String = CustomDuelOps.lang_text("نودي من القبر: اختر وحشاً في مقبرة الخصم", "Llamado desde la Tumba: elige un monstruo del Cementerio rival", "Called by the Grave: target a monster in your opponent's GY")
	if not CustomDuelOps.ask_pick(duel, p, title, labels, tokens, cb):
		cb.call(-1)


## Crossout Designator: declare a name with the same picker The True Name and Great Phantom Thief use, banish one copy
## from the Deck if there is one, and lock the name for the rest of the turn only when a copy was actually banished
## ("and if you do").
static func _crossout_declare(duel, p: int) -> void:
	var cb := func(picked: int) -> void:
		if picked <= 0:
			return
		var slot: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, picked)
		if slot >= 0 and CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_DECK, slot) > 0:
			set_name_lock(duel, picked, CustomDuelOps.turn_number(duel))
	var title: String = CustomDuelOps.lang_text("محدد الإلغاء: أعلن اسم بطاقة", "Anulador Cruzado: declara el nombre de una carta", "Crossout Designator: declare a card name")
	if not CustomDuelOps.ask_declare(duel, p, title, "name", cb):
		return


## Lightning Storm: one of the two printed arms, chosen by the player. The labels carry the choice; the tokens are
## 0 (monsters) and 1 (Spells and Traps).
static func _storm_choose(duel, p: int, opp: int) -> void:
	var labels: Array = [
		CustomDuelOps.lang_text("دمّر كل وحوش الخصم في وضعية الهجوم", "Destruye todos los monstruos en Posición de Ataque del rival", "Destroy all Attack Position monsters your opponent controls"),
		CustomDuelOps.lang_text("دمّر كل بطاقات السحر والفخ للخصم", "Destruye todas las Mágicas y Trampas del rival", "Destroy all Spells and Traps your opponent controls"),
	]
	var tokens: Array = [0, 1]
	var cb := func(arm: int) -> void:
		if arm == 0:
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.is_atk_pos(duel, opp, zz):
					CustomDuelOps.destroy_zone(duel, opp, zz)
		elif arm == 1:
			for zz in range(5, 11):
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
					CustomDuelOps.destroy_zone(duel, opp, zz)
	var title: String = CustomDuelOps.lang_text("عاصفة البرق: اختر تأثيراً", "Tormenta de Relámpagos: elige un efecto", "Lightning Storm: choose one effect")
	if not CustomDuelOps.ask_pick(duel, p, title, labels, tokens, cb):
		cb.call(0)


## The first face-up Effect Monster the opponent controls, or -1. "Effect Monster" is the prop's own kind field
## (is_effect_monster), not a name test, so a Normal monster with an errata is never a legal target.
static func veiler_target_zone(duel, opp: int) -> int:
	for z in 5:
		if CustomDuelOps.zone_idx(duel, opp, z) == 0:
			continue
		if not CustomDuelOps.is_face_up(duel, opp, z):
			continue
		if CustomDuelOps.is_effect_monster(duel, CustomDuelOps.zone_idx(duel, opp, z)):
			return z
	return -1


## Infinite Impermanence targets "1 face-up monster your opponent controls", Effect or not.
static func imperm_target_zone(duel, opp: int) -> int:
	for z in 5:
		if CustomDuelOps.zone_idx(duel, opp, z) != 0 and CustomDuelOps.is_face_up(duel, opp, z):
			return z
	return -1


## Write the negation through the ONE reader. `extra` is reserved for the "and if you do, also ..." riders a later card
## may need; today every caller passes 0.
static func _negate_monster_effects(duel, p: int, target_p: int, target_z: int, _extra: int) -> void:
	set_effects_negated(duel, target_p, target_z, CustomDuelOps.turn_number(duel))


## EFFECT VEILER'S WINDOW. The engine offers a hand card only inside a chain, and a quiet Main Phase has no chain, so
## a Quick Effect whose timing is "during your opponent's Main Phase" would never be offered. This opens that window
## itself, once per phase per player, the way CustomEffectsTraps.open_base_summon_window opens its own: the offer is a
## real Yes/No dialog through optional_effect, and the resolve is the same code path the card's own arm runs.
static func on_main_phase(duel, turn_p: int, ph: int) -> void:
	if ph != CustomDuelOps.PHASE_M1 and ph != CustomDuelOps.PHASE_M2:
		return
	var st: Dictionary = CustomDuelOps.state(duel)
	for p in [0, 1]:
		if (p & 1) == (turn_p & 1):
			continue
		var key := "veiler_offer_%d_%d_%d" % [CustomDuelOps.turn_number(duel), ph, p]
		if bool(st.get(key, false)):
			continue
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, VEILER_ID) < 0:
			continue
		if veiler_target_zone(duel, turn_p & 1) < 0:
			continue
		st[key] = true
		var body := func() -> void:
			var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, VEILER_ID)
			var tz: int = veiler_target_zone(duel, turn_p & 1)
			if hi < 0 or tz < 0:
				return
			CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
			_negate_monster_effects(duel, p, turn_p & 1, tz, 0)
		CustomDuelOps.optional_effect(duel, p, VEILER_ID, body)
