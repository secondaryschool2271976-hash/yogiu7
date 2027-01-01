class_name CustomEffectsTraps
extends RefCounted
## Faithful implementations for all 97 custom Trap cards (2521..3108) across Core and Joey.

## 1017 Ultimate Offering is a BASE-PACK trap like 969: it is reachable only through NATIVE_OVERRIDES
## (custom_card_effects.gd:43), which makes f56e540 answer "no engine row" for it and sends its activation and its
## resolution to this file. Without that override an entry for it here would be dead code.
## Joker's Wild (4014): the Spells whose printed text names all three Knights. Derived 2026-12-25 by reading
## every row's descriptions.eng in the pool for the three names - 4013 Face Card Fusion and 4018 Joker's
## Straight are the only two, and 4014 itself is excluded (it is the Trap, not a copy target).
const JW_COPY_IDS: Array[int] = [4013, 4018]


## Every Deck slot holding a Spell this Trap can copy. Checked before the offer and again at resolution.
static func _jw_deck_candidates(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_DECK, i)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) in JW_COPY_IDS:
			out.append(i)
	return out


const IDS: Array[int] = [
	3690,
	# 3954 sits at the top of this array rather than beside the numeric rows it belongs with: the 3988 handler
	# patch inserts at line 19 and again just below FINAL_GEAS, so an entry in either place cannot be applied on
	# top of it in either order. Two patches whose context blocks meet at the same line do not compose.
	3954, # Canopic Protector: opponent activates a card or effect -> Special Summon 1 "Horus" monster.
	969, 1017, 1029,
	2521, 2529, 2553, 2605, 2606, 2621, 2629, 2631, 2644, 2650,
	2652, 2658, 2707, 2715, 2718, 2720, 2724, 2734, 2737, 2745,
	2747, 2750, 2751, 2759, 2766, 2769, 2773, 2774, 2779, 2780,
	2781, 2787, 2791, 2792, 2796, 2797, 2798, 2799, 2802, 2824,
	2827, 2828, 2829, 2832, 2837, 2852, 2856, 2858, 2859, 2860,
	2867, 2869, 2871, 2875, 2887, 2916, 2917, 2919, 2920, 2927,
	2932, 2944, 2951, 2952, 2953, 2954, 2955, 2957, 2971, 2978,
	2979, 2980, 2982, 2985, 3006, 3007, 3012, 3014, 3015, 3024,
	3037, 3040, 3041, 3042, 3044, 3067, 3068, 3073, 3075, 3077,
	3102, 3103, 3104, 3105, 3106, 3107, 3108, 3131, 3163, 3164, 3165, 3167, 3168, 3169, 3172, 3173, 3513,
	3283, 3286, 3288, 3289, 3291, 3297, 3313, 3684, 3914, 3940,
	FINAL_GEAS,
	# 25 Dec 2026, the Yubel-deck batch: 4014 Joker's Wild (copy a Spell that names all three Knights).
	4014,
	# 2027-01-01 batch: 4021 Legacy of Yata-Garasu, 4023 Graceful Revival, 4026 Accumulated Fortune.
	4021, 4023, 4026
]

## Final Geas. THE NUMBER IS THE PACK ALLOCATION AT THE TIME OF WRITING, NOT A PERMANENT FACT: it was 3978 on
## origin/main 9da95eab (3952 in the lane tree before that moved). Naming it once is the point - the id appears in


## the IDS gate above, in can_activate and in resolve, and a renumber that missed one of three places would leave a
## Trap that still renders, still activates and does nothing. Re-point this and the compile error finds the rest.
const FINAL_GEAS := 3978


## "a monster(s) with an ORIGINAL Level of 7 or higher [was] sent from each player's field to the Graveyard this
## turn". The port already records the fact: sent_gy_field_this_turn is a per-player list of card ids that left that
## player's FIELD for the GY this turn, appended by the native destroy route (duel_port_e.gd:180-181) and by the
## custom send paths (custom_duel_ops.gd:3294-3295). The level asked for is the PRINTED one, which monster_level
## reads, not a boosted or reduced one.
static func _l7_from_field_this_turn(duel, p: int) -> bool:
	var lists: Array = CustomDuelOps.state(duel).get("sent_gy_field_this_turn", [[], []])
	if (p & 1) >= lists.size():
		return false
	for cid in lists[p & 1]:
		if int(cid) == 0:
			continue
		var idx: int = duel.cards.index_of(int(cid) & 0xffff)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.monster_level(duel, idx) >= 7:
			return true
	return false


## Spellcaster is a TYPE, not a race: the pack stores it in bits 20-24 of prop (18), the same test
## extra_card_effects.gd:336 makes for SPEC_SPELLCASTER.
static func _fg_is_spellcaster(duel, idx: int) -> bool:
	return idx != 0 and ((duel.cards.prop(idx) >> 20) & 0x1f) == 18


# Hero's Rule 2 (3684) negates a Spell, Trap or Effect Monster effect that TARGETS a card(s) in the
# Graveyard. Measured on this engine: at chain_negate time the responding chain entry records no target
# at all (tp=-1 tz=-1, target byte low bits 2 rather than 1) for Monster Reborn 1008, Premature Burial
# 1160 and Call of the Haunted 1095 alike - the target is chosen later, during resolution. So there is
# no signal to read and this is a CURATED list, not a measurement. It fails closed: an activation whose
# card is not named here is REFUSED, so a card missing from the list is never wrongly negated, and every
# entry carries the printed clause that puts it here. Add to it only with the clause in hand.
const GY_TARGET_CARDS := {
	2506: "Amulet Dragon - target 1 Spellcaster monster in your GY",
	2535: "Cyber Dragon Nachster - target 1 Machine monster with 2100 ATK or DEF in your GY",
	2544: "Dark Magician of Chaos - target 1 Spell in your GY",
	2569: "Elemental HERO Thunder Giant - Voltic Thunder - target 1 'Elemental HERO' monster in your GY",
	2605: "Mayakashi Metamorphosis - target 1 of your 'Mayakashi' monsters that is banished or in your GY",
	2612: "Millennium Seeker - target 1 monster in your opponent's GY",
	2621: "Obliterate!!! - target 1 'Forbidden One' monster or 'Exodia' card in your GY",
	2646: "Skyscraper 2 - Hero City - target 1 'Elemental HERO' monster in your GY",
	2736: "The Puppet Magic of Dark Ruler - Target 1 Fiend monster in your GY",
	2766: "Soul Demolition - targets 1 monster in their opponent's GY",
	2786: "The Warrior Returning Alive - Target 1 Warrior monster in your GY",
	2793: "Book of Life - Target 1 Zombie monster in your GY",
	2824: "Rite of Spirit - Target 1 'Gravekeeper's' monster in your GY",
	2855: "Gravekeeper's Chief - target 1 'Gravekeeper's' monster in your GY",
	2856: "Pharaoh's Treasure - target 1 card in your GY",
	2917: "Hidden Spellbook - Target 2 Spell Cards in your Graveyard",
	2918: "Double Spell - target 1 Spell in your opponent's GY",
	2957: "Miracle Restoring - target 1 'Dark Magician' or 'Buster Blader' in your GY",
	2963: "Autonomous Action Unit - target 1 monster in your opponent's Graveyard",
	3005: "Fairy of the Spring - Target 1 Equip Spell Card in your Graveyard",
	3013: "Spell Reproduction - target 1 Spell in your GY",
	3042: "Archfiend's Roar - target 1 'Archfiend' monster in your GY",
	3057: "Desrook Archfiend - target that 'Terrorking Archfiend' in your GY",
	3061: "Dark Scorpion - Meanae the Thorn - Target 1 'Dark Scorpion' card in your GY",
	3062: "Guardian Elma - target 1 appropriate Equip Spell Card in your Graveyard",
	3064: "Keldo - Target 2 cards in your opponent's GY",
	3065: "Des Feral Imp - Target 1 card in your GY",
	3127: "Lord Poison - Target 1 Plant monster in your GY",
	3131: "Red-Eyes Spirit - Target 1 'Red-Eyes' monster in your GY",
	3133: "Red-Eyes Alternative Black Dragon - target 1 Level 7 or lower 'Red-Eyes' monster in your GY",
	3137: "Return of the Dragon Lords - Target 1 Level 7 or 8 Dragon monster in your GY",
	3138: "The Black Stone of Legend - target 1 Level 7 or lower 'Red-Eyes' monster in your Graveyard",
	3142: "Red-Eyes Wyvern - target 1 'Red-Eyes' monster in your GY",
	3143: "Dark Factory of Mass Production - Target 2 Normal Monsters in your Graveyard",
	3158: "Elemental HERO Ocean - target 1 'HERO' monster you control or in your Graveyard",
	3165: "Hero Blast - Target 1 'Elemental HERO' Normal Monster in your Graveyard",
	3170: "Fifth Hope - Target 5 'Elemental HERO' cards in your Graveyard",
	3185: "Heroic Envoy - target 1 'Heroic' card in your GY",
	3186: "Double Hero Attack - Target 1 'HERO' Fusion Monster in your GY",
	3263: "Elemental HERO Core - target 1 Level 8 or lower 'Elemental HERO' Fusion Monster in your Graveyard",
	3269: "Elemental HERO Flash - target 1 Normal Spell Card in your Graveyard",
	3271: "Elemental HERO Liquid Soldier - target 1 Level 4 or lower 'HERO' monster in your GY",
	3273: "Elemental HERO Solid Soldier - target 1 'HERO' monster in your GY",
	3289: "Magistery Alchemist - target 1 'HERO' monster in your GY",
	3293: "Neo Space Connector - target 1 'Neo-Spacian' monster or 1 'Elemental HERO Neos' in your GY",
	3298: "O - Oversoul - Target 1 'Elemental HERO' Normal Monster in your Graveyard",
	3315: "Wroughtweiler - Target 1 'Elemental HERO' card and 1 'Polymerization' in your Graveyard",
	3500: "Legendary Knight Timaeus - targeted for an attack: You can target 1 Spell in your GY",
	3501: "Legendary Knight Critias - targeted for an attack: You can target 1 Trap in your GY",
	3502: "Legendary Knight Hermos - targeted for an attack: You can target 1 Effect Monster in your GY",
	1008: "Monster Reborn - Select 1 Monster Card from either your opponent's or your own Graveyard",
	1095: "Call Of The Haunted - Select 1 monster from your Graveyard and Special Summon it",
	1160: "Premature Burial - Select 1 Monster Card from your Graveyard, Special Summon it",
}

static func handles(cid: int) -> bool:
	return cid in IDS


## 969 Chain Destruction: how many cards in the summoning player's hand and Deck still carry the summoned
## monster's id. can_activate uses the same count resolve() destroys, so the gate and the effect cannot drift.
static func _cd_copies(duel, owner: int, z: int) -> int:
	if z < 0 or z >= 5:
		return 0
	var cid: int = CustomDuelOps.zone_id(duel, owner, z)
	if cid == 0:
		return 0
	var n := 0
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
		for i in CustomDuelOps.pile_count(duel, owner, loc):
			var idx: int = CustomDuelOps.pile_idx(duel, owner, loc, i)
			if idx != 0 and CustomDuelOps.raw_id(duel, idx) == cid:
				n += 1
	return n


## BASE-PACK TRAPS THAT RESPOND TO A SUMMON NEED A WINDOW THE PORT OPENS ITSELF.
## duel_port_h.gd f551a40 asks the custom layer only when the card has NO engine effect row (`row < 0`), which is
## true of the extra pool (2500+) and false of every base-pack id. So a base trap in IDS is reachable from the
## player's own S/T menu (duel_port_m.gd:1195 has no row test) but NOT from the engine's summon window. This list
## is the explicit exception: these ids get a port-side window opened at the summon choke point
## (CustomCardEffects.on_summon_or_flip), and nothing else does, so no extra-pool trap is offered twice.
const BASE_SUMMON_TRAP_IDS: Array[int] = [969]


## The summon window for the ids above: for each face-down S/T zone of the summoning player's opponent, ask the
## card whether it responds to THIS summon and resolve the first one that does, then send it to the GY (this path
## has no engine chain entry to do it). Guarded so a resolution that triggers another summon cannot re-enter.
static func open_base_summon_window(duel, summon_p: int, summon_z: int) -> void:
	var st: Dictionary = CustomDuelOps.state(duel)
	if bool(st.get("in_base_summon_window", false)):
		return
	if summon_z < 0 or summon_z >= 5:
		return
	var atk: int = CustomDuelOps.eff_atk(duel, summon_p, summon_z)
	if atk <= 0:
		return
	var owner: int = 1 - (summon_p & 1)
	var ctx: Dictionary = {"event": "summon", "summon_p": summon_p & 1, "summon_z": summon_z, "summon_atk": atk, "is_trap": true}
	for z in range(5, 10):
		var idx: int = CustomDuelOps.zone_idx(duel, owner, z)
		if idx == 0 or CustomDuelOps.is_face_up(duel, owner, z):
			continue
		var cid: int = CustomDuelOps.raw_id(duel, idx)
		if not (cid in BASE_SUMMON_TRAP_IDS):
			continue
		if not can_activate(duel, owner, cid, CustomDuelOps.LOC_FIELD_ST, z, ctx):
			continue
		st["in_base_summon_window"] = true
		CustomCardEffects.resolve_chain_link(duel, owner, cid, CustomDuelOps.LOC_FIELD_ST, z, ctx)
		CustomDuelOps.send_zone_to_gy(duel, owner, z)
		st["in_base_summon_window"] = false
		break


## 3914 Wotan's Judgment needs a Spell Card in the hand to switch with the top of the Deck.
static func _wj_spell_in_hand(duel, p: int) -> bool:
	for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)):
			return true
	return false


## FACEUP_DEAD_ACTIVATE_IDS: Continuous Traps whose face-up activation resolves into nothing.
## MEASURED 2026-12-18 against the reported defect "a face-up trap offers Activate". Each id here was read in
## resolve() and its arm either does not exist, is a bare `return true`, or acts only when a ctx event says so.
## Three cards that leak the same mask are deliberately NOT here, because their arms change state with no ctx event
## and the offer is how the player uses them: 2979 (re-enforces Rivalry, which can destroy monsters), 3037 (changes
## every face-up monster's position), 2652 (reads 2501 in play, then acts).
## 2644 Skill Drain and 2927 Pitch-Black Power Stone were kept off this list on a first reading and then moved ON it:
## both arms are the ACTIVATION itself, paid or placed once - 2644 pays its 1000 LP cost, 2927 places its 3 spell
## counters - and neither has a can_opt or an already-face-up guard, so leaving them offered lets a player pay the
## cost or add the counters again for an effect that is already running. 2766 Soul Demolition and 3077 Battle-Scarred never reach this list either: their gates are
## condition-dependent and the Activate action is the ONLY route to their resolve, since the tree has no face-up
## trap effect dispatcher (the only one, _faceup_effect_monsters, is for monsters) and on_continuous_enforce does
## not carry them.
## WHY A DENY LIST AND NOT A ZONE RULE: a deny list of cards measured to have nothing behind the offer cannot close
## a card that was never measured leaking. A future card of the same shape stays broken and known rather than being
## silently changed. Do not "improve" this into a blanket refusal on _z >= 5 and _z <= 9 - that is the version that
## deletes working effects.
const FACEUP_DEAD_ACTIVATE_IDS: Array[int] = [
	2644, 2707, 2734, 2745, 2750, 2769, 2779, 2781, 2828, 2860, 2867, 2927, 3103, 3105,
]

## 3954 Canopic Protector: the first "Horus" monster in the hand, then the Graveyard, as Vector2i(loc, pile index),
## or Vector2i(-1, -1) when there is none. Name-matched rather than an id list, because the pool's Horus cards are not
## a contiguous block and the card's own text is a name search ("1 'Horus' monster").
static func _horus_row(duel, p: int) -> Vector2i:
	for cp_loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
		for cp_i in CustomDuelOps.pile_count(duel, p, int(cp_loc)):
			var cp_idx: int = CustomDuelOps.pile_idx(duel, p, int(cp_loc), cp_i)
			if cp_idx != 0 and CustomDuelOps.is_monster(duel, cp_idx) and CustomDuelOps.name_matches(duel, cp_idx, "horus"):
				return Vector2i(int(cp_loc), cp_i)
	return Vector2i(-1, -1)


static func can_activate(duel, p: int, cid: int, loc: int, _z: int, ctx: Dictionary) -> bool:
	p &= 1
	if cid in FACEUP_DEAD_ACTIVATE_IDS and _z >= 5 and _z <= 9 and CustomDuelOps.is_face_up(duel, p, _z):
		return false
	var opp = 1 - p
	var ev := str(ctx.get("event", "free"))
	var pf = CustomDuelOps.pflags(duel, p)
	if cid == 4014:
		# Joker's Wild: a Main Phase or Battle Phase Trap whose cost is a Spell from the Deck that names all three
		# Knights. With no such Spell in the Deck there is nothing to copy, so it is not offered at all.
		if loc != CustomDuelOps.LOC_HAND and loc != CustomDuelOps.LOC_FIELD_ST:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 4014, 0):
			return false
		var jw_ph: int = CustomDuelOps.phase(duel)
		if jw_ph != CustomDuelOps.PHASE_M1 and jw_ph != CustomDuelOps.PHASE_BP and jw_ph != CustomDuelOps.PHASE_M2:
			return false
		return not _jw_deck_candidates(duel, p).is_empty()
	if cid == 3954:
		# Canopic Protector, clause 1: "Once per Chain, when your opponent activates a card or effect: You can
		# Special Summon 1 'Horus' monster from your hand or GY". The activation event is the OPPONENT's chain link,
		# which is chain_negate with chain_p the opponent - the same two fields 2823 Gravekeeper's Watcher reads for
		# the same trigger. The window is NOT offered with nothing to summon: that is the control arm's claim, and an
		# unconditional offer would make the pair red on the control rather than on the card.
		# TWO NAMED GAPS, both printed on the card and neither approximated here:
		#  - "but for the rest of this turn, you cannot Special Summon monsters with the same original name by the
		#    effect of 'Canopic Protector'": the tree has no per-card-NAME Special Summon lock. ss_lock_refuses
		#    carries kinds (divine, machine, dark_hero, heroic, fiend), not names, and writing it as a kind would
		#    refuse summons this card does not refuse.
		#  - clause 2 ("If this card is sent from the hand or field to the GY: You can Set this card, but banish it
		#    when it leaves the field") has no marker either: nothing in the tree records "banish this when it leaves".
		if ev != "chain_negate" or int(ctx.get("chain_p", -1)) != opp:
			return false
		if CustomDuelOps.free_monster_zone(duel, p) < 0:
			return false
		return _horus_row(duel, p).x >= 0
	if int(pf.get("cannot_activate_st_until_turn", -1)) >= CustomDuelOps.turn_number(duel):
		return false
	if int(pf.get("locked_st_until_ep", -1)) == CustomDuelOps.turn_number(duel):
		return false
	# A Trap Card in the hand is never activatable, except this turn after Bubble Illusion (3276) set trap_hand_turn,
	# and NEXT (3297), whose own text lets it be activated from the hand while its controller controls no cards.
	if loc == CustomDuelOps.LOC_HAND and int(pf.get("trap_hand_turn", -1)) != CustomDuelOps.turn_number(duel) \
			and not (cid == 3297 and CustomDuelOps.count_monsters(duel, p, false) == 0 and CustomDuelOps.count_st(duel, p, true) == 0):
		return false
	match cid:
		1017: # Ultimate Offering: the ONE activation turns it face up; after that there is nothing left to activate,
			# because the extra Normal Summon/Set it grants is a standing permission the summon gate reads from the
			# face-up card itself (CustomDuelOps.ultimate_offering_ready). Offering a second activation on a card
			# that is already face up would be a button that does nothing.
			return loc == CustomDuelOps.LOC_FIELD_ST and _z >= 5 and _z <= 9 \
					and not CustomDuelOps.is_face_up(duel, p, _z)
		3914: # Wotan's Judgment: a monster is targeted for an attack, and there is a Spell in the hand to switch with
			# the top of the Deck. Both halves are written as of 2026-12-12: the "negate the attack and end the Battle
			# Phase" half used to be refused here with a note saying this tree could not end a Battle Phase, and that note
			# was stale - CustomDuelOps.end_battle_phase exists (custom_duel_ops.gd:3088) and 3233 Glow Moss already
			# called it. See the resolve arm for the order the two primitives have to run in.
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp and int(ctx.get("def_p", -1)) == p \
					and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0 and _wj_spell_in_hand(duel, p)
		3940: # Eternal Favorite: a face-up continuous trap printed "Once per turn: You can activate 1 of these
			# effects (but you can only use each effect ... once per turn)", so the two slots are independent and the
			# card is offered while EITHER is legal. Which one runs is the player's choice in resolve.
			return _ef_eff1_ok(duel, p) or _ef_eff2_ok(duel, p)
		3513: # Tyrant Wing: equip to 1 face-up Dragon monster on the field
			return not _tw_dragon_zones(duel).is_empty()
		3172: # Hero Counterattack
			return _destroyed_ev(ev, ctx) and int(ctx.get("destroyed_p", -1)) == p and bool(ctx.get("destroyed_battle", false)) and int(ctx.get("destroyed_id", 0)) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0
		3173: # Change of Hero - Reflector Ray
			return _destroyed_ev(ev, ctx) and int(ctx.get("destroyed_p", -1)) == p and bool(ctx.get("destroyed_battle", false)) and _hero_fusion_gy_level(duel, p, int(ctx.get("destroyed_id", 0))) > 0
		3167: # Elemental Recharge
			return _hero_faceup_count(duel, p) > 0
		3168: # Edge Hammer
			return CustomDuelOps.count_faceup_id(duel, p, 3149) > 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0
		3169: # Clay Charge
			var cc_dz: int = int(ctx.get("def_z", -1))
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp and int(ctx.get("def_p", -1)) == p and cc_dz >= 0 and cc_dz < 5 and CustomDuelOps.zone_idx(duel, p, cc_dz) != 0 and CustomDuelOps.zone_id(duel, p, cc_dz) == 2558
		3289: # Magistery Alchemist: 4 HERO monsters in the GY and/or face-up field, and 1 HERO left in the GY to Summon
			return CustomDuelOps.can_opt(duel, p, 3289) and CustomDuelOps.free_monster_zone(duel, p) >= 0 \
					and _magistery_ok(duel, p)
		3684: # Hero's Rule 2: negate the activation of a Spell, Trap or Effect Monster effect that targets a card
			# in the Graveyard. The chain entry records no target at activation time (see GY_TARGET_CARDS), so this
			# reads the curated list and fails CLOSED: a card not named there is refused, never allowed by default.
			return ev == "chain_negate" and GY_TARGET_CARDS.has(int(ctx.get("chain_cid", 0)))
		3283: # Feather Wind: negate the activation of a Spell/Trap while a face-up Elemental HERO Avian is controlled
			return ev == "chain_negate" and (bool(ctx.get("is_spell", false)) or bool(ctx.get("is_trap", false))) \
					and CustomDuelOps.has_faceup_id(duel, p, 2555)
		3286: # Hero Spirit: an Elemental HERO of yours was destroyed by battle this turn
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp and _hero_battle_destroyed_turn(duel, p)
		3288: # Kid Guard: Tribute 1 "Hero Kid". The pool HAS that card: 3614 Hero Kid, printed "Hero Kid" (ara "الفتى الشجاع")
			# Printed text: "Tribute 1 \"Hero Kid\"; negate the attack, then add 1 \"Elemental HERO\" monster from your Deck
			# to your hand." The Tribute is the activation condition; the Deck is read only when the add resolves, and the
			# resolve already guards on a target existing. Requiring _ehero_in_deck here refused an activation the card allows.
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp and _hero_kid_zone(duel, p) >= 0
		3291: # Mirror Gate: the attack targets a face-up Elemental HERO you control
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp and int(ctx.get("def_p", -1)) == p \
					and _mirror_gate_zone(duel, p, int(ctx.get("def_z", -1))) >= 0
		3297: # NEXT: Neo-Spacian / Elemental HERO Neos monsters in the hand or GY; from the hand only with no cards controlled
			return CustomDuelOps.can_opt(duel, p, 3297) and _next_cids(duel, p).size() > 0 \
					and CustomDuelOps.free_monster_zone(duel, p) >= 0
		3313: # Terra Firma Gravity: during the opponent's Battle Phase while you control Elemental HERO Terra Firma
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp and CustomDuelOps.has_faceup_id(duel, p, 3203) \
					and CustomDuelOps.count_monsters(duel, opp, false) > 0
		3163: # Hero Barrier
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp
		3164: # Hero Signal
			return _destroyed_ev(ev, ctx) and int(ctx.get("destroyed_p", -1)) == p and bool(ctx.get("destroyed_battle", false)) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and (CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4 and not CustomDuelOps.is_extra_deck_monster(d, idx), true) >= 0 or CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4, true) >= 0)
		3165: # Hero Blast
			return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_normal_monster(d, idx), true) >= 0
		3131: # Red-Eyes Spirit
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel) and _red_eyes_spirit_target(duel, p) >= 0
		969: # Chain Destruction: the opponent summoned a monster with ATK 2000 or less and a same-name copy is
			# still in the summoner's hand or Deck (a summon with no copy left is not this card's activation).
			return (ev == "summon" or ev == "normal_summon" or ev == "special_summon") \
					and int(ctx.get("summon_p", -1)) == opp and int(ctx.get("summon_atk", 0)) <= 2000 \
					and _cd_copies(duel, opp, int(ctx.get("summon_z", -1))) > 0
		4021: # Legacy of Yata-Garasu: a Normal Trap with no condition on the activation - the second bullet's
			# "activate only if your opponent controls a face-up Spirit monster" is a condition on THAT bullet, so it is
			# asked in the resolver where the player picks which of the two effects to use, not here where it would
			# refuse the card outright and take the first bullet with it.
			return true
		4023: # Graceful Revival: "Activate this card by targeting 1 Level 2 or lower monster in your Graveyard."
			# The target is fixed at activation, so the gate needs one to exist and a zone for it to arrive in.
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 \
				and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return idx != 0 and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) <= 2, true) >= 0
		4026: # Accumulated Fortune: "Activate only as Chain Link 4 or higher." chain_depth() is the number of links
			# ALREADY on the chain, so this activation becomes link depth+1 and the condition is depth >= 3. The second
			# printed restriction - no two cards with the same name in that chain - has NO facility here: the chain's
			# own card ids are not readable from this layer. NAMED GAP, not measured.
			return CustomDuelOps.chain_depth(duel) >= 3
		2521: # Bottomless Trap Hole
			return (ev == "summon" or ev == "normal_summon") and int(ctx.get("summon_p", -1)) == opp and int(ctx.get("summon_atk", 0)) >= 1500
		2529: # Compulsory Evacuation Device
			return CustomDuelOps.count_total_monsters_on_field(duel) > 0
		2553, 2631, 2832, 2955, 3075, 3104, 3108:
			if cid == 2955 and not _has_archetype_on_field(duel, p, CustomDuelOps.AMAZONESS_IDS):
				return false
			if cid == 3075 and CustomDuelOps.count_monsters(duel, p, true) == 0:
				return false
			if cid == 3104:
				var has_def = false
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and not CustomDuelOps.is_atk_pos(duel, opp, zz):
						has_def = true
						break
				if not has_def:
					return false
			if cid == 3108:
				# A Hero Emerges. The gate has to give the same answer the resolve does (the 3108 branch below:
				# summon only when the random card is a monster AND a Monster Zone is free, otherwise send it to
				# the GY), and Konami's OCG card database says the card cannot be activated when the hand holds no
				# Monster Card at all. So the gate asks that question with the resolve's own primitives instead of
				# a bare pile count: a hand of only Spells and Traps used to pass this gate and then resolve into
				# "send it to the GY", which the rulings do not allow.
				# The free-zone clause is the same clause the resolve uses and is already implied by it (with no
				# free zone the resolve summons nothing), kept explicit because a reader looking for the zone
				# condition should find it here rather than infer it from the resolve.
				if CustomDuelOps.free_monster_zone(duel, p) < 0:
					return false
				var ae_any_monster := false
				var ae_hand_n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
				for ae_i in ae_hand_n:
					if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, ae_i)):
						ae_any_monster = true
						break
				if not ae_any_monster:
					return false
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp
		2605: # Mayakashi Metamorphosis
			# "Discard 1 card, then target 1 of your "Mayakashi" monsters that is banished or in your GY." The discard
			# is a COST and it is paid before the target is chosen, so ONE Mayakashi in hand is already a legal target:
			# the discard puts it in the GY, and the resolve arm re-finds the target AFTER the cost (:802-813).
			# SO THE GATE ACCEPTS A TARGET THE COST WOULD CREATE, not only one that exists already. It has to:
			# can_activate is a pure read that runs before any card is chosen (duel_port_h.gd:852, duel_port_f.gd:270),
			# and a gate demanding a Mayakashi already in the GY or the banishment refused the card in the only
			# position its printed text lets it work from - measured 2026-12-19: hand=[4009] with the Trap face-up in
			# the Spell & Trap zone answered can_activate=false (R-UA), so the whole card was unplayable.
			# NAMED RESIDUAL, so nobody tightens this back into a dead card: with a Mayakashi in hand the player may
			# discard a DIFFERENT card, and the activation then resolves with no target and does nothing. In the real
			# game that activation is illegal, and this engine has no cancel-after-cost path for a Trap - the cost is
			# already paid and the card is already in the GY. The alternative, restricting the discard to a Mayakashi
			# when the GY holds none, would invent a cost the card does not print.
			return CustomDuelOps.can_hopt(duel, p, 2605) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel) and (_mayakashi_target(duel, p) >= 0 or _mayakashi_in_hand(duel, p))
		2606: # Metal Reflect Slime
			# Solo desde la zona de Magia/Trampas (una Trampa nunca se activa desde la mano).
			return loc == CustomDuelOps.LOC_FIELD_ST and CustomDuelOps.free_monster_zone(duel, p) >= 0
		2621: # Obliterate!!!
			if loc == CustomDuelOps.LOC_FIELD_ST:
				return true
			return CustomDuelOps.can_hopt(duel, p, 2621) and CustomDuelOps.count_total_monsters_on_field(duel) > 0 and _has_exodia_in_hand_or_deck(duel, p)
		2629: # Return from the Different Dimension
			return CustomDuelOps.get_lp(duel, p) > 1 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_BANISH, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx)) >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0
		2644: # Skill Drain
			return CustomDuelOps.can_pay_lp(duel, p, 1000)
		2650: # Soul Energy MAX!!!
			if loc == CustomDuelOps.LOC_GRAVE:
				return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.can_hopt(duel, p, 2650) and (CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_BP, CustomDuelOps.PHASE_M2]) and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2500) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2500) >= 0)
			return CustomDuelOps.can_hopt(duel, p, 2650) and CustomDuelOps.has_faceup_id(duel, p, 2500) and CustomDuelOps.count_monsters(duel, p, true) >= 3
		2652: # Sun God Unification
			# Its gate was `return true`, so the effect-damage window resolved it from face-down with nobody asked. It is
			# not a damage-response card and it answers no damage question; every other activation path is unchanged.
			return str(ctx.get("event", "free")) != "effect_damage_incoming"
		2658: # The Revived Sky God
			if loc == CustomDuelOps.LOC_GRAVE:
				return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.can_hopt(duel, p, 2658) and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.NATIVE_MONSTER_REBORN) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, CustomDuelOps.NATIVE_MONSTER_REBORN) >= 0)
			# Printed text puts no Slifer-in-GY condition on the activation; resolve special summons Slifer only if it is there and always draws both players to 6.
			if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2502) < 0:
				return CustomDuelOps.can_hopt(duel, p, 2658)
			return CustomDuelOps.can_hopt(duel, p, 2658) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel)
		2707, 2734, 2745, 2750, 2769, 2828, 2860, 2867, 2927, 2979, 3037, 3103:
			# Twelve Continuous Traps whose gate was `return true`, so the effect-damage window resolved them from
			# face-down with nobody asked and a yes activated them. Not one of them answers incoming effect damage:
			# 2707 heals in the Standby Phase, 2734 turns the opponent's LP gain into damage, 2745 is piercing battle
			# damage, 2750 burns in the Standby Phase, 2769/2860 burn when a monster reaches the GY, 2828 destroys on a
			# die roll, 2867 destroys at the end of the opponent's turn, 2927 moves Spell Counters, 2979 restricts
			# Types, 3037 forces Attack Position, 3103 returns a monster that dealt BATTLE damage. Read against the
			# printed text of all twelve in extra_cards.json (2026-12-14); every other activation path is unchanged.
			return str(ctx.get("event", "free")) != "effect_damage_incoming"
		2715: # Disappear
			return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE) > 0
		2718: # Last Turn
			return CustomDuelOps.turn_player(duel) == opp and CustomDuelOps.get_lp(duel, p) <= 1000 and CustomDuelOps.count_monsters(duel, p, false) > 0
		2720: # Nutrient Z
			return (ev == "damage_calc" or ev == "damage_step") and int(ctx.get("recv_p", -1)) == p and int(ctx.get("amount", 0)) >= 2000
		2724: # Ready for Intercepting
			return not CustomDuelOps.choose_zone(duel, p, func(d, _pl, zz, idx): return zz < 5 and CustomDuelOps.is_face_up(d, _pl, zz) and (CustomDuelOps.monster_race(d, idx) == 15 or CustomDuelOps.monster_race(d, idx) == 18)).is_empty()
		2737: # Bark of Dark Ruler
			return (ev == "damage_step" or ev == "damage_calc") and CustomDuelOps.can_pay_lp(duel, p, 100) and _battling_has_race(duel, p, 3, ctx)
		2747: # Drop Off
			return ev == "draw" and int(ctx.get("draw_p", -1)) == opp and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_DP and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		2751: # Bubble Crash
			var mine = CustomDuelOps.total_field_cards(duel, p) + CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
			var theirs = CustomDuelOps.total_field_cards(duel, opp) + CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
			return mine >= 6 or theirs >= 6
		2759: # A Feint Plan
			return true
		FINAL_GEAS: # Final Geas: the condition is two independent halves - a Level 7+ monster left EACH player's field
			# for the Graveyard this turn. One player doing it is not the printed condition.
			return _l7_from_field_this_turn(duel, p) and _l7_from_field_this_turn(duel, opp)
		2766: # Soul Demolition
			return _has_race_on_field(duel, p, 3) and CustomDuelOps.can_pay_lp(duel, p, 500) and not CustomDuelOps.is_necrovalley_active(duel)
		2773: # Burst Breath
			# Printed cost is "Tribute 1 Pyro-Type monster". Race 1 is Dragon on this pack (Red-Eyes 81 reads 1);
			# Pyro is 4 (Wings of Wicked Flame 100 reads 4). Measured 2026-12-09: the gate accepted a Dragon board
			# and refused a Pyro one.
			return _has_race_on_field(duel, p, 4, false)
		2774: # Fiend Comedian
			# Printed text: "Toss a coin and call it. If you call it right, all your opponent's cards in the Graveyard
			# are removed from play immediately. If you call it wrong, send a number of cards equal to the cards in your
			# opponent's Graveyard from your Deck to your Graveyard." Both branches read the opponent's Graveyard when they
			# run and neither needs it to be non-empty, so an empty Graveyard was refusing an activation the card allows.
			return true
		2779: # Spirit's Invitation
			return true
		2780: # The Dragon's Bead
			return ev == "chain_negate" and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and _chain_targets_race(duel, ctx, 1, true)
		2781: # Royal Oppression
			if ev == "chain_negate":
				return CustomDuelOps.can_pay_lp(duel, p, 800)
			return true
		2787: # Blast with Chain
			return CustomDuelOps.count_monsters(duel, p, true) > 0
		2791: # Pyro Clock of Destiny
			return true
		2792, 2859: # Dark Coffin / Statue of the Wicked (usually trigger on set destroy, allow manual check fail unless event)
			return ev == "destroyed_set"
		3690: # Hero Medal: only when this Set card is destroyed and sent to the GY by a card effect.
			# The hook does not record which player's effect destroyed it, so "by an opponent's card
			# effect" is NOT distinguished - named gap, same shape as 2792.
			return ev == "destroyed_set"
		2796: # D. Tribe
			return CustomDuelOps.count_monsters(duel, p, false) > 0
		2797: # Curse of Royal
			return ev == "chain_negate" and bool(ctx.get("destroys_st", false)) and bool(ctx.get("targets_1_st", false))
		2798: # Trap of Board Eraser
			return ev == "effect_damage_incoming" and int(ctx.get("recv_p", -1)) == p
		2799: # Tutan Mask
			return ev == "chain_negate" and _chain_targets_race(duel, ctx, 2, false)
		2802: # Raigeki Break: needs a target OTHER than itself (the resolver already excludes it)
			var own_cards: int = CustomDuelOps.total_field_cards(duel, p)
			if loc == CustomDuelOps.LOC_FIELD_ST:
				own_cards -= 1
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and (CustomDuelOps.total_field_cards(duel, opp) > 0 or own_cards > 0)
		2824: # Rite of Spirit
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_archetype_in_gy(duel, p, CustomDuelOps.GRAVEKEEPER_IDS) >= 0
		2827: # Reckless Greed
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) >= 2
		2829: # Needle Ceiling
			return CustomDuelOps.count_total_monsters_on_field(duel) >= 4
		2837: # Curse of Aging
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and CustomDuelOps.count_monsters(duel, opp, true) > 0
		2852: # Nightmare Wheel
			return CustomDuelOps.count_monsters(duel, opp, false) > 0
		2856: # Pharaoh's Treasure
			return true
		2858: # Trap Dustshoot
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) >= 4
		2869: # Non Aggression Area
			return CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_SP and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0
		2871: # Disturbance Strategy
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		2875: # Barrel Behind the Door
			return ev == "effect_damage_incoming" and int(ctx.get("recv_p", -1)) == p
		2887: # Rope of Life
			return _destroyed_ev(ev, ctx) and int(ctx.get("owner_p", -1)) == p and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 1 and CustomDuelOps.free_monster_zone(duel, p) >= 0
		2916: # Disarmament
			return _has_any_equip_on_field(duel)
		2917: # Hidden Spellbook
			return CustomDuelOps.turn_player(duel) == p and not CustomDuelOps.is_necrovalley_active(duel) and _count_pile_spells(duel, p, CustomDuelOps.LOC_GRAVE) >= 2
		2919: # Formation Union
			return (_fu_equip_union_zone(duel, p) >= 0 and CustomDuelOps.free_st_zone(duel, p) >= 0) or (_fu_equipped_union_slot(duel, p) >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0)
		2920: # Secret Barrel
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) + CustomDuelOps.total_field_cards(duel, opp) > 0
		1029: # Magic Jammer
			# "When a Spell Card is activated: Discard 1 card; negate the activation, and if you do, destroy it." The cost
			# is a CARD, not a Spell (2932 Spell Shield Type-8 is the variant that costs a Spell), and it is paid at
			# activation, so the gate asks only that the hand holds something to pay with. A Counter Trap: its Spell Speed 3
			# comes from the native table because 1029 is a native id, so no CHAIN_RESPONSE_IDS entry is needed here.
			return ev == "chain_negate" and bool(ctx.get("is_spell", false)) \
					and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0
		2932: # Spell Shield Type-8
			return ev == "chain_negate" and bool(ctx.get("is_spell", false)) and (bool(ctx.get("targets_1_monster", false)) or _count_pile_spells(duel, p, CustomDuelOps.LOC_HAND) > 0)
		2944: # Anti-Spell
			return ev == "chain_negate" and bool(ctx.get("is_spell", false)) and CustomDuelOps.total_spell_counters(duel, p) >= 2
		2951: # Adhesion Trap Hole
			return (ev == "summon" or ev == "normal_summon") and int(ctx.get("summon_p", -1)) == opp
		2952: # Physical Double
			return CustomDuelOps.turn_player(duel) == opp and CustomDuelOps.count_monsters(duel, opp, true) > 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0
		2953: # Meteorain
			return true
		2954: # Huge Revolution
			return CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2] and CustomDuelOps.has_faceup_id(duel, p, 2913) and CustomDuelOps.has_faceup_id(duel, p, 2946) and CustomDuelOps.has_faceup_id(duel, p, 2976)
		2957: # Miracle Restoring
			return CustomDuelOps.total_spell_counters(duel, p) >= 2 and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel) and (_find_in_gy(duel, p, [34, 2034, CustomDuelOps.NATIVE_BUSTER_BLADER]) >= 0)
		2971: # Dramatic Rescue
			return ev == "chain_negate" and _chain_targets_archetype(duel, ctx, CustomDuelOps.AMAZONESS_IDS) and _has_monster_in_hand(duel, p)
		2978: # Pineapple Blast
			return ev == "normal_summon" and int(ctx.get("summon_p", -1)) == p and CustomDuelOps.count_monsters(duel, opp, false) > CustomDuelOps.count_monsters(duel, p, false)
		2980: # Thunder of Ruler
			return CustomDuelOps.turn_player(duel) == opp and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_SP
		2982: # Exhausting Spell
			return CustomDuelOps.total_spell_counters(duel, -1) > 0
		2985: # The Spell Absorbing Life
			for pl in 2:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and not CustomDuelOps.is_face_up(duel, pl, zz):
						return true
			return false
		3006: # Dark Scorpion Combination
			return CustomDuelOps.has_faceup_id(duel, p, 2550) and CustomDuelOps.has_faceup_id(duel, p, 2894) and CustomDuelOps.has_faceup_id(duel, p, 3049) and CustomDuelOps.has_faceup_id(duel, p, 3032) and CustomDuelOps.has_faceup_id(duel, p, 3061)
		3007: # Altar for Tribute
			return CustomDuelOps.count_monsters(duel, p, false) > 0
		3012: # Really Eternal Rest
			return _has_any_equip_on_field(duel)
		3014: # Spell Vanishing
			return ev == "chain_negate" and bool(ctx.get("is_spell", false)) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 2
		3015: # Ojama Trio
			var free = 0
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) == 0:
					free += 1
			return free >= 3
		3024: # Interdimensional Matter Transporter
			return CustomDuelOps.count_monsters(duel, p, true) > 0
		3040: # Judgment of Anubis
			return ev == "chain_negate" and bool(ctx.get("is_spell", false)) and bool(ctx.get("destroys_st", false)) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 1
		3041: # Arsenal Robber
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_DECK) > 0
		3042: # Archfiend's Roar
			return CustomDuelOps.can_pay_lp(duel, p, 500) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel) and _find_archetype_in_gy(duel, p, CustomDuelOps.ARCHFIEND_IDS) >= 0
		3044: # Frozen Soul
			return CustomDuelOps.get_lp(duel, opp) - CustomDuelOps.get_lp(duel, p) >= 2000
		3067: # Ray of Hope
			return not CustomDuelOps.is_necrovalley_active(duel) and _count_gy_attr(duel, p, 1) >= 2
		3068: # Dice Re-Roll
			return true
		3073: # Blast Held by a Tribute
			return ev == "attack_declare" and int(ctx.get("atk_p", -1)) == opp and bool(ctx.get("tribute_summoned", false))
		3077: # Battle-Scarred
			return _has_archetype_on_field(duel, p, CustomDuelOps.ARCHFIEND_IDS)
		3102: # Trap Jammer
			return ev == "chain_negate" and bool(ctx.get("is_trap", false)) and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP
		3105: # Spatial Collapse
			return CustomDuelOps.total_field_cards(duel, 0) <= 5 and CustomDuelOps.total_field_cards(duel, 1) <= 5
		3106: # Destruction Ring
			return CustomDuelOps.count_monsters(duel, p, true) > 0
		3107: # Blasting the Ruins
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) >= 30
	return false


static func _hero_fusion_gy_level(duel, p: int, cid: int) -> int:
	if not cid in CustomDuelOps.ELEMENTAL_HERO_IDS:
		return 0
	var gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid)
	if gi < 0:
		return 0
	var gidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
	if not CustomDuelOps.is_extra_deck_monster(duel, gidx):
		return 0
	return CustomDuelOps.monster_level(duel, gidx)


static func _destroyed_ev(ev: String, ctx: Dictionary) -> bool:
	return ev == "destroyed_battle_gy" or bool(ctx.get("battle_destroyed_now", false))


static func _hero_faceup_count(duel, p: int) -> int:
	var n: int = 0
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.zone_id(duel, p, z) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			n += 1
	return n


static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	match cid:
		4014: # Joker's Wild
			# "During the Main or Battle Phase: Send 1 Spell from your Deck to the GY that specifically lists all of
			# 'Queen's Knight', 'King's Knight', and 'Jack's Knight'; this effect becomes that Spell's effect when
			# that card is activated. ..." The candidate set is read from the pool's printed text: 4013 Face Card
			# Fusion and 4018 Joker's Straight are the only Spells in this pool that name all three.
			# The copied effect runs through the Spell module's own resolve - the same code path the card runs when
			# it is activated itself - with a player flag that suppresses the COPIED card's once-per-turn marking:
			# the printed text spends Joker's Wild's once-per-turn, not the other card's.
			CustomDuelOps.mark_hopt(duel, p, 4014, 0)
			var jw_c: Array = _jw_deck_candidates(duel, p)
			if jw_c.is_empty():
				return true
			var jw_go := func(slot: int) -> void:
				var jw_id: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, slot))
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, slot, p, CustomDuelOps.LOC_GRAVE)
				CustomDuelOps.shuffle_deck(duel, p)
				CustomDuelOps.set_pflag_net(duel, p, "jw_copy_no_opt", 1)
				CustomEffectsSpells.resolve(duel, p, jw_id, CustomDuelOps.LOC_HAND, z, {})
				CustomDuelOps.set_pflag_net(duel, p, "jw_copy_no_opt", 0)
			if jw_c.size() == 1:
				jw_go.call(int(jw_c[0]))
				return true
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK,
					func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in JW_COPY_IDS, true, jw_go)
			return true
		1017: # Ultimate Offering: activating the card does nothing by itself. It turns face up, stays there (a Continuous
			# Trap, csub 4, so the engine keeps it), and from then on the summon gate offers an extra Normal Summon or
			# Set for 500 LP - CustomDuelOps.ultimate_offering_ready answers from the face-up card, and
			# spend_normal_summon_slot pays. No flag is written here and none has to be cleared when the card leaves.
			return true
		3914: # Wotan's Judgment, BOTH CLAUSES: switch the top card of the Deck with a Spell Card in the hand, then shuffle
			# "to negate the attack and end the Battle Phase". The shuffle is the condition the printed text puts in front of
			# the second half ("then shuffle your Deck TO ..."), so the negation is issued after it, inside the same pick
			# callback, and not before the switch.
			# THE ORDER OF THE TWO PRIMITIVES IS MEASURED, NOT CHOSEN: on 3233 Glow Moss (2026-12-10) end_battle_phase alone
			# returned true, the phase was BP, and the attack still resolved - the phase change does not retract a battle
			# the engine has already committed. negate_attack is what releases the attacker (0x35) and closes the battle
			# (0x37); end_battle_phase is what stops the opponent declaring a second attack in the same Battle Phase.
			var wj_az: int = int(ctx.get("atk_z", -1))
			var wj_ap: int = int(ctx.get("atk_p", -1))
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, 0, p, CustomDuelOps.LOC_HAND)
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.is_spell(d, idx), true, func(wi: int) -> void:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, wi, p, CustomDuelOps.LOC_DECK)
				CustomDuelOps.shuffle_deck(duel, p)
				if wj_ap >= 0 and wj_az >= 0 and wj_az < 5:
					CustomDuelOps.negate_attack(duel, p, wj_ap, wj_az)
				CustomDuelOps.end_battle_phase(duel, p))
			return true
		3513: # Tyrant Wing: the player picks the Dragon, then the Trap equips itself to it (+400 ATK/DEF, 2 attacks on monsters)
			var tw_cands: Array = _tw_dragon_zones(duel)
			if tw_cands.is_empty():
				return true
			var tw_z: int = CustomDuelOps.restore_equip_trap(duel, p, z, 3513)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx) -> bool:
				return zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 1, false, false, func(pick: Dictionary) -> void:
					if z < 5:
						return
					var tp: int = int(pick["p"])
					var tz: int = int(pick["z"])
					CustomDuelOps.link_equip(duel, p, tw_z, tp, tz)
					CustomDuelOps.apply_equip_flags(duel, 3513, tp, tz)
					CustomDuelOps.defer_until_grave(duel, p, 3513, func() -> void:
						var rz: int = CustomDuelOps.restore_equip_trap(duel, p, tw_z, 3513)
						if rz >= 0:
							CustomDuelOps.link_equip(duel, p, rz, tp, tz)
							CustomDuelOps.apply_equip_flags(duel, 3513, tp, tz)),
				CustomDuelOps.lang_text("جناح الطاغية: اختر تنينًا مكشوفًا لتجهيز هذه البطاقة إليه", "Ala del Tirano: elige un Dragon boca arriba para equipar esta carta", "Tyrant Wing: choose the face-up Dragon to equip this card to"))
			return true
		3172: # Hero Counterattack: random card from your hand; if an Elemental HERO, destroy 1 opposing monster and SS it
			CustomDuelOps.state(duel)["last_destroyed_battle"] = false
			var hc_n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
			if hc_n > 0:
				var hc_i: int = (CustomDuelOps.custom_rand(duel) % hc_n) if duel.rng != null else (randi() % hc_n)
				var hc_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hc_i)
				if CustomDuelOps.is_monster(duel, hc_idx) and CustomDuelOps.raw_id(duel, hc_idx) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _x): return pl == opp and zz < 5, true, true, func(hc_t: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, opp, int(hc_t["z"])))
					CustomDuelOps.after_queue(duel, func() -> void:
						if CustomDuelOps.free_monster_zone(duel, p) >= 0 and hc_i < CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) and CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hc_i) == hc_idx:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hc_i, p))
			return true
		3173: # Change of Hero - Reflector Ray: damage = original Level x 300
			CustomDuelOps.state(duel)["last_destroyed_battle"] = false
			var rr_lv: int = _hero_fusion_gy_level(duel, p, int(ctx.get("destroyed_id", 0)))
			if rr_lv > 0:
				CustomDuelOps.damage(duel, opp, rr_lv * 300)
			return true
		3167: # Elemental Recharge
			CustomDuelOps.heal(duel, p, 1000 * _hero_faceup_count(duel, p))
			return true
		3168: # Edge Hammer: Tribute Bladedge, destroy 1 opponent monster, damage = its original ATK
			var eh_b: int = -1
			for eh_z in 5:
				if CustomDuelOps.zone_idx(duel, p, eh_z) != 0 and CustomDuelOps.is_face_up(duel, p, eh_z) and CustomDuelOps.zone_id(duel, p, eh_z) == 3149:
					eh_b = eh_z
					break
			if eh_b >= 0:
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(eh_t: Dictionary) -> void:
					var eh_dmg: int = CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, opp, int(eh_t["z"])))
					CustomDuelOps.tribute_zone(duel, p, eh_b)
					CustomDuelOps.destroy_zone(duel, opp, int(eh_t["z"]))
					CustomDuelOps.damage(duel, opp, eh_dmg))
			return true
		3169: # Clay Charge: destroy the attacker and Clayman, 800 damage
			var cc_az: int = int(ctx.get("atk_z", -1))
			var cc_dz: int = int(ctx.get("def_z", -1))
			if cc_az >= 0 and cc_az < 5 and CustomDuelOps.zone_idx(duel, opp, cc_az) != 0:
				ctx["negate_attack"] = true
				CustomDuelOps.negate_attack(duel, p, opp, cc_az)
				CustomDuelOps.destroy_zone(duel, opp, cc_az)
			if cc_dz >= 0 and cc_dz < 5 and CustomDuelOps.zone_idx(duel, p, cc_dz) != 0 and CustomDuelOps.zone_id(duel, p, cc_dz) == 2558:
				CustomDuelOps.destroy_zone(duel, p, cc_dz)
			CustomDuelOps.damage(duel, opp, 800)
			return true
		3289: # Magistery Alchemist: banish 4 HERO from the GY and/or face-up field, then Special Summon 1 HERO from the GY
			CustomDuelOps.mark_opt(duel, p, 3289)
			var ma_attrs: Array = []
			_magistery_banish_pick(duel, p, 4, ma_attrs, func() -> void:
				_magistery_summon_target(duel, p, ma_attrs))
			return true
		3684: # Hero's Rule 2: negate that activation and destroy the card
			CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			return true
		3283: # Feather Wind
			CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			return true
		3286: # Hero Spirit: the battle damage from that one attack becomes 0
			var hs_az: int = int(ctx.get("atk_z", -1))
			if hs_az >= 0 and hs_az < 5 and CustomDuelOps.zone_idx(duel, opp, hs_az) != 0:
				CustomDuelOps.set_zflag_net(duel, opp, hs_az, "no_battle_dmg_to_controller", true)
			return true
		3288: # Kid Guard: Tribute the Hero Kid, negate the attack, add 1 Elemental HERO from the Deck
			var kg_z: int = _hero_kid_zone(duel, p)
			var kg_az: int = int(ctx.get("atk_z", -1))
			if kg_z >= 0:
				CustomDuelOps.tribute_zone(duel, p, kg_z)
			if kg_az >= 0 and kg_az < 5 and CustomDuelOps.zone_idx(duel, opp, kg_az) != 0:
				ctx["negate_attack"] = true
				CustomDuelOps.negate_attack(duel, p, opp, kg_az)
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, func(di: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di)
					CustomDuelOps.shuffle_deck(duel, p))
			return true
		3291: # Mirror Gate: swap the attacker with the targeted Elemental HERO, back again in the End Phase
			var mg_az: int = int(ctx.get("atk_z", -1))
			var mg_dz: int = int(ctx.get("def_z", -1))
			if mg_az >= 0 and mg_az < 5 and mg_dz >= 0 and mg_dz < 5 \
					and CustomDuelOps.zone_idx(duel, opp, mg_az) != 0 and CustomDuelOps.zone_idx(duel, p, mg_dz) != 0:
				if CustomDuelOps.swap_control(duel, mg_dz, mg_az):
					CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 3291, "return_control", {"from_p": 0, "from_z": mg_dz, "orig_p": 1})
					CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, 1 - p, 3291, "return_control", {"from_p": 1, "from_z": mg_az, "orig_p": 0})
			return true
		3297: # NEXT: Special Summon every distinct Neo-Spacian / Elemental HERO Neos in Defense, effects negated
			CustomDuelOps.mark_opt(duel, p, 3297)
			for nx_cid in _next_cids(duel, p):
				if CustomDuelOps.free_monster_zone(duel, p) < 0:
					break
				var nx_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, int(nx_cid))
				var nx_loc: int = CustomDuelOps.LOC_HAND
				if nx_i < 0:
					nx_i = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, int(nx_cid))
					nx_loc = CustomDuelOps.LOC_GRAVE
				if nx_i < 0:
					continue
				var nx_z: int = CustomDuelOps.special_summon_from_pile(duel, p, nx_loc, nx_i, p, true, true)
				if nx_z >= 0:
					CustomDuelOps.set_zflag_net(duel, p, nx_z, "effects_negated", true)
			return true
		3313: # Terra Firma Gravity: every Level 4 or lower monster the opponent controls must attack Terra Firma
			var tf_z: int = -1
			for zz in 5:
				if CustomDuelOps.zone_id(duel, p, zz) == 3203 and CustomDuelOps.is_face_up(duel, p, zz):
					tf_z = zz
			if tf_z >= 0:
				CustomDuelOps.set_pflag_net(duel, opp, "must_attack_zone_turn", [t, tf_z])
			return true
		3163: # Hero Barrier: negate 1 attack; needs a face-up Elemental HERO to resolve
			var hb_az := int(ctx.get("atk_z", -1))
			var hb_hero: bool = false
			for hb_z in 5:
				if CustomDuelOps.zone_idx(duel, p, hb_z) != 0 and CustomDuelOps.is_face_up(duel, p, hb_z) and CustomDuelOps.zone_id(duel, p, hb_z) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					hb_hero = true
			if hb_hero and hb_az >= 0 and hb_az < 5 and CustomDuelOps.zone_idx(duel, opp, hb_az) != 0:
				ctx["negate_attack"] = true
				CustomDuelOps.negate_attack(duel, p, opp, hb_az)
			return true
		3164: # Hero Signal: Special Summon a Level 4 or lower Elemental HERO from hand or Deck
			CustomDuelOps.state(duel)["last_destroyed_battle"] = false
			var hs_hand_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4 and not CustomDuelOps.is_extra_deck_monster(d, idx)
			var hs_deck_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4
			var hs_hand: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, hs_hand_pred, true)
			var hs_deck: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, hs_deck_pred, true)
			var hs_from_hand := func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, hs_hand_pred, true, func(hi: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p))
			var hs_from_deck := func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, hs_deck_pred, true, func(di: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, di, p)
					CustomDuelOps.shuffle_deck(duel, p))
			if hs_hand >= 0 and hs_deck >= 0:
				var hs_q: String = CustomDuelOps.lang_text("إشارة البطل: نعم = من الدك، لا = من اليد", "Hero Signal: Si = del Deck, No = de la mano", "Hero Signal: Yes = from your Deck, No = from your hand")
				if not CustomDuelOps.ask_optional(duel, p, hs_q, hs_from_deck, hs_from_hand):
					hs_from_hand.call()
			elif hs_hand >= 0:
				hs_from_hand.call()
			elif hs_deck >= 0:
				hs_from_deck.call()
			return true
		3165: # Hero Blast: add an Elemental HERO Normal Monster from the GY, then destroy a monster with ATK <= its ATK
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_normal_monster(d, idx), true, func(hbl_i: int) -> void:
				var hbl_atk: int = CustomDuelOps.base_atk(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, hbl_i))
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, hbl_i)
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.eff_atk(d, pl, zz) <= hbl_atk, true, true, func(pick) -> void: CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))))
			return true
		3131: # Red-Eyes Spirit
			# c44397496: target 1 "Red-Eyes" monster in your GY (the player picks it).
			var rs_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.raw_id(d, idx) != 2627
			if CustomDuelOps.free_monster_zone(duel, p) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, rs_flt, true, func(rs_i: int) -> void:
					if CustomDuelOps.free_monster_zone(duel, p) >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, rs_i, p))
			return true
		969: # Chain Destruction: the summoned monster survives; every same-name card in the summoner's hand and
			# Deck is destroyed. move_pile_card runs the "sent to the GY" hooks for each copy.
			var cd_z: int = int(ctx.get("summon_z", -1))
			var cd_id: int = 0
			if cd_z >= 0 and cd_z < 5:
				cd_id = CustomDuelOps.zone_id(duel, opp, cd_z)
			if cd_id == 0:
				return false
			var cd_n := 0
			for cd_loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
				var cd_i: int = CustomDuelOps.pile_count(duel, opp, cd_loc) - 1
				while cd_i >= 0:
					var cd_idx: int = CustomDuelOps.pile_idx(duel, opp, cd_loc, cd_i)
					if cd_idx != 0 and CustomDuelOps.raw_id(duel, cd_idx) == cd_id:
						CustomDuelOps.move_pile_card(duel, opp, cd_loc, cd_i, opp, CustomDuelOps.LOC_GRAVE)
						cd_n += 1
					cd_i -= 1
			print("  CHAIN DESTRUCTION 969: %d same-name cop%s of %d destroyed from the summoner's hand/Deck" % [cd_n, "y" if cd_n == 1 else "ies", cd_id])
			return true
		4021: # Legacy of Yata-Garasu: "Activate 1 of these effects: Draw 1 card. / Activate only if your opponent
			# controls a face-up Spirit monster. Draw 2 cards." The bullet is chosen by the player; when the second one
			# is not legal the first is the only offer, which is what optional_one_of's single-option path does.
			var yg_spirit: bool = false
			for yg_z in 5:
				if CustomDuelOps.zone_idx(duel, opp, yg_z) != 0 and CustomDuelOps.is_face_up(duel, opp, yg_z) and CustomEffectsMonsters1.is_spirit(CustomDuelOps.zone_id(duel, opp, yg_z)):
					yg_spirit = true
					break
			var yg_one := func() -> void:
				CustomDuelOps.draw(duel, p & 1, 1)
			var yg_two := func() -> void:
				CustomDuelOps.draw(duel, p & 1, 2)
			if yg_spirit:
				CustomDuelOps.optional_one_of(duel, p, [
					CustomDuelOps.lang_text("اسحب بطاقة 1", "Roba 1 carta", "Draw 1 card"),
					CustomDuelOps.lang_text("اسحب بطاقتين (وحش روح للخصم)", "Roba 2 cartas (Espiritu del rival)", "Draw 2 cards (opponent's Spirit monster)")], [yg_one, yg_two], 0)
			else:
				yg_one.call()
			return true
		4023: # Graceful Revival: revive the Level 2 or lower monster in Attack Position and remember the pair, so the
			# two-way destroy link can be enforced on the field pass. The link is stored on BOTH sides: the monster
			# carries the trap's zone, the trap carries the monster's zone. One side alone cannot answer "did the other
			# leave?" once it has left itself.
			var gr_flt := func(d, idx, _s) -> bool: return idx != 0 and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) <= 2
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, gr_flt, true, func(gr_i: int) -> void:
				var gr_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gr_i, p, true, false)
				if gr_z >= 0 and z >= 0 and z < 10:
					CustomDuelOps.set_zflag_net(duel, p, gr_z, "graceful_trap_z", z)
					CustomDuelOps.set_zflag_net(duel, p, z, "graceful_mon_z", gr_z))
			return true
		4026: # Accumulated Fortune: draw 2. The link-4 gate is the activation condition and is measured there; the
			# same-name-in-chain restriction is the NAMED GAP recorded at the gate.
			CustomDuelOps.draw(duel, p & 1, 2)
			return true
		2521: # Bottomless Trap Hole: primero destruye, luego destierra (asi dispara los "cuando es destruido").
			var sz := int(ctx.get("summon_z", -1))
			if sz >= 0 and sz < 5 and CustomDuelOps.zone_idx(duel, opp, sz) != 0 and CustomDuelOps.eff_atk(duel, opp, sz) >= 1500:
				_bottomless(duel, opp, sz)
				return true
			var tgt = CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.eff_atk(d, pl, zz) >= 1500)
			if not tgt.is_empty():
				_bottomless(duel, opp, tgt["z"])
			return true
		2529: # Compulsory Evacuation Device
			CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, func(tgt: Dictionary) -> void:
				CustomDuelOps.bounce_zone(duel, tgt["p"], tgt["z"]))
			return true
		2553: # Draining Shield
			var az := int(ctx.get("atk_z", -1))
			if az >= 0 and az < 5 and CustomDuelOps.zone_idx(duel, opp, az) != 0:
				var gain = CustomDuelOps.eff_atk(duel, opp, az)
				ctx["negate_attack"] = true
				if CustomDuelOps.negate_attack(duel, p, opp, az):
					CustomDuelOps.heal(duel, p, gain)
			return true
		2605: # Mayakashi Metamorphosis
			CustomDuelOps.mark_hopt(duel, p, 2605)
			CustomDuelOps.discard_cost(duel, p, func() -> void:
				var mk_loc: int = CustomDuelOps.LOC_GRAVE
				var mk_i: int = _find_in_gy(duel, p, MAYAKASHI_IDS)
				if mk_i < 0:
					mk_loc = CustomDuelOps.LOC_BANISH
					mk_i = _find_in_pile(duel, p, CustomDuelOps.LOC_BANISH, MAYAKASHI_IDS)
				if mk_i >= 0:
					var mz = CustomDuelOps.special_summon_from_pile(duel, p, mk_loc, mk_i, p)
					if mz >= 0:
						CustomDuelOps.set_zflag_net(duel, p, mz, "untargetable_until_turn", t))
			return true
		2606: # Metal Reflect Slime
			var mz = CustomDuelOps.activate_trap_as_monster(duel, p, z, 0, 3000, 14, 3, 10, true)
			if mz >= 0:
				CustomDuelOps.set_zflag_net(duel, p, mz, "cannot_attack", true)
			return mz >= 0
		2621: # Obliterate!!!
			if loc == CustomDuelOps.LOC_GRAVE or bool(ctx.get("sent_to_gy", false)):
				CustomDuelOps.mark_hopt(duel, p, 2621)
				# The player picks the card (same choose_pile_then the activation path uses), not the first match.
				var ob_gy_flt := func(d, idx, _i) -> bool: return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.EXODIA_IDS
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, ob_gy_flt, true, func(gi: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, gi))
				return true
			if CustomDuelOps.can_hopt(duel, p, 2621):
				CustomDuelOps.mark_hopt(duel, p, 2621)
				# Cost: send 1 "Forbidden One" monster or "Exodia" card from your hand or Deck to the GY. The player
				# picks the card and the pile (it used to take the first match in the hand, else the first in the Deck).
				var ob_flt := func(d, idx, _i) -> bool: return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.EXODIA_IDS
				var ob_after := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, func(tgt: Dictionary) -> void:
						CustomDuelOps.bounce_zone(duel, tgt["p"], tgt["z"]))
				var ob_hand := func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ob_flt, true, func(hi: int) -> void:
						CustomDuelOps.discard_hand_slot(duel, p, hi)
						ob_after.call())
				var ob_deck := func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, ob_flt, true, func(di: int) -> void:
						CustomDuelOps.send_from_deck_to_gy(duel, p, di)
						ob_after.call())
				var ob_has_h: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ob_flt, true) >= 0
				var ob_has_d: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, ob_flt, true) >= 0
				if ob_has_h and ob_has_d:
					CustomDuelOps.optional_one_of(duel, p, [
						CustomDuelOps.lang_text("إرسال البطاقة من اليد إلى المقبرة؟", "¿Enviar la carta de la mano al Cementerio?", "Send the card from your hand to the GY?"),
						CustomDuelOps.lang_text("إرسال البطاقة من الدك إلى المقبرة؟", "¿Enviar la carta del Deck al Cementerio?", "Send the card from your Deck to the GY?")], [ob_hand, ob_deck], 0)
				elif ob_has_h:
					ob_hand.call()
				elif ob_has_d:
					ob_deck.call()
			return true
		2629: # Return from the Different Dimension
			CustomDuelOps.pay_half_lp(duel, p)
			while CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var bi = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_BANISH, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx))
				if bi < 0:
					break
				var mz = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_BANISH, bi, p)
				if mz < 0:
					break
				CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 2629, "banish_zone", {"p": p, "z": mz})
			return true
		2631: # Sakuretsu Armor
			var az := int(ctx.get("atk_z", -1))
			if az >= 0 and az < 5:
				CustomDuelOps.destroy_zone(duel, opp, az)
			return true
		2644: # Skill Drain
			CustomDuelOps.pay_lp(duel, p, 1000)
			return true
		2650: # Soul Energy MAX!!!
			if loc == CustomDuelOps.LOC_GRAVE:
				if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(ctx.get("pile_i", -1))) <= 0:
					return true
				CustomDuelOps.mark_hopt(duel, p, 2650)
				var se_title := CustomDuelOps.lang_text("اختر مكان إضافة أوبليسك", "Elige de dónde añadir a Obelisk", "Choose where to add Obelisk from")
				CustomDuelOps.choose_named_deck_or_gy(duel, p, 2500, se_title, func(src: int, i: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, src, i))
				return true
			CustomDuelOps.mark_hopt(duel, p, 2650)
			# Cost: Tribute 2 other face-up monsters. The player picks them (it used to take the first two zones).
			var se_pred := func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) != 2500
			var se_finish := func(zs: Array) -> void:
				if zs.size() < 2:
					return
				for zp in zs:
					CustomDuelOps.tribute_zone(duel, p, int(zp[1]))
				var destroyed = 0
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.destroy_zone(duel, opp, zz):
						destroyed += 1
				if destroyed > 0:
					CustomDuelOps.damage(duel, opp, 4000)
			CustomDuelOps.pick_zones_then(duel, p, se_pred, 2, false, se_finish,
					CustomDuelOps.lang_text("اختر وحشاً للتضحية به", "Elige un monstruo para sacrificar", "Choose a monster to Tribute"))
			return true
		2652: # Sun God Unification
			var ra_z = CustomDuelOps.find_zone_of_id(duel, p, 2501, true)
			if ra_z >= 0:
				if CustomDuelOps.get_lp(duel, p) > 100 and CustomDuelOps.can_opt(duel, p, 2652, 0):
					CustomDuelOps.mark_opt(duel, p, 2652, 0)
					var paid = CustomDuelOps.get_lp(duel, p) - 100
					CustomDuelOps.pay_lp(duel, p, paid)
					CustomDuelOps.add_stat_mod(duel, p, ra_z, paid, paid, false)
				elif CustomDuelOps.can_opt(duel, p, 2652, 1):
					CustomDuelOps.mark_opt(duel, p, 2652, 1)
					var atk = CustomDuelOps.eff_atk(duel, p, ra_z)
					CustomDuelOps.tribute_zone(duel, p, ra_z)
					CustomDuelOps.heal(duel, p, atk)
			return true
		3940: # Eternal Favorite
			var ef_ok1: bool = _ef_eff1_ok(duel, p)
			var ef_ok2: bool = _ef_eff2_ok(duel, p)
			var ef_do1 := func() -> void:
				CustomDuelOps.mark_opt(duel, p, 3940, 0)
				var ef_src: Array = _ef_yubel_pile(duel, p)
				if ef_src.is_empty():
					return
				CustomDuelOps.special_summon_from_pile(duel, p, int(ef_src[0]), int(ef_src[1]), p)
				# PRINTED AND NOT IMPLEMENTED: "Neither player can activate cards or effects when that monster is
				# Special Summoned." This tree has no activation lock keyed on a summon event (the same class as
				# Wotan's "end the Battle Phase" half), so the clause does nothing and the card record says so.
			var ef_do2 := func() -> void:
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					if _ef_my_yubel_zone(duel, p) < 0 or _ef_fusion_targets(duel, p).is_empty():
						return
					CustomDuelOps.mark_opt(duel, p, 3940, 1)
					CustomDuelOps.send_zone_to_gy(duel, p, z)
					# The player chooses WHICH Fusion Monster: one candidate is taken without a window, two or more open
					# the Extra Deck picker, and the filter is the card's own material test on either field.
					# The two callbacks are bound to locals first: GDScript cannot parse a lambda that sits in the middle
					# of an argument list (Parse Error: Expected closing ")" after call arguments).
					var ef_pred := func(_d, ef_idx, _i) -> bool:
						return not _ef_fusion_materials(duel, p, CustomDuelOps.raw_id(duel, ef_idx)).is_empty()
					var ef_on_pick := func(ef_fi: int) -> void:
						if ef_fi >= 0:
							_ef_do_fusion(duel, p, ef_fi)
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, ef_pred, true, ef_on_pick))
			var ef_texts: Array = []
			var ef_bodies: Array = []
			if ef_ok1:
				ef_texts.append(CustomDuelOps.lang_text("استدعِ وحش يوبيل من المقبرة أو المستبعد؟", "Invocar un Yubel del Cementerio o desterrado?", "Special Summon a Yubel from your GY or banished?"))
				ef_bodies.append(ef_do1)
			if ef_ok2:
				ef_texts.append(CustomDuelOps.lang_text("استدعِ بالدمج باستخدام وحوش من أي ملعب؟", "Invocar por Fusion usando monstruos de cualquier campo?", "Fusion Summon using monsters from either field?"))
				ef_bodies.append(ef_do2)
			if ef_texts.is_empty():
				return true
			CustomDuelOps.optional_one_of(duel, p, ef_texts, ef_bodies, 0)
			return true
		2658: # The Revived Sky God
			if loc == CustomDuelOps.LOC_GRAVE:
				if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(ctx.get("pile_i", -1))) <= 0:
					return true
				CustomDuelOps.mark_hopt(duel, p, 2658)
				var r_title := CustomDuelOps.lang_text("اختر مكان أخذ إحياء الوحش", "Elige de dónde tomar Monster Reborn", "Choose where to take Monster Reborn from")
				CustomDuelOps.choose_named_deck_or_gy(duel, p, CustomDuelOps.NATIVE_MONSTER_REBORN, r_title, func(src: int, i: int) -> void:
					if CustomDuelOps.move_pile_card(duel, p, src, i, p, CustomDuelOps.LOC_DECK, false) <= 0:
						return
					for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
						if CustomDuelOps.is_divine_beast(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)):
							CustomDuelOps.draw_replicated(duel, p, 1)
							break)
				return true
			CustomDuelOps.mark_hopt(duel, p, 2658)
			var si = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2502)
			if si >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, si, p)
			for pl in [p, opp]:
				var need = 6 - CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND)
				if need > 0:
					CustomDuelOps.draw_replicated(duel, pl, need)
			return true
		2707: # Life Absorbing Machine (continuous standby heal)
			return true
		2715: # Disappear: the player picks which card leaves the opponent's GY (any card there matches)
			CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, func(_d, _idx, _i): return true, true, func(gi: int) -> void:
				if gi >= 0:
					CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, gi))
			return true
		2718: # Last Turn (c28566710): the player selects the monster that stays, the opponent selects the monster from the Deck
			CustomDuelOps.set_pflag_net(duel, p, "last_turn_active", t)
			CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 2718, "last_turn_judge", {})
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, true, false, func(keep: Dictionary) -> void:
				var keep_z := int(keep.get("z", -1))
				for pl in 2:
					for zz in 11:
						if pl == p and (zz == keep_z or zz == z):
							continue
						if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
							CustomDuelOps.send_zone_to_gy(duel, pl, zz)
					CustomDuelOps.discard_hand_n(duel, pl)
				CustomDuelOps.after_queue(duel, func() -> void:
					CustomDuelOps.pick_pile_then(duel, opp, opp, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx), true, func(opp_mon_i: int) -> void:
						var nz: int = CustomDuelOps.special_summon_from_pile(duel, opp, CustomDuelOps.LOC_DECK, opp_mon_i, opp, true, false)
						if nz >= 0:
							CustomDuelOps.last_turn_battle(duel, opp, nz, p, keep_z))))
			return true
		2720: # Nutrient Z
			CustomDuelOps.heal(duel, p, 4000)
			return true
		2724: # Ready for Intercepting
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) in [15, 18], true, true, func(tgt: Dictionary) -> void:
				CustomDuelOps.change_position(duel, tgt["p"], tgt["z"], 1, 0))
			return true
		2734, 2745, 2769, 2860:
			return true
		2737: # Bark of Dark Ruler
			# "Pay LP in multiples of 100": the player chooses the amount (any multiple of 100 that leaves at least 100 LP).
			# Without a prompt (CPU, headless) the old automatic amount is paid: min(LP - 100, 2000).
			var bark_max: int = int((CustomDuelOps.get_lp(duel, p) - 100) / 100) * 100
			var bark_opp_z := int(ctx.get("opp_z", -1))
			var bark_run := func(amount) -> void:
				var pay_n: int = int(amount)
				if pay_n >= 100 and pay_n <= int((CustomDuelOps.get_lp(duel, p) - 100) / 100) * 100:
					CustomDuelOps.pay_lp(duel, p, pay_n)
					if bark_opp_z >= 0 and bark_opp_z < 5:
						CustomDuelOps.add_stat_mod(duel, opp, bark_opp_z, -pay_n, -pay_n, true)
			if bark_max >= 100:
				var bark_labels: Array = []
				var bark_tokens: Array = []
				var bark_a: int = 100
				while bark_a <= bark_max:
					bark_labels.append(str(bark_a))
					bark_tokens.append(bark_a)
					bark_a += 100
				var bark_title: String = CustomDuelOps.lang_text("اختر نقاط الحياة التي ستدفعها", "Elige los LP que pagar", "Choose the LP to pay")
				if not CustomDuelOps.ask_pick(duel, p, bark_title, bark_labels, bark_tokens, bark_run):
					bark_run.call(mini(bark_max, 2000))
			return true
		2747: # Drop Off
			var hc = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
			if hc > 0:
				CustomDuelOps.discard_hand_slot(duel, opp, hc - 1, 1)
			return true
		2750: # Ominous Fortunetelling
			return true
		FINAL_GEAS: # Final Geas: "Banish as many monsters from the Graveyards as possible, then you can Special Summon
			# the 1 highest-Level Spellcaster-Type monster among those banished monsters to your field (your choice, if
			# tied)." Monsters only - a Spell or Trap in a GY is not banished - and only the monsters THIS resolution
			# banished are candidates, so the list is collected as the loop goes rather than read back from the pile.
			var fg_banished: Array = []
			for gp in 2:
				var gi := 0
				while gi < CustomDuelOps.pile_count(duel, gp, CustomDuelOps.LOC_GRAVE):
					var gidx: int = CustomDuelOps.pile_idx(duel, gp, CustomDuelOps.LOC_GRAVE, gi)
					var gcid: int = CustomDuelOps.raw_id(duel, gidx)
					if gcid != 0 and CustomDuelOps.is_monster(duel, gidx):
						fg_banished.append(gcid)
						CustomDuelOps.banish_from_pile(duel, gp, CustomDuelOps.LOC_GRAVE, gi)
					else:
						gi += 1
			var fg_best := -1
			var fg_pick: Array = []
			for fg_cid in fg_banished:
				var fg_ix: int = duel.cards.index_of(int(fg_cid) & 0xffff)
				if not _fg_is_spellcaster(duel, fg_ix):
					continue
				var fg_lv: int = CustomDuelOps.monster_level(duel, fg_ix)
				if fg_lv > fg_best:
					fg_best = fg_lv
					fg_pick = [int(fg_cid)]
				elif fg_lv == fg_best:
					fg_pick.append(int(fg_cid))
			if fg_pick.is_empty():
				return true
			# THE BANISH PILE IS THE OWNER'S, NOT YOURS: a monster taken from the OPPONENT's Graveyard lands in the
			# OPPONENT's banish pile, and the card says "among those banished monsters" without caring whose they were.
			# Measured 2026-12-15: the highest-Level Spellcaster was in the opponent's GY, and searching only your own
			# banish pile returned -1 while the card sat two piles away (si=-1 with banish_count=2 on your own pile).
			var fg_summon: Callable = func(chosen: int) -> void:
				for src_p in [p, opp]:
					var si: int = CustomDuelOps.find_pile_index_by_id(duel, src_p, CustomDuelOps.LOC_BANISH, chosen)
					if si >= 0:
						CustomDuelOps.special_summon_from_pile(duel, src_p, CustomDuelOps.LOC_BANISH, si, p)
						return
			if fg_pick.size() == 1:
				if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, FINAL_GEAS), func() -> void: fg_summon.call(int(fg_pick[0]))):
					fg_summon.call(int(fg_pick[0]))
				return true
			# "your choice, if tied": two or more Spellcasters share the top Level, so the player picks which one.
			var fg_pred := func(_d, idx2, _s) -> bool:
				return int(CustomDuelOps.raw_id(_d, idx2)) in fg_pick
			if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, FINAL_GEAS), func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_BANISH, fg_pred, true, func(bi: int) -> void:
						if bi >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_BANISH, bi, p))):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_BANISH, fg_pred, true, func(bi2: int) -> void:
					if bi2 >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_BANISH, bi2, p))
			return true
		2751: # Bubble Crash (c61622107): each player selects and sends cards from the field and/or hand until 5 remain
			var bc_step: Array = [null]
			var bc_guard: Array = [0]
			bc_step[0] = func(pl: int) -> void:
				if pl > 1:
					return
				var bc_hand: int = CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND)
				var bc_field := 0
				for bz in 11:
					if CustomDuelOps.zone_idx(duel, pl, bz) != 0 and not (pl == p and bz == z):
						bc_field += 1
				if bc_hand + CustomDuelOps.total_field_cards(duel, pl) - (1 if pl == p else 0) <= 5 or (bc_hand + bc_field) == 0:
					(bc_step[0] as Callable).call(pl + 1)
					return
				var bc_again := func() -> void:
					bc_guard[0] = int(bc_guard[0]) + 1
					if int(bc_guard[0]) > 40:
						return
					CustomDuelOps.after_queue(duel, func() -> void: (bc_step[0] as Callable).call(pl))
				var bc_fpred := func(_d, pl2, zz, _idx) -> bool: return pl2 == pl and not (pl == p and zz == z)
				var bc_do_f := func() -> void:
					CustomDuelOps.choose_zone_then(duel, pl, bc_fpred, false, false, func(pk: Dictionary) -> void:
						CustomDuelOps.send_zone_to_gy(duel, pl, int(pk["z"]))
						bc_again.call())
				var bc_do_h := func() -> void:
					CustomDuelOps.choose_pile_then(duel, pl, CustomDuelOps.LOC_HAND, func(_d, _i, _s): return true, false, func(hi: int) -> void:
						CustomDuelOps.discard_hand_slot(duel, pl, hi, 1)
						bc_again.call())
				if bc_hand > 0 and bc_field > 0:
					var bc_q: String = CustomDuelOps.lang_text("إرسال بطاقة من الميدان؟ (لا = من اليد)", "¿Enviar una carta del campo? (No = de la mano)", "Send a card from the field? (No = from the hand)")
					if not CustomDuelOps.ask_optional(duel, pl, bc_q, bc_do_f, bc_do_h):
						bc_do_h.call()
				elif bc_hand > 0:
					bc_do_h.call()
				else:
					bc_do_f.call()
			(bc_step[0] as Callable).call(0)
			return true
		2759: # A Feint Plan
			CustomDuelOps.set_pflag_net(duel, p, "cannot_attack_facedown_turn", t)
			CustomDuelOps.set_pflag_net(duel, opp, "cannot_attack_facedown_turn", t)
			return true
		2766: # Soul Demolition: the activator picks which monster leaves the opponent's GY; the opponent's own
		# target in this player's GY stays automatic (it is the opponent's choice).
			if CustomDuelOps.can_pay_lp(duel, p, 500) and _has_race_on_field(duel, p, 3):
				CustomDuelOps.pay_lp(duel, p, 500)
				CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true, func(gi: int) -> void:
					if gi >= 0:
						CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, gi))
				var gi2 = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx))
				if gi2 >= 0:
					CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi2)
			return true
		2773: # Burst Breath
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.monster_race(d, idx) == 4, true, false, func(tgt: Dictionary) -> void:
				var cap = CustomDuelOps.eff_atk(duel, p, tgt["z"])
				CustomDuelOps.tribute_zone(duel, p, tgt["z"])
				for pl in 2:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.eff_def(duel, pl, zz) <= cap:
							CustomDuelOps.destroy_zone(duel, pl, zz))
			return true
		2774: # Fiend Comedian
			# The card's text is "Toss a coin and call it", so the player calls the face FIRST (coin_toss_call_then)
			# and the branch is right/wrong, not heads/tails: calling tails and getting tails banishes. Second Coin Toss
			# (2726) can only offer its re-roll if the consequence waits for the answer, so both branches run inside the
			# toss callback with whichever coin counts, and the call stands across a re-roll. The mill branch reads the
			# opponent's GY count where it runs, not before the toss, so a re-roll cannot mill by the number it replaced.
			var fc_branch := func(coin: int) -> void:
				if CustomDuelOps.coin_call_right(duel):
					while CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE) > 0:
						CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, 0)
				else:
					CustomDuelOps.mill(duel, p, CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE), 1)
			CustomDuelOps.coin_toss_call_then(duel, p, fc_branch)
			return true
		2779: # Spirit's Invitation
			return true
		2780: # The Dragon's Bead
			var db_link: int = int(ctx.get("target_link", 0))
			_discard_chosen(duel, p, 1, func() -> void:
				CustomDuelOps.negate_chain_entry(duel, db_link, true))
			return true
		2781: # Royal Oppression
			if str(ctx.get("event", "")) == "chain_negate" and CustomDuelOps.can_pay_lp(duel, p, 800):
				CustomDuelOps.pay_lp(duel, p, 800)
				CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			return true
		2787: # Blast with Chain
			if bool(ctx.get("equipped_destroyed_by_effect", false)):
				_blast_with_chain_pick(duel, p)
				return true
			# The engine sends the activated Trap to the Graveyard on the activation frame, so the equip has to be
			# given a zone that holds the card again before it is linked (see restore_equip_trap).
			var bwc_z: int = CustomDuelOps.restore_equip_trap(duel, p, z, 2787)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false, func(tgt: Dictionary) -> void:
				CustomDuelOps.link_equip(duel, p, bwc_z, tgt["p"], tgt["z"])
				# The engine sends the activated Trap to the Graveyard AFTER the resolution (measured 2026-12-12: the
				# zone still holds 2787 at the append and reads 0 sixty frames later), so the card has to be taken
				# back out once it lands. Deferred on the GY arrival, the same primitive 3690 uses.
				CustomDuelOps.defer_until_grave(duel, p, 2787, func() -> void:
					var rz: int = CustomDuelOps.restore_equip_trap(duel, p, bwc_z, 2787)
					if rz >= 0:
						CustomDuelOps.link_equip(duel, p, rz, int(tgt["p"]), int(tgt["z"]))))
			return true
		2791: # Pyro Clock of Destiny
			CustomDuelOps.advance_turn_counter_net(duel)
			return true
		3690: # Hero Medal: shuffle into the Deck, then draw 1
			# The destroyed hook runs BEFORE the card reaches the GY (duel_port_e.gd:133-136), so searching the GY
			# here found nothing and the shuffle never happened. The resolver is handed the card id, so defer to the
			# GY arrival and finish there - the same pattern 3141, 2870 and 2903 use.
			CustomDuelOps.defer_until_grave(duel, p, 3690, func() -> void:
				var hm_i: int = _find_in_gy(duel, p, [3690])
				if hm_i >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, hm_i, p, CustomDuelOps.LOC_DECK)
					CustomDuelOps.shuffle_deck(duel, p)
				CustomDuelOps.draw(duel, p, 1))
			return true
		2792: # Dark Coffin
			# The opponent of the trap's owner selects and executes 1 of the 2 effects.
			var dc_hand: bool = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
			var dc_mon: bool = CustomDuelOps.count_monsters(duel, opp, false) > 0
			var dc_discard := func() -> void:
				CustomDuelOps.discard_random(duel, opp, 1)
			var dc_destroy := func() -> void:
				CustomDuelOps.choose_zone_then(duel, opp, func(_d, pl, zz, _idx): return pl == opp and zz < 5, false, false, func(dtgt: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(dtgt["z"])))
			if dc_hand and dc_mon:
				var dc_pick := func(tok) -> void:
					if int(tok) == 0:
						dc_discard.call()
					else:
						dc_destroy.call()
				var dc_asked: bool = CustomDuelOps.ask_pick(duel, opp, CustomDuelOps.lang_text("تابوت الظلام: اختر تأثيراً", "Ataud Oscuro: elige un efecto", "Dark Coffin: choose an effect"),
						[CustomDuelOps.lang_text("تخلص من بطاقة عشوائية من يدك", "Descarta 1 carta al azar de tu mano", "Discard 1 random card from your hand"),
						CustomDuelOps.lang_text("دمر وحشاً من وحوشك", "Destruye 1 monstruo tuyo", "Destroy 1 monster you control")], [0, 1], dc_pick)
				if not dc_asked:
					dc_discard.call() # no local choice (CPU/net/replay): the opponent takes the lighter effect
			elif dc_hand:
				dc_discard.call()
			elif dc_mon:
				dc_destroy.call()
			return true
		2796: # D. Tribe
			CustomDuelOps.set_pflag_net(duel, p, "all_monsters_dragon_turn", t)
			return true
		2797, 2799: # Curse of Royal / Tutan Mask
			CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			return true
		2798: # Trap of Board Eraser
			CustomDuelOps.set_pflag_net(duel, p, "negate_next_effect_damage", true)
			if CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0:
				# THE CARD THAT DEALT THE DAMAGE IS NOT A CARD TO DISCARD. A custom Spell resolves from the hand
				# (duel_port_f.gd:236 resolves a hand activation with loc LOC_HAND) and Ookazi deals its damage
				# without leaving it (custom_effects_spells.gd:2235), so at this instant the burn's own card is
				# still in the opponent's hand and discard_cost offered it as the first candidate. Picking it moved
				# the card that was already on its way out, the spell's own GY placement then found nothing to
				# place, and the player discarded nothing at all. exclude_cid exists for exactly this shape and no
				# caller passed it; this is the one that needs it.
				var src_cid: int = int(ctx.get("src_cid", 0))
				var src_p: int = int(ctx.get("src_p", -1))
				var self_card: int = src_cid if (src_p == opp and src_cid > 0) else 0
				CustomDuelOps.discard_cost(duel, opp, func() -> void: pass, 1, false, self_card)
			return true
		2802: # Raigeki Break
			CustomDuelOps.discard_cost(duel, p, func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return not (pl == p and zz == z), true, true, func(tgt: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, tgt["p"], tgt["z"])))
			return true
		2824: # Rite of Spirit
			# PRINTED: target 1 "Gravekeeper's" monster in your GY; Special Summon that target. The target is the player's,
			# so the pick goes through choose_pile_then, which asks, and not through _find_archetype_in_gy, which scored
			# the GY silently and summoned the highest-ATK one. The gate keeps its silent legality scan; a scan answers
			# "is there a legal target", a prompt answers "which one", and only the second one belongs to the player.
			var rs_gy := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.GRAVEKEEPER_IDS
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, rs_gy, true, func(rs_i: int) -> void:
				if rs_i >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, rs_i, p))
			return true
		2827: # Reckless Greed
			CustomDuelOps.draw_replicated(duel, p, 2)
			CustomDuelOps.set_pflag_net(duel, p, "skip_draw_phases", int(CustomDuelOps.pflags(duel, p).get("skip_draw_phases", 0)) + 2)
			return true
		2828, 2832, 2867:
			return true
		2829: # Needle Ceiling
			if CustomDuelOps.count_total_monsters_on_field(duel) >= 4:
				for pl in 2:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and CustomDuelOps.is_face_up(duel, pl, zz):
							CustomDuelOps.destroy_zone(duel, pl, zz)
			return true
		2837: # Curse of Aging
			CustomDuelOps.discard_cost(duel, p, func() -> void:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz):
						CustomDuelOps.add_stat_mod(duel, opp, zz, -500, -500, true))
			return true
		2852: # Nightmare Wheel
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(tgt: Dictionary) -> void:
				CustomDuelOps.set_zflag_net(duel, opp, tgt["z"], "cannot_attack", true)
				CustomDuelOps.set_zflag_net(duel, opp, tgt["z"], "cannot_pos", true)
				CustomDuelOps.link_equip(duel, p, z, opp, tgt["z"]))
			return true
		2856: # Pharaoh's Treasure
			if bool(ctx.get("drawn_treasure", false)):
				var pt_flt := func(d, idx, _i) -> bool: return CustomDuelOps.raw_id(d, idx) != 2856
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, pt_flt, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, pt_flt, true, func(gi: int) -> void:
						if gi >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, gi))
				return true
			if loc == CustomDuelOps.LOC_FIELD_ST:
				CustomDuelOps.spin_zone(duel, p, z, false)
				CustomDuelOps.shuffle_deck(duel, p)
				CustomDuelOps.set_pflag_net(duel, p, "pharaoh_treasure_armed", true)
			return true
		2858: # Trap Dustshoot
			var ds_filter := func(d, idx, _i): return CustomDuelOps.is_monster(d, idx)
			var ds_run := func(mi: int) -> void:
				CustomDuelOps.move_pile_card(duel, opp, CustomDuelOps.LOC_HAND, mi, opp, CustomDuelOps.LOC_DECK)
				CustomDuelOps.shuffle_deck(duel, opp)
			CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_HAND, ds_filter, true, ds_run, CustomDuelOps.lang_text("اختر وحشاً من يد الخصم", "Elige un monstruo de la mano rival", "Choose a monster from the opponent's hand"))
			return true
		2859: # Statue of the Wicked
			CustomDuelOps.spawn_token(duel, p, 0, false, 1000, 1000)
			return true
		2869: # Non Aggression Area
			CustomDuelOps.discard_cost(duel, p, func() -> void:
				CustomDuelOps.set_pflag_net(duel, opp, "cannot_summon_until_turn", t + 1))
			return true
		2871: # Disturbance Strategy
			var hc = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
			while CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.move_pile_card(duel, opp, CustomDuelOps.LOC_HAND, 0, opp, CustomDuelOps.LOC_DECK)
			CustomDuelOps.shuffle_deck(duel, opp)
			CustomDuelOps.draw_replicated(duel, opp, hc)
			return true
		2875: # Barrel Behind the Door
			CustomDuelOps.set_pflag_net(duel, p, "reflect_effect_damage_once", true)
			return true
		2887: # Rope of Life
			CustomDuelOps.state(duel)["last_destroyed_battle"] = false
			CustomDuelOps.discard_hand_n(duel, p)
			var lost_id := int(ctx.get("destroyed_id", 0))
			var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, lost_id)
			if gi < 0:
				gi = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx))
			if gi >= 0:
				var mz = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p)
				if mz >= 0:
					CustomDuelOps.add_stat_mod(duel, p, mz, 800, 0, false)
			return true
			## Destroy all Equip Cards on the field.
			## AN EQUIP CARD ON THE FIELD IS A FACE-UP ONE. A Set Equip Spell in a Spell/Trap zone is a face-down card,
			## not an Equip Card, so it is not destroyed here. The gate already counts only face-up equip cards; the
			## resolution used to be wider than its own gate, which meant a board with one face-up equip and one Set
			## Equip Spell destroyed both. The gate is left alone: tightening it would refuse a board where the print
			## says the card works.
			for pl in 2:
				for zz in range(5, 10):
					var idx = CustomDuelOps.zone_idx(duel, pl, zz)
					# Equip Spells and Union monsters that are equipped (a Union sits in the Spell/Trap zone as an Equip Card).
					if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) \
							and (CustomDuelOps.csub(duel, idx) == 3 or CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.UNION_IDS):
						CustomDuelOps.destroy_zone(duel, pl, zz)
			return true
		2917: # Hidden Spellbook
			var hs_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_spell(d, idx)
			var hs_move := func(i: int) -> void:
				if i >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, i, p, CustomDuelOps.LOC_DECK)
			var hs_second := func() -> void:
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, hs_flt, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, hs_flt, true, func(si: int) -> void:
						hs_move.call(si)
						CustomDuelOps.shuffle_deck(duel, p))
				else:
					CustomDuelOps.shuffle_deck(duel, p)
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, hs_flt, true) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, hs_flt, true, func(fi: int) -> void:
					hs_move.call(fi)
					hs_second.call())
			return true
		2919: # Formation Union (c26931058): choose 1 of 2 effects: equip a Union to an appropriate monster, or unequip a Union and Special Summon it in ATK
			var fu_eq_z := _fu_equip_union_zone(duel, p)
			var fu_ss_z := _fu_equipped_union_slot(duel, p)
			var fu_do_ss := func() -> void:
				var zz: int = _fu_equipped_union_slot(duel, p)
				if zz < 0 or CustomDuelOps.free_monster_zone(duel, p) < 0:
					return
				var uidx: int = CustomDuelOps.zone_idx(duel, p, zz)
				var mz = CustomDuelOps.activate_trap_as_monster(duel, p, zz, CustomDuelOps.base_atk(duel, uidx), CustomDuelOps.base_def(duel, uidx))
				if mz >= 0:
					CustomDuelOps.state(duel)["trap_monsters"].erase("%d:%d" % [p, mz])
			var fu_do_eq := func() -> void:
				var un_z: int = _fu_equip_union_zone(duel, p)
				if un_z < 0:
					return
				var un_cid: int = CustomDuelOps.zone_id(duel, p, un_z)
				var host_ids: Array = CustomEffectsMonsters2.UNION_PAIR_IDS.get(un_cid, [])
				var eq_slot = CustomDuelOps.free_st_zone(duel, p)
				if eq_slot < 0:
					return
				# "equip a Union monster to an appropriate monster": the host is the player's to pick, and the
				# automatic highest-ATK host was the automatic pick this lane is auditing.
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5 and zz != un_z and CustomDuelOps.is_face_up(_d, pl, zz) and (host_ids.is_empty() or CustomDuelOps.zone_id(_d, pl, zz) in host_ids), true, false, func(fu_host: Dictionary) -> void:
					var tmp: int = duel.m.local(4)
					duel.m.set_u32(tmp, CustomDuelOps.zone_entry(duel, p, un_z))
					if CustomDuelOps.is_joey(duel):
						duel.f570790(p, un_z, 0)
						duel.f5686e0(p, eq_slot, tmp, 1)
					else:
						duel.f542c40(p, un_z)
						duel.f5423a0(p, eq_slot - 5, tmp, 1)
					CustomDuelOps.net_rep_send_zone_move(duel, p, un_z, p, eq_slot, un_cid, true, false)
					CustomDuelOps.link_equip(duel, p, eq_slot, int(fu_host["p"]), int(fu_host["z"])))
			var fu_can_ss: bool = fu_ss_z >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0
			var fu_can_eq: bool = fu_eq_z >= 0 and CustomDuelOps.free_st_zone(duel, p) >= 0
			if fu_can_ss and fu_can_eq:
				if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("نعم: ركّب وحش اتحاد. لا: أزل تركيب وحش اتحاد واستدعِه.", "Si: equipar un Union. No: desequipar un Union e Invocarlo.", "Yes: equip a Union monster. No: unequip a Union monster and Special Summon it."), fu_do_eq, fu_do_ss):
					fu_do_eq.call()
			elif fu_can_eq:
				fu_do_eq.call()
			elif fu_can_ss:
				fu_do_ss.call()
			return true
		2920: # Secret Barrel
			var cnt = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) + CustomDuelOps.total_field_cards(duel, opp)
			CustomDuelOps.damage(duel, opp, cnt * 200)
			return true
		2927: # Pitch-Black Power Stone
			CustomDuelOps.add_counter(duel, p, z, "spell", 3)
			return true
		1029: # Magic Jammer
			# THE COST IS PAID FIRST AND THE NEGATION RUNS INSIDE ITS CALLBACK: a card that could not pay must not negate.
			# The pick is the asking path (choose_pile_then over the hand lands in ask_hand_pick), so a one-card hand is
			# still the player's window - the owner's rule of 2026-12-20 - and the CPU/net/headless seats keep the
			# automatic pick, which is the seat policy and not a choice made for a human.
			var mj_link: int = int(ctx.get("target_link", 0))
			# THE FILTER EXCLUDES NOTHING ON PURPOSE: "discard 1 card" is any card, so the only thing to test is that
			# the slot holds one, and matching_pile_indices already skips an empty slot (idx == 0) before it calls this.
			# Its arguments are (duel, idx, i) where idx is the CARD INDEX and i is the PILE POSITION - a filter written
			# against the position would drop the first card in the hand, which is the one-card case the owner photographed.
			var mj_flt := func(_d, _idx, _i) -> bool: return true
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, mj_flt, false, func(hi: int) -> void:
				if CustomDuelOps.discard_hand_slot(duel, p, hi, 1) > 0:
					CustomDuelOps.negate_chain_entry(duel, mj_link, true))
			return true
		2932: # Spell Shield Type-8
			if bool(ctx.get("targets_1_monster", false)):
				CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			else:
				# Cost: the player picks which Spell Card goes to the GY (no auto pick). No Spell in hand: nothing is paid, nothing is negated.
				var ss_link: int = int(ctx.get("target_link", 0))
				var ss_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_spell(d, idx)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ss_flt, false, func(hi: int) -> void:
					if CustomDuelOps.discard_hand_slot(duel, p, hi, 1) > 0:
						CustomDuelOps.negate_chain_entry(duel, ss_link, true))
			return true
		2944: # Anti-Spell
			if CustomDuelOps.remove_spell_counters(duel, p, 2):
				CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			return true
		2951: # Adhesion Trap Hole
			var sz := int(ctx.get("summon_z", -1))
			if sz >= 0 and sz < 5 and CustomDuelOps.zone_idx(duel, opp, sz) != 0:
				var half_atk := int(CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, opp, sz)) / 2)
				CustomDuelOps.set_stat_val(duel, opp, sz, half_atk, -1, false)
			return true
		2952: # Physical Double
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
				var tid = CustomDuelOps.raw_id(duel, tgt["idx"])
				var atk = CustomDuelOps.eff_atk(duel, opp, tgt["z"])
				var defv = CustomDuelOps.eff_def(duel, opp, tgt["z"])
				# THE TOKEN IS A COPY OF THAT MONSTER, SO IT FLIES IN FROM ITS ZONE (2026-12-21). Without a source the
				# by-id route presents only "special" and the copy appears on the field with no travel. The source is
				# a FIELD MONSTER at the zone the pick named - not the zone number packed as a location.
				var mz = CustomDuelOps.special_summon_by_id(duel, p, tid, atk, defv, true, false, -1, false, CustomDuelOps.LOC_FIELD_MONSTER, opp, int(tgt["z"]))
				if mz >= 0:
					CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 2952, "destroy_zone", {"p": p, "z": mz}))
			return true
		2953: # Meteorain
			CustomDuelOps.set_pflag_net(duel, p, "piercing_turn", t)
			return true
		2954: # Huge Revolution
			CustomDuelOps.discard_hand_n(duel, opp)
			for zz in 11:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
					CustomDuelOps.destroy_zone(duel, opp, zz)
			return true
		2955: # Amazoness Archers
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
					# Printed: "Change all monsters your opponent currently controls to face-up Attack Position (Flip effects
					# are not activated)". The exclusion is the print, so the flip must not raise a FLIP event.
					CustomDuelOps.change_position(duel, opp, zz, 0, 1, false)
					CustomDuelOps.add_stat_mod(duel, opp, zz, -500, 0, false)
					CustomDuelOps.set_zflag_net(duel, opp, zz, "must_attack_turn", t)
			return true
		2957: # Miracle Restoring
			# PRINTED: remove 2 Spell Counters from your field, then target 1 "Dark Magician" or "Buster Blader" in your
			# GY. Both can be in the GY at once, so the target is the player's: choose_pile_then asks, and _find_in_gy
			# used to take the higher-ATK one without a word. The counters are paid before the question, as the print's
			# order says.
			if CustomDuelOps.remove_spell_counters(duel, p, 2):
				var mr_gy := func(d, idx, _i) -> bool: return CustomDuelOps.raw_id(d, idx) in [34, 2034, CustomDuelOps.NATIVE_BUSTER_BLADER]
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, mr_gy, true, func(mr_i: int) -> void:
					if mr_i >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, mr_i, p))
			return true
		2971: # Dramatic Rescue
			var tz := int(ctx.get("target_z", -1))
			if tz >= 0 and tz < 5 and CustomDuelOps.zone_idx(duel, p, tz) != 0:
				CustomDuelOps.bounce_zone(duel, p, tz)
				# c80193355: "1 other monster" = another card, not the bounced one (it is the last card of the hand). Another copy is fine.
				var dr_last: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - 1
				var dr_pred := func(d, idx, i): return i != dr_last and CustomDuelOps.is_monster(d, idx)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, dr_pred, true, func(hi: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p))
			return true
		2978: # Pineapple Blast
			var keep_n = CustomDuelOps.count_monsters(duel, p, false)
			# c90669991: the OPPONENT chooses monsters they control equal to the number you control; you destroy all the others.
			var pb_pred := func(_d, pl, zz, _idx) -> bool: return pl == opp and zz < 5
			if CustomDuelOps.count_monsters(duel, opp, false) <= keep_n:
				return true # nothing to destroy: they keep all their monsters, no prompt
			CustomEffectsMonsters1._pick_zones(duel, opp, pb_pred, keep_n, false, func(keep: Array) -> void:
				for pb_z in 5:
					if CustomDuelOps.zone_idx(duel, opp, pb_z) != 0 and not ([opp, pb_z] in keep):
						CustomDuelOps.destroy_zone(duel, opp, pb_z))
			return true
		2979: # Rivalry of Warlords
			_enforce_rivalry(duel)
			return true
		2980: # Thunder of Ruler
			CustomDuelOps.net_set_pflag(duel, opp, CustomDuelOps.PF_SKIP_BP, t)
			return true
		2982: # Exhausting Spell
			var st = CustomDuelOps.state(duel)
			# add_counter also clears the on-card counter and sends the change (op 15) to the peer; a bare dictionary write did neither.
			for ck in st["counters"].keys():
				if str(ck).ends_with(":spell") and int(st["counters"][ck]) > 0:
					var ck_parts: PackedStringArray = str(ck).split(":")
					CustomDuelOps.add_counter(duel, int(ck_parts[0]), int(ck_parts[1]), "spell", -int(st["counters"][ck]))
			return true
		2985: # The Spell Absorbing Life
			## Flip all face-down Defense Position Monster Cards on the field face-up. Flip Effects are not activated at
			## this time. Increase your Life Points by 400 points for each Effect Monster Card on the field.
			## THE COUNT IS THE PRINT'S, NOT THE FLIP'S. The card has two clauses and they are separate: the flip turns
			## the face-down Defense Position monsters up without activating their Flip Effects, and the gain counts
			## every Effect Monster Card on the field once those flips are done. Counting the monsters this card turned
			## over instead is a different card: it heals 400 for a flipped Normal Monster, where the print heals 0,
			## and it heals nothing for Effect Monsters that were already face up, where the print counts them.
			## Measured divergence, both directions: one face-down Normal Monster plus two face-up Effect Monsters is
			## 400 under the flip count and 1200 by the print; one face-down Normal Monster alone is 400 under the flip
			## count and 0 by the print. The previous comment cited a rule the card does not have, which is how the
			## count drifted; the printed text above is the authority.
			for pl in 2:
				for zz in 5:
					var idx = CustomDuelOps.zone_idx(duel, pl, zz)
					if idx != 0 and not CustomDuelOps.is_face_up(duel, pl, zz):
						# flip_effects = false: "Flip Effects are not activated at this time". The card still turns
						# face up and is still revealed; only the flip-effect event is suppressed.
						CustomDuelOps.change_position(duel, pl, zz, 1, 1, false)
			var eff_count = 0
			for pl in 2:
				for zz in 5:
					var eidx = CustomDuelOps.zone_idx(duel, pl, zz)
					if eidx != 0 and CustomDuelOps.is_effect_monster(duel, eidx):
						eff_count += 1
			CustomDuelOps.heal(duel, p, eff_count * 400)
			return true
		3006: # Dark Scorpion Combination
			for sc_id in [2550, 2894, 3049, 3032, 3061]:
				var sz = CustomDuelOps.find_zone_of_id(duel, p, sc_id, true)
				if sz >= 0:
					CustomDuelOps.net_set_zflag(duel, p, sz, CustomDuelOps.ZF_DIRECT_ATK, t)
					CustomDuelOps.net_set_zflag(duel, p, sz, CustomDuelOps.ZF_FIXED_BATTLE_DMG, t, 400)
			return true
		3007: # Altar for Tribute
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(tgt: Dictionary) -> void:
				var batk = CustomDuelOps.base_atk(duel, tgt["idx"])
				CustomDuelOps.send_zone_to_gy(duel, p, tgt["z"])
				CustomDuelOps.heal(duel, p, batk))
			return true
		3012: # Really Eternal Rest
			for pl in 2:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and CustomDuelOps.equip_count_on_monster(duel, pl, zz) > 0:
						CustomDuelOps.destroy_zone(duel, pl, zz)
			return true
		3014: # Spell Vanishing
			# Cost: 2 cards, each moved by its exact hand entry
			# The player chooses the 2 cards to discard (cost), then the Spell is negated and destroyed.
			var negated_id := int(ctx.get("target_card_id", 0))
			var sv_link: int = int(ctx.get("target_link", 0))
			_discard_chosen(duel, p, 2, func() -> void:
				CustomDuelOps.negate_chain_entry(duel, sv_link, true)
				if negated_id > 0:
					for loc_i in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
						var i = CustomDuelOps.pile_count(duel, opp, loc_i) - 1
						while i >= 0:
							if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, loc_i, i)) == negated_id:
								CustomDuelOps.move_pile_card(duel, opp, loc_i, i, opp, CustomDuelOps.LOC_GRAVE)
							i -= 1)
			return true
		3015: # Ojama Trio
			for _k in 3:
				var tz = CustomDuelOps.spawn_token(duel, opp, 4, true, 0, 1000)
				if tz >= 0:
					CustomDuelOps.net_set_zflag(duel, opp, tz, CustomDuelOps.ZF_OJAMA_TOKEN, 1)
					CustomDuelOps.net_set_zflag(duel, opp, tz, CustomDuelOps.ZF_CANNOT_TRIBUTE, 1)
			return true
		3024: # Interdimensional Matter Transporter
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false, func(tgt: Dictionary) -> void:
				var tid = CustomDuelOps.raw_id(duel, tgt["idx"])
				CustomDuelOps.banish_zone(duel, p, tgt["z"])
				CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 3024, "return_banished_id", {"p": p, "card_id": tid}))
			return true
		3037: # Final Attack Orders
			for pl in 2:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and CustomDuelOps.is_face_up(duel, pl, zz):
						CustomDuelOps.change_position(duel, pl, zz, 0, 1)
			return true
		3040: # Judgment of Anubis
			var ja_link: int = int(ctx.get("target_link", 0))
			_discard_chosen(duel, p, 1, func() -> void:
				CustomDuelOps.negate_chain_entry(duel, ja_link, true)
				# "then you can destroy 1 face-up monster your opponent controls": optional, the player picks it.
				var ja_run := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(mtgt: Dictionary) -> void:
						var matk: int = CustomDuelOps.eff_atk(duel, opp, int(mtgt["z"]))
						if CustomDuelOps.destroy_zone(duel, opp, int(mtgt["z"])):
							CustomDuelOps.damage(duel, opp, matk))
				CustomDuelOps.optional_text(duel, p, CustomDuelOps.lang_text("تدمير وحش من وحوش الخصم؟", "¿Destruir un monstruo rival?", "Destroy 1 face-up monster your opponent controls?"), ja_run))
			return true
		3041: # Arsenal Robber
			# c55348096: the opponent selects the Equip Spell in their own Deck.
			CustomDuelOps.choose_pile_then(duel, opp, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 3, true, func(ei: int) -> void:
				CustomDuelOps.send_from_deck_to_gy(duel, opp, ei))
			return true
		3042: # Archfiend's Roar
			# PRINTED: pay 500 Life Points, then target 1 "Archfiend" monster in your GY. The target is the player's, so
			# the pick goes through choose_pile_then and not through _find_archetype_in_gy, which scored the GY silently.
			# The 500 is paid first, as the print's order says; the cannot-tribute flag and the End Phase destroy ride
			# on the monster that was actually chosen.
			if CustomDuelOps.pay_lp(duel, p, 500):
				var ar_gy := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ARCHFIEND_IDS
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, ar_gy, true, func(ar_i: int) -> void:
					if ar_i < 0:
						return
					var mz = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, ar_i, p)
					if mz >= 0:
						CustomDuelOps.net_set_zflag(duel, p, mz, CustomDuelOps.ZF_CANNOT_TRIBUTE, 1)
						CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 3042, "destroy_zone", {"p": p, "z": mz}))
			return true
		3044: # Frozen Soul
			CustomDuelOps.set_pflag_net(duel, opp, "skip_next_bp", true)
			return true
		3067: # Ray of Hope
			var rh_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == 1
			var rh_move := func(i: int) -> void:
				if i >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, i, p, CustomDuelOps.LOC_DECK)
			var rh_second := func() -> void:
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, rh_flt, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, rh_flt, true, func(si: int) -> void:
						rh_move.call(si)
						CustomDuelOps.shuffle_deck(duel, p))
				else:
					CustomDuelOps.shuffle_deck(duel, p)
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, rh_flt, true) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, rh_flt, true, func(fi: int) -> void:
					rh_move.call(fi)
					rh_second.call())
			return true
		3068: # Dice Re-Roll
			CustomDuelOps.set_pflag_net(duel, p, "dice_reroll_turn", t)
			return true
		3073: # Blast Held by a Tribute
			var hit = false
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.is_atk_pos(duel, opp, zz):
					if CustomDuelOps.destroy_zone(duel, opp, zz):
						hit = true
			if hit:
				CustomDuelOps.damage(duel, opp, 1000)
			return true
		3075: # Staunch Defender
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false, func(tgt: Dictionary) -> void:
				CustomDuelOps.set_pflag_net(duel, opp, "must_attack_zone_turn", [t, int(tgt["z"])]))
			return true
		3077: # Battle-Scarred
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and (CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ARCHFIEND_IDS), true, false, func(tgt: Dictionary) -> void:
				CustomDuelOps.link_equip(duel, p, z, p, tgt["z"]))
			return true
		3102: # Trap Jammer
			CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			return true
		3103: # Begone, Knave!
			return true
		3104: # Dark Mirror Force
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and not CustomDuelOps.is_atk_pos(duel, opp, zz):
					CustomDuelOps.banish_zone(duel, opp, zz)
			return true
		3105: # Spatial Collapse
			return true
		3106: # Destruction Ring
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), false, false, func(tgt: Dictionary) -> void:
				if CustomDuelOps.destroy_zone(duel, p, tgt["z"]):
					CustomDuelOps.damage(duel, 0, 1000)
					CustomDuelOps.damage(duel, 1, 1000))
			return true
		3107: # Blasting the Ruins
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) >= 30:
				CustomDuelOps.damage(duel, opp, 3000)
			return true
		3954: # Canopic Protector, clause 1. The Special Summon is the whole measurable effect; the same-name lock and
			# clause 2 are the two NAMED GAPS the can_activate arm records, and neither is written here as an
			# approximation. "Once per Chain" needs no counter in this tree: the card is activated from the field, so it
			# has left for the GY by the time its own link resolves and a second activation in the same chain cannot
			# happen. Re-Setting it (clause 2) is once per turn and is a different clause.
			var cp_row: Vector2i = _horus_row(duel, p)
			if cp_row.x >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, cp_row.x, cp_row.y, p, true, false)
			return true
		3108: # A Hero Emerges
			var hc = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
			if hc > 0:
				var r: int = (CustomDuelOps.custom_rand(duel) % hc) if duel.rng != null else (randi() % hc)
				var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, r)
				# "If the opponent's randomly chosen monster is Tsukuyomi ... that monster is sent to the Graveyard
				# without being Special Summoned." is_monster and a free zone are not summon legality: the card's own
				# text decides that, so the resolve asks the primitive BEFORE it summons and sends the card to the GY
				# when it refuses. A summon the pile route declines for any other reason is treated the same way,
				# which is what the card text says to do.
				var legal: bool = CustomDuelOps.is_monster(duel, idx) \
						and CustomDuelOps.free_monster_zone(duel, p) >= 0 \
						and not CustomDuelOps.ss_intrinsic_refuses(CustomDuelOps.raw_id(duel, idx), CustomDuelOps.LOC_HAND)
				if legal and CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, r, p) >= 0:
					pass
				else:
					CustomDuelOps.discard_hand_slot(duel, p, r, 1)
			return true
	return false


## Spirit's Invitation (2779): each time a Spirit monster of `pl` returns to its owner's hand,
## `pl` returns 1 monster on the opponent's side to the hand (one per face-up copy).
static func on_spirit_returned(duel, pl: int) -> void:
	pl &= 1
	var copies: Array = []
	for zz in range(5, 11):
		if CustomDuelOps.zone_id(duel, pl, zz) == 2779 and CustomDuelOps.is_face_up(duel, pl, zz):
			copies.append(zz)
	_spirit_invite_step(duel, pl, copies, [])


## One face-up copy asks for its own target, then the next copy asks. The card prints "select 1 monster on your
## opponent's side of the field and return it to its owner's hand", so the monster is the player's to pick; the
## first candidate taken automatically was the automatic pick this lane is auditing.
static func _spirit_invite_step(duel, pl: int, copies: Array, chosen: Array) -> void:
	if copies.is_empty():
		return
	var rest: Array = copies.slice(1)
	var ex: Array = chosen.duplicate()
	CustomDuelOps.choose_zone_then(duel, pl, func(_d, p2, z2, _idx): return p2 == 1 - pl and z2 < 5 and not ([p2, z2] in ex), false, false, func(si_tgt: Dictionary) -> void:
		chosen.append([int(si_tgt["p"]), int(si_tgt["z"])])
		CustomDuelOps.bounce_zone(duel, 1 - pl, int(si_tgt["z"]))
		_spirit_invite_step(duel, pl, rest, chosen))


static func on_standby_tick(duel, tp: int) -> void:
	for pl in 2:
		if CustomDuelOps.has_faceup_id(duel, pl, 2707) and pl == tp and not CustomDuelOps.net_remote_owner(duel, pl): # Life Absorbing Machine
			var paid := int(CustomDuelOps.pflags(duel, pl).get("lp_paid_last_turn", 0))
			if paid > 0:
				CustomDuelOps.heal(duel, pl, int(paid / 2))
		if CustomDuelOps.has_faceup_id(duel, pl, 2750) and pl == tp and not CustomDuelOps.net_remote_owner(duel, pl): # Ominous Fortunetelling
			# Owner's machine only: the rival's machine cannot see the real hand and the Type is called on the owner's screen, so running it on both
			# machines gave each a different guess/actual type and only one of them applied the 700 damage. The real hand is requested first
			# (net_sync_hand), the card is picked at random as the card says, and the damage reaches the other machine as an engine command.
			var opp = 1 - pl
			var of_run := func() -> void:
				if CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) <= 0:
					return
				var of_cb := func(decl: int) -> void:
					var hn: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
					if hn <= 0:
						return
					var pick_i: int = (CustomDuelOps.custom_rand(duel) % hn) if duel.rng != null else 0
					var idx = CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_HAND, pick_i)
					var guess: int = decl if decl >= 0 else ((CustomDuelOps.custom_rand(duel) % 3) if duel.rng != null else 0)
					var actual = 1 if CustomDuelOps.is_spell(duel, idx) else (2 if CustomDuelOps.is_trap(duel, idx) else 0)
					if guess == actual:
						CustomDuelOps.damage(duel, opp, 700)
				if not CustomDuelOps.ask_declare(duel, pl, CustomDuelOps.lang_text("قراءة الطالع المشؤومة: خمّن نوع بطاقة من يد الخصم", "Buenaventura Ominosa: nombra el tipo de una carta de la mano rival", "Ominous Fortunetelling: call the type of a card in your opponent's hand"), "type", of_cb):
					of_cb.call(-1)
			CustomDuelOps.net_sync_hand(duel, opp, of_run)
		if CustomDuelOps.has_faceup_id(duel, pl, 2779) and pl == tp and not CustomDuelOps.net_remote_owner(duel, pl): # Spirit's Invitation
			var iz = CustomDuelOps.find_zone_of_id(duel, pl, 2779, true)
			if iz >= 0:
				if CustomDuelOps.can_pay_lp(duel, pl, 500):
					CustomDuelOps.pay_lp(duel, pl, 500)
				else:
					CustomDuelOps.destroy_zone(duel, pl, iz)
		if CustomDuelOps.has_faceup_id(duel, pl, 2828) and pl == tp: # Needle Wall
			var opp = 1 - pl
			var roll = 6
			var guard = 0
			while roll == 6 and guard < 8:
				roll = CustomDuelOps.dice_roll(duel, pl)
				guard += 1
			if roll >= 1 and roll <= 5:
				var tz = 5 - roll
				if CustomDuelOps.zone_idx(duel, opp, tz) != 0:
					CustomDuelOps.destroy_zone(duel, opp, tz)
		if CustomDuelOps.has_faceup_id(duel, pl, 2852) and pl == tp: # Nightmare Wheel
			var wz = CustomDuelOps.find_zone_of_id(duel, pl, 2852, true)
			if wz >= 0:
				var link = CustomDuelOps.get_equip_target(duel, pl, wz)
				if not link.is_empty() and CustomDuelOps.zone_idx(duel, link["target_p"], link["target_z"]) != 0:
					CustomDuelOps.damage(duel, 1 - pl, 500)
				else:
					CustomDuelOps.destroy_zone(duel, pl, wz)
		if CustomDuelOps.has_faceup_id(duel, pl, 2867) and pl == tp: # Bottomless Shifting Sand
			if CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND) <= 4:
				var sz = CustomDuelOps.find_zone_of_id(duel, pl, 2867, true)
				if sz >= 0:
					CustomDuelOps.destroy_zone(duel, pl, sz)
		if CustomDuelOps.has_faceup_id(duel, pl, 2927) and pl == tp: # Pitch-Black Power Stone
			var pz = CustomDuelOps.find_zone_of_id(duel, pl, 2927, true)
			if pz >= 0 and CustomDuelOps.get_counter(duel, pl, pz, "spell") > 0:
				var tgt_run923 := func(tgt) -> void:
					CustomDuelOps.add_counter(duel, pl, pz, "spell", -1)
					CustomDuelOps.add_counter(duel, tgt["p"], tgt["z"], "spell", 1)
					if CustomDuelOps.get_counter(duel, pl, pz, "spell") <= 0:
						CustomDuelOps.destroy_zone(duel, pl, pz)
				CustomDuelOps.choose_zone_then(duel, pl, func(d, t_pl, t_z, _t_idx): return not (t_pl == pl and t_z == pz) and CustomDuelOps.can_hold_spell_counter(d, t_pl, t_z), true, false, tgt_run923)
static func on_end_phase(duel, tp: int) -> void:
	# Joker's Wild (4014), GY clause: "During the End Phase, if this card is in your GY: You can target 1 LIGHT
	# Warrior monster in your GY; shuffle it into the Deck, and if you do, add this card to your hand." The pick is
	# the question (closing the list declines, the printed "you can"), and the shuffle is the condition the return
	# is printed on: the card comes back only after a monster actually left the GY.
	# OWNER GUARD (2026-12-27). on_end_phase is called ONCE PER MACHINE (custom_card_effects.gd:1108-1111), so a
	# clause with no owner guard runs on both machines in a net duel: two shuffles and two adds, the second acting on
	# the first machine's move. The five sibling arms in this same function guard for exactly this reason. NOT the
	# same line as the 3994/Horus guard, which was a DEFECT because it blocked the only machine where the effect is
	# true: this clause is a self-trigger on its own card in its own GY, so the machine that does not own it must not
	# act. Offline net_remote_owner is false unconditionally, so this is a no-op there and the cells beside it prove
	# that by not moving; the NET direction is ARGUED from the call-once-per-machine fact, not observed - no committed
	# rig has ever run a net claim (its own open row).
	# PHASE SCOPE (2026-12-27). The printed clause has no possessive - "During the End Phase, if this card is in
	# your GY" - so it fires in EITHER player's End Phase, and whose GY to read is the CARD OWNER's. It used to read
	# tp & 1, the turn player, so a card in the non-turn player's GY did nothing in the opponent's End Phase. Both
	# players are read here; a clause that prints "YOUR End Phase" must stay owner-only.
	for jw_ep in 2:
		if not CustomDuelOps.net_remote_owner(duel, jw_ep) \
				and CustomDuelOps.find_pile_index_by_id(duel, jw_ep, CustomDuelOps.LOC_GRAVE, 4014) >= 0 \
				and CustomDuelOps.can_hopt(duel, jw_ep, 4014, 1):
			var jw_lw := func(d, idx, _s) -> bool:
				return idx != 0 and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == 1 \
						and CustomDuelOps.monster_race(d, idx) == 15
			if CustomDuelOps.choose_pile_card(duel, jw_ep, CustomDuelOps.LOC_GRAVE, jw_lw, true) >= 0:
				CustomDuelOps.choose_pile_then(duel, jw_ep, CustomDuelOps.LOC_GRAVE, jw_lw, true, func(slot: int) -> void:
					CustomDuelOps.mark_hopt(duel, jw_ep, 4014, 1)
					CustomDuelOps.move_pile_card(duel, jw_ep, CustomDuelOps.LOC_GRAVE, slot, jw_ep, CustomDuelOps.LOC_DECK)
					CustomDuelOps.shuffle_deck(duel, jw_ep)
					var jw_i: int = CustomDuelOps.find_pile_index_by_id(duel, jw_ep, CustomDuelOps.LOC_GRAVE, 4014)
					if jw_i >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, jw_ep, CustomDuelOps.LOC_GRAVE, jw_i), true)
	for pl in 2:
		if CustomDuelOps.has_faceup_id(duel, pl, 2867) and pl != tp: # Bottomless Shifting Sand
			var best = -1
			for side in 2:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, side, zz) != 0 and CustomDuelOps.is_face_up(duel, side, zz):
						best = maxi(best, CustomDuelOps.eff_atk(duel, side, zz))
			if best >= 0:
				for side in 2:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, side, zz) != 0 and CustomDuelOps.is_face_up(duel, side, zz) and CustomDuelOps.eff_atk(duel, side, zz) == best:
							CustomDuelOps.destroy_zone(duel, side, zz)


## Graceful Revival (4023): "When this card leaves the field, destroy that monster. When that monster leaves the
## field, destroy this card." Both directions are read from the field, not from a callback: the trap carries the
## zone of the monster it revived and the monster carries the zone of the trap, so whichever one is missing
## destroys the other. A trap that is no longer face-up in its zone is treated as gone, which covers a bounce, a
## destruction and a Set-again without needing a hook on each.
static func _enforce_graceful_revival(duel) -> void:
	for gp in 2:
		for gz in range(5, 10):
			if CustomDuelOps.zone_idx(duel, gp, gz) != 0 and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, gp, gz)) == 4023 \
					and CustomDuelOps.is_face_up(duel, gp, gz):
				var gm: int = int(CustomDuelOps.zflags(duel, gp, gz).get("graceful_mon_z", -1))
				# NO LINK RECORDED IS NOT A LINK BROKEN (2027-01-01). Only the activation body writes
				# `graceful_mon_z`, so a face-up 4023 without it has revived nothing and the card's text says
				# nothing about it. The first version destroyed it there and the cell never got a board: the rig
				# places the Trap face-up for a few frames during setup and this branch sent it to the Graveyard
				# before the act, which read as "FIELD ENTRY LOST AT SETUP ... board now holds 0" (measured on
				# zz_0107, both under internal_id 4023 and under a renumbered 4028). A Set copy an effect flips
				# face-up without activating it is the same state and must not be destroyed either.
				if gm < 0:
					continue
				if gm > 4 or CustomDuelOps.zone_idx(duel, gp, gm) == 0:
					CustomDuelOps.destroy_zone(duel, gp, gz)
		for gmz in 5:
			var gmi: int = CustomDuelOps.zone_idx(duel, gp, gmz)
			if gmi == 0:
				continue
			var gtz: int = int(CustomDuelOps.zflags(duel, gp, gmz).get("graceful_trap_z", -1))
			if gtz < 0:
				continue
			var gok: bool = gtz >= 5 and gtz <= 9 and CustomDuelOps.zone_idx(duel, gp, gtz) != 0 \
				and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, gp, gtz)) == 4023 and CustomDuelOps.is_face_up(duel, gp, gtz)
			if not gok:
				CustomDuelOps.destroy_zone(duel, gp, gmz)


static func on_continuous_enforce(duel) -> void:
	_enforce_graceful_revival(duel)
	if CustomDuelOps.has_faceup_id(duel, 0, 2979) or CustomDuelOps.has_faceup_id(duel, 1, 2979): # Rivalry of Warlords
		_enforce_rivalry(duel)
	if CustomDuelOps.has_faceup_id(duel, 0, 3037) or CustomDuelOps.has_faceup_id(duel, 1, 3037): # Final Attack Orders
		_enforce_final_attack_orders(duel)
	# Doom Virus Dragon (2551): el Crush Card Virus sigue destruyendo los monstruos del rival con
	# 1500 o mas ATK mientras dura.
	var cv_t: int = CustomDuelOps.turn_number(duel)
	for cp in 2:
		if int(CustomDuelOps.pflags(duel, cp).get("crush_virus_until_turn", -1)) < cv_t:
			continue
		for cz in 5:
			if CustomDuelOps.zone_idx(duel, cp, cz) != 0 and CustomDuelOps.is_face_up(duel, cp, cz) and CustomDuelOps.eff_atk(duel, cp, cz) >= 1500:
				CustomDuelOps.destroy_zone(duel, cp, cz)


## Final Attack Orders (3037): "All face-up monsters on the field are changed to Attack Position."
## THE REQUEST IS A TOGGLE, NOT A WRITE - change_position queues native 0x7f, which XORs the position bit - and this
## arm runs on every enforce pass (about 1,200 a second), so a pass with no state of its own is a request generator.
## Same shape as Level Limit - Area B, and fixed the same way: the guard is keyed on the MONSTER INSTANCE (the engine's
## card index in the zone) with no timer in it.
##   "requested": this card asked for Attack and the toggle has not landed yet - asking again IS the loop.
##   "set":       the monster reads Attack under this card's claim - nothing to do until it changes.
## A monster reading Defence while the claim says "set" was moved by something else (a card, or the CPU's own AI), so
## the claim is dropped and this card applies exactly once more.
## MEASURED 2026-12-13 with the stop arm in tests/duel_harness/llb_stop_arm.json's sibling: shipped tree answers an
## external change once (2 flips, 2 native commands, green); the same arm on the pre-guard tree with the pos_pending
## window set to 0 gives 100 flips and 100 commands in 300 frames and never settles (red).
static func _enforce_final_attack_orders(duel) -> void:
	for pl in 2:
		for zz in 5:
			var idx = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz):
				CustomDuelOps.cont_position_request(duel, pl, zz, 0)


static func on_monster_sent_to_gy(duel, owner_p: int, _cid: int, from_field: bool) -> void:
	owner_p &= 1
	for pl in 2:
		if from_field and CustomDuelOps.has_faceup_id(duel, pl, 2769): # Fatal Abacus
			CustomDuelOps.damage(duel, owner_p, 500)
		if CustomDuelOps.has_faceup_id(duel, pl, 2860) and owner_p == (1 - pl): # Coffin Seller
			CustomDuelOps.damage(duel, owner_p, 300)


static func _enforce_rivalry(duel) -> void:
	for pl in 2:
		var keep_race = -1
		for zz in 5:
			var idx = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz):
				var r = CustomDuelOps.monster_race(duel, idx)
				if keep_race < 0:
					keep_race = r
				elif r != keep_race:
					CustomDuelOps.send_zone_to_gy(duel, pl, zz)


static func _has_archetype_on_field(duel, p: int, ids: Array) -> bool:
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in ids:
			return true
	return false


static func _has_race_on_field(duel, p: int, race: int, face_up_only := true) -> bool:
	for zz in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, zz)
		if idx != 0 and (not face_up_only or CustomDuelOps.is_face_up(duel, p, zz)) and CustomDuelOps.monster_race(duel, idx) == race:
			return true
	return false


static func _has_exodia_in_hand_or_deck(duel, p: int) -> bool:
	return _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, CustomDuelOps.EXODIA_IDS) >= 0 or _find_in_pile(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.EXODIA_IDS) >= 0


## "Red-Eyes" monster in the GY that can be Special Summoned from there (Darkness Dragon must be
## Special Summoned by Tributing Red-Eyes Black Dragon, so it is not a valid target).
## The player chooses `n` cards from their hand to discard (a cost), then runs `then`. If they cannot discard `n`, nothing happens.
static func _discard_chosen(duel, p: int, n: int, then: Callable, picked: Array = []) -> void:
	if picked.size() >= n:
		# All cards are chosen first, then discarded highest slot first so the slots stay valid; `then` runs at once (it may negate a chain link).
		var slots: Array = []
		for pk in picked:
			slots.append(int(pk[0]))
		slots.sort()
		slots.reverse()
		for sl in slots:
			CustomDuelOps.discard_hand_slot(duel, p, int(sl), 1)
		then.call()
		return
	var taken: Array = []
	for pk2 in picked:
		taken.append(int(pk2[1]))
	var flt := func(_d, idx, _s) -> bool: return not (int(idx) in taken)
	if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, flt, false) < 0:
		return
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, flt, false, func(hi: int) -> void:
		var nxt: Array = picked.duplicate()
		nxt.append([hi, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)])
		_discard_chosen(duel, p, n, then, nxt))


static func _red_eyes_spirit_target(duel, p: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.raw_id(d, idx) != 2627)


static func _find_in_pile(duel, p: int, loc: int, ids: Array) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in ids)


static func _find_in_gy(duel, p: int, ids: Array) -> int:
	return _find_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, ids)


## "Mayakashi" archetype: 4009 Hajun, the Winged Mayakashi and 4010 Yasha, the Skeletal Mayakashi, added
## 2026-12-19. Before them this list was empty and 2605 Mayakashi Metamorphosis had no target anywhere in the
## pool, so the Trap could never legally do anything. 2605's discard is a COST, paid before the target is
## chosen, so one Mayakashi in hand is already its own target: discard it, it lands in the GY, target it,
## revive it. That is what zz_2605_mayakashi_metamorphosis.json measures.
## TWO AND NOT ONE, on purpose: Hajun's own effect Special Summons a "Mayakashi" from the Deck, so Hajun is
## inert unless a second one exists - Yasha is what makes Hajun's effect do something rather than nothing.
## Trimming this back to one card leaves 2605 legal and Hajun dead again.
const MAYAKASHI_IDS: Array = [4009, 4010]


static func _mayakashi_target(duel, p: int) -> int:
	return _find_in_gy_or_banish(duel, p, MAYAKASHI_IDS)


## A "Mayakashi" monster in the hand. 2605's discard cost can put it in the GY before the target is chosen, which is
## what makes the activation legal with the only Mayakashi still in hand - see the gate at the 2605 arm above.
static func _mayakashi_in_hand(duel, p: int) -> bool:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in MAYAKASHI_IDS, false) >= 0


static func _find_in_gy_or_banish(duel, p: int, ids: Array) -> int:
	var gi = _find_in_gy(duel, p, ids)
	if gi >= 0:
		return gi
	return _find_in_pile(duel, p, CustomDuelOps.LOC_BANISH, ids)


static func _find_archetype_in_gy(duel, p: int, ids: Array) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in ids and CustomDuelOps.is_monster(d, idx))


static func _battling_has_race(duel, p: int, race: int, ctx: Dictionary) -> bool:
	var my_z := int(ctx.get("my_z", -1))
	if my_z >= 0 and my_z < 5:
		var idx = CustomDuelOps.zone_idx(duel, p, my_z)
		if idx != 0 and CustomDuelOps.monster_race(duel, idx) == race:
			return true
	return _has_race_on_field(duel, p, race)


static func _chain_targets_race(duel, ctx: Dictionary, race: int, is_trap_only := false) -> bool:
	if is_trap_only and not bool(ctx.get("is_trap", false)):
		return false
	var tp := int(ctx.get("target_p", -1))
	var tz := int(ctx.get("target_z", -1))
	if tp >= 0 and tz >= 0 and tz < 5:
		var idx = CustomDuelOps.zone_idx(duel, tp, tz)
		return idx != 0 and CustomDuelOps.is_face_up(duel, tp, tz) and CustomDuelOps.monster_race(duel, idx) == race
	return false


static func _chain_targets_archetype(duel, ctx: Dictionary, ids: Array) -> bool:
	var tp := int(ctx.get("target_p", -1))
	var tz := int(ctx.get("target_z", -1))
	if tp >= 0 and tz >= 0 and tz < 5:
		return CustomDuelOps.zone_id(duel, tp, tz) in ids
	return false


static func _has_any_equip_on_field(duel) -> bool:
	for pl in 2:
		for zz in range(5, 10):
			var idx = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.csub(duel, idx) == 3:
				return true
	return not CustomDuelOps.state(duel)["equip_links"].is_empty()


## Bottomless Trap Hole (2521): destruye el monstruo y despues lo destierra desde el Cementerio.
static func _bottomless(duel, p: int, z: int) -> void:
	var idx = CustomDuelOps.zone_idx(duel, p, z)
	if idx == 0:
		return
	var cid: int = CustomDuelOps.raw_id(duel, idx)
	if not CustomDuelOps.destroy_zone(duel, p, z):
		return
	# The Core engine may not have placed the card in the GY yet: banish_destroyed_from_gy retries it (pending_gy_banish).
	CustomDuelOps.banish_destroyed_from_gy(duel, p, cid)


static func _count_pile_spells(duel, p: int, loc: int) -> int:
	var n = 0
	for i in CustomDuelOps.pile_count(duel, p, loc):
		if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, p, loc, i)):
			n += 1
	return n


static func _has_monster_in_hand(duel, p: int) -> bool:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)):
			return true
	return false


static func _count_gy_attr(duel, p: int, attr: int) -> int:
	var n = 0
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.monster_attr(duel, idx) == attr:
			n += 1
	return n


## Formation Union (2919): face-up Union monster in the monster zone that has an appropriate face-up host, or -1.
static func _fu_equip_union_zone(duel, p: int) -> int:
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.UNION_IDS:
			if CustomEffectsMonsters2._find_union_host(duel, p, zz, CustomDuelOps.zone_id(duel, p, zz)) >= 0:
				return zz
	return -1


## Formation Union (2919): face-up equipped Union monster card in the Spell & Trap zone, or -1.
static func _fu_equipped_union_slot(duel, p: int) -> int:
	for zz in range(5, 10):
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.UNION_IDS:
			return zz
	return -1


static func _find_unequipped_union_zone(duel, p: int) -> int:
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.UNION_IDS:
			return zz
	return -1


static func _has_equipped_union(duel, p: int) -> bool:
	for zz in range(5, 10):
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.UNION_IDS:
			return true
	return false


## Only the exact destroyed copy can trigger. Core reports destruction while the card and equip link are
## still on the board. The engine also removes equips when their host is destroyed: that is not a card effect.
static func blast_with_chain_destroyed(duel, p: int, z: int) -> void:
	if z < 5 or z >= 10 or not CustomDuelOps.is_face_up(duel, p, z):
		return
	var st: Dictionary = CustomDuelOps.state(duel)
	var link: Dictionary = st["equip_links"].get("%d:%d" % [p, z], {})
	if int(link.get("card_id", 0)) != 2787:
		return
	var tp: int = int(link.get("target_p", -1))
	var tz: int = int(link.get("target_z", -1))
	if tp < 0 or tz < 0 or tz >= 5 or CustomDuelOps.zone_idx(duel, tp, tz) == 0:
		return
	if st.get("destroying_monster_zone", []) == [tp, tz]:
		return
	if not CustomDuelOps.is_joey(duel) and (duel.m.u16(DuelMem.zone(tp, tz) + 0x90) & 4) != 0:
		return
	# Resolve when the removal queue is clear, not inside the destroying effect or with Blast still targetable.
	var trigger := func() -> void:
		CustomCardEffects.resolve_chain_link(duel, p, 2787, CustomDuelOps.LOC_GRAVE, -1, {"equipped_destroyed_by_effect": true})
	if CustomDuelOps.is_joey(duel):
		CustomDuelOps.after_queue(duel, trigger)
	else:
		var pending: Array = duel.get_meta("after_queue_core", [])
		pending.append(trigger)
		duel.set_meta("after_queue_core", pending)


static func _blast_with_chain_pick(duel, p: int) -> void:
	var legal := func(d, pl: int, z: int, _idx: int) -> bool:
		if CustomDuelOps.zone_untargetable_for(d, p, pl, z):
			return false
		if pl != p and z < 5:
			var armor: int = CustomDuelOps.metalsilver_target_zone(d, pl)
			var slime: int = CustomDuelOps._god_slime_zone(d, pl)
			return (armor < 0 or z == armor) and (slime < 0 or z == slime) and not CustomEffectsHorus.shielded(d, pl, z)
		return pl == p or not CustomEffectsHorus.shielded(d, pl, z)
	var targets := CustomDuelOps.collect_matching_zones(duel, legal)
	var choose_side := func(side: int) -> void:
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx) -> bool:
			return (side < 0 or pl == side) and legal.call(d, pl, zz, idx), true, side != p, func(pick: Dictionary) -> void:
				var pl: int = int(pick["p"])
				var zz: int = int(pick["z"])
				if CustomDuelOps.zone_idx(duel, pl, zz) != int(pick["idx"]):
					return
				var st: Dictionary = CustomDuelOps.state(duel)
				var prev: bool = bool(st.get("effect_targeted", false))
				st["effect_targeted"] = true
				CustomDuelOps.destroy_zone(duel, pl, zz)
				st["effect_targeted"] = prev,
			CustomDuelOps.lang_text("متفجرات بسلاسل: اختر بطاقة لتدميرها", "Estallido en Cadena: elige una carta para destruir", "Blast with Chain: choose a card to destroy"))
	var rival: bool = targets.any(func(t: Dictionary) -> bool: return int(t["p"]) != p)
	if not rival:
		choose_side.call(p)
	elif targets.size() > 11 and CustomDuelOps.seat_is_human(duel, p):
		# Local workaround for the shared 11-row candidate collection cap. Each side fits in its own list.
		var title: String = CustomDuelOps.lang_text("متفجرات بسلاسل: اختر جانب الملعب", "Estallido en Cadena: elige un lado del Campo", "Blast with Chain: choose a side of the field")
		var labels: Array = [CustomDuelOps.lang_text("ملعب الخصم", "Campo del adversario", "Opponent's field"), CustomDuelOps.lang_text("ملعبك", "Tu Campo", "Your field")]
		if not CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
			return CustomDuelOps.ask_pick(duel, p, title, labels, [1 - p, p], choose_side)):
			choose_side.call(1 - p)
	else:
		choose_side.call(-1)


## 3513 only: each face-up copy contributes exactly while its own equip link is live.
static func tyrant_wing_equip_bonus(duel, p: int, z: int) -> int:
	if z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
		return 0
	var bonus: int = 0
	var links: Dictionary = CustomDuelOps.state(duel)["equip_links"]
	for key in links:
		var link: Dictionary = links[key]
		if int(link.get("card_id", 0)) != 3513 or int(link.get("target_p", -1)) != p or int(link.get("target_z", -1)) != z:
			continue
		var source: PackedStringArray = str(key).split(":")
		var sp: int = int(source[0])
		var sz: int = int(source[1])
		if CustomDuelOps.zone_id(duel, sp, sz) == 3513 and CustomDuelOps.is_face_up(duel, sp, sz):
			bonus += 400
	return bonus


## Face-up Dragon monsters (Type 1) on either field, for Tyrant Wing (3513).
static func _tw_dragon_zones(duel) -> Array:
	var out: Array = []
	for pl in 2:
		for zz in 5:
			var idx: int = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.monster_race(duel, idx) == 1:
				out.append({"p": pl, "z": zz})
	return out
## Hero Spirit (3286): an "Elemental HERO" monster this player controlled was destroyed by battle this turn.
static func _hero_battle_destroyed_turn(duel, p: int) -> bool:
	for cid in CustomDuelOps.ELEMENTAL_HERO_IDS:
		if CustomDuelOps.was_battle_destroyed(duel, p, cid):
			return true
	return false


## Kid Guard (3288): the zone of a face-up "Hero Kid" this player controls, or -1.
## The pool HAS that card: 3614 Hero Kid, English name "Hero Kid" (Arabic "الفتى الشجاع"), a row of
## assets/cards/extra_cards.json. So the cost is payable and the card is legal whenever a face-up Hero Kid is
## controlled and an "Elemental HERO" is in the Deck. The name test resolves CustomDuelOps.name_matches ->
## card_name(cid) -> CardDB.name_of(cid, "eng") -> a lowercase substring match, and CardDB indexes the extra rows
## (card_db.gd EXTRA_CARDS_PATH), so "hero kid" matches 3614's printed English name. The lookup is the card's
## real cost, not a placeholder.
static func _hero_kid_zone(duel, p: int) -> int:
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.is_face_up(duel, p, z) \
				and CustomDuelOps.name_matches(duel, CustomDuelOps.zone_idx(duel, p, z), "hero kid"):
			return z
	return -1


static func _ehero_in_deck(duel, p: int) -> bool:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true) >= 0


## Mirror Gate (3291): the face-up "Elemental HERO" in zone z of p, or -1.
static func _mirror_gate_zone(duel, p: int, z: int) -> int:
	if z < 0 or z >= 5:
		return -1
	if CustomDuelOps.zone_idx(duel, p, z) == 0 or not CustomDuelOps.is_face_up(duel, p, z):
		return -1
	return z if CustomDuelOps.zone_id(duel, p, z) in CustomDuelOps.ELEMENTAL_HERO_IDS else -1


## NEXT (3297): one entry per distinct name among the "Neo-Spacian" monsters and "Elemental HERO Neos" in the hand or GY.
## The "effects negated" half of NEXT writes the zone flag effects_negated, which no effect path reads yet: the summon
## is enforced, the negation is not (this file is the only writer of that flag).
static func _next_cids(duel, p: int) -> Array:
	var out: Array = []
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
		var n: int = CustomDuelOps.pile_count(duel, p, loc)
		for i in n:
			var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
			if idx < 0 or not CustomDuelOps.is_monster(duel, idx):
				continue
			var cid: int = CustomDuelOps.raw_id(duel, idx)
			if cid in out:
				continue
			if cid != 2561 and not CustomDuelOps.name_matches(duel, idx, "neo-spacian"):
				continue
			out.append(cid)
	return out


## Magistery Alchemist (3289). Attribute numbers are the engine's own (prop bits 29-31), in this order:
## 1 LIGHT, 2 DARK, 3 WATER, 4 FIRE, 5 EARTH, 6 WIND, 7 DIVINE. The build lane established that order pool-wide:
## every monster in the pack and in the custom pool whose attribute string is present maps to exactly one prop>>29
## value with no exceptions - 494 monsters, WATER = 3 on 37 cards, FIRE = 4 on 40. The engine's own code agrees:
## "WATER = 3 in prop >> 29" in custom_duel_ops.gd (A Legendary Ocean) and in extra_card_effects.gd.
## An earlier version of this comment stated 3 = FIRE and 4 = WATER from a five-card spot check of ids 2555..2570.
## The spot check was measured, but the ids in it were swapped: 2556 is Bubbleman (WATER, reads 3) and 2557 is
## Burstinatrix (FIRE, reads 4), per extra_cards.json internal_id. Neos 1 = LIGHT, Clayman 5 = EARTH and Avian
## 6 = WIND read the same under either pairing, which is why the check agreed with itself and still proved the wrong
## order. The values below never depended on it: the card names EARTH, WATER, FIRE and WIND, which is 5, 3, 4, 6.
const MAGISTERY_ATTRS: Array[int] = [3, 4, 5, 6]


## 3289 is legal when 4 HERO monsters can be banished from the GY and/or the face-up field AND at least one HERO is
## left in the GY to Special Summon: five HERO monsters in total, at least one of them in the GY.
static func _magistery_ok(duel, p: int) -> bool:
	var gy_h: int = 0
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx >= 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.name_matches(duel, idx, "hero"):
			gy_h += 1
	var f_h: int = 0
	for z in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, z)
		if fidx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.name_matches(duel, fidx, "hero"):
			f_h += 1
	return gy_h >= 1 and gy_h + f_h >= 5


## Every HERO monster the cost may banish: GY cards and face-up monsters. Each entry is {loc, i, z, cid}.
static func _magistery_candidates(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx < 0 or not CustomDuelOps.is_monster(duel, idx) or not CustomDuelOps.name_matches(duel, idx, "hero"):
			continue
		out.append({"loc": CustomDuelOps.LOC_GRAVE, "i": i, "z": -1, "cid": CustomDuelOps.raw_id(duel, idx)})
	for z in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, z)
		if fidx == 0 or not CustomDuelOps.is_face_up(duel, p, z):
			continue
		if not CustomDuelOps.name_matches(duel, fidx, "hero"):
			continue
		out.append({"loc": CustomDuelOps.LOC_FIELD_MONSTER, "i": -1, "z": z, "cid": CustomDuelOps.zone_id(duel, p, z)})
	return out


## The four-card cost: one list window per card over a snapshot of the candidates, with the picks collected first and
## applied once at the end (see _magistery_step for why). A single remaining candidate is taken without a window (the
## same automatic choice ask_pick makes everywhere).
static func _magistery_banish_pick(duel, p: int, left: int, attrs: Array, done: Callable) -> void:
	var cands: Array = _magistery_candidates(duel, p)
	if left <= 0 or cands.is_empty():
		done.call()
		return
	_magistery_step(duel, p, cands, [], left, attrs, done)


## One window per card, over a SNAPSHOT of the candidates, collecting the picks first and applying them once at the
## end. The first version banished inside the callback, which shifted the GY under the open window and lost picks
## (measured: four windows answered, two cards banished). Same shape as CustomEffectsHorus._exxod_shuffle_step.
static func _magistery_step(duel, p: int, cands: Array, picked: Array, left: int, attrs: Array, done: Callable) -> void:
	if picked.size() >= left or picked.size() >= cands.size():
		_magistery_apply(duel, p, cands, picked, attrs)
		done.call()
		return
	var labels: Array = []
	var tokens: Array = []
	for k in cands.size():
		if k in picked:
			continue
		var cd: Dictionary = cands[k]
		var where: String = "GY: " if int(cd.loc) == CustomDuelOps.LOC_GRAVE else "Field: "
		labels.append(where + CustomDuelOps.display_name(duel, int(cd.cid)))
		tokens.append(k)
	var step := func(tok: Variant) -> void:
		picked.append(int(tok))
		_magistery_step(duel, p, cands, picked, left, attrs, done)
	var title: String = CustomDuelOps.lang_text("ساحر الماجستري: اختر بطلاً لثقبه", "Alquimista Magistery: elige un HERO para desterrar", "Magistery Alchemist: choose a HERO to banish")
	if not CustomDuelOps.ask_pick(duel, p, title, labels, tokens, step, 0, false):
		step.call(tokens[0])


static func _magistery_apply(duel, p: int, cands: Array, picked: Array, attrs: Array) -> void:
	for k in picked:
		var cd: Dictionary = cands[int(k)]
		if int(cd.loc) == CustomDuelOps.LOC_GRAVE:
			var gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, int(cd.cid))
			if gi >= 0:
				attrs.append(CustomDuelOps.monster_attr(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)))
				CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		else:
			var fidx: int = CustomDuelOps.zone_idx(duel, p, int(cd.z))
			if fidx >= 0:
				attrs.append(CustomDuelOps.monster_attr(duel, fidx))
				CustomDuelOps.banish_zone(duel, p, int(cd.z))


static func _magistery_four_attrs(attrs: Array) -> bool:
	for a in MAGISTERY_ATTRS:
		if not attrs.has(a):
			return false
	return true


## Target 1 HERO in the GY and Special Summon it ignoring its Summoning conditions. If the four banished monsters
## covered EARTH, WATER, FIRE and WIND its original ATK is doubled. The "negate the effects of every face-up card your
## opponent controls" half has no hook in this engine: nothing reads a per-card effect-negation flag, so that clause is
## NOT applied (see the note on _next_cids for the same gap).
static func _magistery_summon_target(duel, p: int, attrs: Array) -> void:
	var cands: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx < 0 or not CustomDuelOps.is_monster(duel, idx) or not CustomDuelOps.name_matches(duel, idx, "hero"):
			continue
		cands.append({"loc": CustomDuelOps.LOC_GRAVE, "i": i, "z": -1, "cid": CustomDuelOps.raw_id(duel, idx)})
	if cands.is_empty():
		return
	var labels: Array = []
	var tokens: Array = []
	for c in cands:
		labels.append(CustomDuelOps.display_name(duel, int((c as Dictionary).cid)))
		tokens.append(c)
	var take := func(c: Variant) -> void:
		var pick: Dictionary = c
		var gi: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, int(pick.i))
		if gi < 0:
			return
		var base_atk: int = CustomDuelOps.base_atk(duel, gi)
		var base_def: int = CustomDuelOps.base_def(duel, gi)
		var nz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(pick.i), p, true, false, -1, true)
		if nz < 0:
			return
		if _magistery_four_attrs(attrs):
			CustomDuelOps.set_stat_val(duel, p, nz, base_atk * 2, base_def, true)
	var title: String = CustomDuelOps.lang_text("ساحر الماجستري: اختر بطلاً لاستدعائه", "Alquimista Magistery: elige el HERO a Invocar", "Magistery Alchemist: choose the HERO to Special Summon")
	if not CustomDuelOps.ask_pick(duel, p, title, labels, tokens, take, 0, false):
		take.call(cands[0])


## Eternal Favorite (3940). The card prints two once-per-turn effects, each usable once per turn, and a lock on
## activation when the summoned monster arrives; the lock has no facility in this tree (see the note in resolve).
##
## THE TWO CLAUSES DO NOT USE THE SAME "Yubel" SET, and the printed text is what separates them (verified against the
## card database text, password 87532344, and the OCG ruling page Card_Rulings:Eternal_Favorite):
##   bullet 1: "Special Summon 1 of your "Yubel" MONSTERS" - a quoted name followed by "monster(s)" is a
##             NAME-CONTAINS reference, so any monster with "Yubel" in its name qualifies;
##   bullet 2: "If you control "Yubel"" - the bare quoted name, no "monster" after it, so it is the card named
##             exactly "Yubel" (3230) and nothing else.
## The tree's SPEC_YUBEL slot list is the narrow [3230, 3231, 3234] (extra_card_effects.gd:229), which is neither
## of the above: reported to the fusion lane, not edited there.
const EF_YUBEL_EXACT_ID := 3230
## A monster whose own text is "Must be Special Summoned by ..." cannot arrive by bullet 1 at all, so the name set
## above is narrowed by these: 3231 Terror Incarnate ("Must be Special Summoned by "Yubel""), 3234 The Ultimate
## Nightmare ("... by "Yubel - Terror Incarnate"") and 3935 Phantom of Yubel ("Must be Special Summoned (from your
## Extra Deck) by shuffling ..."). 3230, 3232 Spirit of Yubel and 3233 carry no such restriction.
const EF_NO_SS_IDS: Array[int] = [3231, 3234, 3935]


static func _ef_is_yubel_monster(duel, cid: int) -> bool:
	return CustomDuelOps.card_name(duel, cid).findn("Yubel") >= 0


static func _ef_yubel_pile(duel, p: int) -> Array:
	for loc in [CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		for i in CustomDuelOps.pile_count(duel, p, loc):
			var cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i))
			if cid in EF_NO_SS_IDS or not _ef_is_yubel_monster(duel, cid):
				continue
			return [loc, i]
	return []


static func _ef_eff1_ok(duel, p: int) -> bool:
	return CustomDuelOps.can_opt(duel, p, 3940, 0) and not _ef_yubel_pile(duel, p).is_empty() \
			and CustomDuelOps.free_monster_zone(duel, p) >= 0


## "If you control "Yubel"" is the exact card, so this is the one place the narrow reading is the correct one.
static func _ef_my_yubel_zone(duel, p: int) -> int:
	for z in 5:
		if CustomDuelOps.zone_id(duel, p, z) == EF_YUBEL_EXACT_ID and CustomDuelOps.is_face_up(duel, p, z):
			return z
	return -1


## THE MATERIAL POOL THE PRINTED CLAUSE ADDS: monsters on EITHER field, face up. The recipe table and the
## per-slot matcher are the tree's own (ExtraCardEffects.fusion_materials, and its spec_match slot rule), so this
## card owns only the pool - which is the one thing the shared primitive cannot express: custom_fusion_extra.gd's
## sources()/targets() scan the CONTROLLER's field and piles only, and this clause is "using monsters from either
## field as material". Reported as a shared-API need rather than edited in the fusion lane.
## THE SLOT MATCHER, copied rule-for-rule from custom_fusion_extra.gd:36-43 and NOT preloaded from it: that module
## preloads custom_duel_ops.gd, which reads CustomEffectsTraps, so preloading it here is a cycle and the whole port
## fails to parse ("Could not resolve class CustomEffectsTraps"). The underlying test is ExtraCardEffects.spec_match,
## which is a class_name; -1 from it means "spec is a plain card id" and the id is compared directly.
static func _ef_spec_hit(duel, ix: int, spec: int, first_ix: int) -> bool:
	var sm: int = ExtraCardEffects.spec_match(duel.cards, ix, spec, true, first_ix)
	if sm >= 0:
		return sm == 1
	return CustomDuelOps.raw_id(duel, ix) == spec


static func _ef_fusion_pool(duel, p: int) -> Array:
	var pool: Array = []
	for pl in [p, 1 - p]:
		for z in 5:
			var idx: int = CustomDuelOps.zone_idx(duel, pl, z)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, z):
				pool.append([pl, z, idx])
	return pool


## One card per recipe slot, or [] when the recipe cannot be paid from either field - or when no material in the
## assignment is a "Yubel" monster, which the printed clause requires.
static func _ef_fusion_materials(duel, p: int, fid: int) -> Array:
	var rec: Array = ExtraCardEffects.fusion_materials(fid)
	if rec.is_empty():
		return []
	var pool: Array = _ef_fusion_pool(duel, p)
	var used: Array = []
	var out: Array = []
	var first_idx: int = 0
	for spec in rec:
		var hit: Array = []
		for m in pool:
			var key: String = "%d:%d" % [int(m[0]), int(m[1])]
			if key in used:
				continue
			if _ef_spec_hit(duel, int(m[2]), int(spec), first_idx):
				hit = m
				used.append(key)
				break
		if hit.is_empty():
			return []
		if first_idx == 0:
			first_idx = int(hit[2])
		out.append(hit)
	var ef_yubel: bool = false
	for m in out:
		if _ef_is_yubel_monster(duel, CustomDuelOps.raw_id(duel, int(m[2]))):
			ef_yubel = true
	if not ef_yubel:
		return []
	return out


## Every Fusion Monster in this Extra Deck the clause could summon right now, in pile order. Not one hardcoded id:
## 3233 and 2563 Neos Kluger both answer to a Yubel material, and the player picks which to summon.
static func _ef_fusion_targets(duel, p: int) -> Array:
	var out: Array = []
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if not _ef_fusion_materials(duel, p, fid).is_empty():
			out.append(fid)
	return out


## The summon itself, with the tree's own real-Fusion-Summon bookkeeping (custom_fusion_extra.gd:152-158): the
## record is written and mf_keep is held across the summon, so the card is Fusion Summoned and not merely moved.
static func _ef_do_fusion(duel, p: int, fi: int) -> int:
	var fidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi)
	if fidx == 0:
		return -1
	var fid: int = CustomDuelOps.raw_id(duel, fidx)
	var mats: Array = _ef_fusion_materials(duel, p, fid)
	if mats.is_empty():
		return -1
	var mat_idxs: Array = []
	for m in mats:
		mat_idxs.append(int(m[2]))
	for m in mats:
		CustomDuelOps.send_zone_to_gy(duel, int(m[0]), int(m[1]))
	CustomDuelOps.record_fusion_check(duel, p, fid, mat_idxs)
	CustomDuelOps.state(duel)["mf_keep"] = true
	var ef_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi, p)
	CustomDuelOps.state(duel)["mf_keep"] = false
	return ef_z


static func _ef_eff2_ok(duel, p: int) -> bool:
	if not CustomDuelOps.can_opt(duel, p, 3940, 1):
		return false
	if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) <= 0:
		return false
	if _ef_my_yubel_zone(duel, p) < 0:
		return false
	return not _ef_fusion_targets(duel, p).is_empty()
