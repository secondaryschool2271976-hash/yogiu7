class_name CustomDuelOps
extends RefCounted
## Unified, zero-cycle runtime primitives and extended duel state tracker for custom YGOJSON cards
## across both the shared Core engine (Duel / DuelMem) and the native Joey engine (JoeyEngine / JoeyMem).

const PHASE_DP := 0
const PHASE_SP := 1
const PHASE_M1 := 2
const PHASE_BP := 3
const PHASE_M2 := 4
const PHASE_EP := 5

const LOC_FIELD_MONSTER := 0
const LOC_FIELD_ST := 5
const LOC_FIELD_SPELL := 10
const LOC_HAND := 11
const LOC_FUSION := 12
const LOC_DECK := 13
const LOC_GRAVE := 14
const LOC_BANISH := 15

## Known archetype & name-group IDs spanning both native (0..2499) and YGOJSON expansion (2500..3129).
const EXODIA_IDS := [0x10, 0x11, 0x12, 0x13, 0x14, 2530, 2573, 2574, 2575, 2657, 2660, 2674]
const FORBIDDEN_ONE_IDS := [0x10, 0x11, 0x12, 0x13, 0x14]
## What name_matches(..., "hero") reads. It must hold every card whose printed name contains "HERO": the sixteen
## Elemental HEROes of the base pack (2555..2570), the thirty of the custom pool that ELEMENTAL_HERO_IDS already
## listed, and two cards whose names carry "hero" without being monsters (Skyscraper 2 - Hero City 2646, A Hero
## Emerges 3108), which name-based lookups need to keep matching. Until 2026-12-06 the list stopped after 2570, so
## every "HERO" effect silently skipped the custom-pool HEROes: 3289 refused to Summon Bladedge 3149 (measured, cell
## HI1 in traps_hero_ids.json), and Solid Soldier 3273 / Liquid Soldier 3271 could not reach a level-4 HERO from that
## pool. ELEMENTAL_HERO_IDS must stay a subset of this list.
## MAINTENANCE RULE (2026-12-08): a card row whose printed English name contains HERO adds its internal_id here
## IN THE SAME COMMIT that adds the row. The list went stale by 24 ids in two days because nothing forced that, and a
## card missing from it is invisible to every HERO search in the game while looking perfectly alive.
## The 24 added today were found by scanning the whole pool for HERO as a word in the printed name; the derivation
## that would make this list unnecessary is a named follow-up, because the constant is read directly in 40 places.
const HERO_IDS := [2555, 2556, 2557, 2558, 2559, 2560, 2561, 2562, 2563, 2564, 2565, 2566, 2567, 2568, 2569, 2570, 2646, 3108, 3145, 3146, 3147, 3148, 3149, 3150, 3151, 3152, 3153, 3154, 3157, 3158, 3159, 3166, 3174, 3175, 3182, 3183, 3184, 3187, 3188, 3200, 3201, 3202, 3203, 3204, 3205, 3206, 3209, 3210, 3211, 3212, 3213, 3214, 3215, 3216, 3220, 3221, 3222, 3223, 3224, 3225, 3226, 3227, 3228, 3235, 3250, 3251, 3256, 3257, 3260, 3261, 3262, 3263, 3264, 3265, 3266, 3267, 3268, 3269, 3270, 3271, 3272, 3273, 3612, 3622, 3653, 3654, 3660, 3662, 3666, 3685, 3686, 3694, 3625, 3613, 3278, 3171, 3249, 3258, 3280, 3281, 3617, 3618, 3626, 3627, 3628, 3633, 3641, 3643, 3646, 3683, 3687, 3688, 3689, 3691, 3695, 3696, 3704, 3705, 3707, 3709, 3916]
const ELEMENTAL_HERO_IDS := [2555, 2556, 2557, 2558, 2559, 2560, 2561, 2562, 2563, 2564, 2565, 2566, 2567, 2568, 2569, 2570, 3145, 3146, 3147, 3148, 3149, 3150, 3151, 3152, 3153, 3154, 3157, 3158, 3159, 3166, 3174, 3175, 3260, 3261, 3262, 3263, 3264, 3265, 3266, 3267, 3268, 3269, 3270, 3271, 3272, 3273, 3182, 3183, 3184, 3187, 3188, 3200, 3201, 3202, 3203, 3204, 3205, 3206, 3210, 3211, 3212, 3213, 3214, 3215, 3216, 3220, 3221, 3222, 3223, 3224, 3225, 3226, 3227, 3228, 3235, 3250, 3251]
## "Masked HERO" monsters in the pool, read off assets/cards/extra_cards.json (names.eng starts with "Masked
## HERO"): 3249 Dusk Crow, 3256 Furnace, 3625 Dian, 3660 Goka, 3685 Divine Wind, 3686 Vapor. A generic "HERO" clause
## reads this list together with HERO_IDS through is_hero_name below. HERO_IDS is not a pure name list - the
## "elemental hero" lookup reads it too - so a Masked HERO added there would be offered to Elemental HERO searches
## (3256 is already in HERO_IDS and is already offered there: a separate pre-existing leak this lane does not touch).
## name_matches("masked hero") would answer the same through its printed-name fallback (CardDB name, lowercased); the
## ID list is used so the clause does not depend on a DB lookup for a pool row.
const MASKED_HERO_IDS := [3248, 3249, 3256, 3625, 3660, 3685, 3686, 3707]


## True for a monster whose printed name contains "HERO": every HERO_IDS entry plus the Masked HERO rows.
## THE ONE PLACE THAT ANSWERS "IS THIS A HERO". Every clause that says "HERO" - a search, a cost, a spec, a
## continuous count - routes through here, so a new HERO subtype is one list edit and every clause in the game
## picks it up. Eighteen arms each deciding for themselves is what put 3207/3208/3218/3219 in no list at all.
static func is_hero_cid(cid: int) -> bool:
	return cid in HERO_IDS or cid in MASKED_HERO_IDS or cid in HERO_NAME_EXTRA_IDS


static func is_hero_name(duel, idx: int) -> bool:
	if not is_monster(duel, idx):
		return false
	return is_hero_cid(raw_id(duel, idx))


## HERO-named cards that are neither in HERO_IDS nor Masked HEROes: Destiny HERO - Denier (3207), Destiny HERO -
## Doom Overlord (3208), Evil HERO Adusted Gold (3218), Evil HERO Infernal Rider (3219). Their printed names contain
## HERO, so a "HERO" clause must find them - but they must NOT go into HERO_IDS, because the "elemental hero" arm of
## name_matches reads HERO_IDS and would then offer them to Elemental HERO searches (the pre-existing 3256 leak is
## that same mistake, and it stays where it is until its own cell exists).
const HERO_NAME_EXTRA_IDS := [3207, 3208, 3218, 3219]
const GRAVEKEEPER_IDS := [2820, 2822, 2823, 2826, 2848, 2855, 2857, 2890, 2891]
const AMAZONESS_IDS := [2907, 2940, 2945, 2955, 2968, 2972, 2981]
const SACRED_BEAST_IDS := [2513, 2514, 2525, 2577, 2589, 2594, 2595, 2624, 2677]
## Fallen Paradise (2576) names exactly four cards in its own text: Uria 2677, Hamon 2589, Raviel 2624 and
## Armityle the Chaos Phantasm 2513. The list is text-exact: 2514 Armityle the Chaos Phantasm - Phantom of Fury is a
## different card the text does not name, and 2525, 2577, 2594 and 2595 are not named either, so none of them
## inherits the protection or counts for the draw.
const FALLEN_PARADISE_IDS := [2513, 2589, 2624, 2677]
const PHANTASM_IDS := [2513, 2514, 2595, 2624, 2625]
const EGYPTIAN_GOD_IDS := [2500, 2501, 2502]
const WICKED_GOD_IDS := [2661, 2662, 2663]
const BLUE_EYES_IDS := [0, 2000, 379, 2518, 2519, 2620, 766]
## Red-Eyes membership, settled 2026-12-09 against the source that enumerates members by name:
## https://yugipedia.com/wiki/List_of_%22Red-Eyes%22_cards (English and Japanese names for every member).
## REMOVED on that list, not on printed names: 3134 Cards of the Red Stone, 3135 Inferno Fire Blast,
## 3136 Black Dragon's Chick, 3138 The Black Stone of Legend, 3140 Black Metal Dragon. None of the five is a
## member - 3136 was specifically excluded before its rename because its Japanese name carries no
## レッドアイズ (the archetype page, https://yugipedia.com/wiki/Red-Eyes, states the case). 2081 is removed as a
## provably dead id: it is in neither card table, so it could never match.
## TRAP 1: the Red-Eyes archetype page's design table pairs "Black Metal Dragon" 3140 with Metalmorph as a
## retrained card. That table is flavour, not membership, and 3140 is absent from the member list. Reading the
## archetype page for entries instead of the member list re-adds it.
## TRAP 2: the member list is the authority, not the printed name and not a dead-id check alone. A removal needs
## the card's own text, a provably dead id, OR a source that enumerates members by name. Additions are safe when
## the pack prints the archetype word in the card's own name.
## ADDED from the same member list and from printed names: 741 "Red-Eyes Black Metal Dragon" and 3509
## "Red-Eyes Black Dragon Sword" both print the archetype word in their own names and both are on the list.
const RED_EYES_IDS := [81, 741, 2627, 2628, 3131, 3132, 3133, 3139, 3141, 3142, 3176, 3509]
## 1210 is NOT listed and must not be added without a printed name: it has no English and no Arabic
## name in either catalog (translations/arabic-cards.json carries it as null, extra_cards.json has no
## row at all), so the printed-name rule cannot test it and adding it would be a guess.
const DARK_MAGICIAN_IDS := [34, 2034, 759, 2542, 2543, 2544, 2669, 2970]
const TOON_IDS := [726, 727, 728, 766, 954, 2667, 2668, 2669, 2670, 2671, 2672, 2673, 380]
const HARPIE_IDS := [61, 62, 385, 1174, 1249]
## 1921 Kuriboh Token is a member by the printed-name rule and stays: a token's name carries the
## archetype, and a deck or hand search never walks the field, so it cannot be offered where a
## card is expected. Same for 1924 Ojama Token in OJAMA_IDS below.
const KURIBOH_IDS := [2681, 2682, 2683, 2684, 2685, 57, 1901, 1921]
const ARCHFIEND_IDS := [21, 2694, 2696, 2710, 2728, 2757, 2988, 2990, 2992, 3009, 3022, 3023, 3035, 3042, 3048, 3057, 3058]
const CYBER_DRAGON_IDS := [2531, 2532, 2533, 2534, 2535, 2536, 2537, 2623, 2668]

## CYBER_DRAGON_IDS is the ARCHETYPE list: it answers "is this a 'Cyber Dragon' card" for names, searches and fusion
## recipes, and it holds 2668 Toon Cyber Dragon because that card's NAME carries the archetype, the same way TOON_IDS
## holds Toon cards. A NAME check ("this card's name becomes 'Cyber Dragon'") is a different question, and the printed
## sentence answers it with a ZONE. Read from the card text through CardDB over both pools (cards.json md5
## 0181d3b43313038a8ee1c19503f55a68, two identical runs of the probe that reads it), never guessed from the id:
##   2532 Core, 2533 Drei, 2534 Herz, 2535 Nachster, 2536 Vier - "while on the field or in the GY"  -> field and GY
##   2537 Zwei - "while in the GY", plus an ignition that does the field half for the turn           -> GY only
##   2623 Proto-Cyber Dragon - "while on the field"                                                   -> field only
##   2531 Cyber Dragon - IS Cyber Dragon and prints no clause                                          -> everywhere
##   2668 Toon Cyber Dragon - prints NO treated-as sentence at all                                     -> nowhere
## Answering this from CYBER_DRAGON_IDS instead makes Zwei a Cyber Dragon on the field before its ignition, Proto-Cyber
## one in the Deck and in the GY, and the Toon Cyber Dragon one everywhere: measured on drain_3243_treated_as.json.
const NAME_ZONE_FIELD := 1
const NAME_ZONE_GRAVE := 2
const CYBER_DRAGON_NAME_ZONES := {
	2532: 3,  # field | GY
	2533: 3,
	2534: 3,
	2535: 3,
	2536: 3,
	2537: 2,  # GY only; the field half is the ignition
	2623: 1,  # field only
}


## Which zone a card index is in, as one of the NAME_ZONE_* bits: FIELD for a monster zone, an S/T zone or the field
## zone, GRAVE for the GY, and 0 for the hand, the Deck, the banish pile and the fusion deck - a sentence that names a
## zone does not reach a card that is in neither.
static func name_zone_of(duel, idx: int) -> int:
	if idx == 0:
		return 0
	for p in 2:
		for z in 11:
			if zone_idx(duel, p, z) == idx:
				return NAME_ZONE_FIELD
	for p in 2:
		for i in pile_count(duel, p, LOC_GRAVE):
			if pile_idx(duel, p, LOC_GRAVE, i) == idx:
				return NAME_ZONE_GRAVE
	return 0


## Is this card NAMED "Cyber Dragon" where it is right now? The printed sentence and the zone it names decide: 2531
## everywhere, 2532-2536 on the field and in the GY, 2623 on the field only, 2537 in the GY only or on the field for
## the turn its ignition has run (the per-zone flag name_cyber_dragon_turn, written at
## custom_effects_monsters_1.gd:1235), 2668 nowhere. One predicate for every name consumer, so the name an effect
## matches and the name a stat bonus pays cannot disagree.
static func cyber_dragon_name(duel, idx: int) -> bool:
	var cid := raw_id(duel, idx)
	if cid <= 0:
		return false
	if cid == 2531:
		return true
	var here := name_zone_of(duel, idx)
	if here == 0:
		return false
	if int(CYBER_DRAGON_NAME_ZONES.get(cid, 0)) & here:
		return true
	if cid == 2537 and here == NAME_ZONE_FIELD:
		var t := turn_number(duel)
		for p in 2:
			for z in 5:
				if zone_idx(duel, p, z) == idx and int(zflags(duel, p, z).get("name_cyber_dragon_turn", -1)) == t:
					return true
	return false


## The same question for a face-up card at a field zone the caller already holds (the aura, the summon hooks and the
## Level-5 sweep all have p and z): one answer, not a second lookup of the same index.
static func cyber_dragon_name_on_field(duel, p: int, z: int) -> bool:
	p &= 1
	var cid := zone_id(duel, p, z)
	if cid <= 0:
		return false
	if cid == 2531:
		return true
	if int(CYBER_DRAGON_NAME_ZONES.get(cid, 0)) & NAME_ZONE_FIELD:
		return true
	return cid == 2537 and int(zflags(duel, p, z).get("name_cyber_dragon_turn", -1)) == turn_number(duel)


## The same question for a card in a PILE. Only the printed name answers in the hand, the Deck, the banish pile and the
## fusion deck: a sentence that names the field or the GY does not reach a card that is in neither. A Deck search for a
## "Cyber Dragon" therefore offers 2531 and nothing else in the family.
static func cyber_dragon_name_in(duel, idx: int, loc: int) -> bool:
	if loc == LOC_DECK or loc == LOC_HAND or loc == LOC_BANISH or loc == LOC_FUSION:
		return raw_id(duel, idx) == 2531
	return cyber_dragon_name(duel, idx)
const HORUS_IDS := [2590, 2591, 2592, 2593, 3401, 3402, 3403, 3404]

## Cartas custom cuyo efecto responde dentro de una cadena ("Quick Effect", "cuando se activa una Magia..."). El
## validador central (f551a40) saca la velocidad de la tabla original, donde estas cartas no tienen fila y vuelven
## como 1, y "speed == 1" se rechaza siempre: sin esto no pueden encadenarse nunca. Curado por el texto impreso.
## 3970 Ash Blossom, 3971 Ghost Ogre and 3972 Ghost Belle are hand traps: their whole effect is a Quick Effect
## activated from the hand in response to the opponent's activation, so they need speed 2 from this table or the
## validator refuses them against every chain link (see CustomDuelOps.staples(), the lazy accessor).
const CHAIN_RESPONSE_IDS := [2545, 2593, 2635, 2638, 2639, 2643, 2648, 2660, 2741, 2772, 2785, 2965, 2823, 3970, 3971, 3972]

## LAZY STAPLES ACCESSOR (2026-12-15). custom_effects_staples.gd used to carry a class_name and be named from
## fourteen call sites, which made it a STATIC dependency of every module boot compiles - the boot-reach gate
## charged it as a new reachable script (BOOTDUELREACH new=1, custom_card_effects.gd:20) and boot paid to compile a
## file nothing needs until a staple is asked about. A load() inside a function is latent, not boot cost, so every
## site now goes through this accessor and the module compiles on first use. Do NOT put the class_name back and do
## not preload it here: either one reinstates the dependency this accessor exists to remove.
static var _staples_script: GDScript = null
static func staples() -> GDScript:
	if _staples_script == null:
		_staples_script = load("res://duel/core/custom_effects_staples.gd")
	return _staples_script


static func chain_response_speed(duel, idx: int) -> int:
	return 2 if raw_id(duel, idx) in CHAIN_RESPONSE_IDS else 0
## Face-up cards that have an effect negating Trap effects (Double Snare 2704 targets these). Source: Yugipedia "Card Rulings:Double Snare"
## (https://yugipedia.com/wiki/Card_Rulings:Double_Snare) lists Jinzo, Royal Decree, The Dragon's Bead, Tyrant Dragon, Fiend Skull Dragon and
## Sorcerer of Dark Magic as valid targets. Ryu Senshi (2741) can be targeted but negates the Spell, so it is deliberately not listed.
const TRAP_NEGATOR_IDS := [751, 1033, 2780, 2785, 2757, 2648]
const ARMED_DRAGON_IDS := [2508, 2509, 2510, 2511, 2512]
const SILENT_MAGICIAN_IDS := [2635, 2636, 2637, 2638]
const SILENT_SWORDSMAN_IDS := [2639, 2640, 2641, 2642, 2643]
const GANDORA_IDS := [2581, 2582, 2583, 2584, 2585]
const LV_IDS := [2508, 2509, 2510, 2511, 2512, 2591, 2592, 2593, 2636, 2637, 2640, 2641, 2642, 2681, 2682, 2683, 2684, 2685]
const NINJA_IDS := [3098, 468]
const MILLENNIUM_IDS := [2578, 2586, 2601, 2608, 2609, 2610, 2611, 2612, 2613, 2614, 2632, 2633, 2634, 2680, 361]
const SHINING_SARC_IDS := [2543, 2582, 2618, 2638, 2640, 2643]
const GUARDIAN_IDS := [2588, 2835, 2993, 2995, 3026, 3028, 3060, 3062]
const ARSENAL_SUMMONER_EXCLUDED := [40, 6, 551, 235, 1076]
## 1924 Ojama Token is a member by the printed-name rule (see the note above KURIBOH_IDS).
const OJAMA_IDS := [2999, 3015, 3095, 3177, 3178, 3179, 3180, 3181, 1924, 3252, 3253, 3254, 3255]
const UNION_IDS := [2690, 2692, 2914, 2915, 2939, 2941, 2947, 2959, 2974, 2975, 2989]
const DISCARD_COST_IDS := [1023, 2535, 2598, 2605, 2613, 2721, 2758, 2780, 2802, 2837, 2847, 2869, 2925, 2961, 3010, 3014, 3151, 3166, 4010]
const FLIP_EFFECT_IDS := [2728, 2754, 2770, 2800, 2805, 2818, 2819, 2820, 2826, 2842, 2882, 2898, 2900, 2923, 2933, 2960, 2967, 3059, 3065, 3069, 3098, 3259, 3945]
const SPIRIT_IDS := [2675, 2700, 2701, 2703, 2730, 2732, 2733, 2735, 2763, 2767, 2768, 2885]
const DARK_SCORPION_IDS := [2550, 2836, 2894, 3006, 3032, 3049, 3050, 3061]
const NEPHTHYS_IDS := [2526, 2630]
const SUN_GOD_IDS := [2652, 2664]
const FAVORITE_IDS := [2683]
## Banderas enteras de zona que viajan en op 11 (indice = codigo del paquete).
const ZONE_FLAG_KEYS := ["lv_bonus", "unaffected_until_turn"]
const EYES_RESTRICT_IDS := [730, 1334, 2614]
const SPHINX_IDS := [2835]
const GADGET_IDS := [1409]
const MAGNET_IDS := [737, 756, 800]

const NATIVE_MONSTER_REBORN := 1008
const NATIVE_POT_OF_GREED := 1010
const NATIVE_POLYMERIZATION := 1003
const NATIVE_MIRROR_FORCE := 1056
## Waboku. A Normal Trap whose rule is a TURN, not a moment: "you take no battle damage this turn, also your
## monsters cannot be destroyed by battle this turn". It is native, so it has no CustomEffectsTraps rule.
const NATIVE_WABOKU := 1055
const NATIVE_TOON_WORLD := 954
const NATIVE_CRUSH_CARD := 660
const NATIVE_UMI := 333
const NATIVE_UMIIRUKA := 1126
const NATIVE_GRADIUS := 1339
const NATIVE_BUSTER_BLADER := 808
const NATIVE_RELINQUISHED := 730
const NATIVE_DARK_MAGICIAN := [34, 2034]
const NATIVE_DARK_MAGICIAN_GIRL := 759
const NATIVE_MAGICIAN_BLACK_CHAOS := 721
const NATIVE_BLUE_EYES := [0, 2000]
## The seven Crystal Beasts (3924-3930), whose monster cards can sit face-up in a Spell/Trap zone as Continuous
## Spells. The membership is the card's own rule, so it is a list here rather than a name test: "Crystal Beast" is
## an archetype word, and the pool carries no other member.
const CRYSTAL_BEAST_IDS := [3924, 3925, 3926, 3927, 3928, 3929, 3930]
const NATIVE_BEUD := 379
const NATIVE_RED_EYES := [81, 2081]
## The printed id of Harpie Lady. NOT a name test: a "Harpie Lady" clause is satisfied by every id the engine's
## equality test pairs with this one (f541c10: 1249 Cyber Harpie), so name_matches("harpie lady") is the reader and
## a bare id comparison here is how 1249 went unseen.
const NATIVE_HARPIE_LADY := 61
const NATIVE_SUMMONED_SKULL := 21
const NATIVE_FLAME_SWORDSMAN := 14

static var _states := {}


static func is_joey(duel) -> bool:
	return duel != null and (duel.has_method("f5b9170") or (duel.m != null and duel.m is JoeyMem))


## THE OPEN LIST WINDOW, WHICHEVER OBJECT OWNS IT (2026-12-26). On the Core the Duel draws the engine's
## list and the dict is duel.list_open. On the Joey engine the list is presented by
## JoeyPresentationAdapter (list_open + f4073e0/f4073f0/f407540/f407570) and the ENGINE has no list_open
## at all: a shared effect that read duel.list_open on that route raised before the window could be
## marked. The adapter is reached the way the rest of the port reaches it, through recording_owner, which
## JoeyPresentationAdapter.create_native leaves set. An empty dict means no window is open.
static func ui_owner(duel):
	if duel == null or not is_joey(duel):
		return null
	var ro = duel.get("recording_owner")
	var ad = ro.get_ref() if ro is WeakRef else ro
	return ad


static func mark_window(duel) -> Dictionary:
	if duel == null:
		return {}
	if not is_joey(duel):
		return duel.list_open
	var ad = ui_owner(duel)
	if ad == null or ad.get("list_open") == null:
		return {}
	return ad.list_open


## True when a window is up on whichever object draws it. The Core keeps both dicts on the Duel; the Joey
## engine has neither and the adapter draws both, so a shared routine that decides "is the screen free"
## must ask the owner instead of the engine.
static func screen_busy(duel) -> bool:
	if not is_joey(duel):
		return duel != null and (not duel.dialog_open.is_empty() or not duel.list_open.is_empty())
	var ad = ui_owner(duel)
	if ad == null:
		return false
	var d = ad.get("dialog_open")
	var l = ad.get("list_open")
	return (d != null and not (d as Dictionary).is_empty()) or (l != null and not (l as Dictionary).is_empty())


static func _new_state() -> Dictionary:
	return {
		"hopt": {},           # "<p>:<card_id>" -> turn_number
		"opt": {},            # "<p>:<card_id>:<z_or_key>" -> turn_number
		"opd": {},            # "<p>:<card_id>" -> true
		"counters": {},       # "<p>:<z>:<kind>" -> int
		"temp_atk": {},       # "<p>:<z>" -> Array of [delta, until_turn, owner]
		"temp_def": {},       # "<p>:<z>" -> Array of [delta, until_turn, owner]
		"perm_atk": {},       # "<p>:<z>" -> int
		"perm_def": {},       # "<p>:<z>" -> int
		"set_atk": {},        # "<p>:<z>" -> [val, until_turn] (-1 if perm)
		"set_def": {},        # "<p>:<z>" -> [val, until_turn] (-1 if perm)
		"zone_flags": {},     # "<p>:<z>" -> Dictionary of booleans/ints (pierce, multi_atk, immune, cannot_atk, direct_atk, battle_immune, effect_immune, indest_battle, indest_effect, cannot_pos, negated)
		"player_flags": {0: {}, 1: {}}, # turn-scoped & duel-scoped player lingering flags
		"delayed": [],        # Array of {"turn": int, "phase": int, "p": int, "card_id": int, "action": String, "data": Dictionary}
		"trap_monsters": {},  # "<p>:<z>" -> Dictionary {"card_id": int, "src_z": int, "type": int, "attr": int, "lv": int, "atk": int, "def": int}
		"crystal_spells": {}, # "<p>:<z>" -> {"card_id": int, "src_z": int, "continuous_spell": true}: a MONSTER placed in a Spell/Trap zone as a Continuous Spell (Crystal Beasts). Read by is_continuous_spell_in_st, never by is_spell.
		"equip_links": {},    # "<eq_p>:<eq_z>" -> {"target_p": int, "target_z": int, "card_id": int}
		"last_coin": -1,
		"last_die": 0,
		"last_damage": {0: 0, 1: 0},
		"summoned_this_turn": {0: [], 1: []},
		"destroyed_this_turn": {0: [], 1: []},
		"sent_gy_this_turn": {0: [], 1: []},
		"sent_gy_field_this_turn": {0: [], 1: []},  # 2988: only sends from a field zone count ("monster you control"); keyed by controller
		"trib_log": [],      # {"p", "serial", "turn", "cid", "face_up"}: tributes through tribute_zone
		"resolve_serial": 0, # bumped per effect resolution so simultaneous tributes share a serial
		"last_turn_seen": -1,
		"last_phase_seen": -1,
		"pending_win": -1,    # -1 none, 0 p0 wins, 1 p1 wins, 2 draw
	}


static func state(duel) -> Dictionary:
	var key: int = duel.get_instance_id()
	if not _states.has(key):
		_states[key] = _new_state()
	return _states[key]


## El motor de consulta de la presentacion Joey es una copia de la memoria: comparte el estado de los efectos
## propios del motor real (bonos de ATK, valor fijado de Maju Garzett...) para que la pantalla muestre lo mismo.
static func share_state(src, dst) -> void:
	if src == null or dst == null:
		return
	_states[dst.get_instance_id()] = state(src)


static func reset_duel(duel) -> void:
	if duel == null:
		return
	_states[duel.get_instance_id()] = _new_state()


static func clear_all_states() -> void:
	_states.clear()


static func turn_player(duel) -> int:
	if is_joey(duel):
		return duel.m.u8(JoeyMem.TURN) & 1
	return duel.m.u8(0xa133f2) & 1


static func turn_number(duel) -> int:
	if is_joey(duel):
		var t: int = duel.m.u16(0xa577f8)
		return t if t > 0 else 1
	return maxi(1, duel.m.u16(0xa133f0))


## True when the player already Normal Summoned or Set a monster this turn (the engine's own flag:
## Core bit 0x10 of the player byte at +8, Joey bit 20 of the player flags at 0xa56430).
static func normal_summon_used(duel, p: int) -> bool:
	if is_joey(duel):
		return (duel.m.u32(0xa56430 + (p & 1) * JoeyMem.PLAYER_SIZE) & 0x100000) != 0
	return (duel.m.u8(DuelMem.pl(p & 1) + 8) & 0x10) != 0


static func set_normal_summon_used(duel, p: int) -> void:
	if is_joey(duel):
		var at: int = 0xa56430 + (p & 1) * JoeyMem.PLAYER_SIZE
		duel.m.set_u32(at, duel.m.u32(at) | 0x100000)
	else:
		var b: int = DuelMem.pl(p & 1) + 8
		duel.m.set_u8(b, duel.m.u8(b) | 0x10)


static func clear_normal_summon_used(duel, p: int) -> void:
	if is_joey(duel):
		var at: int = 0xa56430 + (p & 1) * JoeyMem.PLAYER_SIZE
		duel.m.set_u32(at, duel.m.u32(at) & ~0x100000)
	else:
		var b: int = DuelMem.pl(p & 1) + 8
		duel.m.set_u8(b, duel.m.u8(b) & ~0x10)


## --- THE TURN'S NORMAL SUMMON ALLOWANCE ---------------------------------------------------------------
## The engine sells ONE Normal Summon or Set per turn and records it as a single BIT, not a count: Core bit 0x10
## of the player byte at +8 (set by the summon descriptor f57c800, duel_port_n.gd:790), Joey bit 20 of the player
## flags at 0xa56430. There is no per-turn counter anywhere to extend, so a card that grants another summon cannot
## add to one - it has to make the bit say "not used yet" again, and the engine then records the new summon itself.
## Two shapes of grant exist and BOTH are answered here, never inside a card:
##   GRANT  (3144 Double Summon): one extra summon this turn, spent when it is used.
##   RENT   (1017 Ultimate Offering): an extra summon for as long as the card is face up on your own side and its
##          500 LP can be paid; charged at the moment the summon is made, and usable again the same turn.
## `normal_summon_slot_open` is the question every offer gate asks (the two hand menus, and the custom cards that
## offer a summon); `spend_normal_summon_slot` is the one place a summon consumes an allowance and the one place
## the rent is paid. A gate that reads the raw bit instead of `normal_summon_slot_open` will refuse the second
## summon, so the pair has to move together.
const ULTIMATE_OFFERING := 1017
const ULTIMATE_OFFERING_COST := 500


## Add `n` extra Normal Summons/Sets to the current turn. Stamped with the turn number: a grant from an earlier
## turn is dead, and nothing has to clear it at the turn boundary.
## `kind` names WHAT may use the grant, empty meaning any monster. It exists for Dark Beckoning Beast (4012):
## "you can Normal Summon 1 Fiend monster with 0 ATK/DEF in addition to your Normal Summon/Set". The grant used to be
## a bare count, so a card that grants a RESTRICTED extra summon had to either grant an unrestricted one (a wrong
## effect) or not be written at all. Existing callers pass nothing and keep the unrestricted behaviour.
static func grant_normal_summon(duel, p: int, n := 1, kind := "") -> void:
	var grants: Dictionary = state(duel).get_or_add("normal_summon_grants", {})
	var t: int = turn_number(duel)
	var cur: Dictionary = grants.get(p & 1, {})
	if int(cur.get("turn", -1)) != t:
		cur = {"turn": t, "left": 0}
	cur["left"] = int(cur.get("left", 0)) + n
	if kind != "":
		cur["kind"] = kind
	grants[p & 1] = cur


## The kind attached to this turn's open grant, "" when the grant is unrestricted or there is none.
static func normal_summon_grant_kind(duel, p: int) -> String:
	if normal_summon_grants(duel, p) <= 0:
		return ""
	var grants: Dictionary = state(duel).get("normal_summon_grants", {})
	var cur: Dictionary = grants.get(p & 1, {})
	if int(cur.get("turn", -1)) != turn_number(duel):
		return ""
	return str(cur.get("kind", ""))


## May `cid` use the kind of grant that is open? A restricted grant offers ONLY its own kind, and a card the tree
## cannot resolve is not that kind.
static func grant_kind_allows(duel, p: int, kind: String, cid: int) -> bool:
	if kind == "":
		return true
	if cid <= 0:
		return false
	var i: int = card_idx(duel, cid)
	if i == 0:
		return false
	if kind == "fiend_0atk0def":
		# Dark Beckoning Beast (4012): Fiend is race 3, and both printed numbers are 0.
		return monster_race(duel, i) == 3 and base_atk(duel, i) == 0 and base_def(duel, i) == 0
	return true


## Extra Normal Summons/Sets still available this turn from a GRANT. 0 on any turn the player was not granted one.
static func normal_summon_grants(duel, p: int) -> int:
	var grants: Dictionary = state(duel).get("normal_summon_grants", {})
	var cur: Dictionary = grants.get(p & 1, {})
	if int(cur.get("turn", -1)) != turn_number(duel):
		return 0
	return maxi(0, int(cur.get("left", 0)))


## Ultimate Offering (1017) face up on `p`'s own side with its 500 LP payable. Read live from the board: the
## permission IS the card's presence, so a card that leaves the field takes the permission with it and nothing
## has to be cleared. The cost is the engine's own row for the card (duel_port_h.gd f551230 answers 500 for 0x3f9)
## and the payment is the shared pay_lp, so both clients see the same LP move.
static func ultimate_offering_ready(duel, p: int) -> bool:
	if not has_faceup_id(duel, p & 1, ULTIMATE_OFFERING):
		return false
	return can_pay_lp(duel, p & 1, ULTIMATE_OFFERING_COST)


## May `p` Normal Summon or Set right now? True when the turn's own slot is unused, or an extra one is available.
## THE OFFER GATES ASK THIS, not `normal_summon_used`: with a grant or a face-up Ultimate Offering the engine's bit
## is set and the raw answer would refuse the summon the card just paid for.
static func normal_summon_slot_open(duel, p: int, cid := 0) -> bool:
	if not normal_summon_used(duel, p & 1):
		return true
	if normal_summon_grants(duel, p) > 0:
		# A RESTRICTED grant offers only its own kind (4012). With no card id the question is "may this player
		# summon at all", which is what a caller that is not asking about a specific card means.
		if cid <= 0:
			return true
		return grant_kind_allows(duel, p, normal_summon_grant_kind(duel, p), cid)
	return ultimate_offering_ready(duel, p)


## Consume the allowance a Normal Summon/Set is about to use, and pay for it. Called from the summon descriptor
## builders (Core f57c800 and f57c9a0, Joey f59df40) - the point where the engine is committed to the summon and
## before it records the bit itself. Returns false when there is no allowance left, which is a caller that got
## past the offer gate; it pays and clears nothing in that case.
## ORDER: pay, THEN clear the bit. If the payment fails the summon is left as unaffordable rather than free.
static func spend_normal_summon_slot(duel, p: int) -> bool:
	p &= 1
	# A SUMMON REPLAYED FROM THE NETWORK IS NOT A LOCAL SUMMON: the LP move already travelled on set_lp's
	# _net_send_lp, and paying again on this side would charge the same 500 twice. Same guard, same reason, as the
	# summon-trigger suppression in special_summon_from_pile. NOT MEASURED on a network duel - this change has no
	# online arm, so the guard is code-read only.
	if int(state(duel).get("net_apply", 0)) != 0:
		return true
	if not normal_summon_used(duel, p):
		return true  # the turn's own slot: the engine records it itself, nothing to consume
	if normal_summon_grants(duel, p) > 0:
		var grants: Dictionary = state(duel).get_or_add("normal_summon_grants", {})
		var cur: Dictionary = grants.get(p, {})
		cur["left"] = maxi(0, int(cur.get("left", 0)) - 1)
		grants[p] = cur
		clear_normal_summon_used(duel, p)
		return true
	if ultimate_offering_ready(duel, p):
		if not pay_lp(duel, p, ULTIMATE_OFFERING_COST):
			return false
		clear_normal_summon_used(duel, p)
		return true
	return false


## Joey solo ENCOLA los comandos de traslado (send_zone_to_gy...): la zona sigue ocupada en memoria hasta que
## el motor procesa la cola. Lo que dependa de la zona ya libre (Invocar en su lugar) se aplaza con esto: en Joey
## corre cuando la cola esta vacia y sin comando en curso (on_phase_tick); en Core es inmediato.
static func after_queue(duel, then: Callable) -> void:
	if not is_joey(duel):
		then.call()
		return
	var pend: Array = duel.get_meta("after_queue", [])
	pend.append(then)
	duel.set_meta("after_queue", pend)


## Leak guard for the deferred-grave list: a callback whose card never lands in the GY must not sit in the
## list forever. 240 calls is 8 s at the duel's 30 Hz tick, longer than any battle resolution this port
## produces, so the cap only fires on a state no constructible duel reaches.
const GRAVE_WAIT_MAX_TICKS := 240


## Aplaza `cb` hasta que `cid` este de verdad en el cementerio de `p`. Un tick no basta: el destroy por
## batalla ocupa varios ticks del motor (field_detach, lp, cmd7a, zone_move) y el hook cae en el primero.
static func defer_until_grave(duel, p: int, cid: int, cb: Callable) -> void:
	var pend: Array = duel.get_meta("grave_wait", [])
	pend.append([p, cid, cb, 0])
	duel.set_meta("grave_wait", pend)


static func run_grave_wait(duel) -> void:
	if duel == null or not duel.has_meta("grave_wait"):
		return
	var pend: Array = duel.get_meta("grave_wait", [])
	if pend.is_empty():
		return
	var keep: Array = []
	for e in pend:
		var p: int = int(e[0])
		var cid: int = int(e[1])
		var cb: Callable = e[2]
		var n: int = int(e[3])
		if find_pile_index_by_id(duel, p, LOC_GRAVE, cid) >= 0:
			cb.call()
			continue
		n += 1
		if n < GRAVE_WAIT_MAX_TICKS:
			keep.append([p, cid, cb, n])
		else:
			# Ships UNEXERCISED: no constructible duel reaches this branch, so the line is observability for a
			# state nothing can build, not a behaviour change. The callback is dropped exactly as before.
			print("  !! GRAVE WAIT DROPPED card=%d p=%d ticks=%d cap=%d: the card never reached the GY, so the deferred callback is dropped" % [cid, p, n, GRAVE_WAIT_MAX_TICKS])
	duel.set_meta("grave_wait", keep)


## Ejecuta lo aplazado por after_queue si la cola de comandos de Joey ya esta vacia.
static func run_after_queue(duel) -> void:
	if duel != null and not is_joey(duel):
		_run_core_after_queue(duel)
		return
	if duel == null or not is_joey(duel) or not duel.has_meta("after_queue"):
		return
	var pend: Array = duel.get_meta("after_queue", [])
	if pend.is_empty():
		return
	if duel.m.u16(JoeyMem.QUEUE_COUNT) != 0 or (duel.m.u32(JoeyMem.CMD_STATE) & 0x4000) != 0:
		return
	duel.set_meta("after_queue", [])
	for cb in pend:
		(cb as Callable).call()


## Core: a Tribute (f54ea40 -> command 0x95) only queues the removal. The monster stays in its zone until the engine pops
## that command, so a Special Summon made in the same resolution sees the zone as occupied. True while the queue is
## working or a monster of p is marked as being tributed and is still on the field.
static func core_queue_busy(duel) -> bool:
	return duel.m.u16(DuelMem.QUEUE_COUNT) != 0 or duel.m.u8(0xa13412) != 0


static func joey_queue_busy(duel) -> bool:
	return duel.m.u16(JoeyMem.QUEUE_COUNT) != 0 or (duel.m.u32(JoeyMem.CMD_STATE) & 0x4000) != 0


## Give each Core battle snapshot its own destruction record before either the hook or destination runs.
## The hook sees this record, and the actual local FIFO command carries it without changing command bytes.
## This is process-local bookkeeping: no replay or network command field is changed.
static func reset_core_battle_destruction(duel) -> void:
	state(duel).erase("core_battle_snapshots")


static func register_core_battle_destruction(duel, snapshot: int, p: int, z: int, cid: int) -> void:
	if cid <= 0 or int(duel.game_mode) != DuelBase.GAME_NORMAL or duel.commands_from_outside():
		return
	var st := state(duel)
	var event_id := int(st.get("core_battle_event_id", 0)) + 1
	st["core_battle_event_id"] = event_id
	var rec := {"id": event_id, "p": p, "z": z, "cid": cid, "gy_slot": -1, "face_up": (duel.m.u8(snapshot + 6) & 2) != 0}
	var snapshots: Dictionary = st.get_or_add("core_battle_snapshots", {})
	snapshots[snapshot] = rec


static func core_battle_destruction_at(duel, snapshot: int) -> Dictionary:
	return state(duel).get("core_battle_snapshots", {}).get(snapshot, {})


static func bind_core_battle_grave(duel, snapshot: int, p: int, z: int, ordinal: int) -> void:
	var st := state(duel)
	var rec := core_battle_destruction_at(duel, snapshot)
	if rec.is_empty() or int(rec.p) != p or int(rec.z) != z:
		return
	var scheduled: Dictionary = st.get_or_add("core_battle_grave_cmds", {})
	scheduled[ordinal] = rec


static func take_core_battle_grave(duel, ordinal: int) -> Dictionary:
	var scheduled: Dictionary = state(duel).get("core_battle_grave_cmds", {})
	var rec: Dictionary = scheduled.get(ordinal, {})
	scheduled.erase(ordinal)
	return rec


## Commits a record for a card that has just LANDED in a Graveyard slot. `route` names how it got there ("battle",
## "destroy", "gy_write", ...) so a consumer can tell a destroyed card from a sent or milled one; the record keeps it.
static func commit_core_grave(duel, rec: Dictionary, owner: int, slot: int, route := "") -> void:
	if raw_id(duel, pile_idx(duel, owner, LOC_GRAVE, slot)) != int(rec.cid):
		return
	rec["gy_owner"] = owner
	rec["gy_slot"] = slot
	if not rec.has("route"):
		rec["route"] = route
	if not rec.has("on_gy"):
		return
	var st := state(duel)
	var tracked: Dictionary = st.get_or_add("core_battle_grave_entries", {})
	tracked[rec.id] = rec
	var ready: Array = st.get_or_add("core_battle_grave_ready", [])
	ready.append(rec)


## The old name, kept as a thin wrapper so a caller written against the battle-only version keeps working.
static func commit_core_battle_grave(duel, rec: Dictionary, owner: int, slot: int) -> void:
	commit_core_grave(duel, rec, owner, slot, "battle")


static func run_core_grave_callbacks(duel) -> void:
	if is_joey(duel):
		return
	var st := state(duel)
	var ready: Array = st.get("core_battle_grave_ready", [])
	if ready.is_empty() or core_queue_busy(duel):
		return
	st.erase("core_battle_grave_ready")
	for rec: Dictionary in ready:
		var cb: Callable = rec.on_gy
		rec.erase("on_gy")
		cb.call(rec)


## The old name, kept as a thin wrapper (see commit_core_battle_grave).
static func run_core_battle_grave_callbacks(duel) -> void:
	run_core_grave_callbacks(duel)


## Ask now when the queue is free: a sent-to-the-GY trigger is defined by the event, so the player is asked when the
## card lands. While a command batch is draining, the record waits for the next drain point instead of re-entering it.
static func flush_core_grave_callbacks(duel) -> void:
	if core_queue_busy(duel):
		return
	run_core_grave_callbacks(duel)


static func release_core_battle_grave(duel, rec: Dictionary) -> void:
	var tracked: Dictionary = state(duel).get("core_battle_grave_entries", {})
	tracked.erase(rec.id)


## Every Core GY compaction or reorder passes through one of these callers. A removed entry cannot be replaced by
## an equal entry at the same slot. A reorder moves the tracked entry itself or shifts the intervening slots.
static func shift_core_battle_grave(duel, p: int, from_slot: int, to_slot := -1) -> void:
	var tracked: Dictionary = state(duel).get("core_battle_grave_entries", {})
	for rec: Dictionary in tracked.values():
		if int(rec.gy_owner) != (p & 1):
			continue
		var slot := int(rec.gy_slot)
		if slot == from_slot:
			rec.gy_slot = to_slot
		elif slot > from_slot and (to_slot < 0 or slot <= to_slot):
			rec.gy_slot = slot - 1


static func core_tribute_pending(duel, p: int) -> bool:
	if is_joey(duel):
		return false
	for z in 5:
		if zone_idx(duel, p, z) != 0 and (duel.m.u16(DuelMem.zone(p & 1, z) + 0x90) & 4) != 0:
			return true
	return false


static func _run_core_after_queue(duel) -> void:
	if not duel.has_meta("after_queue_core"):
		return
	var pend: Array = duel.get_meta("after_queue_core", [])
	if pend.is_empty() or core_queue_busy(duel):
		return
	duel.set_meta("after_queue_core", [])
	for cb in pend:
		(cb as Callable).call()


static func phase(duel) -> int:
	if is_joey(duel):
		return (duel.m.u8(JoeyMem.TURN) >> 1) & 7
	return (duel.m.u8(0xa133f2) >> 1) & 7


static func get_lp(duel, p: int) -> int:
	p &= 1
	if is_joey(duel):
		return duel.m.u16(JoeyMem.pl(p) + JoeyMem.P_LP)
	return duel.m.u16(DuelMem.pl(p) + DuelMem.P_LP)


static func set_lp(duel, p: int, value: int) -> void:
	p &= 1
	var clamped = clampi(value, 0, 65535)
	if is_joey(duel):
		duel.m.set_u16(JoeyMem.pl(p) + JoeyMem.P_LP, clamped)
	else:
		duel.m.set_u16(DuelMem.pl(p) + DuelMem.P_LP, clamped)
	_net_send_lp(duel, p)


## The effect-damage window. Custom effect damage (a custom Spell's resolve, a custom burn) never passes through the
## engine's chain, so a trap whose gate is `effect_damage_incoming` was never offered: 2798 Trap of Board Eraser and
## 2875 Barrel Behind the Door both resolved AFTER the damage they exist to stop and stayed armed for the next
## unrelated damage. The window opens here, at the one place every custom effect damage goes through, and before the
## flags below are read - so the trap sets its flag while the damage is still pending, and the flag is spent on the
## damage it was activated for. One trap answers one damage; a resolved trap goes to the GY here because this path
## has no engine chain entry to send it.
static func _effect_damage_ctx(duel, p: int, amount: int) -> Dictionary:
	# WHO dealt it travels with the event: an answering trap may have to leave that card out of a choice it forces
	# (2798 asks the opponent to discard, and the card that dealt this damage is still in that hand while it
	# resolves). Read here, while the source is still live; by the time the trap resolves, its own resolve has
	# already overwritten effect_source_id with itself.
	var st: Dictionary = state(duel)
	return {"event": "effect_damage_incoming", "recv_p": p, "dmg": amount, "is_trap": true,
			"src_p": int(st.get("effect_source_p", -1)), "src_cid": int(st.get("effect_source_id", -1))}


## The card, if any, that offers itself for THIS damage: the first face-down S/T on the victim's field whose own gate
## answers the damage event. It only FINDS; it resolves nothing. 2026-12-13: the window used to resolve the card it
## found, with no chain and no player choice, so any face-down custom S/T whose gate said yes played itself for its
## controller (2622 paid half its LP and went to the GY; 2652, whose gate is literally `return true`, did the same).
static func _effect_damage_answer_zone(duel, p: int, amount: int) -> int:
	var ctx: Dictionary = _effect_damage_ctx(duel, p, amount)
	for z in range(5, 10):
		var idx: int = zone_idx(duel, p, z)
		if idx == 0 or is_face_up(duel, p, z):
			continue
		var cid: int = raw_id(duel, idx)
		if cid == 0 or not CustomCardEffects.handles(cid):
			continue
		if not CustomCardEffects.can_activate(duel, p, cid, LOC_FIELD_ST, z, ctx):
			continue
		return z
	return -1


## A seat no question can reach: the local duel's second player when hot seat is off, i.e. the CPU. Network duels are
## excluded because there the second seat is a real person answering over the wire (net_role -> "remote").
static func _is_cpu_seat(duel, p: int) -> bool:
	if is_joey(duel) or not (duel is Duel):
		return false
	if int(duel.game_mode) == DuelBase.GAME_NETWORK:
		return false
	var local_side_ok: bool = (p & 1) == 0 or bool(duel.get("hot_seat"))
	return not local_side_ok


## THE CPU SEAT'S OWN CONSUMER for this window. A CPU owner cannot be asked, so it must not fall through to the
## human "nobody answered, so the card is not played" default: that would silently stop the CPU using the damage
## traps it has always used, which is a gameplay regression dressed as a fix. The decision belongs to the CPU here
## and nowhere else - this function is the only place a CPU answer to the effect-damage window is produced, so the
## day a real decision (is this card worth spending on this damage?) exists it replaces this body and nothing else.
## Today it activates: the card's own gate has already said it is legal and useful for THIS damage, and there is no
## damage-response AI to weigh it against. `cid` is passed for that future decision.
static func _cpu_answers_effect_damage_window(_duel, _p: int, _amount: int, _z: int, _cid: int) -> bool:
	return true


## THE OFFER HALF. True when a question is out (or a CPU answered): the answer's callback owns the APPLICATION, which
## is why damage() cannot return the applied amount from here. False when nothing answers, and then damage() applies
## the damage alone - a card nobody was asked about is NOT played for its controller.
static func _offer_effect_damage(duel, p: int, amount: int) -> bool:
	var z: int = _effect_damage_answer_zone(duel, p, amount)
	if z < 0:
		return false
	var st = state(duel)
	var idx: int = zone_idx(duel, p, z)
	var cid: int = raw_id(duel, idx)
	var ctx: Dictionary = _effect_damage_ctx(duel, p, amount)
	st["in_damage_window"] = true
	var yes := func() -> void:
		CustomCardEffects.resolve_chain_link(duel, p, cid, LOC_FIELD_ST, z, ctx)
		send_zone_to_gy(duel, p, z)
		st["in_damage_window"] = false
		# The flags the trap's resolve just set are read on the very next lines, which is what makes 2798 negate and
		# 2875 reflect the damage they were activated for.
		_apply_effect_damage(duel, p, amount, false)
	var no := func() -> void:
		st["in_damage_window"] = false
		_apply_effect_damage(duel, p, amount, false)
	if _is_cpu_seat(duel, p):
		if _cpu_answers_effect_damage_window(duel, p, amount, z, cid):
			yes.call()
		else:
			no.call()
		return true
	var nm: String = display_name(duel, cid)
	var asked: bool = ask_optional(duel, p,
			lang_text("تفعيل %s؟" % nm, "¿Activar %s?" % nm, "Activate %s?" % nm), yes, no)
	if not asked:
		# NOBODY WAS ASKED, SO THE CARD IS NOT PLAYED FOR ITS CONTROLLER. The application runs alone.
		st["in_damage_window"] = false
		return false
	return true


## --- THE DAMAGE-EVENT SURFACE (2026-12-12) ----------------------------------------------------------
## Every card that reacts to damage needs the damage EVENT, and until now only damage the custom layer dealt
## itself produced one: f54ef90 issued the LP command and told nobody, so a burn from a normal card in the
## pool never reached 2588 Guardian Slime, 2612 Millennium Seeker or 3708 Thousand Blades, and the flags the
## wrapper reads (2509 "no effect damage", 2525, 2880's +300) never saw a native burn either.
## The emission sites are the only place damage and a cost are distinguishable - a cost is emitted by
## duel_port_h.gd f551390 and by nothing else - so the event is raised where the damage is emitted, not by
## watching the LP: a watcher cannot tell a burn from a payment, and 2622 pays half its controller's LP.
## TWO MOMENTS, because the cards need two: pre() before the amount is committed (protections, 2880's +300),
## post() after it (the "if you take damage" triggers). The LP themselves are written later, by f54b910 when
## the counter animates (duel_prims.gd:837), so post() runs with the old LP still in memory; every card on
## this surface keys on the amount, not on the new LP. A card that reads LP after taking damage would need a
## third moment and does not exist yet.
static func effect_damage_pre(duel, p: int, amount: int) -> int:
	p &= 1
	if amount <= 0:
		return 0
	var pf = pflags(duel, p)
	# Armed Dragon LV10 White (2509) / Calamity of the Sacred Beasts - Hamon (2525): "you take no effect damage".
	if int(pf.get("no_effect_damage_turn", 0)) == turn_number(duel):
		return 0
	if int(pf.get("halve_damage_turn", 0)) == turn_number(duel):
		amount = int(amount / 2)
	# Dark Room of Nightmare (2880): the opponent of its controller takes 300 more from each effect damage.
	if has_faceup_id(duel, 1 - p, 2880):
		amount += 300
	return maxi(0, amount)


static func effect_damage_post(duel, p: int, amount: int) -> void:
	p &= 1
	if amount <= 0:
		return
	state(duel)["last_damage"][p] = amount
	_guardian_slime_after_damage(duel, p)
	_seeker_after_damage(duel, p, amount)
	CustomCardEffects.on_damage_taken(duel, p, amount, false)


## An effect-damage emission that does not go through f54ef90: the 14 sites that issued the LP command
## themselves. `c` is the command's reaction word and is kept exactly as the site had it (0 = no bust-up
## reaction), so routing a site through here changes nothing about how the damage is presented.
static func effect_damage_to(duel, p: int, amount: int, c := 0) -> int:
	p &= 1
	if amount <= 0:
		return 0
	if is_joey(duel):
		var jp: int = effect_damage_pre(duel, p, amount)
		if jp <= 0:
			return 0
		duel.f5784e0(p, mini(jp, 0xffff))
		effect_damage_post(duel, p, jp)
		return jp
	var applied: int = effect_damage_pre(duel, p, amount)
	if applied <= 0:
		return 0
	duel.issue((0x8000 if p != 0 else 0) | 0x43, applied, 1, c)
	effect_damage_post(duel, p, applied)
	return applied


## BATTLE damage that used to be emitted through f54ef90 (port_m's 0x2da reflection, and battle_damage()).
## Same payload and the same 0xf notice, WITHOUT the effect-damage hooks: "you take no EFFECT damage" must
## not stop a battle, and the battle machine fires the "you take damage" triggers itself.
static func battle_damage_emit(duel, p: int, amount: int) -> int:
	p &= 1
	if amount <= 0:
		return 0
	if is_joey(duel):
		duel.f5784a0(p, mini(amount, 0xffff))
		return amount
	duel.issue((0x8000 if p != 0 else 0) | 0x43, amount, 0, 1)
	duel.f56a380(p, 0xf, ((p & 0xffff) << 16) | (amount & 0xffff))
	return amount


static func damage(duel, p: int, amount: int, is_battle := false) -> int:
	p &= 1
	if amount <= 0 or odop_active(duel):
		return 0
	if not is_battle:
		var pf0 = pflags(duel, p)
		if int(pf0.get("no_effect_damage_turn", 0)) == turn_number(duel):
			return 0
		# THE OFFER runs BEFORE the flags are read: a trap activated for this damage sets its flag in its answer, and
		# the application half below spends that flag on this damage rather than on the next one.
		if not bool(state(duel).get("in_damage_window", false)):
			if _offer_effect_damage(duel, p, amount):
				# The question is out (or the CPU answered inside it and the application already ran). The applied
				# amount does not exist yet, so the NOMINAL amount is what this call can return: a caller that reads
				# LP or state["last_damage"] on the same line as damage() sees the old value in the offer case.
				return amount
	return _apply_effect_damage(duel, p, amount, is_battle)


## THE APPLICATION HALF: the flags, the halving and Dark Room of Nightmare (effect_damage_pre), the LP command.
static func _apply_effect_damage(duel, p: int, amount: int, is_battle := false) -> int:
	p &= 1
	if amount <= 0 or odop_active(duel):
		return 0
	var pf = pflags(duel, p)
	if not is_battle and int(pf.get("no_effect_damage_turn", 0)) == turn_number(duel):
		return 0
	# Trap of Board Eraser (2798): niega el proximo dano de efecto que iba a recibir el jugador.
	if not is_battle and bool(pf.get("negate_next_effect_damage", false)):
		set_pflag_net(duel, p, "negate_next_effect_damage", false)
		return 0
	# Barrel Behind the Door (2875): ese dano de efecto lo recibe el rival en su lugar.
	# The flag is set on the Trap's controller (resolve: set_pflag_net(p, ...)), who is the player about to take the damage.
	if not is_battle and bool(pf.get("reflect_effect_damage_once", false)):
		set_pflag_net(duel, p, "reflect_effect_damage_once", false)
		return damage(duel, 1 - p, amount, false)
	if int(pf.get("effect_dmg_to_heal_turn", 0)) == turn_number(duel) and not is_battle:
		return heal(duel, p, amount)
	# Halving and Dark Room of Nightmare (2880) moved into effect_damage_pre, which f54ef90 runs before it
	# commits; keeping them here as well would apply both twice (300 would become 600).
	if amount <= 0:
		return 0
	if is_joey(duel):
		# The Joey engine does not go through f54ef90, so its triggers stay here.
		duel.f5784e0(p, mini(amount, 0xffff))
		state(duel)["last_damage"][p] = amount
		_guardian_slime_after_damage(duel, p)
		_seeker_after_damage(duel, p, amount)
		CustomCardEffects.on_damage_taken(duel, p, amount, false)
		return amount
	# f54ef90 raises the damage event itself (duel_port_e.gd): pre, the LP command, then post. last_damage is
	# cleared first so a damage that a protection suppresses reports 0 rather than the previous amount.
	state(duel)["last_damage"][p] = 0
	duel.f54ef90(p, mini(amount, 0xffff))
	return int(state(duel)["last_damage"].get(p, 0))


## One Day of Peace (3983): "Each player draws 1 card, and neither player takes damage until the end of the
## opponent's next turn." The window is a TURN NUMBER, not a phase callback scheduled across a turn boundary:
## activation happens on the activator's own turn t, the opponent's next turn is t+1, and "until the end of" that
## turn means damage is suppressed on every turn up to and including t+1. turn_number() moves once per player turn,
## so the comparison below needs no scheduling at all - this card does not depend on the open row about a phase
## transition scheduled across a turn boundary. MEASURED 2026-12-16 on 2859b72: zz_onedaypeace_3983.json.
static func odop_active(duel) -> bool:
	var until: int = int(state(duel).get("odop_until_turn", 0))
	return until > 0 and turn_number(duel) <= until


static func odop_begin(duel) -> void:
	state(duel)["odop_until_turn"] = turn_number(duel) + 1


static func battle_damage(duel, p: int, amount: int) -> int:
	p &= 1
	if amount <= 0 or odop_active(duel):
		return 0
	var pf = pflags(duel, p)
	if int(pf.get("no_battle_damage_turn", 0)) == turn_number(duel):
		return 0
	if int(pf.get("halve_damage_turn", 0)) == turn_number(duel):
		amount = int(amount / 2)
	if amount <= 0:
		return 0
	var st = state(duel)
	st["last_damage"][p] = amount
	if is_joey(duel):
		duel.f5784a0(p, mini(amount, 0xffff))
	else:
		# f54ef90 now raises the EFFECT-damage event, so battle damage must not go through it.
		battle_damage_emit(duel, p, mini(amount, 0xffff))
	_guardian_slime_after_damage(duel, p)
	_seeker_after_damage(duel, p, amount)
	CustomCardEffects.on_damage_taken(duel, p, amount, true)
	return amount


## --- THE DAMAGE WINDOW: a damage step that stops, asks, and resumes ---------------------------------
## damage()/battle_damage() compute and commit in one pass, so a question raised AT the damage step - 2660's
## "during damage calculation (Quick Effect): you can make this card gain ATK equal to your current LP" - could
## only be asked after the amount was committed, and apply-then-revert is ruled out because it rewrites a state
## the game has already moved past. The window splits the step in three, and each part has exactly one owner:
##   ASK    the card's damage-calculation hook calls damage_window_ask() instead of applying its "you can"
##   HOLD   the port stops the step before any amount is committed (duel_port_m.gd f5736f0 state 1,
##          joey_port_t.gd f5b8210's caller) and re-enters it every tick while damage_window_hold() is true
##   RESUME the answer runs the card's callback; the step then re-runs its OWN calculation with the answer
##          already applied, so the amount committed is the one the answer produces - not the amount computed
##          before the answer, which is what makes this a suspension rather than a revert
## Keys live on state["damage_window"]: asked (this battle has asked), open (unanswered, step is holding),
## closed (answer in, or nobody could be asked), ticks (frames spent holding).
const DAMAGE_WINDOW_MAX_TICKS := 600


static func damage_window(duel) -> Dictionary:
	return state(duel).get_or_add("damage_window", {})


## One window per battle: called by the port at the attack declaration, before the damage-calculation pass.
## `key` is optional and exists for the ports whose declaration branch is re-entered every tick while a decision
## or this window holds (the Joey declaration, joey_port_t.gd f5a1f30 step 0): the SAME declaration keeps the
## window it opened, and a new one gets a fresh window. An empty key clears every time, which is what the Core
## call site (duel_port_m.gd f5736f0 state 0, entered once per battle) keeps doing.
static func damage_window_begin(duel, key: String = "") -> void:
	var w: Dictionary = damage_window(duel)
	if key != "" and str(w.get("key", "")) == key:
		return
	w.clear()
	w["key"] = key
	w["asked"] = false
	w["open"] = false
	w["closed"] = false
	w["ticks"] = 0


## Ask inside the damage-calculation pass. True when the question was opened or queued: the caller must NOT run
## its default, the answer callback will. False when this battle already asked, the answer is already in, or
## nobody can be asked here (CPU seat, headless, online-none) - the caller then applies its default exactly as
## it did before this window existed, so no path outside a real local question changes.
static func damage_window_ask(duel, p: int, text: String, on_yes: Callable, on_no := Callable()) -> bool:
	var w: Dictionary = damage_window(duel)
	if bool(w.get("asked", false)) or bool(w.get("closed", false)):
		return false
	w["asked"] = true
	# OPEN BEFORE THE ASK, and the answer's own closure closes it. The old order opened it AFTER ask_optional
	# returned, which is right only when the answer arrives later (a Core dialog). On a route that answers
	# INSIDE ask_optional - the Joey custom_prompt hook, and any direct callback - the answer had already run and
	# set closed, and then this line set open again, so the port held a window nobody would ever close and only
	# DAMAGE_WINDOW_MAX_TICKS released it: measured 2026-12-14 on the joey table route, "DAMAGE WINDOW timed out
	# after 601 frames" once per battle, the damage resuming with the default 600 frames late.
	w["open"] = true
	var yes := func() -> void:
		w["open"] = false
		w["closed"] = true
		if on_yes.is_valid():
			on_yes.call()
	var no := func() -> void:
		w["open"] = false
		w["closed"] = true
		if on_no.is_valid():
			on_no.call()
	if not ask_optional(duel, p, text, yes, no):
		# Nobody can be asked here (CPU seat, headless, replay): the window did not ask, so the caller's
		# default still owns this battle and `asked` goes back to false.
		w["asked"] = false
		w["open"] = false
		return false
	return true


## True when the caller should apply its own default, i.e. this battle has not asked and will not ask. False
## when the question is open (the answer will run the caller's callback) and false when the answer is already
## in (it already ran it). Without this split a resume pass re-applied the default the player had just declined.
static func damage_window_default(duel) -> bool:
	return not bool(damage_window(duel).get("asked", false))


## --- THE ATTACK DECLARATION INTERCEPTION ------------------------------------------------------------
## on_attack_declare is a PREDICATE: it can refuse an attack and it cannot ask, because the port advanced the
## declaration and resolved the battle in the same tick. Two shapes of card need a decision instead of a
## predicate, and they are the same decision seen from two sides:
##   REWRITE  2713 Patrician of Darkness: "You choose the attack targets for your opponent's attacks."
##   RESTRICT 2554 Egyptian God Slime: "your opponent's monsters cannot target for attacks ... any monsters you
##            control except Egyptian God Slime" - the declared target is illegal and the defending side either
##            names a legal one or refuses the attack.
## So the defending side's controller is offered the legal defender zones: picking one rewrites the target, and
## closing the window without picking is the refusal. The port HOLDS the declaration while the decision is out
## (duel_port_m.gd f5736f0 state 0, joey_port_t.gd f5a1f30 step 0) and, on the tick the answer lands, writes the
## chosen zone into the battle register and advances IN THE SAME PASS - which is the part the old redirect got
## wrong: it wrote the register from inside the hook and the engine wrote its own dz back on the next pass, so
## the attack never advanced at all (measured, todo-01M9D6TTQ3MA7BGDWW7FRWP821).
## Keys on state["attack_decision"]: key, asked, open, closed, ticks, target (-1 refuse, 0..4 a zone).
const ATTACK_DECISION_MAX_TICKS := 600

## --- THE GENERIC TRAP OFFER AT AN ATTACK DECLARATION (2026-12-29) -----------------------------------
## The Joey declaration offered exactly two cards by name - Mirror Wall (1099) and Fairy Box (1424) - and never
## asked the defending player about any other set Trap, so every custom Trap whose rule answers an attack
## declaration was dead on that route while the core route offered them all. This is the generic offer: scan the
## defender's set Traps, ask each card's own rule (CustomEffectsTraps.can_activate with ev="attack_declare"), and
## ask the player about every eligible one IN ORDER - declining one must not forfeit the next.
## Keyed on the declaration so the step can be re-entered every tick without asking twice.
static func joey_trap_offer(duel) -> Dictionary:
	return state(duel).get_or_add("joey_trap_offer", {})


static func joey_trap_offer_eligible(duel, def_p: int, atk_p: int, atk_z: int, def_z: int) -> Array:
	var out: Array = []
	var ctx := {"ev": "attack_declare", "event": "attack_declare", "atk_p": atk_p & 1, "atk_z": atk_z, "def_p": def_p & 1, "def_z": def_z}
	for z in range(5, 10):
		var cid: int = zone_id(duel, def_p & 1, z)
		if cid == 0 or is_face_up(duel, def_p & 1, z):
			continue
		if not CustomCardEffects.handles(cid):
			# A NATIVE CARD THE OFFER CAN RUN (2027-01-02). Everything above is a custom card with its own handler
			# and its own can_activate rule; a native id has neither, so it was dropped here and 1056 Mirror Force
			# was never even a candidate on this route (measured 2027-01-02: set in the defender's zone 5, the
			# attack resolved for the full damage with the trap still face down). Mirror Force is admitted on its
			# own printed condition and nothing else is: the attacking monster exists and is in ATTACK POSITION.
			# is_atk_pos is the engine's own test - (u8(zone+6) & 1) == 0, the bit the core's 0x420 arm
			# (duel_port_i.gd:1070) gates on. It is NOT is_face_up, which reads bit 1 and answers a different
			# question; a face-down defence-position monster passes one and fails the other.
			if cid == NATIVE_MIRROR_FORCE and atk_z >= 0 and atk_z < 5 \
					and zone_idx(duel, atk_p & 1, atk_z) != 0 and is_atk_pos(duel, atk_p & 1, atk_z):
				out.append(z)
			elif cid == NATIVE_WABOKU:
				# WABOKU ASKS NOTHING OF THE BOARD (2027-01-02). Its printed timing is "when an attack is
				# declared", and unlike Mirror Force it does not care where the attacker is or what it is: it
				# protects the DEFENDER for the rest of the turn. So the only condition is that a declaration
				# is being resolved, which is where this function is called from.
				out.append(z)
			continue
		if CustomEffectsTraps.can_activate(duel, def_p & 1, cid, LOC_FIELD_ST, z, ctx.duplicate()):
			out.append(z)
	return out


## True = HOLD the declaration step (a question is out). False = nothing to ask, advance as before.
static func joey_trap_offer_step(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> bool:
	var key := "%d:%d:%d:%d:%d" % [turn_number(duel), atk_p & 1, atk_z, def_p & 1, def_z]
	var w: Dictionary = joey_trap_offer(duel)
	if str(w.get("key", "")) != key:
		w.clear()
		w["key"] = key
		w["idx"] = 0
		w["open"] = false
		w["list"] = joey_trap_offer_eligible(duel, def_p, atk_p, atk_z, def_z)
	if bool(w.get("open", false)):
		return true
	var list: Array = w.get("list", [])
	var i: int = int(w.get("idx", 0))
	if i >= list.size():
		return false
	var z: int = int(list[i])
	var cid: int = zone_id(duel, def_p & 1, z)
	w["open"] = true
	var _ad_open: Dictionary = attack_decision(duel)
	_ad_open["asked"] = true
	_ad_open["open"] = true
	var ctx := {"ev": "attack_declare", "event": "attack_declare", "atk_p": atk_p & 1, "atk_z": atk_z, "def_p": def_p & 1, "def_z": def_z}
	var yes := func() -> void:
		# THE ENGINE'S OWN ACTIVATION, NOT A HAND-ROLLED RESOLVE (2026-12-29). The Mirror Wall block two states
		# above this call activates a set Trap by issuing these two commands and letting the engine's chain resolve
		# it; calling the card's resolve directly skipped everything the chain does around it (the link, the trap to
		# the GY, the attack's own state) and left the declaration wandering. Same two calls, same arguments, with
		# this card's zone and the declaration's pair.
		# RECORD THE CHOICE; DO NOT ISSUE THE ACTIVATION HERE. Measured 2026-12-29: issuing the engine's own
		# activation commands from the declaration step does nothing - the trap stays face down and the battle
		# resolves as if it had been declined. The Mirror Wall block issues them from state 2, inside the engine's
		# own dispatch, and that works. So the answer is stored and the state-2 block issues them, which is also
		# the order the engine itself uses.
		# THE CARD RESOLVES HERE (the core's own pattern: resolve_chain_link + send_zone_to_gy inside the
		# answer), and THE PORT'S OWN REFUSAL PATH IS TOLD TO NEGATE: attack_decision_take == -1 makes
		# joey_port_t.gd issue 0x35/0x37 and end the step. Issuing negate_attack from this callback did not stop
		# the battle - the port had already taken its decision in the same pass (measured 2026-12-29, q15/q16).
		var _lp_b: int = get_lp(duel, def_p & 1)
		var _r1: bool = false
		if cid == NATIVE_MIRROR_FORCE:
			# MIRROR FORCE'S OWN RULE, RESTATED (2027-01-02). There is no custom handler to hand this card to, so
			# the offer runs the rule itself, mirroring the core's arm (duel_port_i.gd:1070) clause for clause:
			# every monster the ATTACKING player controls that is in attack position is destroyed, no count, no
			# target choice and no prompt - the engine's arm asks nothing and neither does this. Destruction goes
			# through destroy_zone, the same primitive the 15 custom traps on this route use, so the "cannot be
			# destroyed by Spell/Trap effects" protections are enforced by one reader and not two: destroy_zone
			# checks wildheart_trap_immune/trap_immune_at for a non-battle destruction (custom_duel_ops.gd:4590).
			# The attack is negated by the existing line below, not by this branch: destroying the attacker empties
			# zone_idx(atk_p, atk_z), which is exactly what `_negated` already tests.
			# THE SOURCE HAS TO BE PUSHED, or the protections do not apply: destroy_zone's non-battle gates ask
			# trap_immune_at/wildheart_trap_immune, and both return false unless state["effect_source"] is "trap"
			# (custom_duel_ops.gd:9577-9595). The custom path gets that for free because resolve_chain_link writes
			# the three SRC_KEYS at its top; a native branch that skips resolve_chain_link has to write them itself
			# or "cannot be destroyed by Trap effects" silently stops holding on this route. Same push/pop pair the
			# deferred callbacks use, so the keys cannot leak into a later effect.
			var _mf_src: Dictionary = _src_push(duel, {"effect_source": "trap", "effect_source_p": def_p & 1, "effect_source_id": cid})
			for _mf_slot in range(5):
				if zone_idx(duel, atk_p & 1, _mf_slot) != 0 and is_atk_pos(duel, atk_p & 1, _mf_slot):
					destroy_zone(duel, atk_p & 1, _mf_slot, false)
			_src_pop(duel, _mf_src)
		elif cid == NATIVE_WABOKU:
			# WABOKU'S RULE IS A TURN, AND THE ENGINE'S TWO READERS ALREADY EXIST (2027-01-02). It is not a
			# resolution that touches a card: it protects the DEFENDER for the rest of the turn, so both halves are
			# the turn-scoped flags the custom layer already writes for the cards that print the same sentence
			# (Heroic Challenger - Swordshield 3647, Winged Kuriboh): the player flag no_battle_damage_turn, read
			# by battle_damage (custom_duel_ops.gd:1029) before any LP moves, and the per-zone indest_battle stamp,
			# read by indest_battle_holds (custom_duel_ops.gd:4419) which treats an INT as "this turn only" and a
			# bool as permanent - so stamping the turn number gives exactly the printed duration and nothing
			# outlives the turn. No new flag, no new reader, no change to a shared path.
			set_pflag_net(duel, def_p & 1, "no_battle_damage_turn", turn_number(duel))
			for _wb_z in range(5):
				if zone_idx(duel, def_p & 1, _wb_z) != 0:
					stamp_indest_battle(duel, def_p & 1, _wb_z)
		else:
			_r1 = CustomCardEffects.resolve_chain_link(duel, def_p & 1, cid, LOC_FIELD_ST, z, ctx)
		var _lp_m: int = get_lp(duel, def_p & 1)
		send_zone_to_gy(duel, def_p & 1, z)
		var ad: Dictionary = attack_decision(duel)
		ad["asked"] = true
		ad["open"] = false
		ad["closed"] = true
		# NOT EVERY TRAP NEGATES THE ATTACK (2026-12-29). Refusing unconditionally made every accepted Trap end the
		# declaration, so a card whose job is to REDIRECT it (3075 Staunch Defender) killed the attack instead: the
		# attacker and defender both lived and no damage landed. The card's own resolve is the authority - it sets
		# ctx["negate_attack"] when it negates (2553, 3163) and it leaves the attacker off the field when it destroys
		# it (2631). Anything else lets the declaration continue, which is what the card prints.
		var _negated: bool = bool(ctx.get("negate_attack", false)) or zone_idx(duel, atk_p & 1, atk_z) == 0
		ad["target"] = -1 if _negated else -2
		print("  JOEY_TRAP_YES p%d z%d id=%d resolve=%s lp %d -> %d" % [def_p & 1, z, cid, str(_r1), _lp_b, _lp_m])
		var w2: Dictionary = joey_trap_offer(duel)
		w2["open"] = false
		w2["idx"] = int(w2.get("idx", 0)) + 1
	var no := func() -> void:
		var w2: Dictionary = joey_trap_offer(duel)
		w2["open"] = false
		w2["idx"] = int(w2.get("idx", 0)) + 1
	# DIAGNOSTIC 2026-12-29: does the ENGINE agree this card can activate on a declaration at all? If can_activate
	# is false here, the card refuses at a declaration and the offer was never a question the engine would act on.
	print("  JOEY_TRAP_ELIGIBLE p%d z%d id=%d can_activate=%s" % [def_p & 1, z, cid, str(CustomEffectsTraps.can_activate(duel, def_p & 1, cid, LOC_FIELD_ST, z, ctx))])
	var asked: bool = ask_optional(duel, def_p & 1, lang_text("هل تريد تفعيل الفخ؟", "¿Activar la Trampa?", "Activate the Set Trap?"), yes, no)
	if not asked:
		# NOBODY TO ASK ON THIS ROUTE. ask_optional declines on the Joey engine when duel.custom_prompt is not set
		# (custom_duel_ops.gd _ask_optional_ui: "OPT_DECLINE reason=joey_no_hook") - the game's own duel scene sets
		# that hook (joey_presentation_adapter.gd:105), a bare engine drive does not. Holding here would stall the
		# attack forever, which is worse than the defect: so the offer is recorded as declined and the declaration
		# advances exactly as it did before this change.
		print("  JOEY_TRAP_OFFER id=%d z=%d NOT ASKED (no custom_prompt hook on this drive)" % [cid, z])
		w["open"] = false
		w["idx"] = i + 1
		return false
	return true


static func attack_decision(duel) -> Dictionary:
	return state(duel).get_or_add("attack_decision", {})


## One decision per declaration: called by the port at the top of the declaration step, which is re-entered
## every tick while the declaration holds. `key` is the declaration itself (attacker, source, defender, target),
## so a held declaration keeps the window it opened and a NEW declaration gets a fresh one.
static func attack_decision_begin(duel, key: String = "") -> void:
	var w: Dictionary = attack_decision(duel)
	if key != "" and str(w.get("key", "")) == key:
		return
	w.clear()
	w["key"] = key
	w["asked"] = false
	w["open"] = false
	w["closed"] = false
	w["ticks"] = 0


## True when the caller should apply its own default (nobody was asked and nobody will be). False while the
## question is open and false once the answer is in - a held declaration re-runs the hook every tick, and
## without this a card's fallback would fire on top of the answer the player just gave.
static func attack_decision_default(duel) -> bool:
	return not bool(attack_decision(duel).get("asked", false))


## Ask the defending side's controller which monster it is attacked. `zones` are the legal defender zones.
## True when the question was opened or queued (the caller must not apply its default); false when this
## declaration already asked, the answer is in, or nobody can be asked here.
static func attack_decision_ask(duel, def_p: int, atk_p: int, atk_z: int, def_z: int, zones: Array, text: String) -> bool:
	var w: Dictionary = attack_decision(duel)
	if bool(w.get("asked", false)) or bool(w.get("closed", false)):
		return false
	var labels: Array = []
	var tokens: Array = []
	for z in zones:
		var zz: int = int(z)
		if zz < 0 or zz >= 5 or zone_idx(duel, def_p, zz) == 0:
			continue
		labels.append(display_name(duel, zone_id(duel, def_p, zz)))
		tokens.append(zz)
	if labels.is_empty():
		return false
	w["asked"] = true
	var on_pick := func(z: int) -> void:
		w["open"] = false
		w["closed"] = true
		w["target"] = int(z)
	var on_none := func() -> void:
		# Closing the window without a row IS the refusal: the attack does not resolve.
		w["open"] = false
		w["closed"] = true
		w["target"] = -1
	var _pt_ok: bool = ask_pick(duel, def_p, text, labels, tokens, on_pick, 0, true)
	if not _pt_ok:
		w["asked"] = false
		return false
	# ARMED ONLY IF THE ANSWER IS STILL OUTSTANDING. A CPU seat answers a pick synchronously
	# (_cpu_seat_answers_pick -> on_pick -> closed=true, target=zone), so by the time ask_pick returns TRUE the
	# decision is already closed. Arming `open` here anyway made attack_decision_hold hold a decision that had
	# already been answered, and the declaration froze for ATTACK_DECISION_MAX_TICKS (600 frames) before going
	# ahead unchanged - measured on 2713 Patrician, a CPU-held Patrician stalling every attack declared into it:
	# ask_pick returned true with open=false closed=true target=0, and the hold then counted ticks 1..10 with
	# nothing outstanding. patrician_2713_cpu_attack.json is the cell (both monsters survive before this change,
	# both are destroyed by the resolved battle after it).
	if not bool(w.get("closed", false)):
		w["open"] = true
	return true


## The hold the port reads, once per tick. True while the declaration waits for the decision.
static func attack_decision_hold(duel) -> bool:
	var w: Dictionary = attack_decision(duel)
	if not bool(w.get("open", false)):
		return false
	w["ticks"] = int(w.get("ticks", 0)) + 1
	if int(w["ticks"]) > ATTACK_DECISION_MAX_TICKS:
		w["open"] = false
		w["closed"] = true
		w["target"] = -2
		print("  ATTACK DECISION timed out after %d frames: the declaration goes ahead unchanged" % int(w["ticks"]))
		return false
	return true


## The decision, once. -2 = nothing taken (go ahead as declared), -1 = refuse, 0..4 = the chosen zone.
static func attack_decision_take(duel) -> int:
	var w: Dictionary = attack_decision(duel)
	if not bool(w.get("closed", false)):
		return -2
	var t: int = int(w.get("target", -2))
	w.erase("target")
	return t


## The legal defender zones for a declaration: the ones can_attack_target accepts. Used by the declaration
## interception so a restricted target is not offered to the player as a legal answer.
static func legal_attack_targets(duel, atk_p: int, atk_z: int, def_p: int) -> Array:
	var out: Array = []
	for z in 5:
		if zone_idx(duel, def_p, z) == 0:
			continue
		if CustomCardEffects.can_attack_target(duel, atk_p, atk_z, def_p, z):
			out.append(z)
	return out


## The hold the port reads, once per tick. True while the window waits for its answer. A question nobody
## answers must not freeze the battle, so the window closes with the default after DAMAGE_WINDOW_MAX_TICKS.
static func damage_window_hold(duel) -> bool:
	var w: Dictionary = damage_window(duel)
	if not bool(w.get("open", false)):
		return false
	w["ticks"] = int(w.get("ticks", 0)) + 1
	if int(w["ticks"]) > DAMAGE_WINDOW_MAX_TICKS:
		w["open"] = false
		w["closed"] = true
		print("  DAMAGE WINDOW timed out after %d frames: the step resumes with the default" % int(w["ticks"]))
		return false
	return true


## Guardian Slime (2588): al recibir dano de batalla o de efecto puede Invocarse a si mismo
## desde la mano (una vez por turno, ranura 2 para no compartir limite con sus otros efectos).
static func _guardian_slime_after_damage(duel, p: int) -> void:
	p &= 1
	if not can_opt(duel, p, 2588, 2):
		return
	if free_monster_zone(duel, p) < 0:
		return
	if find_pile_index_by_id(duel, p, LOC_HAND, 2588) < 0:
		return
	var body := func() -> void:
		if not can_opt(duel, p, 2588, 2):
			return
		var hi := find_pile_index_by_id(duel, p, LOC_HAND, 2588)
		if hi < 0 or free_monster_zone(duel, p) < 0:
			return
		mark_opt(duel, p, 2588, 2)
		# The card names no position, so the player is asked which one it arrives in (2026-12-24).
		summon_position_or_default(duel, p, func(dp: bool) -> void:
			var hi2: int = find_pile_index_by_id(duel, p, LOC_HAND, 2588)
			if hi2 >= 0:
				special_summon_from_pile(duel, p, LOC_HAND, hi2, p, true, dp))
	optional_effect(duel, p, 2588, body)


## Millennium Seeker (2612) effect 1 (c05130393): after taking 1000+ battle or effect damage, Special Summon it from the hand (once per turn, slot 0).
static func _seeker_after_damage(duel, p: int, amount: int) -> void:
	p &= 1
	if amount < 1000 or not can_hopt(duel, p, 2612) or free_monster_zone(duel, p) < 0:
		return
	if find_pile_index_by_id(duel, p, LOC_HAND, 2612) < 0:
		return
	var body := func() -> void:
		var hi := find_pile_index_by_id(duel, p, LOC_HAND, 2612)
		if hi < 0 or free_monster_zone(duel, p) < 0 or not can_hopt(duel, p, 2612):
			return
		mark_hopt(duel, p, 2612)
		special_summon_from_pile(duel, p, LOC_HAND, hi, p, true, false)
	optional_effect(duel, p, 2612, body)


## True when p controls a face-up monster whose EFFECT id is `cid` - the zone's own id resolved through the copy
## binding, so a 3243 Dark Panther or 3502 Hermos holding a copy of `cid` answers yes. The binding is a property of
## the CARD, not of the call site, so every reader that asks "is card X on that side" asks it through here
## (2026-12-11: the attack-target arms were re-cut one by one and this is the shape they all took).
static func has_effect_id(duel, p: int, cid: int) -> bool:
	return effect_id_zone(duel, p, cid) >= 0


## The zone index of the first face-up monster p controls whose EFFECT id is `cid`, or -1. See has_effect_id.
static func effect_id_zone(duel, p: int, cid: int) -> int:
	p &= 1
	for z in 5:
		if zone_idx(duel, p, z) != 0 and is_face_up(duel, p, z) \
				and CustomLegendary.copied_effect_cid(duel, p, zone_id(duel, p, z), LOC_FIELD_MONSTER, z) == cid:
			return z
	return -1


## Egyptian God Slime (2554): zona del God Slime boca arriba que controla `p`, o -1.
static func _god_slime_zone(duel, p: int) -> int:
	p &= 1
	for z in 5:
		var idx = zone_idx(duel, p, z)
		# The clause is the card's, so it is the COPIED card's when the zone holds a copy binding: a 3243/3502
		# copying 2554 IS the clause's subject. Measured before this line (E2554-1, H3502-1): the neighbour was
		# attacked while a live copy of 2554 stood on the field.
		if idx != 0 and is_face_up(duel, p, z) \
				and CustomLegendary.copied_effect_cid(duel, p, zone_id(duel, p, z), LOC_FIELD_MONSTER, z) == 2554:
			return z
	return -1


## Wedju Temple (2680) boca arriba en la Zona de Magias/Trampas de `p`.
static func _has_wedju_temple(duel, p: int) -> bool:
	p &= 1
	for z in range(5, 11): # Wedju Temple is a Field Spell: its zone is 10
		var idx = zone_idx(duel, p, z)
		if idx != 0 and raw_id(duel, idx) == 2680 and is_face_up(duel, p, z):
			return true
	return false


static func heal(duel, p: int, amount: int) -> int:
	p &= 1
	if amount <= 0:
		return 0
	var opp = 1 - p
	# Bad Reaction to Simochi (2734): LP gain of the controller's opponent becomes damage
	if has_faceup_id(duel, opp, 2734):
		return damage(duel, p, amount, false)
	if is_joey(duel):
		duel.f5787f0(p, mini(amount, 0xffff))
	else:
		var before = get_lp(duel, p)
		set_lp(duel, p, before + amount)
		if duel.has_method("present"):
			duel.present("lp_total", {"p": p, "from": before, "to": get_lp(duel, p), "amount": amount, "native_silent": false})
	return amount


static func pay_lp(duel, p: int, amount: int) -> bool:
	p &= 1
	if amount <= 0:
		return true
	var cur = get_lp(duel, p)
	if cur <= amount and amount > 0:
		if cur < amount:
			return false
	if is_joey(duel):
		duel.f5784e0(p, mini(amount, 0xffff))
	else:
		var after = maxi(0, cur - amount)
		set_lp(duel, p, after)
		if duel.has_method("present"):
			duel.present("lp_total", {"p": p, "from": cur, "to": after, "amount": -amount, "native_silent": false})
	record_lp_paid(duel, p, amount)
	return true


static func can_pay_lp(duel, p: int, amount: int) -> bool:
	return get_lp(duel, p) > amount or (amount == 0)


static func pflags(duel, p: int) -> Dictionary:
	var st = state(duel)
	var pf: Dictionary = st["player_flags"]
	if not pf.has(p & 1):
		pf[p & 1] = {}
	return pf[p & 1]


static func zflags(duel, p: int, z: int) -> Dictionary:
	var st = state(duel)
	var k = "%d:%d" % [p & 1, z]
	if not st["zone_flags"].has(k):
		st["zone_flags"][k] = {}
	return st["zone_flags"][k]

## "but banish it when it leaves the field": true when the copy in zone (p, z) must go to the banish pile instead of
## the Graveyard. Read by the engine's 0x79 handler (duel_port_a.gd f4052b0), which is the one site every destruction
## route passes through: native effect destruction (f54e250 -> f54de00), custom destroy_zone (-> f54de00) and battle
## (f54cf50 -> 0x7a -> that handler's resolution). Armed by whichever effect put the copy on the field, on that copy's
## own zone, so a flag can never outlive the copy: move_zone_state carries zone flags with the card, and the zone key
## is cleared when the zone empties.
## Armed per (player, card id) by whichever effect put that copy on the field, consumed by that copy's removal. A zone
## flag cannot carry this: the engine ISSUES its removal message (0x79) and the caller clears the zone state
## (clear_zone_state at custom_duel_ops.gd:2657 and duel_port_e.gd:144) before the queue drains, so by the time the
## 0x79 handler runs the zone's flags are already gone - measured on 3709, where the handler saw
## {"spell_immune": false} for a zone that carried banish_on_leave two frames earlier.
static func arm_banish_on_leave(duel, p: int, cid: int) -> void:
	var st = state(duel)
	var tbl: Dictionary = st.get("bol_armed", {})
	var k := "%d:%d" % [p & 1, cid]
	tbl[k] = int(tbl.get(k, 0)) + 1
	st["bol_armed"] = tbl


## Same question asked of a raw entry address, for the write itself (duel_prims.gd f544300). Battle reaches the pile
## through f4054b0 and never through f4052b0, so the diversion cannot live only in the 0x79 handler.
static func banishes_on_leave_entry(duel, entry_addr: int) -> bool:
	var entry: int = duel.m.u32(entry_addr)
	if (entry & 0xfff) == 0:
		return false
	return _consume_bol(duel, (entry >> 12) & 1, raw_id(duel, entry & 0xfff))


static func _consume_bol(duel, p: int, cid: int) -> bool:
	var st = state(duel)
	var tbl: Dictionary = st.get("bol_armed", {})
	var k := "%d:%d" % [p & 1, cid]
	var n := int(tbl.get(k, 0))
	if n <= 0:
		return false
	tbl[k] = n - 1
	st["bol_armed"] = tbl
	return true


static func banishes_on_leave(duel, p: int, z: int) -> bool:
	var idx = zone_idx(duel, p, z)
	if idx == 0:
		return false
	return _consume_bol(duel, p, raw_id(duel, idx))


## El estado personalizado de un monstruo (ATK/DEF, banderas, contadores, trampa-monstruo) se guarda por "p:z".
## Si el motor lo cambia de zona (control), el estado viaja con el: se mueve la clave y el destino queda sin estado previo.
static func move_zone_state(duel, fp: int, fz: int, tp: int, tz: int) -> void:
	var st = state(duel)
	var ks: String = "%d:%d" % [fp & 1, fz]
	var kd: String = "%d:%d" % [tp & 1, tz]
	if ks == kd:
		return
	for tbl in ["temp_atk", "temp_def", "perm_atk", "perm_def", "set_atk", "set_def", "zone_flags", "trap_monsters", "crystal_spells"]:
		var d: Dictionary = st.get(tbl, {})
		d.erase(kd)
		if d.has(ks):
			d[kd] = d[ks]
			d.erase(ks)
	var cn: Dictionary = st.get("counters", {})
	for ck in cn.keys():
		if str(ck).begins_with(kd + ":"):
			cn.erase(ck)
	for ck in cn.keys():
		if str(ck).begins_with(ks + ":"):
			cn[kd + str(ck).substr(ks.length())] = cn[ck]
			cn.erase(ck)
	for ek in st.get("equip_links", {}).keys():
		var link: Dictionary = st["equip_links"][ek]
		if int(link.get("target_p", -1)) == (fp & 1) and int(link.get("target_z", -1)) == fz:
			link["target_p"] = tp & 1
			link["target_z"] = tz


## El estado por zona es de la carta que la ocupa. Cuando una zona queda vacia (destruccion nativa,
## rebote, tributo...) ese estado no debe heredarlo la siguiente carta: se barre aqui. Llamado desde
## on_destroyed y on_continuous_enforce; los caminos que vacian la zona antes del aviso quedan
## cubiertos por el barrido, y el que avisa antes de vaciar (f54de00) limpia a mano tras f54ca50.
static func sweep_empty_zone_state(duel) -> void:
	# Drains the deferred after-destroy placements (Crystal Beast) once the destroyed card has reached the Graveyard.
	# The engine lands it after the port returns, so a per-tick drain is the only reliable moment on the effect route.
	process_pending_gy_banish(duel)
	var st = state(duel)
	var keys := {}
	for tbl in ["temp_atk", "temp_def", "perm_atk", "perm_def", "set_atk", "set_def", "zone_flags", "trap_monsters", "crystal_spells"]:
		var d: Dictionary = st.get(tbl, {})
		for k in d.keys():
			keys[str(k)] = true
	for ck in st.get("counters", {}).keys():
		var cs := str(ck)
		var first := cs.find(":")
		var second := cs.find(":", first + 1)
		if first > 0 and second > first:
			keys[cs.substr(0, second)] = true
	for k in keys.keys():
		var parts := str(k).split(":")
		if parts.size() != 2:
			continue
		var pp: int = int(parts[0]) & 1
		var zz: int = int(parts[1])
		if zz >= 0 and zz < 11 and zone_idx(duel, pp, zz) == 0:
			# a Token whose summon command is still queued owns the zone (reserve_free_monster_zone): keep the stats and flags
			# spawn_token / the Token's card just set (Ojama Trio, Multiplication of Ants), or the Token would lose them
			var tk_wait: Dictionary = duel.get_meta("pending_token_zones", {})
			if zz < 5 and tk_wait.has(pp * 5 + zz) and Time.get_ticks_msec() - int(tk_wait[pp * 5 + zz]) <= 1500:
				continue
			clear_zone_state(duel, pp, zz)


## Snatch Steal (1068) is resolved by the engine (equip tag + native control), so no custom effect ever created its equip link and the
## custom equip layer (equip_links, op 9 to the peer, the leave-field branch) never knew the equip existed. Called from the engine's
## equip routine f54e730 once it has issued the equip command; records the same link the custom equips record.
static func note_native_control_equip(duel, eq_p: int, eq_z: int, tgt_p: int, tgt_z: int) -> void:
	if is_joey(duel) or eq_z < 5 or tgt_z < 0 or tgt_z > 4:
		return
	if zone_id(duel, eq_p & 1, eq_z) != 1068:
		return
	var key := "%d:%d" % [eq_p & 1, eq_z]
	var old: Dictionary = state(duel)["equip_links"].get(key, {})
	if int(old.get("target_p", -1)) == (tgt_p & 1) and int(old.get("target_z", -1)) == tgt_z and int(old.get("card_id", 0)) == 1068:
		return
	link_equip(duel, eq_p, eq_z, tgt_p, tgt_z, true)


static func clear_zone_state(duel, p: int, z: int) -> void:
	var st = state(duel)
	var k = "%d:%d" % [p & 1, z]
	st["temp_atk"].erase(k)
	st["temp_def"].erase(k)
	st["perm_atk"].erase(k)
	st["perm_def"].erase(k)
	st["set_atk"].erase(k)
	st["set_def"].erase(k)
	st["zone_flags"].erase(k)
	st["trap_monsters"].erase(k)
	st["crystal_spells"].erase(k)
	# The fusion record of the copy that just left: same key space as fusion_key, so a different card arriving in
	# this zone can never read the previous occupant's materials.
	for fk in ["fused_ids", "fused_count", "fused_normal", "knight_bonus", "fused_light"]:
		if st.has(fk) and st[fk] is Dictionary:
			(st[fk] as Dictionary).erase(k)
	for ck in st["counters"].keys():
		if str(ck).begins_with(k + ":"):
			st["counters"].erase(ck)
	for ek in st["equip_links"].keys():
		var link: Dictionary = st["equip_links"][ek]
		if (int(link.get("target_p", -1)) == (p & 1) and int(link.get("target_z", -1)) == z) or ek == k:
			if ek == k:
				_clear_equip_flags(duel, int(link.get("card_id", 0)), int(link.get("target_p", -1)), int(link.get("target_z", -1)))
			# Morale Boost (3076): al salir del campo una Magia de Equipo, su controlador recibe 1000.
			if ek == k and bool(link.get("equip_spell", false)):
				var eq_parts: PackedStringArray = str(ek).split(":")
				if eq_parts.size() >= 1:
					var eq_owner := int(eq_parts[0]) & 1
					for _mb in morale_boost_count(duel):
						damage(duel, eq_owner, 1000)
			# Battle-Scarred (3077): la Trampa y el monstruo que eligio se destruyen mutuamente.
			if int(link.get("card_id", 0)) == 3077:
				var bs_parts: PackedStringArray = str(ek).split(":")
				var bs_eq_p: int = (int(bs_parts[0]) & 1) if bs_parts.size() >= 1 else -1
				var bs_eq_z: int = int(bs_parts[1]) if bs_parts.size() >= 2 else -1
				var bs_tp: int = int(link.get("target_p", -1))
				var bs_tz: int = int(link.get("target_z", -1))
				st["equip_links"].erase(ek)
				if ek == k:
					if bs_tz >= 0 and zone_idx(duel, bs_tp, bs_tz) != 0:
						destroy_zone(duel, bs_tp, bs_tz)
				elif bs_eq_z >= 0 and zone_idx(duel, bs_eq_p, bs_eq_z) != 0:
					destroy_zone(duel, bs_eq_p, bs_eq_z)
				continue
			# Falling Down (3017): "Take control of it" is tied to the Equip. When this card leaves the field the monster goes back to the
			# opponent it was taken from (the link target is the stolen monster, now on the equip controller's side).
			if ek == k and int(link.get("card_id", 0)) == 3017:
				var fd_tp: int = int(link.get("target_p", -1))
				var fd_tz: int = int(link.get("target_z", -1))
				st["equip_links"].erase(ek)
				if fd_tp >= 0 and fd_tz >= 0 and fd_tz < 5 and zone_idx(duel, fd_tp, fd_tz) != 0:
					change_control(duel, fd_tp, fd_tz, 1 - fd_tp, false)
				continue
			# Snatch Steal (1068): same shape as Falling Down above - the control is tied to the Equip, so when it
			# leaves the field the stolen monster goes back to the side it was taken from. The link target IS the
			# monster (its zone on the equip controller's side), so this returns that monster and no other: a
			# replacement that took the zone later is a different card and the zone check below refuses it.
			# Measured 2026-12-18: without this arm, destroying Snatch Steal left the monster on the activator's
			# field for good.
			if ek == k and int(link.get("card_id", 0)) == 1068:
				var ss_tp: int = int(link.get("target_p", -1))
				var ss_tz: int = int(link.get("target_z", -1))
				st["equip_links"].erase(ek)
				if ss_tp >= 0 and ss_tz >= 0 and ss_tz < 5 and zone_idx(duel, ss_tp, ss_tz) != 0:
					change_control(duel, ss_tp, ss_tz, 1 - ss_tp, false)
				continue
			# Big Bang Shot (2950): when this card leaves the field, banish the equipped monster.
			if ek == k and int(link.get("card_id", 0)) == 2950:
				var bb_tp: int = int(link.get("target_p", -1))
				var bb_tz: int = int(link.get("target_z", -1))
				st["equip_links"].erase(ek)
				if bb_tp >= 0 and bb_tz >= 0 and bb_tz < 5 and zone_idx(duel, bb_tp, bb_tz) != 0:
					banish_zone(duel, bb_tp, bb_tz)
				continue
			st["equip_links"].erase(ek)


## apply_equip_flags writes per-zone flags on the equipped monster. When the equip card leaves the field the link is
## erased, so the flags must go too (Nightmare Wheel left its target unable to attack or change position for good).
static func _clear_equip_flags(duel, cid: int, tgt_p: int, tgt_z: int) -> void:
	if tgt_p < 0 or tgt_z < 0 or tgt_z >= 5:
		return
	var tzf: Dictionary = state(duel)["zone_flags"].get("%d:%d" % [tgt_p & 1, tgt_z], {})
	if tzf.is_empty():
		return
	match cid:
		2852:
			tzf.erase("cannot_attack")
			tzf.erase("cannot_pos")
		2950:
			tzf.erase("pierce")
		3008, 2676:
			tzf.erase("max_attacks")
		3082:
			tzf.erase("direct_atk")
		2756:
			tzf.erase("indest_battle")
			tzf.erase("indest_targeted")


# --- Card & Prop Queries -------------------------------------------------------------------------

static func raw_id(duel, idx: int) -> int:
	idx &= 0xfff
	if idx == 0:
		return 0
	return duel.cards.id_of(idx) & 0xffff


static func card_idx(duel, cid: int) -> int:
	return duel.cards.index_of(cid & 0xffff)


static func prop_of(duel, idx: int) -> int:
	idx &= 0xfff
	if idx == 0:
		return 0
	return duel.cards.prop(idx)


static func ctype(duel, idx: int) -> int:
	return (prop_of(duel, idx) >> 20) & 0x1f


static func csub(duel, idx: int) -> int:
	return (prop_of(duel, idx) >> 17) & 7


## Estado trampa-monstruo ("<p>:<z>") de la zona que ahora mismo tiene la carta idx, o {} si no es
## una trampa convertida en monstruo (Metal Reflect Slime...). La carta sigue siendo Trampa, pero en
## el campo tambien cuenta como monstruo con el tipo/atributo/nivel del estado.
static func trap_monster_at(duel, idx: int) -> Dictionary:
	if idx == 0:
		return {}
	var tm_all: Dictionary = state(duel).get("trap_monsters", {})
	for k in tm_all.keys():
		var parts := str(k).split(":")
		if parts.size() == 2 and zone_idx(duel, int(parts[0]) & 1, int(parts[1])) == idx:
			return tm_all[k]
	return {}


## Dark Sanctuary (3610, c04341489) + Destiny Board (1528) + Spirit Message "I","N","A","L" (1541-1544).
const DSANCT_ID := 3610
const DESTINY_BOARD_ID := 1528
const SPIRIT_MESSAGE_FIRST := 1541


## Player p controls a face-up Dark Sanctuary.
static func sanct_active(duel, p: int) -> bool:
	return has_faceup_id(duel, p & 1, DSANCT_ID)


## The card in (p, z) is a Spirit Message that Dark Sanctuary Special Summoned as a Normal Monster
## (a Spell kept in the Monster Zone through the trap_monsters state, "sanct" mark).
static func is_spirit_monster(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	var tm: Variant = state(duel).get("trap_monsters", {}).get("%d:%d" % [p & 1, z], null)
	return tm is Dictionary and bool((tm as Dictionary).get("sanct", false)) and zone_idx(duel, p, z) != 0

## The card in (p, z) is a MONSTER placed in a Spell/Trap zone as a Continuous Spell (Crystal Beasts), read from the
## "crystal_spells" mark and NOT from the card row. is_spell() is a row test (ctype == 0x16), so a monster sitting in
## an S/T zone answers false there - the right answer for the 45 callers that ask what a card PRINTS from a pile, and
## the wrong one for a "destroy 1 face-up Spell" clause. This is the mirror of is_spirit_monster above, in the other
## direction: that one is a Spell living in the Monster Zone (Dark Sanctuary's Spirit Messages), this one is a monster
## living in the Spell/Trap Zone. Both read a per-zone mark; neither widens is_spell.
static func is_continuous_spell_in_st(duel, p: int, z: int) -> bool:
	if z < 5 or z > 9:
		return false
	if zone_idx(duel, p & 1, z) == 0:
		return false
	var cs: Variant = state(duel).get("crystal_spells", {}).get("%d:%d" % [p & 1, z], null)
	return cs is Dictionary and bool((cs as Dictionary).get("continuous_spell", false))


## THE ONE WRITER of the "crystal_spells" mark. Every route that places a Crystal Beast in a Spell/Trap zone as a
## Continuous Spell ends here: place_as_continuous_spell below for the monster-zone route, and the pile route (a card
## placed out of the Graveyard) calls set_st_from_pile and then this, because set_st_from_pile is generic and must not
## mark every Spell it places. If a new placement route appears, it calls THIS - not a copy of it.
static func mark_continuous_spell(duel, p: int, z: int, src_z := -1) -> void:
	p &= 1
	if z < 5 or z > 9:
		return
	var idx: int = zone_idx(duel, p, z)
	if idx == 0:
		return
	state(duel).get_or_add("crystal_spells", {})["%d:%d" % [p, z]] = {
		"card_id": raw_id(duel, idx), "src_z": src_z, "continuous_spell": true,
	}



## Monster Zone holding the Spirit Message card_id as a Dark Sanctuary monster (face-up), or -1. Destiny Board's
## FINAL check counts these as on the field.
static func spirit_monster_zone(duel, p: int, card_id: int) -> int:
	for z in 5:
		if is_spirit_monster(duel, p, z) and is_face_up(duel, p, z) and zone_id(duel, p, z) == card_id:
			return z
	return -1


## "Unaffected by card effects, except Destiny Board": true while a card effect other than Destiny Board
## resolves (custom resolution: effect_source_p is set) against that Spirit Message monster.
static func sanct_card_immune(duel, p: int, z: int) -> bool:
	if not is_spirit_monster(duel, p, z):
		return false
	# The immunity is Dark Sanctuary's own continuous effect, not a property the sanct mark confers. The mark says
	# this letter was Special Summoned as a monster, and it stays on the zone after Sanctuary leaves, so without this
	# test the immunity follows the mark instead of the card and outlives the card that grants it.
	# MEASURED 2026-12-07: the sanct-marked 1541 survives a custom Spell destroy with no Sanctuary on the field
	# before this line and is destroyed after it (sanct_neg.json, SANCT-PROOF cell).
	if not sanct_active(duel, p):
		return false
	var st: Dictionary = state(duel)
	if int(st.get("effect_source_p", -1)) < 0:
		return false
	var rc: Variant = st.get("resolving_card", {})
	return not (rc is Dictionary and int((rc as Dictionary).get("cid", 0)) == DESTINY_BOARD_ID)


## Destiny Board is about to place a Spirit Message (stage 0..3 = I, N, A, L): if the placer controls a face-up
## Dark Sanctuary and a Monster Zone and a Spell/Trap Zone are free (the card takes the S/T slot for the instant
## it is placed, as the original does), Special Summon it as a Normal Monster instead. Returns true when the
## replacement took over (the caller must then not place the card itself).
static func sanct_replace_placement(duel, p: int, stage: int, z: int, free: int, redo: Callable, on_take := Callable()) -> bool:
	p &= 1
	if not sanct_active(duel, p) or free_monster_zone(duel, p) < 0 or free_st_zone(duel, p) < 0:
		return false
	var cid: int = SPIRIT_MESSAGE_FIRST + stage
	var loc: int = LOC_DECK
	var i: int = find_pile_index_by_id(duel, p, LOC_DECK, cid)
	if i < 0:
		loc = LOC_HAND
		i = find_pile_index_by_id(duel, p, LOC_HAND, cid)
	if i < 0:
		return false
	var flag: int = 0x8000 if p != 0 else 0
	var run := func() -> void:
		var mz: int = sanct_summon_from_pile(duel, p, loc, i)
		if mz < 0:
			return
		_engine_cmd(duel, flag | 0x8b, z, 1, 0)
		_engine_cmd(duel, flag | 0xe5, stage + 1, free, 0)
		if on_take.is_valid():
			on_take.call()
	if not ask_or_queue(duel, p, func() -> bool: return ask_optional(duel, p, lang_text("الملاذ المظلم: استدعاء رسالة الروح كوحش عادي بدلاً من وضعها؟", "Santuario Oscuro: ¿Invocar el Mensaje Espiritual como monstruo normal en vez de colocarlo?", "Dark Sanctuary: Special Summon the Spirit Message as a Normal Monster instead of placing it?"), run, redo)):
		run.call()
	return true


## One engine command (Core issue / Joey FUN_005b9170).
static func _engine_cmd(duel, op: int, a: int, b: int, c: int) -> void:
	if is_joey(duel):
		duel.f5b9170(op, a, b, c)
	else:
		duel.issue(op, a, b, c)


## Moves a Spirit Message from the pile to a Monster Zone as Fiend/DARK/Level 1/ATK 0/DEF 0 and marks it.
static func sanct_summon_from_pile(duel, p: int, loc: int, i: int) -> int:
	p &= 1
	var tz: int = set_st_from_pile(duel, p, loc, i, p, true)
	if tz < 0:
		return -1
	var mz: int = activate_trap_as_monster(duel, p, tz, 0, 0, 3, 2, 1, false)
	if mz >= 0:
		state(duel)["trap_monsters"]["%d:%d" % [p, mz]]["sanct"] = true
	return mz


static func is_monster(duel, idx: int) -> bool:
	var t = ctype(duel, idx)
	return idx > 0 and (t > 0 and t < 0x15 or t == 0x18 or not trap_monster_at(duel, idx).is_empty())


## "1 "Change" Quick-Play Spell Card": both halves read from the card row, the same source _is_normal_spell_row uses -
## the printed ENGLISH name for "Change", and CardDB.card_subcategory for "quickplay". A name test alone would take
## Change of Heart (Normal Spell) and 3173 Change of Hero - Reflector Ray (a Trap), so the subtype test is the half that
## makes this the printed category and not a guess from a word. A missing row answers false: an unreadable card is
## never offered. LIFTED out of custom_effects_monsters_1 so Masked HERO Anki 3248 and Elemental HERO Shadow Mist 3187
## read ONE predicate: two copies that must agree is the shape that drifts.
static func is_change_quickplay_idx(duel, idx: int) -> bool:
	if not is_spell(duel, idx):
		return false
	if not name_matches(duel, idx, "change"):
		return false
	if Engine.get_main_loop() != null:
		var root = Engine.get_main_loop().get("root") as Node
		var db = root.get_node_or_null("CardDB") if root != null else null
		if db != null and db.has_method("by_id") and db.has_method("card_subcategory"):
			var row: Dictionary = db.by_id(raw_id(duel, idx))
			if row.is_empty():
				return false
			if str(row.get("category", "")) != "spell":
				return false
			return str(db.call("card_subcategory", row)) == "quickplay"
	return false


static func is_spell(duel, idx: int) -> bool:
	return idx > 0 and ctype(duel, idx) == 0x16


static func is_trap(duel, idx: int) -> bool:
	return idx > 0 and ctype(duel, idx) == 0x15


static func is_extra_deck_monster(duel, idx: int) -> bool:
	if not is_monster(duel, idx):
		return false
	return ((prop_of(duel, idx) >> 18) & 3) == 2


static func is_ritual_monster(duel, idx: int) -> bool:
	if not is_monster(duel, idx):
		return false
	var cid = raw_id(duel, idx)
	if cid in [2526, 2966, 3046, 3071, 3084, 3129]:
		return true
	return ((prop_of(duel, idx) >> 18) & 3) == 3


## "Effect Monster" IS THE PRINTED RULE, NOT THE POOL'S FLAG VALUE (2026-12-27). The pool stores a four-way class
## at prop >> 18 & 3: 0 Normal, 1 Effect, 2 Fusion, 3 Ritual. A Fusion Monster IS an Effect Monster unless it is a
## Normal Fusion, and a Ritual Monster is one too, so the printed phrase is "any monster that is not a Normal
## Monster" - the reading CustomEffectsMonsters2._is_effect_monster already had (:7893) while this one answered
## class == 1. Two implementations of one printed phrase is how a defect hides: Forbidden Droplet (4015) could not
## target, halve, or even be activated against an opponent whose only Effect Monster was a Fusion body, because its
## gate is _fd_opp_effect_monsters() > 0 and that count read this function. MEASURED before the change on
## WIP-4015-effectmonster.json: the Fusion body stayed at 3000, the card was never activated, no picker opened.
## The extra-card material specs (SPEC_EFFECT, SPEC_DARK_EFFECT, SPEC_LV4_EFFECT) still read class == 1 on purpose
## and are a separate row: they are written narrow in extra_card_effects.gd and widening them changes what four
## recipes accept.
## THE EXCEPTIONS, NAMED RATHER THAN DERIVED (2026-12-27). The printed rule is "any monster that is not a Normal
## Monster", but the pool's class bits cannot say "has an effect": two class-2/3 monsters are not Effect Monsters, and
## no field in their rows separates them from 2539 Cyber End Dragon or 3310 Rainbow Neos, which are. So they are
## listed here with their own evidence instead of being inferred by a rule:
##   2694 Black Skull Dragon (class 2): its text is the material line plus the Archfiend clause, no effect sentence;
##        classifications is [] and no other field carries the distinction.
##   3129 Black Luster Soldier (class 3): classifications is ['normal'], and its text says only that it can be Ritual
##        Summoned with "Black Luster Ritual" - a summoning condition, not an effect.
## A LIST AND NOT A PREDICATE, deliberately: nine further class-2/3 monsters carry no ['effect'] label yet print
## effects (2519, 2539, 2546, 2664, 3278, 3280, 3281, 3310, 3666), so any label-only or text-only rule would break
## them. tests/prop_gate.gd walks the pool and fails if a class-2/3 monster is neither labelled 'effect' nor named in
## one of its two lists, so a new card shows up as a red instead of silently becoming an Effect Monster.
const NON_EFFECT_EXTRA_DECK_IDS := [2694, 3129]


## ONE READER FOR "IS THIS AN EFFECT MONSTER", shared by the card effects and the fusion recipes (2026-12-27). The
## recipe arm (extra_card_effects.gd SPEC_EFFECT) and this function disagreed once already - class == 1 there, the
## printed rule here - and that drift is how 0022 over-accepted two cards and 0023 was needed. Both now ask
## is_effect_card, so they cannot disagree again. Class bits: 0 normal, 1 effect, 2 fusion, 3 ritual; the printed
## rule is "not a Normal Monster", minus the two named exceptions above.
## THIS READER DOES NOT CHECK THAT THE CARD IS A MONSTER, AND THAT IS A NAMED FRAGILITY RATHER THAN AN OVERSIGHT
## (census 2026-12-27). A Spell or Trap carries a nonzero class in its prop too: 146 of the pool's 360 non-monster
## rows have class 1/2/3 with level 0, so every one of them answers TRUE here. The three recipe arms that ask this
## reader are safe, and they are safe in three different ways, which is the history worth keeping:
##   SPEC_EFFECT sits inside the SPEC_DRAGON..SPEC_WATER_LV10 block of spec_match, whose first statement returns 0
##     for anything whose race is not a monster's. It has never carried a race test of its own and does not need one
##     THERE - move that arm out of the block and the hole opens with nothing to catch it.
##   SPEC_LV4_EFFECT and SPEC_DARK_EFFECT used to read class == 1, which refused every Ritual and Fusion monster the
##     printed rule calls an Effect Monster (3258 and 3262 were dead for exactly that reason). Both now ask this reader
##     AND carry their own race test, because without it a Spell in hand would fill a "Level 4 or lower Effect
##     Monster" slot: sources() walks the hand for every material slot, so that slot really does see pile cards.
## The wrapper is_effect_monster below guards is_monster first, so its nine call sites are safe by construction.
## WHY THE TEST IS NOT SIMPLY MOVED IN HERE: at every current call site that would be behaviour-neutral, so no cell
## could fail before it and pass after - a guard nobody can test is the thing this lane refuses to land. If a new
## spec is ever added outside that guarded block, this comment is the warning and the cell that bites is the one to
## write first.
static func is_effect_card(raw_id: int, prop: int) -> bool:
	if ((prop >> 18) & 3) == 0:
		return false
	if raw_id in NON_EFFECT_EXTRA_DECK_IDS:
		return false
	return true


static func is_effect_monster(duel, idx: int) -> bool:
	if not is_monster(duel, idx):
		return false
	return is_effect_card(raw_id(duel, idx), prop_of(duel, idx))


static func is_normal_monster(duel, idx: int) -> bool:
	if not is_monster(duel, idx):
		return false
	return ((prop_of(duel, idx) >> 18) & 3) == 0


## RACE NUMBERING IS THIS TREE'S, NOT THE PRINTED GAME'S. Races are INDICES 1..20, listed at :4976
## (1 Dragon, 2 Zombie, 3 Fiend, 4 Pyro, ...), and NOT the printed game's bitmask (where 2 would be
## Spellcaster and 16 Zombie). Anyone who knows the card game will assume the bitmask and gate a card
## on the wrong race; measured 2026-12-07: card 2000 -> 1, 2907 -> 11, 73 -> 6, and 2941 (Zombie Tiger)
## is the race 2 that Tutan Mask 2799 asks for.
static func monster_race(duel, idx: int) -> int:
	if idx == 0:
		return 0
	# D. Tribe (2796): todos los monstruos del campo son Dragon ese turno.
	var tn := turn_number(duel)
	# Printed text: "All monsters on YOUR side of the field are treated as Dragon-Types until the End Phase": only the activator's own
	# monster zones, so the card index must sit in one of the flag owner's monster zones (not the opponent's, not the GY/hand/Deck).
	for dt_p in 2:
		if int(pflags(duel, dt_p).get("all_monsters_dragon_turn", -1)) == tn:
			for dt_z in 5:
				if zone_idx(duel, dt_p, dt_z) == idx:
					return 1
	var tm_r: Dictionary = trap_monster_at(duel, idx)
	if not tm_r.is_empty():
		return int(tm_r.get("type", ctype(duel, idx)))
	return ctype(duel, idx)


static func monster_attr(duel, idx: int) -> int:
	var ov: Dictionary = state(duel).get("attr_ov", {})
	if ov.has(idx) and int(ov[idx][1]) == turn_number(duel):
		return int(ov[idx][0])
	var tm_a: Dictionary = trap_monster_at(duel, idx)
	if not tm_a.is_empty():
		return int(tm_a.get("attr", 0))
	if is_monster(duel, idx):
		return (prop_of(duel, idx) >> 29) & 7
	return 0


## Whether the monster at p/z is an Xyz Monster. There is no Xyz Summon and no Xyz location anywhere in this tree,
## so nothing on the field is one today and this answers false for every card. It exists because a card text can name
## the exception ("except with Xyz Monsters") and the restriction has to ask the question anyway: Heroic Challenger -
## Knuckle Sword's attack lock reads it here. The day Xyz lands, this function is the one place to teach.
static func is_xyz_monster(_duel, _p: int, _z: int) -> bool:
	return false


static func monster_level(duel, idx: int) -> int:
	var t = ctype(duel, idx)
	if t == 0x18:
		return 10
	var tm_l: Dictionary = trap_monster_at(duel, idx)
	if not tm_l.is_empty():
		# A Legendary Ocean (2697) tambien baja 1 Nivel a las trampas-monstruo de AGUA.
		var tmlv: int = int(tm_l.get("lv", 0))
		if tmlv >= 2 and int(tm_l.get("attr", -1)) == 3 and (has_faceup_id(duel, 0, 2697) or has_faceup_id(duel, 1, 2697)):
			tmlv -= 1
		return tmlv
	if t >= 0x15:
		return 0
	var lvl: int = (prop_of(duel, idx) >> 25) & 0xf
	# A Legendary Ocean (2697): WATER monsters in either hand and on the field lose 1 Level (WATER = 3 in prop >> 29).
	if lvl >= 2 and (prop_of(duel, idx) >> 29) == 3 and (has_faceup_id(duel, 0, 2697) or has_faceup_id(duel, 1, 2697)):
		lvl -= 1
	# Demotion (2964): el monstruo equipado baja 2 Niveles.
	for dk in state(duel)["equip_links"].keys():
		var dlink: Dictionary = state(duel)["equip_links"][dk]
		if int(dlink.get("card_id", 0)) == 2964 and int(dlink.get("target_p", -1)) >= 0 \
				and zone_idx(duel, int(dlink.get("target_p", -1)), int(dlink.get("target_z", -1))) == idx:
			return maxi(1, lvl - 2)
	# Cost Down (3010): los monstruos en la mano bajan 2 niveles durante ese turno.
	var cd_t := turn_number(duel)
	for cdp in 2:
		if int(pflags(duel, cdp).get("cost_down_turn", -1)) != cd_t:
			continue
		var cd_hand: int = (JoeyMem.pl(cdp) + JoeyMem.P_HAND) if is_joey(duel) else (DuelMem.pl(cdp) + DuelMem.P_HAND)
		var cd_n: int = duel.m.u8((JoeyMem.pl(cdp) + JoeyMem.P_HAND_N) if is_joey(duel) else (DuelMem.pl(cdp) + DuelMem.P_HAND_N))
		for cdi in cd_n:
			if (duel.m.u16(cd_hand + cdi * 4) & 0xfff) == idx:
				return maxi(1, lvl - 2)
	# Cyber Dragon Drei (2533): Cyber Dragons become Level 5 for the rest of that turn.
	var zf_all: Dictionary = state(duel).get("zone_flags", {})
	if zf_all.is_empty():
		return lvl
	for p in 2:
		for z in 5:
			if zone_idx(duel, p, z) != idx:
				continue
			var key := "%d:%d" % [p, z]
			if not zf_all.has(key):
				continue
			var zf: Dictionary = zf_all[key]
			# Brain Controller (2523): ese monstruo pasa al Nivel declarado (permanente mientras este en el Campo).
			if int(zf.get("set_level_to", 0)) >= 1:
				return int(zf.get("set_level_to"))
			if bool(zf.get("set_level_5", false)):
				return 5
			# Disguise, the Copycat Hero (3701): "this card's Level ... become the same as that monster's until the
			# End Phase". Two ints rather than a dict so a cell can assert the level it took, and the turn number is
			# the engine's nearest clock to the End Phase: once the turn moves on the override is ignored.
			if int(zf.get("set_level_to_turn_no", -1)) == turn_number(duel) and int(zf.get("set_level_to_turn_lv", 0)) >= 1:
				return int(zf.get("set_level_to_turn_lv"))
			# Cyber Dragon Herz (2534): su Nivel pasa a 5 hasta el final de ese turno.
			if int(zf.get("set_level_5_turn", -1)) == turn_number(duel):
				return 5
			# Gandora-G (2582) y los Silent Zero (2638/2643): suben Niveles con lv_bonus.
			lvl += int(zf.get("lv_bonus", 0))
	return lvl


## LOAD-BEARING, NOT LEFTOVER. base_atk/base_def below return 4000 for ctype 0x18 (Divine-Beast) BEFORE any row is
## read, so every type-24 card reads 4000/4000 whatever it prints. The real gods print 4000/4000 and never noticed.
## These three fan rows do not: 3992 prints X000, 3990 prints ?/?, and their value must come from prop (bits 9..17 =
## ATK/10, bits 0..8 = DEF/10) like any other monster, with 3992's effect adding the hand count on top. 3991 prints
## 4000/4000 and today agrees with the shortcut BY COINCIDENCE, not by correctness - it is in this list for the same
## reason as the other two, because its stats are read from its row like theirs. Do not delete this list without
## reading base_atk first, and do not widen it to the real gods: that is a different blast radius.
const FAN_GOD_IDS := [3990, 3991, 3992]


static func base_atk(duel, idx: int) -> int:
	var t = ctype(duel, idx)
	if t == 0x18 and not (raw_id(duel, idx) in FAN_GOD_IDS):
		return 4000
	if t >= 0x15 and t <= 0x17:
		return 0
	return ((prop_of(duel, idx) >> 9) & 0x1ff) * 10


static func base_def(duel, idx: int) -> int:
	var t = ctype(duel, idx)
	if t == 0x18 and not (raw_id(duel, idx) in FAN_GOD_IDS):
		return 4000
	if t >= 0x15 and t <= 0x17:
		return 0
	return (prop_of(duel, idx) & 0x1ff) * 10


static func zone_addr(duel, p: int, z: int) -> int:
	if is_joey(duel):
		return JoeyMem.zone(p & 1, z)
	return DuelMem.zone(p & 1, z)


static func zone_entry(duel, p: int, z: int) -> int:
	return duel.m.u32(zone_addr(duel, p, z))


static func zone_idx(duel, p: int, z: int) -> int:
	return zone_entry(duel, p, z) & 0xfff


static func zone_id(duel, p: int, z: int) -> int:
	return raw_id(duel, zone_idx(duel, p, z))


## Key of the per-copy state that belongs to the card sitting in p/z (the fused_* store, and anything else that must
## not be shared). NOT str(zone_idx(...)): that is the card's row index in extra_cards.json, one number for every copy
## of the card, so two copies on the field shared a single entry and the second one read the first one's materials
## (measured 2026-12-10: two Grandmerge, the second fused with Avian L3 + Neos L7 read 1800 instead of 3000).
## Keyed by the zone instead, and clear_zone_state erases the same keys when the card leaves.
static func fusion_key(p: int, z: int) -> String:
	return "%d:%d" % [p & 1, z]


static func is_face_up(duel, p: int, z: int) -> bool:
	var addr = zone_addr(duel, p, z)
	if (duel.m.u32(addr) & 0xfff) == 0:
		return false
	return (duel.m.u8(addr + 6) & 2) != 0


## ST ZONE ARMED STATE (2026-12-14). THREE ANSWERS, and only TWO of them have ever been observed:
##   0 EMPTY            - no card in the zone. DEMONSTRATED.
##   1 SET_BUT_UNARMED  - a card is there and zone+0x8f bit 1 is clear (the S/T menu itself reads that bit:
##                        duel_port_m.gd:1197 st_ok = (u8(a+0x8f) & 2) != 0). IMPLEMENTED, NEVER OBSERVED - every board
##                        tried read bit 1 set, because the fixture's own face-down placement sets it.
##   2 ARMED            - a card is there and bit 1 is set. DEMONSTRATED, and it must NOT be read as "the engine
##                        offered this card": the bit is already set at setup, before any turn-start command, so
##                        ARMED says the byte is activatable, nothing more.
## A QUERY ONLY: it writes nothing, drives nothing, and is never called unless a cell asks for it through the
## harness key "zone_state". Revert path: this function and its name helper are the whole change.
static func st_zone_state(duel, p: int, z: int) -> int:
	var addr = zone_addr(duel, p, z)
	if (duel.m.u32(addr) & 0xfff) == 0:
		return 0
	return 2 if (duel.m.u8(addr + 0x8f) & 2) != 0 else 1


static func st_zone_state_name(state: int) -> String:
	if state == 0:
		return "EMPTY"
	if state == 1:
		return "SET_BUT_UNARMED"
	if state == 2:
		return "ARMED"
	return "UNKNOWN"


static func is_atk_pos(duel, p: int, z: int) -> bool:
	var addr = zone_addr(duel, p, z)
	return (duel.m.u8(addr + 6) & 1) == 0


## Ojama Country (3254): while it is face-up and its controller controls a face-up "Ojama" monster, the ORIGINAL ATK
## and DEF of every monster on the field are switched. The original values come from the card's prop word
## (ATK bits 9-17, DEF bits 0-8, both in tens); continuous modifiers from other cards are not re-applied on top.
static func orig_stat(duel, idx: int, is_def: bool) -> int:
	var prop: int = prop_of(duel, idx)
	return (((prop >> 9) & 0x1ff) if not is_def else (prop & 0x1ff)) * 10


static func eff_atk(duel, p: int, z: int) -> int:
	if z < 5 and zone_idx(duel, p, z) != 0 and CustomOjama.country_swap_active(duel):
		return orig_stat(duel, zone_idx(duel, p, z), true)
	var idx = zone_idx(duel, p, z)
	if idx == 0 or z >= 5:
		return 0
	var out: int = duel.m.local(12)
	if is_joey(duel):
		duel.f56dd30(p & 1, z, out)
		return maxi(0, duel.m.s16(out + 4) if duel.m.u32(out + 4) > 0x7fffffff else int(duel.m.u32(out + 4)))
	duel.f546470(p & 1, z, out)
	return maxi(0, int(duel.m.u32(out + 4))) if duel.m.u32(out + 4) < 0x80000000 else 0


static func eff_def(duel, p: int, z: int) -> int:
	if z < 5 and zone_idx(duel, p, z) != 0 and CustomOjama.country_swap_active(duel):
		return orig_stat(duel, zone_idx(duel, p, z), false)
	var idx = zone_idx(duel, p, z)
	if idx == 0 or z >= 5:
		return 0
	var out: int = duel.m.local(12)
	if is_joey(duel):
		duel.f56dd30(p & 1, z, out)
		return maxi(0, int(duel.m.u32(out + 8))) if duel.m.u32(out + 8) < 0x80000000 else 0
	duel.f546470(p & 1, z, out)
	return maxi(0, int(duel.m.u32(out + 8))) if duel.m.u32(out + 8) < 0x80000000 else 0


static func pile_count(duel, p: int, loc: int) -> int:
	p &= 1
	if is_joey(duel):
		var base = JoeyMem.pl(p)
		match loc:
			LOC_HAND: return duel.m.u8(base + JoeyMem.P_HAND_N)
			LOC_FUSION: return duel.m.u8(base + JoeyMem.P_FUSION_N)
			LOC_DECK: return duel.m.u8(base + JoeyMem.P_DECK_N)
			LOC_GRAVE: return duel.m.u8(base + JoeyMem.P_GRAVE_N)
			LOC_BANISH: return duel.m.u8(base + JoeyMem.P_BANISH_N)
		return 0
	var base = DuelMem.pl(p)
	match loc:
		LOC_HAND: return duel.m.u8(base + DuelMem.P_HAND_N)
		LOC_FUSION: return duel.m.u8(base + DuelMem.P_FUSION_N)
		LOC_DECK: return duel.m.u8(base + DuelMem.P_DECK_N)
		LOC_GRAVE: return duel.m.u8(base + DuelMem.P_GRAVE_N)
		LOC_BANISH: return duel.m.u8(base + DuelMem.P_BANISH_N)
	return 0


static func pile_addr(duel, p: int, loc: int, i: int) -> int:
	p &= 1
	if is_joey(duel):
		return duel.f5700f0(p, loc, i)
	return duel.f5419b0(p, loc, i)


static func pile_entry(duel, p: int, loc: int, i: int) -> int:
	if i < 0 or i >= pile_count(duel, p, loc):
		return 0
	return duel.m.u32(pile_addr(duel, p, loc, i))


static func pile_idx(duel, p: int, loc: int, i: int) -> int:
	return pile_entry(duel, p, loc, i) & 0xfff


static func free_monster_zone(duel, p: int) -> int:
	p &= 1
	for z in 5:
		if monster_zone_usable(duel, p, z):
			return z
	return -1


## 1 si la zona de monstruo se puede usar: vacia y sin inutilizar. Algunas cartas dejan zonas
## destruidas (ahi no se puede colocar nada); el motor guarda esa marca en los cinco bits bajos
## de la ficha de jugador (Yugi) o en las marcas de su lista de bloqueos (Joey), asi que la
## comprobacion se delega en la rutina del motor que ya mira las dos cosas.
static func monster_zone_usable(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z > 4 or zone_idx(duel, p, z) != 0:
		return false
	if is_joey(duel):
		if duel.has_method("f569f70"):
			return int(duel.f569f70(p, z)) != 0
		return true
	if duel.has_method("f543260"):
		return int(duel.f543260(p, z)) != 0
	return true


## A zone THIS RESOLUTION emptied is usable before the engine's own clear lands (2026-12-24). destroy_zone returns
## true as soon as the card is destroyed, but the zone table still reads it until the engine clears it, so a free-zone
## read taken right after a sweep saw 4 where the player has 5 - and 2622 Obliterate!!! Blaze skipped its entire equip
## half on that read (measured: destroyed_n=2 free_st_n=4, atk 0 instead of 5x2000). destroy_zone records each S/T
## zone it emptied in st_freed_pending, set_st_from_pile drops the entry when that zone is filled again, and an entry
## is only honoured on the turn it was written, so a stale one cannot outlive its turn.
static func _st_pending_key(p: int, z: int) -> String:
	return "%d:%d" % [p & 1, z]


static func _st_freed_now(duel, p: int, z: int) -> bool:
	var st_pend = state(duel).get("st_freed_pending", {})
	var k: String = _st_pending_key(p, z)
	return st_pend.has(k) and int(st_pend[k]) == turn_number(duel)


static func free_st_zone(duel, p: int) -> int:
	p &= 1
	var st_pend = state(duel).get("st_freed_pending", {})
	for z in range(5, 10):
		if zone_idx(duel, p, z) == 0:
			st_pend.erase(_st_pending_key(p, z))
			return z
	# A zone destroyed earlier in this resolution is NOT returned here: the engine still holds the destroyed card in
	# it, so a placement aimed there is dumped to the GY (measured 2026-12-24). It counts as usable for the "five
	# zones" test (count_free_st) but is not a placement target until the engine's clear lands.
	return -1


static func count_free_st(duel, p: int) -> int:
	p &= 1
	var st_pend = state(duel).get("st_freed_pending", {})
	var n: int = 0
	for z in range(5, 10):
		if zone_idx(duel, p, z) == 0:
			st_pend.erase(_st_pending_key(p, z))
			n += 1
		elif _st_freed_now(duel, p, z):
			n += 1
	return n


static func count_monsters(duel, p: int, face_up_only := false) -> int:
	var n = 0
	for z in 5:
		if zone_idx(duel, p, z) != 0 and (not face_up_only or is_face_up(duel, p, z)):
			n += 1
	return n


static func count_st(duel, p: int, include_field := false) -> int:
	var n = 0
	var lim = 11 if include_field else 10
	for z in range(5, lim):
		if zone_idx(duel, p, z) != 0:
			n += 1
	return n


## The Seal of Orichalcos (3915), clause 5: "You cannot Special Summon monsters from your Extra Deck." (Arabic: "لا يمكنك
## استدعاء وحوش بشكل خاص من مجموعتك الإضافية"). It is the controller's OWN Extra Deck (the fusion pile of player p), any monster,
## any route, so the test is the summoner's side only; the opponent's Seal does not lock p. No Skill Drain gate: 3915 is a
## Field Spell and 2644 negates the effects of face-up MONSTERS, so the lock holds while Skill Drain is face up
## (cell: drain_spell_owned_probe arm 1, controls arms 2 and 3).
static func extra_deck_locked(duel, p: int) -> bool:
	return has_faceup_id(duel, p & 1, ORICHALCOS_ID)


## Joker's Straight (4018) clause 1: "you cannot Special Summon monsters from the Extra Deck for the rest of this
## turn, except LIGHT Warrior monsters." A PARTIAL Extra Deck lock, so it cannot ride ss_lock_refuses: that gate is
## every special-summon route (hand, Deck, GY and Extra Deck alike), which is right for 3208 and 3406 because those
## cards are printed "you cannot Special Summon monsters, except X", and wrong here because this text names the Extra
## Deck only.
static func extra_deck_lock_refuses(duel, p: int, cid: int) -> bool:
	if extra_deck_locked(duel, p):
		return true
	if cid <= 0:
		return false
	var pf: Dictionary = pflags(duel, p & 1)
	if int(pf.get("ed_lock_until_turn", -1)) != turn_number(duel):
		return false
	if str(pf.get("ed_lock_kind", "")) == "light_warrior":
		var i: int = card_idx(duel, cid)
		# Attribute 1 is LIGHT (prop bits 29-31) and race 15 is Warrior, the same two reads _fcf_target makes.
		return i == 0 or monster_attr(duel, i) != 1 or monster_race(duel, i) != 15
	# Masked HERO Furnace (3256) clause 1: "you cannot Special Summon from the Extra Deck the turn you activate this
	# effect, except "HERO" monsters." The same partial-lock shape as 4018, one kind per printed exception, and
	# HERO_IDS is the tree's own HERO name list - the same list every other HERO test in this file reads.
	if str(pf.get("ed_lock_kind", "")) == "hero":
		return not (cid in HERO_IDS)
	return false


## ONE TEST FOR A FUSION TARGET, ASKED BY BOTH ENGINES (2026-12-25). The custom primitive already asked
## ss_lock_refuses, and the native fusion flow asked nothing, so a card printed "you cannot Special Summon monsters,
## except X" could be bypassed by a Polymerization: measured on lane_3406_pair.json, where Dusktopia 3688 (a Warrior)
## fused with Ra's Disciple 3406 face up. A fusion summon is an Extra Deck summon, so both locks apply here: the
## general per-turn/board locks of ss_lock_refuses and the Extra-Deck-only lock of extra_deck_lock_refuses.
static func fusion_target_refused(duel, p: int, cid: int) -> bool:
	return ss_lock_refuses(duel, p, cid) or extra_deck_lock_refuses(duel, p, cid)


static func has_faceup_id(duel, p: int, cid: int) -> bool:
	for z in 11:
		if zone_idx(duel, p, z) != 0 and is_face_up(duel, p, z) and zone_id(duel, p, z) == cid:
			return true
	return false


static func is_trap_negator_at(duel, p: int, z: int) -> bool:
	return zone_idx(duel, p, z) != 0 and is_face_up(duel, p, z) and zone_id(duel, p, z) in TRAP_NEGATOR_IDS


static func count_faceup_id(duel, p: int, cid: int) -> int:
	var n = 0
	for z in 11:
		if zone_idx(duel, p, z) != 0 and is_face_up(duel, p, z) and zone_id(duel, p, z) == cid:
			n += 1
	return n


static func card_name(duel, cid: int) -> String:
	if Engine.get_main_loop() != null:
		var root = Engine.get_main_loop().get("root") as Node
		if root != null:
			var db = root.get_node_or_null("CardDB")
			if db != null and db.has_method("name_of"):
				var nm_en: String = str(db.name_of(cid, "eng"))
				if nm_en != "?":
					return nm_en
	return ""


## Nombre para mostrar en listas y preguntas, en el idioma de la interfaz (arabe en modo arabe).
## card_name() devuelve el nombre en ingles para comparar; este es solo para el jugador.
static func display_name(_duel, cid: int) -> String:
	# NO CARD is -1, the sentinel the callers already use (`cid if cid >= 0 else zone_id(...)`,
	# custom_card_effects.gd:1535/1719/1753/1761, and battle_damage_final's atk_cid < 0). It used to be cid <= 0,
	# which returned "" for Blue-Eyes White Dragon - card id 0 - so the card had no name in any list or question.
	# Callers that pass an EMPTY zone's id read zone_id() = 0 and would now show Blue-Eyes for a zone nobody is in;
	# the two that do that (custom_effects_monsters_1.gd:331, custom_effects_spells.gd:2306) are both behind a
	# face-up or a declared-candidate guard, so the empty case never reaches here. Any new caller must check its
	# index, not its id.
	if cid < 0 or Engine.get_main_loop() == null:
		return ""
	var root = Engine.get_main_loop().get("root") as Node
	var db = root.get_node_or_null("CardDB") if root != null else null
	if db == null or not db.has_method("name_of") or not db.has_method("by_id"):
		return ""
	if (db.by_id(cid) as Dictionary).is_empty():
		return ""
	return str(db.name_of(cid))


## Copy bindings (2026-12-10): a zone holding a COPIER whose field-activated effects are dispatched under another
## card's id. Legendary Knight Hermos (3502) wrote this for itself first; Neo-Spacian Dark Panther (3243) is the
## second copier, so the table and the predicates live here, in the module both readers already call.
##   key    - the zone flag holding the copied card id
##   until  - the zone flag holding the last turn the binding may be live
##   expiry - "turn": live while turn_number(duel) <= until (Hermos: "until the End Phase of your next turn")
##            "end_phase": live only for the turn it was written, and SWEPT by clear_end_phase_copy_bindings at the
##            End Phase (Dark Panther: "until the End Phase"). The sweep is the mechanism; the same-turn comparison in
##            copy_binding is the second line, so a key that survives a missed sweep is unreadable rather than live.
const COPY_BINDINGS := {
	3502: {"key": "hermos_copy_cid", "until": "hermos_copy_until", "expiry": "turn"},
	3243: {"key": "panther_copy_cid", "until": "panther_copy_until", "expiry": "end_phase"},
}


## The binding live on zone z as {cid, until, expiry}, or {} when the zone holds no copier or its copy has expired.
## The zone's OWN card decides whether a copier is there at all, so a binding left behind by an earlier card cannot be
## read by the next monster to stand in that zone.
static func copy_binding(duel, p: int, z: int) -> Dictionary:
	p &= 1
	if z < 0 or z > 4:
		return {}
	var here: int = zone_id(duel, p, z)
	if here <= 0 or not COPY_BINDINGS.has(here):
		return {}
	var spec: Dictionary = COPY_BINDINGS[here]
	var zf: Dictionary = zflags(duel, p, z)
	var target: int = int(zf.get(str(spec["key"]), 0))
	if target <= 0 or target == here:
		return {}
	var until: int = int(zf.get(str(spec["until"]), -1))
	var live: bool = turn_number(duel) <= until if str(spec["expiry"]) == "turn" else turn_number(duel) == until
	if not live:
		return {}
	return {"cid": target, "until": until, "expiry": str(spec["expiry"])}


## Writes a copy binding on the zone's current copier. ALWAYS clear-then-set: both keys are erased first, so no reader
## can see a new target under an old expiry or the reverse, and there is no per-card refresh rule for anyone to guess.
static func set_copy_binding(duel, p: int, z: int, target_cid: int, until: int) -> void:
	p &= 1
	var here: int = zone_id(duel, p, z)
	if here <= 0 or not COPY_BINDINGS.has(here):
		return
	var spec: Dictionary = COPY_BINDINGS[here]
	clear_copy_binding(duel, p, z)
	set_zflag_net(duel, p, z, str(spec["key"]), target_cid)
	set_zflag_net(duel, p, z, str(spec["until"]), until)


## Erases every copier's binding on the zone. Writing the flags on a zone that holds no copier is inert, which is what
## lets the leave-the-field case lean on the zone-flag clear instead of a special path here.
static func clear_copy_binding(duel, p: int, z: int) -> void:
	p &= 1
	if z < 0 or z > 4:
		return
	for c in COPY_BINDINGS.keys():
		var spec: Dictionary = COPY_BINDINGS[c]
		set_zflag_net(duel, p, z, str(spec["key"]), 0)
		set_zflag_net(duel, p, z, str(spec["until"]), -1)


## End Phase: every "end_phase" binding on a zone that still holds its copier stops here. A binding whose copier left
## the field is already gone - zone flags are erased with the zone - and a "turn" binding is left to its comparison,
## except that an already-expired one is erased rather than left for a later same-turn read.
static func clear_end_phase_copy_bindings(duel) -> void:
	for p in 2:
		for z in 5:
			if zone_id(duel, p, z) <= 0:
				continue
			var b: Dictionary = copy_binding(duel, p, z)
			if b.is_empty():
				clear_copy_binding(duel, p, z)
				continue
			if str(b["expiry"]) == "end_phase":
				clear_copy_binding(duel, p, z)


## The native ids whose PRINTED English name is exactly `low`, cached per name. The alias table the engine's own
## equality test carries is about native cards (61 Harpie Lady <-> 1249 Cyber Harpie, 34 <-> 1210, 1003 <-> 1034, and
## the 2000-series alternate art of every id), so the scan stops before 2500, where this tree's own cards begin.
## Cached because name_matches runs inside pile filters: the scan costs once per name per process, not once per card.
static var _native_ids_by_name := {}

static func native_ids_printing(duel, low: String) -> Array:
	if _native_ids_by_name.has(low):
		return _native_ids_by_name[low]
	var out: Array = []
	if low != "":
		for i in 2500:
			if card_name(duel, i).to_lower() == low:
				out.append(i)
	_native_ids_by_name[low] = out
	return out


## Is the card at `idx` the same card as native id `nid` by the ENGINE's own equality test? f541c10
## (duel_prims.gd, FUN_00541c10) is the game's "these two cards are equal" routine: it folds the 2000-series alternate
## art onto the base id and carries the known pairs, so 0x3d (61 Harpie Lady) and 0x4e1 (1249 Cyber Harpie) compare
## equal there. f401ad0 is the id -> card-table index step that f541c10 compares with.
static func same_native_card(duel, idx: int, nid: int) -> bool:
	if not duel.has_method("f541c10") or not duel.has_method("f401ad0"):
		return false
	var nidx: int = int(duel.f401ad0(nid))
	if nidx == 0xffff:
		return false
	return int(duel.f541c10(idx, nidx)) != 0


static func name_matches(duel, idx: int, substr: String) -> bool:
	# THE EMPTINESS TEST IS THE INSTANCE INDEX, NOT THE CARD ID. raw_id masks the index and answers 0 for index 0
	# (see raw_id above), so `idx == 0` is the engine's own way of saying "empty slot" - zone_idx/pile_idx return 0
	# for one, and every caller already checks it. Card id 0 is Blue-Eyes White Dragon in this pack, so the old
	# `if cid <= 0: return false` refused the classic Blue-Eyes to every search that goes through here, and every
	# cell stayed green because the 2000 reprint is a different id.
	if (idx & 0xfff) == 0:
		return false
	var cid = raw_id(duel, idx)
	# "This card's name becomes ..." (3214 Prisma records the sent monster here): a per-card-index override replaces the
	# printed id for every name lookup, for the turn it was set. Written once, read by every name_matches caller.
	var nov: Dictionary = state(duel).get("name_ov", {})
	if nov.has(idx) and int(nov[idx][1]) == turn_number(duel):
		cid = int(nov[idx][0])
	# Elemental HERO Neo Bubbleman (3206): "This card's name is treated as 'Elemental Hero Bubbleman' while it is
	# face-up on the field." Continuous, not per-turn, so it is decided from the card's own position rather than through
	# name_ov; Skill Drain turns it off (measured: the control cell with 2644 face-up in the S/T zone).
	if cid == 3206 and not is_skill_drain_active(duel):
		for _nb_p in 2:
			for _nb_z in 5:
				if zone_idx(duel, _nb_p, _nb_z) == idx and is_face_up(duel, _nb_p, _nb_z):
					cid = 2556
					break
	# Dark Magician the Dragon Knight (3950): "This card's name becomes 'Dark Magician' while on the field or in the GY."
	# The same continuous shape as 3206 above, extended to the GY because this card prints that position and 3206 does not,
	# and gated the same way because it is the card's own effect. It resolves to 34, the printing every "Dark Magician"
	# lookup in this file already reads; 2034 and 1210 print the same name but 34 is the one the table treats as canonical.
	if cid == 3950 and not is_skill_drain_active(duel):
		var _dm_here := false
		for _dm_p in 2:
			for _dm_z in 5:
				if zone_idx(duel, _dm_p, _dm_z) == idx and is_face_up(duel, _dm_p, _dm_z):
					_dm_here = true
					break
			if _dm_here:
				break
		if not _dm_here:
			for _dm_p in 2:
				for _dm_i in pile_count(duel, _dm_p, LOC_GRAVE):
					if pile_idx(duel, _dm_p, LOC_GRAVE, _dm_i) == idx:
						_dm_here = true
						break
				if _dm_here:
					break
		if _dm_here:
			cid = 34
	# A COPY BINDING (Hermos 3502, Dark Panther 3243): "this card's name becomes that card's name" for the duration. A
	# live copy therefore outranks name_ov and the printed id, because a temporary transformation replaces the name
	# outright while it is active; name_ov is a standing "always treated as" identity and resumes when the copy
	# expires. The predicate is copy_binding above - the same one CustomLegendary.copied_effect_cid applies to
	# dispatch - so the name a card is matched by and the effect it dispatches cannot disagree. (It used to be a
	# second, hand-copied predicate here, because custom_legendary.gd calls into this file and a call back would have
	# closed a cycle; moving the predicate into this file is what removed the duplicate.)
	for _cb_p in 2:
		for _cb_z in 5:
			if zone_idx(duel, _cb_p, _cb_z) == idx:
				var _cb: Dictionary = copy_binding(duel, _cb_p, _cb_z)
				if not _cb.is_empty():
					cid = int(_cb["cid"])
	var low = substr.to_lower()
	# Exxod Fires of Rage (3405) is always treated as an "Exodd" and "Obliterate!!!" card.
	if cid == 3405 and (low == "obliterate" or low == "exodd"):
		return true
	match low:
		"exodia": return cid in EXODIA_IDS
		"forbidden one": return cid in FORBIDDEN_ONE_IDS
		# A card that says "HERO" means any printed name containing HERO - Destiny, Evil, Masked, Vision - so the
		# plain lookup reads both lists, the same way is_hero_name (:50) already does. "Elemental HERO" is a
		# different rule and keeps reading HERO_IDS alone (the arm below).
		"hero": return cid in HERO_IDS or cid in MASKED_HERO_IDS or cid in HERO_NAME_EXTRA_IDS
		# "elemental hero" is a MONSTER-name lookup: two cards whose printed names contain "hero" without
		# being Elemental HERO cards (Skyscraper 2 - Hero City 2646, A Hero Emerges 3108) stay in HERO_IDS so
		# plain "hero" lookups still match them, but an Elemental HERO effect must never offer them. Measured
		# 2026-12-07: Wroughtweiler 3315 asked the player to pick 2646 and 3108 out of the GY as "Elemental HERO".
		"elemental hero": return cid in HERO_IDS and is_monster(duel, idx)
		"gravekeeper": return cid in GRAVEKEEPER_IDS
		"amazoness": return cid in AMAZONESS_IDS
		"sacred beast": return cid in SACRED_BEAST_IDS
		"egyptian god": return cid in EGYPTIAN_GOD_IDS
		"wicked": return cid in WICKED_GOD_IDS
		"blue-eyes": return cid in BLUE_EYES_IDS
		"red-eyes": return cid in RED_EYES_IDS
		"dark magician": return cid in DARK_MAGICIAN_IDS
		"toon": return cid in TOON_IDS
		"sphinx": return cid in SPHINX_IDS
		"harpie": return cid in HARPIE_IDS
		"kuriboh": return cid in KURIBOH_IDS
		"archfiend": return cid in ARCHFIEND_IDS
		"cyber dragon":
			# A rewritten name (name_ov, a live copy binding, Neo Bubbleman) replaces the printed one outright, so it
			# answers by the card it was rewritten to; otherwise the printed sentence and the zone decide.
			return cid == 2531 if cid != raw_id(duel, idx) else cyber_dragon_name(duel, idx)
		"gadget": return cid in GADGET_IDS
		"magnet": return cid in MAGNET_IDS
		"lv": return cid in LV_IDS
		"ninja": return cid in NINJA_IDS
		"millennium": return cid in MILLENNIUM_IDS
		"shining sarcophagus": return cid in SHINING_SARC_IDS
		"guardian": return cid in GUARDIAN_IDS
		"ojama": return cid in OJAMA_IDS
		"union": return cid in UNION_IDS
		"dark scorpion": return cid in DARK_SCORPION_IDS
	# A NAME THE CARD DOES NOT PRINT: the engine's own equality test says two ids are the same card, so a card can
	# satisfy an exact name it does not carry. Asked here, after the archetype arms and before the printed-name
	# substring, so an alias answers only where the printed name does not. 1249 Cyber Harpie is the case that found
	# this: f541c10 pairs it with 61 Harpie Lady, while the "harpie" arm above also answers for 62 Harpie Lady Sisters,
	# 385 Harpie's Pet Dragon and 1174 Harpie's Brother, so widening that arm was never the fix.
	for _alias_id in native_ids_printing(duel, low):
		if same_native_card(duel, idx, _alias_id):
			return true
	var nm = card_name(duel, cid).to_lower()
	if nm != "":
		return nm.find(low) >= 0
	return false


# --- HOPT / OPT / OPD / Counters / Stat Mods -----------------------------------------------------

static func can_hopt(duel, p: int, cid: int, slot := 0) -> bool:
	var st = state(duel)
	var k = "%d:%d" % [p & 1, cid]
	if slot != 0:
		k += ":%d" % slot
	return int(st["hopt"].get(k, -1)) != turn_number(duel)


static func mark_hopt(duel, p: int, cid: int, slot := 0) -> void:
	var k = "%d:%d" % [p & 1, cid]
	if slot != 0:
		k += ":%d" % slot
	state(duel)["hopt"][k] = turn_number(duel)
	_net_send_once(duel, 0, p, cid, slot)


## The Breaking Ruin God (2653): true when p tributed 2+ of their monsters at the same time
## this turn (a single effect resolution, to activate a card or effect) and "Obelisk the
## Tormentor" is face-up on p's field now or was a face-up tribute in that same group.
static func brg_tribute_trigger(duel, p: int) -> bool:
	var t := turn_number(duel)
	var groups := {}
	for e in state(duel)["trib_log"]:
		if int(e.get("p", -1)) != (p & 1) or int(e.get("turn", -1)) != t:
			continue
		var sr := int(e.get("serial", -1))
		if not groups.has(sr):
			groups[sr] = {"n": 0, "obelisk": false}
		groups[sr]["n"] = int(groups[sr]["n"]) + 1
		if int(e.get("cid", 0)) == 2500 and bool(e.get("face_up", false)):
			groups[sr]["obelisk"] = true
	for sr in groups:
		if int(groups[sr]["n"]) >= 2 and (bool(groups[sr]["obelisk"]) or has_faceup_id(duel, p, 2500)):
			return true
	return false


static func can_opt(duel, p: int, cid: int, slot := 0) -> bool:
	var k = "%d:%d:%d" % [p & 1, cid, slot]
	return int(state(duel)["opt"].get(k, -1)) != turn_number(duel)


static func mark_opt(duel, p: int, cid: int, slot := 0) -> void:
	state(duel)["opt"]["%d:%d:%d" % [p & 1, cid, slot]] = turn_number(duel)
	_net_send_once(duel, 1, p, cid, slot)


## Once-per-turn / once-per-duel marker (kind 0 HOPT, 1 OPT, 2 OPD) written here: the peer gets it too (op 24; op 23 is the by-name flag), so an effect the
## resolving machine ran for the other player's card cannot be used again on the owner's machine in the same turn.
static func _net_send_once(duel, kind: int, p: int, cid: int, slot: int) -> void:
	net_rep_send_move(duel, 24, p, 0, 0, p, 0, false, cid, kind, slot & 0xff, 0, 0)


static func can_opd(duel, p: int, cid: int) -> bool:
	return not state(duel)["opd"].has("%d:%d" % [p & 1, cid])


static func mark_opd(duel, p: int, cid: int) -> void:
	state(duel)["opd"]["%d:%d" % [p & 1, cid]] = true
	_net_send_once(duel, 2, p, cid, 0)


## Tipos de contador que viajan en 0xf0c2 op 11 (el byte de tipo es el indice de esta tabla).
## APPEND ONLY. The byte that travels in the counter packet is the INDEX of this table (:5448 encodes,
## :5819-5821 decodes), so a kind inserted anywhere but the end renumbers every kind after it and corrupts
## counters already in flight. "clock" (3797 Clock Tower Prison) is appended for that reason and no other.
## APPEND-ONLY: the network packet carries a one-byte INDEX into this list (see op 15 in net_apply, :7085), so a
## new kind goes at the END and an existing kind never moves. "chronicle" is Mature Chronicle's (92650749) own counter.
const COUNTER_KINDS := ["spell", "reflector", "balloon", "clock", "chronicle"]


## Flags set by the owner's effect (immunity, Blaze Cannon...): wrapper over the flag ops 13/14 (z < 0 or > 10 = player flag).
static func net_send_flag(duel, p: int, z: int, flag: String, value: int) -> void:
	# The NAME form, the same packet the setters send (:5374, :5367). Ops 13/14 carry no sender turn, so a *_turn
	# key written through them lands on the peer in the sender's numbering and the peer's reader - which compares
	# with == against its own turn_number() (:547, duel_port_f.gd:553, joey_port_t.gd:911) - then reads false on
	# the turn the writer thinks it wrote. This wrapper never wrote memory of its own and all six call sites
	# already go through a setter that sends both packets, so the raw send here landed AFTER the translated one
	# and overwrote it: last writer wins. The setter still sends the raw op for a peer that predates op 23, so
	# nothing is lost by dropping it here. Measured by tests/duel_harness/net_raw_send.json.
	if z < 0 or z > 10:
		_net_flag_send_name(duel, p, -1, flag, value)
	else:
		_net_flag_send_name(duel, p, z, flag, value)


## LP changed by a custom effect (direct memory write): the final value goes to the peer as an absolute s32 (op 20).
static func _net_send_lp(duel, p: int) -> void:
	if not net_rep_active(duel):
		return
	var packet := PackedByteArray()
	packet.resize(16)
	packet.encode_u16(0, NET_MOVE_KIND)
	packet.encode_u8(2, 20)
	packet.encode_u8(3, p & 1)
	packet.encode_s32(6, get_lp(duel, p))
	_net_rep_out(duel, packet)


## Position flags (battle position, face-up) of a zone, from change_position (op 19).
static func _net_send_pos(duel, p: int, z: int, flags: int) -> void:
	if not net_rep_active(duel):
		return
	var packet := PackedByteArray()
	packet.resize(16)
	packet.encode_u16(0, NET_MOVE_KIND)
	packet.encode_u8(2, 19)
	packet.encode_u8(3, p & 1)
	packet.encode_u8(5, z & 0xff)
	packet.encode_s16(6, flags & 3)
	_net_rep_out(duel, packet)


## Banderas de posicion (ataque/defensa, boca arriba/abajo) de una zona. Core replica el volteo con el comando
## nativo 0x7f pero no el bit boca abajo; Joey no replica nada. Op 11.
static func _apply_pos_flags(duel, p: int, z: int, flags: int) -> void:
	if z < 0 or z >= 5:
		return
	var addr: int = zone_addr(duel, p, z)
	if (duel.m.u32(addr) & 0xfff) == 0:
		return
	var cur: int = duel.m.u16(addr + 6)
	if is_joey(duel):
		duel.m.set_u16(addr + 6, (cur & ~3) | (flags & 3))
	else:
		duel.m.set_u16(addr + 6, (cur & ~2) | (flags & 2))
	sync_visuals(duel)


static func add_counter(duel, p: int, z: int, kind: String, delta := 1) -> int:
	var st = state(duel)
	var k = "%d:%d:%s" % [p & 1, z, kind]
	var val = maxi(0, int(st["counters"].get(k, 0)) + delta)
	st["counters"][k] = val
	# Contadores de un efecto que resuelve su dueno: el rival recibe el mismo cambio (op 15 de 0xf0c2).
	_net_send_counter(duel, p, z, kind, delta)
	if is_face_up(duel, p, z):
		if is_joey(duel):
			var zo = JoeyMem.zone(p & 1, z)
			duel.m.set_u16(zo + JoeyMem.Z_COUNTER, maxi(0, duel.m.u16(zo + JoeyMem.Z_COUNTER) + delta))
		else:
			var zn = DuelMem.zone(p & 1, z)
			var cur: int = duel.m.u16(zn + 6)
			var cnt = clampi(((cur >> 2) & 0xf) + delta, 0, 15)
			duel.m.set_u16(zn + 6, (cur & 0xffc3) | (cnt << 2))
	return val


static func get_counter(duel, p: int, z: int, kind: String) -> int:
	return int(state(duel)["counters"].get("%d:%d:%s" % [p & 1, z, kind], 0))


static func add_stat_mod(duel, p: int, z: int, atk_delta: int, def_delta: int, until_ep := true) -> void:
	if spell_unaffected(duel, p, z):
		return
	var st = state(duel)
	var k = "%d:%d" % [p & 1, z]
	if until_ep:
		var t = turn_number(duel)
		if atk_delta != 0:
			if not st["temp_atk"].has(k):
				st["temp_atk"][k] = []
			st["temp_atk"][k].append([atk_delta, t])
		if def_delta != 0:
			if not st["temp_def"].has(k):
				st["temp_def"][k] = []
			st["temp_def"][k].append([def_delta, t])
	else:
		st["perm_atk"][k] = int(st["perm_atk"].get(k, 0)) + atk_delta
		st["perm_def"][k] = int(st["perm_def"].get(k, 0)) + def_delta
	_net_send_stat(duel, 0 if until_ep else 1, p, z, atk_delta, def_delta)


## ATK/DEF de un efecto que resuelve la maquina del dueno: el rival recibe el mismo cambio (op 5 de 0xf0c2).
static func _net_send_stat(duel, kind: int, p: int, z: int, a: int, d: int) -> void:
	if int(state(duel).get("owner_resolve", 0)) <= 0:
		return
	net_rep_send_move(duel, 5, p, 0, 0, p, 0, false, 0, kind, z, a, d)


## Deferred callbacks (target pick, Yes/No, discard cost, remote answer) run after resolve_chain_link has returned, when
## owner_resolve is already back to 0, so their ATK/DEF changes were never sent. The flag is captured when the question is asked.
static func _own_cb(duel, cb: Callable) -> Callable:
	if not cb.is_valid() or int(state(duel).get("owner_resolve", 0)) <= 0:
		return cb
	return func() -> void:
		var st_o: Dictionary = state(duel)
		st_o["owner_resolve"] = int(st_o.get("owner_resolve", 0)) + 1
		cb.call()
		st_o["owner_resolve"] = maxi(0, int(st_o.get("owner_resolve", 0)) - 1)


static func _own_cb1(duel, cb: Callable) -> Callable:
	if not cb.is_valid() or int(state(duel).get("owner_resolve", 0)) <= 0:
		return cb
	return func(v) -> void:
		var st_o: Dictionary = state(duel)
		st_o["owner_resolve"] = int(st_o.get("owner_resolve", 0)) + 1
		cb.call(v)
		st_o["owner_resolve"] = maxi(0, int(st_o.get("owner_resolve", 0)) - 1)


## Deferred prompt callbacks run after the effect resolved (owner_resolve already back to 0), so their ATK/DEF/flag/move
## replication was skipped and the peer saw e.g. "ATK 0". Re-open the owner scope for the callback, whatever its arity.
static func _own_cbn(duel, cb: Callable) -> Callable:
	if not cb.is_valid() or int(state(duel).get("owner_resolve", 0)) <= 0:
		return cb
	var argc: int = cb.get_argument_count()
	if argc == 0:
		return _own_cb(duel, cb)
	if argc == 1:
		return _own_cb1(duel, cb)
	if argc == 2:
		return func(a, b) -> void:
			var st_o: Dictionary = state(duel)
			st_o["owner_resolve"] = int(st_o.get("owner_resolve", 0)) + 1
			cb.call(a, b)
			st_o["owner_resolve"] = maxi(0, int(st_o.get("owner_resolve", 0)) - 1)
	if argc == 3:
		return func(a, b, c) -> void:
			var st_o: Dictionary = state(duel)
			st_o["owner_resolve"] = int(st_o.get("owner_resolve", 0)) + 1
			cb.call(a, b, c)
			st_o["owner_resolve"] = maxi(0, int(st_o.get("owner_resolve", 0)) - 1)
	return cb


## --- Resolution source carried across a prompt ---------------------------------------------------------------
## custom_card_effects sets effect_source ("spell"/"trap") and effect_source_p (who resolves) for the length of one
## resolution and clears both before it returns. An effect that asks the player something and finishes inside the
## answer callback - a Spell whose cost opens a prompt, e.g. Dark Core 2961 discarding before it banishes - therefore
## resumed with no source at all: destroy_zone/banish_zone read "no Spell is resolving", so spell_immune_at could never
## match spell_immune_opp and Silent Swordsman LV5 (2641) / Silent Magician LV8 (2637) were banished by the opponent's
## Spell they are immune to. Capture the pair where the effect asks, put it back while the answer is applied, and
## restore what was there afterwards. A source that is already live is never overwritten: it belongs to the resolution
## that owns it, and a stale copy must not relabel another effect's work.
## effect_source_id is the third member: WHICH card is resolving. The pair said "a Spell"/"the opponent" and nothing
## said which card, so a lock whose exception is "by this card's effect" (3406 Ra's Disciple) had no fact to read.
## THE EFFECT SOURCE IS LOCAL, AND THAT IS A RULE EVERY CARD WRITTEN AGAINST IT HAS TO FOLLOW (2026-12-25).
## These three keys live in `state(duel)` - a static Dictionary keyed by the duel's instance id (:322-326) - and
## NOTHING REPLICATES THEM. No net op writes them and they are never serialised. Two consequences, and both have bitten:
## 1. A clause that READS effect_source_id resolves on the machine that ran the resolution; the peer's copy reads -1.
##    So a card built on this read must be written OWNER-SIDE with its effect replicated through the ordinary net ops,
##    never as a read repeated on both machines. The net destroy mirror already shows the shape: it passes
##    opp_effect as a literal false (_net_run_destroy_cmd) because that side cannot know.
## 2. The keys are set at the top of resolve_chain_link (custom_card_effects.gd:572-575) and cleared at its end
##    (:639-640). Enumerated 2026-12-25: the only two returns in that function are at :545 and :555, both ABOVE the
##    writes, so no abort path skips the clear. A resolution that DEFERS behind a window clears them while the window
##    is open, which is why every deferred callback is wrapped by _src_cbn: it re-pushes the snapshot that was live
##    when the question was asked. A new write to these keys anywhere else must clear itself on every path it can
##    leave by, or a summon trigger can read a source from a previous effect.
const SRC_KEYS := ["effect_source", "effect_source_p", "effect_source_id"]


static func _src_capture(duel) -> Dictionary:
	var st: Dictionary = state(duel)
	if int(st.get("effect_source_p", -1)) < 0 and str(st.get("effect_source", "")) == "" \
			and int(st.get("effect_source_id", -1)) < 0:
		return {}
	return {"effect_source": str(st.get("effect_source", "")), "effect_source_p": int(st.get("effect_source_p", -1)),
			"effect_source_id": int(st.get("effect_source_id", -1))}


static func _src_push(duel, snap: Dictionary) -> Dictionary:
	var st: Dictionary = state(duel)
	var prev := {"applied": false, "prev": {}}
	for k in SRC_KEYS:
		prev["prev"][k] = st[k] if st.has(k) else null
	if snap.is_empty() or int(st.get("effect_source_p", -1)) >= 0 or str(st.get("effect_source", "")) != "":
		return prev
	for k in SRC_KEYS:
		if snap.has(k):
			st[k] = snap[k]
		else:
			st.erase(k)
	prev["applied"] = true
	return prev


static func _src_pop(duel, prev: Dictionary) -> void:
	if not bool(prev.get("applied", false)):
		return
	var st: Dictionary = state(duel)
	var was: Dictionary = prev.get("prev", {})
	for k in SRC_KEYS:
		if was.get(k, null) == null:
			st.erase(k)
		else:
			st[k] = was[k]


## Wrap an answer callback so it runs with the source that was live when the question was asked.
static func _src_cbn(duel, cb: Callable) -> Callable:
	if not cb.is_valid():
		return cb
	var snap: Dictionary = _src_capture(duel)
	if snap.is_empty():
		return cb
	var argc: int = cb.get_argument_count()
	if argc == 0:
		return func() -> void:
			var prev: Dictionary = _src_push(duel, snap)
			cb.call()
			_src_pop(duel, prev)
	if argc == 1:
		return func(a) -> void:
			var prev: Dictionary = _src_push(duel, snap)
			cb.call(a)
			_src_pop(duel, prev)
	if argc == 2:
		return func(a, b) -> void:
			var prev: Dictionary = _src_push(duel, snap)
			cb.call(a, b)
			_src_pop(duel, prev)
	if argc == 3:
		return func(a, b, c) -> void:
			var prev: Dictionary = _src_push(duel, snap)
			cb.call(a, b, c)
			_src_pop(duel, prev)
	return cb


## Run `ask` with the captured source live: a question that waited in the queue reopens long after its resolution
## cleared the source, and the window it opens must still know which effect is asking.
static func _src_ask(duel, snap: Dictionary, ask: Callable) -> bool:
	var prev: Dictionary = _src_push(duel, snap)
	var r: bool = bool(ask.call())
	_src_pop(duel, prev)
	return r


const NET_KEY_TURN_COUNTER := 255


static func advance_turn_counter_net(duel) -> void:
	if is_joey(duel):
		duel.m.set_u16(0xa577f8, duel.m.u16(0xa577f8) + 1)
	else:
		duel.m.set_u16(0xa133f0, duel.m.u16(0xa133f0) + 1)
	if int(state(duel).get("owner_resolve", 0)) > 0:
		net_rep_send_move(duel, 17, 0, 0, 0, 0, 0, false, 0, NET_KEY_TURN_COUNTER, 0)


## Contador de un efecto que resuelve su dueno (op 15 de 0xf0c2). Fuera de una resolucion (ganchos de fase, que
## corren en las dos maquinas) no se envia: las dos lo aplican por su cuenta y un paquete lo duplicaria.
static func _net_send_counter(duel, p: int, z: int, kind: String, delta: int) -> void:
	if delta == 0 or int(state(duel).get("owner_resolve", 0)) <= 0:
		return
	net_rep_send_counter(duel, p, z, kind, delta)


static func set_stat_val(duel, p: int, z: int, atk_val: int, def_val: int, until_ep := true) -> void:
	if spell_unaffected(duel, p, z):
		return
	var st = state(duel)
	var k = "%d:%d" % [p & 1, z]
	var exp = turn_number(duel) if until_ep else -1
	if atk_val >= 0:
		st["set_atk"][k] = [atk_val, exp]
	if def_val >= 0:
		st["set_def"][k] = [def_val, exp]
	_net_send_stat(duel, 2 if until_ep else 3, p, z, atk_val, def_val)


## --- PHASE COUNTING: THE ONE CONVENTION (written 2026-12-17) -----------------------------
## Cards that count phases ("during the second Standby Phase after this effect's activation", "your next
## End Phase") had no stated rule, so every lane that met one worked out its own arithmetic. This is the
## rule. It is written in terms of what the ENGINE holds, because that is the only thing a later reader can
## check a card against.
##
## 1. THE COUNTER IS PER DUEL, NOT PER PLAYER. turn_number() reads one number that both players share and
##    that goes up by one at every turn handover (custom_duel_ops.gd:turn_number). "Next turn" is t + 1,
##    "the turn after" is t + 2, and the turn the effect resolves in is t - for BOTH players. There is no
##    per-player turn count, so a card that counts its controller's own turns counts every OTHER value of
##    this one, and a card that counts "turns" and a card that counts "phases" are two different jobs.
##
## 2. (turn, phase) IS A THRESHOLD, NOT AN APPOINTMENT. _run_delayed_tasks fires a task on the first tick
##    where `cur_t > turn` OR (`cur_t == turn` AND `cur_ph >= phase`) (custom_card_effects.gd:2270-2282).
##    So a task scheduled for a point that has ALREADY passed runs on the very next tick. Scheduling
##    (t, PHASE_SP) from Main Phase 1 of turn t does not mean "next Standby Phase" - it means "now".
##
## 3. THEREFORE, COUNTING FROM A RESOLUTION:
##      "the Nth Standby Phase after this effect's activation"
##        resolving at or after this turn's Standby Phase (cur_ph >= PHASE_SP): target turn t + N
##        resolving before it (Draw Phase, cur_ph == PHASE_DP):              target turn t + N - 1
##    The same subtraction applies to any other phase used as the yardstick, and it is the whole reason
##    two lanes guessed differently: the Draw Phase is the only one where the answer shifts.
##
## 4. WHOSE PHASE IS IT. The phase NUMBER says nothing about the player; the tick's turn_p does. A plain
##    schedule_delayed fires on whoever's Standby Phase reaches the threshold first, which for a task
##    scheduled during your own turn is the OPPONENT's. If the card says "your", use
##    schedule_delayed_on_turn_of with the owner's own next turn (t + 1 when it is the opponent's turn now,
##    t + 2 when it is yours) - that variant also requires cur_turn_p == turn_of (custom_card_effects.gd:2276-2278).
##
## WORKED EXAMPLES, all from boards this tree already runs:
##   - 3645 Infernal Gainer, "the second Standby Phase after this effect's activation", resolving in the
##     controller's Main Phase 1 of turn t: target (t + 2, PHASE_SP). Both players' Standby Phases count:
##     the opponent's at t + 1 is the FIRST one, the controller's at t + 2 is the SECOND. Resolving in the
##     Draw Phase of turn t instead: (t + 1, PHASE_SP), because this turn's Standby has not happened yet.
##   - 3696 (custom_effects_monsters_1.gd:2010) schedules (t, PHASE_EP): the End Phase of the SAME turn,
##     which is right only because the resolution is before the End Phase. From the End Phase itself the
##     same call would fire on the next tick.
##   - 2503 (custom_effects_monsters_1.gd:2179) schedules (t + 1, PHASE_EP): the End Phase of the NEXT turn.
##   - 3208 (custom_effects_monsters_1.gd:1951) schedules on_turn_of(t + 1, PHASE_SP, opp): the OPPONENT's
##     next Standby Phase, which the plain variant cannot express during the opponent's own turn.
##
## WHAT THIS RULE DOES NOT COVER, and a lane that needs it should stop rather than approximate:
##   - A card that counts one SPECIFIC player's phases every turn ("each of your Standby Phases") cannot be
##     expressed as a single scheduled task: it has to re-schedule itself from its own action, and the tick
##     is the once-per-turn. Written that way, the first one still obeys the arithmetic in rule 3.
##   - A card that counts phases ACROSS a control change or an extra turn, where the engine's turn counter no
##     longer says whose turn a past phase belonged to. There is no stored per-phase history, so "the Standby
##     Phase after the one in which control changed" has no source.
##   - Sub-phase ordering inside a turn beyond the six constants below (PHASE_DP..PHASE_EP). A card that
##     counts something finer than a phase is counting something this engine does not model.
##
static func schedule_delayed(duel, target_turn: int, target_phase: int, p: int, cid: int, action: String, data := {}) -> void:
	state(duel)["delayed"].append({
		"turn": target_turn,
		"phase": target_phase,
		"p": p & 1,
		"card_id": cid,
		"action": action,
		"data": data,
	})


## Like schedule_delayed, but the task only runs on a tick of player `turn_of`'s own turn (turn_p of the tick
## equals turn_of) and not before target_phase of that turn. Used for "during YOUR next Standby Phase" texts:
## the plain turn counter alone cannot tell whose Standby Phase it is.
static func schedule_delayed_on_turn_of(duel, target_turn: int, target_phase: int, p: int, cid: int, action: String, data := {}) -> void:
	state(duel)["delayed"].append({
		"turn": target_turn,
		"phase": target_phase,
		"p": p & 1,
		"turn_of": p & 1,
		"card_id": cid,
		"action": action,
		"data": data,
	})


# --- Deterministic RNG (Coin & Dice) -------------------------------------------------------------

## Random numbers for custom effects. Most custom effects resolve only on the owner's machine, so drawing from the
## shared engine stream (duel.rng) there would shift it on one machine only and desync later engine randomness
## (coin, dice, random picks) until the next shuffle command reseeds it. Custom effects use a private stream.
static func custom_rand(duel) -> int:
	var st: Dictionary = state(duel)
	var r: Variant = st.get("custom_rng", null)
	if r == null:
		r = MsvcRand.new()
		r.srand(0x5eed1234)
		st["custom_rng"] = r
	return int(r.rand())


## Phase effects run on both machines: reseed at every phase change so both draw the same sequence there.
static func reseed_custom_rand(duel, t: int, ph: int) -> void:
	var st: Dictionary = state(duel)
	var r: Variant = st.get("custom_rng", null)
	if r == null:
		r = MsvcRand.new()
		st["custom_rng"] = r
	# Counted so the harness witness can say how many times this cell's generator was overwritten from (turn, phase).
	# Test-only reader: nothing in the game reads rng_reseeds.
	st["rng_reseeds"] = int(st.get("rng_reseeds", 0)) + 1
	r.srand(0x5eed1234 ^ (t * 7919) ^ (ph * 104729))


## The coin the card's text promises, drawn the way the native tossers draw it. The custom layer spent the toss in code
## and told the presentation nothing, so a card reading "toss a coin" resolved with no coin on screen; the command only
## ever came from the native issuers (duel_port_j.gd:675, :692 and :908 for one coin, :930 for a multi-flip, and the
## battle coin at duel_port_m.gd:672). Operands are the native ones: `called` is the face the player named and `result`
## the face that counts, both 1 = Heads and 0 = Tails; the third operand is the loc/zone the coin flies from (0 when the
## toss belongs to no field card). Presentation only: it reads no state and spends no randomness, so a patched and an
## unpatched run of the same seed toss the same coin.
static func coin_present(duel, p: int, called: int, result: int, zone: int = 0) -> void:
	duel.issue(((p & 1) << 15) | 0xe0, called, result, zone)


## The multi-flip form of the same command: ONE 0xe1 carrying every flip as a bit, which is how the native three-flip
## tosser issues it (duel_port_j.gd:930, `bits |= 1 << i` when the flip is not heads). The presentation reads the bits
## as the coins' faces, so n flips are one command and never n commands.
static func coin_present_flips(duel, p: int, flips: Array, zone: int = 0) -> void:
	var bits: int = 0
	for i in flips.size():
		if int(flips[i]) == 0:
			bits |= 1 << i
	duel.issue(((p & 1) << 15) | 0xe1, 0, bits, zone)


static func coin_toss(duel, p := 0) -> int:
	var r = 0
	if duel.rng != null:
		r = custom_rand(duel) & 1
	else:
		r = randi() & 1
	# Second Coin Toss (2726) does NOT re-toss here. Its text is "عند القيام برمي عملة، يمكنك اختيار إعادة رمي
	# العملة" - the player MAY re-roll - and this function returns the coin synchronously, so an answer would only
	# arrive after the caller had already branched on the toss (measured on tip 88b461e6: with 2726 face-up the old
	# code re-tossed tails into heads, negated the attack and moved p1.lp 8000 -> 7500 with no prompt, and spent the
	# once-per-turn mark_opt the card grants the player). Until a caller can wait for the answer (coin_toss_then),
	# the card does nothing instead of choosing for the player.
	state(duel)["last_coin"] = r # 1 = Heads, 0 = Tails
	return r


## A coin toss that can WAIT for the player. Second Coin Toss (2726) is "يمكنك اختيار إعادة رمي العملة" - the player
## may re-roll - so when the first toss is tails and 2726 is face-up with its once-per-turn still free, the re-roll is
## OFFERED and only taken inside the yes callback. on_result gets the coin that counts (1 heads, 0 tails): it runs at
## once when nothing is asked, and later, when the answer arrives, when something is. So a caller whose consequence
## cannot wait for an answer must keep using coin_toss, which never re-rolls (see the note there).
static func coin_toss_then(duel, p := 0, on_result := Callable(), called := -1) -> void:
	p &= 1
	var r := 0
	if duel.rng != null:
		r = custom_rand(duel) & 1
	else:
		r = randi() & 1
	var done := func(v: int) -> void:
		state(duel)["last_coin"] = v # 1 = Heads, 0 = Tails
		coin_present(duel, p, v if called < 0 else int(called), v)
		if on_result.is_valid():
			on_result.call(v)
	state(duel)["last_coin"] = r
	# The re-roll is offered on EVERY toss, because the printed text is unconditional: "When a coin toss is
	# performed, you can choose to redo the coin toss. (If the toss involved multiple coin flips, redo all of them.)
	# You can only use the effect of "Second Coin Toss" once per turn." It used to be `if r == 0 and ...`, tails only.
	if has_faceup_id(duel, p, 2726) and can_opt(duel, p, 2726, 0):
		var reroll := func() -> void:
			mark_opt(duel, p, 2726, 0)
			var r2 := 0
			if duel.rng != null:
				r2 = custom_rand(duel) & 1
			else:
				r2 = randi() & 1
			done.call(r2)
		var keep := func() -> void:
			done.call(r)
		if ask_optional(duel, p, lang_text("رمية العملة الثانية: هل تريد إعادة رمي العملة؟",
				"Segunda Tirada de Moneda: ¿repetir el lanzamiento?", "Second Coin Toss: re-roll the coin?"), reroll, keep):
			return
	done.call(r)


## A coin toss whose card text says "call it": the player NAMES the face before the coin is thrown, the toss follows, and
## the consequence still receives the coin that counts (1 heads, 0 tails), so a caller that branches on the face keeps
## working. state["last_coin_call"] holds the called face for the cards whose text reads "if you call it right";
## coin_call_right() compares it with the coin that counted. Second Coin Toss (2726) is unaffected: its offer is made
## after the call, inside coin_toss_then, and a re-roll changes the coin, never the call.
static func coin_toss_call_then(duel, p := 0, on_result := Callable()) -> void:
	p &= 1
	var called := func(token) -> void:
		state(duel)["last_coin_call"] = int(token)
		coin_toss_then(duel, p, on_result, int(token))
	ask_pick(duel, p, lang_text("ارمِ العملة واختر الوجه", "Lanza la moneda y elige la cara", "Toss a coin and call it"),
		[lang_text("صورة", "Cara", "Heads"), lang_text("كتابة", "Cruz", "Tails")], [1, 0], called)


## True when the face the player called is the face that counted. A card whose path never asked reads heads as the
## called face, which is what every "call it" handler assumed before the call existed, so a caller converted to the
## right/wrong reading keeps its old behaviour when nothing asked.
static func coin_call_right(duel) -> bool:
	var st: Dictionary = state(duel)
	return int(st.get("last_coin_call", 1)) == int(st.get("last_coin", -1))


## The multi-flip form of coin_toss_then: n flips are ONE toss, so Second Coin Toss (2726) offers one re-roll and a
## taken re-roll redoes ALL n flips. The offer is UNCONDITIONAL, because the card's printed text is:
## "When a coin toss is performed, you can choose to redo the coin toss. (If the toss involved multiple coin flips,
## redo all of them.) You can only use the effect of "Second Coin Toss" once per turn." - nothing in it depends on
## what the flips showed, so a toss of three heads is offered like any other. on_flips gets the flips that count, in
## order, 1 = Heads and 0 = Tails.
static func coin_toss_n_then(duel, p := 0, n := 1, on_flips := Callable()) -> void:
	p &= 1
	var flips_n: int = max(int(n), 1)
	var roll := func() -> Array:
		var out: Array = []
		for _i in flips_n:
			if duel.rng != null:
				out.append(custom_rand(duel) & 1)
			else:
				out.append(randi() & 1)
		return out
	var first: Array = roll.call()
	var done := func(flips: Array) -> void:
		state(duel)["last_coin"] = int(flips[flips.size() - 1]) # the last flip, for readers of the single-coin key
		coin_present_flips(duel, p, flips)
		if on_flips.is_valid():
			on_flips.call(flips)
	state(duel)["last_coin"] = int(first[first.size() - 1])
	if has_faceup_id(duel, p, 2726) and can_opt(duel, p, 2726, 0):
		var reroll := func() -> void:
			mark_opt(duel, p, 2726, 0)
			done.call(roll.call())
		var keep := func() -> void:
			done.call(first)
		if ask_optional(duel, p, lang_text("رمية العملة الثانية: هل تريد إعادة رمي العملة؟",
				"Segunda Tirada de Moneda: ¿repetir el lanzamiento?", "Second Coin Toss: re-roll the coin?"), reroll, keep):
			return
	done.call(first)


static func dice_roll(duel, p := 0) -> int:
	var r = 1
	if duel.rng != null:
		r = (custom_rand(duel) % 6) + 1
	else:
		r = (randi() % 6) + 1
	state(duel)["last_die"] = r
	# Dice Re-Roll (3068): una vez por turno, el lanzamiento se puede repetir.
	var dr_t: int = turn_number(duel)
	for dr_pl in 2:
		var dr_pf: Dictionary = pflags(duel, dr_pl)
		if int(dr_pf.get("dice_reroll_turn", -1)) != dr_t or int(dr_pf.get("dice_reroll_used_turn", -1)) == dr_t:
			continue
		dr_pf["dice_reroll_used_turn"] = dr_t
		if duel.rng != null:
			r = (custom_rand(duel) % 6) + 1
		else:
			r = (randi() % 6) + 1
		state(duel)["last_die"] = r
		break
	return r


static func declare_win(duel, winner_p: int) -> void:
	winner_p &= 1
	var st = state(duel)
	st["pending_win"] = winner_p
	if is_joey(duel):
		set_lp(duel, 1 - winner_p, 0)
	else:
		set_lp(duel, 1 - winner_p, 0)
		duel.f53d730(1)


# --- Card & Zone Mutations (Core + Joey Safe Primitives) -----------------------------------------

static func draw(duel, p: int, count: int) -> int:
	p &= 1
	if count <= 0:
		return 0
	var deck_n = pile_count(duel, p, LOC_DECK)
	if deck_n <= 0:
		declare_win(duel, 1 - p)
		return 0
	var actual = mini(count, deck_n)
	var hand_before := pile_count(duel, p, LOC_HAND)
	if is_joey(duel):
		duel.f578b60(p, actual)
	else:
		duel.f54f470(p, actual)
	if count > deck_n:
		declare_win(duel, 1 - p)
	return actual


## Robo que se replica por paquetes (0xf0c2, deck -> mano, por id de carta) en vez de por el comando del motor, que no
## llega al rival cuando el efecto lo resuelve la maquina del dueno. Fuera de la red es un robo normal.
## on_draw for a draw that only THIS machine runs online (the other machine gets the moved cards, not an on_draw call):
## counters and flags on_draw sets on the opponent's cards (Silent Magician LV4 / Zero) must be sent, so owner_resolve is raised
## around it. Offline and in a received (net_apply) draw net_rep_active is false and this is a plain on_draw.
static func on_draw_replicated(duel, p: int, count: int) -> void:
	if not net_rep_active(duel):
		CustomCardEffects.on_draw(duel, p, count)
		return
	var st_d = state(duel)
	st_d["owner_resolve"] = int(st_d.get("owner_resolve", 0)) + 1
	CustomCardEffects.on_draw(duel, p, count)
	st_d["owner_resolve"] = maxi(0, int(st_d.get("owner_resolve", 0)) - 1)


static func draw_replicated(duel, p: int, count: int) -> int:
	p &= 1
	if count <= 0:
		return 0
	if not net_rep_active(duel):
		return draw(duel, p, count)
	var deck_n: int = pile_count(duel, p, LOC_DECK)
	if deck_n <= 0:
		declare_win(duel, 1 - p)
		return 0
	var actual: int = mini(count, deck_n)
	var drawn: int = 0
	for _k in actual:
		if move_pile_card(duel, p, LOC_DECK, 0, p, LOC_HAND) > 0:
			drawn += 1
	if drawn > 0:
		on_draw_replicated(duel, p, drawn)
	if count > deck_n:
		declare_win(duel, 1 - p)
	return drawn


static func mill(duel, p: int, count: int, trigger := 1) -> int:
	p &= 1
	if count <= 0:
		return 0
	var deck_n = pile_count(duel, p, LOC_DECK)
	var actual = mini(count, deck_n)
	if actual <= 0:
		return 0
	if is_joey(duel):
		duel.f578bb0(p, actual, trigger)
	else:
		duel.f54f4c0(p, actual, trigger)
	return actual


static func shuffle_deck(duel, p: int) -> void:
	p &= 1
	if pile_count(duel, p, LOC_DECK) <= 1:
		return
	if int(state(duel).get("net_apply", 0)) > 0:
		return  # el rival aplica el orden que envio el que resuelve (0xf0c3)
	if is_joey(duel):
		duel.f568d80(p, 3)
	else:
		duel.f5426d0(p, 3)
	net_rep_send_order(duel, p)


static func _core_take_pile_entry(duel, p: int, loc: int, i: int, out_addr: int) -> bool:
	p &= 1
	var m: DuelMem = duel.m
	var q = p * DuelMem.PLAYER_SIZE
	if i < 0 or i >= pile_count(duel, p, loc):
		return false
	match loc:
		LOC_HAND:
			var addr: int = duel.f5419b0(p, LOC_HAND, i)
			duel.f541cb0(out_addr, addr)
			m.set_u32(addr, m.u32(addr) & 0xfffff000)
			duel.f544e00(p)
			return true
		LOC_DECK:
			return duel.f542790(p, i, out_addr) != 0
		LOC_GRAVE:
			return duel.f544740(p, i, out_addr) != 0
		LOC_BANISH:
			duel.f541cb0(out_addr, duel.f5419b0(p, LOC_BANISH, i))
			return duel.f544a80(p, i) != 0
		LOC_FUSION:
			var count_at = 0xa11949 + q
			var n: int = m.u8(count_at)
			if i >= n:
				return false
			var at = 0xa12378 + q + i * 4
			duel.f541cb0(out_addr, at)
			m.set_u8(count_at, n - 1)
			var j = i
			while j < m.u8(count_at):
				duel.f541cb0(at, at + 4)
				j += 1
				at += 4
			return true
	return false


static func _core_put_pile_entry(duel, p: int, loc: int, entry_addr: int, to_bottom := false) -> void:
	p &= 1
	match loc:
		LOC_HAND:
			duel.f544c50(p, entry_addr)
		LOC_DECK:
			if to_bottom:
				duel.f5425a0(p, entry_addr)
			else:
				duel.f542520(p, entry_addr)
		LOC_GRAVE:
			# Preserve original owner bit
			var owner: int = (duel.m.u32(entry_addr) >> 12) & 1
			var old: int = duel.m.u32(entry_addr)
			duel.m.set_u32(entry_addr, (old & 0xffffefff) | (p << 12))
			duel.f544300(entry_addr)
			if owner != p:
				pass
		LOC_BANISH:
			duel.f5443a0(entry_addr)
		LOC_FUSION:
			duel.f5425e0(p, entry_addr)


static func _present(duel, kind: String, data: Dictionary = {}) -> void:
	if duel == null:
		return
	if is_joey(duel):
		var ev: Dictionary = data.duplicate(true)
		ev["kind"] = kind
		duel.events.append(ev)
	elif duel.has_method("present"):
		duel.present(kind, data)


static func move_pile_card(duel, from_p: int, from_loc: int, i: int, to_p: int, to_loc: int, to_bottom := false, quiet := false, ignore_necrovalley := false) -> int:
	from_p &= 1
	to_p &= 1
	if i < 0 or i >= pile_count(duel, from_p, from_loc):
		return 0
	# Necrovalley (2846): "Negate any card effect that would move a card in the GY to a different place." Until now the
	# only Graveyard guard in the tree sat inside special_summon_from_pile, so the port's other routes out of the
	# Graveyard (banish, to the hand, to the Deck) went through here unguarded: measured 2026-12-09, banish_from_pile
	# with Necrovalley face up moved the card out (ret 1136, GY 1 -> 0, banish pile 0 -> 1). The guard belongs at this
	# level because every pile-to-pile move in the port passes through this function. A GY-to-GY move is not "a
	# different place" and stays allowed (custom_effects_spells.gd:1979 relies on that).
	# NOT covered here: the engine's own native moves out of the Graveyard (the f54e340 / f54ca50 family and the op
	# paths), which never enter this function. This guard covers the port's routes, not the binary's.
	# ignore_necrovalley is for the port undoing its own bookkeeping, which is not a card effect: the one caller today
	# is abort_ritual_selection (duel_base.gd), putting back the materials a cancelled ritual selection consumed.
	if not ignore_necrovalley and from_loc == LOC_GRAVE and to_loc != LOC_GRAVE and is_necrovalley_active(duel):
		return 0
	var tmp: int = duel.m.local(4)
	var idx: int = pile_idx(duel, from_p, from_loc, i)
	var cid: int = raw_id(duel, idx)
	if is_joey(duel):
		var src: int = duel.f5700f0(from_p, from_loc, i)
		duel.f5675c0(tmp, src)
		duel.f570790(from_p, from_loc, i)
		var arg = 1 if (to_loc == LOC_DECK and to_bottom) else 0
		duel.f5708d0(to_p, to_loc, arg, tmp)
	else:
		if not _core_take_pile_entry(duel, from_p, from_loc, i, tmp):
			return 0
		if from_loc == LOC_GRAVE and to_loc == LOC_GRAVE:
			_put_core_gy_without_send(duel, to_p, tmp)
		else:
			_core_put_pile_entry(duel, to_p, to_loc, tmp, to_bottom)
	net_rep_send_move(duel, 0, from_p, from_loc, i, to_p, to_loc, to_bottom, cid, 0, 0)
	if to_loc == LOC_BANISH:
		note_banished(duel, to_p, cid)
	if to_loc == LOC_GRAVE:
		var list: Array = state(duel)["sent_gy_this_turn"][to_p]
		list.append(cid)
		# Skull Invitation (0x51a): el motor lo avisa en sus envios al Cementerio, pero estos
		# movimientos (mazo, mano...) no pasan por el, asi que se avisa aqui: 300 por carta.
		if int(state(duel).get("net_apply", 0)) == 0:  # los puntos de vida los replica el motor
			if is_joey(duel):
				duel.f59d6e0(to_p, 1)
			else:
				duel.f56e2e0(to_p, 1)
	# quiet: movimiento interno (el orden del mazo que envia 0xf0c3). No se presenta: una carta que sale y vuelve
	# al mazo por cada carta del mazo hacia parpadear el contador del mazo en la maquina que aplica el paquete.
	if not quiet:
		var dst_slot: int = 0 if to_bottom else maxi(0, pile_count(duel, to_p, to_loc) - 1)
		_present(duel, "move", {
			"p": from_p,
			"card": cid,
			"from": (from_p & 1) | ((from_loc & 0xf) << 1) | ((i & 0xff) << 5),
			"to": (to_p & 1) | ((to_loc & 0xf) << 1) | ((dst_slot & 0xff) << 5) | 0x8000,
			"reason": 0,
		})
		sync_visuals(duel)
	return idx


## Cards banished this turn through the custom ops (D.D. Scout Plane 3090 checks it in the End Phase).
static func note_banished(duel, p: int, cid: int) -> void:
	var rec: Dictionary = state(duel).get_or_add("banished_rec", {})
	var t: int = turn_number(duel)
	if int(rec.get("t", -1)) != t:
		rec.clear()
		rec["t"] = t
	var key: String = str(p & 1)
	var lst: Array = rec.get_or_add(key, [])
	lst.append(cid)


## ID SPACES IN THIS CODEBASE - an id that crosses a boundary is not the id you started with, so key a
## record on the exact value the consumer is handed and never on the id you had upstream. The three seen so far:
##   passcode         the printed card number (63362460), what a player or a card database knows it by.
##   card id          the pool's own id for the card (3641), what the plan tables, fixtures and raw_id() return.
##   pool row index   what a pile entry actually stores (2014 for card 3641), what f56b9e0 is handed.
## raw_id(duel, row) is cards.id_of(row) with a mask and a zero guard, so both take the row index and agree:
## measured 2026-12-08 on a live duel, id_of(2013) = raw_id(d, 2013) = 3628 and id_of(1170) = 2555.
## A record keyed in the wrong space does not fail loudly: it silently matches nothing, and the cell that was
## meant to prove it can still go green on a default.
## Internal ids that were already in each Graveyard when the current turn began (snapshot taken at the
## turn-start reset, custom_card_effects.gd). 3628 Destiny HERO - Disk Commander reads it: "cannot be Special
## Summoned from the GY the turn it was sent there" means a card in the GY that is NOT in this snapshot arrived
## this turn, so the engine's own revive legality (f56b9e0) refuses it. A snapshot of the pile cannot go stale,
## unlike a record about the pile that has to be kept in sync with it. Known limitation: a card that was in the
## GY at turn start, was revived, then was destroyed and sent back to the GY in the same turn is still in the
## snapshot and reads as revivable, which is more permissive than the printed text.
static func snapshot_graves(duel) -> void:
	var snap: Array = [[], []]
	for p in 2:
		var lst: Array = snap[p]
		for i in pile_count(duel, p, LOC_GRAVE):
			lst.append(pile_idx(duel, p, LOC_GRAVE, i))
	state(duel)["gy_snapshot"] = snap


## Cards whose own text forbids being Special Summoned from the Graveyard the turn they were sent there.
## These are CARD IDS, the space raw_id returns; the Graveyard pile stores the pool row index instead.
const GY_SS_BLOCKED_IDS := [3628]


static func gy_revive_blocked(duel, p: int, internal_id: int) -> bool:
	if internal_id <= 0:
		return false
	# The pile stores the pool row index (2013 for card 3628) and the list above holds card ids, so translate
	# before comparing. Without this the gate refuses EVERY card that entered the Graveyard this turn, which is
	# legal in the real game and was legal here before the clause existed.
	# cards.id_of takes the row index and returns the card id - the same call raw_id makes, with the mask and the
	# zero guard written out. Measured on a live duel: id_of(2013) = 3628. Do not "correct" this to a passcode lookup.
	var cid: int = duel.cards.id_of(internal_id & 0xfff) & 0xffff
	if not (cid in GY_SS_BLOCKED_IDS):
		return false
	var snap: Array = state(duel).get("gy_snapshot", [])
	if snap.size() < 2:
		return false
	return not (internal_id in (snap[p & 1] as Array))


static func was_banished_this_turn(duel, p: int, cid: int) -> bool:
	var rec: Dictionary = state(duel).get("banished_rec", {})
	if int(rec.get("t", -1)) != turn_number(duel):
		return false
	var lst: Array = rec.get(str(p & 1), [])
	return cid in lst


## Playfield look for custom Field Spells. The drawn field follows the terrain nibble at 0xa133ec; the engine only sets it
## for the native field cards (f542ce0), so the extra Field Spells never changed it. terrain ids: 0 normal, 2 wasteland,
## 3 mountain, 5 sea, 6 dark, 7 sanctuary, 11 desert, 12 shine, 13 dark (see duel_field_visual.gd NAMES).
## 3292 Neo Space -> 6 [yami]: its artwork is a dark starfield and yami is the only dark terrain the Yugi pack has.
## 3254 Ojama Country -> 4 [sougen]: grassland, which is what the card art shows.
## 3797 Clock Tower Prison -> 6 [yami]: a clock tower at night, and the same dark terrain 3292 was given for a dark
## starfield. TERRAIN ONLY: it has no row in CUSTOM_ART_IDS because assets/field_art/fie_custom_3797.jpg does not exist,
## and an art row pointing at a missing file is a row that does nothing. When that asset lands, append the id there -
## that const is append-only and positional.
## 2619 Mound of the Bound Creator -> 2 [wasteland]: the drawn field in assets/field_art/fie_custom_2619.jpg is broken
## grey-brown rock and rubble, not sand, so wasteland is the terrain that matches it and desert is not.
## 3798 Dark City at Midnight -> 6 [yami]: a city at night, the same dark terrain 3292 and 3797 were given. TERRAIN
## ONLY for the same reason as 3797: there is no fie_custom_3798.jpg, so there is no art row for it either.
## BOTH ROWS WERE MISSING while the cards themselves had terrain effects, which is the case this const cannot express:
## a Field Spell whose switch works and whose drawn field never changes.
const CUSTOM_FIELD_TERRAIN := {2846: 6, 2697: 5, 2576: 7, 2577: 7, 2645: 3, 2646: 3, 2680: 11, 2760: 12, 3078: 13, 3610: 6, 3915: 6, 3292: 6, 3254: 4, 3797: 6, 2619: 2, 3798: 6}


## Index+1 into duel_field_visual CUSTOM_ART_IDS of the face-up custom Field Spell that has its own background, else 0.
## APPEND ONLY: the code is positional (find(id) + 1 here, read back as `id >> 4` in duel_field_visual.texture_for),
## so inserting or reordering a row renumbers the background of every card after it. The value travels as
## `want | (art << 4)` and is masked & 0x1ff in duel_field_visual.normalize, so art codes 1..31 fit: the 16 rows
## below reach code 16, which is the first one that needs the fifth bit.
const CUSTOM_ART_IDS := [2846, 2576, 2577, 2645, 2646, 2680, 2697, 2760, 3078, 2619, 3915, 3292, 3254, 3610, 3797, 3798]


static func custom_art_code(duel) -> int:
	if duel == null:
		return 0
	return int(state(duel).get("custom_art", 0))


static func refresh_field_terrain(duel) -> void:
	if duel == null:
		return
	var want := 0
	var art := 0
	var field_card_id := -1
	var native_field := false
	for fp in 2:
		if not is_face_up(duel, fp, 10):
			continue
		var fid := zone_id(duel, fp, 10)
		if CUSTOM_FIELD_TERRAIN.has(fid):
			want = int(CUSTOM_FIELD_TERRAIN[fid])
			field_card_id = fid
		elif fid < 2500:
			native_field = true
		if CUSTOM_ART_IDS.has(fid):
			art = CUSTOM_ART_IDS.find(fid) + 1
	if native_field:
		art = 0
	var st: Dictionary = state(duel)
	var cur := int(st.get("custom_terrain", 0))
	var cur_art := int(st.get("custom_art", 0))
	var cur_field_card_id := int(st.get("custom_field_card_id", -1))
	if native_field or (want == cur and art == cur_art and field_card_id == cur_field_card_id):
		if native_field and (cur != 0 or cur_art != 0 or cur_field_card_id >= 0):
			st["custom_terrain"] = 0
			st["custom_art"] = 0
			st["custom_field_card_id"] = -1
		return
	st["custom_terrain"] = want
	st["custom_art"] = art
	st["custom_field_card_id"] = field_card_id
	if not is_joey(duel):
		var v: int = duel.m.u16(0xa133ec)
		duel.m.set_u16(0xa133ec, v ^ (((v & 0xff) ^ want) & 0xf))
	var change := {"p": 0, "a": want | (art << 4)}
	# Snapshot the card with the transition: animation playback may run after the field changes again.
	if field_card_id >= 0:
		change["field_card_id"] = field_card_id
	_present(duel, "cmd11", change)



static func sync_visuals(duel) -> void:
	if duel == null:
		return
	if is_joey(duel):
		duel.events.append({"kind": "table_sync"})
	elif duel.has_method("present"):
		duel.present("table_sync", {})


static func _count_dragon_discard(duel, p: int, idx: int) -> void:
	p &= 1
	if idx == 0 or int(pflags(duel, p).get("super_rejuv_turn", -1)) != turn_number(duel):
		return
	if ctype(duel, idx) == 1: # Dragon
		var pf = pflags(duel, p)
		set_pflag_net(duel, p, "dragons_discarded_turn", int(pf.get("dragons_discarded_turn", 0)) + 1)


static func discard_hand_slot(duel, p: int, hand_i: int, trigger := 1) -> int:
	p &= 1
	if hand_i < 0 or hand_i >= pile_count(duel, p, LOC_HAND):
		return 0
	var idx = pile_idx(duel, p, LOC_HAND, hand_i)
	_count_dragon_discard(duel, p, idx)
	if is_joey(duel):
		move_pile_card(duel, p, LOC_HAND, hand_i, p, LOC_GRAVE)
	elif duel.f543010(0, 0x453) > 0 or duel.f543010(1, 0x453) > 0:
		duel.f54e680(p, hand_i, trigger, 1)
	else:
		# The engine's own discard (f54e680) is a queued command applied by hand slot later, so a discard issued while a
		# summon or another discard is in progress hit the wrong card. The card is moved by its exact entry instead, and
		# the engine's discard triggers are kept.
		var d_addr: int = duel.f5419b0(p, LOC_HAND, hand_i)
		var d_e32: int = duel.m.u32(d_addr)
		var d_eid: int = duel.effect_card_id(d_e32 & 0xfff)
		move_pile_card(duel, p, LOC_HAND, hand_i, p, LOC_GRAVE)
		var d_activate: bool = d_eid in [0x1de, 0x412, 0x4da] or (d_eid in [0x215, 0x1ce] and trigger != 0 and ((d_e32 >> 12) & 1) == p)
		if d_activate:
			duel.f53baa0((((d_e32 & 0xfffff74d) << 19) | (d_e32 & 0xfff) | 0x3a6e0000) & 0xffffffff, 0)
		duel.f56e050(1 - p, 1)
	return idx


## Discards up to `count` cards (all by default) from the hand, from the last slot down. Core's discard does not
## remove the card from the pile right away, so never loop on pile_count() here.
static func discard_hand_n(duel, p: int, count := 99) -> void:
	var n: int = mini(count, pile_count(duel, p & 1, LOC_HAND))
	var i: int = pile_count(duel, p & 1, LOC_HAND) - 1
	while n > 0 and i >= 0:
		discard_hand_slot(duel, p & 1, i)
		i -= 1
		n -= 1


static func discard_random(duel, p: int, count := 1) -> int:
	p &= 1
	var done = 0
	for _k in count:
		var n = pile_count(duel, p, LOC_HAND)
		if n <= 0:
			break
		var r: int = (custom_rand(duel) % n) if duel.rng != null else (randi() % n)
		if discard_hand_slot(duel, p, r, 1) > 0:
			done += 1
	return done


static func send_zone_to_gy(duel, p: int, z: int) -> bool:
	p &= 1
	var idx = zone_idx(duel, p, z)
	if idx == 0:
		return false
	if wildheart_trap_immune(duel, p, z) or spell_immune_at(duel, p, z) or trap_immune_at(duel, p, z):
		return false
	var cid = raw_id(duel, idx)
	var was_monster: bool = is_monster(duel, idx)
	var nt_was_up: int = 1 if is_face_up(duel, p, z) else 0 # 3941 Nightmare Throne clause 2 reads it before the removal
	if is_joey(duel):
		duel.f577b30(p, z)
	else:
		var tmp: int = duel.m.local(4)
		duel.f541cb0(tmp, DuelMem.zone(p, z))
		var pbit = 0x8000 if p != 0 else 0
		if cid >= 0x780 and cid < 2000:
			duel.f54e250(p, z, 1)
		else:
			# No port announces this card's departure on this route (it is a send, not a destroy), so it names
			# itself "send" and the write site dispatches the sent-to-the-Graveyard trigger for it.
			duel.f544300(tmp, {}, "send")
			duel.f54ca50(p, z, 1)
			duel.f542c40(p, z)
			if duel.has_method("present"):
				duel.present("zone_clear", {"p": p, "zone": z, "card": cid})
			duel.issue(pbit | 0x90, z, 0, 0)
			# Command 0x90 is a no-op for the receiving machine, so the clear above only happened here. The opponent's
			# machine sends the same card to its Graveyard when it applies this packet (op 22).
			net_rep_send_move(duel, 22, p, z, 0, p, 0, false, cid, 0, z)
	clear_zone_state(duel, p, z)
	state(duel)["sent_gy_this_turn"][p].append(cid)
	state(duel)["sent_gy_field_this_turn"][p].append(cid)
	# This path skips the on_sent_to_gy dispatch that destruction reaches. Ra must still wake Immortal Phoenix (2504) in the GY.
	if cid == 2501 and zone_idx(duel, p, z) == 0:
		CustomEffectsMonsters1.on_sent_to_gy(duel, p, cid, LOC_FIELD_MONSTER, false)
	# Fatal Abacus (2769) / Coffin Seller (2860): "each time a monster is sent from the field to the GY".
	# Only a monster leaving the field counts, so a Spell/Trap sent from its zone stays silent.
	if was_monster:
		CustomEffectsTraps.on_monster_sent_to_gy(duel, p, cid, true)
	CustomEffectsHorus.on_left_field(duel, p, cid, int(state(duel).get("effect_source_p", -1)) == 1 - p, z)
	CustomEffectsMonsters2.on_left_field(duel, p, cid)
	CustomEffectsSpells.on_yubel_left_by_effect(duel, p, cid, z, nt_was_up) # 3941 Nightmare Throne clause 2
	sync_visuals(duel)
	return true


## Negates the attack that is being declared and ends the battle, the same two commands the
## original issues for its own attack-cancelling cards (Core FUN_005595f0, Joey FUN_0058cf50):
## 0x35 releases the attacker, 0x37 closes the battle. Works for both engines.
static func negate_attack(duel, effect_p: int, atk_p: int, atk_z: int) -> bool:
	if atk_z < 0 or atk_z >= 5:
		return false
	var atk_bit: int = 0x8000 if (atk_p & 1) != 0 else 0
	var eff_bit: int = 0x8000 if (effect_p & 1) != 0 else 0
	if is_joey(duel):
		duel.f5b9170(atk_bit | 0x35, atk_z, 1, 0)
		duel.f5b9170(eff_bit | 0x37, 0, 0, 0)
	else:
		duel.issue(atk_bit | 0x35, atk_z, 1, 0)
		duel.issue(eff_bit | 0x37, 0, 0, 0)
	return true


## END THE BATTLE PHASE from an effect. The engine already had negate_attack (0x35 release the attacker,
## 0x37 close the battle) and nothing that leaves the phase: after negate_attack the opponent can declare a
## second attack in the same Battle Phase, which is not what 3914 Wotan's Judgment clause 2 prints ("negate the
## attack and end the Battle Phase"). 3914 calls it, after negate_attack, since 2026-12-12 (custom_effects_traps.gd).
## This is the engine's OWN phase change, not a byte write: Core command 0x50-0x55 -> DuelCmds.f402840
## (duel/core/duel_cmds.gd:479), Joey command 0x2d-0x32 -> JoeyPortY._c5b9470_31 (duel/joey/joey_port_y.gd:717)
## -> JoeyPortG.f404920 (duel/joey/joey_port_g.gd:141), which also drops the Battle-Phase object on the way out.
## THE GUARD IS PART OF THE FACILITY, not defensive noise: a primitive that ends whatever phase it is called in
## is a different card (a Main-Phase ender) and would silently rewrite every clause that calls it from the wrong
## step. Called outside the Battle Phase it does nothing and returns false, so a caller can tell the two apart.
static func end_battle_phase(duel, effect_p: int) -> bool:
	if phase(duel) != PHASE_BP:
		return false
	var bit: int = 0x8000 if (effect_p & 1) != 0 else 0
	if is_joey(duel):
		duel.f5b9170(bit | (0x2d + PHASE_M2), 0, 0, 0)
	else:
		duel.issue(bit | (0x50 + PHASE_M2), 0, 0, 0)
	return true


## WHICH EFFECT PUT A MONSTER IN A ZONE. Tri-state on purpose, because two answers are not enough: a clause that
## only knows "this card" and "not this card" answers NO from a machine that cannot see the summoner.
##   "id"      - a custom card's resolution is in progress and it is this one (state["resolving_card"], written once
##               per resolution at custom_card_effects.gd:471).
##   "none"    - no resolution is in progress, so the zone was not gained by a card effect here (setup placement, or a
##               monster that was already on the field): a clause can read this as a real "not summoned by an effect".
##   "unknown" - a NATIVE resolution is in progress (state["native_src"], written at duel_port_f.gd invoke_original).
##               Nothing in this tree ties a zone gain to a native card's effect, so the clause must REFUSE on this
##               state rather than deny: 3908 Erda clause 2 ("Special Summoned by a Valkyrie card's effect") is the
##               first clause that needs the distinction, and a native summoner (Monster Reborn 1008) is the case
##               that makes "unknown" reachable.
## Derived at the read site on purpose. The raw placement primitive f5422b0 (Core) / f568610 (Joey) has 27 call
## sites against 14 dispatch points of on_summon_or_flip, and exactly ONE custom arrival is wired to that hook
## (special_summon_from_pile). Stamping a flag at every gain point would be a 27-site change that stays silently
## empty wherever it was missed, and a cell on the wired path would not see the miss. One of those 27 sites must
## NOT stamp even if someone later does stamp: net_apply_zone_move (custom_duel_ops.gd:4837) replays the other
## machine's already-resolved move, so a source written there would name the replayer instead of the summoner.
## ONE registration point for the reader, for a test that has to read it from INSIDE a native resolution - the only
## moment the answer is "unknown" rather than "none", because the native window (state["native_src"]) is erased when
## the resolution returns. Nothing in the game installs it: it is empty in every normal duel, and the placement
## primitive only asks whether it is valid. A test that installs it must clear it again when it is done.
static var summon_source_watch: Callable = Callable()


static func summon_source(duel, p: int, z: int) -> Dictionary:
	p &= 1
	if z < 0 or z >= 5 or zone_idx(duel, p, z) == 0:
		return {"state": "none", "cid": 0}
	var st: Dictionary = state(duel)
	# The record first: a native summon is placed after its own window has closed, so the zone flag is the only place
	# its source survives to the gain point (written at duel_port_f invoke_original, consumed at f5422b0).
	var rec: int = int(zflags(duel, p, z).get("summoned_by", 0))
	if rec > 0:
		return {"state": "id", "cid": rec}
	var rc: Variant = st.get("resolving_card", null)
	if rc is Dictionary and int((rc as Dictionary).get("cid", 0)) > 0:
		return {"state": "id", "cid": int((rc as Dictionary).get("cid", 0))}
	var ns: Variant = st.get("native_src", null)
	if ns is Dictionary:
		return {"state": "unknown", "cid": int((ns as Dictionary).get("cid", 0))}
	return {"state": "none", "cid": 0}


## The reader a clause uses when it only wants "was this the card named X". An UNKNOWN source answers false, so a
## clause that must refuse on unknown has to read summon_source directly - the two are not interchangeable.
static func summoned_by_id(duel, p: int, z: int, cid: int) -> bool:
	var s: Dictionary = summon_source(duel, p, z)
	return str(s.get("state", "")) == "id" and int(s.get("cid", 0)) == cid


## Battle damage that player recv_p would take from the attack atk_p/atk_z against def_p/def_z
## (def_z < 0 = direct attack). Mirrors the engine's own rule: ATK vs ATK, ATK vs DEF only with
## piercing. Used to decide whether Nutrient Z can be activated.
## Susa Soldier (2733): the Battle Damage it inflicts is halved (rounded up). `inf_p/inf_z` is the monster inflicting it.
static func scale_battle_damage(duel, inf_p: int, inf_z: int, amount: int) -> int:
	if amount > 0 and inf_z >= 0 and inf_z < 5 and zone_idx(duel, inf_p, inf_z) != 0 and is_face_up(duel, inf_p, inf_z) \
			and zone_id(duel, inf_p, inf_z) == 2733 and not is_skill_drain_active(duel):
		return (amount + 1) / 2
	return amount


static func battle_damage_to(duel, recv_p: int, atk_p: int, atk_z: int, def_p: int, def_z: int) -> int:
	var amount: int = _battle_damage_calc(duel, recv_p, atk_p, atk_z, def_p, def_z)
	amount = scale_battle_damage(duel, atk_p if (recv_p & 1) != (atk_p & 1) else def_p, atk_z if (recv_p & 1) != (atk_p & 1) else def_z, amount)
	# Rod of the Mind's Eye (3079): el dano de batalla del monstruo equipado pasa a ser 1000.
	if amount > 0 and equipped_with(duel, atk_p, atk_z, 3079):
		return 1000
	# Masked HERO Anki (3248): the battle damage of its DIRECT attack is halved, and this is the path that announces
	# the amount (custom_card_effects.gd passes -1 for a direct attack). The applied damage is halved in
	# battle_damage_final; the two must agree or a prompt offers a number the duel then does not take.
	if amount > 0 and def_z < 0 and atk_z >= 0 and atk_z < 5 and zone_id(duel, atk_p, atk_z) in [3248, 3927] and not is_skill_drain_active(duel):
		return (amount + 1) / 2
	return amount


## Verdadero si el monstruo en p/z lleva equipada la carta cid.
## "During damage calculation only" ATK bonus: applied as a temporary ATK change when the damage calculation starts and taken back by
## end_battle_atk when the battle ends (a negative entry cancels it, so the owner's replicated op 5 packets stay symmetric).
static func add_battle_atk(duel, p: int, z: int, delta: int) -> void:
	if delta == 0 or zone_idx(duel, p, z) == 0:
		return
	add_stat_mod(duel, p, z, delta, 0, true)
	state(duel).get_or_add("battle_atk_mods", []).append({"p": p & 1, "z": z, "delta": delta, "idx": zone_idx(duel, p, z), "turn": turn_number(duel)})


## Battle DEF change (Timaeus the Knight of Destiny 3512), undone in end_battle_atk together with the ATK changes.
static func add_battle_def(duel, p: int, z: int, delta: int) -> void:
	if delta == 0 or zone_idx(duel, p, z) == 0:
		return
	add_stat_mod(duel, p, z, 0, delta, true)
	state(duel).get_or_add("battle_def_mods", []).append({"p": p & 1, "z": z, "delta": delta, "idx": zone_idx(duel, p, z), "turn": turn_number(duel)})


static func end_battle_atk(duel) -> void:
	var mods: Array = state(duel).get("battle_atk_mods", [])
	state(duel)["battle_atk_mods"] = []
	# 3512's once-per-battle gate ends with the battle.
	state(duel)["kod_battle_used"] = []
	var dmods: Array = state(duel).get("battle_def_mods", [])
	state(duel)["battle_def_mods"] = []
	for dmd in dmods:
		if int(dmd["turn"]) == turn_number(duel) and zone_idx(duel, int(dmd["p"]), int(dmd["z"])) == int(dmd["idx"]):
			add_stat_mod(duel, int(dmd["p"]), int(dmd["z"]), 0, -int(dmd["delta"]), true)
	for md in mods:
		# The monster may have left the zone (destroyed, bounced) and another one taken its place: only undo on the same card.
		if int(md["turn"]) == turn_number(duel) and zone_idx(duel, int(md["p"]), int(md["z"])) == int(md["idx"]):
			add_stat_mod(duel, int(md["p"]), int(md["z"]), -int(md["delta"]), 0, true)


static func equipped_with(duel, p: int, z: int, cid: int) -> bool:
	for ek in state(duel)["equip_links"].keys():
		var link: Dictionary = state(duel)["equip_links"][ek]
		if int(link.get("card_id", 0)) == cid \
				and int(link.get("target_p", -1)) == (p & 1) and int(link.get("target_z", -1)) == z:
			return true
	return false


static func _battle_damage_calc(duel, recv_p: int, atk_p: int, atk_z: int, def_p: int, def_z: int) -> int:
	if atk_z < 0 or atk_z >= 5 or zone_idx(duel, atk_p, atk_z) == 0:
		return 0
	var atk: int = eff_atk(duel, atk_p, atk_z)
	if def_z < 0 or def_z >= 5 or zone_idx(duel, def_p, def_z) == 0:
		return atk if (recv_p & 1) == (def_p & 1) else 0
	if is_atk_pos(duel, def_p, def_z):
		var datk: int = eff_atk(duel, def_p, def_z)
		if atk > datk:
			return (atk - datk) if (recv_p & 1) == (def_p & 1) else 0
		if atk < datk:
			return (datk - atk) if (recv_p & 1) == (atk_p & 1) else 0
		return 0
	var ddef: int = eff_def(duel, def_p, def_z)
	if atk > ddef:
		if CustomCardEffects.has_pierce(duel, atk_p, atk_z) and (recv_p & 1) == (def_p & 1):
			return atk - ddef
		return 0
	if atk < ddef and (recv_p & 1) == (atk_p & 1):
		return ddef - atk
	return 0


## Zona del monstruo al que esta equipada la Union que ocupa `p:z` (-1 si no hay enlace).
static func union_host_zone(duel, p: int, z: int) -> int:
	var link: Dictionary = state(duel).get("equip_links", {}).get("%d:%d" % [p & 1, z], {})
	if link.is_empty() or int(link.get("target_p", -1)) != (p & 1):
		return -1
	return int(link.get("target_z", -1))


## Unions whose PRINTED TEXT covers a card-effect destruction as well as a battle one. Every other union in the pool
## prints "as a result of battle" only, and must not save its host from an effect. The text is quoted beside each id so
## the list can be checked against the printed card instead of against another list:
##   2690 Y-Dragon Head  - "if the equipped monster would be destroyed by battle or card effect, destroy this card instead"
##   2692 Z-Metal Tank   - "if the equipped monster would be destroyed by battle or card effect, destroy this card instead"
## Measured 2026-12-11 on ship tip 27f7225f, harness md5 873943782, card_id 0012952772: with the substitution applied to
## every union, the opponent's Raigeki 336 kept 2914 Des Dendle's host alive (RED - its text says "as a result of
## battle" only), while 2690's host was correctly saved (GREEN). One predicate was closing nine cards.
## THE TABLE IS THE ROUTE, NOT A SPECIAL CASE. `union_battle_substitute` is the only thing that reaches
## union_substitute on the BATTLE route: the entry of _m_battle_destroy asks it before the ports commit the
## destruction, which is the one point where a true answer PREVENTS the destruction instead of removing its
## bookkeeping. Eleven unions were measured on 2026-12-11 - each attacked while equipped to its printed host - and
## ELEVEN TIMES the identical failure when its id was absent: host and union both destroyed, no substitution at all.
## One signature, not eleven variations. A union printed later goes in this list with its text, or it fails the same
## way. The printed text is the authority for each entry, quoted beside the id:
##   2690 Y-Dragon Head - "A monster equipped with this card gains 400 ATK/DEF, also if the equipped monster would be
##                        destroyed by battle or card effect, destroy this card instead."
##   2692 Z-Metal Tank  - "A monster equipped with this card gains 600 ATK/DEF, also if the equipped monster would be
##                        destroyed by battle or card effect, destroy this card instead."
##   2914 Des Dendle, 2915 Second Goblin, 2939 Pitch-Dark Dragon, 2941 Zombie Tiger, 2947 Burning Beast, 2959 Koitsu,
##   2974 Kiryu, 2975 Freezing Beast - each prints "(1 monster can only be equipped with 1 Union Monster at a time. If
##                        the equipped monster is destroyed as a result of battle, destroy this card instead.)"
##   2989 Metallizing Parasite - Lunatite - "... If the monster that this card is equipped to is destroyed as a result
##                        of battle, destroy this card instead." Its OTHER clause, the Spell immunity, is a separate
##                        reader and is measured separately (it holds).
##   3275 Bubble Blaster - equip SPELL, not a union: "You can only equip this card to Elemental Hero Bubbleman...
##                        If the equipped monster would be destroyed as a result of battle, destroy this card instead,
##                        and make the Battle Damage to the controller of the equipped monster 0." Measured
##                        2026-12-11: its equip link carries union_equipped=true, so it reaches this walk like a union
##                        and needs no second walk. Its damage half is read in CustomCardEffects.battle_damage_blocked.
const UNION_BATTLE_SUBSTITUTE_IDS := [2690, 2692, 2914, 2915, 2939, 2941, 2947, 2959, 2974, 2975, 2989, 3275]
## The EFFECT route is a different list and stays exactly two: only 2690 and 2692 print "battle or card effect". The
## battle list above must never be read by the effect route, and the NEG-EFFECT cells are what keep that true.
const UNION_EFFECT_SUBSTITUTE_IDS := [2690, 2692]


## A monster in p:z would be destroyed and a Union card is equipped to it: destroy the Union card instead and the
## monster stays. Three callers, and they are the whole of the rule: destroy_zone's equip block (custom_duel_ops.gd),
## the entry of _m_battle_destroy (duel_port_m.gd:1338) and the port's f54de00 (duel_port_e.gd:78, the native effect
## route). by_battle is what the caller knows and this function cannot: an effect destruction may only be substituted
## by a union whose text covers card effects, and a battle destruction by any union that prints the clause at all.
## Returns true when the substitution happened, so the caller leaves the monster alone.
static func union_substitute(duel, p: int, z: int, by_battle := true) -> bool:
	p &= 1
	if z < 0 or z >= 5:
		return false
	var links: Dictionary = state(duel).get("equip_links", {})
	for ek in links.keys():
		var ulink: Dictionary = links[ek]
		if int(ulink.get("target_p", -1)) != p or int(ulink.get("target_z", -1)) != z:
			continue
		var uparts: PackedStringArray = str(ek).split(":")
		if uparts.size() < 2:
			continue
		var uep := int(uparts[0]) & 1
		var uez := int(uparts[1])
		if bool(zflags(duel, uep, uez).get("union_equipped", false)) and zone_idx(duel, uep, uez) != 0:
			# The text test. A battle-only union saves its host from a battle and from nothing else; the two that print
			# "battle or card effect" save it from both. Read off the link's own card id, so it cannot drift from the
			# card that is actually equipped.
			var uid: int = int(ulink.get("card_id", 0))
			if uid == 0:
				uid = zone_id(duel, uep, uez)
			if not by_battle and uid not in UNION_EFFECT_SUBSTITUTE_IDS:
				continue
			destroy_zone(duel, uep, uez)
			return true
	return false


## Battle-route arm of the union substitution, read by battle_indestructible. It is the only point on the battle route
## where a true answer PREVENTS the destruction: measured 2026-12-11, the command handler's early return
## (_m_battle_destroy) cannot stop the native resolution, which rewrites the zone entry 0xc492 -> 0xc000 with the card
## id bits cleared and issues no pile write. The ids are in UNION_BATTLE_SUBSTITUTE_IDS, with their printed text.
static func union_battle_substitute(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5:
		return false
	var links: Dictionary = state(duel).get("equip_links", {})
	for ek in links.keys():
		var ulink: Dictionary = links[ek]
		if int(ulink.get("target_p", -1)) != p or int(ulink.get("target_z", -1)) != z:
			continue
		var uparts: PackedStringArray = str(ek).split(":")
		if uparts.size() < 2:
			continue
		var uep := int(uparts[0]) & 1
		var uez := int(uparts[1])
		if not bool(zflags(duel, uep, uez).get("union_equipped", false)) or zone_idx(duel, uep, uez) == 0:
			continue
		var uid: int = int(ulink.get("card_id", 0))
		if uid == 0:
			uid = zone_id(duel, uep, uez)
		if uid not in UNION_BATTLE_SUBSTITUTE_IDS:
			continue
		if destroy_zone(duel, uep, uez):
			# Bubble Blaster (3275) clause 2: "make the Battle Damage to the controller of the equipped monster 0".
			# The equip is already in the Graveyard by the time damage is calculated - measured 2026-12-11, the host
			# is back to its printed 800 ATK with 3275 in the GY - so a reader that asks "is it still equipped" can
			# never answer yes. The mark outlives the equip, the way arm_banish_on_leave does for the banish rider.
			if uid == 3275:
				state(duel).get_or_add("bubble_blaster_zero", {})["%d:%d" % [p, z]] = 1
			return true
	return false


## Union monster `union_id` equipada al monstruo `p:z` (usa los enlaces de equipo del estado).
static func union_equipped_to(duel, p: int, z: int, union_id: int) -> bool:
	var links: Dictionary = state(duel).get("equip_links", {})
	for ek in links.keys():
		var link: Dictionary = links[ek]
		if int(link.get("card_id", 0)) == union_id \
				and int(link.get("target_p", -1)) == (p & 1) and int(link.get("target_z", -1)) == z:
			return true
	return false


## Ultima comprobacion de materiales de fusion de `fid` para p (indices de carta de cada material). Se guarda al
## validar la fusion (la eleccion final es la ultima validacion de esa fusion) y se consume al invocarla.
static func record_fusion_check(duel, p: int, fid: int, mat_idxs: Array) -> void:
	state(duel).get_or_add("fusion_check", {})["%d:%d" % [p & 1, fid]] = mat_idxs
	state(duel)["fusion_gate"] = false
	# Fusion Recovery (3931): "1 monster in your GY that was used as material for a Fusion Summon". This tree keeps no
	# per-card marker for that question, so the ids are recorded HERE, at the one function every fusion route calls to
	# write its record (FusionExtra.fuse, the engine's own Polymerization route through custom_card_effects.gd, and the
	# contact-fusion tables). It was first put in _note_fusion_materials, which runs on only some of those routes:
	# measured 2026-12-12, a real 3295 Neos Fusion left the materials in the GY and 3931 still answered can:false,
	# because that route never reaches the hook. Keyed by card ID and not by the physical card, so a SECOND copy of a
	# used material is eligible from the GY even though it was never used - the named gap on that card.
	for fr_i in mat_idxs:
		if int(fr_i) != 0:
			state(duel).get_or_add("fusion_mat_ids", {})[raw_id(duel, int(fr_i))] = true


## 1 if the monster now in p/z was FUSION summoned. Two marks, because the two paths leave different ones:
## the engine sets bit 14 of the zone entry (the same bit f56b9e0 reads for "Must be Fusion Summoned"), and the
## custom summon from the Fusion pile records a fusion check that it consumes before the summon lands.
static func is_fusion_summon(duel, p: int, z: int, cid: int) -> bool:
	if z >= 0 and z < 5:
		var fz: int = DuelMem.zone(p & 1, z)
		if (duel.m.u32(fz) & 0x4000) != 0:
			return true
	var fc: Dictionary = state(duel).get("fusion_check", {})
	return fc.has("%d:%d" % [p & 1, cid])


static func take_fusion_check(duel, p: int, fid: int) -> Array:
	var fc: Dictionary = state(duel).get("fusion_check", {})
	var k: String = "%d:%d" % [p & 1, fid]
	var out: Array = fc.get(k, [])
	fc.erase(k)
	return out


## Elemental HERO Tempest: el monstruo elegido no puede ser destruido en batalla mientras Tempest siga boca arriba.
static func tempest_protects(duel, p: int, idx: int) -> bool:
	# La proteccion vive en una bandera de zona replicada (tempest_prot_by, op 13): la destruccion en batalla se
	# evalua en las dos maquinas, asi que la maquina rival tambien tiene que verla (antes era un dict local).
	p &= 1
	for zz in 5:
		if zone_idx(duel, p, zz) != idx:
			continue
		var tidx: int = int(zflags(duel, p, zz).get("tempest_prot_by", 0))
		if tidx == 0:
			return false
		for pz in 5:
			if zone_idx(duel, p, pz) == tidx and is_face_up(duel, p, pz):
				return true
		return false
	return false


## True if a NATIVE card effect (original Spell/Trap, e.g. Dark Hole, Raigeki, Trap Hole) must not destroy the face-up
## custom monster in (p, z): Exodia Necross / Shield of the Millennium Dynasty ("cannot be destroyed by Spell/Trap effects")
## and monsters with a general "cannot be destroyed by effects" flag. The native destroy primitives never looked at
## the custom protection flags (destroy_zone does, but native cards do not go through it).
## The Seal of Orichalcos (3915). One id for four clauses: the +500 ATK (read where the stat bonuses are
## computed), the once-per-turn destruction protection below, the attack restriction in can_attack_target and
## the Extra Deck lock in CustomCardEffects.can_special_summon.
const ORICHALCOS_ID := 3915


## The Seal of Orichalcos (3915): "Once per turn, this card cannot be destroyed by card effects."
## The turn's protection is spent the first time it saves the card, so a second effect that would destroy it in
## the same turn does. The store is the engine's own once-per-turn map (can_hopt/mark_hopt), not a new one.
## Scope: this is read by destroy_zone, which is how every custom effect in this tree destroys a card. A native
## engine effect that removes a Spell/Trap without going through destroy_zone is not covered by it.
static func orichalcos_destroy_protect(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z > 10:
		return false
	var idx: int = zone_idx(duel, p, z)
	if idx == 0 or raw_id(duel, idx) != ORICHALCOS_ID or not is_face_up(duel, p, z):
		return false
	# No drain gate: the rule belongs to a Field Spell and 2644 reaches face-up monsters only
	# (cell: drain_spell_owned_probe arm 4, controls arms 5 and 6).
	if not can_hopt(duel, p, ORICHALCOS_ID):
		return false
	mark_hopt(duel, p, ORICHALCOS_ID)
	return true


static func native_effect_destroy_blocked(duel, p: int, z: int, src_cid := 0) -> bool:
	p &= 1
	# Spell/Trap zones: this gate used to return here without looking, so the two S/T-zone protections below were
	# registered where only destroy_zone reads them. Widening the whole gate to S/T would make every monster flag
	# (indest_effect, spell_immune, ...) apply to a Spell or Trap, so only the two card rules are asked here and
	# nothing else. Measured on this tree (harness md5 7aedd965, /tmp/data card_id.bin 0012952772): 3915 vs Harpie's
	# Feather Duster 671 and 2729 vs Heavy Storm 1061 were both destroyed before this branch and both held after it,
	# with a plain filler 2522 in another zone dying in each cell and a no-protection control cell.
	if z >= 5 and z <= 10:
		if zone_idx(duel, p, z) == 0 or not is_face_up(duel, p, z):
			return false
		# The Seal of Orichalcos (3915): "once per turn, this card cannot be destroyed by card effects". The rule and
		# the turn's use are destroy_zone's, so both paths spend the same once-per-turn.
		if orichalcos_destroy_protect(duel, p, z):
			return true
		# Fusion Sword Murasame Blade (2729): "while equipped to a monster, this card cannot be destroyed by card
		# effects". Read off the id in the zone, the same way destroy_zone reads it, so the two paths cannot drift.
		if z <= 9 and zone_id(duel, p, z) == 2729:
			return true
		# Pandemonium Watchbear (3063): "As long as this card remains face-up on your side of the field, 'Pandemonium'
		# on your side of the field is not destroyed by your opponent's card effects." The grant is written on the Field
		# Spell's own zone (custom_effects_monsters_2.gd:5033, indest_effect on zone 10), which destroy_zone reads for
		# any zone - and this branch never asked it. Measured 2026-12-11 on audit-tip bd963745, harness md5
		# ac5e70ce, card_id 0012952772: Heavy Storm 1061 destroyed 3078 with 3063 face-up before this line (RED, the
		# plain 2522 beside it dying in the same cell) and keeps it after it (GREEN), with a no-Watchbear control that
		# still dies. Per-card on purpose, not a widening of the gate: it is this one card's rule.
		if zone_id(duel, p, z) == 3078 and has_faceup_id(duel, p, 3063) and not is_skill_drain_active(duel):
			return true
		# Dark Magician the Dragon Knight (3950): "Your opponent cannot target Spells/Traps you control with card
		# effects, also they cannot be destroyed by your opponent's card effects." This is the OPPONENT half only, so it
		# needs the source's controller: the same native_src read the monster section makes further down is hoisted here
		# because the S/T rules above return before reaching it. Without the controller test this would protect the
		# controller's own Spell/Trap from their own effects, which the card does not print.
		if has_faceup_id(duel, p, 3950):
			var _dm_src: Variant = state(duel).get("native_src", null)
			var _dm_src_p: int = int(_dm_src.get("p", -1)) if _dm_src is Dictionary else -1
			if _dm_src_p == 1 - p:
				return true
		# Magic Reflector (2752): a Spell carrying the reflector counter is not destroyed; the counter is removed
		# instead. destroy_zone has spent that counter since the rule was written; this gate never asked it, so a
		# NATIVE destroyer (Heavy Storm 1061 through f54e250, and every other native Spell/Trap effect) destroyed a
		# Spell the custom path saved. Measured on this tree (harness add46f6a8, card_id 0012952772): the custom path
		# holds and spends (zz_immunity_2752_reflector CUSTOM PATH SPENT), the native path destroyed the same board
		# (NATIVE PATH, red before this line), and the same board with no counter dies on both paths (NATIVE PATH ARM).
		if get_counter(duel, p, z, "reflector") > 0:
			add_counter(duel, p, z, "reflector", -1)
			return true
		return false
	if z < 0 or zone_idx(duel, p, z) == 0 or not is_face_up(duel, p, z):
		return false
	# La inmunidad la da Dark Sanctuary mientras esta en el campo: con la marca puesta y el campo
	# vacio la carta seguia siendo inmune a un efecto nativo (ds_neg b1).
	if is_spirit_monster(duel, p, z) and sanct_active(duel, p):
		return true # Dark Sanctuary: a Spirit Message monster is unaffected by native card effects too
	if yubel_loving_protected(duel, p, z):
		return true # Yubel - The Loving Defender Forever (3233): cannot be destroyed by card effects
	if wiseman_protected(duel, p, z):
		return true # Neos Wiseman (3296): cannot be destroyed by card effects
	var zf = zflags(duel, p, z)
	# Two grants read here belong to SPELLS, so they are read before the Skill Drain gate below: Skill Drain negates
	# the effects of face-up monsters, and neither Fallen Paradise (2576) nor Blaze Cannon (2517) is one. The monster
	# half of indest_opp_effect is separated at the writer instead (2660's write is gated on drain), so this read
	# carries only the Spell's grant while drain is up.
	# The resolving native link (state["native_src"], set in duel_port_f.gd invoke_original): controller p and card type
	# (0x15 Trap, 0x16 Spell). Unknown source (no native_src, e.g. Joey) keeps the old behaviour for indest_st_effect and
	# never blocks indest_opp_effect.
	var ns = state(duel).get("native_src", null)
	var src_p: int = int(ns.get("p", -1)) if ns is Dictionary else -1
	var src_type: int = int(ns.get("type", -1)) if ns is Dictionary else -1
	# Blaze Cannon (2517) and the Ra revived by Ancient Chant: unaffected by other cards' effects until that turn ends.
	if int(zf.get("unaffected_until_turn", -1)) >= turn_number(duel):
		return true
	# Fallen Paradise (2576): the opponent cannot destroy its controller's Sacred Beasts.
	if bool(zf.get("indest_opp_effect", false)) and src_p == 1 - p:
		return true
	# King's Sarcophagus (3400): a face-up "Horus" monster cannot be destroyed by a card effect that does not target it.
	# Whether the removing card targets comes from its own printed text (CustomEffectsHorus.NATIVE_*_REMOVERS), not
	# from the resolver. src_cid is 0 when the port cannot name the removing card: then the protection stays off.
	# The link the port is resolving names its own card (duel_port_f.gd invoke_original). Read before the
	# depth-1 fallback, which looks in native_chain_ids - a map the engine has already cleared by the time a
	# destroy runs, so it names nothing and the fallback is kept only for paths that never went through the port.
	var ns_cid_src: Variant = state(duel).get("native_src", null)
	if src_cid <= 0 and ns_cid_src is Dictionary:
		src_cid = int(ns_cid_src.get("cid", 0))
	if src_cid <= 0 and chain_depth(duel) == 1:
		src_cid = native_chain_card(duel, 0) # only a single-link resolution can name its card unambiguously
	if CustomEffectsHorus.ks_protects_native(duel, p, z, src_cid):
		return true
	# Non-Spellcasting Area (3004): a face-up Normal Monster is unaffected by other Spell effects.
	if src_type == 0x16 and is_normal_monster(duel, zone_idx(duel, p, z)) \
			and (has_faceup_id(duel, 0, 3004) or has_faceup_id(duel, 1, 3004)):
		return true
	# Skill Drain negates face-up monsters, not Non-Spellcasting Area or King's Sarcophagus.
	# Their protections are asked above this gate. Keep it for the monster grants below,
	# so a monster's own indest_effect does not stand under Drain.
	# MEASURED 2026-12-10, drain_spell_effects_probe arm 3.
	if is_skill_drain_active(duel):
		return false
	if bool(zf.get("indest_effect", false)):
		return true
	# "Cannot be destroyed by Spell/Trap effects" stops only a Spell/Trap source, not a native monster effect.
	if src_type < 0 or src_type == 0x15 or src_type == 0x16:
		if bool(zf.get("indest_st_effect", false)):
			return true
		# The flag is written by on_continuous_enforce, which the engine's own resolution does not run: read the card
		# standing in the zone as well, the split native_spell_immune / spell_immune_from_card already uses. Only when
		# the port can NAME the source as a Spell/Trap: an unknown source keeps the flag-only behaviour it had.
		if (src_type == 0x15 or src_type == 0x16) and indest_st_effect_from_card(duel, p, z):
			return true
	# Four protections destroy_zone reads and this gate did not, so a native Spell destroyed a card that prints them.
	# Measured on this tree (harness md5 7aedd965, data /tmp/data card_id.bin 0012952772): 3036 vs Raigeki 336 and vs
	# Dark Hole 335, a Normal monster under 3004 vs Raigeki, and 3512 vs Raigeki were all destroyed before this block
	# and all four held after it, with 2504 as the control that already held in the same run.
	# D. D. Dragon (3036): "cannot be destroyed by Spell/Trap effects that do not target it". Whether the resolving
	# native card targets comes from its own printed text (NATIVE_NONTARGET_REMOVERS), the list King's Sarcophagus
	# already uses, never from the resolver - the native path does not record a targeting bit.
	if bool(zf.get("nontarget_st_immune", false)) and (src_type == 0x15 or src_type == 0x16) \
			and src_cid in CustomEffectsHorus.NATIVE_NONTARGET_REMOVERS:
		return true
	# Timaeus the Knight of Destiny (3512): "Unaffected by other cards' effects", read off the id in the zone.
	if zone_id(duel, p, z) == 3512 and not is_skill_drain_active(duel):
		return true
	return false


## Yubel (3230), Yubel - Terror Incarnate (3231), Spirit of Yubel (3232) and Yubel - The Ultimate Nightmare (3234):
## "cannot be destroyed by battle", and all four print "you take no Battle Damage from battles involving this card".
## Read by battle_indestructible and by the by_battle branch of destroy_zone. Clauses still unimplemented: the hand
## Special Summons (3232, 3234), 3231's End Phase destroy-all and leave-the-field summon, and 3233 entirely.
const YUBEL_BATTLE_IDS := [3230, 3231, 3232, 3233, 3234, 4016]

## Yubel - The Loving Defender Forever (3233): "Cannot be destroyed by battle or card effects". Battle is covered by
## YUBEL_BATTLE_IDS; card effects need their own read because the native removers never look at the zflags.
## Neos Wiseman (3296): "This card cannot be destroyed by card effects." Read by destroy_zone and by
## native_effect_destroy_blocked, the two places that can remove a face-up monster by an effect.
static func wiseman_protected(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5 or zone_idx(duel, p, z) == 0:
		return false
	return raw_id(duel, zone_idx(duel, p, z)) == 3296 and is_face_up(duel, p, z) and not is_skill_drain_active(duel)


## Destiny HERO - Dreadmaster (3916) clause 2, the protection half: "After this card is Special Summoned, for the
## rest of this turn, 'Destiny HERO' monsters you control cannot be destroyed, also you take no battle damage from
## battles involving them." The flag holds the TURN NUMBER the summon happened on, so it expires by itself: a stale
## number never matches turn_number(duel) and nothing has to clear it at the end phase. Both halves read this one
## predicate; the readers are destroy_zone (all destruction), battle_indestructible (the battle ports, which never go
## through destroy_zone) and CustomCardEffects.battle_damage_blocked (the damage half).
static func dreadmaster_protects(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5:
		return false
	var dm_idx: int = zone_idx(duel, p, z)
	if dm_idx == 0 or not is_face_up(duel, p, z):
		return false
	if int(pflags(duel, p).get("dreadmaster_turn", -1)) != turn_number(duel):
		return false
	return raw_id(duel, dm_idx) in ExtraCardEffects.DESTINY_HERO_IDS


static func yubel_loving_protected(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5 or zone_idx(duel, p, z) == 0:
		return false
	return raw_id(duel, zone_idx(duel, p, z)) == 3233 and is_face_up(duel, p, z) and not is_skill_drain_active(duel)


static func yubel_battle_protected(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5 or zone_idx(duel, p, z) == 0:
		return false
	return zone_id(duel, p, z) in YUBEL_BATTLE_IDS and is_face_up(duel, p, z) and not is_skill_drain_active(duel)


## The indest_battle VALUE rule, on its own: a bool true protects, an int protects only on the turn it is stamped
## with (the per-battle marker on_damage_calc writes), anything else does not. Every reader goes through here, so
## the value cannot mean two things on two paths - destroy_zone's by_battle branch used bool(value), which
## honoured a marker from any earlier turn and blocked destruction for good.
static func indest_battle_holds(duel, p: int, z: int) -> bool:
	var v = zflags(duel, p & 1, z).get("indest_battle", false)
	if v is bool:
		return v
	if v is int or v is float:
		return int(v) == turn_number(duel)
	return false


## Re-stamp the per-battle marker for this battle, unless the zone is already protected (Kishido Spirit, 2949).
## A marker stamped with an earlier turn is NOT protection any more, so it has to be stamped again; reading the
## value with bool() instead skipped the stamp on a stale marker and left the monster unprotected for this battle,
## which is the opposite failure to destroy_zone's permanent block from the same stale value.
static func stamp_indest_battle(duel, p: int, z: int) -> void:
	if indest_battle_holds(duel, p, z):
		return
	set_zflag_net(duel, p, z, "indest_battle", turn_number(duel))


## Elemental HERO Phoenix Enforcer (3148): cannot be destroyed by battle while it is face-up and Skill Drain is not
## active. One rule with two call sites - battle_indestructible's clause below, and the enforce pass that stamps the
## flag the net carries (custom_effects_monsters_2.gd:3239) - so the clause and the stamped flag cannot drift apart.
static func phoenix_enforcer_protected(duel, p: int, z: int) -> bool:
	p &= 1
	return zone_id(duel, p, z) == 3148 and is_face_up(duel, p, z) and not is_skill_drain_active(duel)


## True if the monster in (p, z) cannot be destroyed by battle right now (flag, or Phoenix Enforcer).
static func battle_indestructible(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5 or zone_idx(duel, p, z) == 0:
		return false
	# 3137 Return of the Dragon Lords: its "you can banish this card instead" replacement has to know, AFTER the
	# destruction, whether the card was eligible - and after_destroy_asks takes that as a PARAMETER for exactly this
	# reason: dragon_lords_pick reads the monster's race off the zone, which is empty by the time the asks run
	# (duel_port_m.gd:1466: "the engine has already cleared a destroyed monster's zone"). This predicate is the battle
	# ports' own reader and is called BEFORE they commit the destruction (duel_port_m.gd:1328, duel_port_f.gd:535/537),
	# so this is the last moment the answer exists. Stamped per (player, zone), consumed by on_destroyed's battle
	# dispatch, and carrying the card id so the consumer can tell which stamp belongs to the card it was handed.
	var dl_st: Dictionary = state(duel).get_or_add("battle_dl_elig", {})
	dl_st["%d:%d" % [p, z]] = raw_id(duel, zone_idx(duel, p, z)) if dragon_lords_pick(duel, p, z) >= 0 else -1
	if indest_battle_holds(duel, p, z):
		return true
	if dreadmaster_protects(duel, p, z):
		return true # 3916 Dreadmaster clause 2: this turn, "Destiny HERO" monsters you control cannot be destroyed
	if yubel_battle_protected(duel, p, z):
		return true
	# Armityle the Chaos Phantasm (2513) "Cannot be destroyed by battle" and Reaper on the Nightmare (2881) "This card
	# is not destroyed as a result of battle". Both were registered ONLY in destroy_zone's by_battle branch, and the
	# battle route never reaches destroy_zone: f54cf50 issues 0x7a and f4054b0 moves the card itself. So the one path
	# that could honour either clause was the one that never runs on a battle. Measured 2026-12-11: 379 Blue-Eyes
	# Ultimate Dragon (4500 ATK) destroyed 2513 and 2881 in battle before this read (RED, with p0.lp moved by the same
	# attack, so the attack landed) and both survive it after (GREEN).
	# 2514 Armityle the Chaos Phantasm - Phantom of Fury is deliberately NOT here: its own row's description, in all
	# seven languages, is the name-becomes line, the once-per-turn control change and the End Phase banish, with no
	# battle-destruction clause anywhere in it. Measured the other way round: attacked by 379 it DIES (zz_bt_2514.json),
	# and that cell is the must-fail control for this list.
	var rid: int = raw_id(duel, zone_idx(duel, p, z))
	if rid == 2513 or rid == 2881:
		return true
	# Elemental HERO Tempest (2567): "target 1 monster you control; while this card is face-up on the field, that
	# monster cannot be destroyed by battle." An ID would be the wrong shape here - Tempest does not protect ITSELF
	# by being Tempest, it protects whatever its own effect stamped, and the stamp lives in the per-zone
	# tempest_prot_by flag. So the reader calls the predicate the flag already has. It was reachable only from
	# destroy_zone's by_battle branch, which the battle ports never enter (f54cf50 issues 0x7a and f4054b0 moves the
	# card itself), so the clause was implemented and unread: measured 2026-12-12, the flagged monster died to 379
	# before this line and survives after it, with the unflagged control dying on both sides.
	if tempest_protects(duel, p, zone_idx(duel, p, z)):
		return true
	if phoenix_enforcer_protected(duel, p, z):
		return true
	# Union monsters whose printed text substitutes them for the equipped monster, read here and not at the destroy
	# handler: this is the battle ports' own reader, so a true answer stops the destruction before the ports commit it.
	return union_battle_substitute(duel, p, z)


## Monsters destroyed by battle and sent to the GY, per owner (a later non-battle destruction of the same card clears one entry).
static func note_battle_destroyed(duel, p: int, cid: int) -> void:
	# ANY non-negative id, because Blue-Eyes White Dragon IS id 0: `cid > 0` dropped it and was_battle_destroyed
	# then answered false for a Blue-Eyes that died in battle. The callers (custom_card_effects.gd on_battle_end)
	# already validate the INDEX before passing the id - `int(bd_rec.get("def_idx", 0)) != 0` - so an "unknown"
	# never arrives here as a real id, and bd_gy is an Array of ids with `l.has(cid)` as the read, so [0] is
	# distinguishable from [].
	if cid >= 0:
		var l: Array = state(duel).get_or_add("bd_gy", {}).get_or_add(p & 1, [])
		if not l.has(cid):  # destroy_zone(by_battle) and on_battle_end both note the same death; keep one entry per card id
			l.append(cid)


static func was_battle_destroyed(duel, p: int, cid: int) -> bool:
	return (state(duel).get("bd_gy", {}).get(p & 1, []) as Array).has(cid)


static func clear_battle_destroyed(duel, p: int, cid: int) -> void:
	var l: Array = state(duel).get("bd_gy", {}).get(p & 1, [])
	l.erase(cid)


## Return of the Dragon Lords (3137, c06853254): "If a Dragon monster you control would be destroyed by battle or card
## effect, you can banish this card from your Graveyard instead." The text says "you can", so it is a CHOICE and it is
## ASKED, not applied. THIS COMMENT USED TO SAY the opposite - that "a destruction cannot wait for an async prompt, so it
## is applied" - and that claim was disproved by the Crystal Beast placement twenty lines below, which asks its own
## question after the destruction and takes the card back out of the Graveyard. The same pattern is used here: the
## destruction has already happened when the question is put, the Dragon is taken back out of the Graveyard, and 3137 is
## banished. A wrong comment is worse than a missing feature, because nothing announces it.
## The pick below is still the card's RULE, and `destruction_replacement_picks` no longer lists it: the synchronous
## entry point cannot ask, so 3137 runs from the destroyed hook (custom_duel_ops.gd, destroy_zone) instead.
## Destruction replacement, shared shape: the monster that would be destroyed stays on the field and a card is
## banished from its controller's Graveyard instead. The card-specific rules live in `pick`, which receives
## (duel, p, z) and returns the Graveyard pile index to banish, or -1 when this card does not replace the
## destruction. One implementation, so every destroy path asks the same question and no card gets its own copy
## of the zone and Necrovalley gates.
static func banish_to_replace(duel, p: int, z: int, pick: Callable) -> bool:
	p &= 1
	if z < 0 or z >= 5 or zone_idx(duel, p, z) == 0 or is_necrovalley_active(duel):
		return false
	var gi: int = int(pick.call(duel, p, z))
	if gi < 0:
		return false
	banish_from_pile(duel, p, LOC_GRAVE, gi)
	return true


## Return of the Dragon Lords (3137): a Dragon that would be destroyed is kept, and 3137 is banished from the
## Graveyard instead. The predicate is the whole card rule; the gates live in banish_to_replace.
static func dragon_lords_pick(duel, p: int, z: int) -> int:
	if monster_race(duel, zone_idx(duel, p & 1, z)) != 1:
		return -1
	return find_pile_index_by_id(duel, p & 1, LOC_GRAVE, 3137)


## Kept for the three Joey call sites, which still call the card by name: they were changed in the same commit as
## the Core paths and are UNMEASURED there (no Joey cell for the replacement), so they were reverted to this thin
## wrapper rather than carrying an unproven edit into a build. The rule still lives in dragon_lords_pick, so there
## is one implementation; converting the three Joey sites to banish_to_replace is its own patch with its own cells.
static func dragon_lords_replace(duel, p: int, z: int) -> bool:
	return banish_to_replace(duel, p, z, dragon_lords_pick)


## Neos Fusion (3295): a Fusion you control that lists "Elemental HERO Neos" as material would be destroyed, and
## 3295 is banished from the Graveyard instead. The material test is the one Double Hero Attack already asks
## (CustomEffectsSpells._lists_neos: contact table first, then the Fusion table), so there is one answer to
## "does this Fusion list Neos as material" and not two that can drift.
static func neos_fusion_pick(duel, p: int, z: int) -> int:
	var idx: int = zone_idx(duel, p & 1, z)
	if idx == 0 or not is_extra_deck_monster(duel, idx):
		return -1
	if not CustomEffectsSpells._lists_neos(raw_id(duel, idx)):
		return -1
	return find_pile_index_by_id(duel, p & 1, LOC_GRAVE, 3295)


## The table replace_destruction asks. ORDER IS THE RULE: the entries are asked top to bottom and the first answer
## wins, so a destruction that two cards could both replace resolves by this order and never by which destroy site
## ran first. (3137 USED TO SIT FIRST here and no longer does: its clause asks, so it runs from the destroyed hook.
## The sentence that follows about "the rule the entry point was built for" belongs to 3295 now, which is the only
## card left in this table.) The cell that
## proves the entry point still works; 3295 follows. A new card adds one predicate here and touches no destroy path.
static func destruction_replacement_picks() -> Array:
	# 3137 is NOT here any more: its text says "you can", and this entry point answers synchronously without asking.
	# It runs from the destroyed hook instead, where the question can be put (see dragon_lords_pick's comment).
	return [neos_fusion_pick]


## One entry point for "this monster is not destroyed: a card is banished from the Graveyard instead". Every destroy
## site asks this and nothing else.
static func replace_destruction(duel, p: int, z: int) -> bool:
	for pick in destruction_replacement_picks():
		if banish_to_replace(duel, p, z, pick):
			return true
	return false


static func destroy_zone(duel, p: int, z: int, by_battle := false) -> bool:
	p &= 1
	var idx = zone_idx(duel, p, z)
	if idx == 0:
		return false
	# DESTROY_ATTEMPTS (2026-12-20): a destroy AIMED at a card of player p, counted whether it lands or is refused
	# below. A cell whose whole claim is "the card does not move" has no board delta to assert, so a refusal is
	# invisible to the harness's delta rule and such a cell can only pass as a static expectation - it cannot
	# red-first on any pack. Counted after the empty-zone return so an attempt at nothing is not an attempt.
	var _att_st: Dictionary = state(duel)
	if not _att_st.has("destroy_attempts"):
		_att_st["destroy_attempts"] = {0: 0, 1: 0}
	_att_st["destroy_attempts"][p] = int(_att_st["destroy_attempts"][p]) + 1
	# 3941 Nightmare Throne clause 2 needs the leaving card's face-up state, and this zone is cleared before the exit
	# hooks run, so it is read here and handed to the hook.
	var nt_was_up: int = 1 if is_face_up(duel, p, z) else 0
	# The Seal of Orichalcos (3915): once per turn it cannot be destroyed by a card effect. Sits first because it is
	# the card's own protection and it spends the turn's use; a battle destruction is not a card effect.
	if not by_battle and orichalcos_destroy_protect(duel, p, z):
		return false
	# Destiny HERO - Dreadmaster (3916) clause 2: this turn, "Destiny HERO" monsters you control cannot be destroyed.
	# Unconditional (the text does not say "by battle"), and the battle ports get the same rule through
	# battle_indestructible(), the way the Yubel clause is read on both paths.
	if dreadmaster_protects(duel, p, z):
		return false
	if yubel_loving_protected(duel, p, z):
		return false
	if wiseman_protected(duel, p, z):
		return false # Neos Wiseman (3296): cannot be destroyed by card effects
	if not by_battle and (wildheart_trap_immune(duel, p, z) or trap_immune_at(duel, p, z)):
		return false
	var zf = zflags(duel, p, z)
	# Through battle_indestructible(), the same reader the battle ports use (duel_port_m:1327, duel_port_f:535/537),
	# so the value means one thing on every path. bool(...) here honoured ANY nonzero int, so a per-battle marker
	# left from an earlier turn blocked destruction for good in this path and nowhere else. The yubel clause is
	# inside the helper, so the duplicate check that used to follow this line is gone.
	if by_battle and battle_indestructible(duel, p, z):
		return false
	if by_battle and z < 5 and tempest_protects(duel, p, idx):
		return false
	# Armityle the Chaos Phantasm (2513): "Cannot be destroyed by battle". 2514 was in this list and MUST NOT BE:
	# its own row's text in all seven languages is the name-becomes line, the once-per-turn control change and the
	# End Phase banish, with no battle-destruction clause anywhere in it, and the live reader battle_indestructible
	# already excludes it on the same grounds. Measured 2026-12-12 with a unit probe on this branch: with 2514 in the
	# list destroy_zone(by_battle=true) returned false for it (protected, RED), and after removing it the same call
	# destroys it (GREEN), while 2513 stays protected in both runs. This branch is NOT dead - on_battle_end (2956) and
	# last_turn_battle (2718) both call it - so the wrong entry was reachable, not decorative.
	if by_battle and raw_id(duel, idx) == 2513:
		return false
	# Non-Spellcasting Area (3004): los Monstruos Normales boca arriba no reciben efectos de Magia.
	if not by_battle and z < 5 and is_face_up(duel, p, z) and is_normal_monster(duel, idx) \
			and str(state(duel).get("effect_source", "")) == "spell" \
			and (has_faceup_id(duel, 0, 3004) or has_faceup_id(duel, 1, 3004)):
		return false
	# Cobra Jar (2882): si su Token de Serpiente Venenosa muere en batalla, el rival recibe 500.
	if by_battle and bool(zf.get("poisonous_snake_token", false)):
		damage(duel, 1 - (p & 1), 500)
	if not by_battle and bool(zf.get("indest_effect", false)):
		return false
	# Sengenjin Wakes (2633): no puede ser destruido por efectos de monstruo.
	if not by_battle and str(state(duel).get("effect_source", "")) not in ["spell", "trap"] \
			and bool(zf.get("indest_monster_effect", false)):
		return false
	# Shield of the Millennium Dynasty (2634): no puede ser destruido por efectos de Magia/Trampa.
	if not by_battle and str(state(duel).get("effect_source", "")) in ["spell", "trap"] \
			and bool(zf.get("indest_st_effect", false)):
		return false
	# Heart of Clear Water (2756): el monstruo equipado no puede ser destruido por un efecto que lo elige.
	if not by_battle and bool(zf.get("indest_targeted", false)) and bool(state(duel).get("effect_targeted", false)):
		return false
	# Fusion Sword Murasame Blade (2729): mientras esta equipada no puede ser destruida por efectos.
	if not by_battle and z >= 5 and z <= 9 and raw_id(duel, idx) == 2729:
		return false
	# Magic Reflector (2752, c61844784): a Spell with its counter is not destroyed; the counter is removed instead.
	if z >= 5 and get_counter(duel, p, z, "reflector") > 0:
		add_counter(duel, p, z, "reflector", -1)
		return false
	# Unstoppable Exodia Incarnate (2660): no puede ser destruido por efectos del rival.
	if not by_battle and bool(zf.get("indest_opp_effect", false)) \
			and int(state(duel).get("effect_source_p", -1)) == 1 - p:
		return false
	# Blaze Cannon (2517) y el Ra revivido por Ancient Chant: el monstruo no puede ser afectado
	# por otras cartas ese turno, asi que no lo destruye ningun efecto.
	if not by_battle and int(zf.get("unaffected_until_turn", -1)) >= turn_number(duel):
		return false
	# Timaeus the Knight of Destiny (3512): "Unaffected by other cards' effects." Read from the card id on the board, so a
	# Timaeus placed by any route has it. Covers destruction by an effect only (see the 3512 gaps note).
	if not by_battle and z < 5 and zone_id(duel, p, z) == 3512 and is_face_up(duel, p, z) and not is_skill_drain_active(duel):
		return false
	# D. D. Dragon (3036): a Spell/Trap effect that does not target it cannot destroy it.
	if not by_battle and str(state(duel).get("effect_source", "")) in ["spell", "trap"] \
			and not bool(state(duel).get("effect_targeted", false)) and bool(zf.get("nontarget_st_immune", false)):
		return false
	# Frontier Wiseman (2731): a Warrior protected from Spell effects is not destroyed by them.
	if not by_battle and spell_immune_at(duel, p, z):
		return false
	# Horus LV6 (2592) / Guardian Kay'est (2993): "unaffected by Spell effects" read from the card in the zone, so a Spell
	# destroys nothing before the enforce pass has written the flag. A Trap or a monster effect never reaches it.
	if not by_battle and str(state(duel).get("effect_source", "")) == "spell" and spell_immune_from_card(duel, p, z):
		return false
	# Timidity (2834): mientras esta activa nadie puede destruir Magias/Trampas boca abajo.
	if z >= 5 and z <= 9 and not is_face_up(duel, p, z) \
			and (int(pflags(duel, 0).get("timidity_until_turn", -1)) >= turn_number(duel) \
			or int(pflags(duel, 1).get("timidity_until_turn", -1)) >= turn_number(duel)):
		return false
	# King's Sarcophagus (3400): a face-up "Horus" monster cannot be destroyed by a card effect that does not target it.
	if not by_battle and CustomEffectsHorus.ks_protects(duel, p, z):
		return false
	if bool(zf.get("indest_once", false)):
		zf["indest_once"] = false
		return false
	if replace_destruction(duel, p, z):
		return false
	# Ojama Trio (3015): cada Ojama Token destruido hace 300 de dano a su controlador.
	if bool(zf.get("ojama_token", false)):
		damage(duel, p, 300, false)
	# Different Dimension Gate (3043): al ser destruida devuelve al campo los monstruos que desterro.
	# The two banished monsters are packed as card_id * 2 + (1 if it was in Defense Position), keys ddg_0 (the gate controller's
	# monster) and ddg_1 (the opponent's monster); they are replicated with the flag op so either machine can run this.
	for ddg_k in [0, 1]:
		var ddg_code: int = int(zf.get("ddg_%d" % ddg_k, 0))
		if ddg_code <= 0:
			continue
		zf["ddg_%d" % ddg_k] = 0
		var dp: int = (p & 1) if ddg_k == 0 else 1 - (p & 1)
		var bid: int = ddg_code >> 1
		if bid <= 0 or free_monster_zone(duel, dp) < 0:
			continue
		var gi := find_pile_index_by_id(duel, dp, LOC_BANISH, bid)
		if gi >= 0:
			special_summon_from_pile(duel, dp, LOC_BANISH, gi, dp, true, (ddg_code & 1) == 1)
	# Monstruos Union (2690, 2692, 2914 y compania): si el monstruo equipado fuera a ser destruido,
	# se destruye la carta Union en su lugar y el monstruo se queda en el campo. The rule itself lives in
	# union_substitute, because this is not the only path that decides a monster dead: every destruction route
	# reaches the port's f54de00 (duel_port_e.gd:62), and battle in particular never comes through here.
	if z < 5 and union_substitute(duel, p, z, by_battle):
		return false
	var cid = raw_id(duel, idx)
	# Wedju Temple (2680): un monstruo "Millennium" destruido se coloca en la Zona de Magias/Trampas
	# boca arriba en lugar del Cementerio. Se recoloca desde el Cementerio, asi que el tablero final es
	# el correcto (la carta no se queda en el Cementerio).
	if z < 5:
		# The Level is remembered because the card may not be in the GY yet when its "destroyed" effects run (Pandemonium 3078)
		state(duel).get_or_add("destroyed_levels", {})[str(p * 10000 + cid)] = monster_level(duel, idx)
	var wedju_place: bool = z < 5 and cid in MILLENNIUM_IDS and _has_wedju_temple(duel, p) and free_st_zone(duel, p) >= 0
	# Remember which monster zone is being destroyed: its equip cards leave with it ("destroyed" hooks of the equips must tell that
	# apart from the equip card itself being destroyed, e.g. 3054).
	state(duel)["destroying_monster_zone"] = [p, z] if z < 5 else []
	var dl_elig: bool = z < 5 and dragon_lords_pick(duel, p, z) >= 0
	if is_joey(duel):
		var info: int = duel.m.local(0x14)
		duel.m.set_u16(info, idx)
		duel.m.set_u16(info + 2, p)
		# The Joey destroy primitive dispatches the destroyed hook from inside f576960, where by_battle is not a parameter
		# (that signature lives in generated code), so the flag travels as a state key for the length of this call. Without
		# it the hook always heard false and every "destroyed by battle" gate on this path stayed shut.
		var prev_dbb: Variant = state(duel).get("destroy_by_battle", null)
		state(duel)["destroy_by_battle"] = by_battle
		duel.f577880(info, p, z)
		if prev_dbb == null:
			state(duel).erase("destroy_by_battle")
		else:
			state(duel)["destroy_by_battle"] = prev_dbb
	else:
		# The after-destroy asks (3137, Crystal Beast placement, Wedju, Erda, Horus) run once per destruction. This
		# route runs them below; f54de00 runs them for the NATIVE effect route, which never reaches destroy_zone. The
		# flag travels for the length of this call so f54de00 does not run them twice - the same shape
		# "destroy_by_battle" already uses a few lines above.
		state(duel)["after_destroy_asks_deferred"] = true
		# ONE DESTROY IS ONE ATTEMPT (2026-12-20): f54de00 counts the native route, and this call is the custom
		# route reaching it - counting there too made one destroy read 2 (measured: the witness cell read p1=2 for
		# a single destroy). The flag says "this native call is mine", and f54de00 skips its own count while set.
		state(duel)["dz_native_call"] = true
		duel.f54de00(p, z, 1, 1, by_battle)
		state(duel).erase("dz_native_call")
		state(duel).erase("after_destroy_asks_deferred")
	state(duel)["destroying_monster_zone"] = []
	clear_zone_state(duel, p, z)
	# The zone is destroyed but the table still holds the card; note it so a free-zone read in the same resolution
	# sees the zone as usable (free_st_zone / count_free_st above), and empty the entry now with the same primitive
	# special_summon_from_st uses to take a card out of a Spell & Trap Zone. Without the second half the zone reads
	# occupied for the rest of the resolution and the next card placed there is dumped to the GY.
	if z >= 5 and z <= 9:
		var st_fp = state(duel).get("st_freed_pending", {})
		st_fp[_st_pending_key(p, z)] = turn_number(duel)
		state(duel)["st_freed_pending"] = st_fp
		# (No manual zone clear here: f542c40 empties the entry but the destroyed card never reached the GY -
		# measured 2026-12-24, p1's destroyed Set card vanished. The clear is left to the engine; callers that must
		# place a card in the same resolution read the pending key above, and sync_visuals flushes the table.)
	state(duel)["destroyed_this_turn"][p].append(cid)
	state(duel)["sent_gy_this_turn"][p].append(cid)
	state(duel)["sent_gy_field_this_turn"][p].append(cid)
	if by_battle:
		note_battle_destroyed(duel, p, cid)
	else:
		clear_battle_destroyed(duel, p, cid)
	after_destroy_asks(duel, p, z, cid, dl_elig)
	# 3941 Nightmare Throne clause 2: "leaves the field by card effect". A battle destruction is not a card effect,
	# so the by_battle arm is not this trigger's.
	if not by_battle:
		CustomEffectsSpells.on_yubel_left_by_effect(duel, p, cid, z, nt_was_up)
	return true


## The asks a destruction leaves behind: "you can" replacements and placements that run AFTER the card has left the
## field. ONE implementation with TWO callers, because there are two routes and only one of them used to have this
## code: destroy_zone (the custom route) and f54de00 (the native effect route, f54e250 -> here). Measured 2026-12-11:
## a Raigeki destruction never enters destroy_zone at all, so while this block lived only there, 3137 Return of the
## Dragon Lords stopped answering - it had played itself before, when its rule sat in destruction_replacement_picks,
## and the fix that made it ask moved it to a site the effect route never reaches.
static func after_destroy_asks(duel, p: int, z: int, cid: int, dragon_lords_eligible: bool) -> void:
	# Read here and not passed in: the gate is a property of the destroyed card and the board, so every caller gets
	# the same answer without having to remember to compute it (the effect route has no such local).
	var wedju_place: bool = z < 5 and cid in MILLENNIUM_IDS and _has_wedju_temple(duel, p) and free_st_zone(duel, p) >= 0
	if wedju_place:
		# "you CAN place it" (c63017368): optional.
		var wedju_run := func() -> void:
			var wi: int = find_pile_index_by_id(duel, p, LOC_GRAVE, cid)
			if wi >= 0 and free_st_zone(duel, p) >= 0:
				set_st_from_pile(duel, p, LOC_GRAVE, wi, p, true)
		optional_text(duel, p, lang_text("وضع الوحش في منطقة السحر والفخ بدل المقبرة؟", "¿Colocar el monstruo en la zona de Magia/Trampa en vez de enviarlo al Cementerio?", "Place the monster in your Spell & Trap Zone instead of sending it to the GY?"), wedju_run)

	# Crystal Beasts (3924-3930): "If this face-up card is destroyed in a Monster Zone, you can place it face-up in your
	# Spell & Trap Zone as a Continuous Spell, instead of sending it to the Graveyard." The printed text says "you can",
	# so it is a CHOICE and it is asked - not applied - the same way Wedju Temple above asks its own: the destruction has
	# already happened by the time this runs, so the card is taken back out of the Graveyard and placed in the S/T zone,
	# which leaves the final board right without touching the destroy primitive. optional_text applies it without asking
	# only where nobody can be asked (CPU, net slave, headless), exactly as it does for every other optional effect.
	# Return of the Dragon Lords (3137): a Dragon destroyed by battle or card effect can be kept by banishing 3137 from
	# the Graveyard instead. It is ASKED, exactly like the Crystal Beast placement below and for the same reason: the
	# destruction has already happened by the time this runs, so the Dragon is taken back out of the Graveyard and 3137
	# is banished from it. (The old code applied it without asking and its comment claimed a destruction could not wait
	# for a prompt; that claim was false, and this is the same shape that disproved it.)
	# Eligibility is passed in, not re-read: the zone is empty by the time this runs, so dragon_lords_pick (which reads
	# the monster's race off the zone) answers -1 here even for a Dragon. The caller asks it while the card is still on
	# the field, which is the only moment the question has an answer.
	if dragon_lords_eligible:
		var dl_cid: int = cid
		var dl_run := func() -> void:
			# The eligibility was decided BEFORE the destruction (the gate above reads the zone, which is empty by the
			# time this runs), so nothing here re-asks the race: it looks up the two cards by id. Banishing shifts the
			# Graveyard, so the Dragon's index is re-found after 3137 leaves.
			var dl_gi: int = find_pile_index_by_id(duel, p, LOC_GRAVE, 3137)
			if dl_gi < 0 or find_pile_index_by_id(duel, p, LOC_GRAVE, dl_cid) < 0:
				return
			banish_from_pile(duel, p, LOC_GRAVE, dl_gi)
			var dl_ci2: int = find_pile_index_by_id(duel, p, LOC_GRAVE, dl_cid)
			if dl_ci2 >= 0:
				special_summon_from_pile(duel, p, LOC_GRAVE, dl_ci2, p, true, false)
		optional_text(duel, p, lang_text("استبعاد \"عودة أسياد التنين\" من المقبرة بدل تدمير التنين؟", "¿Desterrar \"Retorno de los Señores Dragón\" del Cementerio en vez de destruir al Dragón?", "Banish \"Return of the Dragon Lords\" from your GY instead of destroying the Dragon?"), dl_run)
	if z < 5 and cid in CRYSTAL_BEAST_IDS and free_st_zone(duel, p) >= 0:
		# The card has NOT landed in the Graveyard yet when this runs on the effect route (measured 2026-12-11:
		# find_pile_index_by_id is -1 here and the card is in the GY one tick later), so the placement is queued and
		# drained by process_pending_gy_banish once it lands - the same deferral the banish rider already uses.
		var cb_src_z: int = z
		var cb_run := func() -> void:
			var ci: int = find_pile_index_by_id(duel, p, LOC_GRAVE, cid)
			if ci >= 0 and free_st_zone(duel, p) >= 0:
				var cz: int = set_st_from_pile(duel, p, LOC_GRAVE, ci, p, true)
				if cz >= 5:
					mark_continuous_spell(duel, p, cz, cb_src_z)
			elif free_st_zone(duel, p) >= 0:
				# The card has not landed yet (measured 2026-12-11: -1 here, in the GY one tick later). Queue the
				# placement ONLY because the player accepted: the append lives inside cb_run, so a declined
				# placement is never carried out later by the drain. src_z rides along for the mark.
				state(duel).get_or_add("pending_gy_banish", []).append([p & 1, cid, turn_number(duel), "crystal", cb_src_z])
		optional_text(duel, p, lang_text("وضع حيوان البلور في منطقة السحر والفخ كسحر مستمر؟", "¿Colocar a la Bestia de Cristal boca arriba en tu Zona de Magia/Trampa como una Magia Continua?", "Place the Crystal Beast face-up in your Spell/Trap Zone as a Continuous Spell?"), cb_run)
	# Valkyrie Erda (3908): "Any card destroyed by battle or card effect that would be sent to your opponent's GY is
	# banished instead." A DESTINATION redirect, not a prevention: every protection above already decided the destroy,
	# the engine's destroy primitive ran and the destroyed hooks fired. The card then leaves the GY for the banish pile
	# through the shared retry, because the Core engine lands a battle-destroyed card in the GY after its destroyed
	# hooks. The gate is the OPPONENT's qualifying Erda, so a card destroyed on Erda's own side still reaches its
	# owner's GY, and a card that was never destroyed is untouched.
	if CustomEffectsMonsters2.erda_controlled(duel, 1 - (p & 1)):
		banish_destroyed_from_gy(duel, p & 1, cid)
	process_pending_gy_banish(duel)
	# Horus (3401..3404): a card you controlled left the field by an opponent's card effect.
	CustomEffectsHorus.on_left_field(duel, p, cid, int(state(duel).get("effect_source_p", -1)) == 1 - p, z)


static func banish_zone(duel, p: int, z: int, face_down := false) -> bool:
	p &= 1
	if zone_idx(duel, p, z) == 0:
		return false
	if wildheart_trap_immune(duel, p, z) or spell_immune_at(duel, p, z) or trap_immune_at(duel, p, z):
		return false
	var left_idx: int = zone_idx(duel, p, z)
	var left_cid: int = raw_id(duel, left_idx)
	var nt_was_up: int = 1 if is_face_up(duel, p, z) else 0 # 3941 clause 2, read before the removal
	note_banished(duel, p, zone_id(duel, p, z))
	if is_joey(duel):
		duel.f5778f0(p, z, 1 if face_down else 0)
	else:
		duel.f54e340(p, z, 1 if face_down else 0, DuelMem.REMOVE_BANISH)
	clear_zone_state(duel, p, z)
	CustomEffectsHorus.on_left_field(duel, p, left_cid, int(state(duel).get("effect_source_p", -1)) == 1 - p, z)
	CustomEffectsMonsters2.on_left_field(duel, p, left_cid)
	CustomEffectsSpells.on_yubel_left_by_effect(duel, p, left_cid, z, nt_was_up) # 3941 Nightmare Throne clause 2
	return true


static func banish_from_pile(duel, p: int, loc: int, i: int, ignore_necrovalley := false) -> int:
	return move_pile_card(duel, p, loc, i, p, LOC_BANISH, false, false, ignore_necrovalley)


static func bounce_zone(duel, p: int, z: int) -> bool:
	p &= 1
	if zone_idx(duel, p, z) == 0:
		return false
	if wildheart_trap_immune(duel, p, z) or spell_immune_at(duel, p, z) or trap_immune_at(duel, p, z):
		return false
	var left_idx: int = zone_idx(duel, p, z)
	var left_cid: int = raw_id(duel, left_idx)
	var nt_was_up: int = 1 if is_face_up(duel, p, z) else 0 # 3941 clause 2, read before the removal
	if is_joey(duel):
		duel.f5779d0(p, z, p, 0)
	else:
		duel.f54e420(p, z, 0)
	clear_zone_state(duel, p, z)
	CustomEffectsHorus.on_left_field(duel, p, left_cid, int(state(duel).get("effect_source_p", -1)) == 1 - p, z)
	CustomEffectsMonsters2.on_left_field(duel, p, left_cid)
	CustomEffectsSpells.on_yubel_left_by_effect(duel, p, left_cid, z, nt_was_up) # 3941 Nightmare Throne clause 2
	# Spring of Rebirth (2784): su controlador gana 500 cada vez que un monstruo vuelve a la mano.
	for pl in 2:
		if has_faceup_id(duel, pl, 2784):
			heal(duel, pl, 500)
	return true


static func spin_zone(duel, p: int, z: int, to_bottom := false) -> bool:
	p &= 1
	var idx: int = zone_idx(duel, p, z)
	if idx == 0:
		return false
	var cid: int = raw_id(duel, idx)
	var nt_was_up: int = 1 if is_face_up(duel, p, z) else 0 # 3941 clause 2, read before the engine moves the card
	var entry_val: int = zone_entry(duel, p, z)
	var owner: int = (entry_val >> 12) & 1
	var dst_slot: int = 0 if to_bottom else pile_count(duel, owner, LOC_DECK)
	# Campo -> mazo: el rival no lo recibe como comando del motor, se replica por id y zona (op 8).
	net_rep_send_move(duel, 8, p, 0, 0, owner, 0, to_bottom, cid, 0, z)
	if is_joey(duel):
		var tmp: int = duel.m.local(4)
		var entry: int = duel.m.u32(JoeyMem.zone(p, z))
		duel.m.set_u32(tmp, entry)
		duel.f570790(p, z, 0)
		duel.f5708d0(owner, LOC_DECK, 1 if to_bottom else 0, tmp)
		_present(duel, "move", {
			"p": p,
			"card": cid,
			"from": (p & 1) | ((z & 0xf) << 1),
			"to": (owner & 1) | ((LOC_DECK & 0xf) << 1) | ((dst_slot & 0xff) << 5),
			"reason": 0,
		})
	else:
		if to_bottom:
			var tmp: int = duel.m.local(4)
			var entry: int = duel.m.u32(DuelMem.zone(p, z))
			duel.m.set_u32(tmp, entry)
			duel.f54ca50(p, z, 0)
			duel.f542c40(p, z)
			duel.f5425a0(owner, tmp)
			_present(duel, "move", {
				"p": p,
				"card": cid,
				"from": (p & 1) | ((z & 0xf) << 1),
				"to": (owner & 1) | ((LOC_DECK & 0xf) << 1) | ((dst_slot & 0xff) << 5),
				"reason": 0,
			})
		else:
			duel.f54e510(p, z)
	mark_zone_left(duel, p, z, idx) # the index the engine still answers with; see zone_occupant_left
	CustomEffectsMonsters2.on_left_field(duel, p, cid)
	CustomEffectsSpells.on_yubel_left_by_effect(duel, p, cid, z, nt_was_up) # 3941 clause 2
	clear_zone_state(duel, p, z)
	sync_visuals(duel)
	return true


## Campo -> ARRIBA del mazo. The same take-and-insert as spin_zone, but the card lands on pile index 0 (the top)
## instead of the bottom: spin_zone's to_bottom=true path appends through f5425a0 and its to_bottom=false path
## shuffles through f54e510, so neither is "place it on top of the Deck" as cards like 3209 Dreadnought Servant
## print it. This one goes through _core_put_pile_entry(..., to_bottom=false), the branch that calls f542520 - the
## insert-at-0 the deck readers document as the top (custom_effects_monsters_2.gd:3128).
## MIRROR: this is spin_zone line for line - the same take, the same Joey arm, the same net presentation - with only
## the destination slot changed. If spin_zone changes, this has to change with it, and the same goes the other way.
static func spin_zone_top(duel, p: int, z: int) -> bool:
	p &= 1
	var idx: int = zone_idx(duel, p, z)
	if idx == 0:
		return false
	var cid: int = raw_id(duel, idx)
	var nt_was_up: int = 1 if is_face_up(duel, p, z) else 0 # 3941 clause 2, read before the engine moves the card
	var entry_val: int = zone_entry(duel, p, z)
	var owner: int = (entry_val >> 12) & 1
	net_rep_send_move(duel, 8, p, 0, 0, owner, 0, false, cid, 0, z)
	if is_joey(duel):
		var jtmp: int = duel.m.local(4)
		duel.m.set_u32(jtmp, duel.m.u32(JoeyMem.zone(p, z)))
		duel.f570790(p, z, 0)
		duel.f5708d0(owner, LOC_DECK, 0, jtmp)
		_present(duel, "move", {"p": p, "card": cid, "from": (p & 1) | ((z & 0xf) << 1),
			"to": (owner & 1) | ((LOC_DECK & 0xf) << 1), "reason": 0})
	else:
		var tmp: int = duel.m.local(4)
		duel.m.set_u32(tmp, duel.m.u32(DuelMem.zone(p, z)))
		duel.f54ca50(p, z, 0)
		duel.f542c40(p, z)
		_core_put_pile_entry(duel, owner, LOC_DECK, tmp, false)
		_present(duel, "move", {"p": p, "card": cid, "from": (p & 1) | ((z & 0xf) << 1),
			"to": (owner & 1) | ((LOC_DECK & 0xf) << 1), "reason": 0})
	CustomEffectsMonsters2.on_left_field(duel, p, cid)
	CustomEffectsSpells.on_yubel_left_by_effect(duel, p, cid, z, nt_was_up) # 3941 clause 2
	clear_zone_state(duel, p, z)
	sync_visuals(duel)
	return true

static func tribute_zone(duel, p: int, z: int) -> bool:
	p &= 1
	var idx = zone_idx(duel, p, z)
	if idx == 0 or z >= 5:
		return false
	# Ojama Trio (3015) y Multiplication of Ants (3111): sus fichas no se pueden ofrendar.
	if bool(zflags(duel, p, z).get("cannot_tribute", false)):
		return false
	var cid = raw_id(duel, idx)
	state(duel)["trib_log"].append({"p": p, "serial": int(state(duel).get("resolve_serial", 0)), "turn": turn_number(duel), "cid": cid, "face_up": is_face_up(duel, p, z)})
	if is_joey(duel):
		# f577cf0 solo encola el comando de ofrenda y no vacia la zona: se manda la carta
		# al cementerio por la misma ruta que la destruccion (576960) y se comprueba.
		duel.f577b90(p, z)
		if duel.m.u32(JoeyMem.zone(p, z)) & 0xfff != 0:
			duel.f577b30(p, z)
	else:
		duel.f54ea40(p, z)
	CustomEffectsMonsters2.on_left_field(duel, p, cid)
	clear_zone_state(duel, p, z)
	state(duel)["sent_gy_this_turn"][p].append(cid)
	state(duel)["sent_gy_field_this_turn"][p].append(cid)
	sync_visuals(duel)
	return true


static func add_from_pile_to_hand(duel, p: int, loc: int, i: int) -> int:
	var owner = p & 1
	var idx = move_pile_card(duel, owner, loc, i, owner, LOC_HAND)
	if idx > 0 and loc == LOC_DECK:
		shuffle_deck(duel, owner)
	return idx


static func send_from_deck_to_gy(duel, p: int, i: int) -> int:
	var owner = p & 1
	var idx = move_pile_card(duel, owner, LOC_DECK, i, owner, LOC_GRAVE)
	if idx > 0:
		shuffle_deck(duel, owner)
	return idx


## Kaiser Colosseum (2930): the opponent of its controller can't place a monster if that would give them more monsters
## than the controller has (the controller needs at least 1 monster).
static func colosseum_blocks(duel, p: int) -> bool:
	p &= 1
	var c: int = 1 - p
	if not has_faceup_id(duel, c, 2930):
		return false
	var mine: int = count_monsters(duel, c, false)
	return mine >= 1 and count_monsters(duel, p, false) + 1 > mine


## Amazoness Fighter (2945) and Gravekeeper's Vassal (2890): battle damage taken by `recv_p`, given the two monsters
## in the battle. Returns the amount to apply.
static func adjust_battle_damage_taken(duel, recv_p: int, atk_p: int, atk_z: int, def_p: int, def_z: int, amount: int) -> int:
	if amount <= 0 or is_skill_drain_active(duel):
		return amount
	for side in 2:
		var sp: int = atk_p if side == 0 else def_p
		var sz: int = atk_z if side == 0 else def_z
		if sz >= 0 and sz < 5 and (sp & 1) == (recv_p & 1) and zone_idx(duel, sp, sz) != 0 and is_face_up(duel, sp, sz) and zone_id(duel, sp, sz) == 2945:
			return 0
	return amount


## True if the controller `side_p` has a face-up monster with id `cid` among the two monsters in the battle.
static func battle_side_has(duel, side_p: int, cid: int, atk_p: int, atk_z: int, def_p: int, def_z: int) -> bool:
	for side in 2:
		var sp: int = atk_p if side == 0 else def_p
		var sz: int = atk_z if side == 0 else def_z
		if sz >= 0 and sz < 5 and (sp & 1) == (side_p & 1) and zone_idx(duel, sp, sz) != 0 and is_face_up(duel, sp, sz) and zone_id(duel, sp, sz) == cid:
			return true
	return false


## Clock Tower Prison (3797) clause 2: "While there are 4 or more Clock Counters on this card, you do not take
## any battle damage." This predicate is the whole of the card's clause 2 - 3797 has no other code in the tree.
## Read LIVE from the card in the Field Zone and NOT cached in a flag: a stamp written by a continuous enforce
## outlives its source for the rest of the turn when the Field Spell is destroyed mid-turn, and a cache nobody
## clears reports a protection the player no longer has. The counters are read under both kind names in use -
## "clock" for the card's own name and "spell" for the generic kind the other counter cards write - and the
## larger is taken, so a counter placed by either path counts.
## CALLED FROM battle_damage_final ONLY (two lines). That is deliberate: battle_damage has no caller in the tree,
## so a gate hung there is a gate no battle reaches - measured, and that is how the first cut of this fix failed.
static func clock_tower_no_battle_damage(duel, p: int) -> bool:
	p &= 1
	if not is_face_up(duel, p, 10):
		return false
	if zone_id(duel, p, 10) != 3797:
		return false
	var n: int = maxi(get_counter(duel, p, 10, "clock"), get_counter(duel, p, 10, "spell"))
	return n >= 4


## A Field Spell still protects its controller from positive battle damage under Skill Drain.
## Apply after monster effects (or after their bypass), so redirected damage goes to the right reader.
static func _clock_tower_battle_damage(duel, atk_p: int, def_p: int, to_atk: int, to_def: int) -> Vector2i:
	if to_atk > 0 and clock_tower_no_battle_damage(duel, atk_p):
		to_atk = 0
	if to_def > 0 and clock_tower_no_battle_damage(duel, def_p):
		to_def = 0
	return Vector2i(to_atk, to_def)


## Final battle damage for one battle: x = damage to the attacker's player `atk_p`, y = damage to `def_p`.
## Susa Soldier (2733) halves what it inflicts, Amazoness Swords Woman (2981) sends the damage its controller would
## take to the opponent, Amazoness Fighter (2945) stops the damage its controller would take.
## `atk_cid` / `def_cid` are the ids of the two battling monsters when the caller knows them (the Core engine has
## already cleared a destroyed monster's zone by the time damage is applied); -1 reads them from the zones.
static func battle_damage_final(duel, atk_p: int, atk_z: int, def_p: int, def_z: int, to_atk_raw: int, to_def_raw: int, atk_cid := -1, def_cid := -1) -> Vector2i:
	# One Day of Peace (3983): "neither player takes damage" - the engine's own damage step applies the
	# amounts this returns only when they are non-zero (duel_port_m.gd:1412/1429), so (0,0) suppresses both halves
	# of the battle with no LP command issued at all.
	if odop_active(duel):
		return Vector2i(0, 0)
	if atk_cid < 0:
		atk_cid = zone_id(duel, atk_p, atk_z) if (atk_z >= 0 and atk_z < 5 and zone_idx(duel, atk_p, atk_z) != 0 and is_face_up(duel, atk_p, atk_z)) else 0
	if def_cid < 0:
		def_cid = zone_id(duel, def_p, def_z) if (def_z >= 0 and def_z < 5 and zone_idx(duel, def_p, def_z) != 0 and is_face_up(duel, def_p, def_z)) else 0
	var drain: bool = is_skill_drain_active(duel)
	var to_atk: int = to_atk_raw
	var to_def: int = to_def_raw
	if not drain:
		if def_cid == 2733 and to_atk > 0:
			to_atk = (to_atk + 1) / 2
		if atk_cid == 2733 and to_def > 0:
			to_def = (to_def + 1) / 2
		# Masked HERO Anki (3248): "can attack directly, but when it does so using this effect, the battle damage
		# inflicted to your opponent is halved." DIRECT ONLY. Two call conventions mark it: the prompt path
		# (custom_card_effects.gd, battle_damage_to) passes -1, and the engine's own damage step (f574420 ->
		# duel_port_m.gd) passes 5 - measured, with 0xa114c0 = 0x2836 (bit 0x4 = the direct route) on a real direct
		# attack from this card. An ordinary attack arrives with def_z 0..4, so it keeps its full damage
		# (zz_anki_3248_direct's control measures that).
		if atk_cid in [3248, 3927] and (def_z < 0 or def_z >= 5) and to_def > 0:
			to_def = (to_def + 1) / 2
		# 3188 Rampart Blaster: "can attack while in face-up Defense Position ... and if it does, this card's ATK is
		# halved during damage calculation only." Its own gate withholds the permission unless the opponent controls
		# no monsters, so this attack is always direct - keyed like 3248 above, so the halving is the damage
		# calculation's and never the card's stat (the stat arm measures that).
		# POSITION, and it is the whole clause: the halving applies "if it does" - i.e. only when the attack was
		# declared from face-up Defence Position. Without this test the card halved EVERY direct attack it made,
		# including from Attack Position: measured at 02357ebc, an Attack Position 3188 attacking into an empty
		# field dealt 1000 instead of 2000 (hero_3188_defpos_damage.json, arm 3). 3248 and 3927 above do NOT get
		# this test, and that is deliberate rather than an oversight: both print a direct-attack halving with no
		# position condition, so for them the direct route alone is the clause.
		if atk_cid == 3188 and (def_z < 0 or def_z >= 5) and to_def > 0 and not is_atk_pos(duel, atk_p, atk_z):
			to_def = (to_def + 1) / 2
	# Rod of the Mind's Eye (3079): battle damage the equipped monster inflicts becomes 1000. This Equip Spell still applies under Skill Drain.
	if equipped_with(duel, atk_p, atk_z, 3079) and to_def > 0:
		to_def = 1000
	if def_z >= 0 and def_z < 5 and equipped_with(duel, def_p, def_z, 3079) and to_atk > 0:
		to_atk = 1000
	if drain:
		return _clock_tower_battle_damage(duel, atk_p, def_p, to_atk, to_def)
	# Neos Knight (2564, c72926163 EFFECT_NO_BATTLE_DAMAGE): neither player takes damage from battles involving it.
	if atk_cid == 2564 or def_cid == 2564:
		return Vector2i(0, 0)
	var a_sw: bool = atk_cid == 2981
	var d_sw: bool = def_cid == 2981
	var res_a: int = 0 if a_sw else to_atk
	var res_d: int = 0 if d_sw else to_def
	if a_sw and not d_sw:
		res_d += to_atk
	if d_sw and not a_sw:
		res_a += to_def
	if atk_cid == 2945:
		res_a = 0
	if def_cid == 2945:
		res_d = 0
	var res: Vector2i = _clock_tower_battle_damage(duel, atk_p, def_p, res_a, res_d)
	res_a = res.x
	res_d = res.y
	# Clock Tower Prison (3797) clause 2: the card protects its CONTROLLER, whichever side of the battle he is on,
	# BERSERKER SOUL (3943) GATE INPUT. Its activation requirement is "when a monster you control inflicts 1500 or
	# less damage to your opponent by a direct attack" - the damage that WAS inflicted, after every modifier above.
	# battle_damage_to answers the PRE-damage prediction and is the wrong number to gate on, so the applied amount is
	# recorded here, at the one function the battle path actually reaches (duel_port_m.gd:1378 and joey_port_t.gd:383).
	# Read by the harness query keys pN.bdmg / pN.bdmgdirect.
	if res_d > 0:
		state(duel)["last_battle_damage"] = {"recv_p": def_p & 1, "atk_p": atk_p & 1, "atk_z": atk_z,
				"amount": res_d, "direct": (def_z < 0 or def_z >= 5), "turn": turn_number(duel)}
	elif res_a > 0:
		state(duel)["last_battle_damage"] = {"recv_p": atk_p & 1, "atk_p": def_p & 1, "atk_z": def_z,
				"amount": res_a, "direct": (def_z < 0 or def_z >= 5), "turn": turn_number(duel)}
	return Vector2i(res_a, res_d)


static var _core_ss_deferred := false


## "Must be Special Summoned by <X>, and cannot be Special Summoned by other ways." 3231 by Yubel (3230) and 3234 by
## Yubel - Terror Incarnate (3231). The named card's own effect sets yubel_ss_src to its id around the summon; every
## other route through the Special Summon primitives is refused, ignore_conditions or not.
const NAMED_SS_BY := {3231: 3230, 3234: 3231}


static func ss_route_ok(duel, cid: int, ignoring := false, loc := -1) -> bool:
	var src: int = int(NAMED_SS_BY.get(cid, 0))
	if src == 0:
		return true
	# "IGNORING ITS SUMMONING CONDITIONS" REACHES THIS ROUTE, FROM THE HAND OR THE DECK ONLY. OCG rulings (September
	# 2025 update, ygorganization.com/ocg-september-2025-rulings-update): an effect that ignores Summoning conditions
	# may Special Summon a monster whose own text restricts how it must be Summoned - "even if a monster has text that
	# restricts its Special Summoning methods, you can still Special Summon it ignoring that text". The same ruling
	# keeps the public-pile limit: from the Graveyard, the banishment or a face-up Extra Deck the monster must have
	# been properly Summoned first, so the refusal stands there. That is why this is gated on the pile and not on the
	# flag alone. The flag comes only from special_summon_from_pile, the primitive a card's own "ignoring its Summoning
	# conditions" text resolves through; 3230's and 3231's named routes are unchanged.
	if ignoring and (loc == LOC_HAND or loc == LOC_DECK):
		return true
	return int(state(duel).get("yubel_ss_src", 0)) == src


## "Cannot be Special Summoned" is a property of the CARD, not of the route that summons it, so a resolve that asks
## only "is this a monster" will summon it. Measured on A Hero Emerges (3108), which Special Summoned Tsukuyomi (2675)
## out of the hand: the card's own text says "that monster is sent to the Graveyard without being Special Summoned".
##
## The two sets below are read off the pool this tree ships, not guessed. Every row of
## `assets/cards/extra_cards.json` whose English description carries "Cannot be Special Summoned." is absolute and is
## in SS_FORBIDDEN_IDS; the qualified forms are NOT absolute and are kept apart, because a check that refuses them
## from every pile would refuse a summon the card allows: "Cannot be Special Summoned from the GY" (2687, 2688, 2689,
## 2691, 2744, 2866) and "from the GY the turn this card was sent to the GY" (3628, conditional, not listed here).
## Regenerate the absolute set with:
##   python3 -c "import json;rows=json.load(open('assets/cards/extra_cards.json'))['cards'];print([r['internal_id'] for r in rows if 'Cannot be Special Summoned.' in ((r.get('descriptions') or {}).get('eng') or '')])"
## These sets are a FLOOR, not a census. The match is on the English wording, so a card that words the prohibition
## differently is absent from them and stays summonable; a reader who takes the list as complete will call a card
## legal because it is not in it. Absence here proves nothing - it only means the description did not match.
const SS_FORBIDDEN_IDS := [2501, 2503, 2574, 2581, 2661, 2662, 2663, 2675, 2700, 2703, 2732, 2763, 2885, 3704]
## Cards that may be Special Summoned, but not out of the Graveyard.
const SS_GY_FORBIDDEN_IDS := [2687, 2688, 2689, 2691, 2744, 2866]


## The primitive a resolve asks instead of copying the test: "may this card be Special Summoned from `loc` at all".
## It answers the card's own legality and nothing else - player locks are ss_lock_refuses, a named summon route is
## ss_route_ok, and a full field is free_monster_zone. All four are separate questions and a resolve needs each.
static func ss_intrinsic_refuses(cid: int, loc: int) -> bool:
	if cid <= 0:
		return false
	if cid in SS_FORBIDDEN_IDS:
		return true
	if loc == LOC_GRAVE and cid in SS_GY_FORBIDDEN_IDS:
		return true
	return false


## The same question asked on the NATIVE Special Summon route (0x71, duel_port_a f405d10), which does not pass through
## special_summon_from_pile and so never reached ss_intrinsic_refuses: measured 2026-12-10, Monster Reborn (1008)
## revived The Winged Dragon of Ra (2501) there while the pile route refused the same summon.
## One exception belongs to the route and not to the primitive, because it is the card's own text naming its way in:
## Millennium Revelation (2610) effect 2 sets reborn_ra_turn and Monster Reborn may revive Ra that turn. can_reborn_ra
## already answers exactly that, and the 0x3f0 target filter already reads it, so this reads the same predicate rather
## than a second copy of the rule. Nothing else is excepted here: a card whose text names its own summon route is
## ss_route_ok's question, and no such card is in SS_FORBIDDEN_IDS.
static func ss_intrinsic_refuses_native(duel, cid: int, loc: int, owner_p: int) -> bool:
	if not ss_intrinsic_refuses(cid, loc):
		return false
	if can_reborn_ra(duel, owner_p, cid):
		return false
	return true


## Put a card that a route has already taken OUT of its pile (a limbo entry, not a pile slot) back into the pile it
## came from. The native Special Summon route takes the target out of the pile while the effect resolves and only
## then issues 0x71, so a gate at 0x71 that merely stopped the placement would strand the card in no zone at all
## (measured 2026-12-10: GY 1 -> 0 with the field still empty). The card text asks for the card to stay where it
## was, so the refusal puts it back instead of dropping it. Same two primitives move_pile_card uses for a put.
static func put_limbo_entry_back(duel, p: int, loc: int, entry_addr: int) -> void:
	p &= 1
	if is_joey(duel):
		duel.f5708d0(p, loc, 0, entry_addr)
		return
	match loc:
		LOC_HAND:
			duel.f544c50(p, entry_addr)
		LOC_DECK:
			duel.f542520(p, entry_addr)
		LOC_BANISH:
			duel.f5443a0(entry_addr)
		_:
			# GY, and the default: the card's owner comes from bit 12 of the entry, so an opponent's monster goes
			# back to the opponent's Graveyard, which is where Monster Reborn took it from.
			_put_core_gy_without_send(duel, (duel.m.u32(entry_addr) >> 12) & 1, entry_addr)


## Restoring a failed Summon or repositioning a GY entry is not a send to the GY.
static func _put_core_gy_without_send(duel, p: int, entry_addr: int) -> void:
	var st := state(duel)
	var prev := bool(st.get("shadow_mist_gy_restore", false))
	st["shadow_mist_gy_restore"] = true
	_core_put_pile_entry(duel, p, LOC_GRAVE, entry_addr)
	if not prev:
		st.erase("shadow_mist_gy_restore")


## --- "cannot Special Summon" locks, enforced where the card actually enters the field -------------------------
## Measured 2026-12-08: every lock was read only in CustomCardEffects.can_special_summon, and the path a card takes
## when its own effect summons something does not pass through it, so 3622 Destiny HERO - Malicious summoned itself
## with Ra's Disciple face-up, and every restriction in special_locked was decorative. This is the check that binds.
## Each lock carries its OWN exception, so there is no shared id list to keep in step:
##   - kind "heroic" / "hero" (3708, 3617): a card of that archetype may be summoned, whatever is summoning it.
##   - Ra's Disciple (3406): anything may be summoned BY ITS OWN EFFECT - the test is which effect is running
##     (effect_source_id), not what is being summoned, because its text is "except by this card's effect".
##   - Millennium Ankh / Non Aggression Area (cannot_summon_until_turn): no exception at all.
##   - kind "divine" / "machine": the two kinds that were already read in CustomEffectsMonsters1, same rules here.
## The player tested is target_p, the player the monster arrives for: that is who "you cannot Special Summon" binds.
static func ss_lock_refuses(duel, p: int, cid: int) -> bool:
	p &= 1
	if cid <= 0:
		return false
	# Unchained Soul of Sharvara (4003): "while it is face-up in the Monster Zone, you cannot Special Summon monsters,
	# except Fiend monsters." A CONTINUOUS clause, so it is read here from the board every time a summon is asked
	# instead of being written into a flag once - a flag would have to be re-armed every time the card came or went.
	# Its own summon is a Fiend and passes. Race 3 is Fiend in this tree (race_label records the order).
	if has_faceup_id(duel, p, 4003):
		var svl_i: int = card_idx(duel, cid)
		if svl_i == 0 or monster_race(duel, svl_i) != 3:
			return true
	var pf: Dictionary = pflags(duel, p)
	var t: int = turn_number(duel)
	var src_id: int = int(state(duel).get("effect_source_id", -1))
	if int(pf.get("cannot_summon_until_turn", -1)) == t:
		return true
	if find_zone_of_id(duel, p, 3406, true) >= 0 and src_id != 3406:
		return true
	if int(pf.get("ss_lock_until_ep", -1)) == t:
		var kind := str(pf.get("ss_lock_kind", ""))
		if kind == "divine":
			return cid not in EGYPTIAN_GOD_IDS
		if kind == "machine":
			var mi: int = card_idx(duel, cid)
			return mi == 0 or monster_race(duel, mi) != 7
		if kind == "dark_hero":
			# "except DARK "HERO" monsters" (3208 Destiny HERO - Doom Overlord): the exception is an attribute AND a name,
			# so both are read - prop_of for the attribute (bits 29-31) and the printed name for "HERO".
			var dhi: int = card_idx(duel, cid)
			return dhi == 0 or ((prop_of(duel, dhi) >> 29) & 7) != 2 or not name_matches(duel, dhi, "hero")
		if kind == "heroic" or kind == "hero":
			var hi: int = card_idx(duel, cid)
			return hi == 0 or not name_matches(duel, hi, kind)
	return false


## Key of the last summon trigger dispatched by the pile route. Read by on_summon_or_flip so a call site that
## still dispatches by hand cannot fire the same trigger twice (a double fire is silent and worse than a dead one).
static func sof_key(p: int, z: int, cid: int, kind: String) -> String:
	return "%d:%d:%d:%s" % [p & 1, z, cid, kind]


static func special_summon_from_pile(duel, src_p: int, loc: int, i: int, target_p: int, face_up := true, def_pos := false, forced_z := -1, ignore_conditions := false) -> int:
	src_p &= 1
	target_p &= 1
	if colosseum_blocks(duel, target_p):
		return -1
	if is_joey(duel) and not _core_ss_deferred and free_monster_zone(duel, target_p) < 0 and joey_queue_busy(duel):
		# Joey full field: the cost Tributed a monster but the engine still holds the zone until it drains the queue.
		# Same deferral as Core, through after_queue (runs from on_phase_tick once the queue is empty).
		var j_hook: Callable = duel.get_meta("ss_defer_hook") if duel.has_meta("ss_defer_hook") else Callable()
		after_queue(duel, func() -> void:
			_core_ss_deferred = true
			var jz: int = special_summon_from_pile(duel, src_p, loc, i, target_p, face_up, def_pos, -1, ignore_conditions)
			_core_ss_deferred = false
			if jz >= 0 and j_hook.is_valid():
				j_hook.call(jz))
		return -1
	if not is_joey(duel) and not _core_ss_deferred and free_monster_zone(duel, target_p) < 0 and core_tribute_pending(duel, target_p):
		# The cost Tributed a monster to make room (full field) but the engine has not removed it yet: summon once the
		# queue is empty. The card's own follow-up (on_summon_or_flip) runs through the hook CustomCardEffects.special_summon set.
		var d_hook: Callable = duel.get_meta("ss_defer_hook") if duel.has_meta("ss_defer_hook") else Callable()
		var d_pend: Array = duel.get_meta("after_queue_core", [])
		d_pend.append(func() -> void:
			_core_ss_deferred = true
			var dz: int = special_summon_from_pile(duel, src_p, loc, i, target_p, face_up, def_pos, -1, ignore_conditions)
			_core_ss_deferred = false
			if dz >= 0 and d_hook.is_valid():
				d_hook.call(dz))
		duel.set_meta("after_queue_core", d_pend)
		return -1
	# forced_z: la zona que eligio la maquina que resolvio (op 1 la lleva). Si aqui no esta libre se usa la primera.
	var z = forced_z if (forced_z >= 0 and forced_z < 5 and monster_zone_usable(duel, target_p, forced_z)) else free_monster_zone(duel, target_p)
	if z < 0:
		return -1
	if loc != LOC_FUSION and int(pflags(duel, target_p).get("ss_fusion_only_turn", -1)) == turn_number(duel):
		return -1  # Elemental HERO Blazeman: cannot Special Summon except Fusion Monsters this turn
	if loc == LOC_GRAVE and is_necrovalley_active(duel):
		# Necrovalley (2846): its clause negates the move out of the Graveyard, ignore_conditions or not.
		# Redundant with the guard now inside move_pile_card (2026-12-09); kept because this route refuses before any
		# summon condition or lock is evaluated, and the two refusals are cheap and say different things.
		return -1
	if loc == LOC_GRAVE and not ignore_conditions and not is_joey(duel) and duel.f56b9e0(src_p, i) == 0:
		return -1  # "Must be Fusion Summoned / cannot be Special Summoned by other ways": bit 14 of the grave entry
	var idx = pile_idx(duel, src_p, loc, i)
	if idx == 0:
		return -1
	var cid: int = raw_id(duel, idx)
	if ss_lock_refuses(duel, target_p, cid):
		return -1
	# ignore_conditions is the card's own text naming a way in ("Special Summon 1 ... ignoring its Summoning
	# conditions", 2504 Immortal Phoenix summoning 2503 Sphere Mode), so the card's own legality is exactly what it
	# overrides. Measured 2026-12-10: with the unconditional form this gate refused 2503 for 2504's End Phase and the
	# card never arrived; short-circuiting this one line and changing nothing else made the summon land again.
	if ss_intrinsic_refuses(cid, loc) and not ignore_conditions:
		return -1  # the card's own text: "Cannot be Special Summoned" (or "from the GY"), whatever the route
	# Toon World condition (726/727/728/766): "This card cannot be summoned unless Toon World is on the field". A
	# conditional restriction, so it is asked here, on the pile route, at the moment of the summon, against the
	# receiving player's own face-up Toon World - the same predicate and the same side as the Toon Special Summon
	# arm and the Normal Summon/Set gate in duel_port_f.gd. Measured 2026-12-12: without this, an effect calling this
	# primitive with LOC_HAND put 727 on the field with no Toon World on the board. ignore_conditions skips it for
	# the callers that deliberately override the card's own legality (2504 summoning 2503), the same way it skips
	# ss_intrinsic_refuses one line up.
	if cid in CustomCardEffects.TOON_WORLD_SUMMON_IDS and not ignore_conditions and not has_toon_world(duel, target_p):
		return -1
	if not ss_route_ok(duel, cid, ignore_conditions, loc):
		return -1
	state(duel)["ss_src_loc"] = loc  # read by "Special Summoned from the Graveyard" triggers
	# The Seal of Orichalcos (3915): "You cannot Special Summon monsters from the Extra Deck." The menu gate in
	# CustomCardEffects.can_special_summon only covers the card's own summon entry; a Polymerization or a Fusion Gate
	# resolves through this function, so the lock has to be here or the clause does nothing on the real path.
	if loc == LOC_FUSION and fusion_target_refused(duel, target_p, cid):
		return -1
	if loc == LOC_FUSION and not bool(state(duel).get("mf_keep", false)):
		take_fusion_check(duel, target_p, cid)  # invocacion que no es de fusion: no deja materiales
	var tmp: int = duel.m.local(4)
	if is_joey(duel):
		var src: int = duel.f5700f0(src_p, loc, i)
		duel.f5675c0(tmp, src)
		duel.f570790(src_p, loc, i)
		duel.f568610(target_p, z, tmp, 1 if def_pos else 0, 1 if face_up else 0)
	else:
		if not _core_take_pile_entry(duel, src_p, loc, i, tmp):
			return -1
		duel.f5422b0(target_p, z, tmp, 1 if def_pos else 0, 1 if face_up else 0)
		var zn = DuelMem.zone(target_p, z)
		if face_up:
			duel.m.set_u8(zn + 6, duel.m.u8(zn + 6) | 2)
		else:
			duel.m.set_u8(zn + 6, duel.m.u8(zn + 6) & ~2)
	if loc == LOC_FUSION and not is_joey(duel):
		# A card summoned from the Fusion Deck was Fusion Summoned: mark it the way the engine's op 0x92 does
		# (bit 14 of the entry), so f56b9e0 lets it come back from the Graveyard later and a revive does not.
		var fz: int = DuelMem.zone(target_p, z)
		duel.m.set_u32(fz, duel.m.u32(fz) | 0x4000)
		# The same fact as a zone flag and a per-(card, player) tally, so a hook that runs after the zone is cleared
		# (on_destroyed has no zone argument) can still read it. 3183 Wake Up Your Elemental HERO is the first
		# reader: its Warrior summon is gated on "if this Fusion Summoned card is destroyed". Written here rather
		# than in the card, because this block is the one place the tree knows the summon came from the Extra Deck.
		set_zflag_net(duel, target_p, z, "fusion_summoned", true)
		var fs_tk: String = "%d:%d" % [cid, target_p & 1]
		var fs_tally: Dictionary = state(duel).get_or_add("fusion_summoned_tally", {})
		fs_tally[fs_tk] = int(fs_tally.get(fs_tk, 0)) + 1
	net_rep_send_move(duel, 1, src_p, loc, i, target_p, 0, false, cid, (1 if def_pos else 0) | ((1 if face_up else 0) << 1), z)
	if loc == LOC_DECK:
		shuffle_deck(duel, src_p)
	state(duel)["summoned_this_turn"][target_p].append(cid)
	var flags: int = (1 if def_pos else 0) | ((1 if face_up else 0) << 1)
	_present(duel, "move", {
		"p": src_p,
		"card": cid,
		"from": (src_p & 1) | ((loc & 0xf) << 1) | ((i & 0xff) << 5),
		"to": (target_p & 1) | ((z & 0xf) << 1) | ((1 if def_pos else 0) << 14) | ((1 if face_up else 0) << 15),
		"reason": 1,
	})
	# The "move" above already flew the card into the zone and it is visible; without native_base_visible the
	# "special" effect hides that zone object again for its 41 frames (revived card hidden, then shown).
	# ARRIVAL (2026-12-16): native_base_visible removed here too. The "special" effect draws this card itself
	# for the whole animation and the flight leaves it in the air, never resting in the destination zone, so
	# withholding the zone costs nothing and the card arrives out of the effect instead of sitting under it
	# (measured: flight bd=0 throughout the move, handover to mode "special" at f=19, tally
	# hidden_after_the_card_was_drawn=0 on both trees - no fly-in, blink, redraw).
	_present(duel, "special", {"p": target_p, "zone": z, "card": cid, "flags": flags})
	# Summon trigger. This is the one place a card lands on the field from a pile, so it is the one place the
	# trigger belongs: the call sites used to dispatch by hand (50 of 195 did, 145 did not) and a card summoned
	# through one of the 145 was never told it had been summoned. Suppressed while a replication packet is being
	# applied: the machine replaying the summon must not resolve the trigger as well, or both machines resolve it.
	if int(state(duel).get("net_apply", 0)) == 0:
		state(duel)["sof_done"] = ""  # cleared so a second summon of the same card in the same zone still fires
		CustomCardEffects.on_summon_or_flip(duel, target_p, z, cid, "special")
		state(duel)["sof_done"] = sof_key(target_p, z, cid, "special")
	sync_visuals(duel)
	# The Seal of Orichalcos (3915) destroys the Special Summoned monsters its controller has when it is activated, so
	# the fact has to be recorded. The engine records it at its own summon descriptor (duel_port_n.gd:116) and the
	# custom arms record it in on_summon_or_flip; this function is the custom layer's own summon choke point and the
	# engine never sees it, so the record is written here too. The zone's own idx travels with the flag, so a flag left
	# by an earlier card in the same zone cannot be read as this card's.
	set_zflag_net(duel, target_p, z, "ss_idx", zone_idx(duel, target_p, z))
	return z

## May `p` Normal-Summon (Tribute Summon) the card at `loc`/`i` right now, if the caller can pay `tributes` Tributes?
## A SEPARATE call from the placement ON PURPOSE: a caller asks this BEFORE it spends anything, and that is the half of
## 2649 Soul Crossing that was wrong - the three Tributes were paid and the summon was refused after, so the player paid
## for nothing (measured 2026-12-10: 2501 Ra is the FIRST entry in SS_FORBIDDEN_IDS, so the Special Summon primitive
## refused it after the cost had been taken).
## Normal-summon legality is a DIFFERENT question from Special Summon legality, and ss_intrinsic_refuses is deliberately
## NOT consulted here: 2501 Ra "cannot be Special Summoned" and is still legally Tribute Summoned. A card that needs
## both questions asks both; this function does not learn the Special Summon gate.
static func can_tribute_summon_from_pile(duel, p: int, loc: int, i: int, tributes: int) -> bool:
	p &= 1
	if loc != LOC_HAND:
		return false
	var idx: int = pile_idx(duel, p, loc, i)
	if idx == 0:
		return false
	if is_extra_deck_monster(duel, idx):
		return false
	if normal_summon_used(duel, p):
		return false
	var cid: int = raw_id(duel, idx)
	if not CustomCardEffects.can_normal_summon(duel, p, cid, false):
		return false
	if ss_lock_refuses(duel, p, cid):
		return false
	var need: int = CustomCardEffects.normal_tribute_requirement_state(duel, p, cid)
	if need < 0:
		# No card-specific rule in the table: the general Level rule, the same one Ojama Match's candidate list uses.
		var lv: int = monster_level(duel, idx)
		need = 0 if lv <= 4 else (1 if lv <= 6 else 2)
	if tributes < need:
		return false
	# A Tribute frees its own zone, so a full field only blocks a summon that pays nothing.
	if tributes == 0 and free_monster_zone(duel, p) < 0:
		return false
	return true


## Perform the Normal Summon (Tribute Summon) of the card at `loc`/`i` for `target_p` and return its zone, or -1.
## THE TRIBUTES ARE THE CALLER'S TO PAY, and only after can_tribute_summon_from_pile answered true - this function
## Tributes nothing, so no caller can pay for a summon that cannot happen.
## It does NOT consult ss_intrinsic_refuses: a Tribute Summon is not a Special Summon. 2501 Ra stays in
## SS_FORBIDDEN_IDS, which is correct, and that sentence does not change because of this function.
static func tribute_summon_from_pile(duel, src_p: int, loc: int, i: int, target_p: int) -> int:
	src_p &= 1
	target_p &= 1
	if loc != LOC_HAND:
		return -1
	var z: int = free_monster_zone(duel, target_p)
	if z < 0:
		return -1
	var idx: int = pile_idx(duel, src_p, loc, i)
	if idx == 0:
		return -1
	var cid: int = raw_id(duel, idx)
	var tmp: int = duel.m.local(4)
	if is_joey(duel):
		var src: int = duel.f5700f0(src_p, loc, i)
		duel.f5675c0(tmp, src)
		duel.f570790(src_p, loc, i)
		duel.f568610(target_p, z, tmp, 0, 1)
	else:
		if not _core_take_pile_entry(duel, src_p, loc, i, tmp):
			return -1
		duel.f5422b0(target_p, z, tmp, 0, 1)
		var zn = DuelMem.zone(target_p, z)
		duel.m.set_u8(zn + 6, duel.m.u8(zn + 6) | 2)
	# A Tribute Summon IS the turn's Normal Summon: it consumes the slot unless a card granted another one.
	set_normal_summon_used(duel, target_p)
	net_rep_send_move(duel, 1, src_p, loc, i, target_p, 0, false, cid, 0 | (1 << 1), z)
	state(duel)["summoned_this_turn"][target_p].append(cid)
	_present(duel, "move", {
		"p": src_p,
		"card": cid,
		"from": (src_p & 1) | ((loc & 0xf) << 1) | ((i & 0xff) << 5),
		"to": (target_p & 1) | ((z & 0xf) << 1) | (0 << 14) | (1 << 15),
		"reason": 1,
	})
	# THE DISPATCH IS NOT OPTIONAL. on_summon_or_flip with kind "tribute" is the one call that writes the
	# tribute_summoned zone flag (custom_card_effects.gd:748-749) and fires the "when Normal Summoned" / "when Tribute
	# Summoned" triggers. Without it the monster arrives and nothing in the tree notices, and four written consumers
	# stay dead for every effect-driven Tribute Summon: 2991 Maju Garzett and 3030 Great Maju Garzett (the Tributed
	# monsters' ATK), 3051 Precious Cards from Beyond (draw on a 2+ Tribute summon), 3073 Blast Held by a Tribute (reads
	# tribute_summoned on the attacking monster). They become REACHABLE with this call - they are not measured here.
	CustomCardEffects.on_summon_or_flip(duel, target_p, z, cid, "tribute")
	return z



static func special_summon_by_id(duel, p: int, cid: int, atk := -1, def_val := -1, face_up := true, def_pos := false, forced_z := -1, ignore_locks := false, from_loc := -1, from_p := -1, from_z := -1) -> int:
	p &= 1
	# The summon locks (cannot_summon_until_turn, Ra's Disciple 3406, ss_lock_until_ep by kind) belong here, in the
	# primitive, because no caller of this function consults can_special_summon first. The parameter defaults to
	# GUARDED: ignore_locks is true at exactly two sites, both of which replay a summon another machine resolved.
	if not ignore_locks and ss_lock_refuses(duel, p, cid):
		return -1
	if not ss_route_ok(duel, cid):
		return -1
	# forced_z: the zone the resolving machine chose (op 4 carries it); if it is not free here, the first free zone.
	var z: int = forced_z if (forced_z >= 0 and forced_z < 5 and monster_zone_usable(duel, p, forced_z)) else free_monster_zone(duel, p)
	if z < 0:
		return -1
	var idx = card_idx(duel, cid)
	if idx <= 0:
		idx = card_idx(duel, 0x780) # fallback token index
	if idx <= 0:
		return -1
	var tmp: int = duel.m.local(4)
	var entry = ((p & 1) << 12) | (idx & 0xfff)
	duel.m.set_u32(tmp, entry)
	if is_joey(duel):
		duel.f568610(p, z, tmp, 1 if def_pos else 0, 1 if face_up else 0)
	else:
		duel.f5422b0(p, z, tmp, 1 if def_pos else 0, 1 if face_up else 0)
		var zn = DuelMem.zone(p, z)
		if face_up:
			duel.m.set_u8(zn + 6, duel.m.u8(zn + 6) | 2)
	if atk >= 0 or def_val >= 0:
		set_stat_val(duel, p, z, atk, def_val, false)
	var flags: int = (1 if def_pos else 0) | ((1 if face_up else 0) << 1)
	# Invocacion directa en memoria: el rival la recibe por paquete (op 4, por id) para que tenga la carta en el campo.
	net_rep_send_move(duel, 4, p, 0, 0, p, 0, false, cid, flags, z, atk, def_val)
	# native_base_visible: without it the "special" effect hides the zone object it was just placed in, so the card is
	# hidden for the whole animation (same fix as special_summon_from_pile).
	# "special_by_id": there is no pile entry to fly from, so the presentation places the zone object at the start
	# of the effect from memory (the same path the deferred token uses) instead of leaving the zone empty until
	# the queued table sync lands behind the animation.
	# ARRIVAL (2026-12-15): native_base_visible removed. The "special" effect draws this card ITSELF for the whole
	# animation (duel_basic_effects.gd:749-777, the row-jitter copy) and the core writes the zone after the wait, so
	# clearing the hide here drew the resting card underneath the effect from frame 0: the card was simply there and
	# the animation played over it (measured: by_id first_visible_frame=0, hidden_frames=0). The zone stays withheld
	# while the effect draws, and the handover is the effect's own counter>=320 frame.
	# TRAVEL WHEN THE CALLER KNOWS WHERE THE CARD CAME FROM (2026-12-20, «الاستدعاء الخاص مش بيجي من حتة»): with
	# no source the card only appears, measured on tests/duel_special_summon_probe.gd --route=by_id - zero frames of
	# "move" against 19 on the from-pile route, which is the same summon with a source. The presentation already
	# knows how to fly a "move" into a zone (the from-pile route presents exactly this before its "special"), so the
	# travel is one event, not a new animation. from_loc -1 keeps every caller that does not know a source exactly
	# as it is today.
	if from_loc >= 0:
		var fp: int = from_p if from_p >= 0 else p
		# THE ZONE RIDES IN THE INDEX BITS, exactly the way the from-pile route packs its source
		# ((src_p & 1) | ((loc & 0xf) << 1) | ((i & 0xff) << 5)). Without it a source ON THE FIELD cannot name
		# which zone it came from, and a caller that packs a zone number (0-4) as the loc names a location that
		# does not exist: zone 0 happened to work, zones 1-4 did not.
		var fz: int = from_z if from_z >= 0 else 0
		_present(duel, "move", {"p": fp, "card": cid,
			"from": (fp & 1) | ((from_loc & 0xf) << 1) | ((fz & 0xff) << 5),
			"to": (p & 1) | ((z & 0xf) << 1) | ((1 if def_pos else 0) << 14) | ((1 if face_up else 0) << 15),
			"reason": 1})
	_present(duel, "special", {"p": p, "zone": z, "card": cid, "flags": flags, "special_by_id": true})
	# MEASURED 2026-12-13: the by-id path presented "special" and NEVER dispatched the summon hook, while
	# special_summon_from_pile (4558) presents move + special and then calls on_summon_or_flip (+123). A cell that
	# Special Summoned Hero Kid 3614 through this primitive placed the card correctly and opened NO window at all
	# (ss_probe2 SS-E: windows=0); the same card summoned from the pile opened one (SS-F: dialog_open). So every
	# on-summon clause measured through by_id was measuring a summon nothing was told about.
	CustomCardEffects.on_summon_or_flip(duel, p, z, cid, "special")
	sync_visuals(duel)
	# Same record as special_summon_from_pile: this is the by-id summon path (tokens and effect summons that never had
	# a pile entry), and a monster placed here arrived by Special Summon as much as any other.
	set_zflag_net(duel, p, z, "ss_idx", zone_idx(duel, p, z))
	return z


## Core and Joey queue summons and moves: the zone stays empty in memory until the queue runs, so several summons or
## control changes in one resolution would pick the same zone. Zones handed out recently (and still empty) are skipped.
static func reserve_free_monster_zone(duel, p: int) -> int:
	p &= 1
	var tk_pend: Dictionary = duel.get_meta("pending_token_zones", {})
	var tk_now: int = Time.get_ticks_msec()
	for tk_k in tk_pend.keys():
		var tk_pz: int = int(tk_k) % 5
		var tk_pp: int = int(tk_k) / 5
		if zone_idx(duel, tk_pp, tk_pz) != 0 or tk_now - int(tk_pend[tk_k]) > 1500:
			tk_pend.erase(tk_k)
	var rz: int = -1
	for tk_z in 5:
		if monster_zone_usable(duel, p, tk_z) and not tk_pend.has(p * 5 + tk_z):
			rz = tk_z
			break
	if rz >= 0:
		tk_pend[p * 5 + rz] = tk_now
		duel.set_meta("pending_token_zones", tk_pend)
	return rz


static func spawn_token(duel, p: int, token_type := 0, def_pos := false, custom_atk := -1, custom_def := -1) -> int:
	p &= 1
	var z = free_monster_zone(duel, p)
	if z < 0:
		return -1
	if colosseum_blocks(duel, p):
		return -1
	var tid = 0x780 + clampi(token_type, 0, 4)  # 4 = Ojama Token (extra card 1924, Beast/LIGHT/Lv2)
	if is_joey(duel):
		var z2 = special_summon_by_id(duel, p, tid, custom_atk, custom_def, true, def_pos)
		return z2
	z = reserve_free_monster_zone(duel, p)
	if z < 0:
		return -1
	var b = (1 if def_pos else 0) if token_type == 0 else clampi(token_type, 0, 4)
	if token_type == 4:
		b = 4
	elif def_pos and (b == 0 or b == 3):
		b = 1
	elif not def_pos and (b == 1 or b == 2):
		b = 0
	var pbit = 0x8000 if p != 0 else 0
	duel.issue(pbit | 0xa5, z, b, 0)
	if custom_atk >= 0 or custom_def >= 0:
		set_stat_val(duel, p, z, custom_atk, custom_def, false)
	return z


## Remove the equip link of the card in S/T zone `st_z` of p without destroying anything: custom dict, per-zone equip flags and
## the engine's own link entry (kind 1) on the host zone. Safe to call when there is no link.
static func unequip_link(duel, p: int, st_z: int) -> void:
	p &= 1
	var k := "%d:%d" % [p, st_z]
	var links: Dictionary = state(duel)["equip_links"]
	if not links.has(k):
		return
	var link: Dictionary = links[k]
	var tp: int = int(link.get("target_p", -1))
	var tz: int = int(link.get("target_z", -1))
	_clear_equip_flags(duel, int(link.get("card_id", 0)), tp, tz)
	links.erase(k)
	if tp < 0 or tz < 0 or tz >= 5:
		return
	var ref: int = ((st_z & 0xff) << 8) | p
	if is_joey(duel):
		var zo: int = JoeyMem.zone(tp, tz)
		var n: int = duel.m.u16(zo + JoeyMem.Z_LINKS_N)
		for i in n:
			if duel.m.u16(zo + JoeyMem.Z_LINK_REF + i * 2) == ref and (duel.m.u16(zo + JoeyMem.Z_LINK_KIND + i * 2) & 0xf) == 1:
				for j in range(i, n - 1):
					duel.m.set_u16(zo + JoeyMem.Z_LINK_REF + j * 2, duel.m.u16(zo + JoeyMem.Z_LINK_REF + (j + 1) * 2))
					duel.m.set_u16(zo + JoeyMem.Z_LINK_KIND + j * 2, duel.m.u16(zo + JoeyMem.Z_LINK_KIND + (j + 1) * 2))
				duel.m.set_u16(zo + JoeyMem.Z_LINKS_N, n - 1)
				break
	else:
		duel.f543ee0(((tz & 0xff) << 8) | (tp & 1), ref, 1)


static func activate_trap_as_monster(duel, p: int, st_z: int, atk := 0, def_val := 0, type_id := 15, attr := 0, lv := 4, def_pos := false) -> int:
	p &= 1
	var mz = free_monster_zone(duel, p)
	if mz < 0:
		return -1
	var st_idx = zone_idx(duel, p, st_z)
	if st_idx == 0:
		return -1
	var cid = raw_id(duel, st_idx)
	# An equipped Union that becomes a monster is no longer equipping: drop its link (state dict AND the engine's own
	# link on the host zone, which is where the ATK/DEF bonus is computed) before the card leaves the S/T zone.
	unequip_link(duel, p, st_z)
	var tmp: int = duel.m.local(4)
	duel.m.set_u32(tmp, duel.m.u32(zone_addr(duel, p, st_z)))
	if is_joey(duel):
		duel.f570790(p, st_z, 0)
		duel.f568610(p, mz, tmp, 0, 1)
	else:
		duel.f542c40(p, st_z)
		duel.f5422b0(p, mz, tmp, 0, 1)
		duel.m.set_u8(DuelMem.zone(p, mz) + 6, duel.m.u8(DuelMem.zone(p, mz) + 6) | 2)
	# La posicion de defensa viaja en el byte de banderas (bit 1) para que el rival la coloque igual.
	net_rep_send_move(duel, 6, p, st_z, 0, p, 0, false, cid, 2 if def_pos else 0, mz, atk, def_val, [type_id, attr, lv])
	if def_pos:
		change_position(duel, p, mz, 1, 1)
	set_stat_val(duel, p, mz, atk, def_val, false)
	state(duel)["trap_monsters"]["%d:%d" % [p, mz]] = {
		"card_id": cid, "type": type_id, "attr": attr, "lv": lv, "atk": atk, "def": def_val,
	}
	_present(duel, "move", {
		"p": p,
		"card": cid,
		"from": (p & 1) | ((st_z & 0xf) << 1),
		"to": (p & 1) | ((mz & 0xf) << 1) | 0x8000,
		"reason": 1,
	})
	# ARRIVAL (2026-12-16): native_base_visible removed; see the note on special_summon_from_pile above.
	_present(duel, "special", {"p": p, "zone": mz, "card": cid, "flags": 2})
	sync_visuals(duel)
	return mz


static func set_st_from_pile(duel, src_p: int, loc: int, i: int, target_p: int, face_up := false) -> int:
	src_p &= 1
	target_p &= 1
	var idx = pile_idx(duel, src_p, loc, i)
	if idx == 0:
		return -1
	if loc == LOC_GRAVE and is_necrovalley_active(duel):
		# Necrovalley (2846): the same clause special_summon_from_pile already refuses on (:3626) and the same one
		# move_pile_card refuses on (:2278). This is the third and last pile exit: _core_take_pile_entry is called in
		# exactly three places (move_pile_card:2290, special_summon_from_pile:3654 and here), so with the guard here
		# every port route out of the Graveyard refuses with Necrovalley up. Measured open before this line: Reactor
		# Slime (2626) Set a Trap out of the GY, Wedju Temple (2680) placed a Millennium monster from the GY, and the
		# legendary Knights (3500/3501) Set a Spell/Trap from the GY, all with Necrovalley face up.
		return -1
	var cid: int = raw_id(duel, idx)
	var is_field = (ctype(duel, idx) == 0x16 and csub(duel, idx) == 2)
	var tz = 10 if is_field else free_st_zone(duel, target_p)
	if tz < 0:
		return -1
	# This zone is being filled, so it is no longer one this resolution emptied.
	if tz >= 5 and tz <= 9:
		var st_fp2 = state(duel).get("st_freed_pending", {})
		st_fp2.erase(_st_pending_key(target_p, tz))
		state(duel)["st_freed_pending"] = st_fp2
	if is_field and zone_idx(duel, target_p, 10) != 0:
		destroy_zone(duel, target_p, 10)
	var tmp: int = duel.m.local(4)
	if is_joey(duel):
		var src: int = duel.f5700f0(src_p, loc, i)
		duel.f5675c0(tmp, src)
		duel.f570790(src_p, loc, i)
		duel.f5686e0(target_p, tz, tmp, 1 if face_up else 0)
	else:
		if not _core_take_pile_entry(duel, src_p, loc, i, tmp):
			return -1
		if is_field:
			duel.f5423a0(target_p, 0, tmp, 1 if face_up else 0)
		else:
			duel.f5423a0(target_p, tz - 5, tmp, 1 if face_up else 0)
	net_rep_send_move(duel, 7, src_p, loc, i, target_p, 0, false, cid, 2 if face_up else 0, tz)
	if loc == LOC_DECK:
		shuffle_deck(duel, src_p)
	_present(duel, "move", {
		"p": src_p,
		"card": cid,
		"from": (src_p & 1) | ((loc & 0xf) << 1) | ((i & 0xff) << 5),
		"to": (target_p & 1) | ((tz & 0xf) << 1) | (0x8000 if face_up else 0),
		"reason": 0,
	})
	# loc/c so the client can find the card where it actually is; "zone" alone made its card_effect arm search
	# the hand (loc defaults to 11) and draw the not-found panel at (525,300). Same expression as
	# duel_presentation.gd:937.
	var _aloc2: int = 0 if tz < 5 else (5 if tz < 10 else 10)
	_present(duel, "card_effect" if face_up else "set", {"p": target_p, "zone": tz, "card": cid, "flags": 2 if face_up else 0, "loc": _aloc2, "c": tz - _aloc2 if _aloc2 < 10 else 0})
	sync_visuals(duel)
	return tz


## Invocacion Especial de una carta que ya esta en una zona de Magia/Trampa (monstruos Millennium, Uniones que se
## desequipan): el movimiento se hace en memoria y se replica a la otra maquina (op 10), como special_summon_from_pile
## hace con op 1. Sin el paquete la carta se queda en la zona de Magia/Trampa del rival.
## `def_pos` is the POSITION the card arrives in: false = Attack, which is what this primitive always did, so every
## existing caller keeps its behaviour without naming the argument. The four callers that exist today - the Union
## unequip path and the three Crystal Beast / Millennium ones - all leave it at the default.
static func special_summon_from_st(duel, p: int, st_z: int, face_up := true, forced_z := -1, def_pos := false) -> int:
	p &= 1
	if st_z < 5 or st_z > 10:
		return -1
	var idx: int = zone_idx(duel, p, st_z)
	if idx == 0:
		return -1
	var cid: int = raw_id(duel, idx)
	var mz: int = forced_z if (forced_z >= 0 and forced_z < 5 and zone_idx(duel, p, forced_z) == 0) else free_monster_zone(duel, p)
	if mz < 0:
		return -1
	var tmp: int = duel.m.local(4)
	duel.m.set_u32(tmp, zone_entry(duel, p, st_z))
	if is_joey(duel):
		duel.f570790(p, st_z, 0)
		duel.f568610(p, mz, tmp, 1 if def_pos else 0, 1 if face_up else 0)
	else:
		duel.f542c40(p, st_z)
		duel.f5422b0(p, mz, tmp, 1 if def_pos else 0, 1 if face_up else 0)
		if face_up:
			duel.m.set_u8(DuelMem.zone(p, mz) + 6, duel.m.u8(DuelMem.zone(p, mz) + 6) | 2)
	# THE WIRE CARRIES THE POSITION IN BIT 1 OF BYTE 9, AND IT IS 2, NOT 1. Op 10's bit 0 has meant face_up on every
	# client in the field since it shipped - the branch decodes `(packet.decode_u8(9) & 1) != 0` - so the position
	# cannot take bit 0 without silently forcing every op-10 summon face-up on the peer. (Op 1 and op 4 put def_pos
	# on bit 0, but neither of them has a face_up bit already living there; the byte's layout is per-op, which is
	# exactly why this comment names the op.) An older build never sets bit 1 and reads only bit 0, so it ignores
	# the position and summons into Attack on its own board: the OP-10 path's only read of byte 9 is `& 1`, and
	# special_summon_from_st had no position parameter at all before this.
	net_rep_send_move(duel, 10, p, st_z, 0, p, 0, false, cid, (1 if face_up else 0) | (2 if def_pos else 0), mz)
	state(duel).get("equip_links", {}).erase("%d:%d" % [p, st_z])  # an unequipped Union no longer links to its host
	# Same presentation as the other Special Summon primitives: the card travels from the S/T zone to the monster zone and
	# the summon animation plays (without these events it appeared with no animation). Also runs on the receiving client (op 10).
	_present(duel, "move", {
		"p": p,
		"card": cid,
		"from": (p & 1) | ((st_z & 0xf) << 1),
		"to": (p & 1) | ((mz & 0xf) << 1) | (0x8000 if face_up else 0),
		"reason": 1,
	})
	# ARRIVAL (2026-12-16): native_base_visible removed; see the note on special_summon_from_pile above.
	_present(duel, "special", {"p": p, "zone": mz, "card": cid, "flags": 2 if face_up else 0})
	sync_visuals(duel)
	return mz


## A MONSTER moved from its Monster Zone into a Spell/Trap zone as a CONTINUOUS SPELL, face-up (Crystal Beasts: "you
## can place it face-up in your Spell & Trap Zone as a Continuous Spell"). The move itself is the shape the Union path
## uses (equip_from_monster_zone below); what it does NOT do is link an equip, because a Continuous Spell is not
## equipped to anything.
## TWO THINGS A READER OF THIS FUNCTION NEEDS TO KNOW:
## 1. This is the single writer of the mark only because every Crystal Beast route calls it. The eight places that
##    place a card into an S/T zone by hand (monsters_1:1458, monsters_2:398/1609/1950/2178, traps:1189, port_a:351 and
##    the equip primitive itself) stay as they are: they place Unions, which are not Continuous Spells. A ninth
##    open-coded site added later would bypass the mark silently - call this instead.
## 2. The mark lives in "crystal_spells", which is in BOTH per-zone sweeps (move_zone_state and
##    sweep_empty_zone_state) and in the one clear every emptied zone funnels through. Drop it from any of those and
##    the state either stops travelling with a control change or the next card in the zone inherits it.
static func place_as_continuous_spell(duel, p: int, from_z: int, to_z := -1) -> int:
	p &= 1
	if from_z < 0 or from_z >= 5:
		return -1
	var idx: int = zone_idx(duel, p, from_z)
	if idx == 0:
		return -1
	var cid: int = raw_id(duel, idx)
	var st_z: int = to_z if (to_z >= 5 and to_z <= 9 and zone_idx(duel, p, to_z) == 0) else free_st_zone(duel, p)
	if st_z < 5 or st_z > 9:
		return -1
	var tmp: int = duel.m.local(4)
	duel.m.set_u32(tmp, zone_entry(duel, p, from_z))
	if is_joey(duel):
		duel.f570790(p, from_z, 0)
		duel.f5686e0(p, st_z, tmp, 1)
	else:
		duel.f542c40(p, from_z)
		duel.f5423a0(p, st_z - 5, tmp, 1)
	net_rep_send_zone_move(duel, p, from_z, p, st_z, cid, true, false)
	mark_continuous_spell(duel, p, st_z, from_z)
	_present(duel, "move", {
		"p": p,
		"card": cid,
		"from": (p & 1) | ((from_z & 0xf) << 1),
		"to": (p & 1) | ((st_z & 0xf) << 1) | 0x8000,
		"reason": 0,
	})
	var _aloc3: int = 0 if st_z < 5 else (5 if st_z < 10 else 10)
	_present(duel, "card_effect", {"p": p, "zone": st_z, "card": cid, "flags": 2, "loc": _aloc3, "c": st_z - _aloc3 if _aloc3 < 10 else 0})
	sync_visuals(duel)
	return st_z


## Equipar una carta que esta en una zona de monstruo (Uniones 2690/2692, Tyrant Burst Dragon 2676): la carta pasa a la
## zona de Magia/Trampa y se vincula al objetivo. El motor solo replica el vinculo (0x84), no el movimiento, asi que el
## traslado y el estado personalizado viajan en op 12.
static func equip_from_monster_zone(duel, p: int, from_z: int, eq_z: int, tgt_z: int) -> int:
	p &= 1
	if from_z < 0 or from_z >= 5 or eq_z < 5 or eq_z > 9 or tgt_z < 0 or tgt_z >= 5:
		return -1
	var idx: int = zone_idx(duel, p, from_z)
	if idx == 0:
		return -1
	var cid: int = raw_id(duel, idx)
	var tmp: int = duel.m.local(4)
	duel.m.set_u32(tmp, zone_entry(duel, p, from_z))
	if is_joey(duel):
		duel.f570790(p, from_z, 0)
		duel.f5686e0(p, eq_z, tmp, 1)
	else:
		duel.f542c40(p, from_z)
		duel.f5423a0(p, eq_z - 5, tmp, 1)
	net_rep_send_move(duel, 12, p, from_z, tgt_z, p, 0, false, cid, 0, eq_z)
	if is_joey(duel) or int(state(duel).get("net_apply", 0)) == 0:
		link_equip(duel, p, eq_z, p, tgt_z)
	else:
		# Core: el comando 0x84 del motor ya llega a esta maquina; aqui solo el estado personalizado (como op 9).
		state(duel)["equip_links"]["%d:%d" % [p, eq_z]] = {"target_p": p, "target_z": tgt_z, "card_id": cid, "equip_spell": is_spell(duel, zone_idx(duel, p, eq_z))}
	apply_equip_flags(duel, cid, p, tgt_z)
	sync_visuals(duel)
	return eq_z


## Banderas enteras de zona que solo calcula la maquina que resuelve (lv_bonus de Silent Magician/Swordsman Zero,
## unaffected_until_turn): se replican con op 11 para que el rival vea el mismo ATK y las mismas protecciones.
static func zone_flag_int(duel, p: int, z: int, key: String, value: int, add := false) -> void:
	var zf: Dictionary = zflags(duel, p, z)
	if add:
		zf[key] = int(zf.get(key, 0)) + value
	else:
		zf[key] = value
	if int(state(duel).get("owner_resolve", 0)) <= 0:
		return
	var code: int = ZONE_FLAG_KEYS.find(key)
	if code < 0:
		return
	net_rep_send_move(duel, 11, p, 0, 0, p, 0, false, 0, code | (0x80 if add else 0), z, value, 0)


## "Unaffected by your opponent's Spell effects" (2641 Silent Swordsman LV5 y el muro de Wiseman): mientras
## resuelve una Magia del rival, el monstruo no se ve afectado. destroy_zone ya miraba spell_immune para no
## destruirlo; esto cubre lo demas que una Magia puede hacerle (posicion y ATK/DEF).
## True when a continuous/equipped Spell must not modify this monster: it carries spell_immune ("unaffected by
## Spell effects" - Horus LV6 2592, Kay'est 2993) or spell_immune_opp when the card belongs to the other player.
## The FLAG, not spell_immune_at: that one gates on state.effect_source == "spell", and the stat recompute
## (extra_card_effects.apply_post_modifiers_core / _joey) runs with no resolving effect at all, so it can never
## fire there. Measured before this existed: 2592 with Baou (3052) equipped read 2800 instead of 2300.
static func equip_spell_blocked(duel, p: int, z: int, card_idx: int, card_owner: int) -> bool:
	if card_idx == 0 or not is_spell(duel, card_idx):
		return false
	return spell_stat_blocked(duel, p, z, card_owner)


## La misma prueba cuando solo se conoce el id de la carta equipada y no su indice (bonos de calculo de dano en
## custom_card_effects.on_damage_calc, el bonus de custom_legendary.atk_bonus): busca el vinculo, y usa el dueno REAL
## de la Magia de Equipo, que puede ser el rival si equipo sobre un monstruo que no es suyo.
static func equip_spell_blocked_id(duel, p: int, z: int, cid: int) -> bool:
	for ek in state(duel).get("equip_links", {}).keys():
		var link: Dictionary = state(duel)["equip_links"][ek]
		if int(link.get("card_id", 0)) != cid \
				or int(link.get("target_p", -1)) != (p & 1) or int(link.get("target_z", -1)) != z:
			continue
		if not bool(link.get("equip_spell", true)):
			return false
		var parts: PackedStringArray = str(ek).split(":")
		var eq_p: int = int(parts[0]) if parts.size() > 0 else (p & 1)
		return spell_stat_blocked(duel, p, z, eq_p)
	return false


## Inmunidad por BANDERA para una Magia que no se esta resolviendo: continuas, de campo, de equipo y sus bonos de
## calculo de dano. spell_immune bloquea cualquier Magia (tambien la de su propio controlador); spell_immune_opp
## solo la del rival. No usa spell_immune_at porque esa exige state.effect_source == "spell", que en esos
## recorridos no existe.
static func spell_stat_blocked(duel, p: int, z: int, spell_owner: int) -> bool:
	if z < 0 or z >= 5:
		return false
	var zf: Dictionary = zflags(duel, p & 1, z)
	if bool(zf.get("spell_immune", false)):
		return true
	return bool(zf.get("spell_immune_opp", false)) and (spell_owner & 1) != (p & 1)


static func spell_unaffected(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5:
		return false
	if sanct_card_immune(duel, p, z):
		return true
	var st: Dictionary = state(duel)
	if str(st.get("effect_source", "")) != "spell":
		return false
	var src: int = int(st.get("effect_source_p", -1))
	if src < 0:
		return false
	# La inmunidad a Magias del rival se marca con una de dos claves y cual de las dos depende del bucle que
	# la escribio (el muro de Wiseman o la del propio monstruo). Significan lo mismo, asi que valen las dos.
	# No se acepta effect_immune: esa es otra cosa (todos los efectos, no solo las Magias del rival).
	var zf_imm: Dictionary = zflags(duel, p, z)
	# "No es afectada por los efectos de Cartas Magicas" no distingue dueno: la Magia de su propio controlador
	# tambien es una Magia. Antes `src == p` devolvia false y dejaba pasar la Magia propia (2868 Pyramid Energy
	# sobre 2592), que es exactamente lo que el texto de la carta prohibe. La bandera _opp si depende del dueno.
	if bool(zf_imm.get("spell_immune", false)):
		return true
	return bool(zf_imm.get("spell_immune_opp", false)) and src == 1 - p


## True when a lock stops this monster from changing battle position (Gravity Axe 3016, Nightmare Wheel 2852 via cannot_pos,
## cannot_pos_turn, lock_pos_until_turn). Used by change_position and by the native can-change-position check (f544100),
## so a human's menu pick and the AI see the same answer as the effect path.
static func position_locked(duel, p: int, z: int) -> bool:
	p &= 1
	if z >= 5:
		return false
	var zf_pos: Dictionary = zflags(duel, p, z)
	# Gravity Axe - Grarl (3016): monsters controlled by the equip card's opponent cannot change their battle position.
	if has_faceup_id(duel, 1 - p, 3016):
		return true
	if int(zf_pos.get("lock_pos_until_turn", -1)) > turn_number(duel):
		return true
	if bool(zf_pos.get("cannot_pos", false)):
		return true
	return int(zf_pos.get("cannot_pos_turn", -1)) == turn_number(duel)


## flip_effects = false turns a card face up WITHOUT activating its Flip Effect. The print needs it: a card that flips
## monsters face up "but their Flip Effects are not activated" is not the same card as one that flip-summons them. The
## face-up bit, the reveal and the position are all unchanged; only the flip-effect event is not presented. Default true,
## so every existing caller keeps the behaviour it had.
static func change_position(duel, p: int, z: int, def_pos: int, face_up := -1, flip_effects := true) -> void:
	p &= 1
	if spell_unaffected(duel, p, z):
		return
	if position_locked(duel, p, z):
		return
	var addr = zone_addr(duel, p, z)
	if (duel.m.u32(addr) & 0xfff) == 0 or z >= 5:
		return
	var cur: int = duel.m.u16(addr + 6)
	var next = cur
	if def_pos >= 0:
		if def_pos != 0:
			next |= 1
		else:
			next &= ~1
	if face_up >= 0:
		if face_up != 0:
			next |= 2
		else:
			next &= ~2
	var was_up: bool = (cur & 2) != 0
	var was_def: bool = (cur & 1) != 0
	var now_up: bool = (next & 2) != 0
	var now_def: bool = (next & 1) != 0
	if is_joey(duel):
		duel.m.set_u16(addr + 6, next)
	else:
		# Core: el comando nativo 0x7f (f54e660) ALTERNA la posicion (bit 0) y, si su argumento no es 0 y la carta esta
		# boca abajo, la gira boca arriba. Escribir aqui tambien el bit 0 hacia que el comando lo deshiciera (Book of
		# Moon dejaba el monstruo otra vez boca arriba en ataque). Aqui solo se escribe el bit boca arriba/abajo y el
		# cambio de posicion lo hace el comando nativo, que ademas no gira boca arriba una carta que debe quedar boca abajo.
		duel.m.set_u16(addr + 6, (cur & ~2) | (next & 2))
		if was_def != now_def:
			# The native command only toggles once the queue runs; a repeated enforce tick would toggle it back
			var pp: Dictionary = duel.get_meta("pos_pending", {})
			var pk: String = "%d:%d" % [p, z]
			var pnow: int = Time.get_ticks_msec()
			if pp.has(pk) and int(pp[pk].get("def", -1)) == (1 if now_def else 0) and pnow - int(pp[pk].get("t", 0)) < 500:
				return
			pp[pk] = {"def": 1 if now_def else 0, "t": pnow}
			duel.set_meta("pos_pending", pp)
			duel.f54e660(p, z, 1 if now_up else 0, 1 if flip_effects else 0)
	if was_up != now_up and flip_effects:
		_present(duel, "flip", {"p": p, "zone": z, "b": 1 if now_up else 0, "flags": cur & 3, "native_target_flags": next & 3})
	elif was_def != now_def and is_joey(duel):
		_present(duel, "change_position", {"p": p, "zone": z, "b": 1 if now_up else 0, "flags": cur & 3, "native_target_flags": next & 3})
	# Book of Moon y los cambios de posicion de un efecto: el comando nativo no lleva el bit boca abajo (Core) y
	# Joey no replica nada, asi que la posicion final se envia tal cual (op 11).
	if was_up != now_up or was_def != now_def:
		_net_send_pos(duel, p, z, next & 3)
	# A FLIP raised by a CARD EFFECT must raise the same event the battle route and the flip summon raise. Before this
	# dispatch existed this function only wrote the face-up bit and presented the "flip" visual, and the engine's own
	# flip machinery (f54d420) registers a flip effect ONLY while the card is still face-down - so the bit written
	# above made both of its branches false and neither ran: the native chain link for a base-pack row and the custom
	# hook for a 2500+ card. Book of Taiyou (2830) turned a face-down 500 Man-Eater Bug face-up Attack Position and its
	# FLIP effect never resolved (measured 2026-12-14, tests/duel_harness/taiyou_flip.json RED before this block, GREEN after it).
	# The conditions are f54d420's own: the f541d10 row test, the Skill Drain pair and the handles() gate, so a flip
	# the engine negates is not resurrected here. flip_effects stays the switch for a card that flips monsters face up
	# "but their Flip Effects are not activated".
	if was_up == false and now_up and flip_effects and z >= 0 and z < 5:
		var flip_idx: int = zone_idx(duel, p, z)
		var flip_id: int = zone_id(duel, p, z)
		if flip_idx != 0 and flip_id > 0:
			if not is_joey(duel) and duel.f541d10(flip_id, 0) != 0 \
					and duel.f542f30(0, 0x5fa) == 0 and duel.f542f30(1, 0x5fa) == 0:
				duel.f53baa0(((((z & 0x1f) | (p << 15) | 0x1440) << 16) | flip_idx) & 0xffffffff, 0)
			if CustomCardEffects.handles(flip_id):
				CustomCardEffects.on_summon_or_flip(duel, p, z, flip_id, "flipped")
	sync_visuals(duel)


static func change_control(duel, from_p: int, from_z: int, to_p: int, temporary_until_ep := true, forced_z := -1) -> int:
	from_p &= 1
	to_p &= 1
	if from_p == to_p or from_z < 0 or from_z >= 5:
		return -1
	if wildheart_trap_immune(duel, from_p, from_z) or spell_immune_at(duel, from_p, from_z) or trap_immune_at(duel, from_p, from_z):
		return -1
	if zone_idx(duel, from_p, from_z) == 0:
		return -1
	# Al aplicar el cambio del rival se usa la misma zona que eligio quien lo resolvio; si no esta libre, la primera libre.
	var to_z: int = forced_z if (forced_z >= 0 and forced_z < 5 and zone_idx(duel, to_p, forced_z) == 0) else reserve_free_monster_zone(duel, to_p)
	if to_z < 0:
		return -1
	if control_switch_blocked(duel, from_p, from_z):
		return -1
	var cid: int = zone_id(duel, from_p, from_z)
	var was_face = is_face_up(duel, from_p, from_z)
	var was_def = not is_atk_pos(duel, from_p, from_z)
	var tmp: int = duel.m.local(4)
	duel.m.set_u32(tmp, zone_entry(duel, from_p, from_z))
	# Bonos permanentes del monstruo: la otra maquina puede no tenerlos (se aplicaron solo aqui), asi que viajan en el paquete.
	var bk: String = "%d:%d" % [from_p, from_z]
	var boost_a: int = int(state(duel)["perm_atk"].get(bk, 0))
	var boost_d: int = int(state(duel)["perm_def"].get(bk, 0))
	if is_joey(duel):
		duel.f570790(from_p, from_z, 0)
		duel.f568610(to_p, to_z, tmp, 1 if was_def else 0, 1 if was_face else 0)
		_present(duel, "move", {
			"p": from_p,
			"card": cid,
			"from": (from_p & 1) | ((from_z & 0xf) << 1),
			"to": (to_p & 1) | ((to_z & 0xf) << 1) | ((1 if was_def else 0) << 14) | ((1 if was_face else 0) << 15),
			"reason": 0,
		})
		move_zone_state(duel, from_p, from_z, to_p, to_z)
		sync_visuals(duel)
	else:
		# Core: el estado se mueve al ejecutarse el comando 0x83 del motor (f548730), en las dos maquinas.
		var origin = ((from_z & 0xff) << 8) | from_p
		var target = ((to_z & 0xff) << 8) | to_p
		var moving_idx: int = zone_idx(duel, from_p, from_z)
		# Applying the other machine's op 2: its own 0x83 arrives through the engine command stream, so issuing another one
		# here would be forwarded back and move the card a second time (the monster vanishes or jumps between the fields).
		if int(state(duel).get("net_apply", 0)) == 0:
			duel.f54d570(to_p, origin, target)
		mark_controller(duel, from_p, from_z, to_p, to_z, moving_idx)
		# PRESENTATION, not state. The engine's own 0x83 preserves the face bit (measured 2026-12-15: a face-up
		# monster taken p0z0 -> p1 reads p1.up.0 true), but nothing asked the board to redraw, so the monster kept
		# the drawing of the side it left. The joey branch above already calls sync_visuals; this one never did.
		# Row todo-01M8XJFQ53CG8F4G6BTQ1BQN3V. Witness: zz_cc_sync_probe.json A (face-up) and B (the SET control).
		# A table_sync is a redraw request: it moves no card and changes no rule.
		sync_visuals(duel)
	# El rival aplica el cambio de control tal cual (op 2); la devolucion al final de turno la envia tambien quien la ejecuta.
	net_rep_send_move(duel, 2, from_p, from_z, 0, to_p, 0, false, cid, 0, to_z, boost_a, boost_d)
	if temporary_until_ep:
		schedule_delayed(duel, turn_number(duel), PHASE_EP, to_p, 0, "return_control", {"from_p": to_p, "from_z": to_z, "orig_p": from_p})
	return to_z


## Core: el motor recalcula el controlador de cada monstruo cada fotograma (f54c6e0) y devuelve al
## dueno original cualquier monstruo cuyo control no venga de una carta nativa de control. Aqui se
## anota el nuevo controlador del monstruo (por indice de carta) para que f54c6e0 lo respete.
static func mark_controller(duel, from_p: int, from_z: int, to_p: int, to_z: int, known_idx := 0) -> void:
	var rec: Dictionary = state(duel).get_or_add("ctrl_rec", {})
	rec.erase("%d:%d" % [from_p & 1, from_z])
	var idx: int = known_idx if known_idx != 0 else zone_idx(duel, to_p, to_z)
	if idx != 0:
		rec["%d:%d" % [to_p & 1, to_z]] = {"idx": idx, "p": to_p & 1}


## Controlador anotado para el monstruo que ahora esta en p/z, o -1 si no hay nota valida.
static func recorded_controller(duel, p: int, z: int) -> int:
	var rec: Dictionary = state(duel).get("ctrl_rec", {})
	var key: String = "%d:%d" % [p & 1, z]
	if not rec.has(key):
		return -1
	var r: Dictionary = rec[key]
	if int(r["idx"]) != zone_idx(duel, p, z) or int(r["p"]) != (p & 1):
		rec.erase(key)
		return -1
	return int(r["p"])


static func swap_zone_state(duel, ap: int, az: int, bp: int, bz: int) -> void:
	var tmp_key: int = 99
	move_zone_state(duel, ap, az, 0, tmp_key)
	move_zone_state(duel, bp, bz, ap, az)
	move_zone_state(duel, 0, tmp_key, bp, bz)


static func swap_control(duel, z0: int, z1: int) -> bool:
	if zone_idx(duel, 0, z0) == 0 or zone_idx(duel, 1, z1) == 0:
		return false
	if bool(zflags(duel, 0, z0).get("cannot_switch_control", false)) or bool(zflags(duel, 1, z1).get("cannot_switch_control", false)):
		return false
	if is_joey(duel):
		var e0 = zone_entry(duel, 0, z0)
		var e1 = zone_entry(duel, 1, z1)
		var f0 = is_face_up(duel, 0, z0)
		var d0 = not is_atk_pos(duel, 0, z0)
		var f1 = is_face_up(duel, 1, z1)
		var d1 = not is_atk_pos(duel, 1, z1)
		var t0: int = duel.m.local(4)
		var t1: int = duel.m.local(4)
		duel.m.set_u32(t0, e0)
		duel.m.set_u32(t1, e1)
		duel.f570790(0, z0, 0)
		duel.f570790(1, z1, 0)
		duel.f568610(1, z1, t0, 1 if d0 else 0, 1 if f0 else 0)
		duel.f568610(0, z0, t1, 1 if d1 else 0, 1 if f1 else 0)
		_present(duel, "zone_swap", {"p": 0, "a": (z0 << 8) | 0, "b": (z1 << 8) | 1})
		swap_zone_state(duel, 0, z0, 1, z1)
		sync_visuals(duel)
	else:
		var idx0: int = zone_idx(duel, 0, z0)
		var idx1: int = zone_idx(duel, 1, z1)
		duel.f54d6c0(0, (z0 << 8) | 0, (z1 << 8) | 1)
		var swap_rec: Dictionary = state(duel).get_or_add("ctrl_rec", {})
		swap_rec["1:%d" % z1] = {"idx": idx0, "p": 1}
		swap_rec["0:%d" % z0] = {"idx": idx1, "p": 0}
	net_rep_send_move(duel, 3, 0, z0, z1, 1, 0, false, 0, 0, 0)
	return true


## Per-zone flags that an equip spell gives to the equipped monster (same on both machines).
static func apply_equip_flags(duel, cid: int, tgt_p: int, tgt_z: int) -> void:
	var zf: Dictionary = zflags(duel, tgt_p, tgt_z)
	match cid:
		2950: zf["pierce"] = true
		3008: zf["max_attacks"] = 2
		3082: zf["direct_atk"] = true
		2852: # Nightmare Wheel: the target's controller is on the other machine and checks can_attack / change_position there
			zf["cannot_attack"] = true
			zf["cannot_pos"] = true
		3913: # Nibelung's Ring: the equipped monster cannot attack, be Tributed, change its battle position or activate
			# its effects. The flags are read by the attack legality port (duel_port_e.gd:794 -> CustomCardEffects.can_attack)
			# and by the position gate, so the restriction ends by itself when the Ring leaves the field.
			zf["cannot_attack"] = true
			zf["cannot_pos"] = true
			zf["cannot_tribute"] = true
		2756:
			zf["indest_battle"] = true
			zf["indest_targeted"] = true
		2676:
			zf["max_attacks"] = 3
		3508: # Rocket Hermos Cannon: second attack each Battle Phase, piercing
			zf["max_attacks"] = 2
			zf["pierce"] = true
		3513: # Tyrant Wing: up to 2 attacks on monsters each Battle Phase
			zf["max_attacks"] = 2


## Morale Boost (3076) works for any player's equip Spell: one effect per face-up copy on either side of the field.
static func morale_boost_count(duel) -> int:
	var n := 0
	for pl in 2:
		for z in range(5, 11):
			if zone_idx(duel, pl, z) != 0 and is_face_up(duel, pl, z) and zone_id(duel, pl, z) == 3076:
				n += 1
	return n


## native_cmd: the engine already issued its own equip command (f54e730), so only the custom state and the peer message are done here.
static func link_equip(duel, eq_p: int, eq_z: int, tgt_p: int, tgt_z: int, native_cmd := false) -> void:
	eq_p &= 1
	tgt_p &= 1
	var cid = zone_id(duel, eq_p, eq_z)
	var is_equip_spell := is_spell(duel, zone_idx(duel, eq_p, eq_z))
	state(duel)["equip_links"]["%d:%d" % [eq_p, eq_z]] = {"target_p": tgt_p, "target_z": tgt_z, "card_id": cid, "equip_spell": is_equip_spell}
	# Morale Boost (3076): quien equipa una Magia de Equipo gana 1000 LP.
	if is_equip_spell and int(state(duel).get("net_apply", 0)) == 0:
		for _mb in morale_boost_count(duel):
			heal(duel, eq_p, 1000)
	# Equip on the OPPONENT's monster: the spell resolves only on its owner's machine, so the other machine gets the link and the
	# per-zone flags through op 9 (0xf0c2).
	# Always replicate the link (own-side equips too): the peer reads equip_links for Union bonuses, Level and targeting.
	net_rep_send_move(duel, 9, eq_p, eq_z, 0, tgt_p, 0, false, cid, 0, tgt_z)
	if not is_joey(duel):
		if not native_cmd:
			var origin = ((eq_z & 0xff) << 8) | eq_p
			var target = ((tgt_z & 0xff) << 8) | tgt_p
			duel.f54e730(eq_p, origin, target)
	else:
		var zo = JoeyMem.zone(tgt_p, tgt_z)
		var n: int = duel.m.u16(zo + JoeyMem.Z_LINKS_N)
		if n < 32:
			duel.m.set_u16(zo + JoeyMem.Z_LINK_REF + n * 2, ((eq_z & 0xff) << 8) | eq_p)
			duel.m.set_u8(zo + JoeyMem.Z_LINK_KIND + n * 2, 1)
			duel.m.set_u16(zo + JoeyMem.Z_LINKS_N, n + 1)
		_present(duel, "cmd84", {"p": eq_p, "a": ((eq_z & 0xff) << 8) | eq_p, "b": ((tgt_z & 0xff) << 8) | tgt_p, "card": cid})
		sync_visuals(duel)


## An EQUIP TRAP (2787 Blast with Chain, 3513 Tyrant Wing) is activated from the Spell & Trap zone and must STAY
## face up there as the equip it becomes. The engine resolves a Normal Trap by sending it to the Graveyard on the
## ACTIVATION frame, so by the time the effect resolves the zone is empty and the equip link has no source: measured
## 2026-12-12, at the end of the engine's own activation zone 5 reads id=0 and Gradius stays at 1200. This brings the
## card back out of the Graveyard into a free S/T zone and ANSWERS that zone, so the caller links the equip to a zone
## that actually holds the card. The harness's direct-activate path leaves the card in place already, in which case
## this returns the zone it was given and nothing moves.
static func restore_equip_trap(duel, p: int, z: int, cid: int) -> int:
	p &= 1
	if z >= 5 and z <= 9 and zone_idx(duel, p, z) != 0:
		return z
	var gi: int = find_pile_index_by_id(duel, p, LOC_GRAVE, cid)
	if gi < 0:
		return z
	var nz: int = set_st_from_pile(duel, p, LOC_GRAVE, gi, p, true)
	return nz if nz >= 0 else z


static func get_equip_target(duel, eq_p: int, eq_z: int) -> Dictionary:
	var k = "%d:%d" % [eq_p & 1, eq_z]
	var st = state(duel)
	if st["equip_links"].has(k):
		return st["equip_links"][k]
	if not is_joey(duel):
		var t: int = duel.f546020(eq_p & 1, eq_z)
		if (t & 0xffff) != 0xffff:
			return {"target_p": t & 0xff, "target_z": (t >> 8) & 0xff}
	return {}


# --- Heuristic Target & Pile Selectors ------------------------------------------------------------

## Metalsilver Armor (2924): zona del monstruo equipado con la carta que controla `p`, o -1.
static func metalsilver_target_zone(duel, p: int) -> int:
	var links: Dictionary = state(duel).get("equip_links", {})
	for ek in links.keys():
		var link: Dictionary = links[ek]
		if int(link.get("card_id", 0)) == 2924 and int(link.get("target_p", -1)) == (p & 1):
			return int(link.get("target_z", -1))
	return -1


## true cuando la decision de `p` la contesta una persona en esta partida: el jugador local, el segundo humano
## en hot seat, o el rival por red. No pregunta si la ventana puede abrirse ahora (eso es
## _local_human_awaiting_pick), porque aqui la pregunta es a quien pertenece la eleccion, no si hay pantalla.
## Con un duel que no es un DuelBase no se puede saber y se responde true: sin dato no se restringe nada.
static func seat_is_human(duel, p: int) -> bool:
	if not (duel is DuelBase):
		return true
	return bool(duel.human_answers(p))


## True when `pl`'s zone `z` cannot be chosen as a target by a chooser on side `owner_p`: the
## untargetable / untargetable_until_turn zone flags that Obelisk (2500) and Sphere Mode (2503) set
## for their controller's opponent (custom_effects_monsters_1.gd:2863). ONE reader, so the chooser and
## the "are there any candidates at all" check in pick_zones_then cannot disagree - they did, and a
## multi-pick card whose only match was untargetable reported a question open with no question shown.
static func zone_untargetable_for(duel, owner_p: int, pl: int, z: int, tn := -1) -> bool:
	if pl == (owner_p & 1):
		return false
	var zf_t := zflags(duel, pl, z)
	var now: int = turn_number(duel) if tn < 0 else tn
	if int(zf_t.get("untargetable_until_turn", -1)) >= now:
		return true
	return bool(zf_t.get("untargetable", false))


## A ZONE WHOSE OCCUPANT LEFT THIS RESOLUTION STILL ANSWERS OCCUPIED (2026-12-25). Measured: after spin_zone
## calls the engine's f54e510 the zone still returns the card index it held, so a target pick in the SAME
## resolution offers a card that has already left the field - Nebula Neos 3268 offered its own contact-fusion
## materials, which its cost had just shuffled into the Deck, and the negate landed on an empty zone. The fix
## is a rule the PICKER applies, not a second write racing the engine's own removal at drain:
## choose_zone skips a zone whose current index is the index recorded here for the same resolution.
## KEYED BY THE CARD INDEX, NOT BY resolution_seq, and that is measured: the first version compared
## resolution_seq and it expired exactly when it was needed, because resolution_seq bumps BETWEEN the cost
## and the pick that follows it inside the same summon (3268: _cf_finish spins, then special_summon dispatches
## the on_summon hook that picks). Any future "same resolution" test in this file has the same trap.
## WHAT CLEARS IT: nothing has to. The record is keyed by the card index that left, so a new card summoned
## into that zone has a different index and is never skipped, and a later resolution has a different
## resolution_seq, which makes the entry stop applying and erases it on the next read. One entry per zone.
static func mark_zone_left(duel, p: int, z: int, idx: int) -> void:
	var st: Dictionary = state(duel)
	var d: Dictionary = st.get("left_zone_idx", {})
	d["%d:%d" % [p & 1, z]] = {"idx": int(idx), "seq": int(st.get("resolution_seq", 0)), "turn": turn_number(duel)}
	st["left_zone_idx"] = d


## True only while the zone still answers with the index that left, in the resolution it left in.
static func zone_occupant_left(duel, p: int, z: int) -> bool:
	var st: Dictionary = state(duel)
	var d: Dictionary = st.get("left_zone_idx", {})
	var k := "%d:%d" % [p & 1, z]
	if not d.has(k):
		return false
	var e: Dictionary = d[k]
	# The index is the discriminator, not the resolution counter: measured 2026-12-25, resolution_seq bumps
	# between the cost and the pick that follows it in the same summon, so a seq test would expire the record
	# exactly when it is needed. A zone that still answers with the index that left has no card in it; a new
	# card in that zone carries a different index and is never skipped. The turn bound keeps the record from
	# outliving the duel state it describes.
	if int(e.get("turn", -1)) != turn_number(duel):
		d.erase(k)
		st["left_zone_idx"] = d
		return false
	return zone_idx(duel, p, z) == int(e.get("idx", 0))


static func choose_zone(duel, owner_p: int, filter: Callable, prefer_highest := true, target_opp := true) -> Dictionary:
	var sides: Array = [1 - (owner_p & 1), owner_p & 1] if target_opp else [owner_p & 1, 1 - (owner_p & 1)]
	# Efecto que dice "en el campo" y lo resuelve la CPU: no puede caer sobre su propio lado. Si la fila del
	# rival no tiene objetivo legal, el efecto se resuelve sin nada en vez de destruir una carta propia. El humano
	# conserva los dos lados (elegir su propia carta es su decision), asi que el lado del dueno solo se cae cuando
	# NO lo contesta una persona. Excluido a proposito: target_opp false, o un filtro que nombre el lado del dueno
	# (pl == owner), porque ahi el lado lo nombra el texto o el filtro y no esta preferencia.
	if target_opp and not seat_is_human(duel, owner_p):
		sides = [1 - (owner_p & 1)]
	var best_score = -999999
	var best = {}
	var tn := turn_number(duel)
	for pl in sides:
		for z in 11:
			var idx = zone_idx(duel, pl, z)
			if idx == 0:
				continue
			# A card that left this resolution is not a target, whatever the engine's index still says.
			if zone_occupant_left(duel, pl, z):
				continue
			# Mayakashi Metamorphosis (2605): el monstruo elegido no puede ser objetivo ese turno.
			# Obelisk (2500) y Sphere Mode (2503): el rival no puede elegirlos como objetivo de efectos.
			if zone_untargetable_for(duel, owner_p, pl, z, tn):
				continue
			# Metalsilver Armor (2924): contra su controlador solo se puede elegir el monstruo equipado.
			if pl != (owner_p & 1) and z < 5:
				var armor_z := metalsilver_target_zone(duel, pl)
				if armor_z >= 0 and z != armor_z:
					continue
			# Egyptian God Slime (2554): el rival solo puede elegir ese monstruo.
			if pl != (owner_p & 1) and z < 5:
				var slime_z := _god_slime_zone(duel, pl)
				if slime_z >= 0 and z != slime_z:
					continue
			if filter.call(duel, pl, z, idx):
				var score = 0
				if z < 5:
					score = eff_atk(duel, pl, z) + monster_level(duel, idx) * 10
				else:
					score = 2000 if is_face_up(duel, pl, z) else 1500
				if pl == (owner_p & 1) and target_opp:
					score -= 10000
				elif pl != (owner_p & 1) and not target_opp:
					score -= 10000
				if not prefer_highest:
					score = -score
				if score > best_score:
					best_score = score
					best = {"p": pl, "z": z, "idx": idx}
	# Elegir zona es la primitiva de "seleccionar objetivo": marca el efecto como dirigido.
	if not best.is_empty() and str(state(duel).get("effect_source", "")) != "":
		state(duel)["effect_targeted"] = true
	# Mirror Force Dragon (2616): un llamador directo toma `best` como objetivo ya elegido.
	# Dentro de choose_zone_then el disparo va en la eleccion final, no en cada sondeo.
	if not best.is_empty() and not bool(state(duel).get("_czt_scan", false)):
		mirror_force_dragon_on_target(duel, int(best["p"]), int(best["z"]))
	return best


## Mirror Force Dragon (2616): "cuando un monstruo que controlas es elegido como objetivo de
## un ataque o del efecto de una carta del rival: puedes destruir todas las cartas que controle
## tu adversario". Esta es la mitad del efecto que falta: el objetivo de un efecto del rival.
## Se llama desde la primitiva de eleccion de objetivo (choose_zone / choose_zone_then), asi
## que cubre todos los efectos personalizados que eligen una zona, en Core y en Joey.
## Solo durante la resolucion real de un efecto del rival (effect_source_p; las comprobaciones
## de can_activate no disparan), una vez por resolucion, y apagado bajo Skill Drain.
static func mirror_force_dragon_on_target(duel, target_p: int, target_z: int) -> void:
	var st: Dictionary = state(duel)
	_mfd_fire(duel, target_p, target_z, int(st.get("effect_source_p", -1)), int(st.get("resolution_seq", 0)))
	_reaper_on_target(duel, target_p, target_z)
	_archfiend_on_target(duel, target_p, target_z)
	_fiend_skull_on_target(duel, target_p, target_z)
	_rod_of_silence_on_target(duel, target_p, target_z)
	_shining_dragon_on_target(duel, target_p, target_z)


## Archfiend (2990, 2992, 3022, 3023, 3048, 3057, 3058): "When resolving an opponent's card effect that targets
## this card, roll a six-sided die and negate that effect if you roll N, and if you do, destroy that card."
## Darkbishop (3022) watches any "Archfiend" monster its controller has; the other six only themselves.
const ARCHFIEND_NEGATE_ROLLS := {2990: [2, 5], 2992: [3], 3022: [1, 3, 6], 3023: [2, 5], 3048: [1, 3, 6], 3057: [3], 3058: [3]}


static func _archfiend_on_target(duel, target_p: int, target_z: int) -> void:
	target_p &= 1
	if target_z < 0 or target_z >= 5 or is_skill_drain_active(duel):
		return
	var st: Dictionary = state(duel)
	var src: int = int(st.get("effect_source_p", -1))
	# Solo el efecto del rival: una resolucion propia no dispara la tirada.
	if src < 0 or src == target_p:
		return
	var idx: int = zone_idx(duel, target_p, target_z)
	if idx == 0 or not is_face_up(duel, target_p, target_z):
		return
	var rid: int = raw_id(duel, idx)
	var owner_cid: int = 0
	if ARCHFIEND_NEGATE_ROLLS.has(rid):
		owner_cid = rid
	elif rid in ARCHFIEND_IDS:
		for zz in 5:
			var zidx: int = zone_idx(duel, target_p, zz)
			if zidx != 0 and is_face_up(duel, target_p, zz) and raw_id(duel, zidx) == 3022:
				owner_cid = 3022
				break
	if owner_cid == 0:
		return
	# Una tirada por resolucion y objetivo, como el disparo unico de Mirror Force Dragon.
	var key := "archf_%d_%d_%d" % [int(st.get("resolution_seq", 0)), target_p, target_z]
	if bool(st.get(key, false)):
		return
	st[key] = true
	var roll: int = dice_roll(duel, target_p)
	if not (roll in ARCHFIEND_NEGATE_ROLLS[owner_cid]):
		return
	# Se anula el eslabon que el efecto del rival esta resolviendo: el objetivo que trae su contexto y, si no
	# lo trae, el eslabon en resolucion. Anular aqui no deshace lo ya aplicado en esta misma resolucion; el
	# motor salta el original cuando llega a esa entrada (f53c2a0 comprueba f53b930 antes de invoke_original).
	var link: int = int(st.get("resolving_target_entry", -1))
	if link < 0:
		link = int(st.get("resolving_entry", -1))
	mark_pick_negated(duel, target_p, target_z)
	negate_entry_and_source(duel, link)


## Fiend Skull Dragon (2757): "Negate any Trap effects that target this card on the field, and if you do,
## destroy that Trap Card." Solo Trampas del rival y no es opcional: no hay eleccion que preguntar.
static func _fiend_skull_on_target(duel, target_p: int, target_z: int) -> void:
	target_p &= 1
	if target_z < 0 or target_z >= 5 or is_skill_drain_active(duel):
		return
	var st: Dictionary = state(duel)
	var src: int = int(st.get("effect_source_p", -1))
	if src < 0 or src == target_p:
		return
	# La fuente tiene que ser una Trampa en resolucion (effect_source lo marca el resolutor de Trampas).
	if str(st.get("effect_source", "")) != "trap":
		return
	var idx: int = zone_idx(duel, target_p, target_z)
	if idx == 0 or raw_id(duel, idx) != 2757 or not is_face_up(duel, target_p, target_z):
		return
	var key := "fskull_%d_%d_%d" % [int(st.get("resolution_seq", 0)), target_p, target_z]
	if bool(st.get(key, false)):
		return
	st[key] = true
	var link: int = int(st.get("resolving_target_entry", -1))
	if link < 0:
		link = int(st.get("resolving_entry", -1))
	mark_pick_negated(duel, target_p, target_z)
	negate_entry_and_source(duel, link)


## Rod of Silence - Kay'est (3081): "Negate other Spell effects that target the equipped monster, and if you do, destroy that Spell
## Card." Not optional, any player's Spell, but never this Rod itself.
static func _rod_of_silence_on_target(duel, target_p: int, target_z: int) -> void:
	target_p &= 1
	# No drain gate: 3081 is an Equip Spell, and the effect that negates is the Rod's own, not a monster's
	# (cell: drain_spell_owned_probe arm 10, control arm 11).
	if target_z < 0 or target_z >= 5:
		return
	var st: Dictionary = state(duel)
	if str(st.get("effect_source", "")) != "spell" or not equipped_with(duel, target_p, target_z, 3081):
		return
	var rc: Dictionary = st.get("resolving_card", {})
	if int(rc.get("cid", 0)) == 3081:
		return
	var key := "rod_%d_%d_%d" % [int(st.get("resolution_seq", 0)), target_p, target_z]
	if bool(st.get(key, false)):
		return
	st[key] = true
	var link: int = int(st.get("resolving_target_entry", -1))
	if link < 0:
		link = int(st.get("resolving_entry", -1))
	mark_pick_negated(duel, target_p, target_z)
	negate_entry_and_source(duel, link)


## Blue-Eyes Shining Dragon (2518): "When a card or effect is activated that targets this card (Quick Effect):
## You can negate that effect." Es opcional y vale para cualquier carta o efecto, no solo Magias y Trampas.
static func _shining_dragon_on_target(duel, target_p: int, target_z: int) -> void:
	target_p &= 1
	if target_z < 0 or target_z >= 5 or is_skill_drain_active(duel):
		return
	var st: Dictionary = state(duel)
	var src: int = int(st.get("effect_source_p", -1))
	if src < 0 or src == target_p:
		return
	var idx: int = zone_idx(duel, target_p, target_z)
	if idx == 0 or raw_id(duel, idx) != 2518 or not is_face_up(duel, target_p, target_z):
		return
	var key := "besd_%d_%d_%d" % [int(st.get("resolution_seq", 0)), target_p, target_z]
	if bool(st.get(key, false)):
		return
	st[key] = true
	var link: int = int(st.get("resolving_target_entry", -1))
	if link < 0:
		link = int(st.get("resolving_entry", -1))
	optional_effect(duel, target_p, 2518, func() -> void:
		mark_pick_negated(duel, target_p, target_z)
		negate_entry_and_source(duel, link))


## Spirit Reaper (2651, c23205979): after a card effect that targets it resolves, destroy it.
static func _reaper_on_target(duel, target_p: int, target_z: int) -> void:
	target_p &= 1
	if target_z < 0 or target_z >= 5 or is_skill_drain_active(duel):
		return
	var idx: int = zone_idx(duel, target_p, target_z)
	if idx == 0 or raw_id(duel, idx) != 2651 or not is_face_up(duel, target_p, target_z):
		return
	var st: Dictionary = state(duel)
	var key := "reaper_%d_%d_%d" % [int(st.get("resolution_seq", 0)), target_p, target_z]
	if bool(st.get(key, false)):
		return
	st[key] = true
	after_queue(duel, func() -> void:
		if zone_idx(duel, target_p, target_z) == idx and is_face_up(duel, target_p, target_z):
			destroy_zone(duel, target_p, target_z))


## El origen y la resolucion vienen dados porque la eleccion interactiva (ask_pick) puede
## contestarse despues de que la resolucion haya terminado y limpiado effect_source_p.
static func _mfd_fire(duel, target_p: int, target_z: int, src: int, seq: int) -> void:
	target_p &= 1
	if target_z < 0 or target_z >= 5:
		return
	if src < 0 or (src & 1) == target_p:
		return
	if is_skill_drain_active(duel):
		return
	if not has_faceup_id(duel, target_p, 2616):
		return
	var st: Dictionary = state(duel)
	var fire_key := "mfd_fired_%d_%d" % [seq, target_p]
	if bool(st.get(fire_key, false)):
		return
	st[fire_key] = true
	var opp := 1 - target_p
	optional_effect(duel, target_p, 2616, func() -> void:
		for zz in 11:
			if zone_idx(duel, opp, zz) != 0:
				destroy_zone(duel, opp, zz)
	)


## Igual que choose_zone, pero el jugador local elige el objetivo (Si = este, No = el siguiente; el
## ultimo se toma solo) y `on_pick` recibe el Dictionary {p, z, idx}. El orden de candidatos es el del
## elegidor automatico, asi que sin jugador local (CPU, red, repeticion) o con un solo candidato se
## usa el mejor como antes. Sin candidatos no se llama a `on_pick`.
static func choose_zone_then(duel, owner_p: int, filter: Callable, prefer_highest: bool, target_opp: bool, on_pick: Callable, pick_title := "", cancelable := false, ask_single := false) -> void:
	on_pick = _src_cbn(duel, _own_cbn(duel, on_pick))
	var st_czt: Dictionary = state(duel)
	var prev_scan: bool = bool(st_czt.get("_czt_scan", false))
	st_czt["_czt_scan"] = true
	var cands: Array = []
	var excluded: Array = []
	while true:
		var ex: Array = excluded
		var wrapped := func(d, pl, z, idx) -> bool:
			# Qebehsenuef (3404): this turn the opponent cannot target the controller's "Horus" monsters with card effects.
			if pl != (owner_p & 1) and CustomEffectsHorus.shielded(d, pl, z):
				return false
			return not ([pl, z] in ex) and bool(filter.call(d, pl, z, idx))
		var c: Dictionary = choose_zone(duel, owner_p, wrapped, prefer_highest, target_opp)
		if c.is_empty():
			break
		cands.append(c)
		excluded.append([int(c["p"]), int(c["z"])])
	st_czt["_czt_scan"] = prev_scan
	if cands.is_empty():
		return
	# Mirror Force Dragon (2616): el disparo va con la carta elegida de verdad, no con el sondeo.
	# El origen y la resolucion se fijan ahora: la respuesta de ask_pick puede llegar despues.
	var src_at_pick := int(st_czt.get("effect_source_p", -1))
	var seq_at_pick := int(st_czt.get("resolution_seq", 0))
	var trap_at_pick: Variant = st_czt.get("effect_src_trap", [])
	var hooked_pick := func(pick: Dictionary) -> void:
		_mfd_fire(duel, int(pick.get("p", -1)), int(pick.get("z", -1)), src_at_pick, seq_at_pick)
		_archfiend_on_target(duel, int(pick.get("p", -1)), int(pick.get("z", -1)))
		_fiend_skull_on_target(duel, int(pick.get("p", -1)), int(pick.get("z", -1)))
		_rod_of_silence_on_target(duel, int(pick.get("p", -1)), int(pick.get("z", -1)))
		_shining_dragon_on_target(duel, int(pick.get("p", -1)), int(pick.get("z", -1)))
		if _tyrant_negates_trap(duel, int(pick.get("p", -1)), int(pick.get("z", -1)), trap_at_pick):
			return
		# El efecto quedo anulado en esta resolucion: no se aplica.
		if pick_was_negated(duel, int(pick.get("p", -1)), int(pick.get("z", -1))):
			return
		on_pick.call(pick)
		_reaper_on_target(duel, int(pick.get("p", -1)), int(pick.get("z", -1)))
	# From ONE candidate up (2026-12-20): a single legal target is still his choice to make. Zero candidates returned
	# above, so there is nothing to ask about and no window.
	if not cands.is_empty():
		var labels: Array = []
		for c in cands:
			var side_ar: String = "ملعبك" if int(c["p"]) == (owner_p & 1) else "الخصم"
			var side_es: String = "tuyo" if int(c["p"]) == (owner_p & 1) else "del rival"
			var side_en: String = "yours" if int(c["p"]) == (owner_p & 1) else "opponent's"
			var atk_txt := ""
			if int(c["z"]) < 5:
				# The Arabic card texts say هجوم, not ATK: the token inside an otherwise Arabic row was the last
				# English left in the pick list.
				atk_txt = lang_text("  هجوم %d", "  ATK %d", "  ATK %d") % eff_atk(duel, int(c["p"]), int(c["z"]))
			var shown_name: String = display_name(duel, raw_id(duel, int(c["idx"])))
			if not is_face_up(duel, int(c["p"]), int(c["z"])):
				# A face-down card never shows its name in the list (monster or Spell/Trap, either side); the zone tells them apart.
				var fd_z: int = int(c["z"])
				if fd_z < 5:
					shown_name = lang_text("وحش مقلوب %d" % (fd_z + 1), "Monstruo boca abajo %d" % (fd_z + 1), "Face-down monster %d" % (fd_z + 1))
				else:
					shown_name = lang_text("سحر/فخ مقلوب %d" % (fd_z - 4), "Magia/Trampa boca abajo %d" % (fd_z - 4), "Face-down Spell/Trap %d" % (fd_z - 4))
			labels.append(lang_text("%s (%s)%s" % [shown_name, side_ar, atk_txt], "%s (%s)%s" % [shown_name, side_es, atk_txt], "%s (%s)%s" % [shown_name, side_en, atk_txt]))
		var title: String = pick_title if pick_title != "" else lang_text("اختر الهدف", "Elige el objetivo", "Choose the target")
		if ask_or_queue(duel, owner_p, func() -> bool: return ask_pick(duel, owner_p, title, labels, cands, hooked_pick, 0, cancelable, [], ask_single)):
			return
	hooked_pick.call(cands[0])


## Coste "elige N cartas del campo": el jugador local elige cada una con la ventana de lista (Si = esta,
## No = la siguiente) y `on_done` recibe las zonas elegidas como [[p, z], ...] (menos de N si se agotan las
## candidatas). Devuelve true si dejo una pregunta abierta: la respuesta llega mas tarde, asi que quien llama
## NO debe seguir con lo que venia despues del coste; el resto (la Invocacion o el efecto) se termina dentro
## de `on_done`. Sin jugador local (CPU, red sin pantalla, repeticion), con una sola candidata o sin
## candidatas elige sola y devuelve false, como el elegidor automatico de siempre.
static func pick_zones_then(duel, p: int, pred: Callable, n: int, target_opp: bool, on_done: Callable, title := "", chosen: Array = [], pending: Array = []) -> bool:
	on_done = _own_cbn(duel, on_done)
	if pending.is_empty():
		pending.append(false)
	if chosen.size() >= n:
		on_done.call(chosen)
		return bool(pending[0])
	var taken: Array = chosen.duplicate()
	var flt := func(d, pl, zz, idx) -> bool:
		return not ([pl, zz] in taken) and bool(pred.call(d, pl, zz, idx))
	# Solo se comprueba que queden candidatas: choose_zone marca el objetivo del efecto y dispara Mirror Force
	# Dragon (2616), y una Ofrenda no es un objetivo.
	var flt_chk := func(d, pl, zz, idx) -> bool:
		return not zone_untargetable_for(d, p, pl, zz) and bool(flt.call(d, pl, zz, idx))
	if collect_matching_zones(duel, flt_chk).is_empty():
		on_done.call(chosen)
		return bool(pending[0])
	var answered: Array = [false]
	var ttl: String = ""
	if title != "":
		ttl = "%s (%d/%d)" % [title, chosen.size() + 1, n]
	choose_zone_then(duel, p, flt, false, target_opp, func(pick: Dictionary) -> void:
		answered[0] = true
		var nxt: Array = taken.duplicate()
		nxt.append([int(pick["p"]), int(pick["z"])])
		pick_zones_then(duel, p, pred, n, target_opp, on_done, title, nxt, pending), ttl)
	if not answered[0]:
		pending[0] = true
	return bool(pending[0])


## Pregunta Si/No al jugador local para un efecto opcional ("puedes"). Si se puede preguntar
## (duelo normal Yugi/Kaiba, turno del jugador 0, con ventana) devuelve true y `on_yes` se
## ejecuta SOLO si contesta Si (el motor queda en espera mientras el cuadro esta abierto).
## Si no se puede preguntar (CPU, LAN/online, repeticion, Joey o sin pantalla) devuelve false y
## quien llama debe aplicar el comportamiento automatico de siempre.
## Texto de la pregunta Si/No de un efecto opcional ("puedes") de una carta.
static func effect_prompt(duel, cid: int) -> String:
	var nm: String = display_name(duel, cid)
	if Assets.lang == "a":
		return "هل تريد تفعيل تأثير %s؟" % nm
	if Assets.lang == "s":
		return "¿Activar el efecto de %s?" % nm
	return "Activate the effect of %s?" % nm


## Cola de preguntas pendientes: la del motor Joey vive en el propio motor.
static func optional_queue(duel) -> Array:
	if is_joey(duel):
		return duel.custom_prompt_queue
	return state(duel).get_or_add("optional_prompts", [])


## True si p no es el jugador local, hay una maquina rival real (no una prueba de un solo motor) y estamos dentro de un
## efecto de fase: ahi el efecto con pregunta solo lo ejecuta la maquina del dueno.
## CONTINUOUS POSITION ENFORCEMENT: THE SHARED REQUEST, WITH THE MARK THAT STOPS TWO RULES ARGUING.
## Battle position is not re-litigated every frame. Three cards enforce a position continuously - 2597 Level Limit -
## Area B to Defence, 3037 Final Attack Orders and 3123 Insect Princess to Attack - and each runs on every enforce
## pass, about 1,200 a second. change_position does not write a position: it QUEUES A TOGGLE (native 0x7f XORs the
## bit). So a rule with no state of its own asks again before its own ask has landed, and two rules with opposite
## targets hand the monster back and forth forever. Measured 2026-12-13: 100 flips in 600 frames on ONE monster with
## both 2597 and 3123 face up, and the same on the two-card 2597 + 3037 board.
## THE MARK: when a request really goes out, the position it asked for is recorded against the MONSTER INSTANCE (the
## engine's card index in the zone), and every rule checks it before asking:
##   pos == the target I want, state "requested"  -> my own ask is in flight, do not ask again
##   pos == the position it stands in, state "set" -> a continuous rule produced that position, stand down
## An external change (a card's effect, an attack, the CPU's own AI) carries no such mark, so it is still corrected -
## once, by whichever rule wants the other position, which then rewrites the mark. No precedence rule and no winner
## named: the position ends up where the effects put it and stays there. With two opposing rules up, the first to act
## keeps the monster and the second stands down permanently - a stable but arbitrary winner, accepted on purpose:
## a monster in the "wrong" position is a corner nobody reports, a monster flipping forever is what was filmed.
static func cont_position_request(duel, p: int, z: int, def_pos: int) -> bool:
	p &= 1
	# ONE MACHINE ASKS FOR A MONSTER, AND IT IS THE ONE THAT CONTROLS IT. Both clients run the enforce pass
	# every frame and change_position queues a TOGGLE (native 0x7f XORs the position bit), so with both
	# machines asking, every monster controlled by the other player is asked for TWICE per settle: the two
	# toggles cancel and the monster returns to the position the rule is trying to leave, so the rule asks
	# again and the effect repeats for as long as the card is face up. Measured online (two Core engines on a
	# loop transport, 2597 played from the hand): the opponent's monster flipped 4 times and was left in
	# Attack, while the controller's own monster flipped once (tests/duel_harness/llab_probe.gd, FLIPS line).
	# The position reaches the other machine with the engine command / op 19, so one ask is enough. Offline
	# nothing is remote, so this line changes nothing there.
	if net_remote_owner(duel, p):
		return false
	var idx: int = zone_idx(duel, p, z)
	if idx == 0:
		return false
	var st = state(duel)
	var marks: Dictionary = st.get_or_add("cont_pos_marks", {})
	# The engine reuses card indices, so a mark left by a monster that left the field must never be inherited.
	for mk in marks.keys():
		if not _idx_on_field(duel, int(mk)):
			marks.erase(mk)
	var here: int = 0 if is_atk_pos(duel, p, z) else 1
	var want: int = 1 if def_pos != 0 else 0
	# THE CALLER MUST CALL EVEN WHEN THE POSITION IS ALREADY THE ONE IT WANTS: that call is where a mark in flight is
	# upgraded to "set" once the toggle has landed. Without it a single card keeps a "requested" mark forever and then
	# reads its own landing as an ask still in flight, so it never answers an external change again.
	if here == want:
		if marks.has(idx) and int((marks[idx] as Dictionary).get("pos", -1)) == want:
			(marks[idx] as Dictionary)["state"] = "set"
		return false
	if marks.has(idx):
		var m: Dictionary = marks[idx]
		var mpos: int = int(m.get("pos", -1))
		if mpos == want and str(m.get("state", "")) == "requested":
			# IN FLIGHT ONLY WHILE THE STATE SAYS SO. A "set" mark means the toggle LANDED, and a monster that now
			# stands elsewhere was moved by something else, which this rule must still answer - once.
			return false
		if mpos == here:
			return false      # a continuous rule produced the position it stands in: do not re-litigate it
	var q0: int = duel.m.u16(DuelMem.QUEUE_COUNT)
	change_position(duel, p, z, def_pos, 1)
	if duel.m.u16(DuelMem.QUEUE_COUNT) > q0:
		marks[idx] = {"pos": want, "state": "requested"}
		return true
	return false


## True when this card index stands in a monster zone of either player (used to drop stale marks).
static func _idx_on_field(duel, idx: int) -> bool:
	if idx == 0:
		return false
	for p in 2:
		for z in 5:
			if zone_idx(duel, p, z) == idx:
				return true
	return false


static func _phase_hook_skip(duel, p: int) -> bool:
	if int(state(duel).get("phase_hook", 0)) <= 0:
		return false
	return net_remote_owner(duel, p)


## True en una partida en red real si el jugador p no es el local: su maquina es la que ejecuta y replica el efecto.
static func net_remote_owner(duel, p: int) -> bool:
	if net_remote_auto:
		return false
	var local_p := 0
	if is_joey(duel):
		if duel.get("network_transport") == null:
			return false
		local_p = int(duel.get("net_local_player")) if duel.get("net_local_player") != null else 0
	elif not (duel is Duel and int(duel.game_mode) == DuelBase.GAME_NETWORK):
		return false
	if not net_test_hook.is_valid() and DisplayServer.get_name() == "headless":
		return false
	return (p & 1) != local_p


## Ask the summoning player which battle position a Special Summon arrives in, then hand the answer to `then` as
## def_pos. The engine has this prompt of its own (duel/joey/joey_port_u.gd:582 writes the answer into 0xa558b4), but
## the custom summon primitive takes the position as a parameter and every custom caller passes false, so a card that
## does not name a position has always arrived in Attack with nobody asked - measured 2026-12-24 on 2588 Guardian
## Slime: summoned from the hand by its own damage trigger, p0.atkpos.0 true, no window. 2634 Shield of the Millennium
## Dynasty goes through special_summon_from_st, whose def_pos also defaults to false.
## Where nobody can be asked (CPU, net slave, headless) ask_optional answers false and the default is kept: Attack.
static func summon_position_or_default(duel, p: int, then: Callable) -> void:
	var pick := func(dp: bool) -> void:
		then.call(dp)
	var asked: bool = ask_optional(duel, p & 1,
		lang_text("وضع الاستدعاء: هجوم؟ (لا = دفاع)", "¿Posición de la Invocación? Ataque (No = Defensa)", "Summon position: Attack? (No = Defense)"),
		func() -> void: pick.call(false), func() -> void: pick.call(true))
	if not asked:
		pick.call(false)


static func ask_optional(duel, p: int, text: String, on_yes: Callable, on_no := Callable(), extra := {}) -> bool:
	# _src_cbn, not only _own_cb: the answer arrives after the resolution that asked has returned and cleared the
	# source, so a yes-branch that special summons (3406 Ra's Disciple asks, then summons inside the callback) ran
	# with effect_source_p -1 and effect_source_id -1 and could not be told apart from a summon by nobody. ask_pick
	# already wraps its pick callback this way; the yes/no path was the door that stayed open.
	on_yes = _src_cbn(duel, _own_cb(duel, on_yes))
	on_no = _src_cbn(duel, _own_cb(duel, on_no))
	var role: String = net_role(duel, p)
	if role == "":
		return _ask_optional_ui(duel, p, text, on_yes, on_no, extra, false)
	if role == "none":
		# Efecto de fase (Standby...) en la maquina del rival del dueno: el dueno decide en la suya y replica sus
		# movimientos (0xf0c2/0xf0c3). Aqui la pregunta ni se hace ni se contesta: el efecto se omite.
		if _phase_hook_skip(duel, p):
			return true
		return false
	var solo: bool = role == "solo"
	var seq: int = 0 if solo else _net_next_seq(duel)
	if role == "remote":
		# Carta DESTRUIDA del rival con efecto opcional (2870, 2903, 3141): la eleccion es suya y la hace en su pantalla,
		# asi que lo que viaja no es un si/no sino el comando "resuelve tu carta destruida". No se registra espera:
		# nada vuelve, y esta maquina no mueve ninguna carta del rival.
		var dc: Variant = extra.get("destroyed_card", null)
		if dc is Dictionary and bool((dc as Dictionary).get("by_battle", false)):
			return net_send_destroy_resolve(duel, p, int((dc as Dictionary).get("cid", 0)), true, int((dc as Dictionary).get("z", -1)))
		if not net_send_request(duel, seq, text, extra):
			return false
		_net_register(duel, {"seq": seq, "kind": "opt", "yes": on_yes, "no": on_no, "extra": extra, "t0": Time.get_ticks_msec()})
		return true
	# Jugador local en red: la respuesta se envia al rival antes de aplicarla aqui (en un efecto solo del activador,
	# "solo", no hay nada que enviar: el rival no ejecuta el efecto).
	var holder: Variant = extra.get("declare_holder", null)
	var yes_n := func() -> void:
		if solo:
			net_scope_begin(duel)
		else:
			net_send_pick(duel, seq, 1, _net_holder_val(holder))
		if on_yes.is_valid():
			on_yes.call()
		if solo:
			net_scope_end(duel)
	var no_n := func() -> void:
		if solo:
			net_scope_begin(duel)
		else:
			net_send_pick(duel, seq, 0, _net_holder_val(holder))
		if on_no.is_valid():
			on_no.call()
		if solo:
			net_scope_end(duel)
	if net_test_hook.is_valid():
		var ans: Dictionary = net_test_hook.call("opt", text, extra)
		if holder is Array and ans.has("val"):
			(holder as Array)[0] = int(ans["val"])
		if bool(ans.get("yes", false)):
			yes_n.call()
		else:
			no_n.call()
		return true
	if _ask_optional_ui(duel, p, text, yes_n, no_n, extra, true):
		return true
	if not solo:
		net_send_pick(duel, seq, -1, 0)
	return false


## replay_viewer.gd:1074 writes 5 for a demo and 6 for a scripted tutorial and duel_base names neither; they are
## named here so the predicate can read them without a second copy of the literals.
const GAME_DEMO := 5
const GAME_TUTORIAL := 6


## True when nobody is playing this duel back: a replay, a demo or a scripted tutorial walks a recorded command
## stream, so a question raised there has no human behind it. `auto_answer` leads because it is the flag the
## playback screens set (replay_viewer.gd:1073) and the one the interactive lesson deliberately clears
## (tutorial_lesson.gd:29); the engine's own replay bits and the two demo modes are the belt. GAME_REPLAY is NOT
## part of that belt: the only way a live duel reaches it is a resume that restored it out of a snapshot, and that
## duel still has a human in front of it.
static func playback(duel) -> bool:
	if int(duel.auto_answer) != -1:
		return true
	if duel is Duel and duel.duel_mode() == DuelBase.MODE_REPLAY:
		return true
	var m: int = int(duel.game_mode)
	return m == GAME_DEMO or m == GAME_TUTORIAL


## True when a human at THIS machine is owed the question: a screen exists, this machine is the one that resolves
## it, the seat is theirs, and the duel is not a playback. THE one place that decides it - the ask gate, the
## deferral queue and the pile picker all read this, so the three hand-written copies that used to drift apart are
## gone. The duel's mode is deliberately NOT part of it (2026-12-20, his rule: any card with a question asks, even
## when only one option exists): a mode that is not GAME_NORMAL says "this is a replay or a net match", not
## "nobody is here", and a resumed duel can carry either one while a human sits in front of it.
static func human_owed(duel, p: int) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var role: String = net_role(duel, p)
	if role == "none" or role == "remote":
		return false
	# The seat and the playback are two independent conditions and BOTH have to hold: returning the seat test
	# directly here let a playback duel (auto_answer != -1) open a window, which the cell measured on 2026-12-20
	# before this line was fixed.
	if role == "" and not ((p & 1) == 0 or bool(duel.get("hot_seat"))):
		return false
	return not playback(duel)


## Why a question was declined, one name per condition, for the OPT_PROBE line: a cell can then attribute a silent
## resolve instead of guessing at it.
static func _decline_reason(duel, p: int) -> String:
	if DisplayServer.get_name() == "headless":
		return "headless"
	var role: String = net_role(duel, p)
	if role == "none" or role == "remote":
		return "net_" + role
	if role == "" and (p & 1) == 1 and not bool(duel.get("hot_seat")):
		return "asker_not_local"
	if int(duel.auto_answer) != -1:
		return "auto_answer_%d" % int(duel.auto_answer)
	if playback(duel):
		return "playback_mode_%d" % int(duel.game_mode)
	return "unknown"


## PROBE (2026-12-10, inert unless the environment sets OPT_PROBE=1): every call and every declination is printed, so a
## cell whose optional clause never opened can be ATTRIBUTED to one of the four conditions instead of guessed at. This is
## an instrument for the corpus audit, not a behaviour change: with the variable unset it prints nothing and does nothing.
static func _ask_optional_ui(duel, p: int, text: String, on_yes: Callable, on_no: Callable, extra: Dictionary, net: bool) -> bool:
	var _probe: bool = OS.get_environment("OPT_PROBE") == "1"
	if _probe:
		print("  OPT_ASK p=%d net=%s joey=%s game_mode=%s auto_answer=%s hot_seat=%s display=%s busy=%s text='%s'" % [
			p & 1, str(net), str(is_joey(duel)),
			str(int(duel.game_mode)) if (duel is Duel) else "n/a",
			str(int(duel.auto_answer)) if (duel is Duel) else "n/a",
			str(duel.get("hot_seat")), DisplayServer.get_name(),
			# (duel is Duel) guard: the Joey engine (NativeSessionEngine) has no dialog_open/list_open, so the bare
			# read threw "Invalid access to property or key 'dialog_open'" and killed the whole ask, which then looked
			# exactly like "the prompt never fired" on every Joey route. Guarded 2026-12-13.
			str((duel is Duel) and (not duel.dialog_open.is_empty() or not duel.list_open.is_empty())), text.substr(0, 70)])
	if is_joey(duel):
		var hook: Callable = duel.custom_prompt
		if hook.is_valid():
			return bool(hook.call(p & 1, text, on_yes, on_no, extra))
		if _probe:
			print("  OPT_DECLINE reason=joey_no_hook")
		return false
	if not (duel is Duel):
		if _probe:
			print("  OPT_DECLINE reason=not_duel")
		return false
	if not net and not human_owed(duel, p):
		if _probe:
			print("  OPT_DECLINE reason=%s" % _decline_reason(duel, p))
		return false
	var st = state(duel)
	var queue: Array = st.get_or_add("optional_prompts", [])
	var busy: bool = not duel.dialog_open.is_empty() or not duel.list_open.is_empty()
	if busy:
		# Solo se encola detras de otra pregunta propia; con un dialogo del motor se actua solo (en red se encola siempre:
		# el rival espera la respuesta).
		if net or duel.dialog_open.has("custom_yes") or duel.dialog_open.has("custom_done") or not queue.is_empty():
			queue.append({"text": text, "yes": on_yes, "no": on_no, "extra": extra})
			return true
		# A local human is owed this question, so it is DEFERRED, not declined: the engine's own dialog is up and the
		# question cannot be drawn on top of it, but returning false here made every caller run its No branch and the
		# player was never asked (custom_duel_ops.gd:3763). The entry records the turn and the phase it was raised in,
		# and carries any `guard` the caller put in `extra`; next_optional_prompt re-checks both before presenting, so a
		# question whose board has moved is skipped instead of being asked with a cost that can no longer be paid.
		if _local_human_awaiting_pick(duel, p):
			queue.append({"text": text, "yes": on_yes, "no": on_no, "extra": extra, "p": p & 1,
					"guard": extra.get("guard", Callable()),
					"turn": turn_number(duel), "phase": phase(duel)})
			deferred_ask_count += 1
			print("  ASK DEFERRED p%d turn=%d phase=%d: an engine prompt was up, so the question waits for the screen instead of being answered for the player (total %d)" % [p & 1, turn_number(duel), phase(duel), deferred_ask_count])
			return true
		return false
	_open_optional_prompt(duel, text, on_yes, on_no, extra)
	return true


# --- Elecciones del jugador en duelos en red -------------------------------------------------
# Cada lado se ve como jugador 0 (Core) o usa indices absolutos (Joey); las dos maquinas ejecutan
# el mismo efecto con el mismo orden de preguntas. El jugador que elige contesta en su pantalla y
# envia (secuencia, respuesta, valor) por 0xf0c0; la otra maquina espera esa secuencia con el
# motor detenido y aplica el mismo resultado.
const NET_PICK_KIND := 0xf0c0
## Prueba: Callable(kind: String, text: String, extra: Dictionary) -> Dictionary {"yes": bool, "val": int}
## que contesta por el jugador local sin pantalla (equipos de prueba de dos maquinas).
static var net_test_hook: Callable = Callable()
## Prueba: true si no hay segunda maquina que conteste las peticiones 0xf0c4 (un solo motor con transporte): el rival
## responde automaticamente y no se espera. En produccion siempre false.
static var net_remote_auto := false


static func _net_transport(duel) -> Object:
	if is_joey(duel):
		return duel.get("network_transport")
	return duel.get("net")


## "" = no es un duelo en red; "local" = elige el jugador de esta maquina; "remote" = elige el rival y se espera
## su respuesta; "none" = en red pero sin pantalla (eleccion automatica en las dos maquinas).
static func net_role(duel, p: int) -> String:
	var in_net := false
	var local_p := 0
	if is_joey(duel):
		in_net = duel.get("network_transport") != null
		local_p = int(duel.get("net_local_player")) if duel.get("net_local_player") != null else 0
	elif duel is Duel:
		in_net = int(duel.game_mode) == DuelBase.GAME_NETWORK
	if not in_net:
		return ""
	if not net_test_hook.is_valid():
		if DisplayServer.get_name() == "headless":
			return "none"
		if not is_joey(duel) and int(duel.auto_answer) != -1:
			return "none"
	# Cada eslabon o activacion la resuelve solo la maquina de su dueno. El jugador local elige en su pantalla ("solo",
	# sin secuencia). Si la eleccion es del rival, esta maquina le envia una peticion (0xf0c4) y espera su respuesta
	# (0xf0c0, "remote"); si no llega a tiempo se usa la respuesta automatica.
	if (p & 1) == local_p:
		return "solo"
	# Prueba con un solo motor (sin segunda maquina que conteste): el rival responde solo, como antes de las peticiones.
	# Un efecto de fase (Standby...) corre en las dos maquinas y el dueno ya pregunta en la suya: aqui no hay peticion ni espera.
	if net_remote_auto or int(state(duel).get("phase_hook", 0)) > 0:
		return "none"
	return "remote"


## Efectos que solo ejecuta la maquina del activador (una carta activada desde la mano con el menu: no hay eslabon ni
## paquete, el rival solo recibe los comandos del motor que el efecto encola). Mientras dura el ambito las preguntas
## son locales, sin secuencia ni espera, tambien las de las llamadas diferidas (se reabre el ambito al contestar).
static func net_scope_begin(duel) -> void:
	var st = state(duel)
	st["net_scope"] = int(st.get("net_scope", 0)) + 1


## Carta propia activada desde la mano con el menu (Core, red): la maquina del activador avisa al rival con 0xf0c1
## (id de carta, ranura de la mano) y las dos ejecutan el mismo efecto personalizado: el del activador como jugador 0 y
## el rival como jugador 1. Las elecciones se sincronizan con net_role/0xf0c0.
const NET_HAND_ACT_KIND := 0xf0c1


## Desactivado: el efecto lo resuelve solo la maquina del activador y el rival recibe los movimientos por
## 0xf0c2/0xf0c3 (net_rep_*) y los comandos del motor. Ejecutarlo tambien en el rival duplicaria los efectos.
const NET_HAND_ACT_REPLAY := false


static func net_send_hand_act(duel, raw_id: int, slot: int, p: int) -> void:
	var t: Object = _net_transport(duel)
	if t == null or not NET_HAND_ACT_REPLAY:
		return
	var packet := PackedByteArray()
	packet.resize(8)
	packet.encode_u16(0, NET_HAND_ACT_KIND)
	packet.encode_u16(2, raw_id & 0xffff)
	packet.encode_u16(4, slot & 0xffff)
	packet.encode_u16(6, p & 1)
	t.send(packet)


static func net_stash_hand_act(duel, packet: PackedByteArray) -> void:
	if packet.size() < 8:
		return
	var acts: Array = state(duel).get_or_add("net_hand_acts", [])
	acts.append({"raw": int(packet.decode_u16(2)), "z": int(packet.decode_u16(4)), "p": int(packet.decode_u16(6))})


## Lo llama Duel.frame() en red: ejecuta, cuando el motor esta en reposo, la activacion desde la mano del rival.
## true si el fotograma queda consumido.
static func net_hand_act_tick(duel) -> bool:
	var acts: Array = state(duel).get("net_hand_acts", [])
	if acts.is_empty():
		return false
	var joey: bool = is_joey(duel)
	if joey:
		if bool(duel.get("ui_busy")) or not duel._jj_net_queue_idle():
			return false
	elif not (duel is Duel) or not duel.dialog_open.is_empty() or not duel.list_open.is_empty() or not duel._core_net_queue_idle():
		return false
	var a: Dictionary = acts.pop_front()
	# Core ve a los dos lados como jugador 0 (el activador es el jugador 1 aqui); Joey usa indices absolutos.
	var ap: int = int(a["p"]) if joey else 1 - int(a["p"])
	var z: int = int(a["z"])
	note_activation(duel, ap, int(a["raw"]))
	CustomCardEffects.resolve_chain_link(duel, ap, int(a["raw"]), LOC_HAND, z, {"pile_i": z} if joey else {"hand_slot": z})
	return true


# --- Replicacion de movimientos directos (0xf0c2 mover/invocar, 0xf0c3 orden del mazo) ----------------------------
# La maquina que resuelve el efecto envia cada movimiento directo de pila; la otra lo aplica sin reenviarlo
# (net_apply) con el jugador espejado (Core) o absoluto (Joey). Las cartas se buscan por id con la ranura como pista.
const NET_MOVE_KIND := 0xf0c2
const NET_ORDER_KIND := 0xf0c3

## Flags written by an effect that only the owner's machine resolves (op 13 = per-zone, op 14 = per-player in 0xf0c2).
## The key travels as an index into this list; append new keys at the END so both builds agree.
const NET_FLAG_KEYS: Array[String] = ["skip_mp1_turn", "must_attack_turn", "ddg_0", "ddg_1", "indest_battle", "cannot_attack", "cannot_pos", "direct_atk_turn", "cannot_attack_turn", "snake_dmg", "poisonous_snake_token", "cannot_summon_until_turn", "reflect_effect_damage_once", "pharaoh_treasure_armed", "hand_limit_7", "skip_draw_phases", "all_monsters_dragon_turn", "attack_all_turn", "cannot_atk_turn", "cannot_tribute", "ojama_token", "fixed_battle_dmg_turn", "union_equipped", "skip_bp_turn", "locked_st_until_ep", "cost_down_turn", "only_attacker_zone_turn", "lv_bonus", "unaffected_until_turn", "blaze_cannon_turn", "no_battle_dmg_to_controller", "divine_evolved", "no_battle_damage_turn", "no_effect_damage_turn", "must_attack_zone_turn", "dice_reroll_turn", "untargetable_until_turn", "pierce", "cannot_direct_turn", "return_extra_ep", "max_attackers_turn", "declared_race", "only_xyz_attack_turn", "destroy_battled_ep", "super_rejuv_turn", "dragons_discarded_turn", "multi_atk_2", "multi_atk_n", "multi_atk_n_turn", "cannot_pos_turn", "piercing_turn", "skip_next_bp", "bandit_discard_turn", "cannot_attack_facedown_turn", "negate_next_effect_damage", "timidity_until_turn", "name_cyber_dragon_turn", "tempest_prot_by", "exodius_piece_0", "exodius_piece_1", "exodius_piece_2", "exodius_piece_3", "exodius_piece_4", "tribute_summoned", "battle_lo", "ojama_lock", "ancient_chant_ra_buff_turn", "no_other_effects_turn"]


## Flag replication, NAME form (op 23). The key travels as text and the value as JSON, so any flag an effect
## sets can cross the wire without an entry in NET_FLAG_KEYS, and ints, bools, strings and arrays all work.
## The legacy index form (op 13/14) is still sent for the keys that are in that list, so a .73 peer keeps
## receiving the six it understands and silently ignores op 23.
## Drop the legacy send (the _net_flag_send call in set_zflag_net / set_pflag_net) once every client understands
## op 23 - target: the release after .74.
static func _net_flag_send_name(duel, p: int, z: int, key: String, value: Variant) -> void:
	if not net_rep_active(duel):
		return
	var kb: PackedByteArray = key.to_utf8_buffer()
	var vb: PackedByteArray = JSON.stringify(value).to_utf8_buffer()
	if kb.size() <= 0 or kb.size() > 64 or vb.size() > 96:
		return
	var packet := PackedByteArray()
	packet.resize(22 + kb.size() + vb.size())
	var is_zone: bool = z >= 0 and z <= 10
	packet.encode_u16(0, NET_MOVE_KIND)
	packet.encode_u8(2, 23)
	packet.encode_u8(3, p & 1)
	packet.encode_u8(4, 1 if is_zone else 0)
	packet.encode_u8(5, (z if is_zone else 0) & 0xff)
	packet.encode_u8(9, 0)
	packet.encode_u16(10, 0)
	packet.encode_u8(12, (z if is_zone else 0) & 0xff)
	# The sender's own turn number: the turn-keyed flags travel in the sender's numbering and the receiver
	# translates them into its own (a peer that predates this reads 0 and applies the value unchanged).
	packet.encode_u16(14, turn_number(duel) & 0xffff)
	packet.encode_s16(16, 0)
	packet.encode_u8(18, kb.size() & 0xff)
	packet.encode_u16(19, vb.size())
	for i in kb.size():
		packet.encode_u8(22 + i, kb[i])
	for i in vb.size():
		packet.encode_u8(22 + kb.size() + i, vb[i])
	_net_rep_out(duel, packet)


## A turn-keyed flag is written as a turn number, and the two engines do not always read the same number at the
## same instant (fg9: 1 on the guest against 2 on the host). The sender's turn travels with the packet, so the
## receiver stores local_turn + (received - sender_turn) and its own comparison at the reader stays true.
## Only *_turn keys carry a turn number (an int, or [turn, zone] for the zone variants); booleans, plain counts
## and strings pass through untouched.
static func _net_flag_turn_norm(duel, key: String, value: Variant, sender_turn: int) -> Variant:
	if sender_turn <= 0 or not key.ends_with("_turn"):
		return value
	var local_turn: int = turn_number(duel)
	# Clamped at 1, because a sender AHEAD of the receiver makes the arithmetic go below it: local 2 with a received
	# 1 from a sender on turn 3 is 2 + (1 - 3) = 0, and turn_number() clamps its own answer to >= 1, so 0 is a value
	# the rest of the code treats as impossible. A result at or below 1 means the flag was set far enough in the past
	# that it has already expired, and every comparison against a turn number is >= 1, so 1 carries that meaning.
	# Dropping the packet instead would leave the receiver holding whatever it had - a stale positive value that never
	# expires, which for an expiry flag is worse. Measured by tests/net_turn_norm_gate.
	if value is int or value is float:
		return maxi(1, local_turn + (int(value) - sender_turn))
	if value is Array:
		var arr: Array = (value as Array).duplicate()
		if arr.size() > 0 and (arr[0] is int or arr[0] is float):
			arr[0] = maxi(1, local_turn + (int(arr[0]) - sender_turn))
			return arr
	return value


## Marks a key whose value arrived raw over the legacy op 13/14 form. The op-23 copy that follows the same write
## carries the sender's turn and gets translated, so it must be allowed to replace that raw value; an op-23 copy of a
## value this machine wrote itself must still be dropped (fg9). The mark is per (player, zone, key) and is cleared
## when the op-23 value is applied.
static func _raw14_mark(duel, p: int, z: int, key: String) -> void:
	var m: Dictionary = duel.get_meta("net_flag_raw14", {})
	m["%d|%d|%s" % [p & 1, z, key]] = true
	duel.set_meta("net_flag_raw14", m)


static func _net_flag_send(duel, op: int, p: int, z: int, key: String, value: Variant) -> void:
	var ki: int = NET_FLAG_KEYS.find(key)
	if ki < 0:
		return
	if value is Array:
		var arr: Array = value
		net_rep_send_move(duel, op, p, 0, 0, p, 0, false, ki, 2, z, int(arr[0]), int(arr[1]))
		return
	var is_bool: bool = value is bool
	var v: int = (1 if bool(value) else 0) if is_bool else int(value)
	net_rep_send_move(duel, op, p, 0, 0, p, 0, false, ki, 1 if is_bool else 0, z, v, -1)


## zflags(...)[key] = value, and the other machine gets the same value.
static func set_zflag_net(duel, p: int, z: int, key: String, value: Variant) -> void:
	zflags(duel, p, z)[key] = value
	_net_flag_send(duel, 13, p, z, key, value)
	_net_flag_send_name(duel, p, z, key, value)


## pflags(...)[key] = value, and the other machine gets the same value.
static func set_pflag_net(duel, p: int, key: String, value: Variant) -> void:
	pflags(duel, p)[key] = value
	_net_flag_send(duel, 14, p, 0, key, value)
	_net_flag_send_name(duel, p, -1, key, value)


# Zone/player flag helpers by code (call sites of the Union / Thunder of Ruler / Ojama audits). They are thin wrappers over
# set_zflag_net / set_pflag_net (ops 13/14), so there is one flag mechanism.
const ZF_DIRECT_ATK := 1
const ZF_ATTACK_ALL := 2
const ZF_CANNOT_ATK := 3
const ZF_CANNOT_TRIBUTE := 4
const ZF_OJAMA_TOKEN := 5
const ZF_FIXED_BATTLE_DMG := 6
const ZF_UNION_EQUIPPED := 7
const PF_SKIP_BP := 1
const PF_LOCKED_ST := 2
const PF_COST_DOWN := 3
const PF_ONLY_ATTACKER := 4


static func net_set_zflag(duel, p: int, z: int, code: int, value := 1, extra := 0) -> void:
	match code:
		ZF_DIRECT_ATK:
			set_zflag_net(duel, p, z, "direct_atk_turn", value)
		ZF_ATTACK_ALL:
			set_zflag_net(duel, p, z, "attack_all_turn", value)
		ZF_CANNOT_ATK:
			set_zflag_net(duel, p, z, "cannot_atk_turn", value)
		ZF_CANNOT_TRIBUTE:
			set_zflag_net(duel, p, z, "cannot_tribute", value != 0)
		ZF_OJAMA_TOKEN:
			set_zflag_net(duel, p, z, "ojama_token", value != 0)
		ZF_FIXED_BATTLE_DMG:
			set_zflag_net(duel, p, z, "fixed_battle_dmg_turn", [value, extra])
		ZF_UNION_EQUIPPED:
			set_zflag_net(duel, p, z, "union_equipped", value != 0)


static func net_set_pflag(duel, p: int, code: int, value := 1, extra := 0) -> void:
	match code:
		PF_SKIP_BP:
			set_pflag_net(duel, p, "skip_bp_turn", value)
		PF_LOCKED_ST:
			set_pflag_net(duel, p, "locked_st_until_ep", value)
		PF_COST_DOWN:
			set_pflag_net(duel, p, "cost_down_turn", value)
		PF_ONLY_ATTACKER:
			set_pflag_net(duel, p, "only_attacker_zone_turn", [value, extra])


static func net_rep_active(duel) -> bool:
	if int(state(duel).get("net_apply", 0)) > 0:
		return false
	if is_joey(duel):
		return duel.get("network_transport") != null
	return duel is Duel and int(duel.game_mode) == DuelBase.GAME_NETWORK and duel.get("net") != null


static func net_rep_send_move(duel, op: int, from_p: int, from_loc: int, i: int, to_p: int, to_loc: int, to_bottom: bool, cid: int, flags: int, zone: int, atk := -1, dv := -1, extra := []) -> void:
	if not net_rep_active(duel):
		return
	var packet := PackedByteArray()
	packet.resize(22)
	# ATK/DEF de la invocacion por id (op 4); 0xffff = sin cambio.
	if op == 5 or op == 2 or op == 11 or op == 13 or op == 14 or op == 21:
		packet.encode_s16(14, clampi(atk, -32768, 32767))
		packet.encode_s16(16, clampi(dv, -32768, 32767))
	else:
		packet.encode_u16(14, atk if atk >= 0 and atk < 0xffff else 0xffff)
		packet.encode_u16(16, dv if dv >= 0 and dv < 0xffff else 0xffff)
	for ei in range(mini(extra.size(), 3)):
		packet.encode_u8(18 + ei, int(extra[ei]) & 0xff)
	packet.encode_u16(0, NET_MOVE_KIND)
	packet.encode_u8(2, op)
	packet.encode_u8(3, from_p & 1)
	packet.encode_u8(4, from_loc & 0xff)
	packet.encode_u8(5, i & 0xff)
	packet.encode_u8(6, to_p & 1)
	packet.encode_u8(7, to_loc & 0xff)
	packet.encode_u8(8, 1 if to_bottom else 0)
	packet.encode_u8(9, flags & 0xff)
	packet.encode_u16(10, cid & 0xffff)
	packet.encode_u8(12, zone & 0xff)
	_net_rep_out(duel, packet)


## Monstruo del rival equipado a un monstruo propio (Millennium-Eyes Illusionist/Restrict 2613/2614): la carta
## sale de la zona de monstruo from_z de from_p y se coloca en la zona de Magia/Trampa st_z de to_p. Sin este
## paquete el rival conserva su monstruo (queda copiado en vez de movido) y el enlace de equipo no existe alli.
static func net_rep_monster_to_st(duel, from_p: int, from_z: int, to_p: int, st_z: int, cid: int) -> void:
	net_rep_send_move(duel, 18, from_p, from_z, 0, to_p, 0, false, cid, 0, st_z)


## Joey: el motor reenvia sus comandos (0xf041) al sacarlos de la cola, mas tarde que el efecto personalizado, asi que
## los movimientos directos se retienen hasta que la cola de este lado queda vacia (los comandos anteriores ya salieron)
## y el receptor los aplica al quedar su motor en reposo. Core los envia y aplica al instante.
static func _net_rep_out(duel, packet: PackedByteArray) -> void:
	if not is_joey(duel):
		_net_transport(duel).send(packet)
		return
	# need: comandos 0xf041 que deben salir antes que el paquete (los ya en cola al crearlo).
	var need: int = int(duel.get("_net_tx_sent")) + int(duel.m.u16(JoeyMem.QUEUE_COUNT))
	state(duel).get_or_add("net_rep_out", []).append({"pk": packet, "need": need})


static func _net_joey_idle(duel) -> bool:
	return not bool(duel.get("ui_busy")) and duel._jj_net_queue_idle()


## Cada fotograma en red (desde net_wait_tick): suelta los paquetes retenidos y aplica los recibidos cuando toca.
static func net_rep_tick(duel) -> void:
	if not is_joey(duel):
		return
	var st = state(duel)
	var out: Array = st.get("net_rep_out", [])
	if not out.is_empty():
		var t: Object = _net_transport(duel)
		var idle: bool = _net_joey_idle(duel)
		var sent: int = int(duel.get("_net_tx_sent"))
		# Un paquete sale cuando ya salieron los comandos que iban delante (o con la cola vacia), y antes que los posteriores.
		while not out.is_empty() and (idle or int(out[0]["need"]) <= sent):
			var ent: Dictionary = out.pop_front()
			if t != null:
				t.send(ent["pk"])
	var retry: Array = st.get("net_ctrl_retry", [])
	if not retry.is_empty() and _net_joey_idle(duel):
		st["net_ctrl_retry"] = []
		for rent in retry:
			st["net_ctrl_n"] = int(rent["n"])
			_net_rep_apply(duel, rent["pk"])
		st["net_ctrl_n"] = 0
	var inn: Array = st.get("net_rep_in", [])
	while not inn.is_empty() and _net_joey_idle(duel):
		var ient: Dictionary = inn.pop_front()
		_net_rep_apply(duel, ient["pk"])


## Maju Garzett / Great Maju Garzett: the ATK is computed from the Tributed monsters' original ATK on each machine's own Graveyard
## copy; the owner's value is sent so the opponent shows the same number (op 21: zone [12], card id [10], ATK s16 [14]).
static func net_send_fixed_atk(duel, p: int, z: int, cid: int, atk: int, def_v := 0) -> void:
	net_rep_send_move(duel, 21, p, 0, 0, p, 0, false, cid, 0, z, atk, def_v)


## Movimiento zona -> zona de una carta (monstruo a zona de Magia/Trampa y viceversa): op 16. Los efectos que mueven
## una carta de una zona a otra lo hacen con escrituras directas (f542c40/f5423a0), que el rival no recibe.
static func net_rep_send_zone_move(duel, from_p: int, from_z: int, to_p: int, to_z: int, cid: int, face_up := true, def_pos := false) -> void:
	if not net_rep_active(duel) or int(state(duel).get("net_apply", 0)) > 0:
		return
	var packet := PackedByteArray()
	packet.resize(16)
	packet.encode_u16(0, NET_MOVE_KIND)
	packet.encode_u8(2, 16)
	packet.encode_u8(3, from_p & 1)
	packet.encode_u8(4, from_z & 0xff)
	packet.encode_u8(5, 0)
	packet.encode_u8(6, to_p & 1)
	packet.encode_u8(7, 0)
	packet.encode_u8(8, 0)
	packet.encode_u8(9, (1 if face_up else 0) | (2 if def_pos else 0))
	packet.encode_u16(10, cid & 0xffff)
	packet.encode_u8(12, to_z & 0xff)
	_net_rep_out(duel, packet)


## Contador de un efecto que resuelve su dueno: op 11 (tipo en [9], zona en [12], delta en [14]).
static func net_rep_send_counter(duel, p: int, z: int, kind: String, delta: int) -> void:
	if not net_rep_active(duel) or int(state(duel).get("net_apply", 0)) > 0:
		return
	var ki: int = COUNTER_KINDS.find(kind)
	if ki < 0:
		return
	var packet := PackedByteArray()
	packet.resize(16)
	packet.encode_u16(0, NET_MOVE_KIND)
	packet.encode_u8(2, 15)
	packet.encode_u8(3, p & 1)
	packet.encode_u8(4, 0)
	packet.encode_u8(5, 0)
	packet.encode_u8(6, p & 1)
	packet.encode_u8(7, 0)
	packet.encode_u8(8, 0)
	packet.encode_u8(9, ki & 0xff)
	packet.encode_u16(10, 0)
	packet.encode_u8(12, z & 0xff)
	packet.encode_s16(14, clampi(delta, -32768, 32767))
	_net_rep_out(duel, packet)


## Aplica en el rival una carta que cambia de zona (op 16): se busca por id en las zonas de origen.
static func net_apply_zone_move(duel, from_p: int, from_z: int, to_p: int, to_z: int, cid: int, face_up: bool, def_pos: bool) -> void:
	from_p &= 1
	to_p &= 1
	var sz: int = from_z
	if sz < 0 or sz > 10 or zone_idx(duel, from_p, sz) == 0 or zone_id(duel, from_p, sz) != cid:
		sz = -1
		for zz in 11:
			if zone_idx(duel, from_p, zz) != 0 and zone_id(duel, from_p, zz) == cid:
				sz = zz
				break
	if sz < 0 or to_z < 0 or to_z > 10:
		return
	if zone_idx(duel, to_p, to_z) != 0:
		return
	var tmp: int = duel.m.local(4)
	duel.m.set_u32(tmp, zone_entry(duel, from_p, sz))
	if is_joey(duel):
		duel.f570790(from_p, sz, 0)
		if to_z < 5:
			duel.f568610(to_p, to_z, tmp, 1 if def_pos else 0, 1 if face_up else 0)
		else:
			duel.f5686e0(to_p, to_z, tmp, 1 if face_up else 0)
	else:
		duel.f542c40(from_p, sz)
		if to_z < 5:
			duel.f5422b0(to_p, to_z, tmp, 1 if def_pos else 0, 1 if face_up else 0)
			if face_up:
				duel.m.set_u8(DuelMem.zone(to_p, to_z) + 6, duel.m.u8(DuelMem.zone(to_p, to_z) + 6) | 2)
		else:
			duel.f5423a0(to_p, to_z - 5, tmp, 1 if face_up else 0)
	# El enlace de equipo de la zona de origen ya no vale (la carta se ha ido a otra zona). No se limpia el resto del
	# estado de la zona: es un traslado, no una salida del campo (no dispara 2950/3076/3077).
	var links10: Dictionary = state(duel).get("equip_links", {})
	links10.erase("%d:%d" % [from_p & 1, sz])
	_present(duel, "move", {
		"p": from_p,
		"card": cid,
		"from": (from_p & 1) | ((sz & 0xf) << 1),
		"to": (to_p & 1) | ((to_z & 0xf) << 1) | ((1 if face_up else 0) << 15),
		"reason": 0,
	})
	sync_visuals(duel)


static func net_rep_send_order(duel, p: int) -> void:
	if not net_rep_active(duel):
		return
	var n: int = pile_count(duel, p, LOC_DECK)
	var packet := PackedByteArray()
	packet.resize(4 + n * 2)
	packet.encode_u16(0, NET_ORDER_KIND)
	packet.encode_u8(2, p & 1)
	packet.encode_u8(3, n)
	for k in n:
		packet.encode_u16(4 + k * 2, raw_id(duel, pile_idx(duel, p, LOC_DECK, k)))
	_net_rep_out(duel, packet)


static func _net_find_pile(duel, p: int, loc: int, cid: int, hint: int, limit := -1) -> int:
	var n: int = pile_count(duel, p, loc) if limit < 0 else mini(limit, pile_count(duel, p, loc))
	if hint >= 0 and hint < n and raw_id(duel, pile_idx(duel, p, loc, hint)) == cid:
		return hint
	var best := -1
	for k in n:
		if raw_id(duel, pile_idx(duel, p, loc, k)) == cid and (best < 0 or absi(k - hint) < absi(best - hint)):
			best = k
	return best


## Lo llama el receptor del motor al leer 0xf0c2/0xf0c3 (en el mismo orden que los comandos del motor).
static func net_rep_receive(duel, packet: PackedByteArray) -> void:
	if packet.size() < 4:
		return
	if is_joey(duel):
		state(duel).get_or_add("net_rep_in", []).append({"pk": packet, "k": int(duel.get("_net_rx_recv"))})
		return
	_net_rep_apply(duel, packet)


## Joey: aplica los paquetes recibidos despues de `done` comandos 0xf041 como mucho (los que iban delante del siguiente comando).
static func net_rep_apply_due(duel, done: int) -> void:
	var inn: Array = state(duel).get("net_rep_in", [])
	while not inn.is_empty() and int(inn[0]["k"]) <= done:
		var ent: Dictionary = inn.pop_front()
		_net_rep_apply(duel, ent["pk"])


## Control-change packet (op 2) that could not be applied yet: retried every idle frame, at most 600 times.
static func _net_ctrl_defer(duel, packet: PackedByteArray) -> void:
	var st: Dictionary = state(duel)
	var n: int = int(st.get("net_ctrl_n", 0))
	# Only Joey drains the queue (net_rep_tick); Core applies packets at once and never retries.
	if not is_joey(duel):
		return
	if n >= 600:
		DnaDebugLog.add("net op%d dropped after retries" % packet.decode_u8(2))
		if packet.decode_u8(2) == 1:
			# Last resort for a Special Summon whose source card never showed up here: put the card on the field by id, so both
			# boards show the monster (the card stays in the pile on this machine).
			var lp: int = packet.decode_u8(6)
			var lf: int = packet.decode_u8(9)
			# BYPASS, named: this mirrors a Special Summon the other machine has ALREADY resolved, so the local board
			# must show it whatever the rules say. A lock refusing here would leave one board short of the other.
			special_summon_by_id(duel, lp, packet.decode_u16(10), -1, -1, (lf & 2) != 0, (lf & 1) != 0, packet.decode_u8(12), true)
		return
	st.get_or_add("net_ctrl_retry", []).append({"pk": packet, "n": n + 1})


static func _net_rep_apply(duel, packet: PackedByteArray) -> void:
	var kind: int = packet.decode_u16(0)
	var joey: bool = is_joey(duel)
	var st = state(duel)
	st["net_apply"] = int(st.get("net_apply", 0)) + 1
	if kind == NET_MOVE_KIND and packet.size() >= 16:
		var op: int = packet.decode_u8(2)
		var fp: int = packet.decode_u8(3) if joey else 1 - packet.decode_u8(3)
		var tp: int = packet.decode_u8(6) if joey else 1 - packet.decode_u8(6)
		var floc: int = packet.decode_u8(4)
		var cid: int = packet.decode_u16(10)
		var at: int = _net_find_pile(duel, fp, floc, cid, packet.decode_u8(5)) if (op < 2 or op == 7) else -1
		if at < 0 and (op < 2 or op == 7) and (floc == LOC_HAND or floc == LOC_DECK):
			# La copia local de una mano/mazo ajeno es una suposicion y puede no tener la carta: se pone su id real en la
			# ranura indicada (el numero de cartas coincide) para que el traslado o la invocacion ocurra igualmente.
			var hn: int = pile_count(duel, fp, floc)
			if hn > 0:
				at = mini(packet.decode_u8(5), hn - 1)
				var hidx: int = int(duel.cards.index_of(cid)) & 0xfff
				if hidx != 0:
					var haddr: int = pile_addr(duel, fp, floc, at)
					duel.m.set_u32(haddr, (duel.m.u32(haddr) & 0xfffff000) | hidx)
					# Diagnostico: la pila local no tenia la carta y se ha sobrescrito una ranura con su id
					# (el recuento no cambia). Si el recuento del mazo se queda igual tras una invocacion
					# especial que roba del mazo, es esta rama.
					DnaDebugLog.note("net op%d fallback p%d loc%d id %d slot %d (missing in local pile)" % [op, fp, floc, cid, at])
		if op == 4:
			# Invocacion Especial por id (fichas, monstruos de Trampa...): sin carta de origen en una pila.
			var fl4: int = packet.decode_u8(9)
			var a4: int = packet.decode_u16(14) if packet.size() >= 18 else 0xffff
			var d4: int = packet.decode_u16(16) if packet.size() >= 18 else 0xffff
			# BYPASS, named: op 4 replays a summon already decided on the other machine (tokens, Trap monsters), not a
			# summon this machine is performing. Same reason as the net_ctrl_defer fallback above.
			special_summon_by_id(duel, fp, cid, -1 if a4 == 0xffff else a4, -1 if d4 == 0xffff else d4, (fl4 & 2) != 0, (fl4 & 1) != 0, packet.decode_u8(12), true)
		elif op == 8:
			# Carta del campo al mazo (spin_zone): se busca por id en la zona indicada o, si no esta, en el resto del campo.
			var z8: int = packet.decode_u8(12)
			var tb8: bool = packet.decode_u8(8) != 0
			if zone_idx(duel, fp, z8) == 0 or raw_id(duel, zone_idx(duel, fp, z8)) != cid:
				z8 = -1
				for zz8 in 11:
					var i8: int = zone_idx(duel, fp, zz8)
					if i8 != 0 and raw_id(duel, i8) == cid:
						z8 = zz8
						break
			if z8 >= 0:
				spin_zone(duel, fp, z8, tb8)
		elif op == 5:
			# Cambio de ATK/DEF del efecto del dueno. kind: 0 temporal, 1 permanente, 2 fijar hasta el EP, 3 fijar.
			var sk: int = packet.decode_u8(9)
			var sz: int = packet.decode_u8(12)
			var sa: int = packet.decode_s16(14)
			var sd: int = packet.decode_s16(16)
			if sk <= 1:
				add_stat_mod(duel, fp, sz, sa, sd, sk == 0)
			else:
				set_stat_val(duel, fp, sz, sa, sd, sk == 2)
		elif op == 24:
			# Once-per-turn marker (kind in [9]: 0 HOPT, 1 OPT, 2 OPD; slot in [12]) written by the machine that ran the effect.
			var ok23: int = packet.decode_u8(9)
			var sl23: int = packet.decode_u8(12)
			if ok23 == 0:
				mark_hopt(duel, fp, cid, sl23)
			elif ok23 == 1:
				mark_opt(duel, fp, cid, sl23)
			else:
				mark_opd(duel, fp, cid)
		elif op == 13 or op == 14:
			# Flag escrito por el efecto del dueno (set_zflag_net / set_pflag_net).
			var fk: int = packet.decode_u16(10)
			if fk >= 0 and fk < NET_FLAG_KEYS.size():
				var fv: int = packet.decode_s16(14)
				var fval: Variant = (fv != 0) if (packet.decode_u8(9) & 1) != 0 else fv
				if (packet.decode_u8(9) & 2) != 0:
					fval = [fv, packet.decode_s16(16)]
				if op == 13:
					var fz: int = packet.decode_u8(12)
					zflags(duel, fp, fz)[NET_FLAG_KEYS[fk]] = fval
					_raw14_mark(duel, fp, fz, NET_FLAG_KEYS[fk])
					if NET_FLAG_KEYS[fk] in ["ojama_token", "cannot_tribute"] and fz < 5 and zone_idx(duel, fp, fz) == 0:
						# The Token's summon command can still be in flight on this machine; keep the flag from the stale-zone sweep.
						var fk_pend: Dictionary = duel.get_meta("pending_token_zones", {})
						fk_pend[fp * 5 + fz] = Time.get_ticks_msec()
						duel.set_meta("pending_token_zones", fk_pend)
				else:
					pflags(duel, fp)[NET_FLAG_KEYS[fk]] = fval
					_raw14_mark(duel, fp, -1, NET_FLAG_KEYS[fk])
					if NET_FLAG_KEYS[fk] == "battle_lo":
						# The attacker's battle record (0xa114c0, low 16 bits) as seen by the defender: players flipped. Without it the defender's
						# window check for a set trap (attack_declare ctx: atk_p, zones, tribute_summoned) reads an empty record and never offers it.
						var bl: int = int(fval) & 0xffff
						bl ^= 3
						duel.m.set_u32(0xa114c0, (duel.m.u32(0xa114c0) & 0xffff0000) | bl)
		elif op == 23:
			# Flag by name (set_pflag_net / set_zflag_net): any key travels, no whitelist entry needed.
			# An echo is a value this machine already holds: the writer ran here, sent it, and the peer sends the
			# same write back in the peer's turn numbering. That copy is dropped, so it cannot overwrite the local
			# value (fg9: the guest's own monster went 1 -> 2 at f=971). A flag this machine does not hold is real
			# information - a trap putting cannot_attack on the opponent's monster, for instance - and is applied.
			var nl23: int = packet.decode_u8(18)
			var vl23: int = packet.decode_u16(19)
			var st23: int = packet.decode_u16(14)  # the sender's own turn number
			if nl23 > 0 and packet.size() >= 22 + nl23 + vl23:
				var k23: String = packet.slice(22, 22 + nl23).get_string_from_utf8()
				var parsed23: Variant = JSON.parse_string(packet.slice(22 + nl23, 22 + nl23 + vl23).get_string_from_utf8())
				if parsed23 is float and float(int(parsed23)) == float(parsed23):
					parsed23 = int(parsed23)
				elif parsed23 is Array:
					# JSON gives every number back as float; effects compare these arrays against int literals.
					var na: Array = []
					for e23 in parsed23:
						na.append(int(e23) if e23 is float and float(int(e23)) == float(e23) else e23)
					parsed23 = na
				if parsed23 != null:
					var holder23: Dictionary = zflags(duel, fp, packet.decode_u8(5)) if packet.decode_u8(4) == 1 else pflags(duel, fp)
					# A key op 13/14 put here a moment ago holds the sender's raw numbering and no translation, so this
					# translated copy must replace it. A key this machine wrote itself is not marked, so its echo is
					# still dropped (fg9: the guest's own monster went 1 -> 2 at f=971).
					var rk23: String = "%d|%d|%s" % [fp & 1, (int(packet.decode_u8(5)) if packet.decode_u8(4) == 1 else -1), k23]
					var raw14: Dictionary = duel.get_meta("net_flag_raw14", {})
					if not holder23.has(k23) or raw14.has(rk23):
						holder23[k23] = _net_flag_turn_norm(duel, k23, parsed23, st23)
						if raw14.has(rk23):
							raw14.erase(rk23)
							duel.set_meta("net_flag_raw14", raw14)
		elif op == 6:
			# Magia/Trampa que se vuelve monstruo: zona de origen en [4], zona del monstruo en [12], stats y tipo en [14..20].
			var tt: int = packet.decode_u8(18) if packet.size() >= 21 else 15
			var ta: int = packet.decode_u8(19) if packet.size() >= 21 else 0
			var tl: int = packet.decode_u8(20) if packet.size() >= 21 else 4
			activate_trap_as_monster(duel, fp, floc, packet.decode_u16(14), packet.decode_u16(16), tt, ta, tl, (packet.decode_u8(9) & 2) != 0)
		elif op == 10:
			# Carta de una zona de Magia/Trampa a una zona de monstruo (monstruos Millennium, Uniones desequipadas).
			# Byte 9: bit 0 = face_up, bit 1 = the position (2 = Defense). A peer built before bit 1 existed leaves
			# it at 0, which reads as Attack - the position this primitive used to hard-code - so the decode stays
			# compatible with every client in the field.
			special_summon_from_st(duel, fp, floc, (packet.decode_u8(9) & 1) != 0, packet.decode_u8(12), (packet.decode_u8(9) & 2) != 0)
		elif op == 11:
			# Bandera entera de una zona: [9] codigo (|0x80 = sumar), [12] zona, [14] valor.
			var fc: int = packet.decode_u8(9)
			zone_flag_int(duel, fp, packet.decode_u8(12), ZONE_FLAG_KEYS[mini(fc & 0x7f, ZONE_FLAG_KEYS.size() - 1)], packet.decode_s16(14), (fc & 0x80) != 0)
		elif op == 12:
			# Equipar desde una zona de monstruo: la carta va a la zona [12] y se vincula al monstruo [5].
			equip_from_monster_zone(duel, fp, floc, packet.decode_u8(12), packet.decode_u8(5))
		elif op == 2:
			# Cambio de control: floc es la zona de origen. Solo se aplica si ahi esta la misma carta.
			var cz: int = floc
			if zone_id(duel, fp, cz) != cid:
				# Un monstruo boca abajo ajeno es una suposicion de esta maquina: se busca por id y, si no, se usa la zona indicada.
				for zc in 5:
					if zone_idx(duel, fp, zc) != 0 and zone_id(duel, fp, zc) == cid:
						cz = zc
						break
			if zone_idx(duel, fp, cz) != 0:
				# Los bonos permanentes del dueno (si el paquete los trae) se ponen en la clave de origen: el estado viaja con el monstruo.
				if packet.size() >= 18:
					var sk2: String = "%d:%d" % [fp, cz]
					var ba: int = packet.decode_s16(14)
					var bd: int = packet.decode_s16(16)
					if ba != 0:
						st["perm_atk"][sk2] = ba
					elif st["perm_atk"].has(sk2):
						st["perm_atk"].erase(sk2)
					if bd != 0:
						st["perm_def"][sk2] = bd
					elif st["perm_def"].has(sk2):
						st["perm_def"].erase(sk2)
				var cc_z: int = change_control(duel, fp, cz, tp, false, packet.decode_u8(12))
				DnaDebugLog.add("ctl op2 applied p%d z%d -> p%d (res %d)" % [fp, cz, tp, cc_z])
				if cc_z < 0:
					_net_ctrl_defer(duel, packet)
			else:
				# The monster is not there yet (the engine's own commands are still being applied): try again on the next frames.
				DnaDebugLog.add("ctl op2 source missing p%d z%d id %d" % [fp, cz, cid])
				# Already on the destination side (this machine moved it itself, or the packet is the echo of its own move): done.
				var on_dest: bool = false
				for dz2 in 5:
					if zone_idx(duel, tp, dz2) != 0 and zone_id(duel, tp, dz2) == cid:
						on_dest = true
						break
				if on_dest:
					# The engine's 0x83 already moved it here: still note the new controller (the engine recomputes it every
					# frame and would hand the monster back) and its permanent bonuses.
					for dz3 in 5:
						if zone_idx(duel, tp, dz3) != 0 and zone_id(duel, tp, dz3) == cid:
							mark_controller(duel, fp, cz, tp, dz3, 0)
							break
				else:
					_net_ctrl_defer(duel, packet)
		elif op == 9:
			# Equipo sobre un monstruo del rival: la carta equipo esta en la zona floc de fp, el monstruo en la zona [5] de tp.
			var tz9: int = packet.decode_u8(12) if packet.size() > 12 else 0
			if zone_idx(duel, fp, floc) != 0 and zone_idx(duel, tp, tz9) != 0:
				if joey:
					link_equip(duel, fp, floc, tp, tz9)
				else:
					# Core: el comando del motor (f54e730) ya llega por 0xf041; aqui solo el estado personalizado.
					# La carta de equipo activada desde la mano llega al rival con el id de relleno de la mano oculta:
					# sin su id real el calculo de ATK/DEF (extra_card_effects, equipos) no encuentra el bonus. Se revela aqui.
					# `cid > 0` dejaba fuera a Blue-Eyes (id 0) y `index_of(...) != 0` no guardaba nada:
					# index_of() nunca devuelve 0, contesta NOT_FOUND. Las dos mitades se arreglan juntas.
					if cid >= 0 and zone_id(duel, fp, floc) != cid and duel.cards.index_of_exact(cid) >= 0:
						var zrev: int = DuelMem.zone(fp, floc)
						duel.m.set_u16(zrev, (duel.m.u16(zrev) & 0xf000) | (duel.cards.index_of(cid) & 0xfff))
					st["equip_links"]["%d:%d" % [fp, floc]] = {"target_p": tp, "target_z": tz9, "card_id": cid, "equip_spell": is_spell(duel, zone_idx(duel, fp, floc))}
				apply_equip_flags(duel, cid, tp, tz9)
		elif op == 17:
			# Turn counter advanced by Pyro Clock of Destiny on the owner's machine.
			if joey:
				duel.m.set_u16(0xa577f8, duel.m.u16(0xa577f8) + 1)
			else:
				duel.m.set_u16(0xa133f0, duel.m.u16(0xa133f0) + 1)
		elif op == 18:
			# Monstruo del rival equipado: sale de la zona de monstruo floc de fp y se coloca boca arriba en la
			# zona de Magia/Trampa [12] de tp (despues llega el op 9 con el enlace de equipo).
			var st11: int = packet.decode_u8(12)
			if zone_idx(duel, fp, floc) != 0 and st11 >= 5 and st11 <= 10 and zone_idx(duel, tp, st11) == 0:
				var tmp11: int = duel.m.local(4)
				duel.m.set_u32(tmp11, zone_entry(duel, fp, floc))
				if joey:
					duel.f570790(fp, floc, 0)
					duel.f5686e0(tp, st11, tmp11, 1)
				else:
					duel.f542c40(fp, floc)
					duel.f5423a0(tp, st11 - 5, tmp11, 1)
				_present(duel, "move", {
					"p": fp,
					"card": cid,
					"from": (fp & 1) | ((floc & 0xf) << 1),
					"to": (tp & 1) | ((st11 & 0xf) << 1) | 0x8000,
					"reason": 0,
				})
		elif op == 3:
			# Intercambio de control: floc y la posicion son las zonas del jugador 0 y del 1 de quien resolvio.
			var za: int = packet.decode_u8(4)
			var zb: int = packet.decode_u8(5)
			if joey:
				swap_control(duel, za, zb)
			else:
				swap_control(duel, zb, za)
		elif op == 16:
			# Cambio de zona por efecto (monstruo <-> zona de Magia/Trampa): zona de origen en [4], destino en [12].
			var tz10: int = packet.decode_u8(12)
			var fl10: int = packet.decode_u8(9)
			net_apply_zone_move(duel, fp, floc, tp, tz10, cid, (fl10 & 1) != 0, (fl10 & 2) != 0)
		elif op == 15:
			# Contador de un efecto del dueno: tipo en [9], zona en [12], delta en [14].
			# An index past the end of the list is a kind this build does not know: an older client must not fall
			# over because a newer one sent it, and it must not silently be applied as the LAST kind either - the
			# old clamp did exactly that, which turns "unknown" into "clock" and puts a counter on a card that has
			# none. The counter is IGNORED instead, and the refusal is printed once so the mismatch is visible.
			var ck15: int = packet.decode_u8(9)
			if ck15 < 0 or ck15 >= COUNTER_KINDS.size():
				if not bool(state(duel).get("counter_kind_unknown_warned", false)):
					state(duel)["counter_kind_unknown_warned"] = true
					print("  COUNTER KIND %d is not in this build's list (%d known): the counter was ignored" % [ck15, COUNTER_KINDS.size()])
			else:
				var cz11: int = packet.decode_u8(12)
				add_counter(duel, fp, cz11, str(COUNTER_KINDS[ck15]), packet.decode_s16(14))
		elif op == 21:
			# Fixed ATK of Maju Garzett / Great Maju Garzett from the owner's machine.
			var gz21: int = packet.decode_u8(12)
			if cid == 2574:
				# Exodia the Legendary Defender: ATK and DEF totals of its Tributes (DEF travels in the second s16).
				if zone_id(duel, fp, gz21) == cid:
					st.get_or_add("exodia_fixed", {})["%d" % zone_idx(duel, fp, gz21)] = {"cid": cid, "atk": packet.decode_s16(14), "def": packet.decode_s16(16)}
				else:
					var ib21e: Array = st.get_or_add("garrzett_inbox", [])
					if ib21e.size() < 8:
						ib21e.append({"p": fp, "cid": cid, "atk": packet.decode_s16(14), "def": packet.decode_s16(16)})
			elif zone_id(duel, fp, gz21) == cid:
				var gf21: Dictionary = st.get_or_add("garrzett_fixed", {})
				gf21["%d" % zone_idx(duel, fp, gz21)] = {"cid": cid, "atk": packet.decode_s16(14)}
			else:
				# This machine does not have the monster there yet: keep the value until it does (taken in modify_post_stats).
				var ib21: Array = st.get_or_add("garrzett_inbox", [])
				if ib21.size() < 8:
					ib21.append({"p": fp, "cid": cid, "atk": packet.decode_s16(14)})
		elif op == 22:
			# Core: a card sent from the field to the Graveyard by a custom effect (send_zone_to_gy).
			var z22: int = floc
			if zone_idx(duel, fp, z22) == 0 or zone_id(duel, fp, z22) != cid:
				z22 = -1
				for zz22 in 11:
					if zone_idx(duel, fp, zz22) != 0 and zone_id(duel, fp, zz22) == cid:
						z22 = zz22
						break
			if z22 >= 0:
				send_zone_to_gy(duel, fp, z22)
		elif op == 19:
			# Battle position / face-up bit of a zone changed by an effect.
			_apply_pos_flags(duel, fp, packet.decode_u8(5), packet.decode_s16(6))
		elif op == 20:
			# Absolute LP after a custom effect.
			set_lp(duel, fp, packet.decode_s32(6))
		elif at < 0 and (op == 0 or op == 1 or op == 7):
			# The source card is not in that pile here yet (the engine's own commands, e.g. the cost, are still being applied).
			DnaDebugLog.add("net op%d source missing p%d loc%d id %d" % [op, fp, floc, cid])
			_net_ctrl_defer(duel, packet)
		elif at >= 0:
			if op == 0:
				move_pile_card(duel, fp, floc, at, tp, packet.decode_u8(7), packet.decode_u8(8) != 0)
			elif op == 7:
				set_st_from_pile(duel, fp, floc, at, tp, (packet.decode_u8(9) & 2) != 0)
			else:
				var fl: int = packet.decode_u8(9)
				# The zone chosen by the resolving machine still holds a card here (e.g. the Level Up! / LV monster that the engine's
				# own command is still sending to the Graveyard): wait for it instead of summoning into another zone, which would
				# leave the two boards with the monster in different zones (later zone-indexed packets then miss it).
				var fz1: int = packet.decode_u8(12)
				if joey and int(st.get("net_ctrl_n", 0)) < 120 and fz1 < 5 and zone_idx(duel, tp, fz1) != 0 and floc != LOC_FUSION:
					DnaDebugLog.add("net op1 zone %d of p%d still occupied, waiting" % [fz1, tp])
					_net_ctrl_defer(duel, packet)
					st["net_apply"] = maxi(0, int(st.get("net_apply", 0)) - 1)
					return
				# La zona que eligio quien resolvio viaja en el paquete: sin ella el rival recalcula con su tablero
				# (que puede ir un comando por detras) y la invocacion cae en otra zona o se pierde.
				var ss_z: int = special_summon_from_pile(duel, fp, floc, at, tp, (fl & 2) != 0, (fl & 1) != 0, packet.decode_u8(12))
				if ss_z < 0:
					DnaDebugLog.add("net op1 summon refused p%d id %d" % [tp, cid])
					_net_ctrl_defer(duel, packet)
	elif kind == NET_ORDER_KIND:
		var p: int = packet.decode_u8(2) if joey else 1 - packet.decode_u8(2)
		var n: int = packet.decode_u8(3)
		var dn: int = pile_count(duel, p, LOC_DECK)
		if n == dn and packet.size() >= 4 + n * 2:
			# La cima es el indice 0 (Core y Joey). Se pasa a la cima cada carta, de la ultima a la primera: las ya
			# movidas quedan delante (indices 0..j-1), asi que se busca solo desde el indice j.
			for j in n:
				var cid: int = packet.decode_u16(4 + (n - 1 - j) * 2)
				var at := -1
				for q in range(j, n):
					if raw_id(duel, pile_idx(duel, p, LOC_DECK, q)) == cid:
						at = q
						break
				if at < 0:
					DnaDebugLog.add("net order p%d card %d missing after %d (local deck differs)" % [p, cid, j])
					break
				move_pile_card(duel, p, LOC_DECK, at, p, LOC_DECK, false, true)
		else:
			# Diagnostico: el orden se descarta entero cuando el recuento no coincide, y desde ahi los dos
			# mazos pueden quedar en ordenes distintos (robo distinto mas adelante).
			DnaDebugLog.add("net order p%d dropped n=%d local=%d size=%d" % [p, n, dn, packet.size()])
	st["net_apply"] = maxi(0, int(st.get("net_apply", 0)) - 1)
	sync_visuals(duel)


# --- Peticion de eleccion al rival (0xf0c4) -----------------------------------------------------------------------
# Una eleccion del rival durante un efecto que resuelve esta maquina: se envia (secuencia, texto, modo, opciones); la otra
# maquina muestra la pregunta a su jugador y contesta con 0xf0c0 (secuencia, respuesta, valor). Mientras tanto el que resuelve
# espera con el motor detenido (net_wait_tick); sin respuesta en NET_REQUEST_TIMEOUT_MS, o si el rival se desconecta, se aplica
# la respuesta automatica (como si no hubiera pantalla).
# --- Mano real del rival (0xf0c5 peticion, 0xf0c6 respuesta) -------------------------------------------------------
# Cada maquina solo conoce su propia mano: la copia de la mano del rival es una suposicion. Antes de un efecto que mira la
# mano del rival, la maquina que resuelve pide a la otra los ids reales de esa mano, reescribe su copia local con ellos y
# sigue. Asi la lista que se muestra es la mano real y lo que se elige se mueve por id (0xf0c2 lleva el id real).
const NET_HANDREQ_KIND := 0xf0c5
const NET_HANDRESP_KIND := 0xf0c6
const NET_HAND_TIMEOUT_MS := 10000
## Efectos que miran la mano del rival: se resuelven despues de recibir su mano real.
const HAND_REVEAL_IDS := [2858, 2928, 3003, 3117, 2727, 2516, 2551, 2665, 2906, 2527, 2550]


static func net_sync_hand(duel, hp: int, then: Callable) -> void:
	hp &= 1
	var t: Object = _net_transport(duel)
	if t == null or not net_remote_owner(duel, hp):
		then.call()
		return
	var st = state(duel)
	var seq: int = _net_next_seq(duel)
	var packet := PackedByteArray()
	packet.resize(4)
	packet.encode_u16(0, NET_HANDREQ_KIND)
	packet.encode_u8(2, hp)
	packet.encode_u8(3, seq & 0xff)
	st.get_or_add("net_hand_wait", []).append({"seq": seq & 0xff, "hp": hp, "then": then, "t0": Time.get_ticks_msec()})
	t.send(packet)


static func net_hand_receive(duel, packet: PackedByteArray) -> void:
	var st = state(duel)
	if packet.size() < 4:
		return
	if packet.decode_u16(0) == NET_HANDREQ_KIND:
		st.get_or_add("net_hand_req_in", []).append({"p": packet.decode_u8(2), "seq": packet.decode_u8(3)})
	elif packet.size() >= 5:
		var n: int = packet.decode_u8(4)
		var ids: Array = []
		for k in n:
			if 5 + k * 2 + 2 <= packet.size():
				ids.append(packet.decode_u16(5 + k * 2))
		st.get_or_add("net_hand_resp", {})[packet.decode_u8(3)] = ids


## Desde net_wait_tick: contesta las peticiones de mano (con el motor en reposo y los paquetes recibidos ya aplicados) y
## aplica las respuestas. true mientras se espera una respuesta propia.
static func net_hand_tick(duel) -> bool:
	var st = state(duel)
	var reqs: Array = st.get("net_hand_req_in", [])
	if not reqs.is_empty():
		var joey: bool = is_joey(duel)
		var idle: bool = _net_joey_idle(duel) if joey else (duel is Duel and duel._core_net_queue_idle())
		if idle and (st.get("net_rep_in", []) as Array).is_empty():
			var t: Object = _net_transport(duel)
			while not reqs.is_empty():
				var rq: Dictionary = reqs.pop_front()
				var p: int = int(rq["p"]) if joey else 1 - int(rq["p"])
				var n: int = mini(pile_count(duel, p, LOC_HAND), 255)
				var out := PackedByteArray()
				out.resize(5 + n * 2)
				out.encode_u16(0, NET_HANDRESP_KIND)
				out.encode_u8(2, p)
				out.encode_u8(3, int(rq["seq"]))
				out.encode_u8(4, n)
				for k in n:
					out.encode_u16(5 + k * 2, raw_id(duel, pile_idx(duel, p, LOC_HAND, k)))
				if t != null:
					t.send(out)
	var waits: Array = st.get("net_hand_wait", [])
	if waits.is_empty():
		return false
	var head: Dictionary = waits[0]
	var resp: Dictionary = st.get_or_add("net_hand_resp", {})
	var seq: int = int(head["seq"])
	if not resp.has(seq):
		var tr: Object = _net_transport(duel)
		var dead: bool = tr == null or bool(tr.get("terminated"))
		if not dead and Time.get_ticks_msec() - int(head["t0"]) < NET_HAND_TIMEOUT_MS:
			return true
		waits.pop_front()
		(head["then"] as Callable).call()
		return true
	var ids: Array = resp[seq]
	resp.erase(seq)
	waits.pop_front()
	_relabel_hand(duel, int(head["hp"]), ids)
	(head["then"] as Callable).call()
	return true


## Pone en la copia local de la mano de `hp` los ids reales (solo si el numero de cartas coincide).
static func _relabel_hand(duel, hp: int, ids: Array) -> void:
	hp &= 1
	if ids.size() != pile_count(duel, hp, LOC_HAND):
		return
	for k in ids.size():
		var idx: int = int(duel.cards.index_of(int(ids[k]))) & 0xfff
		if idx == 0:
			continue
		var addr: int = pile_addr(duel, hp, LOC_HAND, k)
		duel.m.set_u32(addr, (duel.m.u32(addr) & 0xfffff000) | idx)


const NET_REQUEST_KIND := 0xf0c4
const NET_REQUEST_TIMEOUT_MS := 90000
const _NET_MODES := ["", "name", "type", "list"]


static func net_send_request(duel, seq: int, text: String, extra: Dictionary) -> bool:
	var t: Object = _net_transport(duel)
	if t == null:
		return false
	var mode_i: int = _NET_MODES.find(str(extra.get("declare_mode", "")))
	var opts: Array = extra.get("declare_options", []) if mode_i == 3 else []
	var tb: PackedByteArray = text.to_utf8_buffer()
	var packet := PackedByteArray()
	packet.resize(8)
	packet.encode_u16(0, NET_REQUEST_KIND)
	packet.encode_u16(2, seq & 0xffff)
	packet.encode_u8(4, maxi(mode_i, 0))
	packet.encode_u8(5, mini(opts.size(), 255))
	packet.encode_u16(6, tb.size())
	packet.append_array(tb)
	for k in mini(opts.size(), 255):
		var ob: PackedByteArray = str(opts[k]).to_utf8_buffer()
		var head := PackedByteArray()
		head.resize(2)
		head.encode_u16(0, ob.size())
		packet.append_array(head)
		packet.append_array(ob)
	# Optional trailer after the last option: 0x01 = the list may be declined (Cancel). Only appended when set, so a request that
	# is not cancelable is byte-identical to the old format, and an old receiver (which stops after the options) ignores it.
	if mode_i == 3 and bool(extra.get("declare_cancel", false)):
		packet.append(1)
	return bool(t.send(packet))


## COMANDO "resuelve tu carta destruida" (2870, 2903, 3141). Viaja como 0xf0c4 para que un cliente actual lo siga
## leyendo como una peticion normal: el comando solo ANADE bytes al final, despues del byte opcional de cancelar, y un
## receptor viejo deja de leer ahi. El marcador 0xC4 no se puede confundir con el 0x01 de "se puede cancelar".
##   +0 0xC4 marcador, +1 version, +2 dueno (0/1 en el marco del emisor), +3..4 id de carta, +5 by_battle, +6 zona (0xff = no se sabe)
const NET_DESTROY_CMD_MARKER := 0xC4
const NET_DESTROY_CMD_VERSION := 1
const NET_DESTROY_CMD_BYTES := 7


static func net_send_destroy_resolve(duel, p: int, cid: int, by_battle: bool, z := -1) -> bool:
	var t: Object = _net_transport(duel)
	if t == null:
		return false
	var tb: PackedByteArray = effect_prompt(duel, cid).to_utf8_buffer()
	var packet := PackedByteArray()
	packet.resize(8)
	packet.encode_u16(0, NET_REQUEST_KIND)
	# Sin secuencia: el comando no lleva respuesta, asi que no hay nada que emparejar en net_wait. Modo vacio y sin
	# opciones es lo que un receptor viejo entiende: un si/no con este texto, y los bytes de mas los ignora.
	packet.encode_u16(2, 0)
	packet.encode_u8(4, 0)
	packet.encode_u8(5, 0)
	packet.encode_u16(6, tb.size())
	packet.append_array(tb)
	var tr := PackedByteArray()
	tr.resize(NET_DESTROY_CMD_BYTES)
	tr[0] = NET_DESTROY_CMD_MARKER
	tr[1] = NET_DESTROY_CMD_VERSION
	tr[2] = p & 1
	tr.encode_u16(3, cid & 0xffff)   # same little-endian layout the header uses (decode_u16 reads it back)
	tr[5] = 1 if by_battle else 0
	tr[6] = z if z >= 0 and z <= 254 else 0xff
	packet.append_array(tr)
	return bool(t.send(packet))


static func net_req_receive(duel, packet: PackedByteArray) -> void:
	if packet.size() < 8:
		return
	var q: Array = state(duel).get_or_add("net_req_in", [])
	var seq: int = packet.decode_u16(2)
	var mode_i: int = packet.decode_u8(4)
	var n: int = packet.decode_u8(5)
	var tl: int = packet.decode_u16(6)
	var at: int = 8
	var text: String = packet.slice(at, at + tl).get_string_from_utf8()
	at += tl
	var opts: Array = []
	for k in n:
		if at + 2 > packet.size():
			break
		var ol: int = packet.decode_u16(at)
		at += 2
		opts.append(packet.slice(at, at + ol).get_string_from_utf8())
		at += ol
	# Trailer byte absent (old sender) = not cancelable, today's behaviour.
	var cancelable: bool = mode_i == 3 and at < packet.size() and packet.decode_u8(at) == 1
	if cancelable:
		at += 1
	# Comando "resuelve tu carta destruida": los bytes de mas que un receptor viejo ignora. Una peticion vieja (o
	# normal) no lleva marcador, asi que no hay comando y todo sigue exactamente como antes.
	var cmd: Dictionary = {}
	if at + NET_DESTROY_CMD_BYTES <= packet.size() and packet.decode_u8(at) == NET_DESTROY_CMD_MARKER and packet.decode_u8(at + 1) == NET_DESTROY_CMD_VERSION:
		cmd = {"owner": packet.decode_u8(at + 2), "cid": packet.decode_u16(at + 3), "by_battle": packet.decode_u8(at + 5) == 1, "z": packet.decode_u8(at + 6)}
	q.append({"seq": seq, "mode": _NET_MODES[clampi(mode_i, 0, 3)], "text": text, "opts": opts, "cancel": cancelable, "cmd": cmd})


## Muestra al jugador local la peticion del rival cuando su pantalla esta libre y contesta con 0xf0c0.
static func net_req_tick(duel) -> void:
	var st = state(duel)
	var q: Array = st.get("net_req_in", [])
	if q.is_empty() or bool(st.get("net_req_busy", false)):
		return
	var joey: bool = is_joey(duel)
	if joey:
		if not _net_joey_idle(duel):
			return
	elif not (duel is Duel) or not duel.dialog_open.is_empty() or not duel.list_open.is_empty() or not duel._core_net_queue_idle():
		return
	var req: Dictionary = q.pop_front()
	# COMANDO "resuelve tu carta destruida": no se contesta nada. Lo ejecuta esta maquina como su propia eleccion y
	# sus movimientos viajan por 0xf0c2/0xf0c3 como cualquier otro movimiento suyo.
	var cmd: Dictionary = req.get("cmd", {})
	if not cmd.is_empty():
		_net_run_destroy_cmd(duel, cmd)
		return
	var seq: int = int(req["seq"])
	var holder: Array = [-1]
	var extra := {}
	if str(req["mode"]) != "":
		extra = {"declare_mode": str(req["mode"]), "declare_holder": holder}
		if str(req["mode"]) == "list":
			extra["declare_options"] = req["opts"]
			extra["declare_cancel"] = bool(req.get("cancel", false))
	st["net_req_busy"] = true
	var done := func(answer: int) -> void:
		st["net_req_busy"] = false
		net_send_pick(duel, seq, answer, int(holder[0]))
	var yes := func() -> void:
		done.call(1)
	var no := func() -> void:
		done.call(0)
	if net_test_hook.is_valid():
		var ans: Dictionary = net_test_hook.call("opt", str(req["text"]), extra)
		if str(req["mode"]) != "" and ans.has("val"):
			holder[0] = int(ans["val"])
		done.call(1 if bool(ans.get("yes", false)) else 0)
		return
	var local_p: int = int(duel.get("net_local_player")) if joey and duel.get("net_local_player") != null else 0
	if not _ask_optional_ui(duel, local_p, str(req["text"]), yes, no, extra, true):
		done.call(-1)


## Ejecuta el comando en la maquina del dueno. El byte `owner` viaja en el marco del emisor (0 = el, 1 = su rival),
## asi que aqui tiene que ser el jugador local: Core se ve siempre como p0 y Joey usa indices absolutos.
## La clave de dedupe (dueno + carta + zona + turno) descarta un paquete repetido o reenviado, que es tambien el que
## llegaria despues de que la ventana de respuesta se cerrase.
static func _net_run_destroy_cmd(duel, cmd: Dictionary) -> void:
	var owner: int = int(cmd.get("owner", -1)) & 1
	var cid: int = int(cmd.get("cid", 0))
	var by_battle: bool = bool(cmd.get("by_battle", false))
	var z: int = int(cmd.get("z", 0xff))
	var local_p: int = 0
	if is_joey(duel) and duel.get("net_local_player") != null:
		local_p = int(duel.get("net_local_player")) & 1
	var owner_here: int = owner if is_joey(duel) else 1 - owner
	if owner_here != local_p:
		print("  !! NET DESTROY CMD owner=%d (sender frame) is p%d here, local player is p%d: dropped" % [owner, owner_here, local_p])
		return
	var key: String = "%d:%d:%d:%d" % [owner_here, cid, z, turn_number(duel)]
	var seen: Dictionary = state(duel).get_or_add("net_destroy_cmd_done", {})
	if seen.has(key):
		print("  NET DESTROY CMD duplicate dropped key=%s" % key)
		return
	seen[key] = true
	# opp_effect IS false ON PURPOSE, AND IT IS CORRECT FOR THIS COMMAND'S ONLY SENDER (checked 2026-12-27).
	# The command is sent from ask_optional (:6769) and only when by_battle is true (:6768): it relays the OWNER's
	# optional prompt for their own destroyed card, not the destruction itself. An effect destruction never comes
	# through here - destroy_zone destroys through the engine primitive (f54de00, Joey f577880) and sends no net op,
	# so the port computes opp_effect on the machine that resolved the effect, where effect_source_p is live.
	# IF AN EFFECT-DESTROY RELAY IS EVER WRITTEN, IT HAS TO CARRY THE ANSWER. Byte 5 of the 7-byte trailer is two
	# bits: bit 0 by_battle, bit 1 opp_effect. A v1 peer sends 0 or 1, so the new bit reads clear and behaviour is
	# unchanged; a new receiver reading an old peer gets false, which is also today's behaviour. A ready patch for
	# that day: /downloads/destroy_opp_effect_bit-fc802ab4.patch (md5 fc802ab403bb27c3b0e2b6246e8c7e30), not landed
	# because a protocol change with no cell that can fail is a change nobody measures.
	CustomCardEffects.on_destroyed(duel, owner_here, cid, by_battle, false, -1, -1, {}, true)


static func net_scope_end(duel) -> void:
	var st = state(duel)
	st["net_scope"] = maxi(0, int(st.get("net_scope", 0)) - 1)


static func _net_next_seq(duel) -> int:
	var st = state(duel)
	var n: int = int(st.get("net_seq", 0)) + 1
	st["net_seq"] = n
	return n & 0xffff


static func _net_holder_val(holder: Variant) -> int:
	if holder is Array and (holder as Array).size() > 0:
		return int((holder as Array)[0])
	return 0


static func net_send_pick(duel, seq: int, answer: int, val: int) -> void:
	var t: Object = _net_transport(duel)
	if t == null:
		return
	var packet := PackedByteArray()
	packet.resize(12)
	packet.encode_u16(0, NET_PICK_KIND)
	packet.encode_u16(2, seq & 0xffff)
	packet.encode_s32(4, answer)
	packet.encode_s32(8, val)
	t.send(packet)


## Guarda una respuesta del rival leida por el motor (transportes sin take_custom).
static func net_stash(duel, packet: PackedByteArray) -> void:
	if packet.size() < 12:
		return
	var inbox: Dictionary = state(duel).get_or_add("net_inbox", {})
	inbox[int(packet.decode_u16(2))] = [packet.decode_s32(4), packet.decode_s32(8)]


static func _net_register(duel, entry: Dictionary) -> void:
	var waits: Array = state(duel).get_or_add("net_wait", [])
	waits.append(entry)


static func net_wait_pending(duel) -> bool:
	return not (state(duel).get("net_wait", []) as Array).is_empty() or not (state(duel).get("net_hand_wait", []) as Array).is_empty() or not (state(duel).get("net_hand_acts", []) as Array).is_empty()


## Lo llama el bucle de cada motor en red: true mientras se espera la eleccion del rival (el duelo no avanza).
static func net_wait_tick(duel) -> bool:
	net_rep_tick(duel)
	net_req_tick(duel)
	if net_hand_tick(duel):
		return true
	var st = state(duel)
	var waits: Array = st.get("net_wait", [])
	if waits.is_empty():
		return false
	var head: Dictionary = waits[0]
	var seq: int = int(head["seq"])
	var t: Object = _net_transport(duel)
	var got: Array = []
	if t != null and t.has_method("take_custom"):
		got = t.take_custom(seq)
	else:
		if is_joey(duel):
			duel.f5bd2d0()
		else:
			duel.f53eda0()
		var inbox: Dictionary = st.get_or_add("net_inbox", {})
		if inbox.has(seq):
			got = inbox[seq]
			inbox.erase(seq)
	var timed_out := false
	if got.is_empty():
		var dead := true
		if t != null:
			# A transport that does not carry `terminated` must not crash the tick. bool(null) raises
			# "Invalid call. Nonexistent 'bool' constructor", the function aborts, and the engine reads the
			# null return as "not waiting" and advances past a question that is still pending.
			# THE PROPERTY IS READ ONCE AND NULL-TESTED because this engine's Object.get takes ONE argument:
			# the Dictionary form t.get(key, default) does not exist here and parses as "Too many arguments
			# for get() call. Expected at most 1 but received 2", after which 32 "Failed to compile depended
			# scripts" errors cascade out of duel_base/duel_decl/duel_prims/duel_port_a-c. That was ONE bad
			# call in ONE file, not thirty-two problems (measured 2026-12-25).
			# THIS IS A BEHAVIOUR FIX, NOT ONLY A LOG FIX. The frame the abort skips is the frame the peer's
			# answer would have arrived on. Measured on zz_joey_net_net_wait_tick_witness.json, same fixture
			# both ways: one abort before, zero after; the chain pointer 0xa55c80 reads 1 with the guard and
			# 0 without at frame 17; the final board, the 24 packets and every claim are identical either way.
			var term: Variant = t.get("terminated")
			dead = term != null and bool(term)
			# The disconnect window (Lan.in_grace) still counts the rival as coming back: no auto answer until it ends.
			if dead and t.has_method("in_grace") and bool(t.call("in_grace")):
				return true
		var waited: int = Time.get_ticks_msec() - int(head.get("t0", Time.get_ticks_msec()))
		if not dead and waited < NET_REQUEST_TIMEOUT_MS:
			return true
		timed_out = true
		got = [-1, 0]
	waits.pop_front()
	var ans: int = int(got[0])
	var val: int = int(got[1])
	if str(head["kind"]) == "pile":
		(head["cb"] as Callable).call(val if ans >= 0 else -1)
		return true
	var extra: Dictionary = head["extra"]
	var holder: Variant = extra.get("declare_holder", null)
	if holder is Array and ans >= 0:
		(holder as Array)[0] = val
	var yes_cb: Callable = head["yes"]
	var no_cb: Callable = head["no"]
	# SILENCE IS NOT CONSENT (measured 2026-12-24, card 2612 Millennium Seeker). This used to read `ans < 0` as YES
	# for every ask without a declare_mode, and ans is -1 both on a timeout (net_wait_tick's got=[-1,0]) and when the
	# peer closes the window without choosing. Measured on 2612: a peer that never answered had its own optional
	# resolved IN ITS FAVOUR - it took a 4000-ATK monster to hand - while the player who activated the card got
	# nothing; offline the same board gives that monster to the activating player. An optional now consents only on
	# an explicit yes, so a timeout and a close both decline, which is the answer that gives the absent party
	# nothing. Lists and declares are unaffected: for a list, both branches lead to closed_without_pick (a mandatory
	# pick re-asks), and a declare already declined through no_cb.
	if ans == 1:
		if yes_cb.is_valid():
			yes_cb.call()
	elif no_cb.is_valid():
		no_cb.call()
	return true


## "Declara 1 nombre de carta" (mode "name") o "declara 1 tipo" (mode "type": 0 monstruo, 1 magia,
## 2 trampa). Al jugador local se le abre la pantalla de eleccion (card_name_picker.gd); on_pick recibe
## el id de carta (o el tipo), o -1 si cerro sin elegir. Devuelve false si no se puede preguntar
## (CPU, red, repeticion, sin pantalla): quien llama aplica entonces su eleccion automatica, por
## ejemplo llamando on_pick(-1).
static func ask_declare(duel, p: int, title: String, mode: String, on_pick: Callable) -> bool:
	on_pick = _own_cbn(duel, on_pick)
	var holder: Array = [-1]
	var yes := func() -> void:
		on_pick.call(int(holder[0]))
	var no := func() -> void:
		on_pick.call(-1)
	return ask_or_queue(duel, p, func() -> bool: return ask_optional(duel, p, title, yes, no, {"declare_mode": mode, "declare_holder": holder}))


## Eleccion automatica para declarar un nombre de la propia mano/Deck (CPU, red, o cerrar la pantalla):
## el id mas repetido en el Deck de `p` (empate: el menor id). 0 si no hay Deck.
static func auto_declare_deck(duel, p: int) -> int:
	var counts := {}
	for i in pile_count(duel, p & 1, LOC_DECK):
		var rid := raw_id(duel, pile_idx(duel, p & 1, LOC_DECK, i))
		counts[rid] = int(counts.get(rid, 0)) + 1
	var best := 0
	var best_n := 0
	for k in counts:
		var n := int(counts[k])
		if n > best_n or (n == best_n and int(k) < best):
			best = int(k)
			best_n = n
	return best


## Efecto "puedes" sin pila de eleccion: al jugador local se le pregunta Si/No; en los demas
## casos (CPU, online, repeticion, headless) se ejecuta solo, como antes.
static func optional_effect(duel, p: int, cid: int, body: Callable, extra := {}) -> void:
	if not ask_or_queue(duel, p, func() -> bool: return ask_optional(duel, p, effect_prompt(duel, cid), body, Callable(), extra)):
		body.call()


## "Puedes Invocar Especialmente..." de una carta DESTRUIDA (2870, 2903, 3141). La pregunta espera a que la carta
## llegue al cementerio de su dueno porque el move zona->GY que la propia destruccion encola se llevaria al monstruo
## que la respuesta invoca.
## En la maquina del dueno esa espera es la correcta y no cambia. En la maquina que RESUELVE una carta del rival la
## espera no puede terminar nunca: el move zona->GY lo hace la maquina del dueno y aqui la carta no llega al GY
## (medido: la espera se agota a los 240 ticks y la pregunta se pierde; desviarla movio requests 0 -> 2). Asi que
## aqui la pregunta se hace ya y viaja como comando al dueno, que la contesta en su pantalla y replica sus movimientos.
static func destroyed_optional(duel, p: int, cid: int, by_battle: bool, body: Callable) -> void:
	var meta := {"destroyed_card": {"cid": cid, "by_battle": by_battle, "z": find_zone_of_id(duel, p & 1, cid, true)}}
	if net_remote_owner(duel, p):
		optional_effect(duel, p, cid, body, meta)
		return
	defer_until_grave(duel, p, cid, func() -> void: optional_effect(duel, p, cid, body, meta))


## Igual, con un texto propio.
static func optional_text(duel, p: int, text: String, body: Callable) -> void:
	if not ask_or_queue(duel, p, func() -> bool: return ask_optional(duel, p, text, body)):
		body.call()


## El jugador local elige UNA entre varias cartas (Si = esta, No = la siguiente; la ultima se toma
## sola). `tokens` es lo que recibe on_pick (indice de pila, zona...); `labels`, el texto de cada una.
## Devuelve false si no se puede preguntar (menos de 2 opciones, CPU, red, repeticion, Joey de demo
## o sin pantalla): quien llama aplica entonces la eleccion automatica de siempre.
## Monster Type ids (the `ctype` values) and their names, for "declare 1 Monster Type" effects.
const RACE_IDS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]


static func race_label(rid: int) -> String:
	var names: Dictionary = {
		1: ["تنين", "Dragón", "Dragon"], 2: ["زومبي", "Zombi", "Zombie"], 3: ["شيطان", "Demonio", "Fiend"], 4: ["نار", "Piro", "Pyro"],
		5: ["ثعبان البحر", "Serpiente Marina", "Sea Serpent"], 6: ["صخر", "Roca", "Rock"], 7: ["آلة", "Máquina", "Machine"], 8: ["سمك", "Pez", "Fish"],
		9: ["ديناصور", "Dinosaurio", "Dinosaur"], 10: ["حشرة", "Insecto", "Insect"], 11: ["وحش", "Bestia", "Beast"], 12: ["محارب وحش", "Bestia Guerrero", "Beast-Warrior"],
		13: ["نبات", "Planta", "Plant"], 14: ["مائي", "Aqua", "Aqua"], 15: ["محارب", "Guerrero", "Warrior"], 16: ["وحش مجنح", "Bestia Alada", "Winged Beast"],
		17: ["جنية", "Hada", "Fairy"], 18: ["ساحر", "Lanzador de Conjuros", "Spellcaster"], 19: ["رعد", "Trueno", "Thunder"], 20: ["زاحف", "Reptil", "Reptile"]}
	var e: Array = names.get(rid, ["?", "?", "?"])
	return lang_text(str(e[0]), str(e[1]), str(e[2]))


## "Declare 1 Monster Type": the player picks from the type list. Returns false when it cannot be asked (CPU, replay, headless):
## the caller then applies its automatic choice. `on_pick` gets the type id.
static func ask_declare_race(duel, p: int, title: String, on_pick: Callable) -> bool:
	on_pick = _own_cbn(duel, on_pick)
	var labels: Array = []
	var tokens: Array = []
	for rid in RACE_IDS:
		labels.append(race_label(int(rid)))
		tokens.append(int(rid))
	return ask_or_queue(duel, p, func() -> bool: return ask_pick(duel, p, title, labels, tokens, on_pick))


## True when this pick belongs to the offline CPU seat: player 1, not hot-seat, no network role. Such a seat is
## never SHOWN a list - _ask_optional_ui declines to draw a question for it (local_side_ok is false for p1 without
## hot_seat, so ask_optional returns false without asking) - so ask_pick has to answer the pick itself or the effect
## that asked is dropped. Never true for p0, and never true for hot_seat, where the pick is a human's.
static func _cpu_seat_answers_pick(duel, p: int) -> bool:
	# THE JOEY ROUTE ANSWERS BY CAPABILITY, NOT BY CLASS (2026-12-31). The `duel is Duel` test below excluded the whole
	# adapter route by type, so on Joey this returned false for EVERY seat: ask_pick fell through to ask_optional, that
	# declined, and a mandatory pick was dropped with no window and no queue - a card in Joey's mode stopped at its own
	# question (1081 Painful Choice: marks applied, split never ran).
	# THE LOCAL SEAT LIVES ON THE PRESENTATION OWNER, NOT ON THE OBJECT THE HARNESS CALLS `duel`. Measured 2026-12-31
	# with a probe on zz_jn_off_1081_marks --game=joey: `duel` is the raw port-chain engine (class RefCounted, no
	# local_native_player, no hot_seat, net_local_player 0), while `recording_owner` holds the presentation adapter and
	# that object is what _ui_owner hands the pump. So the local seat and hot_seat are read off the owner when there is
	# one, and off the duel otherwise. int(null) == 0 would silently compare every seat against player 0, which is the
	# mistake this comment exists to stop.
	if is_joey(duel):
		var own = duel.get("recording_owner")
		var ow = own.get_ref() if own is WeakRef else own
		var loc_p: int = -1
		var hot: bool = bool(duel.get("hot_seat")) if duel.get("hot_seat") != null else false
		if ow != null:
			if ow.get("local_native_player") != null:
				loc_p = int(ow.get("local_native_player"))
			if ow.get("hot_seat") != null:
				hot = bool(ow.get("hot_seat"))
		if loc_p < 0 and duel.get("net_local_player") != null:
			loc_p = int(duel.get("net_local_player"))
		if hot:
			return false
		if loc_p >= 0 and (p & 1) == loc_p:
			return false
		return net_role(duel, p) == ""
	if not (duel is Duel):
		return false
	if (p & 1) == 0 or bool(duel.hot_seat):
		return false
	return net_role(duel, p) == ""


## CAPABILITY MARKER for the harness's pN.pick_callbacks reader (2026-12-15). The counter itself only exists once a
## pick callback has run, so a reader cannot tell "this game counts callbacks" from "no callback ran" by looking at
## state["pick_cb"] alone. This constant is the capability: a harness on an older game refuses the key instead of
## reading 0, which would turn the absence of an instrument into a measurement.
const PICK_CB_VERSION := 1

static func ask_pick(duel, p: int, title: String, labels: Array, tokens: Array, on_pick: Callable, _k := 0, cancel_none := false, groups: Array = [], ask_single := false) -> bool:
	# `ask_single` is kept only so the 58 call sites that pass it positionally keep compiling; since 2026-12-20 the
	# candidate count no longer decides whether he is asked, so it changes nothing.
	on_pick = _src_cbn(duel, _own_cbn(duel, on_pick))
	# A PICK CALLBACK THAT RAN IS A MEASUREMENT, and until now nothing counted it (parent 2026-12-15). A cell that
	# presses the screen and checks only that the window opened and a press was issued reads PASS while the pick
	# answered nothing. This counts every on_pick the helper actually INVOKES, whichever route invoked it (a row the
	# player clicked, the single-candidate auto-resolve, the CPU-seat fallback), so a cell can claim that its press
	# landed on something. Key: pN.pick_callbacks in the harness. It counts invocations, not effects: a callback that
	# runs and finds nothing to do still counts, which is the honest reading of 'the click answered'.
	var _cb_inner: Callable = on_pick
	on_pick = func(_cbtok: Variant) -> void:
		state(duel)["pick_cb"] = int(state(duel).get("pick_cb", 0)) + 1
		_cb_inner.call(_cbtok)
	if labels.size() != tokens.size() or labels.is_empty():
		return false
	# ONE LEGAL OPTION IS STILL A QUESTION (2026-12-20, his rule: «اي بطاقة ليها سؤال تسال مش تنفذ من نفسها» and
	# «حتى لو ما فيش الا اختيار واحد بس يسالني برده»). This used to return false for a single label, so the caller
	# ran its automatic branch and the window was never drawn - the count decided whether he was asked, and with one
	# target it decided no. The count no longer decides: a one-row list is the question, and only a seat with nobody
	# behind it (CPU, net, replay, headless) declines, further down through ask_optional -> _ask_optional_ui.
	# `ask_single` is accepted and IGNORED for call-site compatibility; it has no effect any more.
	if labels.size() == 1 and cancel_none:
		# cancel_none stays a separate optional confirmation with a real decline path.
		var only_yes := func() -> void:
			on_pick.call(tokens[0])
		return ask_optional(duel, p, "%s\n%s" % [title, str(labels[0])], only_yes, Callable(), {})
	# A seat that is not the human in front of the screen is never shown this list: ask_optional declines to draw a
	# question for it, so the pick has to be answered here or the effect that asked is dropped with nothing to do.
	# MEASURED 2026-12-10, CPU-owned Fiend Comedian (2774): activation, chain closed, then no toss, no mill, no banish,
	# deck 36 and grave 1 unchanged - the card resolved to nothing. Row 0 is that seat's policy everywhere else (it
	# takes the first legal option and does not evaluate), so the same rule applies to a pick. The consequence to keep
	# in mind: a CPU coin toss always calls the same face, so it is right or wrong by the coin and never by choice.
	# Unreachable for p0 and for hot_seat, where the pick is a human's and is asked as before.
	if _cpu_seat_answers_pick(duel, p):
		on_pick.call(tokens[0])
		return true
	# Pantalla de lista tocable (card_name_picker.gd, modo "list"): el jugador toca la carta que quiere.
	# Cerrar sin elegir = la primera (la eleccion automatica de siempre).
	var holder: Array = [-1]
	# MANDATORY SELECTION vs OPTIONAL EFFECT - do not tidy these into one behaviour.
	# A window that closes WITHOUT a row selected does not take tokens[0] any more (that was "the automatic choice
	# as always", the thing the player complained about): the question is queued and reopens when the screen is
	# free, so the resolution waits for the player's own choice, exactly as the real game forces a selection.
	# ask_optional is deliberately the opposite: closing a yes/no IS the decline, and that stays.
	# The same holds when the answer comes back Yes with no row in the holder (the engine can answer the dialog
	# before any row was clicked): clamping -1 to row 0 was the automatic pick wearing the player's consent, so a
	# Yes with no selection is treated exactly like a close.
	var closed_without_pick := func() -> void:
		if cancel_none:
			return # optional pick: closing picks nothing and the effect does not happen
		ask_or_queue(duel, p, func() -> bool: return ask_pick(duel, p, title, labels, tokens, on_pick, _k, cancel_none, groups, ask_single))
	var yes := func() -> void:
		var hv: int = int(holder[0])
		if hv < 0 or hv >= tokens.size():
			closed_without_pick.call()
			return
		on_pick.call(tokens[hv])
	var no := closed_without_pick
	return ask_optional(duel, p, title, yes, no, _list_extra(holder, labels, cancel_none, groups))


## One location repeated once per option: the shape ask_pick takes for a list that comes from a single pile.
static func _same_group(n: int, key: String) -> Array:
	var out: Array = []
	if key != "":
		for _i in n:
			out.append(key)
	return out


## The dialog payload for a tappable list. `groups` is one location per option (see pile_group_key); it is
## passed on only when it lines up with the labels, because a picker that draws a card under the wrong location
## is worse than one that draws no locations at all. Empty groups keep the flat list older callers expect.
static func _list_extra(holder: Array, labels: Array, cancel_none: bool, groups: Array) -> Dictionary:
	var extra := {"declare_mode": "list", "declare_holder": holder, "declare_options": labels, "declare_cancel": cancel_none}
	if not groups.is_empty() and groups.size() == labels.size():
		extra["declare_groups"] = groups
	return extra


## The location word the picker groups by, for a pile constant.
static func pile_group_key(loc: int) -> String:
	match loc:
		LOC_HAND: return "hand"
		LOC_GRAVE: return "grave"
		LOC_DECK: return "deck"
		LOC_BANISH: return "banish"
		LOC_FUSION: return "fusion"
		LOC_FIELD_MONSTER, LOC_FIELD_ST, LOC_FIELD_SPELL: return "field"
	return ""


## Igual que ask_pick sobre las cartas de la mano que cumplen el filtro.
static func ask_hand_pick(duel, p: int, title: String, filter: Callable, on_pick: Callable, cancelable := false, ask_single := false) -> bool:
	on_pick = _src_cbn(duel, _own_cbn(duel, on_pick))
	var idxs: Array[int] = matching_pile_indices(duel, p, LOC_HAND, filter)
	var labels: Array = []
	var tokens: Array = []
	for i in idxs:
		labels.append(display_name(duel, raw_id(duel, pile_idx(duel, p, LOC_HAND, i))))
		tokens.append(i)
	return ask_pick(duel, p, title, labels, tokens, on_pick, 0, cancelable, _same_group(labels.size(), pile_group_key(LOC_HAND)), ask_single)


## Coste "descarta 1 carta": el jugador local elige cual de su mano (Si = esta, No = la siguiente) y
## `then` corre despues del descarte. Sin jugador local (CPU, red, repeticion) se descarta la
## primera de la mano como antes y `then` corre al momento.
static func discard_cost(duel, p: int, then: Callable, trigger := 1, cancelable := false, exclude_cid := 0) -> void:
	then = _own_cbn(duel, then)
	p &= 1
	if pile_count(duel, p, LOC_HAND) <= 0:
		then.call()
		return
	var on_pick := func(slot) -> void:
		discard_hand_slot(duel, p, int(slot), trigger)
		then.call()
	var title: String = lang_text("اختر البطاقة التي ستتخلص منها", "Elige la carta que descartar", "Choose the card to discard")
	# exclude_cid: a card cannot pay its own discard cost. When the card being activated is still in the hand at the
	# moment this cost is paid, the window must not offer it - UDE FAQ, D. D. Designator (the same "discard 1 card"
	# cost): "You can't activate ... if 'D. D. Designator' is the only card in your hand", and Netrep: "You MUST have
	# another card in your hand besides 'D. D. Designator' in order to activate this card." 0 keeps the old filter, so
	# every caller that does not pass it behaves exactly as before; a caller that passes it is asserting the rule.
	var cost_flt := func(_d, idx, _s) -> bool:
		return exclude_cid == 0 or raw_id(duel, idx) != exclude_cid
	# ONE LEGAL CANDIDATE IS STILL A QUESTION (2026-12-20, his rule: «حتى لو ما فيش الا اختيار واحد بس يسالني
	# برده»). This used to take the single candidate here with no window, which is exactly the "discard a card from
	# your hand" cost he reported: with one other card in hand the card was thrown away and nothing was asked. The
	# pick below now asks with ask_single, so a one-row list is the question; the fallback underneath runs only when
	# nobody is owed it (CPU, net, replay, headless), which is what it was always for.
	var cost_cand: Array[int] = matching_pile_indices(duel, p, LOC_HAND, cost_flt)
	if cost_cand.is_empty() and exclude_cid != 0:
		# Nothing is left that may pay the cost: the cost is not paid and the effect does not happen. Only reachable
		# on the opt-in path - a caller that excludes its own card must also refuse to activate without another one.
		return
	if not ask_or_queue(duel, p, func() -> bool: return ask_hand_pick(duel, p, title, cost_flt, on_pick, cancelable, true)):
		# THE FALLBACK PAYS WITH A LEGAL CANDIDATE, NOT WITH HAND SLOT 0 (fixed 2026-12-18). It used to discard slot 0
		# unconditionally, so a caller that passed exclude_cid and whose own card happened to sit at slot 0 paid the
		# cost WITH ITSELF and then resolved with nothing to resolve. cost_cand is non-empty here (the empty case
		# returned above) and holds the slots the caller's filter accepted, so its first entry is the same card the
		# scoring pick took before this change whenever exclude_cid is 0 - every caller that does not opt in behaves
		# exactly as it did. This branch is reached only when nobody is owed the question.
		var fb_slot: int = int(cost_cand[0]) if not cost_cand.is_empty() else 0
		on_pick.call(fb_slot)


## Texto en el idioma activo (arabe, espanol, ingles).
static func lang_text(ar: String, es: String, en: String) -> String:
	if Assets.lang == "a":
		return ar
	if Assets.lang == "s":
		return es
	return en


## "Activa 1 de estos efectos": se pregunta cada opcion en orden y solo vale la primera que se
## acepte. Sin jugador local se ejecuta la opcion auto_index.
static func optional_one_of(duel, p: int, texts: Array, bodies: Array, auto_index: int) -> void:
	var done: Array = [false]
	var first := true
	for i in texts.size():
		var body: Callable = bodies[i]
		var gated := func() -> void:
			if bool(done[0]):
				return
			done[0] = true
			# Quita de la cola las demas opciones del mismo grupo.
			var q: Array = optional_queue(duel)
			for k in range(q.size() - 1, -1, -1):
				if (q[k] as Dictionary).get("group", null) == done:
					q.remove_at(k)
			body.call()
		if not ask_or_queue(duel, p, func() -> bool: return ask_optional(duel, p, str(texts[i]), gated)):
			if first:
				(bodies[auto_index] as Callable).call()
			return
		if not first:
			var qq: Array = optional_queue(duel)
			if not qq.is_empty():
				(qq.back() as Dictionary)["group"] = done
		first = false


static func _open_optional_prompt(duel, text: String, on_yes: Callable, on_no := Callable(), extra := {}) -> void:
	duel.dialog_open = {"type": 1, "msg": -1, "literal": text, "subs": [], "buttons": 2, "default": -1, "custom_yes": on_yes, "custom_no": on_no}
	duel.dialog_open.merge(extra)
	duel.present("dialog_open", duel.dialog_open.duplicate())


static func next_optional_prompt(duel) -> void:
	var st = state(duel)
	var queue: Array = st.get_or_add("optional_prompts", [])
	if queue.is_empty() or screen_busy(duel):
		return
	var nxt: Dictionary = queue.pop_front()
	var kk: String = str(nxt.get("kind", "opt"))
	if kk == "ask":
		# A question that could not open while the screen was busy: ask it again now that the screen is free. If it
		# still cannot be asked there is nobody to ask, and the question is dropped rather than answered for the player.
		var fn: Callable = nxt.get("ask", Callable())
		if fn.is_valid():
			_src_ask(duel, nxt.get("src", {}), fn)
		return
	if kk == "pile":
		# Eleccion de carta de una pila guardada mientras se cerraba otra pregunta (ver ask_pile_card).
		if not duel.list_open.is_empty():
			queue.push_front(nxt)
			return
		if not _open_queued_pile_pick(duel, nxt):
			(nxt["on_pick"] as Callable).call(-1)
		return
	# A deferred question describes the board it was raised on. Turn and phase are re-read here, and a caller that
	# supplied a `guard` gets it called again: if either says the board moved, the question is dropped and its No
	# branch runs, because a "you can" whose cost can no longer be paid must never reach the player as a Yes that lies.
	if nxt.has("turn"):
		var guard: Callable = nxt.get("guard", Callable())
		var moved: bool = int(nxt["turn"]) != turn_number(duel) or int(nxt.get("phase", -1)) != phase(duel)
		var guard_refused: bool = guard.is_valid() and not bool(guard.call())
		if moved or guard_refused:
			deferred_dropped_count += 1
			print("  ASK DEFER DROPPED p%d: turn/phase moved=%s guard_refused=%s, the effect is skipped instead of asked" % [int(nxt.get("p", 0)), str(moved), str(guard_refused)])
			var no_cb: Callable = nxt.get("no", Callable())
			if no_cb.is_valid():
				no_cb.call()
			next_optional_prompt(duel)
			return
	# `guard` is a decision, not dialog state: it must not travel into dialog_open with the rest of extra.
	var ex: Dictionary = (nxt.get("extra", {}) as Dictionary).duplicate()
	ex.erase("guard")
	_open_optional_prompt(duel, str(nxt["text"]), nxt["yes"], nxt.get("no", Callable()), ex)


## True si la pantalla esta ocupada por una pregunta nuestra que se esta cerrando: el jugador ya contesto
## (por ejemplo el Si de un efecto "puedes") y el efecto corre dentro del cierre, antes de dialog_gone.
static func _own_prompt_closing(duel) -> bool:
	return duel.list_open.is_empty() and (duel.dialog_open.has("custom_yes") or duel.dialog_open.has("custom_done"))


## Guarda una eleccion de carta pedida mientras se cierra otra pregunta nuestra: la lista del motor no cabe
## hasta que el cuadro desaparece, asi que se abre despues desde next_optional_prompt. Sin esto la eleccion
## caia en la automatica y el jugador no podia escoger (efectos "puedes" con "elige 1 carta").
## True when p is a local human in a normal offline duel, so a pick that could not open its window must be
## queued instead of replaced by the automatic scoring pick. CPU, net, replay and headless have nobody to ask.
static func _local_human_awaiting_pick(duel, p: int) -> bool:
	if not (duel is Duel):
		return false
	return human_owed(duel, p)


## Asks `ask` (a Callable that returns true when the question was actually put to the player) and, when it could
## not open while a local human is supposed to be asked, queues the SAME question for when the screen frees instead
## of letting the caller take its automatic branch. Returns false only when there is nobody to ask, so every caller
## keeps its existing automatic branch for CPU, net, replay and headless.
static var queued_ask_count: int = 0
## Questions the busy branch deferred instead of declining, and how many of those were dropped at drain time because
## the board they were raised on had moved. Both are censuses, printed by the harness when they are non-zero.
static var deferred_ask_count: int = 0
static var deferred_dropped_count: int = 0
static var queued_pile_count := 0

## PICK TRACE sink (build 115): duel_list_window keeps its on-screen label here while it is up, so the two
## numbers the picker cannot know - the value handed to the engine and the index the effect receives - land
## on the SAME overlay as the press numbers. A device report then shows press/close/handler together and
## says which of the three moved. stdout gets the same text with a PICKLINE prefix for logcat.
static var pick_trace_label: Label = null

## THE SAME TRACE, TO A FILE THAT SURVIVES A KILL (2026-12-18). stdout only reaches logcat, and a player
## cannot read logcat; user://logs/godot.log is buffered and dies with the process, which is why the report
## from a crash is empty. This appends one line and FLUSHES per line, the way session_marker.gd does - the
## file on the player's phone is then the last thing that happened, not nothing. Capped like patch.log so a
## long session cannot fill the app's private directory.
const PICK_TRACE_PATH := "user://pick_trace.txt"
const PICK_TRACE_MAX_BYTES := 32 * 1024

static func pick_trace_append(txt: String) -> void:
	print("PICKLINE ", txt)
	if pick_trace_label != null and is_instance_valid(pick_trace_label):
		pick_trace_label.text = String(pick_trace_label.text) + "\n" + txt
	var f := FileAccess.open(PICK_TRACE_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(PICK_TRACE_PATH, FileAccess.WRITE)
	if f == null:
		return
	if f.get_length() > PICK_TRACE_MAX_BYTES:
		f.close()
		f = FileAccess.open(PICK_TRACE_PATH, FileAccess.WRITE)
		if f == null:
			return
	f.seek_end()
	f.store_string("%s %s\n" % [Time.get_datetime_string_from_system(false, true), txt])
	f.flush()
	f.close()


static func ask_or_queue(duel, p: int, ask: Callable) -> bool:
	var src_at_ask: Dictionary = _src_capture(duel)
	if _src_ask(duel, src_at_ask, ask):
		return true
	if not _local_human_awaiting_pick(duel, p):
		return false
	var q: Array = state(duel).get_or_add("optional_prompts", [])
	q.append({"kind": "ask", "ask": ask, "src": src_at_ask})
	queued_ask_count += 1
	print("  ASK QUEUED p%d: the screen was busy, the question reopens instead of being answered for the player (total %d)" % [p & 1, queued_ask_count])
	return true


static func _queue_pile_pick(duel, p: int, loc: int, filter: Callable, on_pick: Callable) -> bool:
	var q: Array = state(duel).get_or_add("optional_prompts", [])
	q.append({"kind": "pile", "p": p & 1, "loc": loc, "filter": filter, "on_pick": on_pick})
	# Measured, not read from code: every queued pile pick counts here, the same way ask_or_queue counts the
	# ask-family questions. The two counters together are the census of how often a question is queued in play.
	queued_pile_count += 1
	print("  PILE QUEUED p%d loc=%d: the list window could not open, the pick reopens instead of being scored (total %d)" % [p & 1, loc, queued_pile_count])
	return true


## Abre la eleccion guardada. False si ya no se puede preguntar (sin pantalla, sin duelo): quien llama
## aplica entonces la eleccion automatica.
static func _open_queued_pile_pick(duel, entry: Dictionary) -> bool:
	if not (duel is Duel) or not duel.dialog_open.is_empty() or not duel.list_open.is_empty():
		return false
	return ask_pile_card(duel, int(entry["p"]), int(entry["loc"]), entry["filter"], entry["on_pick"])


## True si i es una posicion real de la pila y la carta de esa posicion pasa el filtro con el que se
## pregunto. Lo usa ask_pile_card para no aceptar como eleccion un indice que ningun jugador podria marcar.
static func _pile_pick_in_range(duel, p: int, loc: int, filter: Callable, i: int) -> bool:
	if i < 0 or i >= pile_count(duel, p & 1, loc):
		return false
	var idx: int = pile_idx(duel, p & 1, loc, i)
	if idx == 0:
		return false
	return bool(filter.call(duel, idx, i))


## Pide al jugador que elija una carta de una pila con la ventana de lista del motor
## (FUN_00407580). Devuelve true si la pregunta quedo abierta: al elegir, on_pick recibe el
## indice de la carta en la pila, o -1 si cerro sin elegir. Solo para el jugador humano.
static func ask_pile_card(duel, p: int, loc: int, filter: Callable, on_pick: Callable, cancelable := false) -> bool:
	on_pick = _own_cb1(duel, on_pick)
	var role: String = net_role(duel, p)
	if role == "none":
		return false
	# Joey (y la eleccion del rival en red): sin la lista del motor, se elige por nombre con la pantalla de lista.
	# Joey has no engine list window: pick by name with the prompt hook, also offline (role ""); without the hook ask_pick
	# returns false and the caller falls back to the automatic pick. (Offline Joey used to skip this: the computer chose.)
	if is_joey(duel) or role == "remote":
		if loc != LOC_HAND and (loc < LOC_FUSION or loc > LOC_BANISH):
			return false
		var jidx: Array[int] = matching_pile_indices(duel, p, loc, filter)
		if jidx.is_empty():
			on_pick.call(-1)
			return true
		# A single matching card falls through to the pick below (2026-12-20): one legal option is still a question.
		# An empty pile is the branch above and stays "nothing to choose".
		var jlabels: Array = []
		var jtokens: Array = []
		for i in jidx:
			jlabels.append(display_name(duel, raw_id(duel, pile_idx(duel, p, loc, i))))
			jtokens.append(i)
		return ask_pick(duel, p, lang_text("اختر بطاقة", "Elige una carta", "Choose a card"), jlabels, jtokens, on_pick, 0, cancelable, _same_group(jlabels.size(), pile_group_key(loc)))
	if not (duel is Duel):
		return false
	if role == "":
		if not human_owed(duel, p):
			return false
		if not duel.list_open.is_empty() or not duel.dialog_open.is_empty():
			# Se pregunto dentro del cierre de otra pregunta nuestra: la lista no cabe ahora, se abre al cerrar.
			if _own_prompt_closing(duel):
				return _queue_pile_pick(duel, p, loc, filter, on_pick)
			return false
	# La lista del motor (f407580) solo conoce Fusion/Deck/GY/Destierro; la mano usa la lista de toque.
	if loc == LOC_HAND:
		return ask_hand_pick(duel, p, lang_text("اختر بطاقة", "Elige una carta", "Choose a card"), filter, on_pick, cancelable)
	if loc < LOC_FUSION or loc > LOC_BANISH:
		return false
	var cb_pick: Callable = on_pick
	if role != "":
		if matching_pile_indices(duel, p, loc, filter).is_empty():
			on_pick.call(-1)
			return true
		var solo: bool = role == "solo"
		var seq: int = 0 if solo else _net_next_seq(duel)
		if role == "remote":
			_net_register(duel, {"seq": seq, "kind": "pile", "cb": on_pick})
			return true
		var fin := func(iv: int) -> void:
			# Un indice que no es una posicion real de esta pila, o que el filtro de quien pregunto no acepta,
			# no es una eleccion: se trata como el cierre sin carta (-1), el mismo camino que toma un cancelar.
			# No se reintenta ni se elige una fila por defecto. Con la pila vacia no se toca nada.
			if iv >= 0 and pile_count(duel, p & 1, loc) > 0 and not _pile_pick_in_range(duel, p, loc, filter, iv):
				iv = -1
			if solo:
				net_scope_begin(duel)
			else:
				net_send_pick(duel, seq, 1 if iv >= 0 else -1, iv)
			on_pick.call(iv)
			if solo:
				net_scope_end(duel)
		if net_test_hook.is_valid():
			# `filter` travels with the prompt so a test hook can check a named card against the WINDOW'S OWN candidate
			# set before answering. Without it a hook that names an illegal card returns a row the port then rejects,
			# and the rejection is a silent -1 (2026-12-11, 2600 Magical Scientist naming a Level 8 card into a
			# Level 6-or-lower window). Test-hook payload only; nothing else reads it.
			var ans: Dictionary = net_test_hook.call("pile", "", {"loc": loc, "filter": filter})
			fin.call(int(ans.get("val", -1)))
			return true
		if not duel.list_open.is_empty() or not duel.dialog_open.is_empty():
			# Red: el jugador local elige en su maquina, asi que la eleccion se guarda igual que sin red y se abre
			# cuando el cuadro termina de cerrarse (la secuencia "solo" no se envia, el rival no espera nada).
			if solo and _own_prompt_closing(duel):
				return _queue_pile_pick(duel, p, loc, filter, fin)
			if not solo:
				net_send_pick(duel, seq, -1, 0)
			return false
		cb_pick = fin
	# Cardinalidad, decidida ANTES de tocar la lista del motor: f407580 ya presenta "list_open" (mode 0), asi que
	# llamarlo para una pila con cero o una carta legal dejaria una ventana abierta sobre una eleccion que no existe.
	# Con dos o mas candidatos el camino es el de siempre. Con cancelable la ventana se mantiene: cancelar ES la
	# eleccion. El rastro de una carta tomada sin ventana es el que ya deja la eleccion automatica (move_pile_card ->
	# _present "move" + sync_visuals), asi que el jugador ve la carta moverse igual.
	# Cardinality decided before the engine list is touched: with zero or one legal candidate there is no choice,
	# so no window; two or more keeps the window. A cancelable ask keeps its window.
	if not cancelable:
		var cand: Array = matching_pile_indices(duel, p, loc, filter)
		if cand.is_empty():
			on_pick.call(-1)
			return true
		# ONE LEGAL CANDIDATE IS STILL A QUESTION (2026-12-20, his rule: «حتى لو ما فيش الا اختيار واحد بس يسالني برده»).
		# The single-candidate branch that used to stand here took the card with no window at all, so every pile pick
		# with exactly one legal card (Magical Scientist 2600 with one Level<=6 Fusion, and every other FUSION..BANISH
		# caller of this family) resolved behind the player's back. The count no longer decides: one candidate falls
		# through to the same list window the two-candidate case builds, with one row. The empty case above still
		# cancels silently, and a seat with nobody behind it never reaches this block (it returns at the human_owed
		# check above), so CPU, net, replay and headless keep the automatic pick.
	duel.f407580(p & 1, loc, 0, 0)
	var m = duel.m
	var n: int = m.u16(0xa11924)
	var keep: Array = []
	var w := 0
	for i in n:
		var idx: int = m.u16(0xa11624 + i * 4) & 0xfff
		if idx == 0 or not filter.call(duel, idx, i):
			continue
		if w != i:
			m.set_u16(0xa11624 + w * 4, m.u16(0xa11624 + i * 4))
			m.set_u16(0xa11824 + w * 2, m.u16(0xa11824 + i * 2))
		keep.append(i)
		w += 1
	# The entries behind the new count still hold the pre-filter cards: f407580 clears this buffer before it
	# fills it, so every reader of a list (this file, the window, the harness) may assume entries >= count are
	# empty. Clearing the tail keeps that invariant true after a compaction that only copies entries down.
	for k in range(w, n):
		m.set_u16(0xa11624 + k * 4, 0)
		m.set_u16(0xa11824 + k * 2, 0)
	m.set_u16(0xa11924, w)
	if w == 0:
		on_pick.call(-1)
		return true
	duel.list_open = {"p": p & 1, "loc": loc, "mode": 1, "native_selection": true,
		"selection_limit": 1, "custom_pick": {"keep": keep, "cb": cb_pick, "mode": 1}}
	duel.present("list_open", duel.list_open.duplicate())
	return true


## Human choice of one card from a pile: the local player picks from the engine list window (Core, normal duel);
## CPU, net, replays, headless, Joey or a busy screen use the automatic pick like choose_pile_card. `on_pick` gets
## the pile index and is not called when nothing matches.
static func choose_pile_then(duel, p: int, loc: int, filter: Callable, prefer_highest: bool, on_pick: Callable, cancelable := false) -> void:
	on_pick = _src_cbn(duel, _own_cbn(duel, on_pick))
	var auto_i: int = choose_pile_card(duel, p, loc, filter, prefer_highest)
	if auto_i < 0:
		return
	var on_list := func(i: int) -> void:
		# The player was asked and closed the list without selecting: the engine never chooses for him.
		# The scoring pick (auto_i) is only for when there is no local player to ask.
		if i < 0:
			return
		on_pick.call(i)
	if not ask_pile_card(duel, p, loc, filter, on_list, cancelable):
		# A local human who was supposed to be asked must never be handed the scoring pick: when the window could
		# not open (another dialog or list was already up) the pick is queued and opens as soon as the screen is
		# free, the same way ask_pile_card queues its own prompt. CPU, net, replay and headless runs have nobody to
		# ask, so they keep the automatic pick.
		if _local_human_awaiting_pick(duel, p) and loc >= LOC_FUSION and loc <= LOC_BANISH:
			_queue_pile_pick(duel, p, loc, filter, on_pick)
			return
		on_pick.call(auto_i)


## Same as choose_pile_then for any player's pile (for example the opponent's GY or hand): the local player picks one of the
## matching cards by name (Yes = this one, No = next). Without a local player (CPU, net, replay, headless, Joey without
## prompt hook) the automatic pick is used. `on_pick` gets the pile index of `pile_p` and is not called when nothing matches.
static func pick_pile_then(duel, owner_p: int, pile_p: int, loc: int, filter: Callable, prefer_highest: bool, on_pick: Callable, title := "", cancelable := false) -> void:
	on_pick = _own_cbn(duel, on_pick)
	var auto_i: int = choose_pile_card(duel, pile_p, loc, filter, prefer_highest)
	if auto_i < 0:
		return
	var idxs: Array[int] = matching_pile_indices(duel, pile_p, loc, filter)
	# From ONE candidate up (2026-12-20): the pile's single legal card is still his to name. Nothing matched ->
	# auto_i < 0 returned above, so zero candidates never reach this window.
	if not idxs.is_empty():
		var labels: Array = []
		var tokens: Array = []
		for i in idxs:
			labels.append(display_name(duel, raw_id(duel, pile_idx(duel, pile_p, loc, i))))
			tokens.append(i)
		var ttl: String = title if title != "" else lang_text("اختر البطاقة", "Elige la carta", "Choose the card")
		if ask_or_queue(duel, owner_p, func() -> bool: return ask_pick(duel, owner_p, ttl, labels, tokens, on_pick, 0, cancelable, _same_group(labels.size(), pile_group_key(loc)))):
			return
	on_pick.call(auto_i)


## Cierra la lista de ask_pile_card: pasa la marca del jugador a la carta de la pila.
static func finish_pile_pick(duel, marks: int, pick: Dictionary) -> void:
	var cb: Variant = pick.get("cb", null)
	var keep: Array = pick.get("keep", [])
	var idx := -1
	if bool(pick.get("no_click", false)):
		pass # closed with no click: nothing chosen
	elif int(pick.get("mode", 0)) == 1 and not keep.is_empty():
		# Mode 1 (one click): the window answers with the clicked row (0 is a valid row), not a marks count.
		idx = int(keep[clampi(marks, 0, keep.size() - 1)])
	elif marks > 0:
		for k in mini(duel.f4073e0(), keep.size()):
			if duel.f407570(k) != 0:
				idx = int(keep[k])
				break
	for k in duel.f4073e0():
		duel.f407540(k, 0)
	pick_trace_append("handler marks=%d keep=%s -> idx=%d (the pile index the effect receives)" % [marks, str(keep), idx])
	if cb is Callable and (cb as Callable).is_valid():
		(cb as Callable).call(idx)


static func choose_pile_card(duel, p: int, loc: int, filter: Callable, prefer_highest := true) -> int:
	p &= 1
	var n = pile_count(duel, p, loc)
	var best_i = -1
	var best_score = -999999
	for i in n:
		var idx = pile_idx(duel, p, loc, i)
		if idx == 0:
			continue
		if filter.call(duel, idx, i):
			var s = base_atk(duel, idx) + monster_level(duel, idx) * 50 + (500 if is_spell(duel, idx) else 300)
			if not prefer_highest:
				s = -s
			if s > best_score:
				best_score = s
				best_i = i
	return best_i


## A cost paid from the FIELD AND THE HAND as one set of choices (2585 Gigarays Gandora, 4015 Forbidden Droplet).
## TWO MEMBERS AND NO LOOP, on purpose: each card asks its own way - 2585 a fixed two in two windows, 4015 an
## unbounded sequence with a Stop row - so only the eligible set and the payment are shared. The PROMPT TEXT stays in
## each call site: the prompt is the player's interface, and a shared labeller is how it gets quietly changed.
##
## THE EXCLUSION IS BY IDENTITY, NOT BY CARD ID (2026-12-27). A raw-id test refuses EVERY copy of the card: with one
## Forbidden Droplet on the field being activated and another in the hand, the hand copy is a legal "other card" and a
## raw-id filter refused it, and the same test on the field would refuse both. So the caller passes the zone (or hand
## slot) the activating card itself sits in, and only that one card is excluded.
##
## `card_zones` false walks the five monster zones (2585: "2 other monsters"); true walks all ten, Spell and Trap
## zones included (4015: "any number of other cards from your hand and/or field").
static func field_hand_cost_candidates(duel, p: int, pred: Callable, skip_zone: int = -1, skip_slot: int = -1,
		card_zones := false) -> Array:
	var out: Array = []  # [kind ("f" field zone / "h" hand slot), index, card index]
	var last_zone: int = 10 if card_zones else 5
	for zz in last_zone:
		if zz == skip_zone:
			continue
		var idx: int = zone_idx(duel, p & 1, zz)
		if idx == 0 or not pred.call(duel, p & 1, zz, idx):
			continue
		out.append(["f", zz, idx])
	for hi in pile_count(duel, p & 1, LOC_HAND):
		if hi == skip_slot:
			continue
		var hidx: int = pile_idx(duel, p & 1, LOC_HAND, hi)
		if hidx == 0 or not pred.call(duel, p & 1, -1, hidx):
			continue
		out.append(["h", hi, hidx])
	return out


## Pay a cost built by field_hand_cost_candidates: a field card leaves its zone, a hand card leaves the hand. HAND
## SLOTS ARE PAID DESCENDING, so removing one card does not shift the slot of a card still to be paid - that shift is
## the one piece of this that a card-level copy gets wrong. Returns the slot the paying card occupies afterwards when
## it was itself in the hand (`slot`, or -1): 2585 is summoned from that slot, and every hand card paid from below it
## moves the summon one slot down.
static func pay_field_hand_cost(duel, p: int, picks: Array, slot: int = -1) -> int:
	var slots: Array = []
	for c in picks:
		if str(c[0]) == "f":
			send_zone_to_gy(duel, p & 1, int(c[1]))
		else:
			slots.append(int(c[1]))
	slots.sort()
	slots.reverse()
	var cur_slot: int = slot
	for hi in slots:
		if slot >= 0 and hi < cur_slot:
			cur_slot -= 1
		move_pile_card(duel, p & 1, LOC_HAND, hi, p & 1, LOC_GRAVE)
	return cur_slot


## Borra la marca de "ya ataco" del motor para (p, z). Con ella el monstruo puede volver a
## atacar este turno (Gray Wing, Cyber Twin Dragon y demas cartas de dos ataques).
## true si el monstruo ya ataco este turno (Obelisk, c10000000: GetAttackAnnouncedCount()==0). Misma marca que clear_attacked.
static func has_attacked(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	var bit: int = 1 << (z & 31)
	if is_joey(duel):
		# El u16 +0x10 de Joey solo se borra al empezar la fase de batalla, asi que un monstruo que ataco en un
		# turno anterior sigue marcado en la Main Phase siguiente. Se compara con el turno del ultimo ataque.
		return int(state(duel).get("atk_turn:%d:%d" % [p & 1, z], -1)) == turn_number(duel) and (duel.m.u16(JoeyMem.pl(p & 1) + 0x10) & bit) != 0
	return (duel.m.u16(DuelMem.pl(p & 1) + 0x16) & bit) != 0


## Joey: anota el turno en que (p, z) ataco (lo llama f56c180).
static func note_attacked(duel, p: int, z: int) -> void:
	if z >= 0 and z < 5:
		state(duel)["atk_turn:%d:%d" % [p & 1, z]] = turn_number(duel)


static func clear_attacked(duel, p: int, z: int) -> void:
	if z < 0 or z >= 5:
		return
	var m = duel.m
	var bit: int = 1 << (z & 31)
	if is_joey(duel):
		# Joey marks the attacker with a QUEUED command (opcode 0x35 -> f56c180), so clear the bit only
		# once the queue is empty or the mark would be set again after this refill.
		var jp: int = p & 1
		after_queue(duel, func() -> void:
			var at: int = JoeyMem.pl(jp) + 0x10
			duel.m.set_u16(at, (duel.m.u16(at) & ~bit) & 0xffff))
	else:
		# Core keeps "already attacked" as bit z of the u16 at player +0x16 (0xa1195a, see f5715c0 and
		# f571810); the attack-choice mask is the u16 at +0x14 (f571c30).
		var at2: int = DuelMem.pl(p & 1) + 0x16
		m.set_u16(at2, (m.u16(at2) & ~bit) & 0xffff)
		if duel.f571810(p & 1, z, 1) != 0:
			var mk: int = DuelMem.pl(p & 1) + 0x14
			m.set_u16(mk, (m.u16(mk) | bit) & 0xffff)


static func matching_pile_indices(duel, p: int, loc: int, filter: Callable) -> Array[int]:
	var out: Array[int] = []
	for i in pile_count(duel, p, loc):
		var idx = pile_idx(duel, p, loc, i)
		if idx != 0 and filter.call(duel, idx, i):
			out.append(i)
	return out


static func collect_matching_zones(duel, filter: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pl in 2:
		for z in 11:
			var idx = zone_idx(duel, pl, z)
			if idx != 0 and filter.call(duel, pl, z, idx):
				out.append({"p": pl, "z": z, "idx": idx})
	return out


# --- Shared Helpers for Custom Effects ----------------------------------------------------------

static func is_skill_drain_active(duel) -> bool:
	# Fiend Skull Dragon (2757) negates Flip Effect monsters: custom_card_effects sets this flag only around their handlers
	if bool(duel.get_meta("negate_effects_now", false)):
		return true
	return has_faceup_id(duel, 0, 2644) or has_faceup_id(duel, 1, 2644)


## Timidity (2834): hasta el proximo End Phase del rival nadie puede destruir Magias/Trampas
## boca abajo. Lo consulta destroy_zone.
static func set_timidity(duel) -> void:
	var until := turn_number(duel) + 1
	set_pflag_net(duel, 0, "timidity_until_turn", until)
	set_pflag_net(duel, 1, "timidity_until_turn", until)


## Dark Ruler Ha Des (2744): niega los efectos de los monstruos destruidos en batalla con
## monstruos Demonio que controles. El monstruo destruido ya esta en el cementerio cuando se
## disparan sus efectos, asi que se consulta aqui, no en la zona.
static func ha_des_negates(duel, owner_p: int, cid: int) -> bool:
	var opp := 1 - (owner_p & 1)
	if not has_faceup_id(duel, opp, 2744) or is_skill_drain_active(duel):
		return false
	for z in 5:
		var idx = zone_idx(duel, opp, z)
		if idx != 0 and is_face_up(duel, opp, z) and monster_race(duel, idx) == 3:
			return true
	return false


## Ultimate Obedient Fiend (2922, c32240937) and Wicked-Breaking Flamberge - Baou (3052, c68427465): "the effects of Effect Monsters that
## it destroys (in battle) are negated". Which battle participant has which of the two is recorded at attack declare (battle_side_flags), so
## it still applies if that monster is itself destroyed in the same battle.
static func battle_side_flags(duel, p: int, z: int) -> Dictionary:
	var f := {"fiend": false, "baou": false}
	if z < 0 or z >= 5 or zone_idx(duel, p & 1, z) == 0:
		return f
	f["fiend"] = zone_id(duel, p & 1, z) == 2922 and is_face_up(duel, p & 1, z)
	var links: Dictionary = state(duel).get("equip_links", {})
	for k in links.keys():
		var l: Dictionary = links[k]
		if int(l.get("card_id", 0)) == 3052 and int(l.get("target_p", -1)) == (p & 1) and int(l.get("target_z", -1)) == z:
			f["baou"] = true
	return f


static func _battle_negates(duel, owner_p: int, key: String) -> bool:
	# Baou is an Equip Spell. Ultimate Obedient Fiend is a monster and still loses its effect under Drain.
	if key != "baou" and is_skill_drain_active(duel):
		return false
	var bn: Dictionary = state(duel).get("battle_now", {})
	if bn.is_empty():
		return false
	if int(bn.get("ap", -1)) != (owner_p & 1) and bool(bn.get("a_" + key, false)):
		return true
	if int(bn.get("dp", -1)) != (owner_p & 1) and bool(bn.get("d_" + key, false)):
		return true
	return false


static func obedient_fiend_negates(duel, owner_p: int) -> bool:
	return _battle_negates(duel, owner_p, "fiend")


static func baou_negates(duel, owner_p: int) -> bool:
	return _battle_negates(duel, owner_p, "baou")


static func is_necrovalley_active(duel) -> bool:
	return has_faceup_id(duel, 0, 2846) or has_faceup_id(duel, 1, 2846)


## Patrician of Darkness (2713): "You choose the attack targets for your opponent's attacks." The engine cannot pause at the
## attack declaration for a prompt, so the controller's choice is made by the same rule on both machines: the monster that
## fares best in this battle (survives and deals the most damage, else the least losing). Joey only: the target zone is
## rewritten in the battle register (the Core battle record is not touched).
static func patrician_redirect(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	if not is_joey(duel) or atk_z < 0 or atk_z >= 5 or def_z < 0 or def_z >= 5:
		return
	var aatk: int = eff_atk(duel, atk_p & 1, atk_z)
	var best_z: int = def_z
	var best_score: int = -1000000
	for zz in 5:
		if zone_idx(duel, def_p & 1, zz) == 0:
			continue
		var score: int
		if is_atk_pos(duel, def_p & 1, zz):
			score = eff_atk(duel, def_p & 1, zz) - aatk
		else:
			score = mini(0, eff_def(duel, def_p & 1, zz) - aatk) * 2 + 100
		if score > best_score:
			best_score = score
			best_z = zz
	if best_z == def_z:
		return
	var v: int = duel.m.u32(0xa57840)
	duel.m.set_u32(0xa57840, (v & ~(7 << 11)) | ((best_z & 7) << 11))
	var bn: Dictionary = state(duel).get("battle_now", {})
	if bn.has("dz"):
		bn["dz"] = best_z


## Last Turn (2718): the opponent's Special Summoned monster attacks the selected monster; battle damage is 0. The engine has no
## way to start an attack from an effect, so the battle result is applied directly (same comparison as a real battle,
## no damage): ATK vs ATK destroys the lower (both if equal), ATK vs DEF destroys the defender only if ATK is higher.
static func last_turn_battle(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	if zone_idx(duel, atk_p, atk_z) == 0 or zone_idx(duel, def_p, def_z) == 0:
		return
	var aatk: int = eff_atk(duel, atk_p, atk_z)
	if is_atk_pos(duel, def_p, def_z):
		var datk: int = eff_atk(duel, def_p, def_z)
		if aatk > datk:
			destroy_zone(duel, def_p, def_z, true)
		elif aatk < datk:
			destroy_zone(duel, atk_p, atk_z, true)
		else:
			destroy_zone(duel, def_p, def_z, true)
			destroy_zone(duel, atk_p, atk_z, true)
	elif aatk > eff_def(duel, def_p, def_z):
		destroy_zone(duel, def_p, def_z, true)


## Wedju Temple (2680): stamp eligibility at battle end. Core writes the destroyed card to its GY later;
## reuse its exact-copy grave callback, which follows the slot through other GY moves. Keep the existing
## immediate route for engines that do not supply a Core destruction record.
static func wedju_battle_place(duel, p: int, cid: int, destruction: Dictionary = {}) -> void:
	if not (cid in MILLENNIUM_IDS) or free_st_zone(duel, p) < 0:
		return
	var tz: int = find_zone_of_id(duel, p, 2680, true)
	if tz < 5:
		return
	var tz_idx: int = zone_idx(duel, p, tz)
	var temple: Dictionary = zflags(duel, p, tz)
	var eligible_turn: int = turn_number(duel)
	# Zone state is cleared on departure; a different Temple with the same card id and index gets a new Dictionary.
	var same_temple := func() -> bool:
		return turn_number(duel) == eligible_turn and zone_idx(duel, p, tz) == tz_idx and is_face_up(duel, p, tz) \
			and is_same(zflags(duel, p, tz), temple) and free_st_zone(duel, p) >= 0
	var text: String = lang_text("وضع الوحش في منطقة السحر والفخ بدل المقبرة؟", "¿Colocar el monstruo en la zona de Magia/Trampa en vez de enviarlo al Cementerio?", "Place the monster in your Spell & Trap Zone instead of sending it to the GY?")
	if not destruction.is_empty():
		if int(destruction.get("cid", 0)) != cid or not bool(destruction.get("face_up", false)) or net_remote_owner(duel, p):
			return
		destruction["on_gy"] = func(rec: Dictionary) -> void:
			var release := func() -> void: release_core_battle_grave(duel, rec)
			var can_place := func() -> bool:
				var slot: int = int(rec.get("gy_slot", -1))
				return same_temple.call() and slot >= 0 and int(rec.get("gy_owner", -1)) == p \
					and raw_id(duel, pile_idx(duel, p, LOC_GRAVE, slot)) == cid and not is_necrovalley_active(duel)
			var accept := func() -> void:
				var slot: int = int(rec.get("gy_slot", -1))
				var permitted: bool = can_place.call()
				release.call()
				if permitted:
					var dest: int = set_st_from_pile(duel, p, LOC_GRAVE, slot, p, true)
					mark_continuous_spell(duel, p, dest, int(rec.get("z", -1)))
			if not can_place.call():
				release.call()
				return
			var ask := func() -> bool:
				if not can_place.call():
					release.call()
					return true
				return ask_optional(duel, p, text, accept, release)
			if not ask_or_queue(duel, p, ask):
				accept.call()
		return
	if find_pile_index_by_id(duel, p, LOC_GRAVE, cid) < 0:
		return
	var run := func() -> void:
		var wi: int = find_pile_index_by_id(duel, p, LOC_GRAVE, cid)
		if wi >= 0 and same_temple.call():
			set_st_from_pile(duel, p, LOC_GRAVE, wi, p, true)
	optional_text(duel, p, text, run)


## Elemental HERO Wildheart (2570, c86188410): unaffected by Trap effects. Covers the zone-moving operations (destroy, GY, banish,
## bounce, control) and the choose_zone targeting, not stat changes.
## True when the card the engine is resolving right now is a Spell. The type comes from the card table entry of the
## card the Core named at chain entry (native_chain_card), not from the id range: an unnamed resolution returns false,
## so no protection is invented.
static func native_spell_sourced(duel) -> bool:
	return native_spell_source_type(duel) == 0x16


## Type of the card the engine is resolving right now, read from the resolution block entry itself
## (0xa15e80 + cursor*0x14, whose u16 is the card INDEX that f53b960 wrote at chain entry). -1 when there is no
## resolution to read. The type comes from the card table, never from the id.
static func native_spell_source_type(duel) -> int:
	var i: int = resolving_chain_entry(duel)
	if i < 0 and chain_depth(duel) >= 1:
		i = chain_depth(duel) - 1
	if i < 0:
		return -1
	var idx: int = int(duel.m.u16(0xa15e80 + i * 0x14))
	if idx <= 0:
		return -1
	return ctype(duel, idx)


## Player who activated the link being resolved (the low bit of the entry's packed word), or -1 when unknown.
static func native_spell_source_p(duel) -> int:
	var i: int = resolving_chain_entry(duel)
	if i < 0 and chain_depth(duel) >= 1:
		i = chain_depth(duel) - 1
	if i < 0:
		return -1
	var w: int = int(duel.m.u16(0xa15e80 + i * 0x14 + 2))
	return w & 1


## "Unaffected by Spell effects" against a native Spell: the resolving card is a Spell and the monster carries
## spell_immune. A Trap resolution never reaches here, so a Trap is never blocked by a Spell flag.
static func native_spell_immune(duel, p: int, z: int) -> bool:
	if not native_spell_sourced(duel):
		return false
	var zf := zflags(duel, p, z)
	if bool(zf.get("spell_immune", false)):
		return true
	# The flag above is written by on_continuous_enforce, which the engine's own resolution does not run: read the card too.
	if spell_immune_from_card(duel, p, z):
		return true
	var sp := native_spell_source_p(duel)
	return sp >= 0 and bool(zf.get("spell_immune_opp", false)) and sp == 1 - (p & 1)


## "Control of this face-up card cannot switch" (2591 Horus the Black Flame Dragon LV4, 3408 Heart of the Blue-Eyes).
## Two reads on purpose: the zone flag for the paths that run after on_continuous_enforce has visited the zone, and the
## card standing in the zone for the engine's own resolution, which does not run that pass - the same split
## spell_immune_at / spell_immune_from_card already uses. Before this existed the flag had exactly one writer
## (custom_effects_horus.gd:743, for 3408) and nothing at all for 2591, so Change of Heart took LV4 like any monster
## (measured 2026-12-09, probe_horus_lv4_lv8.json HORUS-LV4-A: p0.field.0 read 2591 after the Spell resolved).
static func control_switch_blocked(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	if bool(zflags(duel, p & 1, z).get("cannot_switch_control", false)):
		return true
	return zone_id(duel, p & 1, z) == 2591 and is_face_up(duel, p & 1, z)


## Spell immunity (shared check): "unaffected by Spell effects" (flag spell_immune) or "unaffected by your opponent's Spell effects"
## (flag spell_immune_opp, only when the resolving Spell belongs to the other player). Called wherever wildheart_trap_immune is.
static func spell_immune_at(duel, p: int, z: int) -> bool:
	if sanct_card_immune(duel, p, z):
		return true
	if z < 0 or z >= 5 or str(state(duel).get("effect_source", "")) != "spell":
		return false
	if zone_idx(duel, p, z) == 0 or not is_face_up(duel, p, z):
		return false
	var zf: Dictionary = zflags(duel, p, z)
	if bool(zf.get("spell_immune", false)):
		return true
	return bool(zf.get("spell_immune_opp", false)) and int(state(duel).get("effect_source_p", -1)) == 1 - (p & 1)


## Spell immunity read from the card standing in the zone instead of from the flag on_continuous_enforce writes. The
## engine's own gates run from its resolution, where the enforce pass may not have visited this zone yet: measured
## 2026-12-07, Horus LV6 2592 face-up and Dark Hole destroyed it with spell_immune absent from zflags at the gate.
## Same two cards and the same condition as the writer in CustomEffectsMonsters1.on_continuous_enforce, read off the id
## the way destroy_zone already reads Timaeus (3512), so the card carries its own protection whatever route placed it.
## Callers must have established that the resolving card is a Spell: this function does not look at the source, and a
## Trap or a monster effect must never be blocked by a Spell flag.
static func spell_immune_from_card(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	var cid: int = zone_id(duel, p & 1, z)
	if cid == 0 or not is_face_up(duel, p & 1, z):
		return false
	# Both ids print "unaffected by Spell effects" - Horus the Black Flame Dragon LV6 2592 ("no se ve afectada por
	# los efectos de Cartas Mágicas") and Guardian Kay'est 2993 ("Esta carta no es afectada por los efectos de Cartas
	# Mágicas") - and both are face-up monsters' continuous effects, so Skill Drain negates either one. This function
	# answers for the destroy path BEFORE on_continuous_enforce has written the zone flag, so it has to carry the
	# drain test itself: fixing the flag writer alone would leave this read granting the immunity.
	if cid == 2592 or cid == 2993:
		return not is_skill_drain_active(duel)
	return false


## "Cannot be destroyed by Spell/Trap effects" read from the card standing in the zone instead of from the flag
## on_continuous_enforce writes - the same split, and the same reason, as spell_immune_from_card above: the engine's
## own gates run from its resolution, where that pass has not visited the zone. Measured 2026-12-15 on this tree
## (main 8702a58, harness d346113c, card_id 0012952772): native_st_overblock.json DH335 - Dark Hole 335 resolving
## against Shield of the Millennium Dynasty 2634 face-up in p0 zone 0 - read zflags(0, 0) == {} INSIDE
## native_effect_destroy_blocked, with src_type 0x16, so the flag branch answered false and f54e250 took the Shield
## to the GY. Exactly two ids carry indest_st_effect (2634 written at custom_effects_monsters_1.gd:3259, 2573 Exodia
## Necross at :3303); both are a face-up monster's own continuous effect and both writers are gated on Skill Drain,
## so this read carries the drain test itself. Not covered: nothing else that prints the clause, and no card whose
## protection is granted by another card (that half of the flag is not a card-identity read).
static func indest_st_effect_from_card(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	var cid: int = zone_id(duel, p & 1, z)
	if cid == 0 or not is_face_up(duel, p & 1, z):
		return false
	if cid == 2634 or cid == 2573:
		return not is_skill_drain_active(duel)
	return false


## The chain link the engine is executing right now, or -1. The resolution cursor (0xa15fcf) points at the link
## being resolved while its script runs (f53c2a0 states 3/5 read the entry with that cursor) and one past the end
## once the link's commands have been queued and the cursor advanced (state 6) - both are the same link, so the
## read falls back one entry when the cursor has run past the end of the list. Joey's cursor is not identified,
## so it answers -1 rather than guessing.
static func native_resolving_entry(duel) -> int:
	if is_joey(duel):
		return -1
	var n: int = duel.m.u16(0xa15fc0)
	if n <= 0:
		return -1
	var i: int = duel.m.u8(0xa15fcf)
	if i >= n:
		i -= 1
	if i < 0 or i >= n:
		return -1
	return i


## Controller of the link being resolved when that link is a Spell Card, else -1. Riryoku's two writes (the
## halving flag at f54b270 and the kind-4 ATK link at f543e20) run after invoke_original has returned, so
## state["native_src"] is already erased when they execute; the chain entry is still on the list, and it is the
## only record of the resolving card that survives into them. Measured 2026-12-09 on build-135: at both writes
## native_src is null and entry[0] is the Spell (type 0x16, controller 0) with the cursor already at 1.
static func native_resolving_spell_p(duel) -> int:
	var i: int = native_resolving_entry(duel)
	if i < 0:
		return -1
	var e: int = 0xa15e80 + i * 0x14
	var ix: int = duel.m.u16(e) & 0xfff
	if ix == 0 or ctype(duel, ix) != 0x16:
		return -1
	return duel.m.u16(e + 2) & 1


## Riryoku 1181, the halving half: a Spell that would halve a monster unaffected by Spell effects does nothing to
## it. Read at the WRITER (duel_port_d.gd f54b270, the only writer of flag bit 0x10 of zone+0x8e), never at the
## readers f546470/f53fbd0, so the flag is never set for the monster in the first place.
static func native_spell_stat_refused_here(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5:
		return false
	var src: int = native_resolving_spell_p(duel)
	if src < 0:
		return false
	if spell_immune_from_card(duel, p, z):
		return true
	return spell_stat_blocked(duel, p, z, src)


## One refusal covers one resolution: the entry it happened on is recorded, and the gain guard only reads it while
## that same entry is the one being resolved. duel_port_f.gd erases it when a native link starts, so a later Spell
## that lands on the same entry index cannot inherit it.
static func native_spell_stat_refuse(duel, p: int, z: int) -> void:
	var st: Dictionary = state(duel)
	st["native_spell_refused_entry"] = native_resolving_entry(duel)
	# The amount the card would have taken from this monster: the same half the reader would have applied
	# (f53fbd0, half rounded up). Riryoku transfers exactly this number to its other target.
	st["native_spell_refused_amount"] = (eff_atk(duel, p, z) * 5 + 5) / 10


static func native_spell_stat_refused(duel) -> bool:
	if native_resolving_spell_p(duel) < 0:
		return false
	return int(state(duel).get("native_spell_refused_entry", -2)) == native_resolving_entry(duel)


## Riryoku 1181, the gain half: a kind-4 link carries a raw ATK delta, and the amount it carries is the half taken
## from the other target. When this resolution's halving was refused on an immune monster, the transfer must not
## happen either - otherwise the halved monster keeps its 2300 and the other one still gains 1150 out of nothing.
## A Spell's ATK gain also never lands on an immune monster of its own.
static func native_spell_stat_gain_blocked(duel, p: int, z: int, amount: int) -> bool:
	if native_resolving_spell_p(duel) < 0:
		return false
	if native_spell_stat_refused_here(duel, p, z):
		return true
	if not native_spell_stat_refused(duel):
		return false
	# Only the amount taken from the refused halving is refused, not every kind-4 link in the resolution: a card
	# that refuses one target and separately grants a FIXED bonus to another monster keeps that bonus, because its
	# amount is not the number recorded here. The guard would be wrong only for a card that refuses a halving and
	# then transfers a bonus of exactly the same value to a different monster - indistinguishable from Riryoku's
	# transfer by the data the write carries.
	return amount == int(state(duel).get("native_spell_refused_amount", -1))


## "Unaffected by your opponent's activated Trap effects": the Trap-side sibling of spell_immune_at (flag trap_immune for
## any Trap, trap_immune_opp only when the resolving Trap belongs to the other player). Called where wildheart_trap_immune is
## called, which is what makes it bite; it only ever sees Traps our own code resolves, because the effect source is set by
## the custom trap wrapper (custom_card_effects.gd), never by the engine's own Trap resolution.
static func trap_immune_at(duel, p: int, z: int) -> bool:
	if z < 0 or z >= 5 or str(state(duel).get("effect_source", "")) != "trap":
		return false
	if zone_idx(duel, p, z) == 0 or not is_face_up(duel, p, z):
		return false
	var zf: Dictionary = zflags(duel, p, z)
	if bool(zf.get("trap_immune", false)):
		return true
	return bool(zf.get("trap_immune_opp", false)) and int(state(duel).get("effect_source_p", -1)) == 1 - (p & 1)


static func wildheart_trap_immune(duel, p: int, z: int) -> bool:
	if sanct_card_immune(duel, p, z):
		return true
	if z < 0 or z >= 5 or str(state(duel).get("effect_source", "")) != "trap" or is_skill_drain_active(duel):
		return false
	var idx: int = zone_idx(duel, p, z)
	return idx != 0 and raw_id(duel, idx) == 2570 and is_face_up(duel, p, z)


## Mirror Force Dragon (2616, c14915592): optional destruction when a monster it protects is targeted for an attack. Joey calls this
## from the attack declaration step and waits while it returns true. Only offline (net_role == ""): in a network game the prompt
## would have to be synchronised between both machines, so there the old forced path in on_attack_declare stays.
static func mfd_attack_gate(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> bool:
	var st: Dictionary = state(duel)
	var g: Variant = st.get("mfd_gate", null)
	if g is Dictionary:
		if bool((g as Dictionary).get("done", false)):
			st.erase("mfd_gate")
			return false
		return true
	if def_z < 0 or def_z >= 5 or zone_idx(duel, def_p & 1, def_z) == 0 or is_skill_drain_active(duel):
		return false
	if not has_faceup_id(duel, def_p & 1, 2616) or net_role(duel, def_p) != "":
		return false
	var gate: Dictionary = {"done": false}
	st["mfd_gate"] = gate
	var victim: int = atk_p & 1
	var destroy_all := func() -> void:
		for zz in 11:
			if zone_idx(duel, victim, zz) != 0:
				destroy_zone(duel, victim, zz)
		gate["done"] = true
	var skip := func() -> void:
		gate["done"] = true
	st["mfd_handled"] = true
	if not ask_or_queue(duel, def_p, func() -> bool: return ask_optional(duel, def_p, effect_prompt(duel, 2616), destroy_all, skip)):
		destroy_all.call()
	return not bool(gate["done"])


## Tyrant Dragon (2785, c94568601): a Trap effect that targets it on the field is negated (the effect does not apply) and that Trap is
## destroyed. Only covers targets chosen through choose_zone_then (the callback is skipped); a Continuous Trap is destroyed, a Normal
## Trap goes to the GY by itself after resolving. `trap` is [p, z, cid] of the resolving Trap, or empty when it is not a Trap effect.
static func _tyrant_negates_trap(duel, target_p: int, target_z: int, trap: Variant) -> bool:
	if not (trap is Array) or (trap as Array).size() < 3 or target_z < 0 or target_z >= 5 or is_skill_drain_active(duel):
		return false
	var tidx: int = zone_idx(duel, target_p & 1, target_z)
	if tidx == 0 or raw_id(duel, tidx) != 2785 or not is_face_up(duel, target_p & 1, target_z):
		return false
	var tp: int = int((trap as Array)[0]) & 1
	var tz: int = int((trap as Array)[1])
	var tcid: int = int((trap as Array)[2])
	if tz >= 5 and tz <= 10 and zone_idx(duel, tp, tz) != 0 and zone_id(duel, tp, tz) == tcid and csub(duel, zone_idx(duel, tp, tz)) == 4:
		destroy_zone(duel, tp, tz)
	return true


static func is_umi_active(duel) -> bool:
	return (
		has_faceup_id(duel, 0, 2697) or has_faceup_id(duel, 1, 2697)
		or has_faceup_id(duel, 0, NATIVE_UMI) or has_faceup_id(duel, 1, NATIVE_UMI)
		or (not has_faceup_field_spell(duel) and (has_faceup_id(duel, 0, 2816) or has_faceup_id(duel, 1, 2816)))
	)


## Maiden of the Aqua (2816): "While there is no face-up Field Spell..." - true si alguna zona
## de magia de campo (10) tiene una carta boca arriba.
static func has_faceup_field_spell(duel) -> bool:
	for p in 2:
		if zone_idx(duel, p, LOC_FIELD_SPELL) != 0 and is_face_up(duel, p, LOC_FIELD_SPELL):
			return true
	return false


## A card "you can place a Spell Counter on" is a card whose own printed text lets it HOLD one, read from the
## card row's can_hold_spell_counter flag through CardDB (the table the duel reads) and never from a list typed at
## the call site. That rule used to be written three times - 2927 at custom_effects_traps.gd, 2898 and 2903 at
## custom_effects_monsters_2.gd - and the three copies disagreed about Armor Exe (2895): 2927's included it, the
## other two did not. Armor Exe is NOT a host. Its printed text is "remove 1 Spell Counter on your side of the
## field", not "from this card" (checked against four card databases on 2026-12-10, all four identical), and
## custom_effects_monsters_2.gd:4747 removes one from the side rather than from itself, so the two that excluded it
## were right and 2927's list was the defect. A card that is not face-up, a row without the flag, or a pack that is
## not loaded all answer false: a missing flag makes NO card a host, which shows up as counters that stop being
## placed rather than as a counter placed on the wrong card.
static func can_hold_spell_counter(duel, p: int, z: int) -> bool:
	if z < 0 or zone_idx(duel, p & 1, z) == 0 or not is_face_up(duel, p & 1, z):
		return false
	var loop = Engine.get_main_loop()
	var root = loop.get("root") if loop != null else null
	var db = root.get_node_or_null("CardDB") if root != null else null
	if db == null or not db.has_method("by_id"):
		return false
	var row: Dictionary = db.by_id(raw_id(duel, zone_idx(duel, p & 1, z)))
	if row.is_empty():
		return false
	return bool(row.get("can_hold_spell_counter", false))


static func has_toon_world(duel, p := -1) -> bool:
	if p >= 0:
		return has_faceup_id(duel, p & 1, NATIVE_TOON_WORLD)
	return has_faceup_id(duel, 0, NATIVE_TOON_WORLD) or has_faceup_id(duel, 1, NATIVE_TOON_WORLD)


static func is_divine_beast(duel, idx: int) -> bool:
	var cid = raw_id(duel, idx)
	return ctype(duel, idx) == 0x18 or cid in EGYPTIAN_GOD_IDS or cid in [2503, 2504, 2505, 2664]


## Millennium Revelation (2610): ids of The Winged Dragon of Ra (custom 2501, original 1912).
const RA_IDS := [2501, 1912]


## True while Millennium Revelation's second effect lets player p Monster Reborn Ra this turn.
static func can_reborn_ra(duel, p: int, cid: int) -> bool:
	return cid in RA_IDS and int(pflags(duel, p & 1).get("reborn_ra_turn", -1)) == turn_number(duel)
## Egyptian Gods (Obelisk 2500, Ra 2501, Slifer 2502): printed text, no effect or card can be activated in response to
## the Normal Summon of the card. The summon/chain-response window (events 5) is not opened at all when the summoned
## card (descriptor p / zone) is one of them. Shared by Core (f552090) and Joey (f597a00).
static func summon_window_closed_for_god(duel, ev_code: int, sp: int, sz: int) -> bool:
	if ev_code != 5 or sz < 0 or sz > 4:
		return false
	var ix: int = zone_idx(duel, sp & 1, sz)
	if ix == 0:
		return false
	return raw_id(duel, ix) in EGYPTIAN_GOD_IDS


static func is_divine_beast_cid(duel, cid: int) -> bool:
	if cid in EGYPTIAN_GOD_IDS or cid in [2503, 2504, 2505, 2664]:
		return true
	var idx: int = card_idx(duel, cid)
	return idx > 0 and ctype(duel, idx) == 0x18


## Soul Crossing (2649): si la Invocacion de Tributo uso monstruos del rival, hasta el final del
## siguiente turno su dueño solo puede activar 1 carta o efecto por turno, sin contar los efectos
## de monstruos Divine-Beast. El cerrojo vive en pflags; el recuento se reinicia cada turno.
static func sc_apply_lock(duel, p: int) -> void:
	var pf: Dictionary = pflags(duel, p & 1)
	var t: int = turn_number(duel)
	pf["sc_lock_until"] = t + 1
	# La cuenta empieza al resolverse (spec CardScripts c5253985): ni la propia Soul Crossing ni
	# lo activado antes en ese turno cuentan; queda 1 activacion para este turno y 1 para el siguiente.
	pf["sc_count_turn"] = t
	pf["sc_count"] = 0


static func sc_lock_active(duel, p: int) -> bool:
	return int(pflags(duel, p & 1).get("sc_lock_until", -1)) >= turn_number(duel)


## Llamar al comprometer una activacion (entrada en la lista de efectos o resolucion directa).
static func note_activation(duel, p: int, cid: int) -> void:
	if cid <= 0 or is_divine_beast_cid(duel, cid):
		return
	# Super Polymerization (4011) is COMMITTED here, so this is where its chain-scoped response lock starts: before
	# any response to the activation can be offered, and on every route that activates a card (this is the choke
	# point the two engines share).
	if cid == 4011:
		lock_chain_response(duel)
	var pf: Dictionary = pflags(duel, p & 1)
	var t: int = turn_number(duel)
	if int(pf.get("sc_count_turn", -1)) != t:
		pf["sc_count_turn"] = t
		pf["sc_count"] = 0
	pf["sc_count"] = int(pf.get("sc_count", 0)) + 1


## True cuando `p` ya gasto su unica activacion del turno bajo el cerrojo de Soul Crossing.
static func activation_locked(duel, p: int) -> bool:
	if not sc_lock_active(duel, p):
		return false
	var pf: Dictionary = pflags(duel, p & 1)
	if int(pf.get("sc_count_turn", -1)) != turn_number(duel):
		return false
	return int(pf.get("sc_count", 0)) >= 1


## SHARED RESPONSE LOCK (3940 Eternal Favorite, 3946 Spell Canceller). One predicate, read at EVERY activation
## choke point, so a card that sets the lock cannot leave a route open - activation_locked above is card-specific
## (Soul Crossing counters) and a second lock read at only some sites is how a card stays silently playable.
## The flag is stamped with the turn number: a lock left over from an earlier turn cannot silence a later one.
## TWO LOCKS, TWO SCOPES (2026-12-26). The turn-scoped flag above answers "for the rest of this turn". Super
## Polymerization (4011) needs the other scope: "Neither player can activate cards or effects in response to this
## card's activation", which ends when the chain it started finishes, not when the turn does. chain_response_locked
## is that lock: set when the card is committed (note_activation), cleared by the engine at its chain-empty
## transition on BOTH engines (duel_port_f.gd's two clear_native_chain_cards sites and joey_port_w.gd f5bbe40's two
## branches). A POLL WOULD BE WRONG: a chain that opens and resolves inside one engine call never crosses a frame,
## so only a clear that runs at the transition itself can see it. It applies to BOTH players, which is what
## "neither player" means - the turn-scoped one is per player because those cards say "your opponent cannot".
static func response_locked(duel, p: int) -> bool:
	if chain_response_locked(duel):
		return true
	var pf: Dictionary = pflags(duel, p & 1)
	return int(pf.get("response_lock_turn", -1)) == turn_number(duel)


## Super Polymerization (4011): "Neither player can activate cards or effects in response to this card's
## activation". A chain-scoped lock, held from the activation until the engine drops the chain it belongs to.
## IT LIVES IN pflags ON BOTH PLAYERS, not in state(duel), for two reasons: it is a fact both machines must agree on,
## and set_pflag_net is the tree's one replicated flag route, so the lock reaches the peer with the rest of the
## per-player state. Written as true/false rather than set/erase so a cell can read the key in both directions.
static func lock_chain_response(duel) -> void:
	for lp in 2:
		set_pflag_net(duel, lp, "chain_resp_lock", true)


static func clear_chain_response_lock(duel) -> void:
	for lp in 2:
		if pflags(duel, lp).has("chain_resp_lock"):
			set_pflag_net(duel, lp, "chain_resp_lock", false)


static func chain_response_locked(duel) -> bool:
	return bool(pflags(duel, 0).get("chain_resp_lock", false)) or bool(pflags(duel, 1).get("chain_resp_lock", false))

## 2622 Obliterate!!! Blaze: "also you cannot activate other cards' effects for the rest of this turn". The flag is
## written by that card's own resolve and expires with the turn counter, like locked_st_until_ep. locked_st_until_ep
## alone only reaches the Spell and Trap can_activate gates; this one is read by CustomCardEffects.can_activate, which
## is the gate every custom card and effect goes through, monster effects included.
static func other_effects_locked(duel, p: int) -> bool:
	return int(pflags(duel, p & 1).get("no_other_effects_turn", -1)) == turn_number(duel)


static func total_field_cards(duel, p: int) -> int:
	return count_monsters(duel, p, false) + count_st(duel, p, true)


static func count_total_monsters_on_field(duel) -> int:
	return count_monsters(duel, 0, false) + count_monsters(duel, 1, false)


static func find_zone_of_id(duel, p: int, cid: int, face_up_only := true) -> int:
	for z in 11:
		if zone_idx(duel, p, z) != 0 and (not face_up_only or is_face_up(duel, p, z)) and zone_id(duel, p, z) == cid:
			return z
	return -1


static func find_pile_index_by_id(duel, p: int, loc: int, cid: int) -> int:
	for i in pile_count(duel, p, loc):
		if raw_id(duel, pile_idx(duel, p, loc, i)) == cid:
			return i
	return -1


## Select the source of a named card when the effect permits both Deck and Graveyard.
## A single legal source needs no menu. On a delayed answer, resolve the index again
## instead of using the index the card happened to occupy when the choice was shown.
static func choose_named_deck_or_gy(duel, p: int, cid: int, title: String, take: Callable) -> void:
	var deck := find_pile_index_by_id(duel, p, LOC_DECK, cid) >= 0
	var grave := not is_necrovalley_active(duel) and find_pile_index_by_id(duel, p, LOC_GRAVE, cid) >= 0
	var take_at := func(src: int) -> void:
		if src == LOC_GRAVE and is_necrovalley_active(duel):
			return
		var i := find_pile_index_by_id(duel, p, src, cid)
		if i >= 0:
			take.call(src, i)
	if deck and grave:
		var labels := [lang_text("مجموعتك", "Tu Deck", "Your Deck"), lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
		if ask_or_queue(duel, p, func() -> bool:
			return ask_pick(duel, p, title, labels, [LOC_DECK, LOC_GRAVE], take_at)):
			return
	if deck or grave:
		take_at.call(LOC_DECK if deck else LOC_GRAVE)



## Pick ONE row out of several piles. `rows` is an Array of [loc, index] pairs the CALLER has already filtered: a
## pile index for a pile location (hand, GY, Deck, banish, fusion), or a ZONE number for LOC_FIELD_MONSTER. Each
## row says where it came from in its own label, and DUPLICATE CARD IDS STAY SEPARATE ROWS - each row is a distinct
## (loc, index), so nothing here dedupes by id and the player can tell two copies apart by the location beside them.
## A single row needs no question. The list is the same ask_pick window pick_pile_then uses (arbitrary labels and
## tokens), so this adds no window of its own; without a local player to ask, the first row is taken, which is the
## scoring fallback the other pickers use.
static func choose_rows_then(duel, p: int, rows: Array, title: String, take: Callable, cancelable := false) -> void:
	if rows.is_empty():
		return
	# ONE ROW IS STILL A QUESTION (2026-12-20). This was a second one-row shortcut inside the same function - the
	# one below on labels.size() was the first - so a single row was taken with no window twice over. Both are gone;
	# an empty row list still returns above, which is the zero-option case that must not ask.
	var labels: Array = []
	var tokens: Array = []
	for r in rows.size():
		var loc: int = int(rows[r][0])
		var ix: int = int(rows[r][1])
		var rid: int = 0
		if loc == LOC_FIELD_MONSTER:
			rid = zone_id(duel, p, ix)
		else:
			if ix < 0 or ix >= pile_count(duel, p, loc):
				continue
			rid = raw_id(duel, pile_idx(duel, p, loc, ix))
		if rid == 0:
			continue
		labels.append("%s · %s" % [display_name(duel, rid), _loc_word(loc)])
		tokens.append(r)
	# A single row is still a question (2026-12-20); no rows at all is the early return above, so a zero-option
	# case still resolves without a window.
	if labels.is_empty():
		return
	if ask_or_queue(duel, p, func() -> bool:
			return ask_pick(duel, p, title, labels, tokens, func(row_i: int) -> void:
				if row_i < 0 or row_i >= rows.size():
					return
				take.call(int(rows[row_i][0]), int(rows[row_i][1])), 0, cancelable)):
		return
	take.call(int(rows[0][0]), int(rows[0][1]))


## True when EITHER of two piles holds a card the filter accepts. No window: this is the offer gate's question - may this
## effect be activated at all - not the player's, so it must never draw a list. Same filter signature as choose_pile_card
## (duel, card_idx, pile_index) so one predicate can be handed to both this and choose_two_piles_then unchanged.
static func two_pile_has_candidate(duel, p: int, loc_a: int, loc_b: int, filter: Callable) -> bool:
	p &= 1
	for loc in [loc_a, loc_b]:
		for i in pile_count(duel, p, int(loc)):
			var idx: int = pile_idx(duel, p, int(loc), i)
			if idx != 0 and filter.call(duel, idx, i):
				return true
	return false


## ONE LIST OVER TWO PILES (2026-12-25). ADDITIVE: this is a new picker beside choose_pile_then and choose_rows_then and it
## changes neither of them. Cards like 2560 Infernal Rage print "from your Deck or Extra Deck", and no existing picker can
## say that: choose_pile_then searches one pile, and choose_rows_then takes rows the caller has already resolved. Here the
## caller names two piles and ONE predicate; that predicate is applied identically to both - the two loops below are the
## whole of the search and there is no per-pile branch - and every row carries the pile it came from, so `take` receives
## (loc, i) and the effect summons from the pile the player actually chose. One row is still a question (his rule,
## 2026-12-20: even a single legal option is asked); zero rows returns without a window, which is the one case that must
## not ask.
static func choose_two_piles_then(duel, p: int, loc_a: int, loc_b: int, filter: Callable, title: String, take: Callable, cancelable := false) -> void:
	p &= 1
	var rows: Array = []    # [loc, pile_index] per row, in list order
	var labels: Array = []
	var tokens: Array = []
	for loc in [loc_a, loc_b]:
		var l: int = int(loc)
		var word: String = _two_pile_word(l)
		for i in pile_count(duel, p, l):
			var idx: int = pile_idx(duel, p, l, i)
			if idx == 0:
				continue
			if not filter.call(duel, idx, i):
				continue
			rows.append([l, i])
			labels.append("%s · %s" % [display_name(duel, raw_id(duel, idx)), word])
			tokens.append(rows.size() - 1)
	if rows.is_empty():
		return
	var on_row := func(row_i: int) -> void:
		if row_i < 0 or row_i >= rows.size():
			return
		take.call(int(rows[row_i][0]), int(rows[row_i][1]))
	if ask_or_queue(duel, p, func() -> bool: return ask_pick(duel, p, title, labels, tokens, on_row, 0, cancelable)):
		return
	# Nobody to ask (CPU seat, net, replay, headless): row 0, the same policy every other picker uses for that seat.
	on_row.call(0)


## The pile word a two-pile row carries. _loc_word answers for the piles choose_rows_then labels and has no Extra Deck
## word, so the Extra Deck gets its own here rather than by editing a word an existing picker already prints.
static func _two_pile_word(loc: int) -> String:
	if loc == LOC_FUSION:
		return lang_text("المجموعة الإضافية", "Deck Extra", "Extra Deck")
	if loc == LOC_DECK:
		return lang_text("المجموعة", "Deck", "Deck")
	return _loc_word(loc)


## The location word a row label carries, so two copies of one card in two places read differently.
static func _loc_word(loc: int) -> String:
	match loc:
		LOC_HAND:
			return lang_text("اليد", "Mano", "Hand")
		LOC_GRAVE:
			return lang_text("المقبرة", "Cementerio", "GY")
		LOC_DECK:
			return lang_text("المجموعة", "Deck", "Deck")
		LOC_BANISH:
			return lang_text("المنفي", "Desterrado", "Banished")
		LOC_FIELD_MONSTER:
			return lang_text("الملعب", "Campo", "Field")
	return lang_text("الملعب", "Campo", "Field")
## Banishes the monster `cid` of player `p` from the Graveyard. The Core engine sends a battle-destroyed monster to
## the GY after the battle hooks run, so when it is not there yet the banish is kept and retried (same turn only).
static func banish_destroyed_from_gy(duel, p: int, cid: int) -> void:
	var gi: int = find_pile_index_by_id(duel, p, LOC_GRAVE, cid)
	if gi >= 0:
		banish_from_pile(duel, p, LOC_GRAVE, gi)
		return
	var pend: Array = state(duel).get_or_add("pending_gy_banish", [])
	pend.append([p & 1, cid, turn_number(duel)])


## Returns the card `cid` of player `p` from the Graveyard to the hand ("when destroyed and sent to the GY: return it to your hand").
## Core sends a destroyed card to the GY after its destroyed hooks run, so when it is not there yet the return is kept and retried
## (same turn only) by process_pending_gy_banish, which destroy_zone also runs once the card has landed.
static func return_destroyed_to_hand_from_gy(duel, p: int, cid: int) -> void:
	var gi: int = find_pile_index_by_id(duel, p, LOC_GRAVE, cid)
	if gi >= 0:
		move_pile_card(duel, p, LOC_GRAVE, gi, p, LOC_HAND)
		return
	state(duel).get_or_add("pending_gy_banish", []).append([p & 1, cid, turn_number(duel), "hand"])


static func process_pending_gy_banish(duel) -> void:
	# Guarded BEFORE the default: `get(key, [])` builds an Array literal on every call, and this function runs on every
	# phase tick (sweep_empty_zone_state drains the queue there), so the empty case must not allocate at all. One dict
	# has() and a return is the whole cost of a tick with nothing pending.
	# BATTLE-DESTRUCTION ASKS (3137, and anything that hangs off the same hook). The battle route dispatches
	# on_destroyed before the engine has landed the destroyed card in the Graveyard, and after_destroy_asks looks the
	# destroyed card up in the Graveyard by id - so the ask is queued there and drained here, once it has landed.
	# Same shape and same drain as the Crystal Beast placement below, which has the same problem on the effect route.
	if state(duel).has("pending_battle_asks"):
		var pbq: Array = state(duel).get("pending_battle_asks", [])
		var pbkeep: Array = []
		var pbrun: Array = []
		for pb in pbq:
			var pbp: int = int(pb[0])
			var pbz: int = int(pb[1])
			var pbc: int = int(pb[2])
			if find_pile_index_by_id(duel, pbp, LOC_GRAVE, pbc) >= 0:
				pbrun.append(pb)
			elif int(pb[3]) == turn_number(duel):
				pbkeep.append(pb)
		# THE QUEUE IS EMPTIED BEFORE THE ASKS RUN, not after. after_destroy_asks ends with a call to this same
		# function, so with the entry still in the queue the nested drain found it again and asked a SECOND time for
		# one destruction - measured 2026-12-13 on the Joey effect route, where the second window answered itself
		# YES and undid the player's No. Draining first makes the re-entry see an empty queue.
		state(duel)["pending_battle_asks"] = pbkeep
		for pb2 in pbrun:
			# WHICH ENTRIES CARRY AN ELIGIBILITY, and why the default is true: the battle route (custom_card_effects.gd,
			# on_destroyed) pushes FOUR elements and has already stamped the eligibility itself, so true is its answer.
			# The Joey effect route (joey_port_o.gd, f576960) pushes FIVE, the fifth being the gate read off the zone
			# before the card left it - and there true would ask about every destroyed monster rather than only a
			# Dragon, so a new caller must say which shape it writes instead of copying either one.
			var pbelig: bool = true
			if (pb2 as Array).size() > 4:
				pbelig = bool(pb2[4])
			after_destroy_asks(duel, int(pb2[0]), int(pb2[1]), int(pb2[2]), pbelig)
	if not state(duel).has("pending_gy_banish"):
		return
	var pend: Array = state(duel).get("pending_gy_banish", [])
	if pend.is_empty():
		return
	var keep: Array = []
	for e in pend:
		var gi: int = find_pile_index_by_id(duel, int(e[0]), LOC_GRAVE, int(e[1]))
		if gi >= 0 and e.size() > 3 and str(e[3]) == "crystal":
			# Crystal Beast placement, drained once the card has landed: face-up in the Spell/Trap Zone as a
			# Continuous Spell, the text of 3924-3930.
			var cz: int = set_st_from_pile(duel, int(e[0]), LOC_GRAVE, gi, int(e[0]), true)
			if cz < 5:
				keep.append(e)
			else:
				# set_st_from_pile is generic and must not mark every Spell it places; the ONE writer for a Crystal
				# Beast placed as a Continuous Spell is mark_continuous_spell, and without it the card SITS in the
				# S/T zone with cspell_mask 0 - which is what the committed cell caught.
				mark_continuous_spell(duel, int(e[0]), cz, int(e[4]) if e.size() > 4 else -1)
		elif gi >= 0 and e.size() > 3 and str(e[3]) == "hand":
			move_pile_card(duel, int(e[0]), LOC_GRAVE, gi, int(e[0]), LOC_HAND)
		elif gi >= 0:
			banish_from_pile(duel, int(e[0]), LOC_GRAVE, gi)
		elif int(e[2]) == turn_number(duel):
			keep.append(e)
	state(duel)["pending_gy_banish"] = keep


static func pay_half_lp(duel, p: int) -> int:
	var lp = get_lp(duel, p)
	var cost := int(lp / 2)
	if is_joey(duel):
		if cost > 0:
			duel.f5784e0(p & 1, mini(cost, 0xffff))
	else:
		set_lp(duel, p, lp - cost)
		if duel.has_method("present"):
			duel.present("lp_total", {"p": p & 1, "from": lp, "to": lp - cost, "amount": -cost, "native_silent": false})
	record_lp_paid(duel, p, cost)
	return cost


static func record_lp_paid(duel, p: int, amount: int) -> void:
	if amount <= 0:
		return
	var pf = pflags(duel, p)
	var t = turn_number(duel)
	if int(pf.get("lp_paid_turn_id", -1)) != t:
		pf["lp_paid_last_turn"] = int(pf.get("lp_paid_this_turn", 0))
		pf["lp_paid_this_turn"] = 0
		pf["lp_paid_turn_id"] = t
	pf["lp_paid_this_turn"] = int(pf.get("lp_paid_this_turn", 0)) + amount
	_brain_controller_lp_trigger(duel, p)


## Brain Controller (2523): "Si pagas LP (excepto durante la Damage Step): puedes seleccionar 1
## monstruo boca arriba en el Campo y declarar un Nivel de 1 a 8; ese monstruo se convierte en ese
## Nivel". Se engancha aqui porque record_lp_paid centraliza TODO pago de LP de la capa custom
## (costes y efectos, Core y Joey). Una vez por turno (ranura opt 2; la busqueda usa la hopt).
static func _brain_controller_lp_trigger(duel, p: int) -> void:
	p &= 1
	if bool(state(duel).get("in_damage_step", false)):
		return
	if is_skill_drain_active(duel):
		return
	if not can_opt(duel, p, 2523, 2):
		return
	var bc_z := -1
	for zz in 5:
		if zone_idx(duel, p, zz) != 0 and zone_id(duel, p, zz) == 2523 and is_face_up(duel, p, zz):
			bc_z = zz
			break
	if bc_z < 0:
		return
	var has_target := false
	for pl in 2:
		for zz in 5:
			if zone_idx(duel, pl, zz) != 0 and is_face_up(duel, pl, zz):
				has_target = true
	if not has_target:
		return
	var run := func() -> void:
		if not can_opt(duel, p, 2523, 2):
			return
		mark_opt(duel, p, 2523, 2)
		var on_target := func(tgt) -> void:
			var tp: int = int(tgt["p"]) & 1
			var tz: int = int(tgt["z"])
			var on_level := func(lv) -> void:
				zflags(duel, tp, tz)["set_level_to"] = int(lv)
				sync_visuals(duel)
			# Como el script oficial (AnnounceLevel con la actual excluida): no se puede
			# declarar el Nivel que el monstruo ya tiene.
			var cur_lv: int = monster_level(duel, int(tgt["idx"]))
			var labels: Array = []
			var levels: Array = []
			for lv in range(1, 9):
				if lv == cur_lv:
					continue
				labels.append(str(lv))
				levels.append(lv)
			var title: String = lang_text("أعلن عن مستوى من 1 إلى 8", "Declara un Nivel de 1 a 8", "Declare a Level from 1 to 8")
			if levels.is_empty():
				return
			if not ask_or_queue(duel, p, func() -> bool: return ask_pick(duel, p, title, labels, levels, on_level)):
				on_level.call(levels[0])
		choose_zone_then(duel, p, func(d, _pl, zz, _idx): return zz < 5 and is_face_up(d, _pl, zz), true, true, on_target)
	optional_effect(duel, p, 2523, run)


static func roll_raw_die(duel) -> int:
	if duel.rng != null:
		return (custom_rand(duel) % 6) + 1
	return (randi() % 6) + 1


static func total_spell_counters(duel, p := -1) -> int:
	var st = state(duel)
	var total = 0
	for k in st["counters"].keys():
		var parts := str(k).split(":")
		if parts.size() >= 3 and parts[2] == "spell":
			if p < 0 or int(parts[0]) == (p & 1):
				total += int(st["counters"][k])
	return total


static func remove_spell_counters(duel, p: int, need: int) -> bool:
	if total_spell_counters(duel, p) < need:
		return false
	var st = state(duel)
	var rem = need
	for k in st["counters"].keys():
		if rem <= 0:
			break
		var parts := str(k).split(":")
		if parts.size() >= 3 and parts[2] == "spell" and (p < 0 or int(parts[0]) == (p & 1)):
			var cur := int(st["counters"][k])
			if cur <= 0:
				continue
			var take = mini(cur, rem)
			st["counters"][k] = cur - take
			rem -= take
			var owner_p := int(parts[0])
			var tz := int(parts[1])
			if tz >= 5 and zone_id(duel, owner_p, tz) == 2927 and st["counters"][k] == 0:
				destroy_zone(duel, owner_p, tz)
	return rem == 0


static func equip_count_on_monster(duel, p: int, z: int) -> int:
	var st = state(duel)
	var n = 0
	for ek in st["equip_links"].keys():
		var link: Dictionary = st["equip_links"][ek]
		if int(link.get("target_p", -1)) == (p & 1) and int(link.get("target_z", -1)) == z:
			n += 1
	if not is_joey(duel):
		var zn = DuelMem.zone(p & 1, z)
		n = maxi(n, duel.m.u16(zn + 0x88))
	else:
		var zo = JoeyMem.zone(p & 1, z)
		n = maxi(n, duel.m.u16(zo + JoeyMem.Z_LINKS_N))
	return n


static func discard_matching_hand(duel, p: int, filter: Callable) -> int:
	var i = choose_pile_card(duel, p, LOC_HAND, filter, false)
	if i < 0:
		return 0
	return discard_hand_slot(duel, p, i, 1)


## Eslabones ya anadidos a la cadena en curso (Core: lista activa 0xa15e80, contador 0xa15fc0;
## Joey: lista en construccion 0xa558c0, contador 0xa55c84). Lo usa el "Eslabon 3+" de LV9.
## Card id of the native effect that entered the chain at `index`, recorded by f53b960 when the link was
## added. The map is cleared when the engine transfers the pending links into the resolution block
## (f53d550), so an id can never outlive the resolution it belongs to.
static func note_native_chain_card(duel, index: int, cid: int) -> void:
	state(duel).get_or_add("native_chain_ids", {})[str(index)] = cid


static func native_chain_card(duel, index: int) -> int:
	return int(state(duel).get("native_chain_ids", {}).get(str(index), 0))


static func clear_native_chain_cards(duel) -> void:
	state(duel).get_or_add("native_chain_ids", {}).clear()


static func chain_depth(duel) -> int:
	if is_joey(duel):
		return duel.m.u16(0xa55c84)
	return duel.m.u16(0xa15fc0)


## Indice (0-based) del eslabon que el motor esta resolviendo ahora mismo (-1 si no hay cadena o no se
## puede saber). Core: el bucle de resolucion lleva el cursor en 0xa15fcf sobre la lista 0xa15e80 con paso
## 0x14 (ver f53c2a0, que lee la entrada con ese cursor y lo incrementa al terminar el eslabon). Joey: su
## cursor de resolucion no esta identificado todavia, asi que se informa -1 en vez de adivinar.
static func resolving_chain_entry(duel) -> int:
	if is_joey(duel):
		return -1
	var n: int = duel.m.u16(0xa15fc0)
	var i: int = duel.m.u8(0xa15fcf)
	if i < 0 or i >= n:
		return -1
	return i


## Jugador del ultimo eslabon anadido a la cadena (-1 si no hay cadena).
static func chain_last_player(duel) -> int:
	var n := chain_depth(duel)
	if n <= 0:
		return -1
	if is_joey(duel):
		return duel.m.u16(0xa558c0 + (n - 1) * 20 + 2) & 1
	return duel.m.u16(0xa15e80 + (n - 1) * 0x14 + 2) & 1


## THE CHAIN-LINK POST (2026-12-14). ONE poll, in the pass every frame already runs (CustomCardEffects.on_phase_tick
## is called from Duel.frame on both branches), because the chain array is the single place every activation lands -
## native or custom, either player, both engines - and there is no single "activation committed" call site in the port
## to hang it on. f551a40 is a legality PREDICATE and is probed many times per offer, so posting from there would fire
## on candidates that were never activated.
## The marker is keyed on the chain DEPTH: a per-frame loop cannot post the same link twice, and a chain that ends
## (depth back to 0) resets it so the next chain's first link posts. The card index is the entry's own u16 at +0, the
## same field custom_duel_ops.gd:8432-8453 reads; the player is chain_last_player's, which already handles both engines.
static func chain_notify_new_link(duel) -> void:
	var n: int = chain_depth(duel)
	var st: Dictionary = state(duel)
	var seen: int = int(st.get("chain_notified_depth", 0))
	if n <= seen:
		if n < seen:
			st["chain_notified_depth"] = n
		return
	# The marker is written only AFTER a post succeeds: it used to be set before the player read, so a tick that
	# arrived while the entry was still incomplete recorded the depth as seen and the link was lost for good.
	var p: int = chain_last_player(duel)
	if p < 0:
		return
	st["chain_notified_depth"] = n
	var base: int = 0xa558c0 if is_joey(duel) else 0xa15e80
	var stride: int = 20 if is_joey(duel) else 0x14
	var idx: int = int(duel.m.u16(base + (n - 1) * stride))
	var cid: int = raw_id(duel, idx) if idx != 0 else 0
	st["chain_notified"] = {"depth": n, "p": p, "cid": cid, "link": n - 1}
	CustomCardEffects.on_chain_link(duel, p, cid, n - 1)


## Winged Kuriboh LV9 (2684) boca arriba y no anulada por Skill Drain: las Magicas activadas
## se excluyen en vez de mandarse al Cementerio.
static func lv9_banish_active(duel) -> bool:
	if is_skill_drain_active(duel):
		return false
	return has_faceup_id(duel, 0, 2684) or has_faceup_id(duel, 1, 2684)


## Anula el eslabon y destruye la carta que lo origino, pero solo cuando esa carta esta identificada sin
## ambiguedad. Con entrada de cadena, negate_chain_entry ya destruye la carta que la entrada nombra. Sin
## entrada (resolucion llamada directamente), se usa la carta que la resolucion dejo en el estado, y solo si
## sigue en el campo con ese mismo id. Si no se puede identificar, se anula sin destruir y queda la marca
## negate_destroy_skipped: una destruccion equivocada es peor que una que falta.
## Marca de "esta eleccion quedo anulada en esta resolucion": la pone la rama que niega y la lee el cierre de
## choose_zone_then para no aplicar el efecto. Se compara con resolution_seq, asi que no sobrevive a la
## resolucion siguiente.
static func mark_pick_negated(duel, p: int, z: int) -> void:
	state(duel)["negated_pick"] = {"seq": int(state(duel).get("resolution_seq", 0)), "p": p & 1, "z": z}


static func pick_was_negated(duel, p: int, z: int) -> bool:
	var st: Dictionary = state(duel)
	var np: Variant = st.get("negated_pick", null)
	if not (np is Dictionary):
		return false
	var d: Dictionary = np
	return int(d.get("seq", -1)) == int(st.get("resolution_seq", 0)) and int(d.get("p", -1)) == (p & 1) and int(d.get("z", -1)) == z


## "Does this chain entry's activation target a card in the Graveyard?" - Hero's Rule 2 (3684).
## The Core chain entry keeps its target as a player byte and a LOCATION byte, and duel_mem.gd names the
## locations: 0-10 are the field zones, then LOC_HAND 11, LOC_FUSION 12, LOC_DECK 13, LOC_GRAVE 14,
## LOC_BANISH 15. build_core_ctx reads these same bytes for the link it is building but keeps only field
## targets (target_p/target_z for z < 5, targets_1_st for 5..9), so a Graveyard target was read and
## dropped. This reads the entry the response is aimed at (ctx["target_link"]), not the responder's own.
## FAILS CLOSED: no recorded target, or any location other than LOC_GRAVE, is false. A card that negates
## something it should not is worse than a card that misses one.
static func negate_entry_and_source(duel, entry_idx: int) -> void:
	var st: Dictionary = state(duel)
	if entry_idx >= 0:
		negate_chain_entry(duel, entry_idx, true)
		return
	var src: Variant = st.get("resolving_card", null)
	if src is Dictionary:
		var sp: int = int(src.get("p", -1))
		var sz: int = int(src.get("z", -1))
		var scid: int = int(src.get("cid", 0))
		if sp >= 0 and sp <= 1 and sz >= 0 and sz <= 10:
			var zidx: int = zone_idx(duel, sp, sz)
			if zidx != 0 and raw_id(duel, zidx) == scid:
				destroy_zone(duel, sp, sz)
				st["negate_destroyed_source"] = [sp, sz, scid]
				return
	st["negate_destroy_skipped"] = true


static func negate_chain_entry(duel, target_entry_idx: int, destroy_card := true) -> void:
	if is_joey(duel):
		if target_entry_idx < 0:
			return
		var j_entry: int = target_entry_idx if target_entry_idx >= 0xa55b40 else (0xa55b40 + target_entry_idx * 20)
		duel.m.set_u16(j_entry + 4, duel.m.u16(j_entry + 4) | 4)
		if destroy_card:
			var j_ref: int = duel.m.u16(j_entry + 2)
			var j_tp: int = ((j_ref >> 14) & 1) ^ (j_ref & 1)
			var j_tz: int = (j_ref >> 1) & 31
			if j_tz <= 10:
				destroy_zone(duel, j_tp, j_tz)
		return
	if target_entry_idx < 0:
		return
	var entry: int = target_entry_idx if target_entry_idx >= 0xa15e80 else (0xa15e80 + target_entry_idx * 0x14)
	duel.m.set_u8(entry + 4, duel.m.u8(entry + 4) | (0x0c if destroy_card else 0x04))
	if destroy_card:
		var flags: int = duel.m.u16(entry + 2)
		var tp = flags & 1
		var tloc = (flags >> 4) & 0x3f
		if tloc <= 10:
			destroy_zone(duel, tp, tloc)
