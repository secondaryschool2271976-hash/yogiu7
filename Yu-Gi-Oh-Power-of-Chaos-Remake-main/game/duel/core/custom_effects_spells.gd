class_name CustomEffectsSpells
extends RefCounted
## The shared effect-driven Extra Deck fusion primitive (hand and/or field materials, real Fusion Summon).
## See custom_fusion_extra.gd: a card with this clause is a call site here, not another copy of the four steps.
const FusionExtra := preload("res://duel/core/custom_fusion_extra.gd")
## Faithful implementations for all 146 custom Spell cards (2507..3120) across Core and Joey.

## 3937 Nightmare Pain searches "1 'Yubel', or 1 card that mentions it ... except Nightmare Pain". The name set alone
## (3230-3234) is only the first half of the printed clause; a card whose TEXT names Yubel qualifies too. Derived by
## reading every row's printed English text for the word Yubel (assets/cards/extra_cards.json, 2026-12-13), which is
## what 2563 Neos Kluger and 3296 Neos Wiseman are here for: neither is named Yubel, both name it in their materials.
## 3937 itself is excluded - the card prints "except 'Nightmare Pain'".
const YUBEL_MENTION_IDS: Array[int] = [2563, 3230, 3231, 3232, 3233, 3234, 3296, 3936, 3939, 3940, 3941]

const IDS: Array[int] = [
	# 2026-12-17 EARTHBOUND BATCH: 3995 Earthbound Immortal Revival and 3996 Dark Spirit's Mastery. 3993 Earthbound
	# Fusion, 3994 Earthbound Prison and 4002 Orichalcos Sword of Sealing are in the pool with rows and art and are NOT
	# registered here yet - their handlers are the next pass, so they sit as plain cards rather than as half-effects.
	3993, 3995, 3996,
	# 24 Dec 2026, the Yubel-deck batch: 4018 Joker's Straight. Registered for its Spell effect; its GY End Phase
	# clause is a NAMED GAP on the arm below.
	4018,
	# 2027-01-01 batch: 4019 Allure of Darkness. Its two halves are 'banish' and 'send', neither of which is a
	# discard, so neither goes through discard_hand_slot and no discard trigger fires from this card.
	4019,
	4013,
	4011, # Super Polymerization: discard 1, Fusion Summon using monsters from EITHER field
	4015,
	1081, # الإختيار المؤلم / Painful Choice: the engine's own five-mark list over the Deck (see _painful_choice)
	3984, # Abomination's Prison: add 1 Unchained card from the Deck, plus the Set-destroyed clause (2026-12-19)
	3983, # One Day of Peace: each player draws 1; neither player takes damage until the end of the opponent's next turn.
	3937, # Nightmare Pain: Main Phase effect, destroy a DARK monster to add a Yubel card.
	3938, # Opening of the Spirit Gates: activation search for the three Sacred Beasts.
	3941, # Nightmare Throne: on activation, take a Fiend with 0 ATK/DEF from the Deck (hand branch).
	3943, # Berserker Soul: discard the whole hand, excavate up to 8, 500 per monster. Registered 2026-12-14.
	3952, # One for One: send a monster from hand to GY, Special Summon a Level 1 from hand or Deck.
	3953, # Mature Chronicle: Chronicle Counters on Yubel Special Summons, five removable effects.
	3987, # Tokusano Shinkyojin: send monster(s) whose total Levels equal exactly 10 to the GY, then draw 2.
	3691,
	# Base-pack ids (NATIVE_OVERRIDES): the equip-to-the-opponent shape, Snatch Steal and Germ Infection.
	1068, 1046,
	# 1023 Tribute to the Doomed: 'Discard 1 card, then target 1 monster on the field; destroy that target.' A
	# Normal Spell with a discard COST and a target fixed when the card is activated, so its gate needs both a
	# card to pay with and a monster to point at.
	1023,
	2507, 2517, 2520, 2522, 2530, 2547, 2548, 2549, 2571, 2576,
	2577, 2579, 2597, 2598, 2599, 2604, 2607, 2608, 2610, 2615,
	2619, 2622, 2645, 2646, 2647, 2649, 2653, 2654, 2655, 2656,
	2659, 2666, 2673, 2679, 2680, 2695, 2697, 2698, 2704, 2716,
	2717, 2719, 2722, 2725, 2726, 2727, 2729, 2736, 2743, 2748,
	2752, 2753, 2755, 2756, 2760, 2775, 2784, 2786, 2788, 2789,
	2793, 2804, 2806, 2807, 2808, 2809, 2810, 2830, 2831, 2834,
	2838, 2845, 2846, 2853, 2862, 2863, 2868, 2872, 2873, 2879,
	2880, 2892, 2893, 2896, 2897, 2901, 2902, 2904, 2918, 2921,
	2924, 2926, 2928, 2929, 2930, 2934, 2948, 2949, 2950, 2956,
	2958, 2961, 2963, 2964, 2972, 2977, 2984, 2988, 3003, 3004,
	3005, 3008, 3009, 3010, 3011, 3013, 3016, 3017, 3018, 3043,
	3045, 3047, 3050, 3051, 3052, 3053, 3054, 3055, 3076, 3078,
	3079, 3080, 3081, 3082, 3083, 3091, 3095, 3096, 3110, 3111,
	3112, 3114, 3117, 3118, 3119, 3120, 3130, 3132, 3134, 3135, 3137, 3143, 3144, 3155, 3156, 3160, 3161, 3162, 3170, 3171, 3176, 3181, 3254, 3255,
	3274, 3275, 3276, 3186, 3237, 3277, 3294, 3298, 3309, 3314, 3506, 3610, 3611, 3217, 3279, 3287, 3292, 3312, 3659, 3913, 3311,
	# 3910 Mischief of the Time Goddess. REGISTRATION AND FIRST CODE (2026-12-12). It was in NO IDS array and its own
	# clause did not exist: the only two sites that named it were other cards fetching it out of the Deck (3901's GY
	# effect at the resolve arm, and the can_activate arm of the same card), so handles() answered false and the card
	# was inert in every duel it was played in. Its own clause is at can_activate / resolve / on_battle_phase_end below.
	3910,
	3615, 3697, 3698, 3900, 3901, 3915, 3902, 3909, 3911, 3912,
	3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700,
	# TARGETED REGISTRATION (2026-12-10). 3798 Dark City at Midnight. Both of its printed clauses were already written
	# in this file (clause 1 is dark_city_boost at the end of the file, clause 2 is the Main Phase search in
	# can_activate and resolve) and neither could ever run: 3798 was in no IDS array, so handles() answered false and
	# the router skipped the card before can_activate was ever asked. Measured before this line, tree f9d85b14, harness
	# e8d32479 @17,278, display X11: "activate 3798 can:false" with the Field Spell face up in zone 10.
	# This entry is a TARGETED REGISTRATION and NOT a fix of the predicate. handles() still under-reports ten other
	# implemented cards: 3184, 3187, 3202, 3235, 3248, 3250, 3267, 3269, 3654, 3704. They are named in
	# todo-01M9FM3899DSZGTA08SBAFM65P. A registry repaired card by card drifts again, so the class fix is still owed.
	# CORRECTED 2026-12-11: this sentence listed 3797 as under-reported while the array two lines below registers it,
	# and a census reader who trusts the comment reports a registered card as unregistered - a false gap entering the
	# table through a comment instead of through a grep. The ten above still stand.
	# WHAT THIS REGISTRATION DOES NOT BUY: clause 3 of the same card - "If this card is destroyed: You can Special
	# Summon 1 'Destiny HERO' monster from your Deck (this is treated as a Special Summon with 'Clock Tower Prison')" -
	# is NOT implemented. on_field_spell_destroyed below is still an empty dispatcher, so a destroyed Dark City summons
	# nothing. Clauses 1 and 2 are reachable from this line; clause 3 is a separate gap and the card is not complete.
	3798,
	3797, # Clock Tower Prison: ordinary placement and the existing destruction trigger.
	# Yubel batch, 2026-12-12. Both rows were absent from the pool entirely (no row in extra_cards.json, no entry in
	# translations/arabic-cards.json, no name or passcode anywhere in the tree), so neither could be routed at all.
	3931, # Fusion Recovery: a "Polymerization" and a used Fusion Material from the GY, both added to the hand.
	# 2026-12-19: 3994 Earthbound Prison. WHAT THIS REGISTRATION BUYS AND WHAT IT DOES NOT: the extra Normal
	# Summon clause is implemented below; the activation clause (target 1 opponent's Effect Monster, negate its
	# effects while this card is in the Field Zone) and the destruction clause (destroyed by an opponent's card
	# effect: halve the opponent's LP and negate every face-up card they control until the end of the turn) are
	# NOT, and have no cells either. Both are listed as gaps in the arms below rather than approximated.
	3994,
	3932, # Future Fusion Nova: a LIGHT Machine Fusion Summon using materials from the DECK, then the attack restriction.
]


## Level Up!: enviar 1 monstruo "LV" boca arriba que controlas al Cementerio; Invocar
## especialmente 1 monstruo de tu mano o Deck nombrado en el texto del enviado, ignorando sus
## condiciones de invocacion. La tabla sale del propio texto de cada monstruo LV del juego
## (los nombres de carta entre comillas de su descripcion).
## Cada fila es una LISTA porque un monstruo puede nombrar a mas de uno: 2512 Armed Dragon LV7 nombra
## "Armed Dragon LV5" en su condicion de invocacion y "Armed Dragon LV10" en su clausula de End Phase, y la
## carta impresa deja al jugador elegir cualquiera de los dos. La fila llevaba 2511 solo, asi que un LV7 salia
## como un nivel 5 y la eleccion no existia. El orden de la lista es la preferencia del brazo automatico (sin
## jugador a quien preguntar): primero la subida, no el escalon de abajo.
const LEVEL_UP_TABLE := {
	2508: [2512], 2510: [2511], 2511: [2512], 2512: [2508, 2511],
	2591: [2592], 2592: [2593], 2593: [2592],
	2636: [2637], 2637: [2636],
	2640: [2641], 2641: [2642], 2642: [2641],
	2683: [2681],
}


## Zona del monstruo LV que se puede enviar (y cuyo relevo esta en mano o Deck), o -1.
## Combination Attack (2902): own monsters that attacked this turn and carry a Union (equip_links entries of player p).
static func _combo_attack_candidates(duel, p: int) -> Array:
	var out: Array = []
	var links: Dictionary = CustomDuelOps.state(duel)["equip_links"]
	for k in links.keys():
		var parts := str(k).split(":")
		if parts.size() < 2 or int(parts[0]) != p:
			continue
		var eq_z := int(parts[1])
		var link: Dictionary = links[k]
		if int(link["target_p"]) != p or CustomDuelOps.zone_id(duel, p, eq_z) not in CustomDuelOps.UNION_IDS:
			continue
		var tz := int(link["target_z"])
		if CustomDuelOps.zone_idx(duel, p, tz) != 0 and CustomDuelOps.has_attacked(duel, p, tz):
			out.append({"eq_z": eq_z, "tz": tz})
	return out


## Level Up! (3130): every relief the sent monster names that is actually in the player's hand or Deck, in
## LEVEL_UP_TABLE order (the upgrade first). Empty means that monster is not a legal thing to send.
## NUNCA UN NIVEL MENOR NI IGUAL (his rule, 2026-12-18: "المفروض مترجعش المستوى الاقل ابدا"): a relief that is not
## HIGHER than the monster being sent is dropped, so the card can only ever move a monster up. Two consequences, both
## accepted by him: 2512 keeps LV10 alone, so the two-row relief window that could send an Armed Dragon LV7 for an
## LV5 no longer exists; and the five rows whose only named monster is lower (2508, 2593, 2637, 2642, 2683) come back
## empty, so the card cannot be activated on those monsters at all - a refused activation instead of a downgrade.
static func _level_up_reliefs(duel, p: int, rid: int) -> Array:
	var out: Array = []
	# The sent monster is the face-up one on the field (this is only ever asked for a send target), so its level comes
	# from its zone: LEVEL_UP_TABLE keys are ids and monster_level() reads a card INDEX.
	var sent_z: int = CustomDuelOps.find_zone_of_id(duel, p, rid, true)
	if sent_z < 0:
		return out
	var sent_lv: int = CustomDuelOps.monster_level(duel, CustomDuelOps.zone_idx(duel, p, sent_z))
	for to_id in LEVEL_UP_TABLE.get(rid, []):
		var loc: int = CustomDuelOps.LOC_DECK
		var i: int = CustomDuelOps.find_pile_index_by_id(duel, p, loc, int(to_id))
		if i < 0:
			loc = CustomDuelOps.LOC_HAND
			i = CustomDuelOps.find_pile_index_by_id(duel, p, loc, int(to_id))
		if i < 0:
			continue
		if CustomDuelOps.monster_level(duel, CustomDuelOps.pile_idx(duel, p, loc, i)) <= sent_lv:
			continue
		out.append(int(to_id))
	return out


## Level Up! (3130): the first available relief, or 0 when there is none - and then that monster is not a legal
## thing to send. This answers legality only; the resolution asks _level_up_reliefs which one actually arrives.
static func _level_up_relief(duel, p: int, rid: int) -> int:
	var rs: Array = _level_up_reliefs(duel, p, rid)
	return 0 if rs.is_empty() else int(rs[0])


## Level Up! legality scan: the first zone that can be sent, or -1. This answers can_activate and nothing else.
## The resolution asks the player which LV monster goes (_level_up_resolve), so this scan must never choose.
static func _level_up_zone(duel, p: int) -> int:
	for zz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if idx == 0 or not CustomDuelOps.is_face_up(duel, p, zz):
			continue
		if _level_up_relief(duel, p, CustomDuelOps.zone_id(duel, p, zz)) != 0:
			return zz
	return -1


## Level Up!: Special Summon the relief from the pile the player named (or from the only pile that has it).
## The card ignores the summoned monster's own Summoning conditions, so ignore_conditions is true.
static func _level_up_take(duel, p: int, loc: int, i: int) -> void:
	CustomDuelOps.special_summon_from_pile(duel, p, loc, i, p, true, false, -1, true)


## Level Up!: after the sent monster is in the Graveyard, bring its relief in. A copy in the hand next to a copy
## in the Deck is a real choice ("from your hand or Deck"), so it is a window. ONE LEGAL PILE IS STILL A QUESTION
## (his rule of 2026-12-20: «حتى لو ما فيش الا اختيار واحد بس يسالني برده»): a relief that only one pile holds used
## to be summoned straight away, with no window at all, so the card answered "from your hand or Deck" on the
## player's behalf. The count no longer decides; the fallback below runs only when nobody is owed the question
## (CPU, net, replay, headless).
static func _level_up_summon_relief(duel, p: int, lv_next: int) -> void:
	var hand_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, lv_next)
	var deck_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, lv_next)
	var cands: Array = []
	var labels: Array = []
	if hand_i >= 0:
		cands.append({"loc": CustomDuelOps.LOC_HAND, "i": hand_i})
		labels.append(CustomDuelOps.lang_text("من اليد", "desde la mano", "from your hand"))
	if deck_i >= 0:
		cands.append({"loc": CustomDuelOps.LOC_DECK, "i": deck_i})
		labels.append(CustomDuelOps.lang_text("من المجموعة", "desde el Deck", "from your Deck"))
	if cands.is_empty():
		return
	var take := func(c: Dictionary) -> void:
		_level_up_take(duel, p, int(c["loc"]), int(c["i"]))
	var asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
		return CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("رفع المستوى!: من أين تستدعي الوحش؟", "¡Subir de Nivel!: ¿de donde Invocas el monstruo?", "Level Up!: Special Summon it from where?"), labels, cands, take))
	if not asked:
		take.call(cands[0])


## Level Up!: the sent monster names a relief that is in the player's piles, so the card asks which one instead of
## taking the first - the same rule the hand/Deck window follows. ONE LEGAL RELIEF IS STILL A QUESTION (his rule of
## 2026-12-20: «حتى لو ما فيش الا اختيار واحد بس يسالني برده»): this used to summon reliefs[0] with no window when
## the list held one, and since the 2026-12-18 downgrade filter («المفروض مترجعش المستوى الاقل ابدا») leaves every
## row with a single relief, that was every resolution of the card. The count no longer decides; the fallback below
## runs only when nobody is owed the question (CPU, net, replay, headless).
static func _level_up_pick_relief(duel, p: int, reliefs: Array) -> void:
	var cands: Array = []
	var labels: Array = []
	for rid in reliefs:
		cands.append({"id": int(rid)})
		labels.append(CustomDuelOps.card_name(duel, int(rid)))
	if cands.is_empty():
		return
	var take := func(c: Dictionary) -> void:
		_level_up_summon_relief(duel, p, int(c["id"]))
	var asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
		return CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("رفع المستوى!: أي وحش تستدعي استدعاءً خاصًا؟", "¡Subir de Nivel!: ¿qué monstruo Invocas de Modo Especial?", "Level Up!: which monster do you Special Summon?"), labels, cands, take))
	if not asked:
		take.call(cands[0])


## Level Up! resolution: send the LV monster the player chose, then Special Summon its relief. Two LV monsters on
## the field is a real choice - which one is sent decides which relief arrives - so it is a pick window, and the
## old scan that took the lowest zone was the card choosing for the player.
static func _level_up_resolve(duel, p: int, z: int) -> void:
	var lv_sent: int = CustomDuelOps.zone_id(duel, p, z)
	var reliefs: Array = _level_up_reliefs(duel, p, lv_sent)
	if reliefs.is_empty() or not CustomDuelOps.send_zone_to_gy(duel, p, z):
		return
	# Joey: el traslado al Cementerio sigue encolado; invocar despues, con la zona ya libre.
	CustomDuelOps.after_queue(duel, func() -> void:
		_level_up_pick_relief(duel, p, reliefs))


## Red-Eyes Insight: the "Red-Eyes" monster to send, as (location, index) from the hand first,
## then the Deck; (-1, -1) when there is none.
static func _red_eyes_insight_cost(duel, p: int) -> Vector2i:
	var pred := func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes")
	var hi: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, pred, false)
	if hi >= 0:
		return Vector2i(CustomDuelOps.LOC_HAND, hi)
	var di: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, pred, false)
	if di >= 0:
		return Vector2i(CustomDuelOps.LOC_DECK, di)
	return Vector2i(-1, -1)


## Red-Eyes Insight: a "Red-Eyes" Spell/Trap in the Deck, other than Red-Eyes Insight itself.
static func _red_eyes_insight_target(duel, p: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.raw_id(d, idx) != 3132)


## Cards of the Red Stone: a Level 7 "Red-Eyes" monster in the hand (the cost).
static func _red_stone_cost(duel, p: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.monster_level(d, idx) == 7, false)


## Inferno Fire Blast: the zone of a "Red-Eyes B. Dragon" in the player's Monster Zone, or -1.
static func _inferno_target(duel, p: int) -> int:
	var pick: Dictionary = CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NATIVE_RED_EYES, true, false)
	if pick.is_empty():
		return -1
	return int(pick["z"])


## Return of the Dragon Lords: a Level 7 or 8 Dragon monster in the GY.
static func _dragon_lords_target(duel, p: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 1 and (CustomDuelOps.monster_level(d, idx) == 7 or CustomDuelOps.monster_level(d, idx) == 8))


## Dark Factory of Mass Production (3143): indices de pila de 2 Monstruos Normales distintos del Cementerio
## (o [] si no hay dos). Se eligen los dos antes de mover nada porque los indices cambian al mover.
## The player picks `n` distinct cards from a pile that match `flt` (fewer if the pile has fewer). `done` gets [[slot, idx], ...].
## The picks are only chosen here; the caller moves them, highest slot first.
static func _pick_n_piles(duel, p: int, loc: int, flt: Callable, n: int, done: Callable, picked: Array = []) -> void:
	if picked.size() >= n:
		done.call(picked)
		return
	var taken: Array = []
	for pk in picked:
		taken.append(int(pk[0]))
	# taken holds pile SLOTS: two copies of the same card are two different candidates
	var flt2 := func(d, idx, i) -> bool: return not (int(i) in taken) and bool(flt.call(d, idx, i))
	if CustomDuelOps.choose_pile_card(duel, p, loc, flt2, true) < 0:
		done.call(picked)
		return
	CustomDuelOps.choose_pile_then(duel, p, loc, flt2, true, func(si: int) -> void:
		var nxt: Array = picked.duplicate()
		nxt.append([si, CustomDuelOps.pile_idx(duel, p, loc, si)])
		_pick_n_piles(duel, p, loc, flt, n, done, nxt))


static func _move_picked_to_hand(duel, p: int, loc: int, picked: Array) -> void:
	var sl: Array = []
	for pk in picked:
		sl.append(int(pk[0]))
	sl.sort()
	sl.reverse()
	for i in sl:
		CustomDuelOps.add_from_pile_to_hand(duel, p, loc, int(i))


static func _factory_targets(duel, p: int) -> Array:
	var fa: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_normal_monster(d, idx))
	if fa < 0:
		return []
	var fb: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, i): return CustomDuelOps.is_normal_monster(d, idx) and i != fa)
	if fb < 0:
		return []
	return [fa, fb]


## Monsters in a pile (The Breaking Ruin God needs at least one in the opponent's GY).
static func _count_pile_monsters(duel, p: int, loc: int) -> int:
	var n := 0
	for i in CustomDuelOps.pile_count(duel, p & 1, loc):
		if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p & 1, loc, i)):
			n += 1
	return n


static func _heroic_zone(duel, p: int) -> int:
	for hz in 5:
		if CustomDuelOps.is_face_up(duel, p, hz):
			var hidx: int = CustomDuelOps.zone_idx(duel, p, hz)
			if hidx != 0 and CustomDuelOps.name_matches(duel, hidx, "heroic"):
				return hz
	return -1


## Rainbow Bridge Bifrost (3902): the face-up "Valkyrie" monsters this player may point at. This row is the DM ANIME
## card and it has NO printed password: 99000003 is this tree's placeholder for anime-only cards, beside 99000001
## Nibelung's Ring (3913) and 99000002 Wotan's Judgment (3914). The 5D's card of the same name is passcode 32236916
## and is a DIFFERENT card (banish 3 Level 10+ Extra Deck monsters, add 1 Field Spell), so do not "correct" this id
## to that code: a passcode lookup would then return a card whose printed effect is not what this row implements.
## Valkyrie's Embrace (3909): the position change comes first and the banish only follows it ("and if you do"), so
## a change the engine refuses must not banish anything.
static func _valkyrie_embrace_resolve(duel, p: int) -> void:
	var opp: int = 1 - p
	var ve_own: Array = []
	for vez in 5:
		var vei: int = CustomDuelOps.zone_idx(duel, p, vez)
		if vei != 0 and CustomDuelOps.is_face_up(duel, p, vez) and CustomDuelOps.name_matches(duel, vei, "valkyrie") and CustomDuelOps.is_atk_pos(duel, p, vez):
			ve_own.append(vez)
	if ve_own.is_empty():
		return
	var ve_foe: Array = []
	for voz in 5:
		var voi: int = CustomDuelOps.zone_idx(duel, opp, voz)
		if voi != 0 and CustomDuelOps.is_face_up(duel, opp, voz):
			ve_foe.append(voz)
	if ve_foe.is_empty():
		return
	# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): a single face-up monster on the other side used to be banished with no window, and the
	# single Attack Position "Valkyrie" below used to change position with no window either. choose_zone_then asks from
	# one candidate up (2026-12-20), so the size()==1 shortcut was the whole defect.
	# THE PICK IS THE ACTIVATOR'S, and the seat it is asked on is the activator's: printed text is "Target 1 Attack
	# Position 'Valkyrie' monster you control and 1 face-up monster your opponent controls ... banish that opponent's
	# monster", so the player who activated names both targets. This used to call choose_zone_then with owner_p = opp,
	# which asks the OPPONENT's seat to pick which of its own monsters is banished - and offline that seat is a CPU,
	# which answers a pick by policy without a window, so the half asked nobody. owner_p is now p (the activator) and
	# target_opp = true lets the scan reach the other side.
	var ve_banish = func() -> void:
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), false, true, func(pick2) -> void:
			CustomDuelOps.banish_zone(duel, opp, int(pick2["z"])))
	var ve_take_own = func(ve_z: int) -> void:
		CustomDuelOps.change_position(duel, p, ve_z, 1, 1)
		CustomDuelOps.after_queue(duel, ve_banish)
	CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.name_matches(d, idx, "valkyrie") and CustomDuelOps.is_atk_pos(d, p, zz), false, false, func(pick) -> void:
		ve_take_own.call(int(pick["z"])))


## Final Light (3911): one "Valkyrie" per 1000 LP, each with a different name, capped by the free monster zones.
## The opponent's own Special Summon out of their GY is NOT implemented - named as a gap in the lane doc.
static func _final_light_ids(duel, p: int) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for fl_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var fl_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, fl_i)
		if fl_idx == 0 or not CustomDuelOps.is_monster(duel, fl_idx):
			continue
		if not CustomDuelOps.name_matches(duel, fl_idx, "valkyrie"):
			continue
		var fl_id: int = CustomDuelOps.raw_id(duel, fl_idx)
		var fl_nm: String = CustomDuelOps.display_name(duel, fl_id)
		if seen.has(fl_nm):
			continue
		seen[fl_nm] = true
		out.append(fl_id)
	return out


static func _final_light_resolve(duel, p: int) -> void:
	var fl_ids: Array = _final_light_ids(duel, p)
	var fl_free: int = 0
	for fl_z in 5:
		if CustomDuelOps.zone_idx(duel, p, fl_z) == 0:
			fl_free += 1
	var fl_n: int = mini(mini(fl_ids.size(), int(CustomDuelOps.get_lp(duel, p) / 1000)), fl_free)
	if fl_n <= 0:
		return
	CustomDuelOps.pay_lp(duel, p, fl_n * 1000)
	for fl_k in fl_n:
		var fl_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, int(fl_ids[fl_k]))
		if fl_gi >= 0:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, fl_gi, p)


## Ride of the Valkyries (3901): the differently-named "Valkyrie" monsters in the hand, each name once.
## GAPS, named in the lane doc: the text says "any number", so a subset is a choice this does not offer; the
## "3 or more -> no battle damage until the end of the next turn" clause is set for THIS turn only; the End Phase
## shuffle of every monster you control is not implemented (on_end_phase has no 3901 arm). The GY effect IS
## implemented: the LOC_GRAVE arm of can_activate and of resolve banishes this card and adds 3910 Mischief of the
## Time Goddess from the Deck on its own once-per-turn slot. This line used to list the GY effect as missing; stale,
## corrected 2026-12-11 on dd07cbe7.
static func _ride_valkyries_ids(duel, p: int) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for rv_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var rv_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, rv_i)
		if rv_idx == 0 or not CustomDuelOps.is_monster(duel, rv_idx):
			continue
		if not CustomDuelOps.name_matches(duel, rv_idx, "valkyrie"):
			continue
		var rv_id: int = CustomDuelOps.raw_id(duel, rv_idx)
		var rv_nm: String = CustomDuelOps.display_name(duel, rv_id)
		if seen.has(rv_nm):
			continue
		seen[rv_nm] = true
		out.append(rv_id)
	return out


static func _ride_valkyries_resolve(duel, p: int) -> void:
	var rv_ids: Array = _ride_valkyries_ids(duel, p)
	var rv_n: int = 0
	for rv_k in rv_ids.size():
		var rv_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, int(rv_ids[rv_k]))
		if rv_hi >= 0 and CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, rv_hi, p) >= 0:
			rv_n += 1
	if rv_n >= 3:
		CustomDuelOps.set_pflag_net(duel, p, "no_battle_damage_turn", CustomDuelOps.turn_number(duel))


## Nibelung's Treasure (3912): Nibelung's Ring comes out of the DECK and lands in the opponent's S/T zone, linked to
## their monster, then the activator draws until the hand holds 3. The "no other cards in your hand" gate is the card's
## own condition and is checked in can_activate.
static func _free_st_zone(duel, p: int) -> int:
	for st_z in range(5, 10):
		if CustomDuelOps.zone_idx(duel, p, st_z) == 0:
			return st_z
	return -1


static func _nibelung_treasure_resolve(duel, p: int) -> void:
	var opp: int = 1 - p
	var nt_st: int = _free_st_zone(duel, opp)
	if nt_st < 0:
		return
	var nt_tgt: int = -1
	for nt_z in 5:
		var nt_i: int = CustomDuelOps.zone_idx(duel, opp, nt_z)
		if nt_i != 0 and CustomDuelOps.is_face_up(duel, opp, nt_z):
			nt_tgt = nt_z
			break
	if nt_tgt < 0:
		return
	var nt_di: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3913)
	if nt_di < 0:
		return
	CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_DECK, nt_di, opp, true)
	CustomDuelOps.link_equip(duel, opp, nt_st, opp, nt_tgt)
	while CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) < 3:
		if CustomDuelOps.draw(duel, p, 1) <= 0:
			break


static func _bifrost_targets(duel, p: int) -> Array:
	var out: Array = []
	for bf_z in 5:
		var bf_idx: int = CustomDuelOps.zone_idx(duel, p, bf_z)
		if bf_idx != 0 and CustomDuelOps.is_face_up(duel, p, bf_z) and CustomDuelOps.name_matches(duel, bf_idx, "valkyrie"):
			out.append(bf_z)
	return out


## Monsters currently banished, both players. The printed text says "for each removed from play monster"
## and names no side, so the count is every banished monster, not just the activator's.
static func _bifrost_banished_monsters(duel) -> int:
	var n: int = 0
	for bf_p in 2:
		for bf_i in CustomDuelOps.pile_count(duel, bf_p, CustomDuelOps.LOC_BANISH):
			var bf_idx: int = CustomDuelOps.pile_idx(duel, bf_p, CustomDuelOps.LOC_BANISH, bf_i)
			if bf_idx != 0 and CustomDuelOps.is_monster(duel, bf_idx):
				n += 1
	return n


## One legal target is no choice, so it is applied; two or more and the player points at one.
static func _bifrost_resolve(duel, p: int) -> void:
	var bf_tg: Array = _bifrost_targets(duel, p)
	if bf_tg.is_empty():
		return
	var bf_gain: int = 500 * _bifrost_banished_monsters(duel)
	# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): one face-up "Valkyrie" is still a question - this used to add the 500-per-banished boost to it with no
	# window at all.
	CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.name_matches(d, idx, "valkyrie"), false, false, func(pick) -> void:
		CustomDuelOps.add_stat_mod(duel, p, int(pick["z"]), bf_gain, 0, true))


## 3910 Mischief of the Time Goddess: "if all monsters you control are 'Valkyrie' monsters (min. 1)". The printed
## "(min. 1)" is the whole difference between this predicate and 3909's ve_all loop above: that one is satisfied by an
## EMPTY field (it only asks that no non-Valkyrie is there), and an empty field is not "all monsters you control are
## Valkyrie monsters, min. 1". Counted, not inferred.
## الإختيار المؤلم / Painful Choice (1081): "Select 5 cards from your Deck and show them to your opponent. Your
## opponent selects 1 among them. Add the selected card to your hand, and discard the rest to the Graveyard."
##
## THE PICK IS THE ENGINE'S OWN WINDOW, NOT FIVE SINGLE PICKS. The port already carries the original's
## multi-select and 1081 is one of exactly two ids that reach it:
##   f407580(p, -1, 0x439, 0)  duel_port_e.gd:646 scans the whole Deck into the effect list, and
##                             duel_port_a.gd:953 gives selector 0x439 list mode 2 - "marcar hasta min(n, 5)"
##                             (duel_list_window.gd:51), with f407540 writing each mark's order and f407570
##                             reading it back.
##   f542a20(p)                duel_port_f.gd:2650 announces and draws the marked entries in selection order,
##                             ranks 1..min(marks, 5).
## The opponent's pick and the hand/Graveyard split are the original's continuation inside its own code, which
## an override cannot reach, so they are written here.
##
## NOTHING RESOLVES ON ITS OWN: the five marks are the player's, and the opponent's card is his own question.
## A seat with nobody to ask (CPU, net, replay, headless) keeps the automatic pick the rest of the port uses.
static func _painful_choice(duel, p: int) -> void:
	p &= 1
	duel.f407580(p, -1, 0x439, 0)
	# THE WINDOW IS NOT ALWAYS THE DUEL'S (2026-12-26). On the Core the Duel draws the engine's list
	# (duel.list_open); on the Joey engine the list is presented by JoeyPresentationAdapter and the engine
	# itself has no list_open at all, so reading duel.list_open here raised on the Joey route before the
	# marks could ever be made. mark_window names the owner of the open window on either engine.
	var _pc_win: Dictionary = CustomDuelOps.mark_window(duel)
	# ON THE JOEY ENGINE THE WINDOW IS NOT UP YET (2026-12-26): f407580 there hands the open to the engine's
	# own list entry (40c940 -> 43a060), which the adapter presents on a later frame, so a test made in the
	# same call reads "no window" and the effect would resolve for a player who was never asked. The
	# continuation is queued instead, and the queue is drained when the list closes.
	if _pc_win.is_empty() and CustomDuelOps.is_joey(duel):
		var _pc_q: Array = CustomDuelOps.state(duel).get_or_add("optional_prompts", [])
		_pc_q.append({"kind": "ask", "ask": func() -> bool:
			_painful_choice_read_marks(duel, p)
			return true})
		return
	if _pc_win.is_empty():
		# No window: auto_answer is not -1, or there is no screen to draw one on. Same automatic path as every
		# other pick in the port, so the card still resolves for a seat that cannot be asked. THIS is the only
		# branch allowed to fall back - see _painful_choice_read_marks.
		_painful_choice_resolve(duel, p, [], true)
		return
	# THE WINDOW CARRIES NO selection_limit AND ITS TWO READERS DISAGREE: duel_list_window.gd:170 defaults that
	# missing field to 5, normal_duel.gd:2081 defaults the SAME field to 1, so a native mode-2 list is a
	# five-mark ceiling to the window and a one-mark ceiling to the scene. Written here, in our own call, so
	# the two agree on five; the shared default is not touched.
	_pc_win["selection_limit"] = 5
	# The window blocks the engine while it is up and the marks live in the engine's own field until it closes,
	# so the five are read at list_gone - the queue below is drained there and nowhere earlier.
	var q: Array = CustomDuelOps.state(duel).get_or_add("optional_prompts", [])
	q.append({"kind": "ask", "ask": func() -> bool:
		_painful_choice_read_marks(duel, p)
		return true})


## The five marks in the order the player made them: f407540 wrote the rank, f407570 reads it back, and
## f4073f0 is the card id of that row.
static func _painful_choice_read_marks(duel, p: int) -> void:
	var n: int = int(duel.f4073e0())
	var ids: Array = []
	for rank in range(1, mini(n, 5) + 1):
		for i in n:
			if int(duel.f407570(i)) == rank:
				# f4073f0 is the card's INDEX in the list entry, not its id (duel_port_a.gd:896 returns
				# entry & 0xfff): raw_id is what turns that index into the id the rest of the port moves.
				var row_idx: int = int(duel.f4073f0(i))
				if row_idx != 0:
					var rid: int = CustomDuelOps.raw_id(duel, row_idx)
					if rid != 0:
						ids.append(rid)
				break
	if ids.size() < 5 and CustomDuelOps._local_human_awaiting_pick(duel, p):
		# A HUMAN CLOSED THE WINDOW WITHOUT FIVE MARKS: the card must not pick for him. The question is the
		# player's, so it reopens instead of resolving - the same rule the rest of the port follows for a
		# mandatory selection. The counter keeps a runaway reopen out of a test rig: after three reopens the
		# effect ends with nothing drawn rather than choosing for the player.
		var st: Dictionary = CustomDuelOps.state(duel)
		var reopens: int = int(st.get("pc_reopen", 0))
		if reopens < 3:
			st["pc_reopen"] = reopens + 1
			print("  PAINFUL CHOICE: %d of 5 marked, the window reopens (reopen %d of 3)" % [ids.size(), reopens + 1])
			_painful_choice(duel, p)
			return
		print("  PAINFUL CHOICE: %d of 5 marked after 3 reopens, nothing is drawn and nothing is chosen for the player" % ids.size())
		return
	_painful_choice_resolve(duel, p, ids, ids.size() >= 5)


## The five revealed cards, the opponent's pick, one to the activator's hand and four to the Graveyard.
## `ids` is the player's own selection in his order; empty means nobody was asked and the automatic pick stands.
static func _painful_choice_resolve(duel, p: int, ids: Array, allow_fallback: bool) -> void:
	p &= 1
	var five: Array = []
	for rid in ids:
		if not five.has(int(rid)):
			five.append(int(rid))
	if five.size() < 5 and not allow_fallback:
		# No automatic pick stands in for a player who was asked and did not choose: nothing is drawn.
		return
	if five.size() < 5:
		# A seat that could not be asked: the automatic pick fills the five in Deck order, which is the port's
		# own fallback for a CPU, net, replay or headless run.
		for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
			if five.size() >= 5:
				break
			var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
			var rid2: int = CustomDuelOps.raw_id(duel, idx) if idx != 0 else 0
			if rid2 != 0 and not five.has(rid2):
				five.append(rid2)
	if five.is_empty():
		return
	# The original's own announce-and-draw of the marked entries, in selection order. The five stay in the Deck
	# until the split below moves them: nothing here hands a card over before the opponent has chosen.
	# ONLY WHEN THE MARKS ARE REALLY THERE. f542a20 takes count = min(entries, 5) and then looks for ranks
	# 1..count among them; with no marks no rank is found and it returns _unported(0x542a20) - which is the
	# "unported_calls { 5515808: 1 }" the first run printed. 5515808 IS f542a20: that call was ours, made on a
	# board with no marks, not a step of the original's flow the override bypasses.
	# THE ANNOUNCE IS CORE-ONLY (2026-12-26): f542a20 does not exist on the Joey engine at all, so on that route
	# the call raised and took the whole split with it - measured on zz_jn_off_1081_marks.json, --game=joey, five
	# marks read back and then "SCRIPT ERROR: Invalid call. Nonexistent function 'f542a20' in base 'RefCounted
	# (NativeSessionEngine)'". The reveal is presentation: it moves no card and the split below is what the claim
	# measures, so it is skipped BY NAME on Joey rather than silently, and the gap is printed once per cell.
	if ids.size() >= 5:
		if CustomDuelOps.is_joey(duel):
			print("  PAINFUL CHOICE (joey): the announce-and-draw of the five marked cards (f542a20) is not ported on this engine; the split below is unaffected")
		else:
			duel.f542a20(p)
	var labels: Array = []
	var tokens: Array = []
	for i in five.size():
		labels.append(CustomDuelOps.display_name(duel, int(five[i])))
		tokens.append(int(five[i]))
	var take := func(kept: int) -> void:
		for i in five.size():
			var rid3: int = int(five[i])
			var gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, rid3)
			var src_loc: int = CustomDuelOps.LOC_DECK
			if gi < 0:
				gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, rid3)
				src_loc = CustomDuelOps.LOC_HAND
			if gi < 0:
				continue
			if rid3 == kept:
				CustomDuelOps.move_pile_card(duel, p, src_loc, gi, p, CustomDuelOps.LOC_HAND)
			else:
				CustomDuelOps.move_pile_card(duel, p, src_loc, gi, p, CustomDuelOps.LOC_GRAVE)
	# THE OPPONENT CHOOSES, and the question is asked of HIS seat: in a hot-seat game that is the player's own
	# question, and ask_single keeps it asked even when only one card was revealed. A seat with nobody to ask
	# answers row 0 through ask_pick's CPU-seat branch, so the effect still resolves.
	CustomDuelOps.ask_pick(duel, 1 - p,
		CustomDuelOps.lang_text("يختار خصمك البطاقة التي تحتفظ بها", "Your opponent chooses the card you keep", "Your opponent chooses the card you keep"),
		labels, tokens, take, 0, false, [], true)


static func _mischief_all_valkyrie(duel, p: int) -> bool:
	var mv_n: int = 0
	for mv_z in 5:
		var mv_i: int = CustomDuelOps.zone_idx(duel, p, mv_z)
		if mv_i == 0:
			continue
		mv_n += 1
		if not CustomDuelOps.name_matches(duel, mv_i, "valkyrie"):
			return false
	return mv_n > 0


## The face-up 3910 in p's Spell & Trap zones, or -1. A zone scan and not a flag: the card's own text sends THIS CARD
## to the GY at the end of the Battle Phase, so the card has to still be the card on the field when the trigger fires.
static func _mischief_zone(duel, p: int) -> int:
	for ms_z in range(5, 10):
		if CustomDuelOps.zone_idx(duel, p, ms_z) != 0 and CustomDuelOps.zone_id(duel, p, ms_z) == 3910 \
				and CustomDuelOps.is_face_up(duel, p, ms_z):
			return ms_z
	return -1


## The two prints of "Polymerization" this tree already treats as a pair: 1003 is the native card
## (CustomDuelOps.NATIVE_POLYMERIZATION) and 1034 the second print, and monsters_2.gd:1620 records that Blazeman and
## Vyon already search for both. Fusion Recovery (3931) targets either one.
const POLY_IDS: Array[int] = [1003, 1034]


## Fusion Recovery (3931): the GY slot holding a "Polymerization", or -1.
static func _fr_poly_index(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)) in POLY_IDS:
			return i
	return -1


## Fusion Recovery (3931): is the GY slot `i` a monster that was used as material for a Fusion Summon?
## The tree keeps no per-card marker for that question, so CustomEffectsMonsters1._note_fusion_materials records the ids
## it paid on every fusion route (state["fusion_mat_ids"]) and this reads that set. NAMED GAP: the set is keyed by card
## ID, not by the physical card, so a SECOND copy of a monster that was used as material is eligible from the GY even
## though that copy was never used itself. The printed card tells the two apart; this tree cannot.
static func _fr_is_used_material(duel, p: int, i: int) -> bool:
	var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
	if idx == 0 or not CustomDuelOps.is_monster(duel, idx):
		return false
	return bool(CustomDuelOps.state(duel).get("fusion_mat_ids", {}).get(CustomDuelOps.raw_id(duel, idx), false))


## Future Fusion Nova (3932): the printed target is "1 LIGHT Machine Fusion Monster ... including 'Cyber Dragon'".
## LIGHT is attribute 1 and Machine is race 7 in this tree's tables, and the recipe must name Cyber Dragon (2531).
static func _ffn_target(d, idx: int, fid: int) -> bool:
	return CustomDuelOps.monster_attr(d, idx) == 1 and CustomDuelOps.monster_race(d, idx) == 7 \
		and ExtraCardEffects.fusion_materials(fid).has(2531)


static func handles(cid: int) -> bool:
	return cid in IDS or cid == 1532


## Skull Lair (1532, nativa): monstruos del Cementerio propio.
static func _lair_gy_monsters(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx):
			out.append(i)
	return out


## Skull Lair: destierra `n` monstruos del Cementerio (el jugador local elige cuales) y luego corre `then`.
static func _lair_banish(duel, p: int, n: int, then: Callable) -> void:
	var idxs: Array = _lair_gy_monsters(duel, p)
	if n <= 0 or idxs.is_empty():
		then.call()
		return
	var step := func(i) -> void:
		CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(i))
		_lair_banish(duel, p, n - 1, then)
	if idxs.size() > n:
		var labels: Array = []
		for i in idxs:
			labels.append(CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, int(i)))))
		var title: String = CustomDuelOps.lang_text("اختر وحشًا من المقبرة لإزالته", "Elige un monstruo del Cementerio que desterrar", "Choose a monster in your GY to banish")
		if CustomDuelOps.ask_pick(duel, p, title, labels, idxs, step):
			return
	step.call(idxs[0])


static func _bond_pred() -> Callable:
	return func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4 and not CustomDuelOps.is_extra_deck_monster(d, idx)


static func _fh_gy_count(duel, p: int) -> int:
	var n: int = 0
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			n += 1
	return n


## O - Oversoul: pile indices (idx values) of "Elemental HERO" Normal Monsters in the Graveyard.
static func _hero_gy_normals(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.is_normal_monster(duel, idx) and CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			out.append(idx)
	return out


## Mask Change (3697): the Masked HEROes this engine can actually produce, and the one whose Attribute matches
## the monster being sent. A target is legal only if such a card is in the Extra Deck, so the gate fails closed
## when the pile holds nothing that could come out.
const MASKED_HERO_IDS := [3685, 3686]


## A Masked HERO is identified by its card, not by a hand-written pair. MASKED_HERO_IDS was [3685, 3686] -
## Divine Wind (WIND) and Vapor (WATER) - so Mask Change offered a target only for the two Attributes whoever
## wrote it had tested, while 3625 Dian (EARTH) and 3660 Goka (FIRE) sat in the Extra Deck unreachable. The pool
## also holds Masked HERO main-deck monsters (3249 Dusk Crow, 3256 Furnace) which can never be in the Extra Deck,
## and this is only ever called while walking the Extra Deck pile, so pile membership already excludes them.
## NONE of these may ever get a row in ExtraCardEffects.EXTRA_FUSION_RECIPES: their text requires Mask Change as
## the route, so a recipe row would let Polymerization make a card its own text forbids.
static func _masked_hero_here(duel, idx: int) -> bool:
	return CustomDuelOps.card_name(duel, CustomDuelOps.raw_id(duel, idx)).begins_with("Masked HERO")


static func _mc_fusion_index(duel, p: int, attr: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, i)
		if idx != 0 and _masked_hero_here(duel, idx) and CustomDuelOps.monster_attr(duel, idx) == attr:
			return i
	return -1


static func _mc_targets(duel, p: int) -> Array:
	var out: Array = []
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx == 0 or not CustomDuelOps.is_face_up(duel, p, z):
			continue
		if not (CustomDuelOps.is_hero_cid(CustomDuelOps.zone_id(duel, p, z))):
			continue
		if _mc_fusion_index(duel, p, CustomDuelOps.monster_attr(duel, idx)) >= 0:
			out.append(z)
	return out


## Mask Change II (3698): same Attribute as the monster sent, but a HIGHER Level than it had.
static func _mc2_fusion_index(duel, p: int, attr: int, lvl: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, i)
		if idx != 0 and _masked_hero_here(duel, idx) \
				and CustomDuelOps.monster_attr(duel, idx) == attr and CustomDuelOps.monster_level(duel, idx) > lvl:
			return i
	return -1


static func _mc2_targets(duel, p: int) -> Array:
	var out: Array = []
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx == 0 or not CustomDuelOps.is_face_up(duel, p, z):
			continue
		var lvl: int = CustomDuelOps.monster_level(duel, idx)
		if lvl <= 0:
			continue
		if _mc2_fusion_index(duel, p, CustomDuelOps.monster_attr(duel, idx), lvl) >= 0:
			out.append(z)
	return out


## R - Righteous Justice: "Elemental HERO" cards you control (monster zones and Spell & Trap zones).
static func _rj_count(duel, p: int) -> int:
	var n: int = 0
	for z in 11:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.zone_id(duel, p, z) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			n += 1
	return n


static func _rj_zone_list(duel, p: int, self_z: int) -> Array:
	var out: Array = []
	for pl in 2:
		for z in range(5, 11):
			if pl == p and z == self_z:
				continue
			if CustomDuelOps.zone_idx(duel, pl, z) != 0:
				out.append([pl, z])
	return out


static func _rj_targets(duel, p: int, self_z: int) -> Array:
	return _rj_zone_list(duel, p, self_z)


## Hero Mask: any face-up monster I control.
static func _hm_has_target(duel, p: int) -> bool:
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.is_face_up(duel, p, z):
			return true
	return false


## Bubble Shuffle: [p, z] of face-up Attack Position monsters. own = true: only "Elemental HERO Bubbleman" (2556).
static func _bs_zones(duel, pl: int, own: bool) -> Array:
	var out: Array = []
	for z in 5:
		if CustomDuelOps.zone_idx(duel, pl, z) != 0 and CustomDuelOps.is_face_up(duel, pl, z) and CustomDuelOps.is_atk_pos(duel, pl, z):
			if (not own) or CustomDuelOps.zone_id(duel, pl, z) == 2556:
				out.append([pl, z])
	return out


## Double Hero Attack: does this Fusion Monster list "Elemental HERO Neos" (2561) as material (contact table or Fusion table)?
static func _lists_neos(cid: int) -> bool:
	if CustomEffectsMonsters2.CONTACT_FUSION_RECIPES.has(cid):
		for grp in CustomEffectsMonsters2.CONTACT_FUSION_RECIPES[cid]:
			if grp is Array and 2561 in grp:
				return true
	return 2561 in ExtraCardEffects.fusion_materials(cid)


static func _dha_controls_neos_fusion(duel, p: int) -> bool:
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.is_extra_deck_monster(duel, idx) and _lists_neos(CustomDuelOps.raw_id(duel, idx)):
			return true
	return false


static func _dha_gy_targets(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx != 0 and CustomDuelOps.is_extra_deck_monster(duel, idx) and CustomDuelOps.is_hero_name(duel, idx):
			out.append(idx)
	return out


static func _count_extra_in_gy(duel, p: int) -> int:
	var n := 0
	var cnt: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE)
	for i in cnt:
		if CustomDuelOps.is_extra_deck_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)):
			n += 1
	return n


## Mature Chronicle (3953): the counter half. Called from CustomCardEffects.on_summon_or_flip for a Special Summon -
## the one landing choke point every Special Summon route goes through - and only for a card that IS a "Yubel" name or
## MENTIONS it, which is what YUBEL_MENTION_IDS holds for this pool. A second copy of the Spell on the field is its own
## card and takes its own counter, so the first face-up 3953 is found by id and no other card can be credited.
static func mature_chronicle_counter(duel, p: int, _z: int, cid: int) -> void:
	if not (cid in YUBEL_MENTION_IDS):
		return
	# EVERY face-up copy takes its own counter, not just the first: the printed text says "place 1 Chronicle Counter
	# on THIS card", so two copies on the field are two cards each counting the same event. Crediting only the first
	# (find_zone_of_id's answer) would have under-counted the second copy, and the cell that says so is MC-1b.
	for mc_z in range(5, 10):
		if CustomDuelOps.zone_idx(duel, p & 1, mc_z) == 0:
			continue
		if not CustomDuelOps.is_face_up(duel, p & 1, mc_z):
			continue
		if CustomDuelOps.zone_id(duel, p & 1, mc_z) == 3953:
			CustomDuelOps.add_counter(duel, p & 1, mc_z, "chronicle", 1)


## 2026-12-17 (Earthbound batch). Two row predicates shared by the activation gate and the resolve arm of the two
## spells below, so the gate and the effect cannot disagree about what a legal target is.
static func _ebi_row_ok(d, idx: int) -> bool:
	return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "earthbound immortal")


static func _field_spell_row(d, idx: int) -> bool:
	return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 2


static func _eb_fz_occupied(duel) -> bool:
	# Earthbound Fusion prints "a card is in a Field Zone", not "a face-up Field Spell" - a face-down Field Spell counts,
	# which is why CustomDuelOps.has_faceup_field_spell is the wrong reader for this card.
	for fz_p in 2:
		if CustomDuelOps.zone_idx(duel, fz_p, CustomDuelOps.LOC_FIELD_SPELL) != 0:
			return true
	return false


## Face Card Fusion (4013): the printed target is "1 LIGHT Warrior Fusion Monster". Attribute 1 is LIGHT and race
## 15 is Warrior in the pool's own packing (the prop fields), and the Extra Deck pile holds Fusion Monsters only,
## so those two tests are the whole filter.
## Super Polymerization (4011): the hand slot that may be discarded as the cost - any card except this one.
static func _poly_discard_slot(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_HAND, i)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) != 4011:
			return i
	return -1


## Forbidden Droplet (4015): the cards that may be sent as the cost - every card except this one, from the HAND and
## from the FIELD, Spell and Trap zones included ("Send any number of other cards from your hand and/or field").
## THE EXCLUSION IS BY IDENTITY, NOT BY CARD ID (2026-12-28). The raw-id test this used to carry refused EVERY copy
## of 4015, so a hand holding two Forbidden Droplets counted zero legal costs and can_activate refused the card
## before any pick loop existed - a player holding two copies could not activate it, though the printed text lets
## the second copy pay. The identity IS available: production passes the activating card's own position as `z` to
## both entry points - duel_port_f.gd:276 `can_activate(self, p, raw_id, LOC_HAND, z, {})` and :281
## `resolve_chain_link(self, p, raw_id, LOC_HAND, z, {"hand_slot": z})`, and custom_duel_ops.gd:7044/:7046 for the
## hand action queue - and for a field activation duel_port_f.gd:1866 passes the chain entry's own (cloc, cz).
## So the caller names the card and the shared helper excludes exactly that one, which is the contract
## CustomDuelOps.field_hand_cost_candidates (:8891) already documents.
static func _fd_cost_candidates(duel, p: int, skip_zone: int = -1, skip_slot: int = -1) -> Array:
	var any_other := func(_d, _pl, _z, idx): return idx != 0
	return CustomDuelOps.field_hand_cost_candidates(duel, p, any_other, skip_zone, skip_slot, true)


## Face-up Effect Monsters on the opponent's side. "Effect Monster" is the pool's own classification, read the
## way the rest of this file reads it: a monster that is not a Normal Monster.
static func _fd_opp_effect_monsters(duel, p: int) -> int:
	var n: int = 0
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, 1 - (p & 1), z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, 1 - (p & 1), z) and CustomDuelOps.is_effect_monster(duel, idx):
			n += 1
	return n


## One send step. The list offers every eligible card - field and hand together - plus a stop row; the count sent so
## far is what the effect may then use. A seat with nobody behind it takes row 0 (send), which is the CPU's policy
## everywhere else. Tokens stay INTS because ask_pick's seat policy reads them as rows: a field card is 100 + its
## zone and a hand card is its hand slot, so the two piles cannot be confused and the stop row stays -1.
static func _fd_send_step(duel, p: int, sent: int, skip_zone: int = -1, skip_slot: int = -1) -> void:
	var cands: Array = _fd_cost_candidates(duel, p, skip_zone, skip_slot)
	var cap: int = mini(sent, _fd_opp_effect_monsters(duel, p))
	if sent >= cands.size():
		_fd_apply(duel, p, cap)
		return
	var sfx_f: String = CustomDuelOps.lang_text(" (الملعب)", " (campo)", " (field)")
	var sfx_h: String = CustomDuelOps.lang_text(" (اليد)", " (mano)", " (hand)")
	var labels: Array = []
	var tokens: Array = []
	for e in cands:
		# THE NAME IS LOOKED UP BY RAW ID, NOT BY CARD INDEX (2026-12-28). `e[2]` is the card INDEX the shared
		# helper puts in the third slot; `display_name` resolves through the CardDB by id, so an index either misses
		# (a blank row) or lands on another card's id (a WRONG name) - measured: idx 2130 read '', raw 4015 read
		# "Forbidden Droplet". A cost row is the last place a player should have to guess what he is paying with.
		var nm: String = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, int(e[2])))
		if str(e[0]) == "f":
			labels.append(nm + sfx_f)
			tokens.append(100 + int(e[1]))
		else:
			labels.append(nm + sfx_h)
			tokens.append(int(e[1]))
	labels.append(CustomDuelOps.lang_text("توقف", "Parar", "Stop sending"))
	tokens.append(-1)
	var title: String = CustomDuelOps.lang_text("القطيرة المحذورة: أرسل بطاقة إلى المقبرة",
			"Forbidden Droplet: manda una carta al Cementerio", "Forbidden Droplet: send 1 card to the GY")
	CustomDuelOps.ask_pick(duel, p, title, labels, tokens, func(tok: Variant) -> void:
		var t: int = int(tok)
		if t < 0:
			_fd_apply(duel, p, mini(sent, _fd_opp_effect_monsters(duel, p)))
			return
		if t >= 100:
			CustomDuelOps.send_zone_to_gy(duel, p, t - 100)
		else:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, t, p, CustomDuelOps.LOC_GRAVE)
		_fd_send_step(duel, p, sent + 1, skip_zone, skip_slot))


## The effect half: pick `n` face-up Effect Monsters the opponent controls, halve their ATK until the End Phase
## and negate their effects for the rest of the turn. The negation is the zflag the monster activation gate reads
## (CustomEffectsStaples.effects_negated_at), so a negated monster cannot activate on either engine.
static func _fd_apply(duel, p: int, n: int) -> void:
	if n <= 0:
		return
	var opp: int = 1 - (p & 1)
	var cand := func(d, pl, zz, idx) -> bool:
		return pl == opp and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_effect_monster(d, idx)
	CustomDuelOps.pick_zones_then(duel, p, cand, n, false, func(picks: Array) -> void:
		for pk in picks:
			var zz: int = int(pk[1])
			var half: int = CustomDuelOps.eff_atk(duel, opp, zz) / 2
			CustomDuelOps.add_stat_mod(duel, opp, zz, -half, 0, true)
			CustomDuelOps.set_zflag_net(duel, opp, zz, "effects_negated_until", CustomDuelOps.turn_number(duel)))


static func _fcf_target(duel, idx: int, _fid: int) -> bool:
	return CustomDuelOps.monster_attr(duel, idx) == 1 and CustomDuelOps.monster_race(duel, idx) == 15


## Face Card Fusion (4013): how many material slots may come from the Deck. ONE, and only while a Knight is
## face up on the controller's field; 0 otherwise, which is the primitive's default behaviour.
static func _fcf_deck_slots(duel, p: int) -> int:
	for k in [3947, 3948, 3949]:
		if CustomDuelOps.has_faceup_id(duel, p & 1, k):
			return 1
	return 0


static func _eb_fusion_dark(d, idx: int, _fid: int) -> bool:
	# "1 DARK Fusion Monster": attribute 2 is DARK in this tree (custom_effects_monsters_1.gd:241 records the order).
	return CustomDuelOps.monster_attr(d, idx) == 2


static func _lvl8_fiend_row(d, idx: int) -> bool:
	# "1 Level 8 Fiend monster": race 3 is Fiend in this tree (CustomDuelOps.race_label records the order).
	return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 3 \
		and CustomDuelOps.monster_level(d, idx) == 8


## "Unchained" is the NAME every member prints, the same test the traps file uses for 3988. `monsters_only` is
## the difference between Abomination's Prison's two clauses: the printed activation adds an "Unchained CARD" (any
## type) and the Set-destroyed clause Special Summons an "Unchained MONSTER".
static func _unchained_cards(duel, p: int, loc: int, monsters_only: bool) -> Array:
	var rows: Array = []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
		if idx == 0 or not CustomDuelOps.name_matches(duel, idx, "unchained"):
			continue
		if monsters_only and not CustomDuelOps.is_monster(duel, idx):
			continue
		rows.append([loc, i])
	return rows


static func can_activate(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	if cid == 1081:
		# Painful Choice picks FIVE cards from the Deck, and the original's own activation mask says so: measured
		# against the binary (no override, edf6949), a four-card Deck gives the hand card mask 0x10 and the
		# engine refuses the activation ("mask=0x10 needs 0x8"), while a five-card Deck gives 0x18 and it is
		# offered. So the gate is five, measured rather than assumed from the printed text.
		return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) >= 5
	if cid == 3984:
		# Abomination's Prison (3984): "Add 1 'Unchained' card from your Deck to your hand." Mandatory, so the card
		# is offered only when the Deck holds one. The Set-destroyed clause is a different event, takes a MONSTER from
		# the Deck, and is asked here rather than in resolve. The printed once-per-turn on each effect is a NAMED GAP:
		# it is not enforced, because this copy leaves the field after either clause resolves and no other card in this
		# tree can return a Normal Spell to the field to reuse it.
		if str(ctx.get("event", "")) == "destroyed_set":
			return not _unchained_cards(duel, p, CustomDuelOps.LOC_DECK, true).is_empty()
		return not _unchained_cards(duel, p, CustomDuelOps.LOC_DECK, false).is_empty()
	if cid == 3993 and loc == CustomDuelOps.LOC_GRAVE:
		# Earthbound Fusion's SECOND effect, activated from the GY: "During your Main Phase, if a card is in a Field Zone:
		# You can banish this card from your GY; Special Summon 1 'Earthbound' monster from your hand or GY, also you
		# cannot Special Summon from the Extra Deck for the rest of this turn, except Fusion or Synchro Monsters." The
		# hand and the GY are two different effects on this card, which is the one shape that tells them apart by loc.
		if not CustomDuelOps.can_hopt(duel, p, 3993, 1):
			return false
		if not _eb_fz_occupied(duel):
			return false
		if CustomDuelOps.free_monster_zone(duel, p) < 0:
			return false
		for eb_loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
			for eb_i in CustomDuelOps.pile_count(duel, p, eb_loc):
				var eb_idx: int = CustomDuelOps.pile_idx(duel, p, eb_loc, eb_i)
				if eb_idx != 0 and CustomDuelOps.is_monster(duel, eb_idx) and CustomDuelOps.name_matches(duel, eb_idx, "earthbound"):
					return true
		return false
	if cid == 3993:
		# Earthbound Fusion's FIRST effect: "You can only activate this card during the Main Phase, unless a card is in a
		# Field Zone. Fusion Summon 1 DARK Fusion Monster from your Extra Deck, using monsters from your hand or field
		# as material." The summon is the shared FusionExtra primitive, so it is a real Fusion Summon and the summoned
		# card's own on-Fusion-Summon clause fires. The materials may come from the hand or the field, which is what
		# locs [LOC_HAND] means here: the field arm is always searched first by FusionExtra.sources.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		var eb_ph: int = CustomDuelOps.phase(duel)
		if eb_ph != CustomDuelOps.PHASE_M1 and eb_ph != CustomDuelOps.PHASE_M2 and not _eb_fz_occupied(duel):
			return false
		return FusionExtra.can(duel, p, FusionExtra.pool_recipe, [CustomDuelOps.LOC_HAND], _eb_fusion_dark)
	if cid == 3987:
		# Tokusano Shinkyojin: "Send monster(s) from your hand and/or face-up field to the GY whose total Levels equal
		# 10; draw 2 cards." A Normal Spell, activated from the hand, and offered ONLY when an exact-10 set exists:
		# with no legal payment the card would be spent for nothing, so the refusal lives here and not in resolve.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		return not _ts_plans(duel, p).is_empty()
	if cid == 3995:
		# Earthbound Immortal Revival: "Discard 1 card, then target 1 'Earthbound Immortal' monster and 1 Field Spell in
		# your GY; add those targets to your hand." Both targets must exist when the card is activated - with either one
		# missing the discard would be paid for nothing - and the hand must hold a second card to pay with, because a
		# card cannot pay its own discard cost (the D. D. Designator ruling CustomDuelOps.discard_cost records).
		if loc != CustomDuelOps.LOC_HAND:
			return false
		if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) < 2:
			return false
		var ebr_mon := false
		var ebr_fld := false
		for ebr_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
			var ebr_x: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, ebr_i)
			if ebr_x == 0:
				continue
			if _ebi_row_ok(duel, ebr_x):
				ebr_mon = true
			if _field_spell_row(duel, ebr_x):
				ebr_fld = true
		return ebr_mon and ebr_fld
	if cid == 3996:
		# Dark Spirit's Mastery: "Discard 1 card; add 1 'Destiny Board' or 1 Level 8 Fiend monster from your Deck or GY
		# to your hand." Destiny Board is in NO TABLE in this tree (searched by name across the pack: zero rows), so the
		# Level 8 Fiend arm is the only legal add today - a NAMED GAP, not a narrowed clause. The GY half of the card
		# ("banish this card from your GY ... place 'Destiny Board' and/or 'Spirit Message' cards on the bottom of the
		# Deck, then draw the same number") has nothing to place for the same reason and is NOT written.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) < 2:
			return false
		for ds_loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
			for ds_i in CustomDuelOps.pile_count(duel, p, ds_loc):
				if _lvl8_fiend_row(duel, CustomDuelOps.pile_idx(duel, p, ds_loc, ds_i)):
					return true
		return false
	var opp = 1 - p
	var ev := str(ctx.get("event", "free"))
	var pf = CustomDuelOps.pflags(duel, p)
	var t = CustomDuelOps.turn_number(duel)
	if int(pf.get("cannot_activate_st_until_turn", -1)) >= t:
		return false
	if int(pf.get("locked_st_until_ep", -1)) == t:
		return false
	if cid == 3953: # Mature Chronicle (Continuous Spell): "You can remove Chronicle Counters from your field to
		# activate 1 of these effects ... You can only use this effect once per turn." The cost of option N is N
		# counters, so an option is only offered when it is affordable AND has something to act on: a card that offers
		# an effect with no legal target spends the turn's once-per-turn on nothing.
		if loc != CustomDuelOps.LOC_FIELD_ST:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 3953):
			return false
		var mc_n: int = CustomDuelOps.get_counter(duel, p, _mc_zone(duel, p, z), "chronicle")
		if mc_n >= 1 and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3230) >= 0:
			return true
		if mc_n >= 2 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH) > 0:
			return true
		if mc_n >= 3 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0:
			return true
		if mc_n >= 4 and (CustomDuelOps.count_monsters(duel, 0, false) + CustomDuelOps.count_monsters(duel, 1, false) \
				+ CustomDuelOps.count_st(duel, 0, true) + CustomDuelOps.count_st(duel, 1, true)) > 0:
			return true
		if mc_n >= 5 and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 48130397) >= 0:
			return true
		return false
	if cid == 4018: # Joker's Straight (Normal Spell)
		# "Discard 1 card, Special Summon 1 'Queen's Knight' from your Deck, add 1 'King's Knight' or 'Jack's
		# Knight' from your Deck to your hand, then, immediately after this effect resolves, you can Normal Summon
		# 1 monster. ..." The discard needs a card OTHER than this one, and BOTH halves of the effect need a card
		# in the Deck: offered with either missing, the card would be paid for half an effect. The printed
		# "immediately after this effect resolves" Normal Summon is unrestricted, so grant_normal_summon fits it
		# exactly - unlike 4012, whose grant is restricted to a 0 ATK/DEF Fiend and therefore cannot be written.
		if not CustomDuelOps.can_hopt(duel, p, 4018):
			return false
		if CustomDuelOps.free_monster_zone(duel, p) < 0:
			return false
		var js_cost: bool = false
		for js_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
			var js_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, js_i)
			if js_idx != 0 and CustomDuelOps.raw_id(duel, js_idx) != 4018:
				js_cost = true
		if not js_cost:
			return false
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3947) < 0:
			return false
		return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3948) >= 0 \
				or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3949) >= 0
	if cid == 4013: # Face Card Fusion (Normal Spell)
		# "Fusion Summon 1 LIGHT Warrior Fusion Monster from your Extra Deck, using monsters from your hand or
		# field as Fusion Material. If you control 'Queen's Knight', 'King's Knight', or 'Jack's Knight', you can
		# use 1 monster from your Deck as Fusion Material. You can only activate 1 'Face Card Fusion' per turn."
		# The Deck half is ONE slot and only while a knight is controlled, which is what the primitive's opt-in
		# deck_slots is for: passing LOC_DECK in the locations would let every material come from the Deck.
		return CustomDuelOps.can_opd(duel, p, 4013) \
				and FusionExtra.can(duel, p, FusionExtra.pool_recipe, [CustomDuelOps.LOC_HAND], _fcf_target, _fcf_deck_slots(duel, p))
	if cid == 4011: # Super Polymerization (Quick-Play Spell)
		# "Discard 1 card; Fusion Summon 1 Fusion Monster from your Extra Deck, using monsters from either field as
		# Fusion Material." The gate needs a card to discard and a fusion whose recipe the two FIELDS can pay.
		# "Neither player can activate cards or effects in response to this card's activation" IS WRITTEN NOW
		# (2026-12-26): the chain-scoped lock is set in CustomDuelOps.note_activation when 4011 is committed and
		# cleared by the engine at its chain-empty transition on both engines, and response_locked reads it.
		if _poly_discard_slot(duel, p) < 0:
			return false
		return FusionExtra.can(duel, p, FusionExtra.pool_recipe, [], Callable(), 0, true)
	if cid == 4015: # Forbidden Droplet (Quick-Play Spell)
		# "Send any number of other cards from your hand and/or field to the GY; choose that many Effect Monsters
		# your opponent controls, and until the end of this turn, their ATK is halved, also their effects are
		# negated. ... You can only activate 1 'Forbidden Droplet' per turn."
		# The gate needs a card to send and an Effect Monster on the opponent's side to point at: with either
		# missing the card would be spent for nothing.
		# NAMED GAP: "your opponent cannot activate cards, or the effects of cards, with the same original type as
		# the cards sent" has no hook in this tree and is not written.
		# MEASURED (25 Dec 2026): the negation half writes the effects_negated_until zflag the activation gate
		# reads (CustomEffectsStaples.effects_negated_at), and lane_yubel8_4015.json asserts it by name -
		# "p1.zflag.0.effects_negated_until": 1 - so the clause is a measurement, not a claim. What that proves is
		# the flag on the chosen monster for this turn; it does not prove a later activation being refused.
		# THE COST IS READ FROM THE HAND AND THE FIELD (2026-12-27). It was the hand only, so a board whose only
		# payable card was on the field was not offered at all - measured: windows=0 and every expect failed.
		# ZERO IS A DECISION, NOT AN OVERSIGHT: "Send any number of other cards..." admits zero, so this gate is
		# narrower than the card. It refuses an activation that would send nothing and choose nothing - a legal
		# no-op - and refusing it cannot deny a player any effect.
		if not CustomDuelOps.can_opd(duel, p, 4015):
			return false
		if _fd_cost_candidates(duel, p, z if loc != CustomDuelOps.LOC_HAND else -1,
				z if loc == CustomDuelOps.LOC_HAND else -1).is_empty():
			return false
		return _fd_opp_effect_monsters(duel, p) > 0
	if cid == 3952: # One for One (Normal Spell): "Send 1 monster from your hand to the GY; Special Summon 1 Level 1
		# monster from your hand or Deck." With no monster in hand there is no cost to pay, and with no Level 1
		# monster in hand or Deck there is no effect to apply; both are conditions of the ACTIVATION, so the card is
		# not offered at all rather than offered and then doing nothing. A full field also refuses it: the summon
		# would have nowhere to land.
		var ofo_cost: int = 0
		var ofo_ss: bool = false
		for ofo_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
			var ofo_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, ofo_i)
			if ofo_idx == 0 or not CustomDuelOps.is_monster(duel, ofo_idx):
				continue
			ofo_cost += 1
			if CustomDuelOps.monster_level(duel, ofo_idx) == 1:
				ofo_ss = true
		if not ofo_ss:
			for ofo_k in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
				var ofo_d: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, ofo_k)
				if ofo_d != 0 and CustomDuelOps.is_monster(duel, ofo_d) and CustomDuelOps.monster_level(duel, ofo_d) == 1:
					ofo_ss = true
					break
		if ofo_cost <= 0 or not ofo_ss:
			return false
		if CustomDuelOps.free_monster_zone(duel, p) < 0:
			return false
		return true
	if cid == 3943: # Berserker Soul (Quick-Play Spell): "When a monster you control inflicts 1500 or less damage to
		# your opponent by a direct attack: Discard your entire hand (min. 1); excavate the top card of your Deck, and
		# if it is a Monster Card, send it to the GY, and if you do that, inflict 500 damage to your opponent, then
		# repeat this effect up to 7 more times or until you excavate a non-Monster Card. ... You can only activate 1
		# 'Berserker Soul' per turn."
		# THE OFFER IS THE WINDOW. The engine reaches this only inside the after-battle-damage response window, and
		# the condition below re-reads the committed damage rather than trusting the offer: the recorder is
		# CustomDuelOps.battle_damage_final (custom_duel_ops.gd:4600-4610), whose only reader before this card was the
		# harness. A cell that activates this in a Main Phase with no battle that turn must stay unoffered, which is
		# what the turn test below buys.
		if not CustomDuelOps.can_hopt(duel, p, 3943):
			return false
		var bs: Dictionary = CustomDuelOps.state(duel).get("last_battle_damage", {})
		if bs.is_empty() or int(bs.get("turn", -1)) != t:
			return false
		if int(bs.get("recv_p", -1)) != opp or int(bs.get("atk_p", -1)) != p:
			return false
		if not bool(bs.get("direct", false)):
			return false
		var bs_amt: int = int(bs.get("amount", 0))
		if bs_amt <= 0 or bs_amt > 1500:
			return false
		# The record survives the whole turn, so the turn test alone would also offer this card from the hand menu
		# in Main Phase 2. The printed window is the damage step, which lives inside the Battle Phase.
		if CustomDuelOps.phase(duel) != 3:
			return false
		# "Discard your entire hand (min. 1)": the card does not pay for itself, so a hand activation needs at
		# least one OTHER card in hand. Activated from the field the whole hand pays and one card is enough.
		var bs_need: int = 2 if loc == CustomDuelOps.LOC_HAND else 1
		if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) < bs_need:
			return false
		return true
	if cid == 3937: # Nightmare Pain, clause 1: needs a DARK monster in hand or face up on your field, a Yubel card
		# left in the Deck, and the once-per-turn. A card with a resolve branch and no branch here is never offered.
		if not CustomDuelOps.can_hopt(duel, p, 3937):
			return false
		var np_dark: bool = false
		for np_z0 in 5:
			var np_i0: int = CustomDuelOps.zone_idx(duel, p, np_z0)
			if np_i0 != 0 and CustomDuelOps.is_face_up(duel, p, np_z0) and CustomDuelOps.is_monster(duel, np_i0) and ((CustomDuelOps.prop_of(duel, np_i0) >> 29) & 7) == 2:
				np_dark = true
				break
		if not np_dark:
			for np_h in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
				var np_hi: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, np_h)
				if np_hi != 0 and CustomDuelOps.is_monster(duel, np_hi) and ((CustomDuelOps.prop_of(duel, np_hi) >> 29) & 7) == 2:
					np_dark = true
					break
		if not np_dark:
			return false
		for np_y in YUBEL_MENTION_IDS:
			if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, int(np_y)) >= 0:
				return true
		return false
	if cid == 3938: # Opening of the Spirit Gates. can_activate ENDS in `return false`, so without a branch here the
		# card is never offered at all. TWO clauses share this id and the ZONE is what separates them: played from the
		# HAND it is the printed "When this card is activated" search, which is unconditional; face up in the S/T zone
		# it is clause 2, "Once per turn: You can discard 1 card; Special Summon 1 Fiend monster with 0 ATK/DEF from
		# your GY" - which needs its own once-per-turn slot, a card to discard and a legal target in the GY.
		if loc == CustomDuelOps.LOC_FIELD_ST:
			# Two face-up ignitions share this id and each prints its own "Once per turn", so the card is offered
			# while EITHER is legal. The conditions themselves live in the two helpers below so the resolve branch
			# and this gate cannot drift apart.
			return _osg_clause2_ok(duel, p) or _osg_clause3_ok(duel, p)
		return true
	if cid == 3941: # Nightmare Throne. can_activate ENDS in `return false`, so a card with a resolve branch and no
		# branch here is never offered: the router asks, gets false, and the clause is unreachable. This is the line
		# that made the first attempt read STEP can 3941 = false with the handler already written.
		# PRINTED clause 3: "You can only activate 1 'Nightmare Throne' per turn." Read as the player's limit for the
		# turn, which is how the printed wording is applied to a name rather than to a copy, so the mark is keyed on the
		# card id and the player, not on a zone. Slot 2 keeps it apart from slot 1 (clause 2's once-per-turn trigger)
		# and from slot 0 (the activation's own resolution), so no two clauses can spend each other's mark.
		return CustomDuelOps.can_hopt(duel, p, 3941, 2)
	if cid == CustomDuelOps.ORICHALCOS_ID: # The Seal of Orichalcos: "You can only activate this card once per Duel."
		return CustomDuelOps.can_opd(duel, p, CustomDuelOps.ORICHALCOS_ID)
	if cid == 3274: # Rose Bud: needs a face-up Elemental HERO Knospe (3157) and a Poison Rose (3272) in hand or Deck
		var rb_k: bool = false
		for rb_kz in 5:
			if CustomDuelOps.is_face_up(duel, p, rb_kz) and CustomDuelOps.zone_id(duel, p, rb_kz) == 3157:
				rb_k = true
		return rb_k and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3272) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3272) >= 0)
	if cid == 3659: # Heroic Chance: needs a face-up "Heroic" monster you control, once per turn
		return _heroic_zone(duel, p) >= 0 and CustomDuelOps.can_hopt(duel, p, 3659, 1)
	if cid == 3691: # Legacy of a HERO: 2 Fusion Monsters from the GY to the Extra Deck, then draw 3
		# "that list a HERO monster as material" is NOT checked: the tree has no card-text or material
		# lookup, so any Fusion Monster in the GY counts - named gap, same shape as 3212.
		return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) >= 2 and _count_extra_in_gy(duel, p) >= 2
	if cid == 3170: # Fifth Hope
		return _fh_gy_count(duel, p) >= 5
	# Skyscraper 2 - Hero City: needs a free monster zone and an "Elemental HERO" in the GY that was destroyed by
	# battle (same predicate as the resolver). MEASURED 2026-12-09: this predicate is the card's FACE-UP ignition
	# effect, and it was applied to the hand activation too, so a Field Spell that must always be playable from the
	# hand answered can_activate=false with an empty GY and could not be played at all (cell sp2_field.json, red on
	# the unpatched tree, green with the loc guard).
	if cid == 2646 and loc != CustomDuelOps.LOC_HAND:
		return CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.was_battle_destroyed(d, p, CustomDuelOps.raw_id(d, idx))) >= 0
	if cid == 3171: # HERO's Bond
		var hb_up: bool = false
		for hb_pl in 2:
			for hb_z in 5:
				if CustomDuelOps.zone_idx(duel, hb_pl, hb_z) != 0 and CustomDuelOps.is_face_up(duel, hb_pl, hb_z) and CustomDuelOps.zone_id(duel, hb_pl, hb_z) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					hb_up = true
		return hb_up and 5 - CustomDuelOps.count_monsters(duel, p, false) >= 2 and CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, _bond_pred()).size() >= 2
	if cid == 3160: # Hero Heart
		return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, false).is_empty()
	if cid == 3615: # H - Heated Heart: needs one face-up monster of yours to target
		return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false).is_empty()
	if cid == 3161: # Burst Return
		return CustomDuelOps.count_faceup_id(duel, p, 2557) > 0
	if cid == 3162: # Fake Hero
		return CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and not CustomDuelOps.is_extra_deck_monster(d, idx), true) >= 0
	if cid == 3155: # E - Emergency Call
		return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and not CustomDuelOps.is_extra_deck_monster(d, idx), true) >= 0
	if cid == 3156: # A Hero Lives
		return CustomDuelOps.count_monsters(duel, p, true) == 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4, true) >= 0
	if cid == 3276: # Bubble Illusion: only while a face-up "Elemental HERO Bubbleman" is on your side of the field
		return CustomDuelOps.count_faceup_id(duel, p, 2556) > 0
	if cid == 3237: # Hero Mask: face-up monster you control + an "Elemental HERO" in the Deck
		return _hm_has_target(duel, p) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true) >= 0
	if cid == 3277: # Bubble Shuffle: face-up Attack Position Bubbleman you control + face-up Attack Position monster the opponent controls
		return not _bs_zones(duel, p, true).is_empty() and not _bs_zones(duel, opp, false).is_empty()
	if cid == 3186: # Double Hero Attack: you control a Fusion Monster listing Neos as material; HERO Fusion Monster in your GY; OPT
		return CustomDuelOps.can_hopt(duel, p, 3186) and _dha_controls_neos_fusion(duel, p) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not _dha_gy_targets(duel, p).is_empty()
	if cid == 3698: # Mask Change II: one discard, then a higher-Level Masked HERO of the same Attribute
		return CustomDuelOps.can_opt(duel, p, 3698) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 1 and not _mc2_targets(duel, p).is_empty()
	if cid == 3697: # Mask Change: a HERO you control whose Attribute a Masked HERO in the Extra Deck shares
		return CustomDuelOps.free_monster_zone(duel, p) >= 0 and not _mc_targets(duel, p).is_empty()
	if cid == 3298: # O - Oversoul: Special Summon 1 "Elemental HERO" Normal Monster from your GY
		return CustomDuelOps.free_monster_zone(duel, p) >= 0 and not _hero_gy_normals(duel, p).is_empty()
	if cid == 3309: # R - Righteous Justice: destroy Spell/Trap cards equal to the number of "Elemental HERO" cards you control
		return _rj_count(duel, p) >= 1 and not _rj_targets(duel, p, z).is_empty()
	if cid == 3314: # Wrath of Neos: needs a face-up "Elemental HERO Neos" you control
		return CustomDuelOps.count_faceup_id(duel, p, 2561) > 0
	if cid == 3902: # Rainbow Bridge Bifrost: needs a face-up "Valkyrie" you control to point at
		return not _bifrost_targets(duel, p).is_empty()
	if cid == 3290: # Miracle Contact: a Neos-material "Elemental HERO" Fusion in the Extra Deck whose materials are in my hand, field or GY
		return not _mcontact_targets(duel, p).is_empty()
	if cid == 3299: # Parallel World Fusion: an "Elemental HERO" Fusion whose materials are all banished
		return not _pw_targets(duel, p).is_empty()
	if cid == 3236: # Skydive Scorcher: a face-up "Elemental HERO" Fusion of mine to target
		return not _sky_hero_zones(duel, p).is_empty()
	if cid == 3284: # Generation Next: my LP are lower, and a Deck or GY monster fits the difference; once per turn
		var gn_gap: int = _gn_gap(duel, p)
		return CustomDuelOps.can_hopt(duel, p, 3284, 1) and gn_gap > 0 and not _gn_candidates(duel, p, gn_gap).is_empty()
	if cid == 3285: # Hero Flash!!: all four named cards in my GY, and a Normal "Elemental HERO" in the Deck
		return _hf_four_in_gy(duel, p) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not _hf_deck_normals(duel, p).is_empty()
	if cid == 3282: # Feather Shot: a face-up "Elemental HERO Avian" of mine
		return CustomDuelOps.count_faceup_id(duel, p, 2555) > 0
	if cid == 3295: # Neos Fusion: a Neos-material Fusion of exactly 2 in the Extra Deck, both in my hand, Deck or field
		return not _nf_targets(duel, p).is_empty()
	if cid == 3185: # Heroic Envoy: a "Heroic" MONSTER in the Deck, once per turn
		# LOC IS THE RULE HERE, not a detail. The printed GY clause is not implemented (see the helper's NAMED GAP
		# note), and this branch used to ignore loc, so asking about the Graveyard copy returned true and the Deck
		# search then ran FROM THE GY: measured 2026-12-09, can_activate true, hand gained the Heroic monster,
		# deck 35 -> 34. Only the activation menu's silence kept that from happening in play, which is one hook
		# away from a card activating the wrong effect from the wrong place.
		if loc != CustomDuelOps.LOC_HAND and loc != CustomDuelOps.LOC_FIELD_ST:
			return false
		return CustomDuelOps.can_hopt(duel, p, 3185, 1) and not _he_deck_monsters(duel, p).is_empty()
	if cid == 3699: # Dark Calling: a Dark-Fusion-only Fusion in the Extra Deck whose materials are in my hand and/or GY
		return not _dc_targets(duel, p).is_empty()
	if cid == 3700: # Dark Fusion: a Fiend Fusion in the Extra Deck whose materials are in my hand or on my field
		return not _df_targets(duel, p).is_empty()
	if cid == 3797: # Clock Tower Prison has no face-up ignition.
		return loc == CustomDuelOps.LOC_HAND or (loc == CustomDuelOps.LOC_FIELD_SPELL and z == 10 and not CustomDuelOps.is_face_up(duel, p, z))
	if cid == 3994: # Earthbound Prison, a Field Spell: playable from the hand, and from the Field Zone only when it is
		# face down - the same two locations 3797 Clock Tower Prison answers with, because a face-up Field Spell has no
		# ignition of its own and the printed "When this card is activated: You can target 1 Effect Monster your
		# opponent controls" is a NAMED GAP: there is no arm for it here, so activating the card does not yet ask for
		# the target and the negation it would grant does not exist. The second clause (the extra Normal Summon) needs
		# no arm: it is a continuous permission read from the Field Zone in on_continuous_enforce.
		# ZONE 10 IS THE FIELD ZONE, written as the literal on purpose: CustomDuelOps.LOC_FIELD_SPELL is 10 and the
		# same number serves as both the location and the zone, so the name alone does not say which one is meant.
		# 3797 two lines above writes `z == 10` for exactly this test.
		return loc == CustomDuelOps.LOC_HAND or (loc == CustomDuelOps.LOC_FIELD_SPELL and z == 10 and not CustomDuelOps.is_face_up(duel, p, z))
	if cid == 3798: # Dark City at Midnight, clause 2
		# PRINTED: "You can only use each of the following effects of 'Dark City at Midnight' once per turn. During
		# your Main Phase, if this card was activated this turn: You can add 1 'Destiny HERO' monster or 1 card that
		# mentions a 'Destiny HERO' monster by name from your Deck to your hand."
		# THREE LOCATIONS, three answers, and the face-down one is why this block is not a single return:
		#  - from the hand, playing the card: legal, no condition of its own. The activation is recorded in resolve.
		#  - face-down in the Field Zone, the activation of a Set Field Spell: also an ACTIVATION, so also legal. A
		#    refusal here would stop a Set Field Spell from being flipped at all (2680 records the same shape).
		#  - face-up in the Field Zone: the effect, which needs its own Main Phase, the activation record, the
		#    once-per-turn, and a legal card in the Deck.
		if loc == CustomDuelOps.LOC_HAND:
			return true
		if loc != CustomDuelOps.LOC_FIELD_SPELL and loc != CustomDuelOps.LOC_FIELD_ST:
			return false
		if z != 10:
			return false
		if not CustomDuelOps.is_face_up(duel, p, z):
			return true
		if CustomDuelOps.turn_player(duel) != p:
			return false
		if CustomDuelOps.phase(duel) != CustomDuelOps.PHASE_M1 and CustomDuelOps.phase(duel) != CustomDuelOps.PHASE_M2:
			return false
		# "if this card was activated this turn": the record resolve writes, keyed on the turn number so it expires by
		# itself. Without it a copy that has been face-up since an earlier turn could search on every one of its turns.
		if int(CustomDuelOps.pflags(duel, p).get("darkcity_activated_turn", -1)) != t:
			return false
		if not CustomDuelOps.can_opt(duel, p, 3798, 0):
			return false
		return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, _dc_midnight_pred(), true) >= 0
	# 3910 Mischief of the Time Goddess, the two activation rules: "Cannot be activated as Chain Link 2 or higher", and
	# the rider its own delayed clause writes ("If you do, you cannot activate 'Mischief of the Time Goddess' until the
	# end of that turn"). chain_depth() is the number of links ALREADY on the chain, so this activation would be link
	# chain_depth+1 and the refusal is chain_depth >= 1 - read from the engine's own counter (0xa15fc0 on Core, the
	# Joey counter behind the same helper), not from a guess about what the caller is doing.
	if cid == 3910:
		if CustomDuelOps.chain_depth(duel) >= 1:
			return false
		return int(pf.get("mischief_lock_turn", -1)) < CustomDuelOps.turn_number(duel)
	match cid:
		1532: # Skull Lair: banish N monsters from your GY; destroy 1 face-up monster of Level N
			var lair_gy: int = _lair_gy_monsters(duel, p).size()
			if lair_gy <= 0:
				return false
			for lair_p in 2:
				for lair_z in 5:
					var lair_idx: int = CustomDuelOps.zone_idx(duel, lair_p, lair_z)
					if lair_idx != 0 and CustomDuelOps.is_face_up(duel, lair_p, lair_z):
						var lair_lv: int = CustomDuelOps.monster_level(duel, lair_idx)
						if lair_lv >= 1 and lair_lv <= lair_gy:
							return true
			return false
		3134: # Cards of the Red Stone
			return CustomDuelOps.can_hopt(duel, p, 3134) and _red_stone_cost(duel, p) >= 0 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) >= 2
		3135: # Inferno Fire Blast
			return _inferno_target(duel, p) >= 0
		3144: # Double Summon: the extra Normal Summon/Set can only be gained once per turn
			return int(CustomDuelOps.pflags(duel, p).get("double_summon_turn", -1)) != t
		3143: # Dark Factory of Mass Production
			return not CustomDuelOps.is_necrovalley_active(duel) and _factory_targets(duel, p).size() == 2
		3137: # Return of the Dragon Lords
			return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _dragon_lords_target(duel, p) >= 0
		3132: # Red-Eyes Insight
			return CustomDuelOps.can_hopt(duel, p, 3132) and _red_eyes_insight_cost(duel, p) != Vector2i(-1, -1) and _red_eyes_insight_target(duel, p) >= 0
		3130: # Level Up!
			return _level_up_zone(duel, p) >= 0 # c25290459: no once-per-turn limit; the sent LV monster frees its own zone, so a full field is fine
		2507: # Ancient Chant
			if loc == CustomDuelOps.LOC_GRAVE:
				return CustomDuelOps.can_hopt(duel, p, 2507)
			return CustomDuelOps.can_hopt(duel, p, 2507) and (_find_in_pile(duel, p, CustomDuelOps.LOC_DECK, [2501]) >= 0 or (not CustomDuelOps.is_necrovalley_active(duel) and _find_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, [2501]) >= 0))
		2517: # Blaze Cannon
			return CustomDuelOps.has_faceup_id(duel, p, 2501)
		2520: # Book of Moon
			return _has_faceup_monster_any(duel)
		2522: # Brain Control
			return CustomDuelOps.can_pay_lp(duel, p, 800) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.count_monsters(duel, opp, true) > 0
		2530: # Contract with Exodia
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and _has_all_5_forbidden_in_gy(duel, p) and _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [2573]) >= 0
		2547: # Dimension Fusion
			return CustomDuelOps.can_pay_lp(duel, p, 2000) and ((CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH) > 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0) or (CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_BANISH) > 0 and CustomDuelOps.free_monster_zone(duel, opp) >= 0))
		2548: # Dimension Fusion Destruction
			return _can_summon_armityle_from_extra(duel, p)
		2549: # Divine Evolution
			for zz in 5:
				var idx = CustomDuelOps.zone_idx(duel, p, zz)
				if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz):
					var rid = CustomDuelOps.raw_id(duel, idx)
					if (CustomDuelOps.is_divine_beast(duel, idx) or rid in CustomDuelOps.WICKED_GOD_IDS) and not bool(CustomDuelOps.zflags(duel, p, zz).get("divine_evolved", false)):
						return true
			return false
		2571: # Enemy Controller
			return CustomDuelOps.count_monsters(duel, opp, true) > 0
		2576, 2577, 2597, 2604, 2610, 2619, 2645, 2646, 2679, 2680, 2697, 2698, 2726, 2753, 2760, 2784, 2788, 2804, 2807, 2810, 2838, 2845, 2846, 2880, 2929, 2930, 2934, 2948, 2949, 2956, 3004, 3009, 3051, 3076, 3078, 3091, 3119, 3120, 3254, 3292:
			if cid == 2610 and loc == CustomDuelOps.LOC_FIELD_ST:
				# Millennium Revelation: offered only when one of its two effects can really be used.
				var mr_god: bool = CustomDuelOps.can_opt(duel, p, 2610, 0) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_divine_beast(d, idx)) >= 0 \
					and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.NATIVE_MONSTER_REBORN) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, CustomDuelOps.NATIVE_MONSTER_REBORN) >= 0)
				var mr_ra: bool = false
				if CustomDuelOps.can_opt(duel, p, 2610, 1) and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, CustomDuelOps.NATIVE_MONSTER_REBORN) >= 0:
					for ra_id in CustomDuelOps.RA_IDS:
						if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, ra_id) >= 0:
							mr_ra = true
				return mr_god or mr_ra
			if cid == 2679 and loc == CustomDuelOps.LOC_FIELD_ST:
				return int(CustomDuelOps.zflags(duel, p, z).get("wmc_counters", 0)) > 0
			if cid == 2680 and (loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL):
				# Playing/flipping the Field Spell has no condition; the monster-in-hand gate belongs to the already face-up effect.
				if z >= 5 and z <= 10 and not CustomDuelOps.is_face_up(duel, p, z):
					return true
				return CustomDuelOps.can_hopt(duel, p, 2680) and CustomDuelOps.free_st_zone(duel, p) >= 0 and _has_monster_in_hand(duel, p)
			if cid == 2804 and loc == CustomDuelOps.LOC_FIELD_ST:
				return CustomDuelOps.can_opt(duel, p, 2804, z) and CustomDuelOps.count_monsters(duel, p, false) == 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 2) >= 0
			if cid == 2810 and loc == CustomDuelOps.LOC_FIELD_ST:
				return CustomDuelOps.turn_player(duel) == p and CustomDuelOps.can_opt(duel, p, 2810, z) and CustomDuelOps.can_pay_lp(duel, p, 300)
			if cid == 2929 and loc == CustomDuelOps.LOC_FIELD_ST:
				return CustomDuelOps.count_monsters(duel, p, false) > 0
			if cid == 2934 and loc == CustomDuelOps.LOC_FIELD_ST:
				return CustomDuelOps.can_opt(duel, p, 2934, z) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_union_in_hand_lv4(duel, p) >= 0
			if cid == 3009 and loc == CustomDuelOps.LOC_FIELD_ST:
				return CustomDuelOps.can_opt(duel, p, 3009, z) and CustomDuelOps.can_pay_lp(duel, p, 500) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0
			return true
		2579: # Fist of Fate
			return CustomDuelOps.can_hopt(duel, p, 2579) and CustomDuelOps.has_faceup_id(duel, p, 2500) and CustomDuelOps.count_monsters(duel, opp, true) > 0
		2598: # Lightning Vortex
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - (1 if loc == CustomDuelOps.LOC_HAND else 0) > 0 and CustomDuelOps.count_monsters(duel, opp, true) > 0
		2599, 3112: # Magical Mallet / Reload
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0
		2607: # Metamorphosis
			return CustomDuelOps.count_monsters(duel, p, false) > 0 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION) > 0
		2608: # Millennium Ankh
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_in_pile(duel, p, CustomDuelOps.LOC_FUSION, [2660]) >= 0 and _count_forbidden_available(duel, p) >= 5
		2615: # Miracle Fusion
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and _can_miracle_fusion(duel, p)
		3176: # Red-Eyes Fusion
			return CustomDuelOps.can_hopt(duel, p, 3176) and _can_red_eyes_fusion(duel, p)
		2622: # Obliterate!!! Blaze
			# TWO BRANCHES, EVENT BY EVENT. The effect-damage window asks the card's own gate whether it answers THIS
			# damage: a Set copy says yes, and the player is then asked (before this the arm ignored ctx entirely, so a
			# face-down copy resolved itself and paid half its controller's LP with nobody asked). Any other event - a
			# chain negation, an attack declaration, a summon - gets an explicit no. A free activation (cast from the
			# hand, ctx {}) keeps its printed condition.
			var ev2622: String = str(ctx.get("event", "free"))
			if ev2622 == "effect_damage_incoming":
				return true
			if ev2622 != "free":
				return false
			# THE RULING, NOT THE PRINTED TEXT ALONE. OCG Card Database ruling (db #20234, via
			# yugipedia.com/wiki/Card_Rulings:Obliterate!!!_Blaze): "It can be activated if there is at least 1 card in
			# either player's Spell & Trap Zone AND you have 5 or more 'Forbidden One' monsters in your hand and/or
			# Deck." The gate that stood here asked for a face-up Exodia monster ON THE FIELD, which the ruling does
			# not require and which is not what the cost clause needs either - the five pieces come from hand and Deck.
			var st_any: bool = false
			for st_pl in 2:
				for st_z in range(5, 10):
					if CustomDuelOps.zone_idx(duel, st_pl, st_z) != 0:
						st_any = true
						break
				if st_any:
					break
			if not st_any:
				return false
			var fo_n: int = 0
			for fo_loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
				for fo_i in CustomDuelOps.pile_count(duel, p, fo_loc):
					if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, fo_loc, fo_i)) in CustomDuelOps.FORBIDDEN_ONE_IDS:
						fo_n += 1
			return fo_n >= 5
		2647: # Smashing Ground
			return CustomDuelOps.count_monsters(duel, opp, true) > 0
		2649: # Soul Crossing
			return CustomDuelOps.can_hopt(duel, p, 2649) and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2] and _find_divine_in_hand(duel, p) >= 0 and (CustomDuelOps.count_monsters(duel, 0, false) + CustomDuelOps.count_monsters(duel, 1, false)) >= 3
		2653: # The Breaking Ruin God
			if loc == CustomDuelOps.LOC_GRAVE:
				return CustomDuelOps.can_hopt(duel, p, 2653, 2) and CustomDuelOps.brg_tribute_trigger(duel, p) and _count_pile_monsters(duel, opp, CustomDuelOps.LOC_GRAVE) > 0
			return CustomDuelOps.can_hopt(duel, p, 2653) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel) and (_find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [2500]) >= 0 or _find_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, [2500]) >= 0)
		2654: # The Claw of Hermos: needs an Extra Deck Hermos fusion whose printed Type has a monster in hand or on the field
			return CustomDuelOps.can_hopt(duel, p, 2654) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomLegendary.claw_can_activate(duel, p)
		2655: # The Eye of Timaeus
			return CustomDuelOps.can_hopt(duel, p, 2655) and _has_dm_on_field(duel, p) and (_find_in_pile(duel, p, CustomDuelOps.LOC_FUSION, [2506, 2542]) >= 0)
		2656: # The Fang of Critias
			return CustomDuelOps.can_hopt(duel, p, 2656) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _can_fang_of_critias(duel, p) >= 0
		2659: # The True Name
			return CustomDuelOps.can_hopt(duel, p, 2659) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0
		2666: # Thunderforce Attack
			return CustomDuelOps.can_hopt(duel, p, 2666) and CustomDuelOps.has_faceup_id(duel, p, 2502) and CustomDuelOps.count_monsters(duel, opp, true) > 0
		2673: # Toon Table of Contents
			return _find_in_pile(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.TOON_IDS) >= 0
		2695: # Ookazi
			return true
		2704: # Double Snare
			for ds_p in 2:
				for ds_z in 10:
					if CustomDuelOps.is_trap_negator_at(duel, ds_p, ds_z):
						return true
			return false
		2716: # After the Struggle
			return CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_M1
		2717: # Super Rejuvenation
			return true
		2719: # A Wingbeat of Giant Dragon
			return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 1 and CustomDuelOps.monster_level(d, idx) >= 5, true, false).is_empty()
		2722: # Creature Swap
			return CustomDuelOps.count_monsters(duel, p, false) > 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0
		2725: # Reinforcement of the Army
			return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 15 and CustomDuelOps.monster_level(d, idx) <= 4) >= 0
		2727: # Fengsheng Mirror
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		2729, 2755, 2756, 2879, 2897, 2924, 2950, 2964, 3008, 3011, 3016, 3052, 3054, 3079, 3081, 3082, 3096, 3217, 3275, 3279, 3287, 3294, 3312, 3913:
			# Una carta ya activada boca arriba en la zona de magias/trampas no se
			# puede volver a activar (evita reutilizar equipos como 3054 o 3081).
			if loc == CustomDuelOps.LOC_FIELD_ST and z >= 5 and z <= 10 and CustomDuelOps.is_face_up(duel, p, z):
				return false
			if cid == 3008 or cid == 3052:
				# A CARD CANNOT PAY ITS OWN COST. Activated from the hand, the card is IN that hand while this gate runs, so
				# a bare hand count lets the spell satisfy its own "send 1 card from your hand to the GY". Ruling: with a
				# discard-1 cost you cannot activate the card when it is the only card in your hand (D. D. Designator).
				# Measured before this fix: hand [3008] alone, can_activate true.
				if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - (1 if loc == CustomDuelOps.LOC_HAND else 0) <= 0:
					return false
			return not _choose_equip_target(duel, p, cid).is_empty()
		2736: # The Puppet Magic of Dark Ruler
			return not CustomDuelOps.is_necrovalley_active(duel) and not _puppet_plan(duel, p).is_empty()
		2743: # Emergency Provisions
			return CustomDuelOps.count_st(duel, p, true) > 1
		2748: # Dragon's Gunfire
			return _has_race_on_field(duel, p, 1)
		2752: # Magic Reflector
			return CustomDuelOps.count_st(duel, p, true) > 1
		2775: # Stamping Destruction
			return _has_race_on_field(duel, p, 1) and (CustomDuelOps.count_st(duel, opp, true) > 0 or CustomDuelOps.count_st(duel, p, true) > 1)
		2786: # The Warrior Returning Alive
			return not CustomDuelOps.is_necrovalley_active(duel) and _find_race_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, 15) >= 0
		2789: # The Secret of the Bandit
			# Printed text: "Select 1 face-up monster on the field." Either player's monster is a legal target, so the
			# gate asks for a face-up monster on the field, not one of your own. A board where only the opponent has a
			# monster is a legal activation and used to be refused here.
			return CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_M1 and _has_faceup_monster_any(duel)
		2793: # Book of Life
			return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_race_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, 2) >= 0 and CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx)) >= 0
		2806: # Reversal Quiz
			# Printed text: "Send all cards in your hand and on your side of the field to the Graveyard. Call the type of card
			# (Spell, Trap, or Monster) on top of your Deck." Sending is unconditional and a single card satisfies it, so the
			# only thing the activation needs is a top card to call. The old arm also demanded hand + field > 1, which refused
			# a legal activation on a board with one card to send.
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0
		2808: # Hieroglyph Lithograph
			return CustomDuelOps.can_pay_lp(duel, p, 1000)
		2809: # Different Dimension Capsule
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0
		2830: # Book of Taiyou
			return _has_facedown_monster_any(duel)
		3983: # One Day of Peace: a Normal Spell, activated from the hand. Its window lives in CustomDuelOps.odop_*
			return loc == CustomDuelOps.LOC_HAND
		2831: # Question
			return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx)) >= 0
		2834: # Timidity
			return true
		2853: # Reasoning (c58577036): the opponent declares the Level (1-12)
			# Printed text has no condition on the activation: the opponent declares a Level, then you excavate until a
			# Normal Summonable monster appears. The old arm demanded one in the Deck "else it would mill the whole Deck",
			# which is what the card does when there is none - the mill is the print, not a reason to refuse the activation.
			# What the activation does need is a card to excavate, so an empty Deck stays refused; the free-zone condition
			# is gone because the resolver already sends the excavated monster to the GY when there is no zone for it.
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0
		2862: # Royal Tribute
			return CustomDuelOps.is_necrovalley_active(duel)
		2863: # Terraforming
			return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 2) >= 0
		2868: # Pyramid Energy
			return CustomDuelOps.count_monsters(duel, p, true) > 0
		2872: # Secret Pass to the Treasures
			return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_atk(d, pl, zz) <= 1000, true, false).is_empty()
		2873: # Dark Designator
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_DECK) > 0
		2892: # Tribute Doll
			return CustomDuelOps.count_monsters(duel, p, false) > 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) == 7) >= 0
		2893: # Emblem of Dragon Destroyer
			return _find_in_pile(duel, p, CustomDuelOps.LOC_DECK, [CustomDuelOps.NATIVE_BUSTER_BLADER]) >= 0 or (not CustomDuelOps.is_necrovalley_active(duel) and _find_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, [CustomDuelOps.NATIVE_BUSTER_BLADER]) >= 0)
		2896: # Gather Your Mind
			return CustomDuelOps.can_hopt(duel, p, 2896) and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2896) >= 0
		2901: # Poison of the Old Man
			return true
		2902: # Combination Attack
			return CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not _combo_attack_candidates(duel, p).is_empty()
		3909: # Valkyrie's Embrace: every monster you control is a "Valkyrie", one of them is in Attack Position, and the opponent controls a face-up monster
			if not CustomDuelOps.can_hopt(duel, p, 3909):
				return false
			var ve_all: bool = true
			var ve_atk: bool = false
			for ve_z in 5:
				var ve_i: int = CustomDuelOps.zone_idx(duel, p, ve_z)
				if ve_i == 0:
					continue
				if not CustomDuelOps.name_matches(duel, ve_i, "valkyrie"):
					ve_all = false
				elif CustomDuelOps.is_face_up(duel, p, ve_z) and CustomDuelOps.is_atk_pos(duel, p, ve_z):
					ve_atk = true
			if not ve_all or not ve_atk:
				return false
			for vo_z in 5:
				var vo_i: int = CustomDuelOps.zone_idx(duel, opp, vo_z)
				if vo_i != 0 and CustomDuelOps.is_face_up(duel, opp, vo_z):
					return true
			return false
		3911: # Final Light: pay in multiples of 1000, one differently-named "Valkyrie" from the GY per 1000
			if not CustomDuelOps.can_hopt(duel, p, 3911) or not CustomDuelOps.can_pay_lp(duel, p, 1000):
				return false
			return not _final_light_ids(duel, p).is_empty()
		3901: # Ride of the Valkyries: a differently-named "Valkyrie" in the hand and a free monster zone, or the GY effect
			if loc == CustomDuelOps.LOC_GRAVE:
				# "You can banish this card from your GY; add 1 'Mischief of the Time Goddess' from your Deck to your
				# hand. You can only use this effect of 'Ride of the Valkyries' once per turn." Slot 1 keeps the GY
				# effect apart from the hand activation, which has its own once-per-turn.
				return CustomDuelOps.can_hopt(duel, p, 3901, 1) \
						and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3910) >= 0
			if CustomDuelOps.free_monster_zone(duel, p) < 0:
				return false
			return not _ride_valkyries_ids(duel, p).is_empty()
		3912: # Nibelung's Treasure: no other cards in the hand, Nibelung's Ring still in the Deck, an opponent's monster to hold it
			if not CustomDuelOps.can_hopt(duel, p, 3912):
				return false
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) != 1:
				return false
			if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3913) < 0:
				return false
			if _free_st_zone(duel, opp) < 0:
				return false
			for nt_z in 5:
				var nt_i: int = CustomDuelOps.zone_idx(duel, opp, nt_z)
				if nt_i != 0 and CustomDuelOps.is_face_up(duel, opp, nt_z):
					return true
			return false
		2904, 3018, 3047, 3053, 3083, 3611: # Ritual Spells: needs the Ritual Monster in hand and enough Levels to Tribute
			return _can_ritual(duel, p, cid)
		2918: # Double Spell
			return _find_spell_in_pile(duel, p, CustomDuelOps.LOC_HAND) >= 0 and _find_spell_in_pile(duel, opp, CustomDuelOps.LOC_GRAVE) >= 0 and not CustomDuelOps.is_necrovalley_active(duel)
		2921: # Mega Ton Magical Cannon
			return CustomDuelOps.total_spell_counters(duel, p) >= 10
		2926: # Jar Robber
			return ev == "chain_negate" and int(ctx.get("target_card_id", 0)) == CustomDuelOps.NATIVE_POT_OF_GREED
		2928: # Ante
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - (1 if loc == CustomDuelOps.LOC_HAND else 0) > 0 and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		2958: # My Body as a Shield
			return ev == "chain_negate" and CustomDuelOps.can_pay_lp(duel, p, 1500) and bool(ctx.get("destroys_monster", false))
		2961: # Dark Core
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - (1 if loc == CustomDuelOps.LOC_HAND else 0) > 0 and _has_faceup_monster_any(duel)
		2963: # Autonomous Action Unit
			return CustomDuelOps.can_pay_lp(duel, p, 1500) and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx)) >= 0
		2972: # Amazoness Spellcaster
			return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.AMAZONESS_IDS, true, false).is_empty() and CustomDuelOps.count_monsters(duel, opp, true) > 0
		2977: # Diffusion Wave-Motion
			return CustomDuelOps.can_pay_lp(duel, p, 1000) and CustomDuelOps.count_monsters(duel, opp, false) > 0 and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 18 and CustomDuelOps.monster_level(d, idx) >= 7, true, false).is_empty()
		2984: # Spellbook Organization
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) >= 1
		2988: # A Deal with Dark Ruler
			var dwr_ok := false
			for dwr_cid in (CustomDuelOps.state(duel)["sent_gy_field_this_turn"][p] as Array):
				var dwr_ix: int = duel.cards.index_of(int(dwr_cid) & 0xffff)
				if dwr_ix > 0 and ((duel.cards.prop(dwr_ix) >> 20) & 0x1f) < 0x15 and ((duel.cards.prop(dwr_ix) >> 25) & 0xf) >= 8:
					dwr_ok = true
					break
			return dwr_ok and CustomDuelOps.free_monster_zone(duel, p) >= 0 and (_find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [3070]) >= 0 or _find_in_pile(duel, p, CustomDuelOps.LOC_DECK, [3070]) >= 0)
		3003: # Dragged Down into the Grave
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - (1 if loc == CustomDuelOps.LOC_HAND else 0) > 0 and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		3005: # Fairy of the Spring
			return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 3) >= 0
		3010: # Cost Down
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - (1 if loc == CustomDuelOps.LOC_HAND else 0) > 0
		3013: # Spell Reproduction
			# activated from the hand, this card is itself one of the Spells counted in the hand
			return _count_spells_in_pile(duel, p, CustomDuelOps.LOC_HAND) - (1 if loc == CustomDuelOps.LOC_HAND else 0) >= 2 and not CustomDuelOps.is_necrovalley_active(duel) and _find_spell_in_pile(duel, p, CustomDuelOps.LOC_GRAVE) >= 0
		3017: # Falling Down
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0
		3043: # Different Dimension Gate
			return CustomDuelOps.count_monsters(duel, p, false) > 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0
		3045: # Token Thanksgiving
			return _count_tokens_on_field(duel) > 0
		3050: # Mustering of the Dark Scorpions
			return CustomDuelOps.has_faceup_id(duel, p, 2550) and CustomDuelOps.free_monster_zone(duel, p) >= 0
		3055: # Checkmate
			return CustomDuelOps.has_faceup_id(duel, p, 3023) and CustomDuelOps.count_monsters(duel, p, false) >= 2
		3080: # Final Countdown
			return CustomDuelOps.can_pay_lp(duel, p, 2000)
		3095: # Ojama Delta Hurricane!!: only while "Ojama Green", "Ojama Yellow" and "Ojama Black" are all face-up on your field
			return CustomDuelOps.has_faceup_id(duel, p, 2999) and CustomDuelOps.has_faceup_id(duel, p, 3177) and CustomDuelOps.has_faceup_id(duel, p, 3178) and CustomDuelOps.total_field_cards(duel, opp) > 0
		1068: # Snatch Steal (base id): "Equip this card to a face-up monster on your opponent's field to take control of it"
			# LOC_FIELD_ST as well as the hand: an Equip Spell may be Set first and activated later, which is legal play
			# and is also the only shape this harness can judge - a hand activation of a base-id Spell hits the SPELL->GY
			# placement, which has no row for base ids and returns UNMEASURED.
			# NO EMPTY MONSTER ZONE, NO ACTIVATION (2026-12-18). Taking control of a monster puts it in a monster zone of
			# yours, so with all five occupied the card cannot resolve the take and must not be offered at all.
			# Ruling on record (Yugipedia, Snatch Steal rulings, Spirit Reaper): "You cannot activate Snatch Steal or
			# Change of Heart and target Spirit Reaper if you do not have an empty Monster Card Zone."
			# Deliberately NOT handled here: a legal activation that loses its last free slot while the chain resolves
			# (that case destroys the monster), and reversion into a full original row. Both are unmeasured.
			return (loc == CustomDuelOps.LOC_HAND or loc == CustomDuelOps.LOC_FIELD_ST) \
					and CustomDuelOps.count_monsters(duel, opp, true) > 0 \
					and CustomDuelOps.count_monsters(duel, p, false) < 5
		1046: # Germ Infection (base id): "Can be equipped to a NON-MACHINE monster on your opponent's field"
			if loc != CustomDuelOps.LOC_HAND and loc != CustomDuelOps.LOC_FIELD_ST:
				return false
			for gz in 5:
				if CustomDuelOps.zone_idx(duel, opp, gz) != 0 and CustomDuelOps.is_face_up(duel, opp, gz) and CustomDuelOps.is_monster(duel, CustomDuelOps.zone_idx(duel, opp, gz)) and CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, opp, gz)) != 20:
					return true
			return false
		3181: # Ojama Match
			return CustomOjama.can_activate(duel, p, loc, z, ctx)
		3254: # Ojama Country (face-up, once per turn)
			return loc == CustomDuelOps.LOC_FIELD_ST and CustomOjama.country_can_activate(duel, p, z)
		3506: # Legend of Heart
			return CustomLegendary.loh_can_activate(duel, p, loc, z, ctx)
		3110: # Ultra Evolution Pill
			return _has_race_on_field(duel, p, 20, false) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 9) >= 0
		3111: # Multiplication of Ants
			return _has_race_on_field(duel, p, 10, false)
		3114: # Primal Seed
			return (CustomDuelOps.has_faceup_id(duel, 0, 2515) or CustomDuelOps.has_faceup_id(duel, 1, 2515) or CustomDuelOps.has_faceup_id(duel, 0, 2527) or CustomDuelOps.has_faceup_id(duel, 1, 2527)) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH) >= 2
		3117: # D.D. Designator
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		3118: # Gryphon's Feather Duster
			# Al menos 1 Magia/Trampa propia: la regla OCG de la carta analoga cubre el caso vacio
			# (yugipedia Card_Rulings:Harpie's_Feather_Duster, OCG: "You cannot activate Harpie's Feather Duster
			# if your opponent controls no Spell/Trap Cards"). El texto impreso no escribe condicion, pero con
			# cero cartas no hay nada que destruir. "> 1" era mas estricto que la regla: con una sola carta
			# propia la activacion se rechazaba (medido, celda 1 de gryphons_feather_duster_3118.json).
			return CustomDuelOps.count_st(duel, p, true) > 0
		3900: # Monster Reincarnation: a card from the hand is the cost, a monster in the GY is the target
			# "> 0" counted the card being activated, which is in the hand when this gate runs, so the spell satisfied
			# its own cost requirement and resolved with nothing else in hand (measured: hand [3900] alone, can_activate
			# true, the spell discarded ITSELF and the GY monster came back). A card cannot pay its own discard cost -
			# UDE FAQ, D. D. Designator, the same "discard 1 card" cost: "You can't activate ... if 'D. D. Designator' is
			# the only card in your hand", and Netrep states it as "You MUST have another card in your hand besides
			# 'D. D. Designator' in order to activate this card." One other card is the requirement, so "> 1".
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 1 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true) >= 0
	if cid == 3931: # Fusion Recovery: BOTH printed targets must exist when the card is activated - a "Polymerization" in
		# the GY and a monster in the GY that was used as Fusion Material (see _fr_is_used_material for the named gap).
		return _fr_poly_index(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, i): return _fr_is_used_material(d, p, i)) >= 0
	if cid == 3932: # Future Fusion Nova: "You can only activate 1 ... per turn" (an OPD), and the Deck must hold every
		# material of a LIGHT Machine Fusion that lists "Cyber Dragon".
		return CustomDuelOps.can_opd(duel, p, 3932) and FusionExtra.can(duel, p, FusionExtra.pool_recipe, [CustomDuelOps.LOC_DECK], _ffn_target)
	if cid == 1023: # Tribute to the Doomed: "Discard 1 card, then target 1 monster on the field; destroy that target."
		# BOTH CONDITIONS, because the target is fixed at ACTIVATION: a card in hand to pay with, and at least one
		# monster on either side to point at. The spell does not pay its own cost - it is in the hand when this gate
		# runs - which is why the count is "> 1" and not "> 0" (same rule, same reason as 3900 Monster
		# Reincarnation below: UDE FAQ, D. D. Designator). A monster but no other card cannot pay; cards but an
		# empty field has nothing legal to target, and a targeting card needs its target to exist when it is
		# activated - it is not a resolution that fizzles.
		return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 1 \
				and not CustomDuelOps.collect_matching_zones(duel, func(_d, _pl, zz, _idx): return zz < 5).is_empty()
	if cid == 4019: # Allure of Darkness: a Normal Spell with no condition on the activation. The hand it sends is
		# whatever is in it AFTER the two draws, so a gate that counted the hand at activation would be reading a
		# different hand than the card reads (see the resolver).
		return loc == CustomDuelOps.LOC_HAND
	return false


## Clock Tower Prison (3797) clause 3, the summon half: "Special Summon 1 'Destiny HERO - Dreadmaster' from your
## hand or Deck." MANDATORY - the text has no "you can", so nothing is asked and no once-per-turn is spent (the card
## has left the field by now). Hand first, then Deck, then a shuffle for the search. With neither, the clause simply
## does nothing: the card is already in the GY and there is no Dreadmaster to bring out.
static func _clock_tower_dreadmaster(duel, p: int) -> void:
	p &= 1
	var dm_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3916)
	if dm_hi >= 0:
		var dm_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, dm_hi, p)
		_ctp_mark_and_clause1(duel, p, dm_z)
		return
	var dm_di: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3916)
	if dm_di >= 0:
		var dm_zd: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, dm_di, p)
		CustomDuelOps.shuffle_deck(duel, p)
		_ctp_mark_and_clause1(duel, p, dm_zd)


## The summon above is the ONLY route the print names for Dreadmaster's clause 1, so this is the only writer of the mark.
## Written on the zone the monster actually landed in: a summon that came back -1 (no free zone, blocked field) leaves
## no mark behind for a clause that has nothing to run on. The clause erases it, so the mark never outlives its consumer.
static func _ctp_mark_and_clause1(duel, p: int, z: int) -> void:
	if z < 0 or z >= 5:
		return
	CustomDuelOps.zflags(duel, p, z)[CustomEffectsMonsters2.DREADMASTER_CTP_MARK] = true
	CustomEffectsMonsters2.dreadmaster_ctp_clause1(duel, p, z)


static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	if cid == 1081:
		_painful_choice(duel, p)
		return true
	if cid == 3984:
		# Abomination's Prison (3984). Two clauses, one resolver: the printed activation ADDS an Unchained card from
		# the Deck, the Set-destroyed clause SPECIAL SUMMONS an Unchained monster from the Deck. The summon goes
		# through special_summon_from_pile, the route that consults ss_lock_refuses.
		var ab_ss: bool = str(ctx.get("event", "")) == "destroyed_set"
		var ab_rows: Array = _unchained_cards(duel, p, CustomDuelOps.LOC_DECK, ab_ss)
		if ab_rows.is_empty():
			return false
		var ab_take := func(ab_loc: int, ab_i: int) -> void:
			if ab_ss:
				CustomDuelOps.special_summon_from_pile(duel, p, ab_loc, ab_i, p, true, false)
			else:
				CustomDuelOps.add_from_pile_to_hand(duel, p, ab_loc, ab_i)
		CustomDuelOps.choose_rows_then(duel, p, ab_rows, CustomDuelOps.lang_text(
			"سجن البغيض: أضف بطاقة غير مقيّدة من المجموعة؟",
			"Prisión del Abominable: ¿añadir una carta Desencadenada del Deck?",
			"Abomination's Prison: add 1 Unchained card from your Deck?"),
			ab_take)
		return true
	if cid == 3993 and loc == CustomDuelOps.LOC_GRAVE:
		# Earthbound Fusion from the GY: the banish is the cost and it is this card, so it is found by id and banished
		# first; the rows for the summon are collected AFTER that, because banishing renumbers the pile. The Extra Deck
		# lock the card prints is a NAMED GAP, the same one 3999's arm records: ss_lock_refuses knows the kinds divine,
		# machine, dark_hero, hero and heroic and has no "fusion" kind, so writing it here would do nothing while
		# reading as done. Synchro does not exist in this tree at all, so the printed exception is Fusion only.
		CustomDuelOps.mark_hopt(duel, p, 3993, 1)
		var eb_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3993)
		if eb_gi < 0:
			return true
		CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, eb_gi)
		var eb_rows: Array = []
		for eb_l2 in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
			for eb_i2 in CustomDuelOps.pile_count(duel, p, eb_l2):
				var eb_x2: int = CustomDuelOps.pile_idx(duel, p, eb_l2, eb_i2)
				if eb_x2 != 0 and CustomDuelOps.is_monster(duel, eb_x2) and CustomDuelOps.name_matches(duel, eb_x2, "earthbound"):
					eb_rows.append([eb_l2, eb_i2])
		if eb_rows.is_empty():
			return true
		var eb_title: String = CustomDuelOps.lang_text("دمج الأرضي: استدعاء وحش أرضي من اليد أو المقبرة", "Fusión Terrestre: invoca un monstruo Terrestre de la mano o el Cementerio", "Earthbound Fusion: Special Summon 1 Earthbound monster from your hand or GY")
		CustomDuelOps.choose_rows_then(duel, p, eb_rows, eb_title, func(eb_rl: int, eb_ri: int) -> void:
			CustomDuelOps.special_summon_from_pile(duel, p, eb_rl, eb_ri, p, true, false))
		return true
	if cid == 3993:
		# Earthbound Fusion's Fusion Summon. dest is where the MATERIALS go, not where the monster lands: the Graveyard.
		FusionExtra.resolve(duel, p, FusionExtra.pool_recipe, [CustomDuelOps.LOC_HAND], CustomDuelOps.LOC_GRAVE, _eb_fusion_dark)
		return true
	if cid == 3987:
		# Tokusano Shinkyojin. One legal set pays itself; several open the picker, because the SET is the player's
		# choice - taking the first legal combination would spend cards nobody chose.
		var ts_plans: Array = _ts_plans(duel, p)
		if ts_plans.is_empty():
			return true
		# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): one legal payment set is still a question - this used to pay it with no window.
		var ts_labels: Array = []
		var ts_tokens: Array = []
		for ts_i in ts_plans.size():
			ts_labels.append(str(ts_plans[ts_i]["label"]))
			ts_tokens.append(ts_i)
		var ts_title: String = CustomDuelOps.lang_text("توكوسانو شينكيوغين: اختر الوحوش التي مجموع مستوياتها 10", "Tokusano Shinkyojin: elige los monstruos cuyos Niveles sumen 10", "Tokusano Shinkyojin: choose the monsters whose Levels total 10")
		var ts_take := func(ts_v: int) -> void:
			if ts_v >= 0 and ts_v < ts_plans.size():
				_pay_tokusano(duel, p, ts_plans[int(ts_v)])
		if not CustomDuelOps.ask_pick(duel, p, ts_title, ts_labels, ts_tokens, ts_take):
			ts_take.call(0)
		return true
	if cid == 3995:
		# Earthbound Immortal Revival: the discard is the cost and is paid first; the two targets are picked in the
		# order the text names them, and the second window opens AFTER the first card has left the GY so its filter
		# reads the pile as it stands then (the shape 3931 Fusion Recovery uses).
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return _ebi_row_ok(d, idx), true, func(ebr_mi: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, ebr_mi)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return _field_spell_row(d, idx), true, func(ebr_fi: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, ebr_fi))), 1, false, 3995)
		return true
	if cid == 3996:
		# Dark Spirit's Mastery: discard the cost, then ONE add out of the Deck or the GY as a single list of rows -
		# the printed text names both locations in one choice, so the player sees them together.
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			var ds_rows: Array = []
			for ds_loc2 in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
				for ds_i2 in CustomDuelOps.pile_count(duel, p, ds_loc2):
					if _lvl8_fiend_row(duel, CustomDuelOps.pile_idx(duel, p, ds_loc2, ds_i2)):
						ds_rows.append([ds_loc2, ds_i2])
			if ds_rows.is_empty():
				return
			CustomDuelOps.choose_rows_then(duel, p, ds_rows, CustomDuelOps.lang_text(
				"إتقان روح الظلام: أضف وحشًا شيطانيًا من المستوى 8 من المجموعة أو المقبرة؟",
				"Maestría del Espíritu Oscuro: ¿añadir un monstruo Demonio de Nivel 8 del Deck o Cementerio?",
				"Dark Spirit's Mastery: add 1 Level 8 Fiend from your Deck or GY?"),
				func(ds_row_loc: int, ds_row_i: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, ds_row_loc, ds_row_i)), 1, false, 3996)
		return true
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	if cid == 3953 and loc == CustomDuelOps.LOC_FIELD_ST: # Mature Chronicle: the five removable-counter effects.
		# Each option is asked in order and the first Yes wins (CustomDuelOps.optional_one_of), which is the same
		# shape every other "activate 1 of these" card in this file uses. Option 5 needs "Super Polymerization"
		# (48130397), which this pool does not carry yet, so that option is simply not offered while the Deck cannot
		# produce it - the alternative is offering an effect that resolves into nothing.
		CustomDuelOps.mark_hopt(duel, p, 3953)
		# THE ZONE THE COUNTERS LIVE ON IS THE CARD'S, NOT THE RESOLVE'S `z`. Measured 2026-12-14: option 1 summoned
		# its Yubel and left the counter behind, because the activation resolved with z == -1 while the counter had
		# been placed on the card's real zone - add_counter then wrote max(0, 0 - 1) to a key nobody reads. Every
		# counter read and write below goes through _mc_zone for that reason.
		var mc_z: int = _mc_zone(duel, p, z)
		var mc_n2: int = CustomDuelOps.get_counter(duel, p, mc_z, "chronicle")
		var mc_texts: Array = []
		var mc_bodies: Array = []
		if mc_n2 >= 1:
			var mc_gy: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3230)
			if mc_gy >= 0:
				mc_texts.append(CustomDuelOps.lang_text("تاريخ النضج: استدعاء \"يوبيل\" من المقبرة؟", "Mature Chronicle: Special Summon \"Yubel\" from the GY?", "Mature Chronicle: Special Summon \"Yubel\" from the GY?"))
				mc_bodies.append(func() -> void:
					CustomDuelOps.add_counter(duel, p, mc_z, "chronicle", -1)
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, mc_gy, p, true, false))
		if mc_n2 >= 2 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH) > 0:
			mc_texts.append(CustomDuelOps.lang_text("تاريخ النضج: إضافة بطاقة مستبعدة إلى يدك؟", "Mature Chronicle: add 1 of your banished cards to your hand?", "Mature Chronicle: add 1 of your banished cards to your hand?"))
			mc_bodies.append(func() -> void:
				CustomDuelOps.add_counter(duel, p, mc_z, "chronicle", -2)
				var mc_b: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_BANISH, func(_d, idx, _s) -> bool: return idx != 0, true)
				if mc_b >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_BANISH, mc_b, p, CustomDuelOps.LOC_HAND))
		if mc_n2 >= 3 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0:
			mc_texts.append(CustomDuelOps.lang_text("تاريخ النضج: استبعاد بطاقة من مجموعتك؟", "Mature Chronicle: banish 1 card from your Deck?", "Mature Chronicle: banish 1 card from your Deck?"))
			mc_bodies.append(func() -> void:
				CustomDuelOps.add_counter(duel, p, mc_z, "chronicle", -3)
				var mc_d: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(_d, idx, _s) -> bool: return idx != 0, true)
				if mc_d >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, mc_d, p, CustomDuelOps.LOC_BANISH)
					CustomDuelOps.shuffle_deck(duel, p))
		if mc_n2 >= 4 and (CustomDuelOps.count_monsters(duel, 0, false) + CustomDuelOps.count_monsters(duel, 1, false) \
				+ CustomDuelOps.count_st(duel, 0, true) + CustomDuelOps.count_st(duel, 1, true)) > 0:
			mc_texts.append(CustomDuelOps.lang_text("تاريخ النضج: تدمير بطاقة في الملعب؟", "Mature Chronicle: destroy 1 card on the field?", "Mature Chronicle: destroy 1 card on the field?"))
			mc_bodies.append(func() -> void:
				CustomDuelOps.add_counter(duel, p, mc_z, "chronicle", -4)
				# "1 card on the field" is either side. The opponent's side is offered first and the controller's
				# only when the opponent has nothing on the field - one picker, never two windows in a row. The two
				# callbacks are built as locals because a multi-line lambda written directly as an argument to a
				# call with other arguments does not parse.
				var mc_opp_has: bool = CustomDuelOps.count_monsters(duel, 1 - p, false) + CustomDuelOps.count_st(duel, 1 - p, true) > 0
				var mc_dz_flt := func(_d, _pl, zz, idx) -> bool: return idx != 0 and zz < 11
				var mc_dz_opp := func(pick: Dictionary) -> void:
					var mc_z4: int = int(pick["z"])
					if mc_z4 >= 0:
						CustomDuelOps.destroy_zone(duel, 1 - p, mc_z4)
				var mc_dz_own := func(pick2: Dictionary) -> void:
					var mc_z5: int = int(pick2["z"])
					if mc_z5 >= 0:
						CustomDuelOps.destroy_zone(duel, p, mc_z5)
				if mc_opp_has:
					CustomDuelOps.choose_zone_then(duel, p, mc_dz_flt, true, true, mc_dz_opp,
						CustomDuelOps.lang_text("اختر بطاقة الخصم التي ستُدمَّر", "Elige la carta del rival a destruir", "Choose the opponent's card to destroy"))
				else:
					CustomDuelOps.choose_zone_then(duel, p, mc_dz_flt, true, false, mc_dz_own,
						CustomDuelOps.lang_text("اختر بطاقتك التي ستُدمَّر", "Elige tu carta a destruir", "Choose your card to destroy"))
				)
		if mc_n2 >= 5:
			var mc_sp: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 48130397)
			if mc_sp >= 0:
				mc_texts.append(CustomDuelOps.lang_text("تاريخ النضج: إضافة \"الانصهار الخارق\"؟", "Mature Chronicle: add \"Super Polymerization\"?", "Mature Chronicle: add \"Super Polymerization\"?"))
				mc_bodies.append(func() -> void:
					CustomDuelOps.add_counter(duel, p, mc_z, "chronicle", -5)
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, mc_sp)
					CustomDuelOps.shuffle_deck(duel, p))
		if not mc_texts.is_empty():
			CustomDuelOps.optional_one_of(duel, p, mc_texts, mc_bodies, 0)
		return true
	if cid == 3952: # One for One: the cost is one monster from the hand, then a Level 1 monster from the hand or the
		# Deck. The cost is paid first and the summon filter is built afterwards, so the card that paid cannot be
		# the card that arrives - it is already in the GY by the time the second pick is taken.
		# THE COST IS THE ACTING PLAYER'S CHOICE (2026-12-20, pilot site): with several monsters in hand the score
		# took the highest-ATK one and he was never asked. choose_pile_then asks when a human is owed the question
		# (human_owed resolves the seat at runtime) and falls back to the SAME scored index for the AI seat, so the
		# opponent's play is unchanged. The rest of the card moved into the callback because it needs the choice.
		var ofo_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ofo_flt, true, func(ofo_pick: int) -> void:
			if ofo_pick < 0:
				return
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, ofo_pick, p, CustomDuelOps.LOC_GRAVE)
			var ofo_lv1 := func(d, idx, _s) -> bool:
				return idx != 0 and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) == 1
			var ofo_hi: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ofo_lv1, true)
			if ofo_hi >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, ofo_hi, p, true, false)
				return
			var ofo_di: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, ofo_lv1, true)
			if ofo_di >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, ofo_di, p, true, false)
				CustomDuelOps.shuffle_deck(duel, p))
		return true
	if cid == 4018: # Joker's Straight
		# The order is the printed one: discard the cost, Special Summon Queen's Knight (3947) from the Deck, add
		# King's Knight (3949) or Jack's Knight (3948), then open the extra Normal Summon. The cost is the acting
		# player's choice (choose_pile_then asks a human and falls back to the scored pick for an AI seat, the same
		# shape 3952 uses), and it excludes THIS card: the copy being activated is not a card to pay with.
		# ONE NAMED GAP left on this arm: (b) the GY End Phase clause ("target 1 LIGHT Warrior monster in your GY;
		# shuffle it into the Deck, and if you do, add this card to your hand") is not written.
		# (a) WAS A GAP AND IS NOW WRITTEN: "you cannot Special Summon monsters from the Extra Deck for the rest of
		# this turn, except LIGHT Warrior monsters" is CustomDuelOps.extra_deck_lock_refuses, asked by
		# fusion_target_refused at both places the fusion routes decide (the port's offer loop and _k_fusion_setup,
		# and the custom primitive's target list and fuse()). NOT ss_lock_refuses: that gate is every summon route,
		# and this text names the Extra Deck only, so a kind there would have blocked a summon from the hand or Deck
		# too. The two flags below are what the gate reads.
		# A copied Joker's Straight (Joker's Wild 4014) spends the TRAP's once-per-turn, not this card's.
		if not bool(CustomDuelOps.pflags(duel, p).get("jw_copy_no_opt", false)):
			CustomDuelOps.mark_hopt(duel, p, 4018)
		CustomDuelOps.set_pflag_net(duel, p, "ed_lock_until_turn", CustomDuelOps.turn_number(duel))
		CustomDuelOps.set_pflag_net(duel, p, "ed_lock_kind", "light_warrior")
		var js_flt := func(d, idx, _s) -> bool: return idx != 0 and CustomDuelOps.raw_id(d, idx) != 4018
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, js_flt, true, func(js_pick: int) -> void:
			if js_pick < 0:
				return
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, js_pick, p, CustomDuelOps.LOC_GRAVE)
			var js_q: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3947)
			if js_q >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, js_q, p, true, false)
				CustomDuelOps.shuffle_deck(duel, p)
			var js_knight := func(d, idx, _s) -> bool:
				var k: int = CustomDuelOps.raw_id(d, idx)
				return k == 3948 or k == 3949
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, js_knight, true) < 0:
				CustomDuelOps.grant_normal_summon(duel, p, 1)
				return
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, js_knight, true, func(js_slot: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, js_slot)
				CustomDuelOps.grant_normal_summon(duel, p, 1)))
		return true
	if cid == 4013: # Face Card Fusion
		# One activation per turn, then the shared fusion primitive: materials from the hand or the face-up field,
		# plus ONE Deck material while a knight is controlled. The primitive records the Fusion Summon, so the
		# summoned monster's own on-Fusion-Summon clause fires.
		# A copied Face Card Fusion (Joker's Wild 4014) spends the TRAP's once-per-turn, not this card's.
		if not bool(CustomDuelOps.pflags(duel, p).get("jw_copy_no_opt", false)):
			CustomDuelOps.mark_opd(duel, p, 4013)
		FusionExtra.resolve(duel, p, FusionExtra.pool_recipe, [CustomDuelOps.LOC_HAND], CustomDuelOps.LOC_GRAVE,
				_fcf_target, Callable(), _fcf_deck_slots(duel, p))
		return true
	if cid == 4011: # Super Polymerization
		var sp_slot: int = _poly_discard_slot(duel, p)
		if sp_slot < 0:
			return true
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, sp_slot, p, CustomDuelOps.LOC_GRAVE)
		FusionExtra.resolve(duel, p, FusionExtra.pool_recipe, [], CustomDuelOps.LOC_GRAVE, Callable(), Callable(), 0, true)
		return true
	if cid == 4015: # Forbidden Droplet
		# The player sends cards one at a time from the hand and may stop at any point; the number actually sent
		# is the number of the opponent's Effect Monsters the effect may halve and negate, capped by what the
		# opponent has face up. Each sent card is moved first, so the pick list shrinks as the cost is paid.
		CustomDuelOps.mark_opd(duel, p, 4015)
		# THE ACTIVATING CARD'S OWN POSITION, so the cost list excludes it and nothing else (2026-12-28).
		_fd_send_step(duel, p, 0, z if loc != CustomDuelOps.LOC_HAND else -1,
				z if loc == CustomDuelOps.LOC_HAND else -1)
		return true
	if cid == 3943: # Berserker Soul: the cost and the loop, in the official script's order (ProjectIgnis
		# c15381252.lua). The COST is the entire hand except this card; when it was activated from the hand one copy
		# may still be in the hand here, so a single 3943 slot is skipped. Which copy is skipped cannot change the
		# board - every copy of the card is the same card - so the skip is not a rules decision.
		CustomDuelOps.mark_hopt(duel, p, 3943)
		var bs_skip: int = -1
		if loc == CustomDuelOps.LOC_HAND:
			for bs_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
				if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, bs_i)) == 3943:
					bs_skip = bs_i
					break
		for bs_j in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) - 1, -1, -1):
			if bs_j == bs_skip:
				continue
			CustomDuelOps.discard_hand_slot(duel, p, bs_j, 1)
		# count=8: excavate the top card, monster -> GY and 500 damage and one fewer iteration, non-monster -> stop
		# and it STAYS ON TOP because it was never moved. The loop also ends when the Deck runs out or the
		# opponent's LP reaches 0.
		var bs_n: int = 0
		while bs_n < 8:
			if CustomDuelOps.get_lp(duel, opp) <= 0:
				break
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) <= 0:
				break
			var bs_top: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, 0)
			if bs_top == 0 or not CustomDuelOps.is_monster(duel, bs_top):
				break
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, 0, p, CustomDuelOps.LOC_GRAVE)
			CustomDuelOps.damage(duel, opp, 500, false)
			bs_n += 1
		return true
	if cid == 3937: # Nightmare Pain (Continuous Spell), clause 1: "During your Main Phase: You can destroy 1 DARK
		# monster in your hand or face-up field, and if you do, add 1 'Yubel', or 1 card that mentions it, from your
		# Deck to your hand, except 'Nightmare Pain'. You can only use this effect once per turn." This handler takes
		# the DARK monster from the FACE-UP FIELD first and from the hand second, and searches the Yubel cards the tree
		# carries (3230-3234). The "card that mentions Yubel" half is a NAMED GAP, and so are the two continuous
		# sentences (opponent must attack Yubel; you take no battle damage from Yubel battles).
		CustomDuelOps.mark_hopt(duel, p, 3937)
		var np_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and ((CustomDuelOps.prop_of(d, idx) >> 29) & 7) == 2
		var np_z: int = -1
		for zz in 5:
			var zi: int = CustomDuelOps.zone_idx(duel, p, zz)
			if zi != 0 and CustomDuelOps.is_face_up(duel, p, zz) and np_flt.call(duel, zi, 0):
				np_z = zz
				break
		if np_z >= 0:
			CustomDuelOps.destroy_zone(duel, p, np_z)
		else:
			var np_h: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, np_flt, true)
			if np_h < 0:
				return true
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, np_h, p, CustomDuelOps.LOC_GRAVE)
		for np_y in YUBEL_MENTION_IDS:
			var np_di: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, int(np_y))
			if np_di >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, np_di)
				CustomDuelOps.shuffle_deck(duel, p)
				break
		return true
	if cid == 3938 and loc == CustomDuelOps.LOC_FIELD_ST: # clauses 2 and 3, the two face-up ignitions
		# Each clause prints its own "Once per turn", so both are offered while both are legal and the first Yes wins
		# (optional_one_of), the same shape every other two-effect card in this file uses. The bodies are built as
		# locals first: a multi-line lambda written directly in an argument list does not parse.
		var osg2 := func() -> void:
			CustomDuelOps.mark_hopt(duel, p, 3938, 1)
			var sg_di: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND,
					func(_d, idx, _i): return idx != 0, true)
			if sg_di < 0:
				return
			CustomDuelOps.discard_hand_slot(duel, p, sg_di, 1)
			var sg_pred := func(_d, idx, _i) -> bool:
				return idx != 0 and CustomDuelOps.is_monster(_d, idx) and CustomDuelOps.monster_race(_d, idx) == 3 \
						and CustomDuelOps.base_atk(_d, idx) == 0 and CustomDuelOps.base_def(_d, idx) == 0
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, sg_pred, true, func(sg_i: int) -> void:
				if sg_i >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, sg_i, p, true, false))
		var osg3 := func() -> void:
			CustomDuelOps.mark_hopt(duel, p, 3938, 2)
			var c3_i: int = _osg_gy_continuous_spell(duel, p)
			if c3_i < 0:
				return
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, c3_i)
		var osg_texts: Array = []
		var osg_bodies: Array = []
		if _osg_clause2_ok(duel, p):
			osg_texts.append(CustomDuelOps.lang_text(
				"فتح البوابات الروحية: تخلَّص من بطاقة لاستدعاء وحش شيطاني هجومه ودفاعه 0 من المقبرة؟",
				"Apertura de las Puertas del Espiritu: descartar 1 carta para Invocar un Demonio 0/0 del Cementerio?",
				"Opening of the Spirit Gates: discard 1 card to Special Summon a 0 ATK/DEF Fiend from your GY?"))
			osg_bodies.append(osg2)
		if _osg_clause3_ok(duel, p):
			osg_texts.append(CustomDuelOps.lang_text(
				"فتح البوابات الروحية: أضف بطاقة سحر مستمر من المقبرة إلى يدك؟",
				"Apertura de las Puertas del Espiritu: anadir 1 Magia Continua del Cementerio a tu mano?",
				"Opening of the Spirit Gates: add 1 Continuous Spell from your GY to your hand?"))
			osg_bodies.append(osg3)
		if osg_texts.is_empty():
			return true
		CustomDuelOps.optional_one_of(duel, p, osg_texts, osg_bodies, 0)
		return true
	if cid == 3938: # Opening of the Spirit Gates (Continuous Spell): "When this card is activated: Add 1 'Uria,
		# Lord of Searing Flames', 'Hamon, Lord of Striking Thunder', or 'Raviel, Lord of Phantasms', OR 1 monster that
		# specifically lists any of those cards in its text, from your Deck to your hand." This handler covers the
		# three NAMED cards (2677, 2589, 2624); the "monster that lists them" half is a NAMED GAP, because a text search
		# over the whole pool is a different reader and guessing which rows count would be inventing the clause.
		# Clause 2 (discard to revive a 0/0 Fiend) is the LOC_FIELD_ST branch above, and clause 3 (control a Level 10
		# to recover a Continuous Spell) is the second option of that same branch. This line said both were
		# unimplemented while clause 2 was already written - stale, corrected here.
		CustomDuelOps.mark_hopt(duel, p, 3938)
		# THE SEARCH IS THE WHOLE CLAUSE, both halves: the three cards by name, OR a monster whose TEXT names one of
		# them. The second half is CardDB.lists_a_sacred_beast, the printed-name test, not the archetype phrase - a
		# card that says "a Sacred Beast" names nothing and is not a legal pick. The player chooses among the legal
		# candidates (a picker, not a first match): the printed text says "Add 1 ... from your Deck", and a Deck with
		# two legal targets is a decision the player makes, not one this function makes for them.
		var sg_pred := func(d, idx, _s) -> bool:
			if idx == 0:
				return false
			var sg_rid: int = CustomDuelOps.raw_id(d, idx)
			if sg_rid == 2677 or sg_rid == 2589 or sg_rid == 2624:
				return true
			# "OR 1 MONSTER that specifically lists any of those cards": the text half is monsters only. Six custom
			# rows name a Sacred Beast in their text and three of them are Spells (2548, 2576 and 3938 itself), so a
			# text test without the monster check would offer cards the printed clause does not.
			return CustomDuelOps.is_monster(d, idx) and _osg_lists_sacred_beast(d, idx)
		var sg_take := func(sg_i: int) -> void:
			if sg_i >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, sg_i)
				CustomDuelOps.shuffle_deck(duel, p)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, sg_pred, true, sg_take)
		return true
	if cid == 3941: # Nightmare Throne (Field Spell): "When this card is activated: You can take 1 Fiend monster
		# with 0 ATK/DEF from your Deck, and either add it to your hand or destroy it."
		# THE TWO DESTINATIONS ARE A CHOICE, so both are offered and the player's answer decides. Declining both leaves
		# the card in the Deck: the printed text is "you can take ... and either add it to your hand or destroy it", and
		# a card nobody chose to take is not taken. The filter reads the PRINTED 0/0 (base_atk/base_def) and not the
		# board values, because the card it is looking at is still in the Deck.
		# NAMED GAP: "destroy it" sends a card that is still in the Deck to the Graveyard through move_pile_card, so no
		# destroyed-in-the-Deck trigger fires. The destination is the printed one; the trigger is missing. The corpus has
		# no such trigger today, and the cell for this branch asserts the destination only.
		CustomDuelOps.mark_hopt(duel, p, 3941)
		CustomDuelOps.mark_hopt(duel, p, 3941, 2) # clause 3: this turn's activation of the name is spent by resolving
		var nt_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 3 \
				and CustomDuelOps.base_atk(d, idx) == 0 and CustomDuelOps.base_def(d, idx) == 0
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, nt_flt, true, func(nt_i: int) -> void:
			if nt_i < 0:
				return
			var nt_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, nt_i)
			if nt_idx == 0:
				return
			# Re-found by id inside each branch: a prompt sits between the pick and the destination, and a pile index
			# taken before a question is a stale index after it.
			var nt_id: int = CustomDuelOps.raw_id(duel, nt_idx)
			var nt_add := func() -> void:
				var ai: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, nt_id)
				if ai >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ai)
					CustomDuelOps.shuffle_deck(duel, p)
			var nt_destroy := func() -> void:
				var di: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, nt_id)
				if di >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, di, p, CustomDuelOps.LOC_GRAVE)
			CustomDuelOps.optional_one_of(duel, p,
				[CustomDuelOps.lang_text("عرش الكابوس: أضف البطاقة إلى يدك؟", "Trono de Pesadilla: ¿añadir la carta a tu mano?", "Nightmare Throne: add the card to your hand?"),
				CustomDuelOps.lang_text("عرش الكابوس: دمِّر البطاقة بدلا من ذلك؟", "Trono de Pesadilla: ¿destruir la carta en su lugar?", "Nightmare Throne: destroy the card instead?")],
				[nt_add, nt_destroy], 0))
		return true
	if cid == 3909: # Valkyrie's Embrace: change 1 Attack Position "Valkyrie" you control to Defense Position, then banish 1 face-up monster the opponent controls
		CustomDuelOps.mark_hopt(duel, p, 3909)
		_valkyrie_embrace_resolve(duel, p)
		return true
	if cid == 3911: # Final Light: pay 1000 per differently-named "Valkyrie" in the GY and Special Summon them
		CustomDuelOps.mark_hopt(duel, p, 3911)
		_final_light_resolve(duel, p)
		return true
	if cid == 3901:
		if loc == CustomDuelOps.LOC_GRAVE:
			# GY effect: banish this card, then add 1 "Mischief of the Time Goddess" (3910) from the Deck to the hand.
			CustomDuelOps.mark_hopt(duel, p, 3901, 1)
			var rv_gi: int = int(ctx.get("pile_i", -1))
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, rv_gi)
			var mt_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3910)
			if mt_i >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, mt_i)
				CustomDuelOps.shuffle_deck(duel, p)
			return true
		# Hand activation: Special Summon the differently-named "Valkyrie" monsters in the hand. The printed clause also
		# says "During the End Phase of the turn you activated this card, shuffle all monsters you control into the Deck",
		# so the turn is recorded here and the shuffle happens in on_end_phase below.
		CustomDuelOps.set_pflag_net(duel, p, "ride_ep_turn", CustomDuelOps.turn_number(duel))
		_ride_valkyries_resolve(duel, p)
		return true
	if cid == 3912: # Nibelung's Treasure: equip Nibelung's Ring from the Deck to an opponent's monster, then draw to 3
		CustomDuelOps.mark_hopt(duel, p, 3912)
		_nibelung_treasure_resolve(duel, p)
		return true
	if cid == 3902: # Rainbow Bridge Bifrost: target 1 face-up "Valkyrie" you control; it gains 500 ATK per banished monster until the End Phase
		_bifrost_resolve(duel, p)
		return true
	if cid == 3910: # Mischief of the Time Goddess: the activation itself does nothing. The card stays on the field and
		# its own end-of-Battle-Phase trigger (on_battle_phase_end below) is the half that acts, which is what the printed
		# "Send this card to the GY" implies - a card that had already left the field could not send itself anywhere.
		return true
	if cid == CustomDuelOps.ORICHALCOS_ID: # The Seal of Orichalcos
		CustomDuelOps.mark_opd(duel, p, CustomDuelOps.ORICHALCOS_ID)
		var seal_zones: Array = []
		for seal_z in 5:
			var seal_idx: int = CustomDuelOps.zone_idx(duel, p, seal_z)
			if seal_idx == 0:
				continue
			if int(CustomDuelOps.zflags(duel, p, seal_z).get("ss_idx", -1)) == seal_idx:
				seal_zones.append(seal_z)
		for seal_dz in seal_zones:
			CustomDuelOps.destroy_zone(duel, p, int(seal_dz))
		CustomDuelOps.refresh_field_terrain(duel)
		return true
	if cid == 3274: # Rose Bud: Tribute 1 Elemental HERO Knospe; Special Summon 1 Elemental HERO Poison Rose from the hand or Deck
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.zone_id(d, pl, zz) == 3157, true, false, func(rb_pick) -> void:
			CustomDuelOps.tribute_zone(duel, p, int(rb_pick["z"]))
			CustomDuelOps.after_queue(duel, func() -> void:
				var rb_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3272)
				if rb_hi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, rb_hi, p)
				else:
					var rb_di: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3272)
					if rb_di >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, rb_di, p)
						CustomDuelOps.shuffle_deck(duel, p)))
		return true
	if cid == 3659: # Heroic Chance: double the target's ATK this turn; it cannot attack directly this turn
		CustomDuelOps.mark_hopt(duel, p, 3659, 1)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.name_matches(d, idx, "heroic"), true, false, func(pick: Dictionary) -> void:
			var hc_z: int = int(pick["z"])
			if CustomDuelOps.zone_idx(duel, p, hc_z) == 0:
				return
			CustomDuelOps.add_stat_mod(duel, p, hc_z, CustomDuelOps.eff_atk(duel, p, hc_z), 0, true)
			CustomDuelOps.set_zflag_net(duel, p, hc_z, "cannot_direct_turn", CustomDuelOps.turn_number(duel)))
		return true
	if cid == 3691: # Legacy of a HERO
		var lh_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_extra_deck_monster(d, idx)
		_pick_n_piles(duel, p, CustomDuelOps.LOC_GRAVE, lh_pred, 2, func(picked: Array) -> void:
			# _pick_n_piles hands back [slot, pile_idx] pairs; move highest slot first so slots do not shift.
			var lh_slots: Array = []
			for pk in picked:
				lh_slots.append(int(pk[0]))
			lh_slots.sort()
			lh_slots.reverse()
			for si in lh_slots:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, int(si), p, CustomDuelOps.LOC_FUSION)
			CustomDuelOps.draw(duel, p, 3))
		return true
	if cid == 3170: # Fifth Hope: shuffle 5 Elemental HEROs from the GY into the Deck, draw 2 (3 if nothing else on field/hand)
		if _fh_gy_count(duel, p) >= 5:
			var fh_others: int = CustomDuelOps.count_monsters(duel, p, false) + CustomDuelOps.count_st(duel, p, true) + CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
			for fh_z in range(5, 11):
				if CustomDuelOps.zone_idx(duel, p, fh_z) != 0 and CustomDuelOps.zone_id(duel, p, fh_z) == 3170:
					fh_others -= 1
			if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3170) >= 0:
				fh_others -= 1
			_pick_n_piles(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, 5, func(picked: Array) -> void:
				var fh_sl: Array = []
				for fh_pk in picked:
					fh_sl.append(int(fh_pk[0]))
				fh_sl.sort()
				fh_sl.reverse()
				for fh_i in fh_sl:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, int(fh_i), p, CustomDuelOps.LOC_DECK)
				CustomDuelOps.shuffle_deck(duel, p)
				CustomDuelOps.draw_replicated(duel, p, 3 if fh_others <= 0 else 2))
		return true
	if cid == 3171: # HERO's Bond: Special Summon 2 Level 4 or lower Elemental HEROs from the hand
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, _bond_pred(), true, func(hb_a: int) -> void:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hb_a, p)
			CustomDuelOps.after_queue(duel, func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, _bond_pred(), true, func(hb_b: int) -> void:
					if CustomDuelOps.free_monster_zone(duel, p) >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hb_b, p))))
		return true
	if cid == 3160: # Hero Heart: halve ATK until the end of the turn, can attack twice
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, false, func(pick) -> void:
			var hz: int = int(pick["z"])
			CustomDuelOps.add_stat_mod(duel, p, hz, -int(CustomDuelOps.eff_atk(duel, p, hz) / 2), 0)
			CustomDuelOps.set_zflag_net(duel, p, hz, "multi_atk_2", t))
		return true
	if cid == 3615: # H - Heated Heart: +500 ATK until the end of the turn, and piercing battle damage this turn
		var hh_t: int = CustomDuelOps.turn_number(duel)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false, func(pick) -> void:
			var hz: int = int(pick["z"])
			CustomDuelOps.add_stat_mod(duel, p, hz, 500, 0)
			# pierce is read by CustomEffectsMonsters1.has_pierce; the stamp is what makes it expire with the ATK.
			CustomDuelOps.set_zflag_net(duel, p, hz, "pierce", true)
			CustomDuelOps.set_zflag_net(duel, p, hz, "pierce_turn", hh_t))
		return true
	if cid == 3161: # Burst Return: return every other face-up Elemental HERO on the field to the hand
		for br_p in 2:
			for br_z in 5:
				var br_idx: int = CustomDuelOps.zone_idx(duel, br_p, br_z)
				if br_idx != 0 and CustomDuelOps.is_face_up(duel, br_p, br_z) and CustomDuelOps.zone_id(duel, br_p, br_z) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.zone_id(duel, br_p, br_z) != 2557:
					CustomDuelOps.bounce_zone(duel, br_p, br_z)
		return true
	if cid == 3162: # Fake Hero: Special Summon an Elemental HERO from the hand; it cannot attack and returns in the End Phase
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and not CustomDuelOps.is_extra_deck_monster(d, idx), true, func(fh_i: int) -> void:
			var fh_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, fh_i)
			var fh_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, fh_i, p)
			if fh_z >= 0:
				CustomDuelOps.after_queue(duel, func() -> void:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, p, zz) == fh_idx:
							CustomDuelOps.set_zflag_net(duel, p, zz, "cannot_atk_turn", t)
							CustomDuelOps.set_zflag_net(duel, p, zz, "fake_hero_turn", t)))
		return true
	if cid == 3155: # E - Emergency Call: add 1 Elemental HERO from the Deck
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and not CustomDuelOps.is_extra_deck_monster(d, idx), true, func(ec_i: int) -> void:
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ec_i)
			CustomDuelOps.shuffle_deck(duel, p))
		return true
	if cid == 3156: # A Hero Lives: pay half LP, Special Summon a Level 4 or lower Elemental HERO from the Deck
		if CustomDuelOps.count_monsters(duel, p, true) == 0:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4, true, func(hl_i: int) -> void:
				CustomDuelOps.pay_half_lp(duel, p)
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, hl_i, p)
				CustomDuelOps.shuffle_deck(duel, p))
		return true
	if cid == 3276: # Bubble Illusion: this turn you can activate 1 Trap Card from your hand (custom Traps only; native Traps are NOT covered)
		CustomDuelOps.set_pflag_net(duel, p, "trap_hand_turn", t)
		return true
	if cid == 3237: # Hero Mask: target 1 face-up monster you control; send 1 "Elemental HERO" from the Deck to the GY; the target's name becomes the sent monster's until the End Phase
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false, func(hm_pick) -> void:
			var hm_z: int = int(hm_pick["z"])
			var hm_tidx: int = int(hm_pick["idx"])
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, func(hm_i: int) -> void:
				var hm_sent_cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, hm_i))
				var hm_sent: int = CustomDuelOps.send_from_deck_to_gy(duel, p, hm_i)
				if hm_sent > 0 and CustomDuelOps.zone_idx(duel, p, hm_z) == hm_tidx:
					# Name change: recorded as a zone flag (name_as / name_as_turn). NOTE: no other card reads it yet.
					CustomDuelOps.set_zflag_net(duel, p, hm_z, "name_as", hm_sent_cid)
					CustomDuelOps.set_zflag_net(duel, p, hm_z, "name_as_turn", t)))
		return true
	if cid == 3277: # Bubble Shuffle
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and [pl, zz] in _bs_zones(duel, p, true), true, false, func(bs_a) -> void:
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == opp and [pl, zz] in _bs_zones(duel, opp, false), true, true, func(bs_b) -> void:
				CustomDuelOps.change_position(duel, p, int(bs_a["z"]), 1)
				CustomDuelOps.change_position(duel, opp, int(bs_b["z"]), 1)
				CustomDuelOps.after_queue(duel, func() -> void:
					if CustomDuelOps.zone_idx(duel, p, int(bs_a["z"])) == int(bs_a["idx"]):
						CustomDuelOps.tribute_zone(duel, p, int(bs_a["z"]))
					CustomDuelOps.after_queue(duel, func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and not CustomDuelOps.is_extra_deck_monster(d, idx), true, func(bs_i: int) -> void:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, bs_i, p))))))
		return true
	if cid == 3186: # Double Hero Attack
		CustomDuelOps.mark_hopt(duel, p, 3186)
		var dha_list: Array = _dha_gy_targets(duel, p)
		# Printed text: "Special Summon 1 HERO Fusion Monster from your GY, ignoring its Summoning conditions."
		# ignore_conditions=true (9th arg) is required: the Core guard in CustomDuelOps.special_summon_from_pile
		# refuses a bit-14 "Must be Fusion Summoned" entry such as 2559 Flame Wingman, and the card's own text
		# overrides it. (Named, not pinned to a line: the line this used to cite had moved on bec28405.)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return idx in dha_list, true, func(dha_i: int) -> void:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, dha_i, p, true, false, -1, true))
		return true
	if cid == 3298: # O - Oversoul
		var os_list: Array = _hero_gy_normals(duel, p)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return idx in os_list, true, func(os_i: int) -> void:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, os_i, p))
		return true
	if cid == 3698: # Mask Change II: discard 1 card, send the target to the GY, then the higher-Level Masked HERO
		var mc2_list: Array = _mc2_targets(duel, p)
		CustomDuelOps.mark_opt(duel, p, 3698)
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz in mc2_list, true, false, func(mc2_pick) -> void:
				var mc2_z: int = int(mc2_pick["z"])
				var mc2_idx: int = CustomDuelOps.zone_idx(duel, p, mc2_z)
				var mc2_attr: int = CustomDuelOps.monster_attr(duel, mc2_idx)
				var mc2_lvl: int = CustomDuelOps.monster_level(duel, mc2_idx)
				CustomDuelOps.send_zone_to_gy(duel, p, mc2_z)
				CustomDuelOps.after_queue(duel, func() -> void:
					var mc2_i: int = _mc2_fusion_index(duel, p, mc2_attr, mc2_lvl)
					if mc2_i >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, mc2_i, p, true, false, -1, true))))
		return true
	if cid == 3697: # Mask Change: send the target to the GY, then Special Summon the Masked HERO of that Attribute
		var mc_list: Array = _mc_targets(duel, p)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz in mc_list, true, false, func(mc_pick) -> void:
			var mc_z: int = int(mc_pick["z"])
			var mc_attr: int = CustomDuelOps.monster_attr(duel, CustomDuelOps.zone_idx(duel, p, mc_z))
			CustomDuelOps.send_zone_to_gy(duel, p, mc_z)
			CustomDuelOps.after_queue(duel, func() -> void:
				var mc_i: int = _mc_fusion_index(duel, p, mc_attr)
				if mc_i >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, mc_i, p, true, false, -1, true)))
		return true
	if cid == 3309: # R - Righteous Justice: N = number of "Elemental HERO" cards you control; you choose the Spell/Trap cards
		var rj_n: int = _rj_count(duel, p)
		CustomDuelOps.pick_zones_then(duel, p, func(d, pl, zz, idx): return [pl, zz] in _rj_zone_list(duel, p, z), rj_n, true, func(rj_picks: Array) -> void:
			for rj_pk in rj_picks:
				CustomDuelOps.destroy_zone(duel, int(rj_pk[0]), int(rj_pk[1])), "")
		return true
	if cid == 3314: # Wrath of Neos: "Select" = non-targeting. Return the chosen Neos to the Deck, then destroy all cards on the field.
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.zone_id(d, pl, zz) == 2561, true, false, func(wn_pick) -> void:
			CustomDuelOps.spin_zone(duel, p, int(wn_pick["z"]))
			CustomDuelOps.after_queue(duel, func() -> void:
				for wn_p in 2:
					for wn_z in 11:
						if wn_p == p and wn_z == z and z >= 5:
							continue
						if CustomDuelOps.zone_idx(duel, wn_p, wn_z) != 0:
							CustomDuelOps.destroy_zone(duel, wn_p, wn_z)))
		return true
	if cid == 1023: # Tribute to the Doomed: discard 1 card (the player picks which), then target 1 monster on the
		# field and destroy it. COST FIRST, TARGET INSIDE ITS CALLBACK: the discard is a cost, not an effect, so a
		# card that cannot pay never reaches the destroy, and it is paid before the target is chosen. exclude_cid
		# 1023 keeps the spell from paying its own cost, since it is still in the hand when the window opens. The
		# target window is the shared both-sides zone pick, monsters only: choose_zone_then with target_opp true
		# scans the opponent's side first and then its own, so 'on the field' means both sides.
		# NAMED, NOT CLAIMED: with exactly ONE legal monster the zone pick takes it without asking (choose_zone_then
		# asks only from two candidates up), the same single-candidate silence as the discard cost. ask_single is
		# already a parameter on that path, so that rule belongs to the layer patch and not to this card.
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx) -> bool: return zz < 5, true, true, func(td_pick: Dictionary) -> void:
				var td_p: int = int(td_pick.get("p", -1))
				var td_z: int = int(td_pick.get("z", -1))
				if td_p >= 0 and td_z >= 0:
					CustomDuelOps.destroy_zone(duel, td_p, td_z)), 1, false, 1023)
		return true
	if cid == 3900: # Monster Reincarnation: discard 1 card (the player picks which), then add 1 monster from the GY (the player picks which)
		# exclude_cid 3900: the spell itself is still in the hand when this cost is paid, and a card cannot pay its own
		# discard cost (D. D. Designator ruling, quoted in CustomDuelOps.discard_cost). Without it the window offered the
		# spell as row 0 and the automatic pick took it, so the other card in hand was never the one paid.
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true, func(mr_i: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, mr_i)), 1, false, 3900)
		return true
	if cid == 3931: # Fusion Recovery: "Target 1 'Polymerization' in your GY, and 1 monster in your GY that was used as
		# material for a Fusion Summon; add them to your hand." Two player picks, in the order the text names them. The
		# second window opens AFTER the first card has left the GY, so its filter reads the pile as it stands then.
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in POLY_IDS, true, func(fr_pi: int) -> void:
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, fr_pi)
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, i): return _fr_is_used_material(d, p, i), true, func(fr_mi: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, fr_mi)))
		return true
	if cid == 3932: # Future Fusion Nova: Fusion Summon 1 LIGHT Machine Fusion Monster using materials from the DECK.
		# The summon is the shared FusionExtra primitive, which writes the fusion record and holds mf_keep, so this is
		# a real Fusion Summon and the summoned card's own on-Fusion-Summon clause fires. Deck is the only pile source.
		# MEASURED CLAUSE: the summon and the attack restriction below. TWO NAMED GAPS on this card: (1) "for the rest
		# of this turn ... you cannot Special Summon, except Machine monsters" has no primitive in this tree - there is
		# no "cannot Special Summon except <race>" flag, and inventing one here would be a gate nothing reads; (2) the
		# linked pair "When this card leaves the field, destroy that monster. When that monster is destroyed, destroy
		# this card" is not implemented, because a Continuous Spell holding a link to a monster zone has no store in
		# this tree either. Neither half is claimed as working.
		CustomDuelOps.mark_opd(duel, p, 3932)
		FusionExtra.resolve(duel, p, FusionExtra.pool_recipe, [CustomDuelOps.LOC_DECK], CustomDuelOps.LOC_GRAVE, _ffn_target, func(ffn_z: int) -> void:
			if ffn_z < 0:
				return
			# "you cannot declare attacks, except with the Summoned monster": only_attacker_zone_turn is the flag the
			# tree already reads for that clause (custom_card_effects.gd:1643), and it carries the turn number, so it
			# expires by itself.
			CustomDuelOps.set_pflag_net(duel, p, "only_attacker_zone_turn", [CustomDuelOps.turn_number(duel), ffn_z]))
		return true
	if cid == 3290: # Miracle Contact: shuffle the materials from hand, field or GY into the Deck, then Special Summon
		CustomDuelOps.mark_hopt(duel, p, 3290, 1)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _i): return _mcontact_targets(d, p).has(CustomDuelOps.raw_id(d, idx)), true, func(fi: int) -> void:
			_mcontact_fuse(duel, p, fi))
		return true
	if cid == 3299: # Parallel World Fusion: Fusion Summon by shuffling the banished materials into the Deck
		CustomDuelOps.mark_hopt(duel, p, 3299, 1)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _i): return _pw_targets(d, p).has(CustomDuelOps.raw_id(d, idx)), true, func(fi: int) -> void:
			_pw_fuse(duel, p, fi))
		return true
	if cid == 3236: # Skydive Scorcher: the opponent's monsters with ATK above my Fusion's, then burn for their ATK
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_extra_deck_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, false, func(pick) -> void:
			_sky_scorch(duel, p, int(pick["z"])))
		return true
	if cid == 3284: # Generation Next: add to hand or Special Summon 1 monster that fits the LP difference
		CustomDuelOps.mark_hopt(duel, p, 3284, 1)
		_gn_resolve(duel, p)
		return true
	if cid == 3285: # Hero Flash!!: banish the four, Special Summon a Normal Elemental HERO, then direct attacks
		_hf_resolve(duel, p)
		return true
	if cid == 3282: # Feather Shot: the target's attack count, and every other monster of mine locked out of attacking
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) == 2555, true, false, func(pick) -> void:
			_fs_grant(duel, p, int(pick["z"])))
		return true
	if cid == 3700: # Dark Fusion: the materials go from the hand or the field to the GY, then a real Fusion Summon
		# The four steps are the shared primitive now (custom_fusion_extra.gd). What stays here is what is THIS
		# card: its recipe table (the 3653/3666 rows live beside it, not in EXTRA_FUSION_RECIPES), its "Fiend"
		# target rule, and its own rider after the summon lands.
		FusionExtra.resolve(duel, p, _df_recipe, [CustomDuelOps.LOC_HAND], CustomDuelOps.LOC_GRAVE,
			func(d, fidx, _fid) -> bool: return CustomDuelOps.monster_race(d, fidx) == 3,
			func(df_z: int) -> void:
				if df_z >= 0:
					CustomDuelOps.set_zflag_net(duel, p, df_z, "untargetable_until_turn", CustomDuelOps.turn_number(duel)))
		return true
	if cid == 3699: # Dark Calling: banish the materials from the hand and/or the GY, then Fusion Summon with "Dark Fusion"
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _i): return _dc_sources(d, p, CustomDuelOps.raw_id(d, idx)).size() == 2, true, func(fi: int) -> void:
			_dc_fuse(duel, p, fi))
		return true
	if cid == 3185: # Heroic Envoy: the Deck search. The GY clause has no hook: named gap, see the helper's comment.
		CustomDuelOps.mark_hopt(duel, p, 3185, 1)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "heroic"), true, func(hi: int) -> void:
			if hi >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, hi)
				CustomDuelOps.shuffle_deck(duel, p))
		return true
	if cid == 3295: # Neos Fusion: send the two materials from hand, Deck or field to the GY, then Special Summon it
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _i): return _nf_sources(d, p, CustomDuelOps.raw_id(d, idx)).size() == 2, true, func(fi: int) -> void:
			_nf_fuse(duel, p, fi))
		return true
	if cid == 3798: # Dark City at Midnight
		# Clause 3 arrives here from on_field_spell_destroyed, which is the one dispatcher every Field Spell destruction
		# reaches. The card is already in the GY at this point (loc = LOC_GRAVE, z = -1), which is what the print's
		# "If this card is destroyed" means and why the clause is not offered from the activation branch below.
		if loc == CustomDuelOps.LOC_GRAVE and bool(ctx.get("sent_to_gy_destroyed", false)):
			_dc_destroyed_clause3(duel, p)
			return true
		# Clause 2's condition is "if this card was activated this turn", and THIS is where that record is written.
		# The card's own activation reaches resolve with loc = LOC_HAND: duel_port_f.gd builds cloc from the chain
		# entry's zone (11 -> LOC_HAND) and passes z = -1. The activation of a SET Field Spell reaches it with the card
		# already in the Field Zone and the record not yet written. Both are activations, so both write the record and
		# neither searches; only the face-up effect, which needs the record already set, runs the search. Reading the
		# record instead of the loc is what makes the flip case right, and it is also what makes the condition the
		# card prints rather than a guess about which call site this is.
		if loc == CustomDuelOps.LOC_HAND:
			CustomDuelOps.set_pflag_net(duel, p, "darkcity_activated_turn", t)
			return true
		if loc == CustomDuelOps.LOC_FIELD_SPELL or loc == CustomDuelOps.LOC_FIELD_ST:
			if int(CustomDuelOps.pflags(duel, p).get("darkcity_activated_turn", -1)) != t:
				CustomDuelOps.set_pflag_net(duel, p, "darkcity_activated_turn", t)
				return true
			CustomDuelOps.mark_opt(duel, p, 3798, 0)
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, _dc_midnight_pred(), true, func(dc_i: int) -> void:
				if dc_i < 0:
					return
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, dc_i)
				CustomDuelOps.shuffle_deck(duel, p))
		return true
	match cid:
		1532: # Skull Lair: elige el monstruo a destruir; su Nivel N = monstruos a desterrar del Cementerio
			var lair_gy: int = _lair_gy_monsters(duel, p).size()
			var lair_run := func(pick) -> void:
				var lair_tp: int = int(pick["p"])
				var lair_tz: int = int(pick["z"])
				var lair_ti: int = int(pick["idx"])
				var lair_after := func() -> void:
					if CustomDuelOps.zone_idx(duel, lair_tp, lair_tz) == lair_ti:
						CustomDuelOps.destroy_zone(duel, lair_tp, lair_tz)
				_lair_banish(duel, p, CustomDuelOps.monster_level(duel, lair_ti), lair_after)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_level(d, idx) >= 1 and CustomDuelOps.monster_level(d, idx) <= lair_gy, true, true, lair_run)
			return true
		3134: # Cards of the Red Stone
			CustomDuelOps.mark_hopt(duel, p, 3134)
			var rs_flt_h := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.monster_level(d, idx) == 7
			if _red_stone_cost(duel, p) < 0:
				return true
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, rs_flt_h, false, func(rs_cost: int) -> void:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, rs_cost, p, CustomDuelOps.LOC_GRAVE)
				CustomDuelOps.draw_replicated(duel, p, 2)
				var rs_send: Callable = func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, rs_flt_h, false, func(rs_di: int) -> void:
						CustomDuelOps.send_from_deck_to_gy(duel, p, rs_di))
				if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 3134), rs_send):
					rs_send.call())
			return true
		3135: # Inferno Fire Blast
			var if_z: int = _inferno_target(duel, p)
			if if_z < 0:
				return true
			CustomDuelOps.damage(duel, opp, CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, if_z)))
			# "Red-Eyes B. Dragon" cannot attack the turn this card is activated.
			for if_zz in 5:
				if CustomDuelOps.zone_idx(duel, p, if_zz) != 0 and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, p, if_zz)) in CustomDuelOps.NATIVE_RED_EYES:
					CustomDuelOps.set_zflag_net(duel, p, if_zz, "cannot_atk_turn", t)
			CustomDuelOps.set_pflag_net(duel, p, "inferno_fire_blast_turn", t)
			return true
		3144: # Double Summon: one extra Normal Summon/Set this turn. The turn's allowance is the shared mechanism
			# (CustomDuelOps.grant_normal_summon); this card only adds the grant. The pflag keeps it once per turn, the
			# same key can_activate reads.
			var ds_pf: Dictionary = CustomDuelOps.pflags(duel, p)
			if int(ds_pf.get("double_summon_turn", -1)) != t:
				ds_pf["double_summon_turn"] = t
			CustomCardEffects.double_summon_grant(duel, p)
			return true
		3143: # Dark Factory of Mass Production: add 2 Normal Monsters from the GY to the hand (the player picks them)
			if not CustomDuelOps.is_necrovalley_active(duel) and _factory_targets(duel, p).size() == 2:
				_pick_n_piles(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_normal_monster(d, idx), 2, func(picked: Array) -> void:
					_move_picked_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, picked))
			return true
		3137: # Return of the Dragon Lords (the GY replacement effect is in CustomDuelOps.destroy_zone)
			if CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 1 and (CustomDuelOps.monster_level(d, idx) == 7 or CustomDuelOps.monster_level(d, idx) == 8), true, func(dl_i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, dl_i, p, true, false))
			return true
		3132: # Red-Eyes Insight
			CustomDuelOps.mark_hopt(duel, p, 3132)
			# "Send 1 "Red-Eyes" monster from your hand or Deck to the Graveyard": WHICH monster is the player's
			# choice, so it is asked. The three cardinalities are decided here rather than by the primitive:
			# the effect does not run and the cost is not paid; ONE candidate or more -> ONE window listing every
			# candidate from the hand and the Deck together (ONE LEGAL COST IS STILL A QUESTION, his rule of
			# 2026-12-20: the single-candidate branch that sent ri_cands[0] with no window is gone).
			var ri_pred := func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes")
			var ri_cands: Array = []
			for ri_hi in CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, ri_pred):
				ri_cands.append({"loc": CustomDuelOps.LOC_HAND, "i": int(ri_hi)})
			for ri_di in CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_DECK, ri_pred):
				ri_cands.append({"loc": CustomDuelOps.LOC_DECK, "i": int(ri_di)})
			if ri_cands.is_empty():
				return true
			var ri_sflt := func(d, idx, _i): return (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.raw_id(d, idx) != 3132
			var ri_pay := func(c: Dictionary) -> void:
				if int(c["loc"]) == CustomDuelOps.LOC_HAND:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, int(c["i"]), p, CustomDuelOps.LOC_GRAVE)
				else:
					CustomDuelOps.send_from_deck_to_gy(duel, p, int(c["i"]))
				# "add 1 "Red-Eyes" Spell/Trap from your Deck to your hand": the same three cardinalities.
				var ri_si: Array = CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_DECK, ri_sflt)
				if ri_si.is_empty():
					return
				# ONE LEGAL SEARCH TARGET IS STILL A QUESTION (his rule of 2026-12-20): this used to add the only
				# matching Spell/Trap with no window. choose_pile_then asks from one candidate up (its own
				# 2026-12-20 change) and queues the ask when the screen is busy, so the count no longer decides.
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, ri_sflt, true, func(ri_i: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ri_i))
			var ri_labels: Array = []
			for c in ri_cands:
				var ri_lc: int = int(c["loc"])
				var ri_where: String = CustomDuelOps.lang_text("من اليد", "de la mano", "from your hand") if ri_lc == CustomDuelOps.LOC_HAND else CustomDuelOps.lang_text("من الدك", "del Deck", "from your Deck")
				ri_labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, ri_lc, int(c["i"])))), ri_where])
			var ri_title: String = CustomDuelOps.lang_text("ريد آيز إنسايت: اختر وحش ريد آيز الذي ترسله إلى المقبرة", "Red-Eyes Insight: elige el monstruo Red-Eyes que envias al Cementerio", "Red-Eyes Insight: choose the Red-Eyes monster you send to the Graveyard")
			# The count no longer decides whether he is asked: a one-row list IS the question. ask_or_queue keeps it
			# when the screen is busy (the old direct ask_pick returned false there and the scored pick ran), and
			# returns false only for a seat with nobody behind it, which is where the automatic branch belongs.
			var ri_asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
				return CustomDuelOps.ask_pick(duel, p, ri_title, ri_labels, ri_cands, ri_pay))
			if not ri_asked:
				# CPU, net, replay, headless: the scoring pick of before, unchanged.
				var ri_auto: Vector2i = _red_eyes_insight_cost(duel, p)
				if ri_auto == Vector2i(-1, -1):
					return true
				ri_pay.call({"loc": ri_auto.x, "i": ri_auto.y})
			return true
		3130: # Level Up!
			# "Send 1 face-up LV monster you control": the player names which one when more than one qualifies.
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx) -> bool:
				return pl == (p & 1) and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and _level_up_relief(d, p, CustomDuelOps.zone_id(d, pl, zz)) != 0,
				false, false, func(lv_pick: Dictionary) -> void:
					_level_up_resolve(duel, p, int(lv_pick["z"])),
				CustomDuelOps.lang_text("رفع المستوى!: اختر وحش LV المكشوف الذي ترسله إلى المقبرة", "¡Subir de Nivel!: elige el monstruo LV boca arriba que envias al Cementerio", "Level Up!: choose the face-up LV monster you send to the Graveyard"), false, true)
			return true
		2507: # Ancient Chant
			CustomDuelOps.mark_hopt(duel, p, 2507)
			if loc == CustomDuelOps.LOC_GRAVE:
				CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(ctx.get("pile_i", 0)))
				CustomDuelOps.set_pflag_net(duel, p, "ancient_chant_ra_buff_turn", t)
				return true
			var chant_deck := CustomDuelOps.LOC_DECK
			var chant_gy := CustomDuelOps.LOC_GRAVE
			var chant_has_deck := CustomDuelOps.find_pile_index_by_id(duel, p, chant_deck, 2501) >= 0
			var chant_has_gy := not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.find_pile_index_by_id(duel, p, chant_gy, 2501) >= 0
			var chant_take := func(src_loc: int) -> void:
				var ri := CustomDuelOps.find_pile_index_by_id(duel, p, src_loc, 2501)
				if ri >= 0 and CustomDuelOps.add_from_pile_to_hand(duel, p, src_loc, ri) > 0:
					CustomDuelOps.set_pflag_net(duel, p, "extra_tribute_summon_turn", t)
			if chant_has_deck and chant_has_gy:
				var title := CustomDuelOps.lang_text("اختر مكان إضافة رع", "Elige de dónde añadir a Ra", "Choose where to add Ra from")
				var labels := [CustomDuelOps.lang_text("مجموعتك", "Tu Deck", "Your Deck"), CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
				if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
					return CustomDuelOps.ask_pick(duel, p, title, labels, [chant_deck, chant_gy], chant_take)):
					return true
			if chant_has_deck or chant_has_gy:
				chant_take.call(chant_deck if chant_has_deck else chant_gy)
			return true
		2517: # Blaze Cannon
			var rz = CustomDuelOps.find_zone_of_id(duel, p, 2501, true)
			if rz >= 0:
				CustomDuelOps.set_zflag_net(duel, p, rz, "unaffected_until_turn", t)
				CustomDuelOps.set_zflag_net(duel, p, rz, "blaze_cannon_turn", t)
				# destroy_zone lee la inmunidad en la maquina que resuelve el efecto: el rival tambien la necesita.
				CustomDuelOps.net_send_flag(duel, p, rz, "unaffected_until_turn", t)
				CustomDuelOps.net_send_flag(duel, p, rz, "blaze_cannon_turn", t)
			return true
		2520: # Book of Moon
			var moon_run := func(tgt) -> void:
				CustomDuelOps.change_position(duel, int(tgt["p"]), int(tgt["z"]), 1, 0)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, moon_run)
			return true
		2522: # Brain Control
			if CustomDuelOps.pay_lp(duel, p, 800):
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
					CustomDuelOps.change_control(duel, opp, tgt["z"], p, true))
			return true
		2530: # Contract with Exodia
			var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2573)
			if hi >= 0 and _has_all_5_forbidden_in_gy(duel, p):
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p)
			return true
		2547: # Dimension Fusion
			if CustomDuelOps.pay_lp(duel, p, 2000):
				for pl in [p, opp]:
					while CustomDuelOps.free_monster_zone(duel, pl) >= 0:
						var bi = CustomDuelOps.choose_pile_card(duel, pl, CustomDuelOps.LOC_BANISH, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx))
						if bi < 0:
							break
						CustomDuelOps.special_summon_from_pile(duel, pl, CustomDuelOps.LOC_BANISH, bi, pl)
			return true
		2548: # Dimension Fusion Destruction
			var fids := _dimension_fusion_targets(duel, p)
			# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): ONE legal Fusion
			# target is still a question, and so is ONE legal material for a slot (see _dimension_fusion_pick).
			# Both used to resolve with no window.
			if not fids.is_empty():
				var labels: Array = []
				for fid: int in fids:
					labels.append(CustomDuelOps.display_name(duel, fid))
				var title := CustomDuelOps.lang_text("اختر وحش الدمج", "Elige un monstruo de Fusión", "Choose a Fusion Monster")
				if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
					return CustomDuelOps.ask_pick(duel, p, title, labels, fids, func(fid: int) -> void:
						_dimension_fusion_pick(duel, p, fid, []))):
					return true
			if not fids.is_empty():
				_dimension_fusion_pick(duel, p, int(fids[0]), [])
			return true
		2549: # Divine Evolution
			for zz in 5:
				var idx = CustomDuelOps.zone_idx(duel, p, zz)
				if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz):
					var rid = CustomDuelOps.raw_id(duel, idx)
					if (CustomDuelOps.is_divine_beast(duel, idx) or rid in CustomDuelOps.WICKED_GOD_IDS) and not bool(CustomDuelOps.zflags(duel, p, zz).get("divine_evolved", false)):
						CustomDuelOps.set_zflag_net(duel, p, zz, "divine_evolved", true)
						CustomDuelOps.net_send_flag(duel, p, zz, "divine_evolved", 1)
						CustomDuelOps.add_stat_mod(duel, p, zz, 1000, 1000, false)
						break
			return true
		2571: # Enemy Controller (c98045062): the player CHOOSES the effect; no ATK condition; control lasts until the End Phase
			var ec_pos := func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
					var next_def = 1 if CustomDuelOps.is_atk_pos(duel, opp, tgt["z"]) else 0
					CustomDuelOps.change_position(duel, opp, tgt["z"], next_def, 1))
			var ec_ctl := func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(sac: Dictionary) -> void:
					if CustomDuelOps.tribute_zone(duel, p, sac["z"]):
						CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
							CustomDuelOps.change_control(duel, opp, tgt["z"], p, true)))
			if CustomDuelOps.count_monsters(duel, p, false) > 0:
				CustomDuelOps.optional_one_of(duel, p, [
					CustomDuelOps.lang_text("تغيير وضع وحش الخصم؟", "¿Cambiar la posicion de un monstruo del rival?", "Change the battle position of an opponent's monster?"),
					CustomDuelOps.lang_text("التضحية بوحش وأخذ وحش الخصم حتى نهاية الدور؟", "¿Sacrificar un monstruo y tomar el control de uno del rival hasta la End Phase?", "Tribute 1 monster and take control of an opponent's monster until the End Phase?")], [ec_pos, ec_ctl], 0)
			else:
				ec_pos.call()
			return true
		2576: # Fallen Paradise
			if loc == CustomDuelOps.LOC_FIELD_SPELL or loc == CustomDuelOps.LOC_FIELD_ST:
				if CustomDuelOps.can_opt(duel, p, 2576, z) and _has_any_id_on_field(duel, p, CustomDuelOps.FALLEN_PARADISE_IDS):
					CustomDuelOps.mark_opt(duel, p, 2576, z)
					CustomDuelOps.draw_replicated(duel, p, 2)
			return true
		3610: # Dark Sanctuary: Field Spell, its effects are the replacement hook (Destiny Board placement) and the attack coin toss
			return true
		2577: # Fallen Paradise of the Sacred Beasts
			var sb_done := false
			if loc == CustomDuelOps.LOC_FIELD_SPELL or loc == CustomDuelOps.LOC_FIELD_ST:
				# Effect 1: "Up to thrice per turn, during your Main Phase: You can send 3 other cards of the same type
				# (Monster, Spell, or Trap) from your hand and/or face-up field to the GY, then you can Special Summon 1
				# Sacred Beast monster from your hand, Deck, GY, or banishment, and if you do, it is unaffected by your
				# opponent's activated Spell/Trap effects."
				# Both choices are the player's: first the type, then each of the three cards, each pick taken from a list
				# of that type's legal cards - hand slots, face-up monsters in zones 0-4, face-up cards in the
				# Spell/Trap zones 5-10. When the list cannot be shown (CPU,
				# replay, headless) or holds a single candidate, ask_pick declines and the first candidate is taken, which
				# is the same order the rule used before: type Monster then Spell then Trap, hand before field. The summoned
				# monster stays the first Sacred Beast in hand, Deck, GY, then banishment.
				var sb_slot: int = 0
				for si in [1, 2, 3]:
					if CustomDuelOps.can_opt(duel, p, 2577, si):
						sb_slot = si
						break
				if sb_slot != 0:
					# The player makes both choices: the type, then the three cards. `sb_cands` is rebuilt before every
					# pick so the hand slots stay valid after a discard.
					var sb_title: String = CustomDuelOps.lang_text("اختر النوع", "Elige el tipo", "Choose the type")
					var sb_cands := func(tp: int) -> Array:
						var out: Array = []
						for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
							var hidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
							var ht: int = 0 if CustomDuelOps.is_monster(duel, hidx) else (1 if CustomDuelOps.is_spell(duel, hidx) else 2)
							if ht == tp:
								out.append({"k": "h", "i": int(hi), "idx": hidx})
						# "from your hand and/or face-up field": zones 0-4 are the Monster Zones and 5-10 the Spell/Trap
						# Zones. A face-down card is not face-up, so it is not a candidate. A card send_zone_to_gy would
						# refuse is not offered either (it refuses one immune to the effect, custom_duel_ops.gd:2277), so the
						# list cannot promise a send the picker then cannot make.
						for zz in range(0, 11):
							if zz == z or CustomDuelOps.zone_idx(duel, p, zz) == 0 or not CustomDuelOps.is_face_up(duel, p, zz):
								continue
							if CustomDuelOps.wildheart_trap_immune(duel, p, zz) or CustomDuelOps.spell_immune_at(duel, p, zz) or CustomDuelOps.trap_immune_at(duel, p, zz):
								continue
							var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
							var ft: int = 0 if CustomDuelOps.is_monster(duel, fidx) else (1 if CustomDuelOps.is_spell(duel, fidx) else 2)
							if ft == tp:
								out.append({"k": "f", "i": zz, "idx": fidx})
						return out
					var sb_summon := func() -> void:
						# "Sacred Beast" monster: the three originals plus the three whose own text is "Must be Special
						# Summoned with the effect of a 'Sacred Beast' card" - 2525 Calamity of the Sacred Beasts - Hamon,
						# 2594 Inferno of the Sacred Beasts - Uria, 2595 Infinity of the Sacred Beasts - Raviel. This card is
						# "Fallen Paradise of the Sacred Beasts", so it is the card those three point at. All six are in
						# SACRED_BEAST_IDS (custom_duel_ops.gd:59), which is also what the draw clause below reads at :1615
						# (through _has_original_level_10_sacred_beast at :2819, which tests the same list at :2822),
						# so the same card cannot be a Sacred Beast for one clause of this card and not for the other.
						# 2513 Armityle the Chaos Phantasm stays OUT on purpose: "Must first be Special Summoned (from your
						# Extra Deck) by banishing the above cards you control", so no effect can Special Summon it from
						# hand, Deck, GY or banishment, and it is Level 12 so the level-10 draw test excludes it anyway.
						var sb_pred := func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in [2677, 2589, 2624, 2525, 2594, 2595]
						for sloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
							var sbi: int = CustomDuelOps.choose_pile_card(duel, p, sloc, sb_pred, false)
							if sbi >= 0:
								var sz: int = CustomDuelOps.special_summon_from_pile(duel, p, sloc, sbi, p)
								if sz >= 0:
									# "it is unaffected by your opponent's activated Spell/Trap effects": the grant belongs to
									# that monster, but on_continuous_enforce recomputes spell_immune_opp every pass and erases
									# anything it did not derive, so the durable marker is sb2577_immune and the enforce loop
									# turns it into the immunity flag.
									CustomDuelOps.set_zflag_net(duel, p, sz, "sb2577_immune", true)
									CustomDuelOps.set_zflag_net(duel, p, sz, "spell_immune_opp", true)
									CustomDuelOps.set_zflag_net(duel, p, sz, "trap_immune_opp", true)
								break
					var sb_sent: Array = [0]
					var sb_step: Array = []
					sb_step.append(func(tp: int) -> void:
						if int(sb_sent[0]) >= 3:
							sb_summon.call()
							return
						var cands: Array = sb_cands.call(tp)
						if cands.is_empty():
							sb_summon.call()
							return
						var labels: Array = []
						var toks: Array = []
						for c in cands:
							labels.append(CustomDuelOps.card_name(duel, int(c["idx"])))
							toks.append(c)
						var on_card := func(tok: Dictionary) -> void:
							# The count follows the card, not the click: a send the helper refused increments nothing and the
							# effect stops there instead of summoning for a cost that was not paid (the shape of the Necrovalley
							# cost abort in c0dae802).
							var moved: int = 0
							if str(tok["k"]) == "h":
								moved = 1 if CustomDuelOps.discard_hand_slot(duel, p, int(tok["i"])) != 0 else 0
							elif CustomDuelOps.send_zone_to_gy(duel, p, int(tok["i"])):
								moved = 1
							if moved == 0:
								return
							sb_sent[0] = int(sb_sent[0]) + 1
							sb_step[0].call(tp)
						if not CustomDuelOps.ask_pick(duel, p, sb_title, labels, toks, on_card):
							on_card.call(cands[0]))
					var sb_tnames: Array = [CustomDuelOps.lang_text("وحش", "Monstruo", "Monster"), CustomDuelOps.lang_text("سحر", "Magia", "Spell"), CustomDuelOps.lang_text("فخ", "Trampa", "Trap")]
					var sb_tlabels: Array = []
					var sb_ttoks: Array = []
					for sb_ty in [0, 1, 2]:
						if (sb_cands.call(int(sb_ty)) as Array).size() >= 3:
							sb_tlabels.append(sb_tnames[int(sb_ty)])
							sb_ttoks.append(int(sb_ty))
					if not sb_tlabels.is_empty():
						CustomDuelOps.mark_opt(duel, p, 2577, sb_slot)
						sb_done = true
						var sb_on_type := func(tp: int) -> void:
							sb_step[0].call(tp)
						if not CustomDuelOps.ask_pick(duel, p, sb_title, sb_tlabels, sb_ttoks, sb_on_type):
							sb_on_type.call(sb_ttoks[0])
				if not sb_done and CustomDuelOps.can_opt(duel, p, 2577, z) and _has_original_level_10_sacred_beast(duel, p):
					CustomDuelOps.mark_opt(duel, p, 2577, z)
					CustomDuelOps.draw_replicated(duel, p, 2)
			return true
		2579: # Fist of Fate
			CustomDuelOps.mark_hopt(duel, p, 2579)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
				CustomDuelOps.set_zflag_net(duel, opp, tgt["z"], "negated", true)
				CustomDuelOps.destroy_zone(duel, opp, tgt["z"])
				if CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2]:
					for zz in range(5, 11):
						if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
							CustomDuelOps.destroy_zone(duel, opp, zz))
			return true
		2597: # Level Limit - Area B
			_apply_level_limit_b(duel)
			return true
		2598: # Lightning Vortex
			# The cost window must not OFFER the activating spell (a card cannot pay its own cost, D. D. Designator).
			# The gate already subtracts the card when it is activated from the hand; this is the window.
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz):
							CustomDuelOps.destroy_zone(duel, opp, zz), 1, false, 2598)
			return true
		2599: # Magical Mallet: el jugador local elige una a una que cartas de SU mano baraja (Si/No); sin pantalla, toda la mano.
			_mallet_ask(duel, p, 0, [])
			return true
		3112: # Reload: toda la mano.
			var n = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
			var shuf = 0
			for _k in n:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, 0, p, CustomDuelOps.LOC_DECK)
				shuf += 1
			CustomDuelOps.shuffle_deck(duel, p)
			CustomDuelOps.draw_replicated(duel, p, shuf)
			return true
		2604: # Marshmallon Glasses
			return true
		2607: # Metamorphosis
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(tgt: Dictionary) -> void:
				var lv: int = CustomDuelOps.monster_level(duel, int(tgt["idx"]))
				if CustomDuelOps.tribute_zone(duel, p, tgt["z"]):
					# "Special Summon 1 Fusion Monster from your Extra Deck with the same Level": the player chooses it.
					var mt_flt := func(d, idx, _i) -> bool: return CustomDuelOps.monster_level(d, idx) == lv
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, mt_flt, true, func(fi: int) -> void:
						if fi >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi, p)))
			return true
		2608: # Millennium Ankh
			var fi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, 2660)
			if fi >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi, p)
				for zz in 5:
					var idx = CustomDuelOps.zone_idx(duel, p, zz)
					if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz):
						var rid = CustomDuelOps.raw_id(duel, idx)
						var is_ex = (rid in CustomDuelOps.EXODIA_IDS and CustomDuelOps.monster_level(duel, idx) >= 10)
						var is_mil = (rid in CustomDuelOps.MILLENNIUM_IDS)
						if not is_ex and not is_mil:
							CustomDuelOps.spin_zone(duel, p, zz, false)
				CustomDuelOps.set_pflag_net(duel, p, "cannot_summon_until_turn", t)
				CustomDuelOps.shuffle_deck(duel, p)
			return true
		2610: # Millennium Revelation (two separate effects; the player picks when both are possible)
			if loc == CustomDuelOps.LOC_FIELD_ST:
				var mr_pred: Callable = func(d, idx, _i): return CustomDuelOps.is_divine_beast(d, idx)
				var mr_e1: Callable = func() -> void:
					if not CustomDuelOps.can_opt(duel, p, 2610, 0):
						return
					CustomDuelOps.mark_opt(duel, p, 2610, 0)
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, mr_pred, true, func(dpick: int) -> void:
						CustomDuelOps.discard_hand_slot(duel, p, dpick)
						var mr_deck := CustomDuelOps.LOC_DECK
						var mr_gy := CustomDuelOps.LOC_GRAVE
						var mr_reborn := CustomDuelOps.NATIVE_MONSTER_REBORN
						var mr_has_deck := CustomDuelOps.find_pile_index_by_id(duel, p, mr_deck, mr_reborn) >= 0
						var mr_has_gy := CustomDuelOps.find_pile_index_by_id(duel, p, mr_gy, mr_reborn) >= 0
						var mr_take := func(src_loc: int) -> void:
							var ri := CustomDuelOps.find_pile_index_by_id(duel, p, src_loc, mr_reborn)
							if ri >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, src_loc, ri)
						if mr_has_deck and mr_has_gy:
							var title := CustomDuelOps.lang_text("اختر مكان إضافة إحياء الوحش", "Elige de dónde añadir Monster Reborn", "Choose where to add Monster Reborn from")
							var labels := [CustomDuelOps.lang_text("مجموعتك", "Tu Deck", "Your Deck"), CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
							if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
								return CustomDuelOps.ask_pick(duel, p, title, labels, [mr_deck, mr_gy], mr_take)):
								return
						if mr_has_deck or mr_has_gy:
							mr_take.call(mr_deck if mr_has_deck else mr_gy), true)
				var mr_e2: Callable = func() -> void:
					if CustomDuelOps.can_opt(duel, p, 2610, 1):
						CustomDuelOps.mark_opt(duel, p, 2610, 1)
						CustomDuelOps.send_zone_to_gy(duel, p, z)
						CustomDuelOps.set_pflag_net(duel, p, "reborn_ra_turn", t)
				var mr_can1: bool = CustomDuelOps.can_opt(duel, p, 2610, 0) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, mr_pred) >= 0
				var mr_can2: bool = CustomDuelOps.can_opt(duel, p, 2610, 1)
				if mr_can1 and mr_can2:
					# Yes = send a Divine-Beast and add Monster Reborn; No = send this card to the GY (Ra Monster Reborn).
					var mr_q: String = CustomDuelOps.lang_text("إرسال وحش زعيم من اليد لإضافة إحياء الوحش؟ (لا = إرسال هذه البطاقة للمقبرة)", "¿Enviar una Bestia Divina de la mano para añadir Monster Reborn? (No = mandar esta carta al Cementerio)", "Send a Boss-Beast from your hand to add Monster Reborn? (No = send this card to the GY)")
					if not CustomDuelOps.ask_optional(duel, p, mr_q, mr_e1, mr_e2):
						mr_e1.call()
				elif mr_can1:
					mr_e1.call()
				elif mr_can2:
					mr_e2.call()
			return true
		2615: # Miracle Fusion
			_resolve_miracle_fusion(duel, p)
			return true
		3176: # Red-Eyes Fusion
			CustomDuelOps.mark_hopt(duel, p, 3176)
			_resolve_red_eyes_fusion(duel, p)
			return true
		2619: # Mound of the Bound Creator
			if bool(ctx.get("sent_to_gy_destroyed", false)):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_divine_beast(d, idx), true, func(di: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di), true)
			return true
		3797: # Clock Tower Prison, the summon half of clause 3 (the 4+ counter test is made at the trigger)
			if bool(ctx.get("sent_to_gy_destroyed", false)):
				_clock_tower_dreadmaster(duel, p)
			return true
		2622: # Obliterate!!! Blaze
			var ez = -1
			for zz in 5:
				var idx = CustomDuelOps.zone_idx(duel, p, zz)
				if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.EXODIA_IDS and CustomDuelOps.monster_level(duel, idx) >= 10:
					ez = zz
					break
			# RULING (OCG db #20234): the ● effect is the monster effect of the face-up Level 10+ "Exodia"
			# monster this card affected, activated by that monster in the Monster Zone. With no such monster
			# there is no effect to activate, and the equip clause's "this card" IS that monster - so the field
			# monster is a real requirement and it is the equip host.
			if ez < 0:
				return true
			if ez >= 0:
				CustomDuelOps.set_zflag_net(duel, p, ez, "pierce", true)
			# THE HALF AND THE SWEEP ARE UNCONDITIONAL - REVERSED 2026-12-24, and the reason is the card's own text:
			# "You can pay half your LP; destroy as many cards in the Spell & Trap Zones as possible, then equip 5
			# 'Forbidden One' monsters from your hand and/or Deck". Paying and destroying are not conditional on the
			# equip; only "then equip" is. A 2026-12-13 guard ("COST BEFORE TARGET") returned here when neither the
			# hand nor the Deck held a "Forbidden One" monster, so an activation with none available paid nothing and
			# destroyed nothing - measured 2026-12-24 on zz_2622_no_pieces.json (2622 Set answering effect damage
			# with 2657 face up: lp stayed 7200, the opponent's Set row untouched). Do not put that guard back.
			# What IS conditional is the equip: it needs a destroyed card and five usable zones (the ruling below) and
			# it stops at the first pile that holds no piece, so a board with no pieces simply equips nothing.
			CustomDuelOps.pay_half_lp(duel, p)
			# RULING: "At resolution, apply 'destroy as many cards in the Spell & Trap Zones as possible'. Then, IF AT
			# LEAST 1 CARD WAS DESTROYED and you have 5 Spell & Trap Zones that can be used, apply 'equip 5 Forbidden
			# One monsters'." And: "Destroying cards and equipping cards do not happen at the same time." So the
			# equip is conditional on the destroy having taken something, and it is read after the sweep.
			var destroyed_n: int = 0
			for pl in 2:
				for sz in range(5, 10):
					if CustomDuelOps.zone_idx(duel, pl, sz) != 0 and not (pl == p and sz == z):
						CustomDuelOps.destroy_zone(duel, pl, sz)
						destroyed_n += 1
			# Counted through the shared reader: a zone this resolution just emptied counts as usable for the "five
			# zones" test even while the engine's clear is still pending - that read is what used to skip the whole
			# equip half (destroyed_n=2 free_st_n=4, measured 2026-12-24).
			var free_st_n: int = CustomDuelOps.count_free_st(duel, p)
			# THE EQUIP IS DEFERRED UNTIL THE SWEPT CARDS ARE REALLY GONE (2026-12-26). "Destroying cards and
			# equipping cards do not happen at the same time", and the engine clears a destroyed card's zone after
			# the resolution that destroyed it. A placement taken inside this resolution can therefore only use
			# zones that were already empty: free_st_zone refuses a pending zone (a placement aimed there is dumped
			# to the GY) while count_free_st counts it, so the gate below passes and the loop comes up short.
			# Measured cost of that split, on the tree before this: one own S/T card swept = one equip lost (4 of 5,
			# atk 8000), two = two lost (3 of 5, 6000). Finishing the removal inline was measured WRONG: the engine's
			# pending clear then takes the piece placed in that zone to the GY (atk 11000, one equip eaten, because
			# 2657 gains 1000 per Forbidden One in the GY). So the equip waits for the clear.
			# RULING: the equip half applies only if at least one card was destroyed and five S/T zones are usable.
			if destroyed_n > 0 and free_st_n >= 5:
				var swept_zones: Array = []  # [player, zone] of every S/T zone this sweep emptied
				for pl in 2:
					for sz in range(5, 10):
						if CustomDuelOps._st_freed_now(duel, pl, sz):
							swept_zones.append([pl, sz])
				_blaze_equip_after_clear(duel, p, ez, swept_zones)
			CustomDuelOps.set_pflag_net(duel, p, "locked_st_until_ep", t)
			# Printed: "also you cannot activate other cards' effects for the rest of this turn". locked_st_until_ep
			# only reaches the Spell and Trap can_activate gates, so on its own it left every MONSTER effect
			# activatable; this flag is the one CustomCardEffects.can_activate reads for every card the custom layer
			# gates. Both are set: the S/T gates keep their own reader, and the audit line that said nothing set the
			# lock at all was wrong about the S/T half (docs/custom-cards-audit.md, corrected with this change).
			CustomDuelOps.set_pflag_net(duel, p, "no_other_effects_turn", t)
			return true
		2645, 2646: # Skyscraper / Skyscraper 2 - Hero City
			if cid == 2646 and CustomDuelOps.can_opt(duel, p, 2646, z) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# c47596607: only an "Elemental HERO" that was destroyed by battle and sent to the GY.
				# The player picks WHICH one comes back; it used to take the first match in the GY (the scoring pick),
				# so a player with two battle-destroyed HEROes was handed one he did not choose. Same limit as every
				# other pile pick: a window that cannot open queues the question, and closing it without selecting
				# summons nothing rather than letting the game choose.
				var sk_pred := func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.was_battle_destroyed(d, p, CustomDuelOps.raw_id(d, idx))
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, sk_pred, true, func(gi: int) -> void:
					if gi < 0:
						return
					CustomDuelOps.mark_opt(duel, p, 2646, z)
					var sk_cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi))
					CustomDuelOps.clear_battle_destroyed(duel, p, sk_cid)
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p))
			return true
		2647: # Smashing Ground
			# c97169186: the face-up monster with the highest DEF (the player chooses among ties)
			var best_def = -1
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz):
					best_def = maxi(best_def, CustomDuelOps.eff_def(duel, opp, zz))
			if best_def >= 0:
				var sg_pred := func(d, pl, zz, _idx) -> bool: return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_def(d, pl, zz) == best_def
				CustomDuelOps.choose_zone_then(duel, p, sg_pred, true, true, func(sg_t: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(sg_t["z"])))
			return true
		2649: # Soul Crossing
			CustomDuelOps.mark_hopt(duel, p, 2649)
			var gi = _find_divine_in_hand(duel, p)
			if gi >= 0:
				if CustomDuelOps.count_monsters(duel, opp, false) > 0:
					var sc_yes := func() -> void: _soul_crossing_summon(duel, p, gi, true)
					var sc_no := func() -> void: _soul_crossing_summon(duel, p, gi, false)
					if CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("هل تستخدم وحوش الخصم كتقدمة؟", "¿Usar monstruos del adversario como Sacrificio?", "Tribute your opponent's monsters?"), sc_yes, sc_no):
						return true
				_soul_crossing_summon(duel, p, gi, true)
			return true
		2653: # The Breaking Ruin God
			if loc == CustomDuelOps.LOC_GRAVE:
				CustomDuelOps.mark_hopt(duel, p, 2653, 2)
				CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(ctx.get("pile_i", 0)))
				var cnt = 0
				var i = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE) - 1
				while i >= 0:
					if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, i)):
						CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, i)
						cnt += 1
					i -= 1
				if cnt > 0:
					CustomDuelOps.damage(duel, opp, cnt * 500)
				return true
			CustomDuelOps.mark_hopt(duel, p, 2653)
			var oi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2500)
			var oloc = CustomDuelOps.LOC_HAND
			if oi < 0:
				oi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2500)
				oloc = CustomDuelOps.LOC_GRAVE
			if oi >= 0:
				var mz = CustomDuelOps.special_summon_from_pile(duel, p, oloc, oi, p)
				if mz >= 0:
					CustomDuelOps.zone_flag_int(duel, p, mz, "unaffected_until_turn", t)
			return true
		2654: # The Claw of Hermos: the player picks the fusion, then the monster (of its printed Type) to send
			CustomDuelOps.mark_hopt(duel, p, 2654)
			CustomLegendary.claw_resolve(duel, p)
			return true
		2655: # The Eye of Timaeus
			CustomDuelOps.mark_hopt(duel, p, 2655)
			var dmz = -1
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in [34, 2034, 759]:
					dmz = zz
					break
			if dmz >= 0:
				var fi = _find_in_pile(duel, p, CustomDuelOps.LOC_FUSION, [2542, 2506])
				if fi >= 0:
					CustomDuelOps.send_zone_to_gy(duel, p, dmz)
					CustomDuelOps.after_queue(duel, func() -> void:
						var mf_i: int = _find_in_pile(duel, p, CustomDuelOps.LOC_FUSION, [2542, 2506])
						if mf_i >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, mf_i, p))
			return true
		2656: # The Fang of Critias
			CustomDuelOps.mark_hopt(duel, p, 2656)
			var fid = _can_fang_of_critias(duel, p)
			if fid > 0:
				var fi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
				if fi >= 0:
					# Cost: send the listed Trap from hand or field to the GY
					var fang_trap: int = CustomLegendary.fang_trap_for(fid)
					# Cost: send the listed Trap from your hand or your field to the GY. The player picks the card and
					# the place (it used to prefer the hand and take the first copy there).
					var fang_flt := func(d, idx, _i) -> bool: return CustomDuelOps.raw_id(d, idx) == fang_trap
					var fang_zflt := func(d, pl, zz, _idx) -> bool:
						var zi: int = CustomDuelOps.zone_idx(d, pl, zz)
						return pl == p and zi != 0 and CustomDuelOps.raw_id(d, zi) == fang_trap
					var fang_go := func() -> void:
						CustomDuelOps.after_queue(duel, func() -> void:
							var fi2: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
							if fi2 >= 0:
								CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi2, p))
					var fang_hand := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, fang_flt, true, func(hi: int) -> void:
							if CustomDuelOps.discard_hand_slot(duel, p, hi, 1) > 0:
								fang_go.call())
					var fang_field := func() -> void:
						CustomDuelOps.choose_zone_then(duel, p, fang_zflt, false, false, func(pick: Dictionary) -> void:
							if CustomDuelOps.send_zone_to_gy(duel, p, int(pick["z"])):
								fang_go.call())
					var fang_has_h: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, fang_flt, true) >= 0
					var fang_has_f: bool = not CustomDuelOps.collect_matching_zones(duel, fang_zflt).is_empty()
					if fang_has_h and fang_has_f:
						CustomDuelOps.optional_one_of(duel, p, [
							CustomDuelOps.lang_text("إرسال الفخ من اليد إلى المقبرة؟", "¿Enviar la Trampa de la mano al Cementerio?", "Send the Trap from your hand to the GY?"),
							CustomDuelOps.lang_text("إرسال الفخ من الملعب إلى المقبرة؟", "¿Enviar la Trampa del campo al Cementerio?", "Send the Trap from your field to the GY?")], [fang_hand, fang_field], 0)
					elif fang_has_h:
						fang_hand.call()
					elif fang_has_f:
						fang_field.call()
			return true
		2659: # The True Name
			CustomDuelOps.mark_hopt(duel, p, 2659)
			var tn_cb := func(decl: int) -> void:
				var dn = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK)
				if dn <= 0:
					return
				if decl < 0:
					decl = CustomDuelOps.auto_declare_deck(duel, p)
				var top_i: int = 0 # top of the Deck is pile index 0
				if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, top_i)) == decl:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, top_i)
					# "you can add 1 Divine-Beast monster from your Deck to your hand": the player chooses it.
					var god_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_divine_beast(d, idx)
					if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, god_flt, true) >= 0:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, god_flt, true, func(god_i: int) -> void:
							if god_i >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, god_i))
				else:
					CustomDuelOps.send_from_deck_to_gy(duel, p, top_i)
			if not CustomDuelOps.ask_declare(duel, p, CustomDuelOps.lang_text("الاسم الحقيقي: أعلن اسم بطاقة", "El Nombre Verdadero: declara el nombre de una carta", "The True Name: declare a card name"), "name", tn_cb):
				tn_cb.call(-1)
			return true
		2666: # Thunderforce Attack
			CustomDuelOps.mark_hopt(duel, p, 2666)
			var killed = 0
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.destroy_zone(duel, opp, zz):
					killed += 1
			if killed > 0 and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2]:
				CustomDuelOps.draw_replicated(duel, p, killed)
				CustomDuelOps.set_pflag_net(duel, p, "max_attackers_turn", t)
			return true
		2673: # Toon Table of Contents
			# c89997728: 1 carta "Toon" del Deck a la mano, a eleccion del jugador.
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.TOON_IDS, true, func(ti: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ti))
			return true
		2679: # Wave-Motion Cannon
			if loc == CustomDuelOps.LOC_FIELD_ST:
				var c := int(CustomDuelOps.zflags(duel, p, z).get("wmc_counters", 0))
				if c > 0:
					CustomDuelOps.send_zone_to_gy(duel, p, z)
					CustomDuelOps.damage(duel, opp, c * 1000)
			else:
				CustomDuelOps.set_zflag_net(duel, p, z, "wmc_counters", 0)
			return true
		2680: # Wedju Temple
			if (loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL) and CustomDuelOps.can_hopt(duel, p, 2680):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true, func(hi: int) -> void:
					if CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true) >= 0:
						CustomDuelOps.mark_hopt(duel, p, 2680)
						# eff7f59: the player picks WHICH Millennium monster comes out of the deck; the old
						# _find_millennium_monster_in_deck took the scoring pick (highest ATK) and never asked.
						# The predicate is the helper's own (a MILLENNIUM_IDS card that is a main-deck monster):
						# MILLENNIUM_IDS also holds 2680 and 2608, which are Spells and must not be Set this way.
						CustomDuelOps.pick_pile_then(duel, p, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.MILLENNIUM_IDS and CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx), true, func(mi: int) -> void:
							CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_DECK, mi, p, true)), true)
			return true
		2695: # Ookazi
			CustomDuelOps.damage(duel, opp, 800)
			return true
		2697, 2698, 2726, 2753, 2784, 2807, 2834, 2846, 2880, 2930, 2949, 2956, 3004, 3051, 3076, 3078, 3091, 3119, 3120:
			return true
		2704: # Double Snare
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return CustomDuelOps.is_trap_negator_at(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
				CustomDuelOps.destroy_zone(duel, int(tgt["p"]), int(tgt["z"])))
			return true
		2716: # After the Struggle
			CustomDuelOps.set_pflag_net(duel, 0, "destroy_battled_ep", t)
			CustomDuelOps.set_pflag_net(duel, 1, "destroy_battled_ep", t)
			return true
		2717: # Super Rejuvenation
			CustomDuelOps.set_pflag_net(duel, p, "super_rejuv_turn", t)
			CustomDuelOps.set_pflag_net(duel, p, "dragons_discarded_turn", 0)
			return true
		2719: # A Wingbeat of Giant Dragon
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 1 and CustomDuelOps.monster_level(d, idx) >= 5, false, false, func(drg: Dictionary) -> void:
				CustomDuelOps.bounce_zone(duel, p, drg["z"])
				for pl in 2:
					for zz in range(5, 11):
						if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and not (pl == p and zz == z):
							CustomDuelOps.destroy_zone(duel, pl, zz))
			return true
		2722: # Creature Swap
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(my_t: Dictionary) -> void:
				CustomDuelOps.choose_zone_then(duel, opp, func(_d, pl, zz, _idx): return pl == opp and zz < 5, false, false, func(op_t: Dictionary) -> void:
					CustomDuelOps.swap_control(duel, my_t["z"] if p == 0 else op_t["z"], op_t["z"] if p == 0 else my_t["z"])
					CustomDuelOps.set_zflag_net(duel, p, my_t["z"], "cannot_pos_turn", t)
					CustomDuelOps.set_zflag_net(duel, opp, op_t["z"], "cannot_pos_turn", t)))
			return true
		2725: # Reinforcement of the Army
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 15 and CustomDuelOps.monster_level(d, idx) <= 4, true, func(wi: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, wi))
			return true
		2727: # Fengsheng Mirror
			# c37406863: you look at the opponent's hand and select the Spirit monster to discard.
			CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SPIRIT_IDS, true, func(si: int) -> void:
				CustomDuelOps.discard_hand_slot(duel, opp, si, 1))
			return true
		2729, 2755, 2756, 2879, 2897, 2924, 2950, 2964, 3008, 3011, 3016, 3052, 3054, 3079, 3081, 3082, 3096, 3217, 3275, 3279, 3287, 3294, 3312, 3913:
			if cid == 2755 and bool(ctx.get("sent_to_gy_destroyed", false)):
				CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_HAND, func(_d, _idx, _s): return true, true, func(si: int) -> void:
					CustomDuelOps.discard_hand_slot(duel, opp, si, 1))
				return true
			if cid == 3054 and bool(ctx.get("sent_to_gy_destroyed", false)):
				CustomDuelOps.optional_effect(duel, p, 3054, func() -> void:
					CustomDuelOps.return_destroyed_to_hand_from_gy(duel, p, 3054))
				return true
			# The local human player picks the monster (choose_zone_then: Yes = this one, No = next); CPU, net and
			# replays keep the automatic pick.
			var eq_pred: Callable = _equip_target_pred(p, cid)
			var eq_on_pick: Callable = func(tgt: Dictionary) -> void:
				if wiseman_negates_equip_target(duel, p, z, tgt):
					return
				CustomDuelOps.link_equip(duel, p, z, tgt["p"], tgt["z"])
				CustomDuelOps.apply_equip_flags(duel, cid, int(tgt["p"]), int(tgt["z"]))
				if cid == 2756:
					# Heart of Clear Water: destroyed if the equipped monster has 1300 ATK or more.
					if CustomDuelOps.eff_atk(duel, tgt["p"], tgt["z"]) >= 1300:
						CustomDuelOps.destroy_zone(duel, p, z)
			var eq_open := func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, eq_pred, true, false, eq_on_pick)
			if cid == 3008 or cid == 3052:
				# "Send 1 card from your hand to the Graveyard": WHICH card is the player's choice, so it is asked.
				# discard_cost asks the local human and keeps the automatic pick for CPU/net/replay. The discard is the
				# cost, so an empty hand means this card cannot be paid for and the effect does not proceed.
				if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) <= 0:
					return false
				CustomDuelOps.discard_cost(duel, p, eq_open)
				return true
			eq_open.call()
			return true
		2736: # The Puppet Magic of Dark Ruler
			var pm_plan: Dictionary = _puppet_plan(duel, p)
			if not pm_plan.is_empty():
				var pm_id: int = int(pm_plan["id"])
				for pm_z in pm_plan["zs"]:
					CustomDuelOps.banish_zone(duel, p, int(pm_z))
				CustomDuelOps.after_queue(duel, func() -> void:
					var pm_gi: int = _find_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, [pm_id])
					if pm_gi >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, pm_gi, p))
			return true
		2743: # Emergency Provisions
			# c53046408: "any number" of other Spells/Traps: the player is asked card by card.
			var ep_sent: Array = [0]
			var ep_step: Array = [null]
			var ep_pred := func(_d, pl, zz, _idx) -> bool: return pl == p and zz >= 5 and zz != z
			var ep_finish := func() -> void:
				if int(ep_sent[0]) > 0:
					CustomDuelOps.heal(duel, p, int(ep_sent[0]) * 1000)
			ep_step[0] = func() -> void:
				if CustomDuelOps.choose_zone(duel, p, ep_pred, true, false).is_empty():
					ep_finish.call()
					return
				var ep_yes := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, ep_pred, true, false, func(pk: Dictionary) -> void:
						if CustomDuelOps.send_zone_to_gy(duel, p, int(pk["z"])):
							ep_sent[0] = int(ep_sent[0]) + 1
						CustomDuelOps.after_queue(duel, func() -> void: (ep_step[0] as Callable).call()))
				var ep_q: String = CustomDuelOps.lang_text("إرسال سحر/فخ آخر إلى المقبرة؟", "¿Enviar otra Magia/Trampa al Cementerio?", "Send another Spell/Trap to the GY?")
				if not CustomDuelOps.ask_optional(duel, p, ep_q, ep_yes, ep_finish):
					# no screen: send all of them as before
					for zz in range(5, 11):
						if zz != z and CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.send_zone_to_gy(duel, p, zz):
							ep_sent[0] = int(ep_sent[0]) + 1
					ep_finish.call()
			(ep_step[0] as Callable).call()
			return true
		2748: # Dragon's Gunfire (c55991637): the player CHOOSES damage or destroy; the target may be ANY face-up monster with DEF <= 800
			var gf_pred: Callable = func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_def(d, pl, zz) <= 800
			var gf_dmg := func() -> void:
				CustomDuelOps.damage(duel, opp, 800)
			var gf_des := func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, gf_pred, true, true, func(tgt: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, int(tgt["p"]), int(tgt["z"])))
			if CustomDuelOps.choose_zone(duel, p, gf_pred).is_empty():
				gf_dmg.call()
			else:
				CustomDuelOps.optional_one_of(duel, p, [
					CustomDuelOps.lang_text("إنزال 800 ضرر بالخصم؟", "¿Infligir 800 de dano al rival?", "Inflict 800 damage to your opponent?"),
					CustomDuelOps.lang_text("تدمير وحش دفاعه 800 أو أقل؟", "¿Destruir un monstruo con 800 DEF o menos?", "Destroy a monster with 800 or less DEF?")], [gf_dmg, gf_des], 0)
			return true
		2752: # Magic Reflector
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz >= 5 and zz != z and CustomDuelOps.is_face_up(d, pl, zz) and (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_continuous_spell_in_st(d, pl, zz)), true, false, func(tgt: Dictionary) -> void:
				CustomDuelOps.add_counter(duel, p, tgt["z"], "reflector", 1))
			return true
		2760: # Array of Revealing Light
			# "Declare 1 Type": the player picks the Type; the choice travels with set_zflag_net (key declared_race)
			# and CustomCardEffects.can_attack blocks monsters of that Type on the turn they were Summoned.
			var ar_title: String = CustomDuelOps.lang_text("مصفوفة الضوء الكاشف: أعلن نوع وحش", "Formacion de Luz Reveladora: declara un Tipo de monstruo", "Array of Revealing Light: declare a Monster Type")
			var ar_run := func(rid: int) -> void:
				CustomDuelOps.set_zflag_net(duel, p, z, "declared_race", rid)
			if not CustomDuelOps.ask_declare_race(duel, p, ar_title, ar_run):
				var ar_best: int = 1
				var ar_pick: Dictionary = CustomDuelOps.choose_zone(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true)
				if not ar_pick.is_empty():
					ar_best = CustomDuelOps.monster_race(duel, int(ar_pick["idx"]))
				ar_run.call(ar_best)
			return true
		2775: # Stamping Destruction
			# c81385346: any Spell/Trap on the field (not itself); the damage goes to ITS controller
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return zz >= 5 and not (pl == p and zz == z), true, true, func(tgt: Dictionary) -> void:
				var sd_p: int = int(tgt["p"])
				if CustomDuelOps.destroy_zone(duel, sd_p, int(tgt["z"])):
					CustomDuelOps.damage(duel, sd_p, 500))
			return true
		2786: # The Warrior Returning Alive
			var wi = _find_race_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, 15)
			if wi >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, wi)
			return true
		2788: # Spiritual Energy Settle Machine
			return true
		2789: # The Secret of the Bandit
			# Either side's face-up monster is a legal target, and the designation lives on the SELECTED monster's own
			# zone: the write used to go to the activator's side, so a target on the opponent's field put the flag on a
			# zone its monster is not in and the clause could never fire. bandit_owner carries the activator, because the
			# clause triggers on damage to the activator's opponent, not on damage to whoever was hit.
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false, func(tgt: Dictionary) -> void:
				CustomDuelOps.set_zflag_net(duel, int(tgt["p"]), int(tgt["z"]), "bandit_discard_turn", t)
				CustomDuelOps.set_zflag_net(duel, int(tgt["p"]), int(tgt["z"]), "bandit_owner", p))
			return true
		2793: # Book of Life
			var zi = _find_race_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, 2)
			if zi >= 0:
				CustomDuelOps.pick_pile_then(duel, p, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 2, true, func(zpick: int) -> void:
					CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true, func(bi: int) -> void:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, zpick, p)
						CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, bi)))
			else:
				CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true, func(bi: int) -> void:
					CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, bi))
			return true
		2804: # Call of the Mummy
			if loc == CustomDuelOps.LOC_FIELD_ST and CustomDuelOps.can_opt(duel, p, 2804, z) and CustomDuelOps.count_monsters(duel, p, false) == 0:
				var zi = _find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 2)
				if zi >= 0:
					CustomDuelOps.mark_opt(duel, p, 2804, z)
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, zi, p)
			return true
		2806: # Reversal Quiz
			CustomDuelOps.discard_hand_n(duel, p)
			for zz in 11:
				if zz != z and CustomDuelOps.zone_idx(duel, p, zz) != 0:
					CustomDuelOps.send_zone_to_gy(duel, p, zz)
			# c05990062: the player CALLS the type of the top card (0 Monster, 1 Spell, 2 Trap); right = exchange LP
			var rq_run := func(called: int) -> void:
				var dn = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK)
				if dn > 0:
					var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, 0)
					var actual: int = 0 if CustomDuelOps.is_monster(duel, idx) else (1 if CustomDuelOps.is_spell(duel, idx) else 2)
					if actual == called:
						var lp0 = CustomDuelOps.get_lp(duel, p)
						var lp1 = CustomDuelOps.get_lp(duel, opp)
						CustomDuelOps.set_lp(duel, p, lp1)
						CustomDuelOps.set_lp(duel, opp, lp0)
			var rq_labels: Array = [CustomDuelOps.lang_text("وحش", "Monstruo", "Monster"), CustomDuelOps.lang_text("سحر", "Magia", "Spell"), CustomDuelOps.lang_text("فخ", "Trampa", "Trap")]
			if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("اختر نوع البطاقة العلوية", "Declara el tipo de la carta superior", "Call the type of the top card"), rq_labels, [0, 1, 2], rq_run):
				rq_run.call(0)
			return true
		2808: # Hieroglyph Lithograph
			if CustomDuelOps.pay_lp(duel, p, 1000):
				CustomDuelOps.set_pflag_net(duel, p, "hand_limit_7", true)
			return true
		2809: # Different Dimension Capsule
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(_d, _idx, _i): return true, true, func(di: int) -> void:
				var bidx = CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_DECK, di)
				CustomDuelOps.set_zflag_net(duel, p, z, "capsule_card_id", CustomDuelOps.raw_id(duel, bidx))
				CustomDuelOps.schedule_delayed(duel, t + 4, CustomDuelOps.PHASE_SP, p, 2809, "capsule_resolve", {"p": p, "z": z, "card_id": CustomDuelOps.raw_id(duel, bidx)}))
			return true
		2810: # Card Shuffle
			if loc == CustomDuelOps.LOC_FIELD_ST and CustomDuelOps.can_opt(duel, p, 2810, z) and CustomDuelOps.pay_lp(duel, p, 300):
				CustomDuelOps.mark_opt(duel, p, 2810, z)
				# c12183332: shuffle EITHER your or your opponent's Deck
				var cs_own := func() -> void:
					CustomDuelOps.shuffle_deck(duel, p)
				var cs_opp := func() -> void:
					CustomDuelOps.shuffle_deck(duel, opp)
				CustomDuelOps.optional_one_of(duel, p, [
					CustomDuelOps.lang_text("خلط دك الخاص بك؟", "¿Barajar tu Deck?", "Shuffle your Deck?"),
					CustomDuelOps.lang_text("خلط دك الخصم؟", "¿Barajar el Deck del rival?", "Shuffle your opponent's Deck?")], [cs_own, cs_opp], 0)
			return true
		3983: # One Day of Peace
			CustomDuelOps.draw(duel, p & 1, 1)
			CustomDuelOps.draw(duel, 1 - (p & 1), 1)
			CustomDuelOps.odop_begin(duel)
			return true
		4019: # Allure of Darkness: "Draw 2 cards, then banish 1 DARK monster from your hand, or, if you do not
			# have any in your hand, send your entire hand to the GY." The DARK monster is CHOSEN when the hand holds
			# one; the whole-hand branch is the print's "or, if you do not have any", read after the draws, not before
			# them. Both moves are sends, not discards: move_pile_card, never discard_hand_slot.
			CustomDuelOps.draw(duel, p & 1, 2)
			var ad_flt := func(d, idx, _s): return idx != 0 and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == 2
			if CustomDuelOps.choose_pile_card(duel, p & 1, CustomDuelOps.LOC_HAND, ad_flt, true) >= 0:
				CustomDuelOps.choose_pile_then(duel, p & 1, CustomDuelOps.LOC_HAND, ad_flt, true, func(ad_i: int) -> void:
					CustomDuelOps.banish_from_pile(duel, p & 1, CustomDuelOps.LOC_HAND, ad_i))
			else:
				while CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_HAND) > 0:
					CustomDuelOps.move_pile_card(duel, p & 1, CustomDuelOps.LOC_HAND, 0, p & 1, CustomDuelOps.LOC_GRAVE)
			return true
		2830: # Book of Taiyou
			var taiyou_run := func(tgt) -> void:
				CustomDuelOps.change_position(duel, int(tgt["p"]), int(tgt["z"]), 0, 1)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and not CustomDuelOps.is_face_up(d, pl, zz), true, false, taiyou_run)
			return true
		2831: # Question
			# c38723936: lowest-placed MONSTER in the GY; the OPPONENT calls its name: right = banish, wrong = Special Summon
			var q_i: int = -1
			for q_k in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, q_k)):
					q_i = q_k
					break
			if q_i >= 0:
				var q_id: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, q_i))
				var q_cb := func(decl: int) -> void:
					if decl > 0 and decl == q_id:
						CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, q_i)
					else:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, q_i, p)
				if not CustomDuelOps.ask_declare(duel, opp, CustomDuelOps.lang_text("السؤال: سمِّ الوحش", "Pregunta: nombra el monstruo", "Question: call the monster's name"), "name", q_cb):
					q_cb.call(-1)
			return true
		2838: # Mirage of Nightmare
			return true
		2845: # Dark Snake Syndrome
			CustomDuelOps.set_zflag_net(duel, p, z, "snake_dmg", 200)
			return true
		2853: # Reasoning (c58577036): the OPPONENT declares the Level (1-12)
			var rs_run := func(opp_guess: int) -> void:
				# Excavate from the TOP (pile index 0) and send without shuffling: send_from_deck_to_gy shuffled the Deck after
				# every card and the old loop started at the bottom index.
				while CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0:
					var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, 0)
					if CustomDuelOps.is_monster(duel, idx) and not CustomDuelOps.is_extra_deck_monster(duel, idx):
						if CustomDuelOps.monster_level(duel, idx) == opp_guess or CustomDuelOps.free_monster_zone(duel, p) < 0:
							CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, 0, p, CustomDuelOps.LOC_GRAVE)
						else:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, 0, p)
						break
					else:
						CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, 0, p, CustomDuelOps.LOC_GRAVE)
			var rs_labels: Array = []
			var rs_tokens: Array = []
			for rs_l in range(1, 13):
				rs_labels.append("%d" % rs_l)
				rs_tokens.append(rs_l)
			if not CustomDuelOps.ask_pick(duel, opp, CustomDuelOps.lang_text("اعلن مستوى وحش", "Declara un Nivel", "Declare a monster Level"), rs_labels, rs_tokens, rs_run):
				rs_run.call(4)
			return true
		2862: # Royal Tribute
			for pl in [p, opp]:
				var i = CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND) - 1
				while i >= 0:
					if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_HAND, i)):
						CustomDuelOps.discard_hand_slot(duel, pl, i)
					i -= 1
			return true
		2863: # Terraforming
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 2, true, func(fi: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, fi))
			return true
		2868: # Pyramid Energy
			var pe_atk := func() -> void:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz):
						CustomDuelOps.add_stat_mod(duel, p, zz, 200, 0, true)
			var pe_def := func() -> void:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz):
						CustomDuelOps.add_stat_mod(duel, p, zz, 0, 500, true)
			CustomDuelOps.optional_one_of(duel, p, [
				CustomDuelOps.lang_text("زيادة هجوم كل وحوشك +200؟", "¿+200 ATK a todos tus monstruos?", "+200 ATK to all your face-up monsters?"),
				CustomDuelOps.lang_text("زيادة دفاع كل وحوشك +500؟", "¿+500 DEF a todos tus monstruos?", "+500 DEF to all your face-up monsters?")], [pe_atk, pe_def], 0)
			return true
		2872: # Secret Pass to the Treasures
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_atk(d, pl, zz) <= 1000, true, false, func(tgt: Dictionary) -> void:
				CustomDuelOps.set_zflag_net(duel, p, int(tgt["z"]), "direct_atk_turn", t))
			return true
		2873: # Dark Designator
			# c78053598: declare a monster name; the opponent picks that card from their Deck into their hand
			var dd_name_cb := func(decl: int) -> void:
				if decl > 0:
					CustomDuelOps.pick_pile_then(duel, opp, opp, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx) and CustomDuelOps.raw_id(d, idx) == decl, true, func(mi: int) -> void:
						CustomDuelOps.add_from_pile_to_hand(duel, opp, CustomDuelOps.LOC_DECK, mi))
				else:
					var mi2: int = CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx), false)
					if mi2 >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, opp, CustomDuelOps.LOC_DECK, mi2)
			if not CustomDuelOps.ask_declare(duel, p, CustomDuelOps.lang_text("المحدد المظلم: أعلن اسم وحش", "Designador Oscuro: declara el nombre de un monstruo", "Dark Designator: declare a monster name"), "name", dd_name_cb):
				dd_name_cb.call(-1)
			return true
		2892: # Tribute Doll
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(sac: Dictionary) -> void:
				if CustomDuelOps.tribute_zone(duel, p, sac["z"]):
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) == 7, true, func(hi: int) -> void:
						var mz = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p)
						if mz >= 0:
							CustomDuelOps.set_zflag_net(duel, p, mz, "cannot_attack_turn", t)))
			return true
		2893: # Emblem of Dragon Destroyer
			var bi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.NATIVE_BUSTER_BLADER)
			if bi >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, bi)
			elif not CustomDuelOps.is_necrovalley_active(duel):
				bi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, CustomDuelOps.NATIVE_BUSTER_BLADER)
				if bi >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, bi)
			return true
		2896: # Gather Your Mind
			CustomDuelOps.mark_hopt(duel, p, 2896)
			var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2896)
			if gi >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, gi)
			return true
		2901: # Poison of the Old Man
			# "Activate 1 of these effects": the player picks. Without a screen (CPU, replay) the old rule: heal when low on LP.
			var po_heal := func() -> void:
				CustomDuelOps.heal(duel, p, 1200)
			var po_hit := func() -> void:
				CustomDuelOps.damage(duel, opp, 800)
			CustomDuelOps.optional_one_of(duel, p, [
				CustomDuelOps.lang_text("اكسب 1200 نقطة حياة؟", "¿Ganar 1200 Puntos de Vida?", "Gain 1200 LP?"),
				CustomDuelOps.lang_text("ألحق 800 ضرر بالخصم؟", "¿Infligir 800 de dano al rival?", "Inflict 800 damage to your opponent?")], [po_heal, po_hit], 0 if CustomDuelOps.get_lp(duel, p) <= 2000 else 1)
			return true
		2902: # Combination Attack: a monster that attacked this turn and is equipped with a Union; the Union becomes a face-up Attack or Defense monster; the equipped monster may attack again
			var ca_cands := _combo_attack_candidates(duel, p)
			if ca_cands.is_empty() or CustomDuelOps.free_monster_zone(duel, p) < 0:
				return true
			var ca_run := func(cand: Dictionary, def_pos: bool) -> void:
				var eq_z := int(cand["eq_z"])
				if CustomDuelOps.zone_idx(duel, p, eq_z) == 0 or CustomDuelOps.free_monster_zone(duel, p) < 0:
					return
				var mz = CustomDuelOps.activate_trap_as_monster(duel, p, eq_z, CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, eq_z)), CustomDuelOps.base_def(duel, CustomDuelOps.zone_idx(duel, p, eq_z)), 15, 0, 4, def_pos)
				if mz >= 0:
					CustomDuelOps.state(duel)["trap_monsters"].erase("%d:%d" % [p, mz])
				CustomDuelOps.clear_attacked(duel, p, int(cand["tz"]))
			var ca_pos := func(cand: Dictionary) -> void:
				var ca_title: String = CustomDuelOps.lang_text("اختر وضعية وحش التركيب", "Elige la posicion del monstruo Union", "Choose the Union monster's position")
				var ca_labels: Array = [CustomDuelOps.lang_text("وضعية الهجوم", "Posicion de Ataque", "Attack Position"), CustomDuelOps.lang_text("وضعية الدفاع", "Posicion de Defensa", "Defense Position")]
				if not CustomDuelOps.ask_pick(duel, p, ca_title, ca_labels, [0, 1], func(v: int) -> void: ca_run.call(cand, int(v) == 1)):
					ca_run.call(cand, false)
			# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): one equipped Union monster that attacked this turn is still a question.
			var ca_labels2: Array = []
			var ca_tokens: Array = []
			for ci in ca_cands.size():
				var cz := int((ca_cands[ci] as Dictionary)["tz"])
				ca_labels2.append(CustomDuelOps.display_name(duel, CustomDuelOps.zone_id(duel, p, cz)) + " / " + CustomDuelOps.display_name(duel, CustomDuelOps.zone_id(duel, p, int((ca_cands[ci] as Dictionary)["eq_z"]))))
				ca_tokens.append(ci)
			var ca_t2: String = CustomDuelOps.lang_text("اختر وحشا هاجم هذا الدور ومجهزا بوحش تركيب", "Elige un monstruo que ataco este turno y lleva un Union", "Choose a monster that attacked this turn and is equipped with a Union")
			if not CustomDuelOps.ask_pick(duel, p, ca_t2, ca_labels2, ca_tokens, func(v: int) -> void: ca_pos.call(ca_cands[int(v)])):
				ca_pos.call(ca_cands[0])
			return true
		2904, 3018, 3047, 3053, 3083, 3611: # Ritual Spells (also synced natively via sync_ritual_table)
			_resolve_ritual_spell(duel, p, cid)
			return true
		2918: # Double Spell: discard 1 Spell (the player picks which), then use a Spell from the opponent's GY
			# placed on your own field; it resolves from there and then goes to your GY.
			# Reads both keys, because neither engine writes either on the route this can see: a hand Spell
			# resolves through the chain-entry arm (duel_port_f.gd:1652 / joey_port_w.gd:648) whose ctx comes from
			# build_core_ctx/build_joey_ctx and carries a `hand` FLAG, not a slot. Guard hygiene, not a measured fix.
			var own_slot: int = int(ctx.get("hand_slot", ctx.get("pile_i", -1))) if loc == CustomDuelOps.LOC_HAND else -1
			var ds_spells: Array = CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx))
			var ds_hand: Array = []
			for hi in ds_spells:
				if hi != own_slot:
					ds_hand.append(hi)
			var ds_gy: Array = CustomDuelOps.matching_pile_indices(duel, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx))
			var ds_use := func(gi: int) -> void:
				var g_cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gi))
				var rz: int = CustomDuelOps.set_st_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, gi, p, true)
				if rz < 0:
					return
				if handles(g_cid):
					resolve(duel, p, g_cid, CustomDuelOps.LOC_FIELD_ST, rz, ctx)
				# The copied Spell resolved from your field, so it goes to your GY afterwards.
				if CustomDuelOps.zone_id(duel, p, rz) == g_cid:
					CustomDuelOps.send_zone_to_gy(duel, p, rz)
				# The borrowed Spell still BELONGS to the opponent, so send_zone_to_gy files it in THEIR Graveyard:
				# the engine files a card by its owner. It resolved as our card, so it has to end up in ours. Without
				# this the target simply reappeared in the opponent's GY and Double Spell looked like it took nothing.
				var ds_gy_n: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE)
				if ds_gy_n > 0 and CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, ds_gy_n - 1)) == g_cid:
					CustomDuelOps.move_pile_card(duel, opp, CustomDuelOps.LOC_GRAVE, ds_gy_n - 1, p, CustomDuelOps.LOC_GRAVE)
			# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): ONE Spell in the opponent's GY is still a question, and ONE Spell in hand to discard is
			# too (see the ds_hand block below). Both used to resolve with no window.
			var ds_pick := func() -> void:
				var labels: Array = []
				for gi in ds_gy:
					labels.append(CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gi))))
				var title: String = CustomDuelOps.lang_text("اختر بطاقة سحر من مقبرة الخصم", "Elige una Magia del Cementerio del rival", "Choose a Spell from the opponent's GY")
				if not CustomDuelOps.ask_pick(duel, p, title, labels, ds_gy, func(gi: int) -> void: ds_use.call(gi)):
					ds_use.call(ds_gy[0])
			if not ds_hand.is_empty() and not ds_gy.is_empty():
				var dlabels: Array = []
				for hi in ds_hand:
					dlabels.append(CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi))))
				var dtitle: String = CustomDuelOps.lang_text("اختر بطاقة سحر لتتخلص منها", "Elige la Magia que descartar", "Choose the Spell to discard")
				if not CustomDuelOps.ask_pick(duel, p, dtitle, dlabels, ds_hand, func(hi: int) -> void:
						CustomDuelOps.discard_hand_slot(duel, p, hi)
						ds_pick.call()):
					CustomDuelOps.discard_hand_slot(duel, p, ds_hand[0])
					ds_pick.call()
			return true
		2921: # Mega Ton Magical Cannon
			if CustomDuelOps.remove_spell_counters(duel, p, 10):
				for zz in 11:
					if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
						CustomDuelOps.destroy_zone(duel, opp, zz)
			return true
		2926: # Jar Robber
			CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			CustomDuelOps.draw_replicated(duel, p, 1)
			return true
		2928: # Ante (c34236961): each player picks 1 card from their own hand
			var an_fin := func(i0: int, i1: int) -> void:
				if i0 < 0 or i1 < 0:
					return
				var lv0 = CustomDuelOps.monster_level(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i0)) if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i0)) else 0
				var lv1 = CustomDuelOps.monster_level(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_HAND, i1)) if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_HAND, i1)) else 0
				if lv0 < lv1:
					CustomDuelOps.discard_hand_slot(duel, p, i0)
					CustomDuelOps.damage(duel, p, 1000)
				elif lv1 < lv0:
					CustomDuelOps.discard_hand_slot(duel, opp, i1)
					CustomDuelOps.damage(duel, opp, 1000)
			var an_title: String = CustomDuelOps.lang_text("اختر بطاقة من يدك", "Elige una carta de tu mano", "Choose a card from your hand")
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0:
				var an_first := func(a0: int) -> void:
					var an_second := func(a1: int) -> void:
						an_fin.call(a0, a1)
					CustomDuelOps.pick_pile_then(duel, opp, opp, CustomDuelOps.LOC_HAND, func(_d, _idx, _i): return true, false, an_second, an_title)
				CustomDuelOps.pick_pile_then(duel, p, p, CustomDuelOps.LOC_HAND, func(_d, _idx, _i): return true, false, an_first, an_title)
			return true
		2929: # Mass Driver
			if loc == CustomDuelOps.LOC_FIELD_ST:
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(sac: Dictionary) -> void:
					if CustomDuelOps.tribute_zone(duel, p, sac["z"]):
						CustomDuelOps.damage(duel, opp, 400))
			return true
		2934: # Frontline Base
			if loc == CustomDuelOps.LOC_FIELD_ST and CustomDuelOps.can_opt(duel, p, 2934, z):
				var ui = _find_union_in_hand_lv4(duel, p)
				if ui >= 0:
					CustomDuelOps.mark_opt(duel, p, 2934, z)
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, ui, p)
			return true
		2948: # Senri Eye
			return true
		2958: # My Body as a Shield
			if CustomDuelOps.pay_lp(duel, p, 1500):
				CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_link", 0)), true)
			return true
		2961: # Dark Core
			# The cost window must not OFFER the activating spell (a card cannot pay its own cost, D. D. Designator).
			# The gate already subtracts the card when it is activated from the hand; this is the window.
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
						CustomDuelOps.banish_zone(duel, tgt["p"], tgt["z"])), 1, false, 2961)
			return true
		2963: # Autonomous Action Unit
			if CustomDuelOps.pay_lp(duel, p, 1500):
				CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true, func(gi: int) -> void:
					var mz = CustomDuelOps.special_summon_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, gi, p, true, false)
					if mz >= 0:
						CustomDuelOps.link_equip(duel, p, z, p, mz))
			return true
		2972: # Amazoness Spellcaster
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.AMAZONESS_IDS, false, false, func(my_t: Dictionary) -> void:
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(op_t: Dictionary) -> void:
					# "Switch the ORIGINAL ATK": base ATK, not the current (buffed/debuffed) ATK.
					var a0 = CustomDuelOps.base_atk(duel, my_t["idx"])
					var a1 = CustomDuelOps.base_atk(duel, op_t["idx"])
					CustomDuelOps.set_stat_val(duel, p, my_t["z"], a1, -1, true)
					CustomDuelOps.set_stat_val(duel, opp, op_t["z"], a0, -1, true)))
			return true
		2977: # Diffusion Wave-Motion
			if CustomDuelOps.pay_lp(duel, p, 1000):
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 18 and CustomDuelOps.monster_level(d, idx) >= 7, true, false, func(tgt: Dictionary) -> void:
					CustomDuelOps.net_set_zflag(duel, p, tgt["z"], CustomDuelOps.ZF_ATTACK_ALL, t)
					CustomDuelOps.net_set_pflag(duel, p, CustomDuelOps.PF_ONLY_ATTACKER, t, int(tgt["z"])))
			return true
		2984: # Spellbook Organization: look at the top 3 cards of your Deck, return them to the top in any order
			var so_n: int = mini(3, CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK))
			if so_n < 2:
				return true
			var so_ids: Array = []
			for so_k in so_n:
				so_ids.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, so_k)))
			var so_order: Array = []
			var so_rem: Array = range(so_n)
			var so_step: Array = [null]
			so_step[0] = func() -> void:
				if so_rem.size() == 1:
					so_order.append(so_rem[0])
					so_rem.clear()
				if so_rem.is_empty():
					# put them back: last card of the order first, each one moved to the top of the Deck
					for so_j in range(so_n - 1, -1, -1):
						var so_m: int = so_n - 1 - so_j
						var so_want: int = int(so_ids[int(so_order[so_j])])
						for so_i in range(so_m, so_n):
							if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, so_i)) == so_want:
								CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, so_i, p, CustomDuelOps.LOC_DECK, false)
								break
					return
				var so_labels: Array = []
				for so_r in so_rem:
					so_labels.append(CustomDuelOps.display_name(duel, int(so_ids[int(so_r)])))
				var so_title: String = CustomDuelOps.lang_text("اختر البطاقة العلوية" if so_order.is_empty() else "اختر البطاقة التالية", "Elige la carta de arriba" if so_order.is_empty() else "Elige la siguiente carta", "Choose the top card" if so_order.is_empty() else "Choose the next card")
				var so_pick := func(tok) -> void:
					so_order.append(int(tok))
					so_rem.erase(int(tok))
					(so_step[0] as Callable).call()
				if not CustomDuelOps.ask_pick(duel, p, so_title, so_labels, so_rem.duplicate(), so_pick):
					so_order.append_array(so_rem)
					so_rem.clear()
					(so_step[0] as Callable).call()
			(so_step[0] as Callable).call()
			return true
		2988: # A Deal with Dark Ruler
			var bi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3070)
			var bloc = CustomDuelOps.LOC_HAND
			if bi < 0:
				bi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3070)
				bloc = CustomDuelOps.LOC_DECK
			if bi >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, bloc, bi, p)
			return true
		3003: # Dragged Down into the Grave (c16435215): each player chooses 1 card from the OTHER player's hand
			var dd_title: String = CustomDuelOps.lang_text("اختر بطاقة من يد الخصم", "Elige una carta de la mano del rival", "Choose a card from the opponent's hand")
			var dd_fin := func(r0: int, r1: int) -> void:
				if r0 >= 0:
					CustomDuelOps.discard_hand_slot(duel, opp, r0)
				if r1 >= 0:
					CustomDuelOps.discard_hand_slot(duel, p, r1)
				CustomDuelOps.draw_replicated(duel, p, 1)
				CustomDuelOps.draw_replicated(duel, opp, 1)
			var dd_second := func(r0: int) -> void:
				if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
					var dd_pick_r1 := func(r1: int) -> void:
						dd_fin.call(r0, r1)
					CustomDuelOps.pick_pile_then(duel, opp, p, CustomDuelOps.LOC_HAND, func(_d, _idx, _i): return true, false, dd_pick_r1, dd_title)
				else:
					dd_fin.call(r0, -1)
			if CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_HAND, func(_d, _idx, _i): return true, true, dd_second, dd_title)
			else:
				dd_second.call(-1)
			return true
		3005: # Fairy of the Spring
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 3, true, func(ei: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, ei))
			return true
		3009: # Archfiend's Oath
			if loc == CustomDuelOps.LOC_FIELD_ST and CustomDuelOps.can_opt(duel, p, 3009, z) and CustomDuelOps.pay_lp(duel, p, 500):
				CustomDuelOps.mark_opt(duel, p, 3009, z)
				var oath_cb := func(decl: int) -> void:
					var dn = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK)
					if dn <= 0:
						return
					if decl < 0:
						decl = CustomDuelOps.auto_declare_deck(duel, p)
					var top_i: int = 0 # top of the Deck is pile index 0
					if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, top_i)) == decl:
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, top_i)
					else:
						CustomDuelOps.send_from_deck_to_gy(duel, p, top_i)
				if not CustomDuelOps.ask_declare(duel, p, CustomDuelOps.lang_text("حِلف آرشفِند: أعلن اسم بطاقة", "Juramento de Archidemonio: declara el nombre de una carta", "Archfiend's Oath: declare a card name"), "name", oath_cb):
					oath_cb.call(-1)
			return true
		3010: # Cost Down
			# The cost window must not OFFER the activating spell: a card cannot pay its own cost (D. D. Designator), and
			# before this the window named Cost Down itself. The gate already subtracts the card; this is the window.
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					CustomDuelOps.net_set_pflag(duel, p, CustomDuelOps.PF_COST_DOWN, t), 1, false, 3010)
			return true
		3013: # Spell Reproduction: the player chooses the 2 Spells to send, then the Spell in the GY
			# ONE FILTER PER PILE, each carrying an index derived for the pile it is about to read. The hand slot
			# names the activating copy among the hand's candidates and means nothing in the grave: reusing it there
			# dropped whichever GY card happened to sit at that number (measured: grave [1547] with the activator at
			# hand slot 0 offered [1003, 2984] and lost 1547). The grave filter gets the activator's position IN THE
			# GRAVE by id lookup - the shape monsters_2:1015/:1273 and horus:156 already use.
			var sr_hand: int = int(ctx.get("pile_i", -1)) if loc == CustomDuelOps.LOC_HAND else -1
			var sr_hflt := func(d, idx, i) -> bool: return i != sr_hand and CustomDuelOps.is_spell(d, idx)
			_pick_n_piles(duel, p, CustomDuelOps.LOC_HAND, sr_hflt, 2, func(picked: Array) -> void:
				if picked.size() < 2:
					return
				var sr_sl: Array = []
				for sr_pk in picked:
					sr_sl.append(int(sr_pk[0]))
				sr_sl.sort()
				sr_sl.reverse()
				for sr_i in sr_sl:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, int(sr_i), p, CustomDuelOps.LOC_GRAVE)
				# Derived here, at the call site and after the cost has moved, not inside the filter: the grave
				# changed when the two discards landed, and the filter is not the place that decides what a position
				# means. Only when the activation itself came from the grave: from anywhere else the activator is not
				# a GY candidate, and a second copy of it sitting there is a legal target.
				var sr_gy: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid) if loc == CustomDuelOps.LOC_GRAVE else -1
				var sr_gflt := func(d, idx, i) -> bool: return i != sr_gy and CustomDuelOps.is_spell(d, idx)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, sr_gflt, true, func(si: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, si)))
			return true
		3017: # Falling Down
			# "Equip this card to it. Take control of it." needs the Equip on the field when the link resolves: an activation whose
			# Equip already left (destroyed on placement with no Archfiend) takes nothing and links nothing.
			if loc == CustomDuelOps.LOC_FIELD_ST and CustomDuelOps.zone_id(duel, p, z) != 3017:
				return true
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(tgt: Dictionary) -> void:
				var tz: int = CustomDuelOps.change_control(duel, opp, int(tgt["z"]), p, false)
				if tz >= 0:
					CustomDuelOps.link_equip(duel, p, z, p, tz))
			return true
		3994: # Earthbound Prison. The activation itself has nothing to resolve until the targeting clause lands: the
			# extra Normal Summon is a continuous permission (see on_continuous_enforce), and the "when activated" target
			# and the destruction clause are the two NAMED GAPS the can_activate arm records. Returning true says the
			# activation was handled, which it was - placing a Field Spell is the engine's own job.
			return true
		3043: # Different Dimension Gate
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(t0: Dictionary) -> void:
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(t1: Dictionary) -> void:
					var ddg_c0: int = CustomDuelOps.raw_id(duel, t0["idx"]) * 2 + (0 if CustomDuelOps.is_atk_pos(duel, p, int(t0["z"])) else 1)
					var ddg_c1: int = CustomDuelOps.raw_id(duel, t1["idx"]) * 2 + (0 if CustomDuelOps.is_atk_pos(duel, opp, int(t1["z"])) else 1)
					CustomDuelOps.set_zflag_net(duel, p, z, "ddg_0", ddg_c0)
					CustomDuelOps.set_zflag_net(duel, p, z, "ddg_1", ddg_c1)
					CustomDuelOps.banish_zone(duel, p, t0["z"])
					CustomDuelOps.banish_zone(duel, opp, t1["z"])))
			return true
		3045: # Token Thanksgiving
			var destroyed = 0
			for pl in 2:
				for zz in 5:
					var rid = CustomDuelOps.zone_id(duel, pl, zz)
					if rid >= 0x780 and rid < 2000 and CustomDuelOps.destroy_zone(duel, pl, zz):
						destroyed += 1
			if destroyed > 0:
				CustomDuelOps.heal(duel, p, destroyed * 800)
			return true
		3050: # Mustering of the Dark Scorpions
			for sc_id in [2836, 2894, 3032, 3049, 3061]:
				if CustomDuelOps.free_monster_zone(duel, p) < 0:
					break
				var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, sc_id)
				if hi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p)
			return true
		3055: # Checkmate
			var tk = CustomDuelOps.find_zone_of_id(duel, p, 3023, true)
			if tk >= 0:
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ARCHFIEND_IDS and CustomDuelOps.raw_id(d, idx) != 3023, false, false, func(sac: Dictionary) -> void:
					if CustomDuelOps.tribute_zone(duel, p, sac["z"]):
						CustomDuelOps.net_set_zflag(duel, p, tk, CustomDuelOps.ZF_DIRECT_ATK, t))
			return true
		3080: # Final Countdown
			if CustomDuelOps.pay_lp(duel, p, 2000):
				CustomDuelOps.schedule_delayed(duel, t + 19, CustomDuelOps.PHASE_EP, p, 3080, "final_countdown_win", {"winner": p})
			return true
		3181: # Ojama Match
			return CustomOjama.resolve(duel, p, loc, z, ctx)
		3254: # Ojama Country (face-up, once per turn)
			return CustomOjama.country_resolve(duel, p, z)
		3506: # Legend of Heart
			return CustomLegendary.loh_resolve(duel, p, loc, z, ctx)
		3095: # Ojama Delta Hurricane!!
			for zz in 11:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
					CustomDuelOps.destroy_zone(duel, opp, zz)
			return true
		1068: # Snatch Steal (base id): take the monster and hold it as an equip in my own S/T zone
			_equip_from_opponent(duel, p, 1068, false, z)
			return true
		1046: # Germ Infection (base id): "Can be equipped to a NON-MACHINE monster on your opponent's field. The
			# equipped monster loses 300 ATK during each of your opponent's Standby Phases."
			# THE MONSTER DOES NOT MOVE. The shared _equip_from_opponent below relocates it into the activator's own
			# S/T zone - the shape the cards that TAKE a monster need - and every ATK reader in this engine is
			# monster-zone only (custom_duel_ops.gd eff_atk returns 0 for z >= 5 before it reads anything), so the
			# standby -300 was written into perm_atk on a zone nothing reads and the card was inert: code-complete
			# and invisible. Equip in place instead, the shape Blast with Chain uses at
			# custom_effects_traps.gd:1154: the card links to the monster and the monster stays where it is.
			_equip_in_place(duel, p, 1046, true)
			return true
		3110: # Ultra Evolution Pill
			if _find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 9) >= 0:
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.monster_race(d, idx) == 20, false, false, func(sac: Dictionary) -> void:
					var di: int = _find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 9)
					if di >= 0 and CustomDuelOps.tribute_zone(duel, p, sac["z"]):
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, di, p))
			return true
		3111: # Multiplication of Ants
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.monster_race(d, idx) == 10, false, false, func(sac: Dictionary) -> void:
				if CustomDuelOps.tribute_zone(duel, p, sac["z"]):
					var ma_mark := func(tz: int) -> void:
						if tz >= 0:
							CustomDuelOps.set_zflag_net(duel, p, tz, "cannot_tribute", true)
					ma_mark.call(CustomDuelOps.spawn_token(duel, p, 0, false, 500, 1200))
					# the second Token waits until the first is on the field, so it takes a different zone
					CustomDuelOps.after_queue(duel, func() -> void:
						ma_mark.call(CustomDuelOps.spawn_token(duel, p, 0, false, 500, 1200))))
			return true
		3114: # Primal Seed
			CustomDuelOps.pick_pile_then(duel, p, p, CustomDuelOps.LOC_BANISH, func(_d, _idx, _i): return true, true, func(bi: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_BANISH, bi)
				CustomDuelOps.pick_pile_then(duel, p, p, CustomDuelOps.LOC_BANISH, func(_d, _idx, _i): return true, true, func(bi2: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_BANISH, bi2)))
			return true
		3117: # D.D. Designator
			var dd_cb := func(decl: int) -> void:
				var hc: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
				# -2 is this effect's own "could not ask" value: the fallback below at
				# custom_effects_spells.gd:2417 passes it when ask_declare returns false (CPU, network peer,
				# replay, no screen, headless). It is NOT -1, which ask_declare passes when the player closes
				# the picker without choosing (custom_duel_ops.gd:5616-5623), so only -2 takes the automatic hit.
				if decl == -2 and hc > 0:
					decl = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_HAND, 0))
				var found := -1
				for hi in hc:
					if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_HAND, hi)) == decl:
						found = hi
						break
				if found >= 0:
					CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_HAND, found)
				else:
					var own: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
					if own > 0:
						var ri: int = (CustomDuelOps.custom_rand(duel) % own) if duel.rng != null else 0
						CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_HAND, ri)
			if not CustomDuelOps.ask_declare(duel, p, CustomDuelOps.lang_text("المحدد: أعلن اسم بطاقة", "D.D. Designador: declara el nombre de una carta", "D.D. Designator: declare a card name"), "name", dd_cb):
				dd_cb.call(-2)
			return true
		3118: # Gryphon's Feather Duster
			var destroyed = 0
			for zz in range(5, 11):
				if zz != z and CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.destroy_zone(duel, p, zz):
					destroyed += 1
			if destroyed > 0:
				CustomDuelOps.heal(duel, p, destroyed * 500)
			return true
	return false


## EQUIP TO AN OPPONENT'S MONSTER WITHOUT TAKING IT (1046 Germ Infection). The card sits in the activator's S/T
## zone and the monster stays in the OPPONENT's monster zone, so a stat change written against that monster is read
## by every reader that asks for ATK. `non_machine_only` is 1046's own clause ("a NON-MACHINE monster"); race 20 is
## Machine in this engine's race table. 1068 Snatch Steal is NOT this card and keeps _equip_from_opponent: taking
## control of the monster is what that one prints.
static func _equip_in_place(duel, p: int, cid: int, non_machine_only: bool) -> void:
	var f := func(d, pl: int, zz: int, idx: int) -> bool: return pl == 1 - p and zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, 1 - p, zz) and CustomDuelOps.is_monster(d, idx) and (not non_machine_only or CustomDuelOps.monster_race(d, idx) != 20)
	CustomDuelOps.choose_zone_then(duel, p, f, true, true, func(pick: Dictionary) -> void:
		var tz: int = int(pick["z"])
		var eq_z: int = CustomDuelOps.find_zone_of_id(duel, p, cid, true)
		if eq_z < 5:
			eq_z = CustomDuelOps.free_st_zone(duel, p)
		if eq_z < 0:
			return
		CustomDuelOps.link_equip(duel, p, eq_z, 1 - p, tz)
		CustomDuelOps.set_zflag_net(duel, p, eq_z, "equip_from_opponent", cid))


## THE EQUIP-TO-THE-OPPONENT MOVE, ONCE. 1068 Snatch Steal and 1046 Germ Infection both take a monster the OPPONENT
## controls and hold it as an equip in the activator's own S/T zone. The four steps are the ones 3683 Destiny HERO -
## Plasma already uses (custom_effects_monsters_2.gd:1857-1876): pick the opponent's monster, move that zone entry
## with the engine's own pair, replicate the move to the peer, then link the equip. `non_machine_only` is 1046's own
## clause ("a NON-MACHINE monster"); race 20 is Machine in this engine's race table.
static func _equip_from_opponent(duel, p: int, cid: int, non_machine_only: bool, from_z: int) -> void:
	var f := func(d, pl: int, zz: int, idx: int) -> bool: return pl == 1 - p and zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, 1 - p, zz) and CustomDuelOps.is_monster(d, idx) and (not non_machine_only or CustomDuelOps.monster_race(d, idx) != 20)
	CustomDuelOps.choose_zone_then(duel, p, f, true, true, func(pick: Dictionary) -> void:
		var tz: int = int(pick["z"])
		var tidx: int = CustomDuelOps.zone_idx(duel, 1 - p, tz)
		if tidx == 0:
			return
		# THE MONSTER CHANGES ROW, NOT KIND (2026-12-18): taking control of a monster leaves it a monster in a
		# MONSTER zone - the Spell is what sits in the S/T zone. This used to move the monster's own zone entry into
		# the activator's S/T zone, so the stolen monster was drawn as a Spell/Trap. The move is the SAME
		# control-transfer primitive Change of Heart uses (op 2 to the peer, controller marked, visuals synced), not
		# a second replication protocol; the return is NOT scheduled at the End Phase because an equip keeps control
		# until it leaves the field.
		var to_z: int = CustomDuelOps.change_control(duel, 1 - p, tz, p, false)
		if to_z < 0:
			return
		# THE EQUIP'S ZONE IS THE ONE THE CARD WAS ACTIVATED FROM, and the caller always knows it. This used to look
		# the card up with find_zone_of_id, which does not see the card on the joey engine: measured 2026-12-18
		# there, the link landed at zone 6 with card_id 0 while the card sat in zone 5, so the leave branch could
		# never match it and the stolen monster was never handed back. Same shape as 3043 Different Dimension Gate,
		# which links from the activation zone it was given.
		if from_z < 5 or from_z > 10:
			return
		var eq_z: int = from_z
		CustomDuelOps.link_equip(duel, p, eq_z, p, to_z)
		CustomDuelOps.set_zflag_net(duel, p, eq_z, "equip_from_opponent", cid))


static func on_standby_tick(duel, tp: int) -> void:
	for pl in 2:
		# 1068 Snatch Steal and 1046 Germ Infection, the two base ids whose equip is held in the controller's S/T zone
		# with the "equip_from_opponent" flag. Both clauses are the OPPONENT's Standby Phase, which from the card's
		# controller is pl != tp - the same reading Clock Tower Prison uses above.
		if pl != tp:
			# 1068 SNATCH STEAL HAS NO ARM HERE, BY MEASUREMENT AND BY ORDER (2026-12-28). The engine's own
			# Standby pass pays this card: duel_port_m.gd:284-287, inside f5770d0, called from f577670 state 1,
			# which the GAME reaches through the turn-state table at 0x5aa704 - state 4 -> 0x577670 -
			# dispatched by duel_port_f.gd:1017 (invoke_original), not by name. This arm used to pay the same
			# 1000 through heal(), so one physical Standby paid twice and his report was a single 2000 jump.
			# The engine pass runs BEFORE this tick in the same frame (duel.gd:517-518), and this tick fires
			# once per Standby (the whole PHASE_SP branch is inside prev_t/prev_ph), so the two cannot be the
			# same payment read twice. The registration stays: this file's IDS entry also carries
			# can_activate (:1868) and the resolve arm (:4157) that performs the control transfer.
			# MEASURED: this arm alone paid 1000 before the removal and 0 after (standby_tick, 1068 in p0's
			# S/T zone 5 with equip_from_opponent, turn_p 1, both 8000). NOT MEASURED: the engine half on a
			# dealt board - no harness act runs the engine pass after the field is placed, so the sum is
			# established by the caller read above and his own number, not by a cell.
			for ez in range(5, 11):
				if CustomDuelOps.zone_idx(duel, pl, ez) == 0:
					continue
				var eq_cid: int = int(CustomDuelOps.zflags(duel, pl, ez).get("equip_from_opponent", 0))
				if eq_cid == 1046: # "during each of your opponent's Standby Phases the equipped monster loses 300 ATK"
					# THE -300 GOES WHERE THE MONSTER IS. It used to be written on the equip card's own S/T zone (ez),
					# and no reader in this engine returns a stat for z >= 5 - the drain was real, permanent and
					# invisible. The equipped monster is the link's target and it stays in its controller's monster
					# zone, so the change is written there. A link that cannot be read writes nothing rather than
					# falling back to the S/T zone, because the S/T zone is the write that measured as inert.
					var eq_tgt: Dictionary = CustomDuelOps.get_equip_target(duel, pl, ez)
					var eq_tp: int = int(eq_tgt.get("target_p", -1))
					var eq_tz: int = int(eq_tgt.get("target_z", -1))
					if eq_tp >= 0 and eq_tp < 2 and eq_tz >= 0 and eq_tz < 5:
						CustomDuelOps.add_stat_mod(duel, eq_tp, eq_tz, -300, 0, false)
		if pl == tp: # Wave-Motion Cannon: each face-up copy counts its own Standby Phases
			for wz in range(5, 11):
				if CustomDuelOps.zone_idx(duel, pl, wz) != 0 and CustomDuelOps.is_face_up(duel, pl, wz) and CustomDuelOps.zone_id(duel, pl, wz) == 2679:
					var c := int(CustomDuelOps.zflags(duel, pl, wz).get("wmc_counters", 0)) + 1
					CustomDuelOps.set_zflag_net(duel, pl, wz, "wmc_counters", c)
		if CustomDuelOps.has_faceup_id(duel, pl, 3797) and pl != tp: # Clock Tower Prison (3797) clause 1
			# "Once per turn, during your opponent's Standby Phase: Place 1 Clock Counter on this card." The tick
			# IS the once-per-turn, and pl != tp is the opponent's Standby Phase seen from the card's controller.
			# The counter kind is "clock", the card's own named counter and not the generic "spell": the card's text
			# names it, and clause 2's predicate reads both kinds, so the choice cannot break the other clause.
			var ctp_z := CustomDuelOps.find_zone_of_id(duel, pl, 3797, true)
			if ctp_z >= 0:
				CustomDuelOps.add_counter(duel, pl, ctp_z, "clock", 1)
		if CustomDuelOps.has_faceup_id(duel, pl, 2838) and pl != tp: # Mirage of Nightmare
			var need = 4 - CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND)
			if need > 0:
				var drawn = CustomDuelOps.draw(duel, pl, need)
				CustomDuelOps.set_pflag_net(duel, pl, "mirage_discard", drawn)
		if CustomDuelOps.has_faceup_id(duel, pl, 2838) and pl == tp:
			var md := int(CustomDuelOps.pflags(duel, pl).get("mirage_discard", 0))
			if md > 0:
				CustomDuelOps.set_pflag_net(duel, pl, "mirage_discard", 0)
				CustomDuelOps.discard_random(duel, pl, md)
		if CustomDuelOps.has_faceup_id(duel, pl, 2845) and pl == tp: # Dark Snake Syndrome
			var sz = CustomDuelOps.find_zone_of_id(duel, pl, 2845, true)
			if sz >= 0:
				var dmg := int(CustomDuelOps.zflags(duel, pl, sz).get("snake_dmg", 200))
				CustomDuelOps.damage(duel, 0, dmg)
				CustomDuelOps.damage(duel, 1, dmg)
				CustomDuelOps.set_zflag_net(duel, pl, sz, "snake_dmg", mini(16000, dmg * 2))
		if CustomDuelOps.has_faceup_id(duel, pl, 2948) and pl == tp: # Senri Eye
			if CustomDuelOps.can_pay_lp(duel, pl, 100):
				var se_run := func() -> void:
					if CustomDuelOps.can_pay_lp(duel, pl, 100):
						CustomDuelOps.pay_lp(duel, pl, 100)
				CustomDuelOps.optional_text(duel, pl, CustomDuelOps.lang_text("هل تريد دفع 100 نقطة حياة للنظر في أول بطاقة من مجموعة الخصم؟", "¿Pagar 100 Puntos de Vida para mirar la carta de arriba del Deck del rival?", "Pay 100 Life Points to look at the top card of your opponent's Deck?"), se_run)
		if CustomDuelOps.has_faceup_id(duel, pl, 3017) and pl != tp: # Falling Down: su controlador recibe 800 en la Standby Phase del rival
			if not _has_archfiend_card(duel, pl):
				# "Destroy this card unless you control an Archfiend card": checked here instead of at activation
				for fd_z in range(5, 10):
					if CustomDuelOps.zone_idx(duel, pl, fd_z) != 0 and CustomDuelOps.zone_id(duel, pl, fd_z) == 3017:
						CustomDuelOps.destroy_zone(duel, pl, fd_z)
						break
			else:
				CustomDuelOps.damage(duel, pl, 800)


## 3910 Mischief of the Time Goddess, the delayed half: "At the end of your Battle Phase, if all monsters you control
## are 'Valkyrie' monsters (min. 1): Send this card to the GY, also, immediately after this effect resolves, skip to the
## start of the Battle Phase of your next turn. If you do, you cannot activate 'Mischief of the Time Goddess' until the
## end of that turn."
## WHAT THIS FUNCTION DOES: the condition, the send to the GY, and the activation lock the text pairs with the skip.
## WHAT IT DOES NOT DO, stated here rather than left to a reader: THE SKIP IS NOT IMPLEMENTED. This tree has no facility
## that moves the duel to the start of another turn's Battle Phase - the only phase primitive writes the phase inside the
## CURRENT turn (CustomDuelOps.end_battle_phase -> the engine's 0x50-0x55 command, duel_cmds.gd f402840, which touches
## bits 1-3 of 0xa133f2 and nothing else), while the turn player and the turn counter are advanced by the engine's own
## turn loop (duel_port_n.gd f578a70 hands the turn over, f576c90/f577670 start it, counter 0xa133f0). The single skip the
## engine knows is the Standby Phase skip (bit 2 of DuelMem.pl(p)+0xc, consumed by f577670), which skips a phase of the
## SAME turn. Driving the turn byte and issuing a turn-start command from an effect would be inventing that facility, and
## it has no replication path in the custom net layer (op 17 carries the counter only), so it would desync online.
## Called from custom_card_effects.gd _on_phase_tick_inner on the tick that leaves the Battle Phase.
static func on_battle_phase_end(duel, turn_p: int) -> void:
	var mb_p: int = turn_p & 1
	var mb_z: int = _mischief_zone(duel, mb_p)
	if mb_z < 0:
		return
	if not _mischief_all_valkyrie(duel, mb_p):
		return
	CustomDuelOps.send_zone_to_gy(duel, mb_p, mb_z)
	# "you cannot activate 'Mischief of the Time Goddess' until the end of that turn": "that turn" is the turn the skip
	# would have landed on, which is this player's next one - two turns away, because the opponent's turn is the one the
	# skip removes. Written as a turn NUMBER so it expires by itself. With the skip unimplemented this lock can only be
	# read, never exercised in a real duel: the trigger fires at the end of this player's Battle Phase, and without the
	# skip there is no second Battle Phase for it to refuse.
	CustomDuelOps.set_pflag_net(duel, mb_p, "mischief_lock_turn", CustomDuelOps.turn_number(duel) + 2)


static func on_end_phase(duel, tp: int) -> void:
	var t = CustomDuelOps.turn_number(duel)
	# Joker's Straight (4018) clause 2: "During the End Phase, if this card is in your GY: You can target 1 LIGHT
	# Warrior monster in your GY; shuffle it into the Deck, and if you do, add this card to your hand." Read from the
	# GY when the phase arrives rather than scheduled by the Spell's own resolution: a copy that reaches the GY later
	# still has the effect, and one that has left the GY does not. Its OWN once-per-turn flag, because the Spell
	# effect already spends mark_hopt(4018) and the printed card gives each of its effects one.
	# PHASE SCOPE (2026-12-27). The printed clause has no possessive - "During the End Phase, if this card is in your
	# GY" - so it fires in EITHER player's End Phase, and whose GY to read is the CARD OWNER's, not the turn player's.
	# This used to read tp & 1, which is the turn player, so a card in the non-turn player's GY did nothing in the
	# opponent's End Phase. Both players are read here, and the engine allows it: on_end_phase is called ONCE per End
	# Phase with the turn player (custom_card_effects.gd:1107-1111), and two arms in this same function already loop
	# both players (Ride of the Valkyries, Super Rejuvenation). A clause that prints "YOUR End Phase" must stay
	# owner-only and does not come through here - 3939 keeps its own arm.
	for js_p in 2:
		if int(CustomDuelOps.pflags(duel, js_p).get("js_gy_used_turn", -1)) != t \
				and not CustomDuelOps.net_remote_owner(duel, js_p) \
				and CustomDuelOps.find_pile_index_by_id(duel, js_p, CustomDuelOps.LOC_GRAVE, 4018) >= 0:
			var js_lw := func(d, idx, _s) -> bool:
				return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == 1 and CustomDuelOps.monster_race(d, idx) == 15
			CustomDuelOps.choose_pile_then(duel, js_p, CustomDuelOps.LOC_GRAVE, js_lw, false, func(gi: int) -> void:
				if gi < 0:
					return
				CustomDuelOps.optional_effect(duel, js_p, 4018, func() -> void:
					if CustomDuelOps.find_pile_index_by_id(duel, js_p, CustomDuelOps.LOC_GRAVE, 4018) < 0:
						return
					CustomDuelOps.move_pile_card(duel, js_p, CustomDuelOps.LOC_GRAVE, gi, js_p, CustomDuelOps.LOC_DECK)
					CustomDuelOps.shuffle_deck(duel, js_p)
					CustomDuelOps.set_pflag_net(duel, js_p, "js_gy_used_turn", CustomDuelOps.turn_number(duel))
					var si: int = CustomDuelOps.find_pile_index_by_id(duel, js_p, CustomDuelOps.LOC_GRAVE, 4018)
					if si >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, js_p, CustomDuelOps.LOC_GRAVE, si)))
	# Ride of the Valkyries (3901): "During the End Phase of the turn you activated this card, shuffle all monsters you
	# control into the Deck." The turn was written by the hand resolve; the flag is cleared here so a later End Phase
	# in the same turn does nothing. spin_zone with to_bottom=false is the shuffle-into-the-Deck path, as opposed to
	# the top insert 3209 needs.
	for rv_p in 2:
		if int(CustomDuelOps.pflags(duel, rv_p).get("ride_ep_turn", -1)) != t:
			continue
		CustomDuelOps.pflags(duel, rv_p).erase("ride_ep_turn")
		if rv_p != tp or CustomDuelOps.net_remote_owner(duel, rv_p):
			continue
		for rv_z in 5:
			if CustomDuelOps.zone_idx(duel, rv_p, rv_z) != 0:
				CustomDuelOps.spin_zone(duel, rv_p, rv_z, false)
		CustomDuelOps.shuffle_deck(duel, rv_p)
	for pl in 2:
		if int(CustomDuelOps.pflags(duel, pl).get("super_rejuv_turn", -1)) == t:
			var d_cnt := int(CustomDuelOps.pflags(duel, pl).get("dragons_discarded_turn", 0))
			# net: las fases corren en las dos maquinas; roba solo la del dueno y draw_replicated (op 0) lleva las cartas.
			if d_cnt > 0 and not CustomDuelOps.net_remote_owner(duel, pl):
				CustomDuelOps.draw_replicated(duel, pl, d_cnt)
		if CustomDuelOps.has_faceup_id(duel, pl, 2788) and pl == tp: # Spiritual Energy Settle Machine
			var sz = CustomDuelOps.find_zone_of_id(duel, pl, 2788, true)
			if sz >= 0:
				# "Discard 1 card from your hand during each of your Standby Phases. If you do not, destroy this card":
				# WHICH card is the player's choice (discard_cost asks the local human, CPU/net/replay keep the
				# automatic pick). With no card in hand there is nothing to discard and the card destroys itself.
				# NOT wired yet: the "destroy this card instead of discarding" decline.
				if CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND) <= 0:
					CustomDuelOps.destroy_zone(duel, pl, sz)
				else:
					CustomDuelOps.discard_cost(duel, pl, func() -> void: pass)


static func on_continuous_enforce(duel) -> void:
	# 3994 Earthbound Prison's mass negation is "until the end of this turn": the flag it writes is dropped here once
	# the turn number has moved, the same [p, z, turn] prune 3278 uses. The list is kept on the state, not on the card,
	# because the card is in the GY by the time this runs. A record whose zone now holds a different card is cleared
	# too: the flag lives on the ZONE, so leaving it behind would negate whatever lands there next.
	var ebp_recs: Array = CustomDuelOps.state(duel).get("eb_prison_neg", [])
	if not ebp_recs.is_empty():
		var ebp_keep: Array = []
		var ebp_turn: int = CustomDuelOps.turn_number(duel)
		for ebp_r in ebp_recs:
			if int(ebp_r[2]) == ebp_turn:
				ebp_keep.append(ebp_r)
			else:
				CustomDuelOps.set_zflag_net(duel, int(ebp_r[0]), int(ebp_r[1]), "negated", false)
		CustomDuelOps.state(duel)["eb_prison_neg"] = ebp_keep
	# Falling Down (3017, c32919136): destroyed as soon as its controller controls no Archfiend card (continuous, not only at Standby).
	for fd_pl in 2:
		if CustomDuelOps.has_faceup_id(duel, fd_pl, 3017) and not _has_archfiend_card(duel, fd_pl):
			for fd_zz in range(5, 10):
				if CustomDuelOps.zone_idx(duel, fd_pl, fd_zz) != 0 and CustomDuelOps.zone_id(duel, fd_pl, fd_zz) == 3017 and CustomDuelOps.is_face_up(duel, fd_pl, fd_zz):
					CustomDuelOps.destroy_zone(duel, fd_pl, fd_zz)
					break
	# Heart of Clear Water (2756, c64801562): destroyed whenever the equipped monster's ATK is 1300 or more (not only at equip time).
	var hcw_links: Dictionary = CustomDuelOps.state(duel).get("equip_links", {})
	for hcw_k in hcw_links.keys():
		var hcw: Dictionary = hcw_links[hcw_k]
		if int(hcw.get("card_id", 0)) != 2756:
			continue
		var hcw_parts: PackedStringArray = str(hcw_k).split(":")
		if hcw_parts.size() < 2:
			continue
		var hcw_p: int = int(hcw_parts[0]) & 1
		var hcw_z: int = int(hcw_parts[1])
		var hcw_tp: int = int(hcw.get("target_p", -1))
		var hcw_tz: int = int(hcw.get("target_z", -1))
		if hcw_tz >= 0 and hcw_tz < 5 and CustomDuelOps.zone_idx(duel, hcw_tp, hcw_tz) != 0 and CustomDuelOps.eff_atk(duel, hcw_tp, hcw_tz) >= 1300 and CustomDuelOps.zone_idx(duel, hcw_p, hcw_z) != 0:
			CustomDuelOps.destroy_zone(duel, hcw_p, hcw_z)
	# 3994 Earthbound Prison, second clause: "During your Main Phase, you can Normal Summon 1 'Earthbound' monster
	# in addition to your Normal Summon/Set. (You can only gain this effect once per turn.)" The permission IS the
	# card's presence in the Field Zone, the shape ultimate_offering_ready uses: a card that leaves takes the
	# permission with it and nothing has to be cleared. The once-per-turn is a stamped pflag, because a turn can hold
	# two Main Phases and this pass runs about 1,200 times a second - a pass with no state of its own is a grant
	# generator.
	# NAMED GAP: the grant is GENERIC. normal_summon_grants cannot say "an Earthbound monster", so this arm grants an
	# extra Normal Summon of ANY monster. The printed restriction is not enforced here rather than enforced wrongly,
	# and the cell that measures this clause summons two Earthbound monsters, so it cannot see the difference.
	for ep_p in 2:
		# zone 10 is the Field Zone: LOC_FIELD_SPELL is 10, and custom_duel_ops.gd:9044 (has_faceup_field_spell)
		# reads a Field Spell's own zone with these same three calls. The literal is used so the zone cannot be mistaken
		# for a location by the next reader.
		if CustomDuelOps.zone_idx(duel, ep_p, 10) == 0 \
				or CustomDuelOps.zone_id(duel, ep_p, 10) != 3994 \
				or not CustomDuelOps.is_face_up(duel, ep_p, 10):
			continue
		var ep_ph: int = CustomDuelOps.phase(duel)
		if CustomDuelOps.turn_player(duel) != ep_p or (ep_ph != CustomDuelOps.PHASE_M1 and ep_ph != CustomDuelOps.PHASE_M2):
			continue
		if int(CustomDuelOps.pflags(duel, ep_p).get("eb_prison_grant_turn", -1)) == CustomDuelOps.turn_number(duel):
			continue
		CustomDuelOps.set_pflag_net(duel, ep_p, "eb_prison_grant_turn", CustomDuelOps.turn_number(duel))
		CustomDuelOps.grant_normal_summon(duel, ep_p, 1)
	if CustomDuelOps.has_faceup_id(duel, 0, 2597) or CustomDuelOps.has_faceup_id(duel, 1, 2597):
		_apply_level_limit_b(duel)


## "Change all face-up Level 4 or higher monsters to Defense Position." THE REQUEST IS A TOGGLE, NOT A WRITE:
## change_position queues native 0x7f (duel_port_g.gd:486 -> f4062b0 step 2), which XORs the position bit, so asking a
## second time before the first ask has landed flips the monster BACK. This function runs on every enforce pass -
## measured 34,000 passes in 28 s, about 1,200 per second - so a pass with no state of its own is a request generator.
## The only brake used to be the 500 ms pos_pending window inside change_position, which is a rate limiter and not a
## state guard: it assumes the queued toggle lands inside 500 ms, and a card turn on a phone does not have to. With
## that window set to 0 and nothing else changed, the position never settles (17,017 commands, byte 3 -> 2 -> 2).
##
## THE GUARD IS KEYED ON THE MONSTER INSTANCE - the engine's card index in the zone (zone_idx), which is what a
## position belongs to. A monster that leaves and another that takes its zone must not inherit the claim, so the
## claims are pruned to the instances on the field at the end of every pass.
##   "requested": this rule asked for Defence and the toggle has not landed yet - asking again IS the loop.
##   "set":       the monster reads Defence under this rule's claim - nothing to do until it changes.
## A monster reading Attack while the claim says "set" was moved by something else (a card, or the CPU's own AI), so
## the claim is dropped and the rule applies exactly once more. That is what the printed text says a continuous rule
## does, and the residue is bounded by the other writer's rate instead of by this pass's frame rate.
static func _apply_level_limit_b(duel) -> void:
	for pl in 2:
		for zz in 5:
			var idx = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.monster_level(duel, idx) >= 4:
				CustomDuelOps.cont_position_request(duel, pl, zz, 1)


static func _has_faceup_monster_any(duel) -> bool:
	return CustomDuelOps.count_monsters(duel, 0, true) > 0 or CustomDuelOps.count_monsters(duel, 1, true) > 0


static func _has_facedown_monster_any(duel) -> bool:
	for pl in 2:
		for zz in 5:
			if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and not CustomDuelOps.is_face_up(duel, pl, zz):
				return true
	return false


static func _has_all_5_forbidden_in_gy(duel, p: int) -> bool:
	for fid in CustomDuelOps.FORBIDDEN_ONE_IDS:
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, fid) < 0:
			return false
	return true


static func _count_forbidden_available(duel, p: int) -> int:
	var found = 0
	for fid in CustomDuelOps.FORBIDDEN_ONE_IDS:
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, fid) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, fid) >= 0 or CustomDuelOps.find_zone_of_id(duel, p, fid, true) >= 0:
			found += 1
	return found


## Fallen Paradise of the Sacred Beasts: "If you control a Sacred Beast monster whose original Level is 10".
## Fallen Paradise of the Sacred Beasts (2577), effect 1: "send 3 other cards of the same type (Monster, Spell, or
## Trap) from your hand and/or face-up field to the GY". True when some type has at least three legal cards, which is
## the same count the resolver uses to pick its type. Candidates are the hand, face-up monsters in zones 0-4
## and face-up cards in the Spell/Trap zones 5-10, so a face-up monster pays for the Monster type; a face-down
## card does not, and neither does a card send_zone_to_gy would refuse. The card itself (zone z) is never counted.
static func send3_available(duel, p: int, z: int) -> bool:
	var n: Array = [0, 0, 0]
	for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var hidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
		n[0 if CustomDuelOps.is_monster(duel, hidx) else (1 if CustomDuelOps.is_spell(duel, hidx) else 2)] += 1
	for zz in range(0, 11):
		if zz == z or CustomDuelOps.zone_idx(duel, p, zz) == 0 or not CustomDuelOps.is_face_up(duel, p, zz):
			continue
		if CustomDuelOps.wildheart_trap_immune(duel, p, zz) or CustomDuelOps.spell_immune_at(duel, p, zz) or CustomDuelOps.trap_immune_at(duel, p, zz):
			continue
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		n[0 if CustomDuelOps.is_monster(duel, fidx) else (1 if CustomDuelOps.is_spell(duel, fidx) else 2)] += 1
	return n[0] >= 3 or n[1] >= 3 or n[2] >= 3


static func _has_original_level_10_sacred_beast(duel, p: int) -> bool:
	for zz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.SACRED_BEAST_IDS \
				and ((CustomDuelOps.prop_of(duel, idx) >> 25) & 0xf) == 10:
			return true
	return false


static func _has_any_id_on_field(duel, p: int, ids: Array) -> bool:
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


## Wedju Temple (2680): the deck placement takes a Millennium MONSTER only. MILLENNIUM_IDS also holds spells
## (2608, 2610) and 2680 itself, so the id list alone let a Millennium Spell come out of the deck on a clause
## that entitles you to a monster. Mirrors 2633 Sengenjin's deck search in custom_effects_monsters_1.gd, which
## already requires is_monster.
static func _find_millennium_monster_in_deck(duel, p: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.MILLENNIUM_IDS and CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx))
static func _find_in_pile(duel, p: int, loc: int, ids: Array) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in ids)


## The Puppet Magic of Dark Ruler: a Fiend in the GY plus face-up monsters you control whose Levels add up exactly to its Level.
static func _puppet_plan(duel, p: int) -> Dictionary:
	var field_zs: Array = []
	var field_lv: Array = []
	for zz in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and CustomDuelOps.is_face_up(duel, p, zz):
			field_zs.append(zz)
			field_lv.append(CustomDuelOps.monster_level(duel, fidx))
	if field_zs.is_empty():
		return {}
	var best: Dictionary = {}
	for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var gidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		if not CustomDuelOps.is_monster(duel, gidx) or CustomDuelOps.monster_race(duel, gidx) != 3:
			continue
		var need: int = CustomDuelOps.monster_level(duel, gidx)
		if need <= 0:
			continue
		for mask in range(1, 1 << field_zs.size()):
			var sum: int = 0
			var zs: Array = []
			for b in field_zs.size():
				if mask & (1 << b):
					sum += int(field_lv[b])
					zs.append(field_zs[b])
			if sum == need:
				var cand: Dictionary = {"id": CustomDuelOps.raw_id(duel, gidx), "zs": zs, "lv": need}
				if best.is_empty() or need > int(best["lv"]):
					best = cand
				break
	return best


## 3994 Earthbound Prison: "and you have an 'Earthbound' monster in your field or GY". Name-matched with the same
## instrument the Unchained arms use, because the pool's Earthbound cards are not a contiguous id block - the printed
## text is a name search. is_monster is tested first so the card's own Spell row can never satisfy it.
static func _earthbound_in_field_or_gy(duel, p: int) -> bool:
	for ebz in 5:
		var ebx: int = CustomDuelOps.zone_idx(duel, p & 1, ebz)
		if ebx != 0 and CustomDuelOps.is_monster(duel, ebx) and CustomDuelOps.name_matches(duel, ebx, "earthbound"):
			return true
	for ebi in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_GRAVE):
		var ebgi: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_GRAVE, ebi)
		if ebgi != 0 and CustomDuelOps.is_monster(duel, ebgi) and CustomDuelOps.name_matches(duel, ebgi, "earthbound"):
			return true
	return false


static func _find_race_in_pile(duel, p: int, loc: int, race: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == race)


static func _find_spell_in_pile(duel, p: int, loc: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx))


static func _count_spells_in_pile(duel, p: int, loc: int) -> int:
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


static func _find_divine_in_hand(duel, p: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_divine_beast(d, idx))


## Soul Crossing (2649): Invoca de Tributo 1 Divine-Beast de la mano con 3 Sacrificios; los del
## rival son opcionales ("you can"). Si se uso algun monstruo del rival, aplica el cerrojo de
## 1 activacion por turno hasta el final del siguiente turno. La Invocacion es de Tributo:
## dispara los triggers "tribute" (p. ej. el pago de LP de Ra) sin gastar la Invocacion Normal.
static func _soul_crossing_summon(duel, p: int, gi: int, use_opp: bool) -> void:
	p &= 1
	var opp: int = 1 - p
	var cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, gi))
	# Cost: the 3 Tributes of the Tribute Summon. The player picks them from their own field and, when the effect
	# allows it, from the opponent's (it used to take the first three zones of each side).
	var sc_pred := func(_d, pl, zz, _idx) -> bool:
		return zz < 5 and (pl == p or (use_opp and pl == opp))
	var sc_finish := func(zs: Array) -> void:
		if zs.size() < 3:
			return
		# ASK BEFORE PAYING. The card says Tribute Summon, and a Tribute Summon is not a Special Summon: the old call
		# below was special_summon_from_pile, which 2501 Ra is refused by (SS_FORBIDDEN_IDS) - so the three Tributes were
		# spent and nothing arrived. Measured on 9b5154d1: the primitive returned -1 with a free zone available.
		var gi2: int = _find_divine_in_hand(duel, p)
		if gi2 < 0:
			return
		if not CustomDuelOps.can_tribute_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, gi2, 3):
			return
		var used_opp := false
		for zp in zs:
			var zp_p: int = int(zp[0])
			if CustomDuelOps.tribute_zone(duel, zp_p, int(zp[1])) and zp_p != p:
				used_opp = true
		var mz: int = CustomDuelOps.tribute_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, gi2, p)
		if mz < 0:
			return
		if used_opp:
			CustomDuelOps.sc_apply_lock(duel, p)
	CustomDuelOps.pick_zones_then(duel, p, sc_pred, 3, use_opp, sc_finish,
			CustomDuelOps.lang_text("اختر وحشاً للتضحية به", "Elige un monstruo para sacrificar", "Choose a monster to Tribute"))


static func _find_union_in_hand_lv4(duel, p: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.UNION_IDS and CustomDuelOps.monster_level(d, idx) <= 4)


static func _has_dm_on_field(duel, p: int) -> bool:
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in [34, 2034, 759]:
			return true
	return false


static func _has_archfiend_card(duel, p: int) -> bool:
	for zz in 11:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.ARCHFIEND_IDS:
			return true
	return false


static func _count_tokens_on_field(duel) -> int:
	var n = 0
	for pl in 2:
		for zz in 5:
			var rid = CustomDuelOps.zone_id(duel, pl, zz)
			if rid >= 0x780 and rid < 2000:
				n += 1
	return n


const DIMENSION_FUSION_MATERIALS := [2677, 2589, 2624]


static func _can_summon_armityle_from_extra(duel, p: int) -> bool:
	return not _dimension_fusion_targets(duel, p).is_empty()


static func _dimension_fusion_targets(duel, p: int) -> Array:
	if CustomDuelOps.free_monster_zone(duel, p) < 0 or CustomDuelOps.extra_deck_locked(duel, p) or CustomDuelOps.colosseum_blocks(duel, p):
		return []
	for cid: int in DIMENSION_FUSION_MATERIALS:
		if _dimension_materials(duel, p, cid).is_empty():
			return []
	var fids: Array = []
	for fid: int in [2513, 2514]:
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid) >= 0 \
				and not CustomDuelOps.ss_lock_refuses(duel, p, fid) and CustomDuelOps.ss_route_ok(duel, fid):
			fids.append(fid)
	return fids


## The banishing Spell belongs to p even when queried at activation, before the source context is set.
static func _spell_banish_material_unaffected(duel, p: int, z: int) -> bool:
	return CustomDuelOps.is_face_up(duel, p, z) and (CustomDuelOps.spell_immune_at(duel, p, z) \
			or CustomDuelOps.spell_stat_blocked(duel, p, z, p) or CustomDuelOps.spell_immune_from_card(duel, p, z))


## Distinct named materials have disjoint candidate sets. A legal copy of one Beast cannot take a slot from another.
## Keep source, slot and entry until all choices are in; a delayed answer cannot spend a different card in that slot.
static func _dimension_materials(duel, p: int, cid: int) -> Array:
	var out: Array = []
	for z in 5:
		if CustomDuelOps.zone_id(duel, p, z) == cid and not _spell_banish_material_unaffected(duel, p, z):
			out.append([CustomDuelOps.LOC_FIELD_MONSTER, z, CustomDuelOps.zone_entry(duel, p, z)])
	for loc: int in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
		if loc == CustomDuelOps.LOC_GRAVE and CustomDuelOps.is_necrovalley_active(duel):
			continue
		for i in CustomDuelOps.pile_count(duel, p, loc):
			if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i)) == cid:
				out.append([loc, i, CustomDuelOps.pile_entry(duel, p, loc, i)])
	return out


static func _dimension_fusion_pick(duel, p: int, fid: int, chosen: Array) -> void:
	if not (fid in _dimension_fusion_targets(duel, p)):
		return
	for i in chosen.size():
		if not (chosen[i] in _dimension_materials(duel, p, DIMENSION_FUSION_MATERIALS[i])):
			return
	if chosen.size() == DIMENSION_FUSION_MATERIALS.size():
		_dimension_fusion_commit(duel, p, fid, chosen)
		return
	var cid: int = DIMENSION_FUSION_MATERIALS[chosen.size()]
	var options := _dimension_materials(duel, p, cid)
	if not options.is_empty():
		var labels: Array = []
		var name := CustomDuelOps.display_name(duel, cid)
		for src: Array in options:
			var where := ""
			match int(src[0]):
				CustomDuelOps.LOC_FIELD_MONSTER: where = CustomDuelOps.lang_text("الملعب %d", "Campo %d", "Field %d")
				CustomDuelOps.LOC_HAND: where = CustomDuelOps.lang_text("اليد %d", "Mano %d", "Hand %d")
				CustomDuelOps.LOC_GRAVE: where = CustomDuelOps.lang_text("المقبرة %d", "Cementerio %d", "Graveyard %d")
			labels.append("%s (%s)" % [name, where % (int(src[1]) + 1)])
		var title := CustomDuelOps.lang_text("اختر مادة الدمج %d من %d", "Elige el material de Fusión %d de %d", "Choose Fusion Material %d of %d") % [chosen.size() + 1, DIMENSION_FUSION_MATERIALS.size()]
		if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
			return CustomDuelOps.ask_pick(duel, p, title, labels, options, func(src: Array) -> void:
				_dimension_fusion_pick(duel, p, fid, chosen + [src]))):
			return
	if not options.is_empty():
		_dimension_fusion_pick(duel, p, fid, chosen + [options[0]])


static func _dimension_fusion_commit(duel, p: int, fid: int, chosen: Array) -> void:
	# All choices and the summon are valid. Descending indices within each pile preserve the remaining slots.
	for loc: int in [CustomDuelOps.LOC_FIELD_MONSTER, CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
		var slots: Array = []
		for src: Array in chosen:
			if int(src[0]) == loc:
				slots.append(int(src[1]))
		slots.sort()
		slots.reverse()
		for i: int in slots:
			if loc == CustomDuelOps.LOC_FIELD_MONSTER:
				if not CustomDuelOps.banish_zone(duel, p, i):
					return
			elif CustomDuelOps.banish_from_pile(duel, p, loc, i) <= 0:
				return
	var fi := CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
	var mz := CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi, p, true, false, -1, true)
	if mz >= 0:
		CustomDuelOps.set_zflag_net(duel, p, mz, "no_battle_dmg_to_controller", true)
		CustomDuelOps.net_send_flag(duel, p, mz, "no_battle_dmg_to_controller", 1)


## Both activation and the Fusion picker use the same complete material assignment.
static func _miracle_sources(duel, p: int, fid: int) -> Array:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if recipe.is_empty() or not (fid in CustomDuelOps.ELEMENTAL_HERO_IDS):
		return []
	return _miracle_complete(duel, recipe, _miracle_candidates(duel, p), [])


static func _miracle_candidates(duel, p: int) -> Array:
	var pool: Array = []
	# Necrovalley (2846) negates any effect that would move a card in the GY somewhere else, so a Graveyard card is not a
	# usable material while it is up: it is left out of the pool instead of being offered and refused at banish time.
	# Read from the same predicate the banish primitive uses (move_pile_card), so the offer and the move agree.
	if not CustomDuelOps.is_necrovalley_active(duel):
		for gi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
			var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			if gx != 0:
				pool.append([false, gi, gx])
	for zz in 5:
		var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if zx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and not _spell_banish_material_unaffected(duel, p, zz):
			pool.append([true, zz, zx])
	return pool


static func _miracle_complete(duel, recipe: Array, pool: Array, used: Array) -> Array:
	if used.size() == recipe.size():
		return used
	var first_ix := 0 if used.is_empty() else int(used[0][2])
	# Identical copies in the same location kind match exactly the same recipe rules. Try one
	# representative at this depth, but keep each physical copy separately available to other slots.
	var tried: Dictionary = {}
	for src: Array in pool:
		if src in used:
			continue
		var key := Vector2i(int(src[0]), int(src[2]))
		if tried.has(key):
			continue
		tried[key] = true
		if not _miracle_match(duel, int(src[2]), int(recipe[used.size()]), bool(src[0]), first_ix):
			continue
		var next: Array = used + [src]
		var complete := _miracle_complete(duel, recipe, pool, next)
		if not complete.is_empty():
			return complete
	return []


static func _miracle_match(duel, ix: int, spec: int, on_field: bool, first_ix: int) -> bool:
	var sm: int = ExtraCardEffects.spec_match(duel.cards, ix, spec, on_field, first_ix)
	if sm >= 0:
		return sm == 1
	return CustomDuelOps.raw_id(duel, ix) == spec


static func _can_miracle_fusion(duel, p: int) -> bool:
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if not _miracle_sources(duel, p, fid).is_empty():
			return true
	return false


static func _resolve_miracle_fusion(duel, p: int) -> void:
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _i): return not _miracle_sources(d, p, CustomDuelOps.raw_id(d, idx)).is_empty(), true, func(fi: int) -> void:
		_miracle_fuse(duel, p, fi))


static func _miracle_fuse(duel, p: int, fi: int) -> void:
	var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if recipe.is_empty() or not (fid in CustomDuelOps.ELEMENTAL_HERO_IDS):
		return
	_miracle_pick_materials(duel, p, fid, recipe, [])


static func _miracle_pick_materials(duel, p: int, fid: int, recipe: Array, chosen: Array) -> void:
	var pool := _miracle_candidates(duel, p)
	for src: Array in chosen:
		if not (src in pool):
			return # A queued answer must not spend a replacement card.
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid) < 0:
		return
	if chosen.size() == recipe.size():
		_miracle_finish(duel, p, fid, chosen)
		return
	var first_ix := 0 if chosen.is_empty() else int(chosen[0][2])
	var labels: Array = []
	var options: Array = []
	# One location per option, so the picker can draw the field materials under "Field" and the Graveyard ones
	# under "Graveyard" instead of one flat list where the place only survives inside the label.
	var groups: Array = []
	for src: Array in pool:
		if src in chosen or not _miracle_match(duel, int(src[2]), int(recipe[chosen.size()]), bool(src[0]), first_ix):
			continue
		var next: Array = chosen + [src]
		if _miracle_complete(duel, recipe, pool, next).is_empty():
			continue
		options.append(next)
		groups.append("field" if bool(src[0]) else "grave")
		var cid: int = CustomDuelOps.raw_id(duel, int(src[2]))
		var where: String = CustomDuelOps.lang_text("الملعب %d", "Campo %d", "Field %d") if src[0] else CustomDuelOps.lang_text("المقبرة %d", "Cementerio %d", "Graveyard %d")
		labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, cid), where % (int(src[1]) + 1)])
	if options.is_empty():
		return
	# ONE LEGAL MATERIAL IS STILL HIS CHOICE (his ruling, 20 Dec 00:02: «انا عايز حتى لو في حاجه واحده بس يسالني برده،
	# مش عايز ينفذ اي حاجة تلقائي لنفسه»). This used to ask only when `options.size() > 1` and otherwise fuse with
	# options[0] - the same one-candidate auto-resolve he ruled against for Level Up!, in a different card. The ask now
	# always happens; the single-option case rides ask_pick's `ask_single` (the flag the Level Up! fix landed), and a
	# seat that cannot be asked (CPU, headless, replay) still gets the automatic pick because ask_pick returns false
	# there and the line below is what runs.
	var title := CustomDuelOps.lang_text("اختر مادة الدمج %d من %d", "Elige el material de Fusión %d de %d", "Choose Fusion Material %d of %d") % [chosen.size() + 1, recipe.size()]
	if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
		return CustomDuelOps.ask_pick(duel, p, title, labels, options, func(selection: Array) -> void:
			_miracle_pick_materials(duel, p, fid, recipe, selection), 0, false, groups, options.size() == 1)):
		return
	_miracle_pick_materials(duel, p, fid, recipe, options[0])


static func _miracle_finish(duel, p: int, fid: int, srcs: Array) -> void:
	if CustomDuelOps.free_monster_zone(duel, p) < 0 or CustomDuelOps.extra_deck_locked(duel, p) or CustomDuelOps.ss_lock_refuses(duel, p, fid) \
			or CustomDuelOps.colosseum_blocks(duel, p) or CustomDuelOps.ss_intrinsic_refuses(fid, CustomDuelOps.LOC_FUSION) or not CustomDuelOps.ss_route_ok(duel, fid):
		return
	# Check every material before banishing any. No individual choice mutates the board.
	for src: Array in srcs:
		if src[0]:
			if _spell_banish_material_unaffected(duel, p, int(src[1])):
				return
		elif CustomDuelOps.is_necrovalley_active(duel):
			return
	# Campo primero (las zonas no se mueven), luego Cementerio de mayor a menor indice (no cambia los demas).
	for src: Array in srcs:
		if src[0]:
			CustomDuelOps.banish_zone(duel, p, int(src[1]))
	var gys: Array = []
	for src: Array in srcs:
		if not src[0]:
			gys.append(int(src[1]))
	gys.sort()
	gys.reverse()
	for gi: int in gys:
		CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi)
	var mat_idxs: Array = []
	for src: Array in srcs:
		mat_idxs.append(int(src[2]))
	var sfi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
	if sfi >= 0:
		CustomDuelOps.record_fusion_check(duel, p, fid, mat_idxs)
		CustomDuelOps.state(duel)["mf_keep"] = true
		CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, sfi, p)
		CustomDuelOps.state(duel)["mf_keep"] = false


## Red-Eyes Fusion: Fusion Summon 1 Fusion Monster that lists a "Red-Eyes" monster as material, using monsters from
## the hand, Deck or field. Returns the sources of the materials of recipe `fid` as [[0 field zone / 1 hand / 2 Deck,
## zone or pile index, card index], ...], or [] if it can't be done. The field is used first, then the hand, then the Deck.
static func _red_eyes_sources(duel, p: int, fid: int) -> Array:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if recipe.is_empty():
		return []
	var lists_red_eyes: bool = false
	for spec: int in recipe:
		if spec in CustomDuelOps.RED_EYES_IDS:
			lists_red_eyes = true
	if not lists_red_eyes:
		return []
	var out: Array = []
	var used: Array = []
	var first_idx: int = 0
	for spec: int in recipe:
		var found: Array = []
		for zz in 5:
			var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
			var zkey: String = "z:%d" % zz
			if zx != 0 and not (zkey in used) and CustomDuelOps.is_face_up(duel, p, zz) and _miracle_match(duel, zx, spec, true, first_idx):
				found = [0, zz, zx, zkey]
				break
		for loc: int in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
			if not found.is_empty():
				break
			for i in CustomDuelOps.pile_count(duel, p, loc):
				var cx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
				var key: String = "%d:%d" % [loc, i]
				if not (key in used) and _miracle_match(duel, cx, spec, false, first_idx):
					found = [2 if loc == CustomDuelOps.LOC_DECK else 1, i, cx, key]
					break
			if not found.is_empty():
				break
		if found.is_empty():
			return []
		used.append(found[3])
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		var frees: bool = false
		for src: Array in out:
			if int(src[0]) == 0:
				frees = true
		if not frees:
			return []
	return out


static func _can_red_eyes_fusion(duel, p: int) -> bool:
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if not _red_eyes_sources(duel, p, fid).is_empty():
			return true
	return false


static func _resolve_red_eyes_fusion(duel, p: int) -> void:
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _i): return not _red_eyes_sources(d, p, CustomDuelOps.raw_id(d, idx)).is_empty(), true, func(fi: int) -> void:
		_red_eyes_fuse(duel, p, fi))


static func _red_eyes_fuse(duel, p: int, fi: int) -> void:
	var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
	var srcs: Array = _red_eyes_sources(duel, p, fid)
	if srcs.is_empty():
		return
	var mat_idxs: Array = []
	for src: Array in srcs:
		mat_idxs.append(int(src[2]))
	# Field first (zones do not move), then hand and Deck from the highest index down (other indexes stay valid).
	for src: Array in srcs:
		if int(src[0]) == 0:
			CustomDuelOps.send_zone_to_gy(duel, p, int(src[1]))
	var hands: Array = []
	var decks: Array = []
	for src: Array in srcs:
		if int(src[0]) == 1:
			hands.append(int(src[1]))
		elif int(src[0]) == 2:
			decks.append(int(src[1]))
	hands.sort()
	hands.reverse()
	decks.sort()
	decks.reverse()
	for hi: int in hands:
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE)
	# Deck materials are moved without shuffling (a shuffle would make the next index stale), then shuffle once.
	for di: int in decks:
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, di, p, CustomDuelOps.LOC_GRAVE)
	if not decks.is_empty():
		CustomDuelOps.shuffle_deck(duel, p)
	var sfi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
	if sfi >= 0:
		CustomDuelOps.record_fusion_check(duel, p, fid, mat_idxs)
		CustomDuelOps.state(duel)["mf_keep"] = true
		CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, sfi, p)
		CustomDuelOps.state(duel)["mf_keep"] = false
	# You cannot Normal or Special Summon other monsters the turn you activate this card.
	CustomDuelOps.set_pflag_net(duel, p, "cannot_summon_until_turn", CustomDuelOps.turn_number(duel))


static func _count_hero_materials(duel, p: int) -> int:
	var n = 0
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			n += 1
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			n += 1
	return n


static func _can_fang_of_critias(duel, p: int) -> int:
	# Each Fusion Monster needs its own listed Trap in hand or on the field; no partial match is enough.
	for fid in [2551, 2616, 3511, 2676]:
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid) < 0:
			continue
		var tr: int = CustomLegendary.fang_trap_for(fid)
		if _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [tr]) >= 0 or CustomDuelOps.find_zone_of_id(duel, p, tr, false) >= 0:
			return fid
	return -1


## Reverse of Neos (3311): "Activate only when a face-up 'Neos' Fusion Monster you control is destroyed. Special Summon
## 1 'Elemental Hero Neos' from your Deck in Attack Position. It gains 1000 ATK and is destroyed during the End Phase of
## this turn." The trigger activates it out of the hand, so it is sent to the Graveyard as the cost of its own
## activation and the Summon happens from the Deck.
static func on_monster_destroyed(duel, p: int, cid: int) -> void:
	var ro_idx: int = CustomDuelOps.card_idx(duel, cid)
	if cid <= 0 or ro_idx <= 0 or not CustomDuelOps.is_extra_deck_monster(duel, ro_idx):
		return
	if not ("neos" in CustomDuelOps.display_name(duel, cid).to_lower()):
		return
	var ro_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3311)
	if ro_hi < 0:
		return
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2561) < 0:
		return
	CustomDuelOps.discard_hand_slot(duel, p, ro_hi, 0)
	var ro_atk: int = CustomDuelOps.base_atk(duel, CustomDuelOps.card_idx(duel, 2561)) + 1000
	# THE CARD COMES OUT OF THE DECK, SO THE SUMMON CAN FLY IT IN (2026-12-21). Reverse of Neos summons 2561 from
	# the Deck; without a source the by-id route presents only "special" and the card appears in the zone (the defect
	# he reported at 00:11 on 20 Dec: «الاستدعاء الخاص مش بيجي من حتة»). The source is the deck the card is actually
	# in, so the presentation's move arm flies it from the pile into the zone before the effect plays.
	CustomDuelOps.special_summon_by_id(duel, p, 2561, ro_atk, -1, true, false, -1, true, CustomDuelOps.LOC_DECK, p)


static func _equip_target_pred(p: int, cid: int) -> Callable:
	return func(d, pl, zz, idx):
		if zz >= 5 or not CustomDuelOps.is_face_up(d, pl, zz):
			return false
		# Official text: these equips take ANY face-up monster on either side; only the typed ones are limited to the controller.
		if pl != p and cid in [2729, 2879, 3011, 3096]:
			return false
		# Nibelung's Ring (3913) equips a monster the OPPONENT controls, so the sides are reversed for it.
		if pl == p and cid == 3913:
			return false
		match cid:
			2729: return CustomDuelOps.monster_race(d, idx) == 15
			2879: return CustomDuelOps.eff_atk(d, pl, zz) <= 1000
			3011: return CustomDuelOps.monster_race(d, idx) == 17
			3096: return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NINJA_IDS
			3217: return CustomDuelOps.monster_level(d, idx) >= 5 and "HERO" in CustomDuelOps.display_name(d, CustomDuelOps.raw_id(d, idx))
			3294: return CustomDuelOps.raw_id(d, idx) == 2561  # Neos Force: only Elemental HERO Neos
			3279: return CustomDuelOps.raw_id(d, idx) == 2570  # Cyclone Boomerang: only Elemental HERO Wildheart
			3287: return CustomDuelOps.is_extra_deck_monster(d, idx) and _lists_neos(CustomDuelOps.raw_id(d, idx))  # Instant Neo Space: a Fusion Monster that lists Neos
			3312: return CustomDuelOps.raw_id(d, idx) == 2566  # Spark Blaster: only Elemental HERO Sparkman
			3275: return CustomDuelOps.name_matches(d, idx, "elemental hero bubbleman")  # Bubble Blaster: only Elemental HERO Bubbleman
		return true


static func _choose_equip_target(duel, p: int, cid: int) -> Dictionary:
	return CustomDuelOps.choose_zone(duel, p, _equip_target_pred(p, cid), true, false)


## 2731 Frontier Wiseman: "Negate any Spell effects that target a Warrior-Type monster you control, and if you do,
## destroy that card." The PROTECTION half already exists - the continuous pass writes spell_immune on the controller's
## Warrior-Type monsters (custom_effects_monsters_1.gd:2994) and destroy_zone honours it. This is the DESTRUCTION half,
## and it lives here because only the Spell activation path knows which Spell targeted the monster. ONE call site: the
## equip pick callback in resolve(). It is on the shared Spell activation path, so any lane that merges this should
## re-run the spells lanes' equip cells: the arm can only fire when the target's controller has a face-up 2731 and the
## target is a Warrior-Type monster, which is the same condition the protection uses.
static func wiseman_negates_equip_target(duel, caster_p: int, st_z: int, tgt: Dictionary) -> bool:
	var tp: int = int(tgt.get("p", -1))
	var tz: int = int(tgt.get("z", -1))
	if tp < 0 or tz < 0 or tz >= 5:
		return false
	if CustomDuelOps.is_skill_drain_active(duel):
		return false
	if CustomDuelOps.find_zone_of_id(duel, tp & 1, 2731, true) < 0:
		return false
	var tidx: int = CustomDuelOps.zone_idx(duel, tp & 1, tz)
	if tidx == 0 or CustomDuelOps.monster_race(duel, tidx) != 15: # 15 = Warrior
		return false
	CustomDuelOps.destroy_zone(duel, caster_p & 1, st_z)
	return true


## Contract with the Abyss (3053, c69035382): any DARK Ritual Monster in the hand, materials from the hand or field whose Levels add up EXACTLY to its Level.
## Returns {"ri": hand slot, "zs": field zones, "ids": hand card ids} or {} when no exact set exists.
static func _abyss_plan(duel, p: int) -> Dictionary:
	var mats: Array = []  # [kind(0 field,1 hand), ref, level, raw id]
	for zz in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and not bool(CustomDuelOps.zflags(duel, p, zz).get("cannot_tribute", false)):
			mats.append([0, zz, CustomDuelOps.monster_level(duel, fidx), 0])
	var hn: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	for ri in hn:
		var r_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, ri)
		if not CustomDuelOps.is_ritual_monster(duel, r_idx) or CustomDuelOps.monster_attr(duel, r_idx) != 2:
			continue
		var need: int = CustomDuelOps.monster_level(duel, r_idx)
		if need <= 0:
			continue
		var cand: Array = mats.duplicate()
		for hs in hn:
			if hs == ri:
				continue
			var h_cidx: int = CustomDuelOps.card_idx(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hs)))
			if h_cidx > 0 and CustomDuelOps.is_monster(duel, h_cidx) and not CustomDuelOps.is_extra_deck_monster(duel, h_cidx):
				cand.append([1, hs, CustomDuelOps.monster_level(duel, h_cidx), CustomDuelOps.raw_id(duel, h_cidx)])
		var n: int = mini(cand.size(), 14)
		var best_mask: int = 0
		var best_cnt: int = 999
		for mask in range(1, 1 << n):
			var sum: int = 0
			var cnt: int = 0
			for b in n:
				if mask & (1 << b):
					sum += int(cand[b][2])
					cnt += 1
			if sum == need and cnt < best_cnt:
				best_cnt = cnt
				best_mask = mask
		if best_mask != 0:
			var zs: Array = []
			var ids: Array = []
			for b in n:
				if best_mask & (1 << b):
					if int(cand[b][0]) == 0:
						zs.append(int(cand[b][1]))
					else:
						ids.append(int(cand[b][3]))
			return {"ri": ri, "zs": zs, "ids": ids, "r_id": CustomDuelOps.raw_id(duel, r_idx)}
	return {}


## What each Ritual Spell actually asks for, read from its own printed text
## (assets/cards/extra_cards.json, descriptions.ara):
##   target: the Ritual Monster the Spell names (0 = any DARK Ritual Monster, 3053)
##   mode:   0 = FLOOR ("total Levels equal N or more"), 1 = EXACT ("exactly equal")
##   value:  the printed floor; 0 = the Level of the Ritual Monster being summoned
const RITUAL_SPECS := {
	2904: {"target": 2966, "mode": 0, "value": 4},   # White Dragon Ritual: 4 or more
	3018: {"target": 3046, "mode": 0, "value": 7},   # Incandescent Ordeal: 7 or more
	3047: {"target": 3071, "mode": 0, "value": 8},   # Shinato's Ark: 8 or more
	3053: {"target": 0, "mode": 1, "value": 0},      # Contract with the Abyss: any DARK Ritual Monster, exactly
	3083: {"target": 3084, "mode": 0, "value": 8},   # Contract with the Dark Master: 8 or more
	3611: {"target": 2526, "mode": 0, "value": 0},   # Rebirth of Nephthys: the summoned monster's Level or more
}


## THE ENUMERATOR, ONCE (2026-12-19). A Level-sum payment is the same enumeration whether the card is a Ritual Spell
## paying its Tributes or a card that pays "monster(s) from your hand and/or face-up field to the GY whose total
## Levels equal N" (3987 Tokusano Shinkyojin). It lives here, parameterized, and _ritual_plans is a caller of it - the
## Ritual behaviour is meant to be unchanged, and the Ritual cells are the witness that it is.
## Each entry: {"zs": field zones, "ids": hand ids, "sum": total Levels, "label": the cards, for the picker}.
## `exclude_hand_slot` is the hand slot of a card that is NOT a material (the Ritual Monster being summoned); -1
## excludes nothing. mode 0 = FLOOR (a minimal set that reaches `need`), mode 1 = EXACT (sum == need).
static func level_sum_plans(duel, p: int, need: int, mode: int, exclude_hand_slot := -1) -> Array:
	var plans: Array = []
	var cand: Array = []  # [kind 0=field 1=hand, ref, level, raw id, label]
	for zz in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and not bool(CustomDuelOps.zflags(duel, p, zz).get("cannot_tribute", false)):
			var f_id: int = CustomDuelOps.raw_id(duel, fidx)
			cand.append([0, zz, CustomDuelOps.monster_level(duel, fidx), f_id, "%s (zone %d)" % [CustomDuelOps.card_name(duel, f_id), zz]])
	var hand_n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	for hs2 in hand_n:
		if hs2 == exclude_hand_slot:
			continue
		var h_idx2: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hs2)
		var h_id2: int = CustomDuelOps.raw_id(duel, h_idx2)
		# Read the card data through the catalogue index of its id, so an instance number can never misread it
		var h_cidx2: int = CustomDuelOps.card_idx(duel, h_id2)
		if h_cidx2 > 0 and CustomDuelOps.is_monster(duel, h_cidx2) and not CustomDuelOps.is_extra_deck_monster(duel, h_cidx2):
			cand.append([1, hs2, CustomDuelOps.monster_level(duel, h_idx2), h_id2, "%s (hand)" % CustomDuelOps.card_name(duel, h_id2)])
	var n: int = mini(cand.size(), 12)
	for mask in range(1, 1 << n):
		var sum: int = 0
		for b in n:
			if mask & (1 << b):
				sum += int(cand[b][2])
		if mode == 0:
			if sum < need:
				continue
			var redundant: bool = false
			for b2 in n:
				if mask & (1 << b2) and sum - int(cand[b2][2]) >= need:
					redundant = true
					break
			if redundant:
				continue
		elif sum != need:
			continue
		var zs: Array = []
		var ids: Array = []
		var labels: Array = []
		for b3 in n:
			if mask & (1 << b3):
				if int(cand[b3][0]) == 0:
					zs.append(int(cand[b3][1]))
				else:
					ids.append(int(cand[b3][3]))
				labels.append(str(cand[b3][4]))
		plans.append({"zs": zs, "ids": ids, "sum": sum, "label": ", ".join(labels)})
	return plans


## 3987 Tokusano Shinkyojin: every legal payment, "monster(s) from your hand and/or face-up field ... total Levels
## equal 10". level_sum_plans already enumerates sets across the hand and the field with mode 1 (EXACTLY the printed
## number, not a floor), and this wrapper drops the sets that would send a FACE-DOWN field monster: the enumerator
## does not test position because its Ritual callers pay by Tribute, where a face-down is a legal Tribute.
static func _ts_plans(duel, p: int) -> Array:
	var out: Array = []
	for plan in level_sum_plans(duel, p, 10, 1):
		var ok := true
		for tz in plan["zs"]:
			if not CustomDuelOps.is_face_up(duel, p, int(tz)):
				ok = false
				break
		if ok:
			out.append(plan)
	return out


## Pay exactly the set the player picked, then draw 2. "Send ... to the GY" is NOT a destruction: send_zone_to_gy is
## the tree's send primitive and it announces itself as a send, which is what the sent-to-GY triggers read, so a
## destroy-trigger card must not fire off this payment. The hand cards move one per queue step, each re-found by id,
## so a slot number can never go stale - the shape _pay_ritual_plan uses for the same reason.
static func _pay_tokusano(duel, p: int, plan: Dictionary) -> void:
	for tz in plan["zs"]:
		CustomDuelOps.send_zone_to_gy(duel, p, int(tz))
	var ts_ids: Array = plan["ids"]
	var ts_step: Array = [null]
	ts_step[0] = func(k: int) -> void:
		if k >= ts_ids.size():
			CustomDuelOps.draw_replicated(duel, p, 2)
			return
		var ts_di: int = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [int(ts_ids[k])])
		if ts_di >= 0:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, ts_di, p, CustomDuelOps.LOC_GRAVE)
		CustomDuelOps.after_queue(duel, func() -> void: (ts_step[0] as Callable).call(k + 1))
	CustomDuelOps.after_queue(duel, func() -> void: (ts_step[0] as Callable).call(0))


## Every legal Tribute set the board can pay for this Spell, one entry per set.
## A FLOOR set is legal only when it is minimal: paying more than the printed requirement is not a set the
## player chose, it is the old greedy field-first sweep that spent cards nobody asked it to spend.
## Each entry adds to the enumerator's own keys: {"ri": hand slot of the Ritual Monster, "r_id": its id,
##              "label": what the picker shows}.
static func _ritual_plans(duel, p: int, cid: int) -> Array:
	var spec: Dictionary = RITUAL_SPECS.get(cid, {})
	if spec.is_empty():
		return []
	var named: int = int(spec["target"])
	var mode: int = int(spec["mode"])
	var fixed_value: int = int(spec["value"])
	var plans: Array = []
	var hand_n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	for hs in hand_n:
		var hidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hs)
		var hid: int = CustomDuelOps.raw_id(duel, hidx)
		if named != 0:
			if hid != named:
				continue
		elif not CustomDuelOps.is_ritual_monster(duel, hidx) or CustomDuelOps.monster_attr(duel, hidx) != 2:
			continue
		var need: int = fixed_value
		if need <= 0:
			need = CustomDuelOps.monster_level(duel, hidx)
		if need <= 0:
			continue
		for pl in level_sum_plans(duel, p, need, mode, hs):
			var rp: Dictionary = pl
			rp["ri"] = hs
			rp["r_id"] = hid
			rp["label"] = "%s <- %s" % [CustomDuelOps.card_name(duel, hid), str(rp["label"])]
			plans.append(rp)
	return plans


static func _can_ritual(duel, p: int, cid: int) -> bool:
	# The same predicate the resolver uses: no legal Tribute set means the Spell is not activatable, so it is
	# never spent on a summon that cannot happen.
	return not _ritual_plans(duel, p, cid).is_empty()


static func _resolve_ritual_spell(duel, p: int, cid: int) -> void:
	var plans: Array = _ritual_plans(duel, p, cid)
	if OS.is_debug_build():
		print("RITUAL RESOLVE cid=%d plans=%d" % [cid, plans.size()])
	if plans.is_empty():
		# Zero legal sets: no summon, and nothing is paid.
		return
	# ONE LEGAL TRIBUTE SET IS STILL A QUESTION (his rule of 2026-12-20: «حتى لو ما فيش الا اختيار واحد بس يسالني برده»).
	# This used to pay plans[0] with no window whenever the scan found exactly one legal set, which is most
	# resolutions of every Ritual Spell. The count no longer decides: the list is built for one row too, and the
	# automatic branch below runs only when nobody is owed the question (CPU, net, replay, headless), which is what
	# ask_or_queue returning false means. ask_or_queue also keeps the question when the screen is busy, where the
	# old direct ask_pick returned false and the Ritual Summon was silently dropped.
	var labels: Array = []
	var tokens: Array = []
	for i3 in plans.size():
		labels.append(str(plans[i3]["label"]))
		tokens.append(i3)
	var take := func(v: int) -> void:
		if v >= 0 and v < plans.size():
			_pay_ritual_plan(duel, p, plans[int(v)])
	var asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
		return CustomDuelOps.ask_pick(duel, p,
			CustomDuelOps.lang_text("اختر التضحيات", "Elige los tributos", "Choose the Tributes"),
			labels, tokens, take))
	if not asked:
		take.call(0)


## Pay exactly the set the player picked (or the only legal one) and Ritual Summon the named monster.
static func _pay_ritual_plan(duel, p: int, plan: Dictionary) -> void:
	var r_id: int = int(plan["r_id"])
	# Debug-build only: in a release export this is silent. These two lines are the ones that showed a picker
	# answering row 0 while the code looked unchanged, so they are worth keeping where a dev can see them.
	if OS.is_debug_build():
		print("RITUAL PAY p=%d r_id=%d zs=%s ids=%s sum=%d" % [p, r_id, str(plan["zs"]), str(plan["ids"]), int(plan["sum"])])
	for tz in plan["zs"]:
		CustomDuelOps.tribute_zone(duel, p, int(tz))
	var pick_ids: Array = plan["ids"]
	# one Tribute per queue step, always re-finding the card by id, so slot numbers never go stale
	var rit_step: Array = [null]
	rit_step[0] = func(k: int) -> void:
		if k >= pick_ids.size():
			var ri2: int = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [r_id])
			if ri2 >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var rz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, ri2, p)
				# Only this paid Ritual plan can mark a Ritual Summon. For Core the native 0x92
				# writer and the Graveyard reader use bit 14; ordinary hand summons must not set it.
				if rz >= 0 and not CustomDuelOps.is_joey(duel) and CustomDuelOps.zone_id(duel, p, rz) == r_id:
					var entry: int = DuelMem.zone(p, rz)
					duel.m.set_u32(entry, duel.m.u32(entry) | 0x4000)
			return
		var di: int = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [int(pick_ids[k])])
		if di >= 0:
			# Ritual materials are Tributed, not discarded: move the exact pile entry to the GY
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, di, p, CustomDuelOps.LOC_GRAVE)
		CustomDuelOps.after_queue(duel, func() -> void: (rit_step[0] as Callable).call(k + 1))
	CustomDuelOps.after_queue(duel, func() -> void: (rit_step[0] as Callable).call(0))


## Magical Mallet: pregunta por cada carta de la mano del activador si se baraja. `chosen` guarda las posiciones elegidas.
static func _mallet_ask(duel, p: int, k: int, chosen: Array) -> void:
	var n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	if k >= n:
		_mallet_finish(duel, p, chosen)
		return
	var cname: String = CustomDuelOps.card_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, k)))
	var text: String = CustomDuelOps.lang_text(
		"Magical Mallet (%d/%d)\nهل تخلط %s في الدك؟" % [k + 1, n, cname],
		"Magical Mallet (%d/%d)\n¿Barajar %s en el Deck?" % [k + 1, n, cname],
		"Magical Mallet (%d/%d)\nShuffle %s into the Deck?" % [k + 1, n, cname])
	var yes := func() -> void:
		var c2: Array = chosen.duplicate()
		c2.append(k)
		_mallet_ask(duel, p, k + 1, c2)
	var no := func() -> void:
		_mallet_ask(duel, p, k + 1, chosen)
	if not CustomDuelOps.ask_optional(duel, p, text, yes, no):
		# Sin dialogo posible (CPU, online, headless): se baraja el resto de la mano.
		var rest: Array = chosen.duplicate()
		for j in range(k, n):
			rest.append(j)
		_mallet_finish(duel, p, rest)


static func _mallet_finish(duel, p: int, chosen: Array) -> void:
	chosen.sort()
	chosen.reverse()
	var shuf: int = 0
	for pos in chosen:
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, int(pos), p, CustomDuelOps.LOC_DECK)
		shuf += 1
	CustomDuelOps.shuffle_deck(duel, p)
	CustomDuelOps.draw_replicated(duel, p, shuf)


## ---- Miracle Contact (3290), Parallel World Fusion (3299), Skydive Scorcher (3236), Generation Next (3284),
## ---- Hero Flash!! (3285), Feather Shot (3282) ----------------------------------------------------------------
## Six pool cards (assets/cards/extra_cards.json) that had no handler anywhere in duel/: the router in
## custom_card_effects.gd reads this module's IDS, so with no entry they were never offered, not even refused.


## Fusion Material sources for recipe `fid` from exactly the zones the card names. Returns
## [[kind, zone-or-pile index, card index, key], ...] with kind 0 field / 1 hand / 2 GY / 3 banished, or [] when the
## recipe cannot be paid. Field first (zones do not move), then hand, GY and banished pile from the top down, so taking
## one material never shifts one still to come.
static func _hero_sources(duel, p: int, fid: int, use_field: bool, use_hand: bool, use_gy: bool, use_banish: bool) -> Array:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if recipe.is_empty():
		return []
	var out: Array = []
	var used: Array = []
	var first_idx: int = 0
	for spec: int in recipe:
		var found: Array = []
		if use_field:
			for zz in 5:
				var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
				var zkey: String = "z:%d" % zz
				if zx != 0 and not (zkey in used) and CustomDuelOps.is_face_up(duel, p, zz) and _miracle_match(duel, zx, spec, true, first_idx):
					found = [0, zz, zx, zkey]
					break
		if found.is_empty() and use_hand:
			for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
				var cx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)
				var hkey: String = "h:%d" % i
				if not (hkey in used) and _miracle_match(duel, cx, spec, false, first_idx):
					found = [1, i, cx, hkey]
					break
		if found.is_empty() and use_gy:
			for gi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
				var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
				var gkey: String = "g:%d" % gi
				if not (gkey in used) and _miracle_match(duel, gx, spec, false, first_idx):
					found = [2, gi, gx, gkey]
					break
		if found.is_empty() and use_banish:
			for bi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH) - 1, -1, -1):
				var bx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_BANISH, bi)
				var bkey: String = "b:%d" % bi
				if not (bkey in used) and _miracle_match(duel, bx, spec, false, first_idx):
					found = [3, bi, bx, bkey]
					break
		if found.is_empty():
			return []
		used.append(found[3])
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	return out


## Miracle Contact (3290): "an 'Elemental HERO' Fusion Monster that lists 'Elemental HERO Neos' as Fusion Material".
## Neos is 2561, and the pool's Extra Deck rows that list it are 2563, 2564, 3220 and 3262.
static func _mcontact_targets(duel, p: int) -> Array:
	var out: Array = []
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if not (fid in CustomDuelOps.ELEMENTAL_HERO_IDS):
			continue
		var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
		if not (2561 in recipe):
			continue
		if not _hero_sources(duel, p, fid, true, true, true, false).is_empty():
			out.append(fid)
	return out


## "Shuffle into the Deck, from your hand, field, or GY": the materials go back to the Deck, they are not sent to the GY.
static func _mcontact_fuse(duel, p: int, fi: int) -> void:
	var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
	var srcs: Array = _hero_sources(duel, p, fid, true, true, true, false)
	if srcs.is_empty():
		return
	var hands: Array = []
	var gys: Array = []
	for src: Array in srcs:
		match int(src[0]):
			0: CustomDuelOps.spin_zone(duel, p, int(src[1]))
			1: hands.append(int(src[1]))
			_: gys.append(int(src[1]))
	hands.sort()
	hands.reverse()
	for hi: int in hands:
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, int(hi), p, CustomDuelOps.LOC_DECK)
	gys.sort()
	gys.reverse()
	for gi: int in gys:
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, int(gi), p, CustomDuelOps.LOC_DECK)
	CustomDuelOps.shuffle_deck(duel, p)
	var sfi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
	if sfi < 0:
		return
	# "then Special Summon that Fusion Monster from your Extra Deck, ignoring its Summoning conditions": this is a
	# Special Summon and NOT a Fusion Summon, so no record_fusion_check is stamped (a card that "must be Fusion
	# Summoned" is exactly the card this effect is allowed to cheat out).
	CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, sfi, p, true, false, -1, true)


## Parallel World Fusion (3299): an "Elemental HERO" Fusion whose materials are all banished.
static func _pw_targets(duel, p: int) -> Array:
	var out: Array = []
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if not (fid in CustomDuelOps.ELEMENTAL_HERO_IDS):
			continue
		if not _hero_sources(duel, p, fid, false, false, false, true).is_empty():
			out.append(fid)
	return out


## "by shuffling your banished Fusion Materials listed on it into your Deck": a real Fusion Summon this time, so the
## check is recorded. The card's other clause ("You cannot Special Summon monsters except by this card's effect, during
## the turn you activate this card") has no reader in the engine: named gap, see the rig notes.
static func _pw_fuse(duel, p: int, fi: int) -> void:
	var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
	var srcs: Array = _hero_sources(duel, p, fid, false, false, false, true)
	if srcs.is_empty():
		return
	var bans: Array = []
	var mat_idxs: Array = []
	for src: Array in srcs:
		bans.append(int(src[1]))
		mat_idxs.append(int(src[2]))
	bans.sort()
	bans.reverse()
	for bi: int in bans:
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_BANISH, int(bi), p, CustomDuelOps.LOC_DECK)
	CustomDuelOps.shuffle_deck(duel, p)
	var sfi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
	if sfi < 0:
		return
	CustomDuelOps.record_fusion_check(duel, p, fid, mat_idxs)
	CustomDuelOps.state(duel)["mf_keep"] = true
	CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, sfi, p)
	CustomDuelOps.state(duel)["mf_keep"] = false


## Skydive Scorcher (3236): the face-up "Elemental HERO" Fusion Monsters I control, as zone numbers.
static func _sky_hero_zones(duel, p: int) -> Array:
	var out: Array = []
	for zz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.is_extra_deck_monster(duel, idx) and CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			out.append(zz)
	return out


## "destroy as many monsters your opponent controls as possible, with ATK higher than that monster's, then inflict damage
## equal to the highest original ATK among those destroyed monsters in the Graveyard" - or their combined original ATK
## when a "Skyscraper" (2645) is in my Field Zone. Original ATK is read off the card index before the destroy, because
## the card is in the Graveyard by the time the burn is worked out.
static func _sky_scorch(duel, p: int, z: int) -> void:
	var opp: int = 1 - (p & 1)
	var tgt_atk: int = CustomDuelOps.eff_atk(duel, p, z)
	var zones: Array = []
	var atks: Array = []
	for zz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, opp, zz)
		if idx != 0 and CustomDuelOps.eff_atk(duel, opp, zz) > tgt_atk:
			zones.append(zz)
			atks.append(CustomDuelOps.base_atk(duel, idx))
	if zones.is_empty():
		return
	# The field zone reads 8 or 0 on some routes (PROJECT_RECORD section 3: the zone-10 defect is open on this
	# tree, its fix lives only on side trees 2626ac9/eff7f59), so a zone-10-only read misses a Skyscraper that is
	# face-up in the S/T row. has_faceup_id scans zones 0-10 and is the same test
	# custom_card_effects.on_damage_calc uses for 2645, so both Skyscraper sites now agree.
	var sky: bool = CustomDuelOps.has_faceup_id(duel, p, 2645)
	var burn: int = 0
	for a: int in atks:
		burn = (burn + a) if sky else maxi(burn, a)
	for zz: int in zones:
		CustomDuelOps.destroy_zone(duel, opp, int(zz))
	if burn > 0:
		CustomDuelOps.damage(duel, opp, burn)


## Generation Next (3284): the LP difference the card measures.
static func _gn_gap(duel, p: int) -> int:
	var opp: int = 1 - (p & 1)
	return maxi(0, CustomDuelOps.get_lp(duel, opp) - CustomDuelOps.get_lp(duel, p))


## "1 'Elemental HERO' monster, 'Kuriboh' monster, or 'Neo-Spacian' monster from your Deck or GY, with ATK less than or
## equal to the difference in LPs". Returns [[loc, pile index], ...] Deck first, then GY from the top down.
static func _gn_candidates(duel, p: int, gap: int) -> Array:
	var out: Array = []
	for loc: int in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
		for i in range(CustomDuelOps.pile_count(duel, p, loc) - 1, -1, -1):
			var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
			if idx == 0 or not CustomDuelOps.is_monster(duel, idx) or CustomDuelOps.is_extra_deck_monster(duel, idx):
				continue
			if CustomDuelOps.base_atk(duel, idx) > gap:
				continue
			var cid: int = CustomDuelOps.raw_id(duel, idx)
			if not (cid in CustomDuelOps.ELEMENTAL_HERO_IDS or CustomDuelOps.name_matches(duel, idx, "kuriboh") or cid in ExtraCardEffects.NEOSPACIAN_IDS):
				continue
			out.append([loc, i])
	return out


## "Add to your hand, or Special Summon": the player picks, so the Summon is asked for and the hand is the other arm.
## With no free monster zone there is nothing to ask about. The "you cannot activate cards with the same name as that
## card for the rest of this turn" clause has no reader in the engine: named gap, see the rig notes.
static func _gn_resolve(duel, p: int) -> void:
	var gap: int = _gn_gap(duel, p)
	if gap <= 0:
		return
	var cands: Array = _gn_candidates(duel, p, gap)
	if cands.is_empty():
		return
	var loc: int = int(cands[0][0])
	var pi: int = int(cands[0][1])
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		CustomDuelOps.add_from_pile_to_hand(duel, p, loc, pi)
		return
	var nm: String = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, pi)))
	CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("استدعِ %s استدعاءً خاصًا بدل إضافته إلى يدك؟" % nm, "¿Invocar especialmente a %s en vez de añadirlo a la mano?" % nm, "Special Summon %s instead of adding it to your hand?" % nm), func() -> void:
		CustomDuelOps.special_summon_from_pile(duel, p, loc, pi, p), func() -> void:
			CustomDuelOps.add_from_pile_to_hand(duel, p, loc, pi))


## Hero Flash!! (3285): the four cards it names, in my Graveyard.
const HERO_FLASH_IDS := [3615, 3155, 3309, 3298]


static func _hf_four_in_gy(duel, p: int) -> bool:
	for want: int in HERO_FLASH_IDS:
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, want) < 0:
			return false
	return true


## The "Elemental HERO" Normal Monsters in my Deck, as pile indices.
static func _hf_deck_normals(duel, p: int) -> Array:
	var out: Array = []
	for i in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) - 1, -1, -1):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.is_normal_monster(duel, idx) and CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			out.append(i)
	return out


static func _hf_resolve(duel, p: int) -> void:
	var gys: Array = []
	for want: int in HERO_FLASH_IDS:
		var gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, int(want))
		if gi < 0:
			return
		gys.append(gi)
	gys.sort()
	gys.reverse()
	for gi: int in gys:
		CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(gi))
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.is_normal_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, func(di: int) -> void:
		CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, di, p)
		CustomDuelOps.shuffle_deck(duel, p)
		_hf_direct(duel, p))


## "All 'Elemental HERO' Normal Monsters you currently control can attack your opponent directly this turn": the monster
## this card just summoned is one of them, so the stamp is applied after the Summon, not before.
static func _hf_direct(duel, p: int) -> void:
	var t: int = CustomDuelOps.turn_number(duel)
	for zz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.is_normal_monster(duel, idx) and CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			CustomDuelOps.set_zflag_net(duel, p, zz, "direct_atk_turn", t)


## Feather Shot (3282): "can attack a number of times equal to the number of monsters you control when this card resolves,
## but cannot attack directly, and other monsters you control cannot attack this turn". The count rides multi_atk_n, which
## CustomEffectsMonsters1.max_attacks reads before its hardcoded id arms; the locks ride the two turn stamps the attack
## gate and can_direct_attack already read.
static func _fs_grant(duel, p: int, z: int) -> void:
	var t: int = CustomDuelOps.turn_number(duel)
	var mine: int = 0
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0:
			mine += 1
	CustomDuelOps.set_zflag_net(duel, p, z, "multi_atk_n", maxi(1, mine))
	CustomDuelOps.set_zflag_net(duel, p, z, "multi_atk_n_turn", t)
	CustomDuelOps.set_zflag_net(duel, p, z, "cannot_direct_turn", t)
	for zz in 5:
		if zz != z and CustomDuelOps.zone_idx(duel, p, zz) != 0:
			CustomDuelOps.set_zflag_net(duel, p, zz, "cannot_attack_turn", t)


## Neos Fusion (3295): "Send from your hand, Deck, or field to the GY, the Fusion Materials that are mentioned on a
## Fusion Monster that mentions exactly 2 monsters as material, including "Elemental HERO Neos", then Special Summon
## that Fusion Monster from your Extra Deck, ignoring its Summoning conditions." The Extra Deck rows that meet
## "exactly 2 materials including Neos" are 2563 (Neos + Yubel 3230), 2564, 3220 and 3262. Unlike Miracle Contact the
## Graveyard and the banished pile are NOT legal sources, which is what the negative cell checks.
static func _nf_targets(duel, p: int) -> Array:
	var out: Array = []
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if _nf_sources(duel, p, fid).size() == 2:
			out.append(fid)
	return out


## One entry per material: [loc, index, card_idx], where loc 0 = a field zone index, 1 = a hand index, 4 = a Deck
## index. Empty means at least one material is nowhere it is allowed to be.
static func _nf_sources(duel, p: int, fid: int) -> Array:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if recipe.size() != 2 or not (2561 in recipe):
		return []
	var out: Array = []
	var used: Array = []
	var first_idx: int = 0
	for spec: int in recipe:
		var found: Array = []
		for zz in 5:
			var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
			if zx != 0 and not (("z:%d" % zz) in used) and CustomDuelOps.is_face_up(duel, p, zz) and _miracle_match(duel, zx, spec, true, first_idx):
				found = [0, zz, zx]
				used.append("z:%d" % zz)
				break
		if found.is_empty():
			for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
				var hx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
				if not (("h:%d" % hi) in used) and _miracle_match(duel, hx, spec, false, first_idx):
					found = [1, hi, hx]
					used.append("h:%d" % hi)
					break
		if found.is_empty():
			for di in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
				var dx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, di)
				if not (("d:%d" % di) in used) and _miracle_match(duel, dx, spec, false, first_idx):
					found = [4, di, dx]
					used.append("d:%d" % di)
					break
		if found.is_empty():
			return []
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	return out


static func _nf_fuse(duel, p: int, fi: int) -> void:
	var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
	var srcs: Array = _nf_sources(duel, p, fid)
	if srcs.size() != 2:
		return
	# "Send ... to the GY": the hand and Deck indices shift as cards leave, so the cards to send are collected first
	# and then found again by id. A field zone index stays valid through the whole send.
	var hand_ids: Array = []
	var deck_ids: Array = []
	for src: Array in srcs:
		match int(src[0]):
			0:
				CustomDuelOps.send_zone_to_gy(duel, p, int(src[1]))
			1:
				hand_ids.append(int(CustomDuelOps.raw_id(duel, int(src[2]))))
			_:
				deck_ids.append(int(CustomDuelOps.raw_id(duel, int(src[2]))))
	for hid: int in hand_ids:
		var hgi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, hid)
		if hgi >= 0:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hgi, p, CustomDuelOps.LOC_GRAVE)
	for did: int in deck_ids:
		var dgi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, did)
		if dgi >= 0:
			CustomDuelOps.send_from_deck_to_gy(duel, p, dgi)
	var sfi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
	if sfi < 0:
		return
	# "ignoring its Summoning conditions": a Special Summon and not a Fusion Summon, so no record_fusion_check.
	CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, sfi, p, true, false, -1, true)
	# "You cannot Special Summon for the rest of this turn after this card resolves": the engine's absolute lock, the
	# same flag Millennium Ankh and Non Aggression Area read, which carries no archetype exception. Set AFTER the
	# summon above or the card blocks the monster it just brought out.
	CustomDuelOps.set_pflag_net(duel, p, "cannot_summon_until_turn", CustomDuelOps.turn_number(duel))


## Heroic Envoy (3185): "Add 1 "Heroic" monster from your Deck to your hand." The name test is the one Heroic Chance
## (3659) already uses, so a "Heroic" Spell such as Heroic Chance itself is not a legal pick: the word MONSTER in the
## text is the filter, and the negative cell is what proves the filter is there.
## NAMED GAP: the second clause ("If your LP are 500 or less: You can banish this card from your GY, then target 1
## "Heroic" card in your GY; add it to your hand") is NOT implemented. The reason is that nobody wrote it, not that
## the engine cannot: a Graveyard ignition does resolve here - 3641 Destiny HERO - Celestial clause 2 is one, reached
## through CustomCardEffects' resolve(duel, p, cid, loc, z, ctx) with loc == LOC_GRAVE, and the port offers GY
## activation slots in duel_port_f.gd (_m_gy_activate_slot). This note used to say the engine only resolves a GY card
## through an event trigger and that there was no hook to register the clause on; that was stale (corrected 2026-12-10
## on bec28405). The once-per-turn mark is written for the Deck effect only; the two effects have separate
## once-per-turn uses in the printed text.
static func _he_deck_monsters(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.name_matches(duel, idx, "heroic"):
			out.append(idx)
	return out


## Dark Calling (3699) and Dark Fusion (3700) name the same target set: the Extra Deck Fusions whose printed text says
## "Must be Special Summoned with "Dark Fusion"". Two rows in this pool carry that line, 3653 Evil HERO Inferno Wing
## (Elemental HERO Avian 2555 + Elemental HERO Burstinatrix 2557) and 3666 Evil HERO Lightning Golem (Elemental HERO
## Sparkman 2566 + Elemental HERO Clayman 2558). The pool's EXTRA_FUSION_RECIPES does not carry either, so the recipe
## lives here next to the two cards that read it, and Dark Fusion (3700) reads the same table rather than a second copy.
const DARK_FUSION_RECIPES := {
	3653: [2555, 2557],
	3666: [2566, 2558],
}


## Dark Calling (3699): "Fusion Summon 1 Fusion Monster from your Extra Deck, that must be Special Summoned with "Dark
## Fusion", by banishing the Fusion Materials mentioned on it from your hand and/or GY." One entry per material:
## [loc, index, card_idx] with loc 1 = a hand index and 2 = a Graveyard index. The field is NOT a source here, which is
## what the negative cell checks: that is the clause that separates this card from Dark Fusion (3700).
static func _dc_sources(duel, p: int, fid: int) -> Array:
	var recipe: Array = DARK_FUSION_RECIPES.get(fid, [])
	if recipe.is_empty():
		return []
	var out: Array = []
	var used: Array = []
	var first_idx: int = 0
	for spec: int in recipe:
		var found: Array = []
		for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
			var hx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
			if not (("h:%d" % hi) in used) and _miracle_match(duel, hx, spec, false, first_idx):
				found = [1, hi, hx]
				used.append("h:%d" % hi)
				break
		if found.is_empty():
			for gi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
				var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
				if not (("g:%d" % gi) in used) and _miracle_match(duel, gx, spec, false, first_idx):
					found = [2, gi, gx]
					used.append("g:%d" % gi)
					break
		if found.is_empty():
			return []
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	return out


static func _dc_targets(duel, p: int) -> Array:
	var out: Array = []
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if _dc_sources(duel, p, fid).size() == 2:
			out.append(fid)
	return out


## "(This is treated as a Fusion Summon with "Dark Fusion".)": the check is recorded and kept through the summon, the
## same pair of steps Parallel World Fusion uses, so the monster counts as properly Fusion Summoned afterwards.
static func _dc_fuse(duel, p: int, fi: int) -> void:
	var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
	var srcs: Array = _dc_sources(duel, p, fid)
	if srcs.size() != 2:
		return
	var hand_ids: Array = []
	var gy_ids: Array = []
	var mat_idxs: Array = []
	for src: Array in srcs:
		mat_idxs.append(int(src[2]))
		if int(src[0]) == 1:
			hand_ids.append(int(CustomDuelOps.raw_id(duel, int(src[2]))))
		else:
			gy_ids.append(int(CustomDuelOps.raw_id(duel, int(src[2]))))
	# "by banishing ... from your hand and/or GY": banished, not sent to the Graveyard, and the indices shift as the
	# cards leave, so each card is found again by id.
	for hid: int in hand_ids:
		var hbi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, hid)
		if hbi >= 0:
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_HAND, hbi)
	for gid: int in gy_ids:
		var gbi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, gid)
		if gbi >= 0:
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gbi)
	var sfi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
	if sfi < 0:
		return
	CustomDuelOps.record_fusion_check(duel, p, fid, mat_idxs)
	CustomDuelOps.state(duel)["mf_keep"] = true
	CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, sfi, p)
	CustomDuelOps.state(duel)["mf_keep"] = false


## Dark Fusion (3700): "Fusion Summon 1 Fiend Fusion Monster from your Extra Deck, using monsters from your hand or field
## as Fusion Material. Your opponent cannot target it with card effects this turn." Race numbering is this tree's, not
## the printed bitmask: Fiend is race 3 (see CustomDuelOps.monster_race). The recipe comes from EXTRA_FUSION_RECIPES when
## the pool lists it and from DARK_FUSION_RECIPES when it does not, so the two Evil HERO Fusions Dark Calling already
## needed are legal targets here without a second table. A recipe that is not all concrete ids is skipped rather than
## guessed at.
static func _df_recipe(fid: int) -> Array:
	var rec: Array = DARK_FUSION_RECIPES.get(fid, [])
	if rec.is_empty():
		rec = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	for spec in rec:
		if typeof(spec) != TYPE_INT:
			return []
	return rec


## One entry per material: [loc, index, card_idx], loc 0 = a field zone index and 1 = a hand index. The Graveyard and the
## Deck are NOT sources here: that is Dark Calling's (3699) clause, and the negative cell checks it.
static func _df_sources(duel, p: int, fid: int) -> Array:
	var recipe: Array = _df_recipe(fid)
	if recipe.size() != 2:
		return []
	var out: Array = []
	var used: Array = []
	var first_idx: int = 0
	for spec: int in recipe:
		var found: Array = []
		for zz in 5:
			var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
			if zx != 0 and not (("z:%d" % zz) in used) and CustomDuelOps.is_face_up(duel, p, zz) and _miracle_match(duel, zx, spec, true, first_idx):
				found = [0, zz, zx]
				used.append("z:%d" % zz)
				break
		if found.is_empty():
			for hi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
				var hx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
				if not (("h:%d" % hi) in used) and _miracle_match(duel, hx, spec, false, first_idx):
					found = [1, hi, hx]
					used.append("h:%d" % hi)
					break
		if found.is_empty():
			return []
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	return out


static func _df_targets(duel, p: int) -> Array:
	var out: Array = []
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi)
		var fid: int = CustomDuelOps.raw_id(duel, fidx)
		if CustomDuelOps.monster_race(duel, fidx) != 3:
			continue
		if _df_sources(duel, p, fid).size() == 2:
			out.append(fid)
	return out



## Field Spell destruction dispatcher. Every Field Spell with a "if this card is destroyed" clause hangs here, so no
## card owns a destruction path of its own.
## CALLED WITH: duel; p = the controller of the destroyed card (0 or 1); cid = that card's raw id; by_battle = true
## when a battle destroyed it; opp_effect = true when the opponent's effect did it.
## WHAT IS TRUE AT THIS MOMENT, and the reason this note sits at the top: the destroyed card is NOT yet in the
## GRAVEYARD (duel_port_e.gd records the same fact for its own hook) and its zone has NOT been cleared yet
## (clear_zone_state runs after the hook in duel_port_e.gd). So an arm added here takes the card from cid, must not
## look for itself in the GY, and must not read zone state that the clear is about to sweep.
## WHO CALLS IT: CustomCardEffects.on_destroyed, when the zone it was given is LOC_FIELD_SPELL. Every destruction
## route reaches that hook (custom destroy_zone through the engine primitive f54de00, the native destroy path), so
## one body here covers every Field Spell.
## ONLINE: the destroy packet is applied on both machines, so an arm added here must be idempotent per
## (turn, owner, cid) or gated by CustomDuelOps.net_remote_owner, the way the on_sent_to_gy arms are.
static func on_field_spell_destroyed(duel, p: int, cid: int, by_battle: bool, opp_effect: bool) -> void:
	# Clock Tower Prison (3797) clause 3: "If this card with 4 or more Clock Counters is destroyed and sent to the GY:
	# Special Summon 1 'Destiny HERO - Dreadmaster' from your hand or Deck."
	# WHY THE CLAUSE LIVES HERE AND NOT IN on_destroyed beside the 2619 Mound block: this hook is the dispatcher the
	# header above describes, and it is already wired to the destruction dispatch behind one test, z == LOC_FIELD_SPELL.
	# A second arm in on_destroyed would be a second destruction path for a Field Spell, which is the thing this hook
	# exists to prevent. 2619 predates the hook; moving that card is a separate change and not this one.
	# THE COUNTERS ARE READ HERE, not in the handler. This hook runs from the top of on_destroyed, which the engine's
	# destroy primitive reaches before CustomDuelOps.destroy_zone's clear_zone_state (custom_duel_ops.gd:2599),
	# and that clear runs on every departure, so the count at this moment is this card's own. Read in the handler it is
	# 0, and a clause that always reads 0 looks exactly like a clause that works until a cell asks it to summon.
	# The text carries no "by a card effect", so by_battle and opp_effect are not read. "with 4 or more Clock Counters"
	# is the whole condition, taken under both counter kinds in use ("clock" for this card's own name, "spell" for the
	# generic kind every existing counter card uses), because the card names neither kind.
	if cid == 3797 and not CustomDuelOps.net_remote_owner(duel, p):
		var ctp_n: int = maxi(CustomDuelOps.get_counter(duel, p & 1, CustomDuelOps.LOC_FIELD_SPELL, "clock"),
				CustomDuelOps.get_counter(duel, p & 1, CustomDuelOps.LOC_FIELD_SPELL, "spell"))
		if ctp_n >= 4:
			CustomCardEffects.resolve_chain_link(duel, p, 3797, CustomDuelOps.LOC_GRAVE, -1, {"sent_to_gy_destroyed": true})
	# Dark City at Midnight (3798) clause 3: "If this card is destroyed: You can Special Summon 1 'Destiny HERO' monster
	# from your Deck (this is treated as a Special Summon with 'Clock Tower Prison')."
	# WHY THIS IS A SEPARATE ARM AND NOT A THIRD COUNTER TEST: 3797's condition is a counter count read here, before
	# clear_zone_state; 3798's condition is the destruction itself and nothing else, so the arm only has to hand the
	# clause to the card's own resolve, which owns the offer, the pick and the summon. The resolve goes through
	# resolve_chain_link for the same reason 3797 does: the summon inside the Yes-branch then runs with
	# effect_source_id = 3798, which is what ss_lock_refuses reads, and ask_optional's _src_cbn keeps that source alive
	# across the window instead of letting the callback run attributed to nobody.
	# THE ONLINE GATE IS THE SAME ONE 3797 USES: the destroy packet is applied on both machines, so the arm runs only
	# where the card's owner resolves it.
	if cid == 3798 and not CustomDuelOps.net_remote_owner(duel, p):
		CustomCardEffects.resolve_chain_link(duel, p, 3798, CustomDuelOps.LOC_GRAVE, -1, {"sent_to_gy_destroyed": true})
	# 3994 Earthbound Prison, third clause: "If this card in your possession is destroyed by an opponent's card effect,
	# and you have an 'Earthbound' monster in your field or GY: Halve your opponent's LP, and if you do, negate the
	# effects of all face-up cards your opponent currently controls, until the end of this turn."
	# TWO CONDITIONS, BOTH READ AND NEITHER ASSUMED: opp_effect is the hook's own answer to "by an opponent's card
	# effect" - false for a battle destruction, false for the controller's own effect, and computed from
	# effect_source_p at the two native call sites - and the Earthbound monster may be on the field OR in the GY.
	# THE OWNER GATE WAS THE DEFECT HERE, AND IT WAS NOT THE DESTROY COMMAND (2026-12-27, measured). This arm used
	# to end in `and not CustomDuelOps.net_remote_owner(duel, p)`, following the hook header's advice for arms that
	# write state. That gate blocks the only machine where opp_effect can be true: opp_effect is effect_source_p ==
	# 1 - p, so it is true on the RESOLVER (where p is the remote player) and false on p's own machine, which reads
	# effect_source_p = -1 and never gets past the arm's first condition. Gated, the clause fired on neither machine,
	# so the card did nothing online. It is ungated now and the resolver acts; both actions replicate (set_lp calls
	# _net_send_lp, set_zflag_net replicates by name), so p's screen receives the halved LP and the negated cards.
	# The destroy command is NOT involved: effect destruction never travels through it (destroy_zone destroys through
	# the engine primitive and sends no net op), so the note this replaces named the wrong mechanism.
	# The cell that measures it is field_3994_prison_destruction.json's ONLINE arm, RED before this change.
	# THE TWO HALVES ARE ONE CLAUSE ("Halve ... and if you do, negate"), so they happen together or not at all. The
	# negation is the tree's own 'negated' zone flag, the key every effect path honours, written on EVERY face-up card
	# the opponent controls - zones 0..9, monsters and Spell/Traps alike - and each write is recorded with the turn so
	# the enforce pass can drop it: 3278 Contrast HERO Chaos's shape, pruned in on_continuous_enforce below.
	if cid == 3994 and opp_effect:
		if _earthbound_in_field_or_gy(duel, p & 1):
			var ebc_opp: int = 1 - (p & 1)
			CustomDuelOps.set_lp(duel, ebc_opp, int(CustomDuelOps.get_lp(duel, ebc_opp) / 2))
			var ebc_recs: Array = CustomDuelOps.state(duel).get_or_add("eb_prison_neg", [])
			for ebc_z in 10:
				if CustomDuelOps.zone_idx(duel, ebc_opp, ebc_z) != 0 and CustomDuelOps.is_face_up(duel, ebc_opp, ebc_z):
					CustomDuelOps.set_zflag_net(duel, ebc_opp, ebc_z, "negated", true)
					ebc_recs.append([ebc_opp, ebc_z, CustomDuelOps.turn_number(duel)])


## Dark City at Midnight (3798), clause 1: "Each time you Special Summon a Level 8 or higher "Destiny HERO"
## monster(s): Warrior monsters you control gain 300 ATK."
## Called from CustomCardEffects.on_summon_or_flip on every special landing, below the sof claim, so one summon
## event boosts exactly once however many call sites dispatch it. The gain is permanent (perm_atk, not "until the
## End Phase") and clear_zone_state drops it when the zone's card leaves, so a boost never passes to a later
## occupant of the same zone. Two gates keep the rule from being too broad: the summoned card must be a Destiny HERO
## of Level 8 or higher (a Level 4 one, Celestial 3641, does not boost), and only Warrior monsters (race 15) gain.
static func dark_city_boost(duel, p: int, z: int, cid: int) -> void:
	if z < 0 or z > 4:
		return
	if not CustomDuelOps.has_faceup_id(duel, p & 1, 3798):
		return
	if not (cid in ExtraCardEffects.DESTINY_HERO_IDS):
		return
	var sidx: int = CustomDuelOps.zone_idx(duel, p & 1, z)
	if sidx == 0 or CustomDuelOps.monster_level(duel, sidx) < 8:
		return
	for mz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p & 1, mz)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p & 1, mz) and CustomDuelOps.monster_race(duel, idx) == 15:
			CustomDuelOps.add_stat_mod(duel, p & 1, mz, 300, 0, false)


## Dark City at Midnight (3798), clause 2: "add 1 'Destiny HERO' monster or 1 card that mentions a 'Destiny HERO'
## monster by name from your Deck to your hand".
## THE MONSTER HALF IS THE ARCHETYPE BY PRINTED NAME - name_matches "destiny hero", the test 3258 Dangerous uses -
## and NOT ExtraCardEffects.DESTINY_HERO_IDS. That list holds 16 of the 20 printed members and omits 3207 Denier,
## 3208 Doom Overlord, 3704 Double Dude and 3709 Drawhand, so a search built on it would refuse four real targets
## while looking like an archetype test. Measured 2026-12-10 over the 891 rows of assets/cards/extra_cards.json.
## THE MENTIONS HALF IS A CURATED TABLE, because this tree has no card-text lookup (the same reason 3232 Spirit of
## Yubel carries YUBEL_SPELLTRAP_IDS instead of searching text). MEASURED 2026-12-10 over the same 891 rows: looking
## for every printed "Destiny HERO - ..." name inside every English description returns exactly two cards - 3687
## Destiny HERO - Dreadnought Master, which is an Extra Deck Fusion and can never be searched from the Deck, and
## 3797 Clock Tower Prison, whose text Special Summons "Destiny HERO - Dreadmaster" (3916) BY NAME. So this table is
## one id long today and is the whole of that half; a card that names a Destiny HERO ships its id here, nothing else.
const DESTINY_HERO_MENTION_IDS := [3797]


## The Deck card Dark City at Midnight's clause 2 may add: a "Destiny HERO" monster, or a card whose text names one.
## The Extra Deck is excluded on the monster half because a Fusion Monster cannot be added from the Deck, and the
## pile this predicate is used on is the Deck - the exclusion is stated rather than left to the pile. One predicate
## for the offer and for the pick, so a card the gate can offer cannot be one the pick then refuses.
## Dark City at Midnight (3798) clause 3: "If this card is destroyed: You can Special Summon 1 'Destiny HERO' monster
## from your Deck (this is treated as a Special Summon with 'Clock Tower Prison')."
##
## THE TARGET IS NARROWER THAN CLAUSE 2'S PREDICATE, on purpose and for the print's own reason. Clause 2 adds "a
## 'Destiny HERO' monster, or a card that mentions it", so _dc_midnight_pred accepts 3797 Clock Tower Prison and any
## future card that names a Destiny HERO. Clause 3 names a MONSTER, from the DECK, so this predicate takes a monster,
## refuses the Extra Deck (a Fusion cannot be summoned from the Deck), and matches the name - not the mentions half.
## Reusing _dc_midnight_pred here would offer Clock Tower Prison as a summon target.
##
## THE OFFER IS ONLY MADE WHEN THE CLAUSE CAN DO SOMETHING: a legal Destiny HERO monster in the Deck and a free Monster
## Zone to land it in. A "you can" with no possible outcome is not a question the player should be asked, and a Yes
## that cannot arrive is not an offer.
##
## "TREATED AS A SPECIAL SUMMON WITH 'CLOCK TOWER PRISON'" IS DREADMASTER'S ONLY CONSUMER. 3916's clause 1 is the only
## thing in the tree that reads that provenance (DREADMASTER_CTP_MARK, written by _ctp_mark_and_clause1 for 3797's own
## summon), so the mark is written here exactly when the monster that actually landed is 3916 - on the zone it landed
## in, after a summon that came back with a real zone, so a failed summon leaves no mark behind. Every other Destiny
## HERO has no reader and needs no mark.
static func _dc_destroyed_clause3(duel, p: int) -> void:
	p &= 1
	if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, _dc_c3_pred(), false) < 0:
		return
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var dc_msg: String = CustomDuelOps.lang_text(
			"دارك سيتي: هل تستدعي وحش Destiny HERO من مجموعتك؟",
			"Dark City: ¿Invocal 1 monstruo Destiny HERO de tu Deck?",
			"Dark City: Special Summon 1 Destiny HERO monster from your Deck?")
	CustomDuelOps.ask_optional(duel, p, dc_msg, func() -> void: _dc_c3_pick(duel, p))


## THE ONE PREDICATE FOR THE OFFER AND FOR THE PICK, so a card the gate can offer cannot be one the pick refuses.
## WHY IT IS NOT _dc_midnight_pred, and must not be "simplified" into it: clause 2 of this card adds "a 'Destiny HERO'
## monster, or a card that mentions it", so that predicate also accepts 3797 Clock Tower Prison and any card whose text
## names a Destiny HERO. Clause 3 names a MONSTER, from the DECK, so this one takes a monster, refuses the Extra Deck
## (a Fusion cannot be summoned from the Deck) and matches the name only. Sharing the wider predicate here would make
## the card offer Clock Tower Prison as a summon target - an effect its text does not give it.
## TWO NAMED STATICS RATHER THAN A LAMBDA INSIDE A LAMBDA: a lambda nested directly inside another lambda is a parse
## error in this file's GDScript ("Expected closing ) after call arguments"), measured 2026-12-13, and it costs a run
## to find because the error names no line. The offer, the pick and the landing are separate functions for that reason.
static func _dc_c3_pred() -> Callable:
	return func(d, idx, _s) -> bool:
		if idx == 0:
			return false
		if not CustomDuelOps.is_monster(d, idx):
			return false
		if CustomDuelOps.is_extra_deck_monster(d, idx):
			return false
		return CustomDuelOps.name_matches(d, idx, "destiny hero")


static func _dc_c3_pick(duel, p: int) -> void:
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, _dc_c3_pred(), false, func(i: int) -> void: _dc_c3_land(duel, p, i))


static func _dc_c3_land(duel, p: int, i: int) -> void:
	if i < 0:
		return
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, i, p)
	CustomDuelOps.shuffle_deck(duel, p)
	if z >= 0 and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, p, z)) == 3916:
		_ctp_mark_and_clause1(duel, p, z)


static func _dc_midnight_pred() -> Callable:
	return func(d, idx, _s) -> bool:
		if idx == 0:
			return false
		if CustomDuelOps.is_monster(d, idx):
			if CustomDuelOps.is_extra_deck_monster(d, idx):
				return false
			if CustomDuelOps.name_matches(d, idx, "destiny hero"):
				return true
		return CustomDuelOps.raw_id(d, idx) in DESTINY_HERO_MENTION_IDS


# --- Nightmare Throne (3941) clause 2: the leave-the-field trigger ------------------------------------------------

## 3941 Nightmare Throne, printed clause 2: "Once per turn, if a face-up "Yubel" monster(s) you control leaves the
## field by card effect: You can add to your hand 1 "Yubel" monster from your Deck, GY, or banishment, whose original
## Level is 1 higher or lower than 1 of those monsters, then you can Special Summon it, ignoring its Summoning
## conditions."
##
## WHERE THIS IS CALLED FROM: the card-effect exit primitives that already tell CustomEffectsHorus - destroy_zone,
## banish_zone, bounce_zone, spin_zone, spin_zone_top, send_zone_to_gy - plus CustomCardEffects.on_destroyed's
## effect-destruction arm, guarded exactly the way Horus is so a destroy_zone call cannot open the trigger twice.
## Tribute is deliberately NOT one of them: a Tribute is not a card effect.
##
## "YUBEL" IS THE ARCHETYPE BY PRINTED NAME: CustomDuelOps.name_matches(d, idx, "yubel"), the same test 3798 Dark City
## at Midnight uses for "Destiny HERO", not a hand list. Read against the 917-row corpus, that predicate answers for the
## six printed Yubel monsters in it: 3230 Yubel (L10), 3231 Yubel - Terror Incarnate (L11), 3232 Spirit of Yubel (L10),
## 3233 Yubel - The Loving Defender Forever (L12), 3234 Yubel - The Ultimate Nightmare (L12), 3935 Phantom of Yubel
## (L9). Nothing in the base range (ids below 1924) carries the name in this pack, and the base catalog file is not in
## the pack, so the base range was not enumerated - a named limit, not a claim that it is empty.
##
## was_face_up: the primitives read the zone BEFORE the removal and pass 1/0, so a face-down Yubel does not trigger.
## on_destroyed's arm cannot read it (the zone is already empty there) and passes -1, which lets the trigger fire; a
## face-DOWN Yubel destroyed by the engine's own destroy primitive therefore triggers it. NAMED GAP, the same shape as
## 3231's in custom_effects_monsters_2.gd, and the harness's destroy_zone route does not have it.
static func on_yubel_left_by_effect(duel, p: int, left_cid: int, left_z: int, was_face_up := -1) -> void:
	p &= 1
	if was_face_up == 0:
		return
	if not CustomDuelOps.has_faceup_id(duel, p, 3941):
		return # the Field Spell has to be face-up on the field when the monster leaves
	var nt_li: int = CustomDuelOps.card_idx(duel, left_cid)
	if nt_li == 0 or not CustomDuelOps.is_monster(duel, nt_li) or not CustomDuelOps.name_matches(duel, nt_li, "yubel"):
		return
	var nt_lv: int = CustomDuelOps.monster_level(duel, nt_li)
	if nt_lv <= 0:
		return
	if not CustomDuelOps.can_hopt(duel, p, 3941, 1):
		return
	# The card to add: a "Yubel" monster whose PRINTED Level is exactly one higher or one lower than the monster that
	# left, from the Deck, the Graveyard or the banishment. Level is read off the card table through the pile index,
	# never off a board value, because the candidates are in piles.
	var nt_hits: Array = []
	for nt_loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		for nt_i in CustomDuelOps.pile_count(duel, p, nt_loc):
			var nt_idx: int = CustomDuelOps.pile_idx(duel, p, nt_loc, nt_i)
			if nt_idx == 0:
				continue
			if CustomDuelOps.is_monster(duel, nt_idx) and CustomDuelOps.name_matches(duel, nt_idx, "yubel") \
					and absi(CustomDuelOps.monster_level(duel, nt_idx) - nt_lv) == 1:
				nt_hits.append({"loc": nt_loc, "id": CustomDuelOps.raw_id(duel, nt_idx)})
	if nt_hits.is_empty():
		return
	CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text(
		"عرش الكابوس: هل تريد إضافة وحش \"يوبيل\" مستواه أعلى أو أقل بـ 1 من مجموعتك أو مقبرتك أو المستبعد؟",
		"Trono de Pesadilla: ¿añadir a tu mano 1 monstruo \"Yubel\" de Nivel 1 más o 1 menos?",
		"Nightmare Throne: add 1 \"Yubel\" monster 1 Level higher or lower from your Deck, GY, or banishment?"),
		func() -> void:
			_nt_take_yubel(duel, p, nt_hits))


## The accepted half of clause 2: take the card, then offer the Special Summon that the printed "then you can" makes a
## second, separate choice. Nothing here runs if the card never reached the hand.
static func _nt_take_yubel(duel, p: int, nt_hits: Array) -> void:
	if not CustomDuelOps.can_hopt(duel, p, 3941, 1):
		return
	var nt_run := func(hit: Dictionary) -> void:
		CustomDuelOps.mark_hopt(duel, p, 3941, 1)
		var nt_loc: int = int(hit.get("loc", -1))
		var nt_cid: int = int(hit.get("id", 0))
		var nt_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, nt_loc, nt_cid)
		if nt_i < 0:
			return
		CustomDuelOps.add_from_pile_to_hand(duel, p, nt_loc, nt_i)
		if nt_loc == CustomDuelOps.LOC_DECK:
			CustomDuelOps.shuffle_deck(duel, p)
		CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text(
			"عرش الكابوس: هل تريد استدعاء البطاقة استدعاء خاصا متجاهلا شروط استدعائها؟",
			"Trono de Pesadilla: ¿Invocarla por Procedimiento Especial ignorando sus condiciones de Invocación?",
			"Nightmare Throne: Special Summon it, ignoring its Summoning conditions?"),
			func() -> void:
				var nt_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, nt_cid)
				if nt_hi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, nt_hi, p, true, false, -1, true))
	# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): one "Yubel" monster in the Deck, the GY or the banishment used to be taken with no window.
	var nt_labels: Array = []
	for nt_h in nt_hits:
		nt_labels.append(CustomDuelOps.display_name(duel, int(nt_h["id"])))
	if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("اختر وحش \"يوبيل\"", "Elige el monstruo \"Yubel\"", "Choose the \"Yubel\" monster"), nt_labels, nt_hits.duplicate(), func(tok) -> void:
		if tok is Dictionary:
			nt_run.call(tok)):
		nt_run.call(nt_hits[0])


## True when the card at a Deck index names one of the three Sacred Beasts in its printed text - the second half of
## Opening of the Spirit Gates (3938) clause 1. CardDB is an autoload reached the same way _is_continuous_spell_row
## reaches it; a tree with no CardDB answers false rather than guessing, so a missing table reads as "names nothing".
static func _osg_lists_sacred_beast(duel, idx: int) -> bool:
	if Engine.get_main_loop() == null:
		return false
	var root = Engine.get_main_loop().get("root") as Node
	var db = root.get_node_or_null("CardDB") if root != null else null
	if db == null or not db.has_method("lists_a_sacred_beast"):
		return false
	return bool(db.call("lists_a_sacred_beast", CustomDuelOps.raw_id(duel, idx)))


## True when p controls at least one face-up "Yubel" monster (the archetype by printed name, the same test 3941 clause
## 2 and the Nightmare Pain redirect use). Nightmare Pain's clause 2 is written as "While you control a 'Yubel'
## monster", so the whole restriction hangs on this one answer.
static func has_faceup_yubel(duel, p: int) -> bool:
	p &= 1
	for np_z in 5:
		var np_i: int = CustomDuelOps.zone_idx(duel, p, np_z)
		if np_i != 0 and CustomDuelOps.is_face_up(duel, p, np_z) and CustomDuelOps.name_matches(duel, np_i, "yubel"):
			return true
	return false


## The zone Mature Chronicle (3953) is actually sitting in, given the zone a resolve was handed. An activation that
## resolved with z == -1 (the card was found by id rather than addressed) put its counters on "p:-1:chronicle" while
## the card's own zone was 5..9, and the option then "spent" counters from an empty key. Falls back to the resolve's z
## when the card really is there, so a normal zone-addressed activation is unchanged.
static func _mc_zone(duel, p: int, z: int) -> int:
	if z >= 5 and z <= 9 and CustomDuelOps.zone_id(duel, p & 1, z) == 3953:
		return z
	var found: int = CustomDuelOps.find_zone_of_id(duel, p & 1, 3953, true)
	return found if found >= 0 else z


## Nightmare Pain (3937) clause 3: "Your opponent takes any battle damage you would have taken from battles involving
## your "Yubel" monsters." True when (owner_p, z) holds a face-up "Yubel" monster AND owner_p controls a face-up
## Nightmare Pain. The name test is name_matches(..., "yubel") - the archetype by printed name, the same test 3941's
## clause 2 uses - so it covers every Yubel monster in the pool instead of a hand-maintained id list. Skill Drain is
## NOT consulted: the clause is the Continuous Spell's, and the Spell is not a monster effect.
static func nightmare_pain_redirects(duel, owner_p: int, z: int) -> bool:
	owner_p &= 1
	if z < 0 or z >= 5:
		return false
	var np_idx: int = CustomDuelOps.zone_idx(duel, owner_p, z)
	if np_idx == 0 or not CustomDuelOps.is_face_up(duel, owner_p, z):
		return false
	if not CustomDuelOps.name_matches(duel, np_idx, "yubel"):
		return false
	return CustomDuelOps.has_faceup_id(duel, owner_p, 3937)


## Opening of the Spirit Gates (3938) clause 2: "Once per turn: You can discard 1 card; Special Summon 1 Fiend monster
## with 0 ATK/DEF from your GY." Both the discard and the target are conditions of the activation, so a hand with
## nothing to discard or a GY with no legal Fiend means the effect is not offered at all.
static func _osg_clause2_ok(duel, p: int) -> bool:
	if not CustomDuelOps.can_hopt(duel, p, 3938, 1):
		return false
	if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) < 1:
		return false
	for sg_g in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var sg_gi: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, sg_g)
		if sg_gi != 0 and CustomDuelOps.is_monster(duel, sg_gi) and CustomDuelOps.monster_race(duel, sg_gi) == 3 \
				and CustomDuelOps.base_atk(duel, sg_gi) == 0 and CustomDuelOps.base_def(duel, sg_gi) == 0:
			return true
	return false


## Opening of the Spirit Gates (3938) clause 3: "Once per turn, if you control a Level 10 monster: You can add 1
## Continuous Spell from your GY to your hand." Its own once-per-turn slot, because each clause prints its own. Both
## halves are conditions of the activation: no Level 10 on your board or no Continuous Spell in the GY is not an
## offer with nothing to do, it is no offer at all.
static func _osg_clause3_ok(duel, p: int) -> bool:
	if not CustomDuelOps.can_hopt(duel, p, 3938, 2):
		return false
	if not _osg_lv10(duel, p):
		return false
	return _osg_gy_continuous_spell(duel, p) >= 0


## A face-up Level 10 monster on p's own board. monster_level is the CURRENT Level, not the printed one: the clause
## names the Level the monster has while the effect is activated.
static func _osg_lv10(duel, p: int) -> bool:
	p &= 1
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.is_monster(duel, idx) \
				and CustomDuelOps.monster_level(duel, idx) == 10:
			return true
	return false


## Index in p's GY of a Continuous Spell, or -1. The row read is CustomEffectsMonsters2._is_continuous_spell_row, the
## same CardDB.card_subcategory test 3256 uses for "Normal Spell": the subcategory is a property of the card row, not
## a bit this file can see, and re-deriving it here would be a second reader for one printed fact.
static func _osg_gy_continuous_spell(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx != 0 and CustomEffectsMonsters2._is_continuous_spell_row(duel, idx):
			return i
	return -1


## 2622 Blaze, the equip half, placed only once the cards this sweep destroyed have really left their zones
## (2026-12-26). The printed order is destroy, THEN equip, and the engine clears a destroyed card's zone after the
## resolution that destroyed it, so an equip taken inside that resolution can only use zones that were already
## empty. Measured on the tree before this: one own S/T card swept cost one equip (4 of 5, atk 8000) and two cost
## two (3 of 5, 6000), because free_st_zone refuses a zone the engine has not cleared while count_free_st counts it
## so the "five usable zones" gate still passes. Completing the removal inline instead was measured WRONG - the
## engine's own clear then takes the piece placed in that zone to the GY (atk came back 11000: five equips at 2000
## plus 1000 for the Forbidden One that landed in the GY, 2657's own clause). So this waits, through the primitive
## battle destruction already uses, until every zone the sweep emptied answers empty.
## WAITING ON ZONES, NOT ON ONE CARD, is what the two-own-card cell taught: the engine clears them one at a time,
## and a wait keyed on the first card fired while the second zone still answered occupied (4 of 5 again). And the
## wait is only re-armed while the card is still on its way to the GY: a zone that answers occupied AFTER its card
## is already in the GY is the engine's stale table entry, and deferring on it again fired immediately every tick
## and burned the cell's idle cap (measured).
static func _blaze_equip_after_clear(duel, p: int, ez: int, swept_zones: Array) -> void:
	for e in swept_zones:
		var zp: int = int(e[0])
		var zz: int = int(e[1])
		if CustomDuelOps.zone_idx(duel, zp, zz) != 0:
			var holder: int = CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, zp, zz))
			if CustomDuelOps.find_pile_index_by_id(duel, zp, CustomDuelOps.LOC_GRAVE, holder) < 0:
				CustomDuelOps.defer_until_grave(duel, zp, holder, func() -> void:
					_blaze_equip_after_clear(duel, p, ez, swept_zones))
				return
	# Re-read the gate now that the swept cards have left: this is the printed five unless something else still
	# occupies the row (an immune card the sweep could not take).
	if CustomDuelOps.count_free_st(duel, p) < 5:
		return
	var eq_cnt: int = 0
	for _k in 5:
		var slot: int = CustomDuelOps.free_st_zone(duel, p)
		if slot < 0:
			break
		var fi: int = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, CustomDuelOps.FORBIDDEN_ONE_IDS)
		var floc: int = CustomDuelOps.LOC_HAND
		if fi < 0:
			fi = _find_in_pile(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.FORBIDDEN_ONE_IDS)
			floc = CustomDuelOps.LOC_DECK
		if fi < 0:
			break
		var tz: int = CustomDuelOps.set_st_from_pile(duel, p, floc, fi, p, true)
		if tz >= 0:
			CustomDuelOps.link_equip(duel, p, tz, p, ez)
			eq_cnt += 1
	CustomDuelOps.add_stat_mod(duel, p, ez, eq_cnt * 2000, 0, false)
