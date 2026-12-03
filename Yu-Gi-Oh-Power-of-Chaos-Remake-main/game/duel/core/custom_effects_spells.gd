class_name CustomEffectsSpells
extends RefCounted
## Faithful implementations for all 146 custom Spell cards (2507..3120) across Core and Joey.

const IDS: Array[int] = [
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
	3112, 3114, 3117, 3118, 3119, 3120, 3130, 3132, 3134, 3135, 3137, 3143, 3144, 3155, 3156, 3160, 3161, 3162, 3170, 3171, 3176,
]


## Level Up!: enviar 1 monstruo "LV" boca arriba que controlas al Cementerio; Invocar
## especialmente 1 monstruo de tu mano o Deck nombrado en el texto del enviado, ignorando sus
## condiciones de invocacion. La tabla sale del propio texto de cada monstruo LV del juego
## (los nombres de carta entre comillas de su descripcion).
const LEVEL_UP_TABLE := {
	2508: 2512, 2510: 2511, 2511: 2512, 2512: 2511,
	2591: 2592, 2592: 2593, 2593: 2592,
	2636: 2637, 2637: 2636,
	2640: 2641, 2641: 2642, 2642: 2641,
	2683: 2681,
}


## Zona del monstruo LV que se puede enviar (y cuyo relevo esta en mano o Deck), o -1.
static func _level_up_zone(duel, p: int) -> int:
	for zz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if idx == 0 or not CustomDuelOps.is_face_up(duel, p, zz):
			continue
		var rid: int = CustomDuelOps.zone_id(duel, p, zz)
		if not LEVEL_UP_TABLE.has(rid):
			continue
		if _level_up_relief_available(duel, p, int(LEVEL_UP_TABLE[rid])):
			return zz
	return -1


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
		taken.append(int(pk[1]))
	var flt2 := func(d, idx, i) -> bool: return not (int(idx) in taken) and bool(flt.call(d, idx, i))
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


## Una carta elegida por el jugador de entre varias pilas (por ejemplo "de tu mano o Deck").
## `on_pick` recibe (loc, indice de pila). Sin jugador local (CPU, red, repeticion, sin pantalla) se usa
## `auto` = [loc, indice], la eleccion automatica que hacia el motor antes de que estas cartas preguntaran.
static func _pick_anywhere(duel, p: int, locs: Array, flt: Callable, title: String, auto: Array, on_pick: Callable) -> void:
	var labels: Array = []
	var tokens: Array = []
	for loc in locs:
		for i in CustomDuelOps.matching_pile_indices(duel, p, int(loc), flt):
			labels.append(CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, int(loc), i))))
			tokens.append([int(loc), i])
	if tokens.is_empty():
		return
	var run: Callable = func(tok: Array) -> void:
		on_pick.call(int(tok[0]), int(tok[1]))
	if not CustomDuelOps.ask_pick(duel, p, title, labels, tokens, run):
		run.call([int(auto[0]), int(auto[1])])


## Level Up! (3130): true si el relevo `rid` esta en la mano o el Deck de `p`.
static func _level_up_relief_available(duel, p: int, rid: int) -> bool:
	return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, rid) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, rid) >= 0


## Double Snare (2704): cartas boca arriba cuyo efecto niega efectos de TRAMPA. Skill Drain (2644) niega
## efectos de monstruos, no de Trampas, asi que no es objetivo legal; Ryu Senshi (2741) y Tyrant Dragon (2785) si.
const DOUBLE_SNARE_IDS := [2741, 2780, 2785]


## The Eye of Timaeus (2655): la Fusion que nombra a ESE monstruo ("Dark Magician" -> Amulet Dragon 2506,
## "Dark Magician Girl" -> Dark Magician Girl the Dragon Knight 2542). -1 si no esta en el Deck Extra.
static func _timaeus_fusion_for(duel, p: int, dm_rid: int) -> int:
	var fid: int = 2542 if dm_rid == CustomDuelOps.NATIVE_DARK_MAGICIAN_GIRL else 2506
	return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)


## Dimension Fusion (2547): el rival no es un jugador local aqui, asi que su lado mantiene la eleccion automatica.
static func _dimension_fusion_opp(duel, opp: int) -> void:
	while CustomDuelOps.free_monster_zone(duel, opp) >= 0:
		var bi: int = CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_BANISH, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx))
		if bi < 0:
			break
		CustomDuelOps.special_summon_from_pile(duel, opp, CustomDuelOps.LOC_BANISH, bi, opp)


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


static func can_activate(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	var opp = 1 - p
	var ev := str(ctx.get("event", "free"))
	var pf = CustomDuelOps.pflags(duel, p)
	var t = CustomDuelOps.turn_number(duel)
	if int(pf.get("cannot_activate_st_until_turn", -1)) >= t:
		return false
	if int(pf.get("locked_st_until_ep", -1)) == t:
		return false
	if cid == 3170: # Fifth Hope
		return _fh_gy_count(duel, p) >= 5
	if cid == 3171: # HERO's Bond
		var hb_up: bool = false
		for hb_pl in 2:
			for hb_z in 5:
				if CustomDuelOps.zone_idx(duel, hb_pl, hb_z) != 0 and CustomDuelOps.is_face_up(duel, hb_pl, hb_z) and CustomDuelOps.zone_id(duel, hb_pl, hb_z) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					hb_up = true
		return hb_up and 5 - CustomDuelOps.count_monsters(duel, p, false) >= 2 and CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, _bond_pred()).size() >= 2
	if cid == 3160: # Hero Heart
		return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, false).is_empty()
	if cid == 3161: # Burst Return
		return CustomDuelOps.count_faceup_id(duel, p, 2557) > 0
	if cid == 3162: # Fake Hero
		return CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and not CustomDuelOps.is_extra_deck_monster(d, idx), true) >= 0
	if cid == 3155: # E - Emergency Call
		return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true) >= 0
	if cid == 3156: # A Hero Lives
		return CustomDuelOps.count_monsters(duel, p, true) == 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 4, true) >= 0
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
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and _can_summon_armityle_from_extra(duel, p)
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
		2576, 2577, 2597, 2604, 2610, 2619, 2645, 2646, 2679, 2680, 2697, 2698, 2726, 2753, 2760, 2784, 2788, 2804, 2807, 2810, 2838, 2845, 2846, 2880, 2929, 2930, 2934, 2948, 2949, 2956, 3004, 3009, 3051, 3076, 3078, 3091, 3119, 3120:
			if cid == 2679 and loc == CustomDuelOps.LOC_FIELD_ST:
				return int(CustomDuelOps.zflags(duel, p, z).get("wmc_counters", 0)) > 0
			if cid == 2680 and (loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL):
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
			for zz in 5:
				var idx = CustomDuelOps.zone_idx(duel, p, zz)
				if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.EXODIA_IDS and CustomDuelOps.monster_level(duel, idx) >= 10:
					return true
			return false
		2647: # Smashing Ground
			return CustomDuelOps.count_monsters(duel, opp, true) > 0
		2649: # Soul Crossing
			return CustomDuelOps.can_hopt(duel, p, 2649) and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2] and _find_divine_in_hand(duel, p) >= 0 and (CustomDuelOps.count_monsters(duel, 0, false) + CustomDuelOps.count_monsters(duel, 1, false)) >= 3
		2653: # The Breaking Ruin God
			if loc == CustomDuelOps.LOC_GRAVE:
				return CustomDuelOps.can_hopt(duel, p, 2653, 2) and CustomDuelOps.brg_tribute_trigger(duel, p) and _count_pile_monsters(duel, opp, CustomDuelOps.LOC_GRAVE) > 0
			return CustomDuelOps.can_hopt(duel, p, 2653) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_necrovalley_active(duel) and (_find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [2500]) >= 0 or _find_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, [2500]) >= 0)
		2654: # The Claw of Hermos
			return false # no Fusion Monster in the card pool can only be summoned with The Claw of Hermos
		2655: # The Eye of Timaeus: hace falta el monstruo Y la Fusion que lo nombra en el Deck Extra
			return CustomDuelOps.can_hopt(duel, p, 2655) and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in [34, 2034, 759] and _timaeus_fusion_for(duel, p, CustomDuelOps.raw_id(d, idx)) >= 0, true, false).is_empty()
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
			for ds_pl in 2:
				for ds_id in DOUBLE_SNARE_IDS:
					if CustomDuelOps.has_faceup_id(duel, ds_pl, int(ds_id)):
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
			return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 15 and CustomDuelOps.monster_level(d, idx) <= 4) >= 0
		2727: # Fengsheng Mirror
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		2729, 2755, 2756, 2879, 2897, 2924, 2950, 2964, 3008, 3011, 3016, 3052, 3054, 3079, 3081, 3082, 3096:
			# Una carta ya activada boca arriba en la zona de magias/trampas no se
			# puede volver a activar (evita reutilizar equipos como 3054 o 3081).
			if loc == CustomDuelOps.LOC_FIELD_ST and z >= 5 and z <= 10 and CustomDuelOps.is_face_up(duel, p, z):
				return false
			if cid == 3008 or cid == 3052:
				if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) == 0:
					return false
			return not _choose_equip_target(duel, p, cid).is_empty()
		2736: # The Puppet Magic of Dark Ruler
			return not CustomDuelOps.is_necrovalley_active(duel) and not _puppet_targets(duel, p).is_empty()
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
			return CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_M1 and CustomDuelOps.count_monsters(duel, p, true) > 0
		2793: # Book of Life
			return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_race_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, 2) >= 0 and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE) > 0
		2806: # Reversal Quiz
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0 and (CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) + CustomDuelOps.total_field_cards(duel, p)) > 1
		2808: # Hieroglyph Lithograph
			return CustomDuelOps.can_pay_lp(duel, p, 1000)
		2809: # Different Dimension Capsule
			return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0
		2830: # Book of Taiyou
			return _has_facedown_monster_any(duel)
		2831: # Question
			return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx)) >= 0
		2834: # Timidity
			return true
		2853: # Reasoning (c58577036: needs a Normal Summonable monster in the Deck, else it would mill the whole Deck)
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx)) >= 0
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
			return CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP and not CustomDuelOps.state(duel)["equip_links"].is_empty()
		2904, 3018, 3047, 3053, 3083: # Ritual Spells: needs the Ritual Monster in hand and enough Levels to Tribute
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
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 and (_find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [3070]) >= 0 or _find_in_pile(duel, p, CustomDuelOps.LOC_DECK, [3070]) >= 0)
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
		3095: # Ojama Delta Hurricane!!
			return CustomDuelOps.has_faceup_id(duel, p, 2999) and CustomDuelOps.total_field_cards(duel, opp) > 0
		3110: # Ultra Evolution Pill
			return _has_race_on_field(duel, p, 20, false) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 9) >= 0
		3111: # Multiplication of Ants
			return _has_race_on_field(duel, p, 10, false)
		3114: # Primal Seed
			return (CustomDuelOps.has_faceup_id(duel, 0, 2515) or CustomDuelOps.has_faceup_id(duel, 1, 2515) or CustomDuelOps.has_faceup_id(duel, 0, 2527) or CustomDuelOps.has_faceup_id(duel, 1, 2527)) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH) >= 2
		3117: # D.D. Designator
			return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
		3118: # Gryphon's Feather Duster
			return CustomDuelOps.count_st(duel, p, true) > 1
	return false


static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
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
			CustomDuelOps.zflags(duel, p, hz)["multi_atk_2"] = t)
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
							CustomDuelOps.zflags(duel, p, zz)["fake_hero_turn"] = t))
		return true
	if cid == 3155: # E - Emergency Call: add 1 Elemental HERO from the Deck
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, func(ec_i: int) -> void:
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
		3135: # Inferno Fire Blast: "Target 1 'Red-Eyes B. Dragon' in your Monster Zone" -> el jugador elige cual
			var ifb_pred: Callable = func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NATIVE_RED_EYES
			var ifb_run: Callable = func(pick: Dictionary) -> void:
				CustomDuelOps.damage(duel, opp, CustomDuelOps.base_atk(duel, int(pick["idx"])))
				# "Red-Eyes B. Dragon" cannot attack the turn this card is activated.
				for if_zz in 5:
					if CustomDuelOps.zone_idx(duel, p, if_zz) != 0 and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, p, if_zz)) in CustomDuelOps.NATIVE_RED_EYES:
						CustomDuelOps.set_zflag_net(duel, p, if_zz, "cannot_atk_turn", t)
				CustomDuelOps.pflags(duel, p)["inferno_fire_blast_turn"] = t
			CustomDuelOps.choose_zone_then(duel, p, ifb_pred, true, false, ifb_run, CustomDuelOps.lang_text("اختر تنين العيون الحمراء", "Elige el Dragon de Ojos Rojos", "Choose the Red-Eyes B. Dragon"))
			return true
		3144: # Double Summon: custom_card_effects.double_summon_refresh clears the engine's "already Normal Summoned/Set" flag once
			var ds_pf: Dictionary = CustomDuelOps.pflags(duel, p)
			if int(ds_pf.get("double_summon_turn", -1)) != t:
				ds_pf["double_summon_turn"] = t
			CustomCardEffects.double_summon_refresh(duel, p)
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
		3132: # Red-Eyes Insight: el jugador envia 1 monstruo "Red-Eyes" de la mano O del Deck (su eleccion)
			CustomDuelOps.mark_hopt(duel, p, 3132)
			var ri_flt: Callable = func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes")
			var ri_auto: Array = [-1, -1]
			for ri_aloc: int in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
				var ri_ai: int = CustomDuelOps.choose_pile_card(duel, p, ri_aloc, ri_flt, false)
				if ri_ai >= 0:
					ri_auto = [ri_aloc, ri_ai]
					break
			if int(ri_auto[0]) < 0:
				return true
			_pick_anywhere(duel, p, [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK], ri_flt, CustomDuelOps.lang_text("اختر وحش العيون الحمراء الذي سترسله إلى المقبرة", "Elige el monstruo de Ojos Rojos que enviar al Cementerio", "Choose the Red-Eyes monster to send to the GY"), ri_auto, func(ri_loc: int, ri_i: int) -> void:
				if ri_loc == CustomDuelOps.LOC_HAND:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, ri_i, p, CustomDuelOps.LOC_GRAVE)
				else:
					CustomDuelOps.send_from_deck_to_gy(duel, p, ri_i)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.raw_id(d, idx) != 3132, true, func(ri_t: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ri_t)))
			return true
		3130: # Level Up!: el jugador elige CUAL monstruo "LV" boca arriba envia (antes se tomaba el primero que aparecia)
			var lv_pred: Callable = func(d, pl, zz, idx) -> bool:
				if pl != p or zz >= 5 or not CustomDuelOps.is_face_up(d, pl, zz):
					return false
				var lv_rid: int = CustomDuelOps.raw_id(d, idx)
				if not LEVEL_UP_TABLE.has(lv_rid):
					return false
				return _level_up_relief_available(duel, p, int(LEVEL_UP_TABLE[lv_rid]))
			var lv_run: Callable = func(pick: Dictionary) -> void:
				var lv_zone: int = int(pick["z"])
				var lv_sent: int = CustomDuelOps.zone_id(duel, p, lv_zone)
				var lv_next: int = int(LEVEL_UP_TABLE.get(lv_sent, 0))
				if lv_next == 0:
					return
				CustomDuelOps.send_zone_to_gy(duel, p, lv_zone)
				# Joey: el traslado al Cementerio sigue encolado; invocar despues, con la zona ya libre.
				CustomDuelOps.after_queue(duel, func() -> void:
					var lv_locs: Array[int] = [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]
					for lv_loc: int in lv_locs:
						var lv_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, lv_loc, lv_next)
						if lv_i >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, lv_loc, lv_i, p, true, false)
							return)
			CustomDuelOps.choose_zone_then(duel, p, lv_pred, false, false, lv_run, CustomDuelOps.lang_text("اختر وحش LV الذي سترسله إلى المقبرة", "Elige el monstruo LV que enviar al Cementerio", "Choose the LV monster to send to the GY"))
			return true
		2507: # Ancient Chant
			CustomDuelOps.mark_hopt(duel, p, 2507)
			if loc == CustomDuelOps.LOC_GRAVE:
				CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(ctx.get("pile_i", 0)))
				CustomDuelOps.pflags(duel, p)["ancient_chant_ra_buff_turn"] = t
				return true
			var ri = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2501)
			if ri >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ri)
			else:
				ri = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2501)
				if ri >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, ri)
			CustomDuelOps.pflags(duel, p)["extra_tribute_summon_turn"] = t
			return true
		2517: # Blaze Cannon
			var rz = CustomDuelOps.find_zone_of_id(duel, p, 2501, true)
			if rz >= 0:
				CustomDuelOps.zflags(duel, p, rz)["unaffected_until_turn"] = t
				CustomDuelOps.zflags(duel, p, rz)["blaze_cannon_turn"] = t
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
		2548: # Dimension Fusion Destruction: el jugador elige la Fusion y de donde se destierra cada material
			var df_fusions: Array = []
			for df_fid in [2513, 2514]:
				if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, int(df_fid)) >= 0:
					df_fusions.append(int(df_fid))
			if not df_fusions.is_empty():
				var df_run: Callable = func(df_fid) -> void:
					_dfd_banish_material(duel, p, int(df_fid), 0)
				var df_labels: Array = []
				for df_fid2 in df_fusions:
					df_labels.append(CustomDuelOps.display_name(duel, int(df_fid2)))
				if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("استدع وحش الدمج", "Invoca el monstruo de Fusion", "Special Summon the Fusion Monster"), df_labels, df_fusions, df_run):
					df_run.call(df_fusions[0])
			return true
		2549: # Divine Evolution: "Choose 1 monster you control" -> el jugador elige cual recibe +1000
			var de_pred: Callable = func(d, pl, zz, idx) -> bool:
				if pl != p or zz >= 5 or not CustomDuelOps.is_face_up(d, pl, zz):
					return false
				if bool(CustomDuelOps.zflags(d, pl, zz).get("divine_evolved", false)):
					return false
				return CustomDuelOps.is_divine_beast(d, idx) or CustomDuelOps.raw_id(d, idx) in CustomDuelOps.WICKED_GOD_IDS
			CustomDuelOps.choose_zone_then(duel, p, de_pred, true, false, func(pick: Dictionary) -> void:
				var de_z: int = int(pick["z"])
				CustomDuelOps.zflags(duel, p, de_z)["divine_evolved"] = true
				CustomDuelOps.net_send_flag(duel, p, de_z, "divine_evolved", 1)
				CustomDuelOps.add_stat_mod(duel, p, de_z, 1000, 1000, false))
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
				if CustomDuelOps.can_opt(duel, p, 2576, z) and _has_any_id_on_field(duel, p, [2677, 2589, 2624, 2513, 2514]):
					CustomDuelOps.mark_opt(duel, p, 2576, z)
					CustomDuelOps.draw_replicated(duel, p, 2)
			return true
		2577: # Fallen Paradise of the Sacred Beasts
			if loc == CustomDuelOps.LOC_FIELD_SPELL or loc == CustomDuelOps.LOC_FIELD_ST:
				if CustomDuelOps.can_opt(duel, p, 2577, z) and _has_any_id_on_field(duel, p, CustomDuelOps.SACRED_BEAST_IDS):
					CustomDuelOps.mark_opt(duel, p, 2577, z)
					CustomDuelOps.draw_replicated(duel, p, 2)
			return true
		2579: # Fist of Fate
			CustomDuelOps.mark_hopt(duel, p, 2579)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
				CustomDuelOps.zflags(duel, opp, tgt["z"])["negated"] = true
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
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz):
							CustomDuelOps.destroy_zone(duel, opp, zz))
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
		2607: # Metamorphosis: el jugador elige el Tributo Y la Fusion del mismo nivel del Deck Extra
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(tgt: Dictionary) -> void:
				var mt_lv: int = CustomDuelOps.monster_level(duel, int(tgt["idx"]))
				if CustomDuelOps.tribute_zone(duel, p, tgt["z"]):
					var mt_opts: Array = CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_FUSION, func(d, fidx, _i): return CustomDuelOps.monster_level(d, fidx) == mt_lv)
					if mt_opts.is_empty():
						return
					var mt_labels: Array = []
					for mt_i in mt_opts:
						mt_labels.append(CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, int(mt_i)))))
					var mt_run: Callable = func(mt_fi) -> void:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, int(mt_fi), p)
					if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("استدع وحش دمج 1 بنفس مستوى الوحش الذي تمت التضحية به", "Invoca 1 monstruo de Fusion del mismo nivel que el monstruo sacrificado", "Special Summon 1 Fusion Monster with the same Level as the Tributed monster"), mt_labels, mt_opts, mt_run):
						mt_run.call(mt_opts[0]))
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
						var ri = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.NATIVE_MONSTER_REBORN)
						if ri >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ri)
						else:
							ri = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, CustomDuelOps.NATIVE_MONSTER_REBORN)
							if ri >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, ri))
				var mr_e2: Callable = func() -> void:
					if CustomDuelOps.can_opt(duel, p, 2610, 1):
						CustomDuelOps.mark_opt(duel, p, 2610, 1)
						CustomDuelOps.send_zone_to_gy(duel, p, z)
						CustomDuelOps.pflags(duel, p)["reborn_ra_turn"] = t
				var mr_can1: bool = CustomDuelOps.can_opt(duel, p, 2610, 0) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, mr_pred) >= 0
				var mr_can2: bool = CustomDuelOps.can_opt(duel, p, 2610, 1)
				if mr_can1 and mr_can2:
					# Yes = send a Divine-Beast and add Monster Reborn; No = send this card to the GY (Ra Monster Reborn).
					var mr_q: String = CustomDuelOps.lang_text("إرسال وحش إلهي من اليد لإضافة إحياء الوحش؟ (لا = إرسال هذه البطاقة للمقبرة)", "¿Enviar una Bestia Divina de la mano para añadir Monster Reborn? (No = mandar esta carta al Cementerio)", "Send a Divine-Beast from your hand to add Monster Reborn? (No = send this card to the GY)")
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
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di))
			return true
		2622: # Obliterate!!! Blaze
			var ez = -1
			for zz in 5:
				var idx = CustomDuelOps.zone_idx(duel, p, zz)
				if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.EXODIA_IDS and CustomDuelOps.monster_level(duel, idx) >= 10:
					ez = zz
					break
			if ez >= 0:
				CustomDuelOps.set_zflag_net(duel, p, ez, "pierce", true)
				CustomDuelOps.pay_half_lp(duel, p)
				for pl in 2:
					for sz in range(5, 10):
						if CustomDuelOps.zone_idx(duel, pl, sz) != 0 and not (pl == p and sz == z):
							CustomDuelOps.destroy_zone(duel, pl, sz)
				var eq_cnt = 0
				for _k in 5:
					var slot = CustomDuelOps.free_st_zone(duel, p)
					if slot < 0:
						break
					var fi = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, CustomDuelOps.FORBIDDEN_ONE_IDS)
					var floc = CustomDuelOps.LOC_HAND
					if fi < 0:
						fi = _find_in_pile(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.FORBIDDEN_ONE_IDS)
						floc = CustomDuelOps.LOC_DECK
					if fi < 0:
						break
					var tz = CustomDuelOps.set_st_from_pile(duel, p, floc, fi, p, true)
					if tz >= 0:
						CustomDuelOps.link_equip(duel, p, tz, p, ez)
						eq_cnt += 1
				CustomDuelOps.add_stat_mod(duel, p, ez, eq_cnt * 2000, 0, false)
				CustomDuelOps.set_pflag_net(duel, p, "locked_st_until_ep", t)
			return true
		2645, 2646: # Skyscraper / Skyscraper 2 - Hero City
			if cid == 2646 and CustomDuelOps.can_opt(duel, p, 2646, z) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# c47596607: only an "Elemental HERO" that was destroyed by battle and sent to the GY; el jugador elige cual
				var sk_pred: Callable = func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.was_battle_destroyed(d, p, CustomDuelOps.raw_id(d, idx))
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, sk_pred, true, func(gi: int) -> void:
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
		2654: # The Claw of Hermos
			CustomDuelOps.mark_hopt(duel, p, 2654)
			# The player picks the monster to discard (cost) and the Fusion Monster to Special Summon.
			var ch_mon := func(d, idx, _i): return CustomDuelOps.is_monster(d, idx)
			var ch_any := func(_d, _idx, _i): return true
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_FUSION, ch_any) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ch_mon, false, func(hi: int) -> void:
					CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, ch_any, true, func(fi: int) -> void:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi, p)))
			return true
		2655: # The Eye of Timaeus: el jugador elige el monstruo "Dark Magician"; la Fusion debe ser la que lo nombra
			CustomDuelOps.mark_hopt(duel, p, 2655)
			var tm_pred: Callable = func(d, pl, zz, idx) -> bool:
				if pl != p or zz >= 5 or not CustomDuelOps.is_face_up(d, pl, zz):
					return false
				var tm_rid: int = CustomDuelOps.raw_id(d, idx)
				if not (tm_rid in [34, 2034, 759]):
					return false
				return _timaeus_fusion_for(duel, p, tm_rid) >= 0
			var tm_run: Callable = func(pick: Dictionary) -> void:
				var tm_z: int = int(pick["z"])
				var tm_id: int = CustomDuelOps.raw_id(duel, int(pick["idx"]))
				if _timaeus_fusion_for(duel, p, tm_id) < 0:
					return
				CustomDuelOps.send_zone_to_gy(duel, p, tm_z)
				CustomDuelOps.after_queue(duel, func() -> void:
					var tm_fi: int = _timaeus_fusion_for(duel, p, tm_id)
					if tm_fi >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, tm_fi, p))
			CustomDuelOps.choose_zone_then(duel, p, tm_pred, true, false, tm_run, CustomDuelOps.lang_text("اختر وحش الساحر الأسود", "Elige el monstruo Mago Oscuro", "Choose the Dark Magician monster"))
			return true
		2656: # The Fang of Critias: el jugador elige que copia de la Trampa envia (mano o campo); la Fusion
			# sale de la Trampa elegida (Crush Card -> 2551, Mirror Force -> 2616).
			CustomDuelOps.mark_hopt(duel, p, 2656)
			var fg_labels: Array = []
			var fg_tokens: Array = []
			for fg_pair in [[CustomDuelOps.NATIVE_CRUSH_CARD, 2551], [CustomDuelOps.NATIVE_MIRROR_FORCE, 2616]]:
				var fg_trap: int = int(fg_pair[0])
				var fg_fid: int = int(fg_pair[1])
				if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fg_fid) < 0:
					continue
				for fg_hi in CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, func(d, hidx, _i): return CustomDuelOps.raw_id(d, hidx) == fg_trap):
					fg_labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, fg_trap), CustomDuelOps.lang_text("اليد", "Mano", "hand")])
					fg_tokens.append(["hand", int(fg_hi), fg_fid])
				for fg_z in range(5, 11):
					var fg_zi: int = CustomDuelOps.zone_idx(duel, p, fg_z)
					if fg_zi != 0 and CustomDuelOps.raw_id(duel, fg_zi) == fg_trap:
						fg_labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, fg_trap), CustomDuelOps.lang_text("الملعب", "Campo", "field")])
						fg_tokens.append(["zone", fg_z, fg_fid])
			var fg_run: Callable = func(fg_tok) -> void:
				var fg_t: Array = fg_tok as Array
				var fg_sent: bool = false
				if str(fg_t[0]) == "hand":
					fg_sent = CustomDuelOps.discard_hand_slot(duel, p, int(fg_t[1]), 1) > 0
				else:
					fg_sent = CustomDuelOps.send_zone_to_gy(duel, p, int(fg_t[1]))
				if fg_sent:
					var fg_fid2: int = int(fg_t[2])
					CustomDuelOps.after_queue(duel, func() -> void:
						var fg_fi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fg_fid2)
						if fg_fi >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fg_fi, p))
			if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("أرسل فخًا 1 من يدك أو ملعبك إلى المقبرة", "Enviar 1 Trampa de tu mano o Campo al Cementerio", "Send 1 Trap from your hand or field to the GY"), fg_labels, fg_tokens, fg_run):
				if not fg_tokens.is_empty():
					fg_run.call(fg_tokens[0])
			return true
		2659: # The True Name: el jugador elige el monstruo DIVINO, y si lo añade a la mano o lo Invoca
			CustomDuelOps.mark_hopt(duel, p, 2659)
			# El texto impreso (arabe): "وحشًا 1 بعنصر مقدس" = 1 monstruo de ATRIBUTO DIVINE (7), no la clase Divine-Beast.
			var tn_god_pred: Callable = func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == 7
			var tn_cb := func(decl: int) -> void:
				var dn = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK)
				if dn <= 0:
					return
				if decl < 0:
					decl = CustomDuelOps.auto_declare_deck(duel, p)
				var top_i: int = 0 # top of the Deck is pile index 0
				if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, top_i)) == decl:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, top_i)
					var tn_add: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, tn_god_pred, true, func(god_i: int) -> void:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, god_i))
					var tn_sum: Callable = func() -> void:
						if CustomDuelOps.free_monster_zone(duel, p) < 0:
							tn_add.call()
							return
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, tn_god_pred, true, func(god_i: int) -> void:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, god_i, p))
					CustomDuelOps.optional_one_of(duel, p, [
						CustomDuelOps.lang_text("إضافة الوحش الإلهي إلى يدك؟", "¿Añadir el monstruo DIVINO a tu mano?", "Add the DIVINE monster to your hand?"),
						CustomDuelOps.lang_text("استدعاء الوحش الإلهي استدعاءً خاصًا؟", "¿Invocar especialmente el monstruo DIVINO?", "Special Summon the DIVINE monster?")], [tn_add, tn_sum], 0)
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
				CustomDuelOps.zflags(duel, p, z)["wmc_counters"] = 0
			return true
		2680: # Wedju Temple (a Field Spell: its face-up effect is used from zone 10)
			if (loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL) and CustomDuelOps.can_hopt(duel, p, 2680):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), true, func(hi: int) -> void:
					if CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true) >= 0:
						CustomDuelOps.mark_hopt(duel, p, 2680)
						CustomDuelOps.pick_pile_then(duel, p, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.MILLENNIUM_IDS, true, func(mi: int) -> void:
							CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_DECK, mi, p, true)))
			return true
		2695: # Ookazi
			CustomDuelOps.damage(duel, opp, 800)
			return true
		2697, 2698, 2726, 2753, 2784, 2807, 2834, 2846, 2880, 2930, 2949, 2956, 3004, 3051, 3076, 3078, 3091, 3119, 3120:
			return true
		2704: # Double Snare: "Target 1 face-up card on the field that negates Trap effects" -> el jugador elige cual
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in DOUBLE_SNARE_IDS, true, true, func(tgt: Dictionary) -> void:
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
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 15 and CustomDuelOps.monster_level(d, idx) <= 4, true, func(wi: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, wi))
			return true
		2727: # Fengsheng Mirror
			# c37406863: you look at the opponent's hand and select the Spirit monster to discard.
			CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SPIRIT_IDS, true, func(si: int) -> void:
				CustomDuelOps.discard_hand_slot(duel, opp, si, 1))
			return true
		2729, 2755, 2756, 2879, 2897, 2924, 2950, 2964, 3008, 3011, 3016, 3052, 3054, 3079, 3081, 3082, 3096:
			var eq_cost: bool = cid == 3008 or cid == 3052
			if eq_cost and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) == 0:
				return false
			# The local human player picks the monster (choose_zone_then: Yes = this one, No = next); CPU, net and
			# replays keep the automatic pick.
			var eq_pred: Callable = _equip_target_pred(p, cid)
			var eq_on_pick: Callable = func(tgt: Dictionary) -> void:
				CustomDuelOps.link_equip(duel, p, z, tgt["p"], tgt["z"])
				CustomDuelOps.apply_equip_flags(duel, cid, int(tgt["p"]), int(tgt["z"]))
				if cid == 2756:
					# Heart of Clear Water: destroyed if the equipped monster has 1300 ATK or more.
					if CustomDuelOps.eff_atk(duel, tgt["p"], tgt["z"]) >= 1300:
						CustomDuelOps.destroy_zone(duel, p, z)
			if eq_cost:
				# "Discard 1 card" cost: the player picks the card, then the monster to equip.
				CustomDuelOps.discard_cost(duel, p, func() -> void: CustomDuelOps.choose_zone_then(duel, p, eq_pred, true, false, eq_on_pick))
			else:
				CustomDuelOps.choose_zone_then(duel, p, eq_pred, true, false, eq_on_pick)
			return true
		2736: # The Puppet Magic of Dark Ruler: el jugador elige el demonio objetivo del Cementerio
			# y el set de monstruos boca arriba a desterrar (suma exacta de niveles).
			var pm_targets: Array = _puppet_targets(duel, p)
			if not pm_targets.is_empty():
				var pm_labels: Array = []
				for pm_t in pm_targets:
					pm_labels.append("%s (%s %d)" % [CustomDuelOps.display_name(duel, int(pm_t["id"])), CustomDuelOps.lang_text("مستوى", "Nv", "Lv"), int(pm_t["lv"])])
				var pm_on_target: Callable = func(pm_pick) -> void:
					var pm_tid: int = int((pm_pick as Dictionary)["id"])
					var pm_lv: int = int((pm_pick as Dictionary)["lv"])
					var pm_combos: Array = _puppet_combos(duel, p, pm_lv)
					if pm_combos.is_empty():
						return
					var pm_clabels: Array = []
					for pm_cb in pm_combos:
						var pm_parts: Array = []
						for pm_z in (pm_cb as Array):
							var pm_zi: int = CustomDuelOps.zone_idx(duel, p, int(pm_z))
							pm_parts.append("%s (%s %d)" % [CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, pm_zi)), CustomDuelOps.lang_text("مستوى", "Nv", "Lv"), CustomDuelOps.monster_level(duel, pm_zi)])
						pm_clabels.append(" + ".join(pm_parts))
					var pm_on_set: Callable = func(pm_zs) -> void:
						for pm_z2 in (pm_zs as Array):
							CustomDuelOps.banish_zone(duel, p, int(pm_z2))
						CustomDuelOps.after_queue(duel, func() -> void:
							var pm_gi: int = _find_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, [pm_tid])
							if pm_gi >= 0:
								CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, pm_gi, p))
					if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("استبعد وحوشا مكشوفة مجموع مستوياتها مساو لمستوى ذلك الوحش", "Destierra monstruos boca arriba cuyos niveles sumen el de ese monstruo", "Banish face-up monsters whose total Levels equal that monster's"), pm_clabels, pm_combos, pm_on_set):
						pm_on_set.call(pm_combos[0])
				if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("استهدف وحش شيطان 1 في مقبرتك", "Elige 1 monstruo Demonio en tu Cementerio", "Target 1 Fiend monster in your GY"), pm_labels, pm_targets, pm_on_target):
					pm_on_target.call(pm_targets[0])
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
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz >= 5 and zz != z and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_spell(d, idx), true, false, func(tgt: Dictionary) -> void:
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
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, false, func(tgt: Dictionary) -> void:
				CustomDuelOps.set_zflag_net(duel, p, int(tgt["z"]), "bandit_discard_turn", t))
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
		2804: # Call of the Mummy: el jugador elige cual Zombi de la mano
			if loc == CustomDuelOps.LOC_FIELD_ST and CustomDuelOps.can_opt(duel, p, 2804, z) and CustomDuelOps.count_monsters(duel, p, false) == 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 2, true, func(zi: int) -> void:
					CustomDuelOps.mark_opt(duel, p, 2804, z)
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, zi, p))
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
				CustomDuelOps.zflags(duel, p, z)["capsule_card_id"] = CustomDuelOps.raw_id(duel, bidx)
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
					CustomDuelOps.pick_pile_then(duel, opp, opp, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) == decl, true, func(mi: int) -> void:
						CustomDuelOps.add_from_pile_to_hand(duel, opp, CustomDuelOps.LOC_DECK, mi))
				else:
					var mi2: int = CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx), false)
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
		2902: # Combination Attack: el jugador elige CUAL monstruo equipado con Union ataca otra vez
			var ca_cands: Array = []
			var ca_links: Dictionary = CustomDuelOps.state(duel)["equip_links"]
			for ca_k in ca_links.keys():
				var ca_parts: PackedStringArray = str(ca_k).split(":")
				if ca_parts.size() < 2 or int(ca_parts[0]) != p:
					continue
				var ca_eq_z: int = int(ca_parts[1])
				if CustomDuelOps.zone_id(duel, p, ca_eq_z) in CustomDuelOps.UNION_IDS and CustomDuelOps.free_monster_zone(duel, p) >= 0:
					ca_cands.append({"eq_z": ca_eq_z, "link": ca_links[ca_k]})
			var ca_run: Callable = func(pick_c: Dictionary) -> void:
				var eq_z: int = int(pick_c["eq_z"])
				var link: Dictionary = pick_c["link"]
				var mz = CustomDuelOps.activate_trap_as_monster(duel, p, eq_z, CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, eq_z)), CustomDuelOps.base_def(duel, CustomDuelOps.zone_idx(duel, p, eq_z)))
				if mz >= 0:
					CustomDuelOps.state(duel)["trap_monsters"].erase("%d:%d" % [p, mz])
				CustomDuelOps.zflags(duel, link["target_p"], link["target_z"])["max_attacks"] = 2
			if not ca_cands.is_empty():
				var ca_labels: Array = []
				for ca_c in ca_cands:
					ca_labels.append(CustomDuelOps.display_name(duel, CustomDuelOps.zone_id(duel, p, int(ca_c["eq_z"]))))
				if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("اختر وحش الاتحاد", "Elige el monstruo de Union", "Choose the Union monster"), ca_labels, ca_cands, ca_run):
					ca_run.call(ca_cands[0])
			return true
		2904, 3018, 3047, 3053, 3083: # Ritual Spells (also synced natively via sync_ritual_table)
			_resolve_ritual_spell(duel, p, cid)
			return true
		2918: # Double Spell: el jugador elige la Magia que descarta y la Magia del Cementerio del rival que copia
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and not CustomDuelOps.is_necrovalley_active(duel):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx), true, func(hs: int) -> void:
					CustomDuelOps.discard_hand_slot(duel, p, hs)
					CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx), true, func(gs: int) -> void:
						var g_cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gs))
						if handles(g_cid):
							resolve(duel, p, g_cid, loc, z, ctx)))
			return true
		2921: # Mega Ton Magical Cannon
			CustomDuelOps.remove_spell_counters_pick(duel, p, 10, func(ok: bool) -> void:
				if ok:
					for zz in 11:
						if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
							CustomDuelOps.destroy_zone(duel, opp, zz))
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
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(tgt: Dictionary) -> void:
						CustomDuelOps.banish_zone(duel, tgt["p"], tgt["z"])))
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
		2984: # Spellbook Organization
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
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					CustomDuelOps.net_set_pflag(duel, p, CustomDuelOps.PF_COST_DOWN, t))
			return true
		3013: # Spell Reproduction: the player chooses the 2 Spells to send, then the Spell in the GY
			var sr_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_spell(d, idx)
			_pick_n_piles(duel, p, CustomDuelOps.LOC_HAND, sr_flt, 2, func(picked: Array) -> void:
				if picked.size() < 2:
					return
				var sr_sl: Array = []
				for sr_pk in picked:
					sr_sl.append(int(sr_pk[0]))
				sr_sl.sort()
				sr_sl.reverse()
				for sr_i in sr_sl:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, int(sr_i), p, CustomDuelOps.LOC_GRAVE)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, sr_flt, true, func(si: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, si)))
			return true
		3017: # Falling Down
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(tgt: Dictionary) -> void:
				var tz: int = CustomDuelOps.change_control(duel, opp, int(tgt["z"]), p, false)
				if tz >= 0:
					CustomDuelOps.link_equip(duel, p, z, p, tz))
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
			# "Any number of Dark Scorpion monsters, 1 copy of each": when there are fewer free zones than candidates the player
			# picks which ones (one prompt per summon, a name already summoned is not offered again).
			var ms_done: Array = []
			var ms_step: Array = [null]
			ms_step[0] = func() -> void:
				if CustomDuelOps.free_monster_zone(duel, p) < 0:
					return
				var ms_pred := func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in [2836, 2894, 3032, 3049, 3061] and not (CustomDuelOps.raw_id(d, idx) in ms_done)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ms_pred, true, func(hi: int) -> void:
					ms_done.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)))
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p)
					CustomDuelOps.after_queue(duel, func() -> void: (ms_step[0] as Callable).call()))
			(ms_step[0] as Callable).call()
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
		3095: # Ojama Delta Hurricane!!
			for zz in 11:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
					CustomDuelOps.destroy_zone(duel, opp, zz)
			return true
		3110: # Ultra Evolution Pill: sacrifica 1 Reptil (elige el jugador) y despues elige cual Dinosaurio de la mano
			if _find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 9) >= 0:
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.monster_race(d, idx) == 20, false, false, func(sac: Dictionary) -> void:
					if CustomDuelOps.tribute_zone(duel, p, int(sac["z"])):
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 9, true, func(di: int) -> void:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, di, p)))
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
				if decl == -2 and hc > 0: # no dialog possible (CPU/headless): keep the old automatic hit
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


static func on_standby_tick(duel, tp: int) -> void:
	for pl in 2:
		if pl == tp: # Wave-Motion Cannon: each face-up copy counts its own Standby Phases
			for wz in range(5, 11):
				if CustomDuelOps.zone_idx(duel, pl, wz) != 0 and CustomDuelOps.is_face_up(duel, pl, wz) and CustomDuelOps.zone_id(duel, pl, wz) == 2679:
					var c := int(CustomDuelOps.zflags(duel, pl, wz).get("wmc_counters", 0)) + 1
					CustomDuelOps.zflags(duel, pl, wz)["wmc_counters"] = c
		if CustomDuelOps.has_faceup_id(duel, pl, 2838) and pl != tp: # Mirage of Nightmare
			var need = 4 - CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND)
			if need > 0:
				var drawn = CustomDuelOps.draw(duel, pl, need)
				CustomDuelOps.pflags(duel, pl)["mirage_discard"] = drawn
		if CustomDuelOps.has_faceup_id(duel, pl, 2838) and pl == tp:
			var md := int(CustomDuelOps.pflags(duel, pl).get("mirage_discard", 0))
			if md > 0:
				CustomDuelOps.pflags(duel, pl)["mirage_discard"] = 0
				CustomDuelOps.discard_random(duel, pl, md)
		if CustomDuelOps.has_faceup_id(duel, pl, 2845) and pl == tp: # Dark Snake Syndrome
			var sz = CustomDuelOps.find_zone_of_id(duel, pl, 2845, true)
			if sz >= 0:
				var dmg := int(CustomDuelOps.zflags(duel, pl, sz).get("snake_dmg", 200))
				CustomDuelOps.damage(duel, 0, dmg)
				CustomDuelOps.damage(duel, 1, dmg)
				CustomDuelOps.zflags(duel, pl, sz)["snake_dmg"] = mini(16000, dmg * 2)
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


static func on_end_phase(duel, tp: int) -> void:
	var t = CustomDuelOps.turn_number(duel)
	for pl in 2:
		if int(CustomDuelOps.pflags(duel, pl).get("super_rejuv_turn", -1)) == t:
			var d_cnt := int(CustomDuelOps.pflags(duel, pl).get("dragons_discarded_turn", 0))
			# net: las fases corren en las dos maquinas; roba solo la del dueno y draw_replicated (op 0) lleva las cartas.
			if d_cnt > 0 and not CustomDuelOps.net_remote_owner(duel, pl):
				CustomDuelOps.draw_replicated(duel, pl, d_cnt)
		if CustomDuelOps.has_faceup_id(duel, pl, 2788) and pl == tp: # Spiritual Energy Settle Machine
			var sz = CustomDuelOps.find_zone_of_id(duel, pl, 2788, true)
			if sz >= 0:
				if CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND) == 0:
					CustomDuelOps.destroy_zone(duel, pl, sz)
				else:
					CustomDuelOps.discard_cost(duel, pl, func() -> void: pass) # the controller picks the card to discard


static func on_continuous_enforce(duel) -> void:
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
	if CustomDuelOps.has_faceup_id(duel, 0, 2597) or CustomDuelOps.has_faceup_id(duel, 1, 2597):
		_apply_level_limit_b(duel)


static func _apply_level_limit_b(duel) -> void:
	for pl in 2:
		for zz in 5:
			var idx = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.monster_level(duel, idx) >= 4 and CustomDuelOps.is_atk_pos(duel, pl, zz):
				CustomDuelOps.change_position(duel, pl, zz, 1, 1)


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


static func _find_in_pile(duel, p: int, loc: int, ids: Array) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in ids)


## The Puppet Magic of Dark Ruler: a Fiend in the GY plus face-up monsters you control whose Levels add up exactly to its Level.
## The Puppet Magic of Dark Ruler (2736): demonios del Cementerio de `p` con al menos un set legal
## de monstruos boca arriba propios cuya suma de niveles es exactamente su nivel. Mayor nivel primero
## (esa era la eleccion automatica anterior).
static func _puppet_targets(duel, p: int) -> Array:
	var out: Array = []
	for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var gidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		if not CustomDuelOps.is_monster(duel, gidx) or CustomDuelOps.monster_race(duel, gidx) != 3:
			continue
		var need: int = CustomDuelOps.monster_level(duel, gidx)
		if need <= 0:
			continue
		if _puppet_combos(duel, p, need).is_empty():
			continue
		out.append({"id": CustomDuelOps.raw_id(duel, gidx), "lv": need})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["lv"]) > int(b["lv"]))
	return out


## Todos los sets de zonas de monstruos boca arriba de `p` cuyos niveles suman exactamente `need`.
static func _puppet_combos(duel, p: int, need: int) -> Array:
	var field_zs: Array = []
	var field_lv: Array = []
	for zz in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and CustomDuelOps.is_face_up(duel, p, zz):
			field_zs.append(zz)
			field_lv.append(CustomDuelOps.monster_level(duel, fidx))
	var out: Array = []
	for mask in range(1, 1 << field_zs.size()):
		var sum: int = 0
		var zs: Array = []
		for b in field_zs.size():
			if mask & (1 << b):
				sum += int(field_lv[b])
				zs.append(field_zs[b])
		if sum == need:
			out.append(zs)
	return out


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
	_soul_crossing_step(duel, p, gi, use_opp, 0, false, [])


## One tribute at a time: the player picks each monster to tribute (own, and the opponent's when allowed).
## Headless/CPU/net keep the old order (opponent first, then own) because choose_zone_then falls back to its best candidate.
static func _soul_crossing_step(duel, p: int, gi: int, use_opp: bool, tribs: int, used_opp: bool, done: Array) -> void:
	p &= 1
	var opp: int = 1 - p
	if tribs >= 3:
		var cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, gi))
		var mz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, gi, p)
		if mz < 0:
			return
		CustomCardEffects.on_summon_or_flip(duel, p, mz, cid, "tribute")
		if used_opp:
			CustomDuelOps.sc_apply_lock(duel, p)
		return
	var filt := func(_d, pl, zz, _idx) -> bool:
		return zz < 5 and not ([pl, zz] in done) and (pl == p or (use_opp and pl == opp))
	CustomDuelOps.choose_zone_then(duel, p, filt, false, use_opp, func(t: Dictionary) -> void:
		var tp: int = int(t["p"])
		if CustomDuelOps.tribute_zone(duel, tp, int(t["z"])):
			_soul_crossing_step(duel, p, gi, use_opp, tribs + 1, used_opp or tp == opp, done + [[tp, int(t["z"])]]),
		CustomDuelOps.lang_text("اختر وحشًا للتضحية", "Elige un monstruo para el Sacrificio", "Choose a monster to Tribute"))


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


static func _can_summon_armityle_from_extra(duel, p: int) -> bool:
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, 2513) < 0 and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, 2514) < 0:
		return false
	for mid in [2677, 2589, 2624]:
		if CustomDuelOps.find_zone_of_id(duel, p, mid, false) < 0 and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, mid) < 0 and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, mid) < 0:
			return false
	return true


## Dimension Fusion Destruction (2548): paso `step` (0..2): el jugador elige de donde se destierra
## cada material (campo, mano o Cementerio); con una sola copia posible se usa sin preguntar. Tras el
## tercero se invoca la Fusion elegida con su proteccion de daño de batalla.
static func _dfd_banish_material(duel, p: int, fid: int, step: int) -> void:
	var mids: Array = [2677, 2589, 2624]
	if step >= mids.size():
		var fi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
		if fi >= 0:
			var mz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi, p)
			if mz >= 0:
				CustomDuelOps.zflags(duel, p, mz)["no_battle_dmg_to_controller"] = true
				CustomDuelOps.net_send_flag(duel, p, mz, "no_battle_dmg_to_controller", 1)
		return
	var mid: int = int(mids[step])
	var labels: Array = []
	var tokens: Array = []
	for zz in 5:
		var zi: int = CustomDuelOps.zone_idx(duel, p, zz)
		if zi != 0 and CustomDuelOps.raw_id(duel, zi) == mid:
			labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, mid), CustomDuelOps.lang_text("الملعب", "Campo", "field")])
			tokens.append(["zone", zz])
	for hi in CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, func(d, hidx, _i): return CustomDuelOps.raw_id(d, hidx) == mid):
		labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, mid), CustomDuelOps.lang_text("اليد", "Mano", "hand")])
		tokens.append(["hand", int(hi)])
	for gi in CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_GRAVE, func(d, gidx, _i): return CustomDuelOps.raw_id(d, gidx) == mid):
		labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, mid), CustomDuelOps.lang_text("المقبرة", "Cementerio", "GY")])
		tokens.append(["gy", int(gi)])
	if tokens.is_empty():
		return
	var next: Callable = func(tok) -> void:
		var t: Array = tok as Array
		if str(t[0]) == "zone":
			CustomDuelOps.banish_zone(duel, p, int(t[1]))
		elif str(t[0]) == "hand":
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_HAND, int(t[1]))
		else:
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(t[1]))
		_dfd_banish_material(duel, p, fid, step + 1)
	if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("استبعد مادة الدمج من يدك أو ملعبك أو مقبرتك", "Destierra el material de tu mano, Campo o Cementerio", "Banish the material from your hand, field or GY"), labels, tokens, next):
		next.call(tokens[0])


static func _consume_materials_anywhere(duel, p: int, ids: Array, banish_them: bool) -> bool:
	for mid in ids:
		var zz = CustomDuelOps.find_zone_of_id(duel, p, mid, false)
		if zz >= 0:
			if banish_them:
				CustomDuelOps.banish_zone(duel, p, zz)
			else:
				CustomDuelOps.send_zone_to_gy(duel, p, zz)
			continue
		var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, mid)
		if hi >= 0:
			if banish_them:
				CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi)
			else:
				CustomDuelOps.discard_hand_slot(duel, p, hi)
			continue
		var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, mid)
		if gi >= 0 and banish_them:
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			continue
		return false
	return true


## Miracle Fusion: Fusion Summon 1 "Elemental HERO" Fusion Monster from the Extra Deck, banishing the Fusion
## Materials listed on it from the field or the GY. Devuelve las fuentes de los materiales de la receta `fid`
## como [[true si es campo, zona o indice de Cementerio], ...], o [] si no se puede. Primero se usan los del
## Cementerio (para no perder monstruos del campo).
static func _miracle_sources(duel, p: int, fid: int, forced: Array = []) -> Array:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if recipe.is_empty() or not (fid in CustomDuelOps.ELEMENTAL_HERO_IDS):
		return []
	var out: Array = []
	var used_gy: Array = []
	var used_z: Array = []
	var first_idx: int = 0
	var msi: int = -1
	for spec: int in recipe:
		msi += 1
		var found: Array = []
		if msi < forced.size():
			found = forced[msi]
		for gi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
			if not found.is_empty():
				break
			var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			if not (gi in used_gy) and _miracle_match(duel, gx, spec, false, first_idx):
				found = [false, gi, gx]
				break
		if found.is_empty():
			for zz in 5:
				var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
				if zx != 0 and not (zz in used_z) and CustomDuelOps.is_face_up(duel, p, zz) and _miracle_match(duel, zx, spec, true, first_idx):
					found = [true, zz, zx]
					break
		if found.is_empty():
			return []
		if found[0]:
			used_z.append(found[1])
		else:
			used_gy.append(found[1])
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	return out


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
	_fusion_pick_sources(duel, p, fid, true, [], func(srcs: Array) -> void:
		_miracle_apply(duel, p, fid, srcs))


## The player picks every Fusion Material (Miracle Fusion: field or GY; Red-Eyes Fusion: field, hand or Deck).
## Only copies that still let the rest of the recipe be completed are offered; identical copies in the same place count once.
static func _fusion_cands(duel, p: int, fid: int, miracle: bool, forced: Array) -> Array:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	var k: int = forced.size()
	if k >= recipe.size():
		return []
	var spec: int = int(recipe[k])
	var first_idx: int = 0
	var used_gy: Array = []
	var used_z: Array = []
	var used_keys: Array = []
	if k > 0:
		first_idx = int(forced[0][2])
	for fr: Array in forced:
		if miracle:
			if fr[0]:
				used_z.append(int(fr[1]))
			else:
				used_gy.append(int(fr[1]))
		else:
			used_keys.append(fr[3])
	var raw: Array = []
	if miracle:
		for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
			var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			if not (gi in used_gy) and _miracle_match(duel, gx, spec, false, first_idx):
				raw.append([false, gi, gx])
		for zz in 5:
			var zx: int = CustomDuelOps.zone_idx(duel, p, zz)
			if zx != 0 and not (zz in used_z) and CustomDuelOps.is_face_up(duel, p, zz) and _miracle_match(duel, zx, spec, true, first_idx):
				raw.append([true, zz, zx])
	else:
		for zz in 5:
			var zx2: int = CustomDuelOps.zone_idx(duel, p, zz)
			var zkey: String = "z:%d" % zz
			if zx2 != 0 and not (zkey in used_keys) and CustomDuelOps.is_face_up(duel, p, zz) and _miracle_match(duel, zx2, spec, true, first_idx):
				raw.append([0, zz, zx2, zkey])
		for loc: int in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
			for i in CustomDuelOps.pile_count(duel, p, loc):
				var cx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
				var key: String = "%d:%d" % [loc, i]
				if not (key in used_keys) and _miracle_match(duel, cx, spec, false, first_idx):
					raw.append([2 if loc == CustomDuelOps.LOC_DECK else 1, i, cx, key])
	var out: Array = []
	var seen: Array = []
	for c: Array in raw:
		var place: String = str(c[0])
		var sig: String = "%s:%d" % [place, CustomDuelOps.raw_id(duel, int(c[2]))]
		if sig in seen:
			continue
		var ok: bool = not (_miracle_sources(duel, p, fid, forced + [c]) if miracle else _red_eyes_sources(duel, p, fid, forced + [c])).is_empty()
		if ok:
			seen.append(sig)
			out.append(c)
	return out


static func _fusion_pick_sources(duel, p: int, fid: int, miracle: bool, forced: Array, done: Callable) -> void:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if forced.size() >= recipe.size():
		done.call(forced)
		return
	var cands: Array = _fusion_cands(duel, p, fid, miracle, forced)
	if cands.is_empty():
		var auto_srcs: Array = _miracle_sources(duel, p, fid, forced) if miracle else _red_eyes_sources(duel, p, fid, forced)
		if not auto_srcs.is_empty():
			done.call(auto_srcs)
		return
	var step: Callable = func(c) -> void:
		_fusion_pick_sources(duel, p, fid, miracle, forced + [c], done)
	if cands.size() == 1:
		step.call(cands[0])
		return
	var labels: Array = []
	for c: Array in cands:
		var where: String
		if miracle:
			where = CustomDuelOps.lang_text("الملعب", "Campo", "field") if c[0] else CustomDuelOps.lang_text("المقبرة", "Cementerio", "GY")
		else:
			where = [CustomDuelOps.lang_text("الملعب", "Campo", "field"), CustomDuelOps.lang_text("اليد", "Mano", "hand"), CustomDuelOps.lang_text("المجموعة", "Mazo", "Deck")][int(c[0])]
		labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, int(c[2]))), where])
	if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("اختر مادة الدمج", "Elige el material de Fusion", "Choose the Fusion Material"), labels, cands, step):
		step.call(cands[0])


static func _miracle_apply(duel, p: int, fid: int, srcs: Array) -> void:
	if srcs.is_empty():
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
static func _red_eyes_sources(duel, p: int, fid: int, forced: Array = []) -> Array:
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
	var rsi: int = -1
	for spec: int in recipe:
		rsi += 1
		var found: Array = []
		if rsi < forced.size():
			found = forced[rsi]
		for zz in 5:
			if not found.is_empty():
				break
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
	_fusion_pick_sources(duel, p, fid, false, [], func(srcs: Array) -> void:
		_red_eyes_apply(duel, p, fid, srcs))


static func _red_eyes_apply(duel, p: int, fid: int, srcs: Array) -> void:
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
	CustomDuelOps.pflags(duel, p)["cannot_summon_until_turn"] = CustomDuelOps.turn_number(duel)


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
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, 2551) >= 0 and (_find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [CustomDuelOps.NATIVE_CRUSH_CARD]) >= 0 or CustomDuelOps.find_zone_of_id(duel, p, CustomDuelOps.NATIVE_CRUSH_CARD, false) >= 0):
		return 2551
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, 2616) >= 0 and (_find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [CustomDuelOps.NATIVE_MIRROR_FORCE]) >= 0 or CustomDuelOps.find_zone_of_id(duel, p, CustomDuelOps.NATIVE_MIRROR_FORCE, false) >= 0):
		return 2616
	# Tyrant Burst Dragon (2676) needs "Tyrant Wing", which is not in the card pool: it cannot be summoned.
	return -1


static func _equip_target_pred(p: int, cid: int) -> Callable:
	return func(d, pl, zz, idx):
		if zz >= 5 or not CustomDuelOps.is_face_up(d, pl, zz):
			return false
		# Official text: these equips take ANY face-up monster on either side; only the typed ones are limited to the controller.
		if pl != p and cid in [2729, 2879, 3011, 3096]:
			return false
		match cid:
			2729: return CustomDuelOps.monster_race(d, idx) == 15
			2879: return CustomDuelOps.eff_atk(d, pl, zz) <= 1000
			3011: return CustomDuelOps.monster_race(d, idx) == 17
			3096: return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NINJA_IDS
		return true


static func _choose_equip_target(duel, p: int, cid: int) -> Dictionary:
	return CustomDuelOps.choose_zone(duel, p, _equip_target_pred(p, cid), true, false)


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
			return {"ri": ri, "zs": zs, "ids": ids, "r_id": CustomDuelOps.raw_id(duel, r_idx), "need": need, "cand": cand.slice(0, n)}
	return {}


static func _can_ritual(duel, p: int, cid: int) -> bool:
	if cid == 3053:
		return not _abyss_plan(duel, p).is_empty()
	var ids: Array = []
	match cid:
		2904: ids = [2966]
		3018: ids = [3046]
		3047: ids = [3071]
		3053: ids = [3084]
		3083: ids = [3084]
	var ri: int = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, ids)
	if ri < 0:
		return false
	var need: int = CustomDuelOps.monster_level(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, ri))
	if need <= 0:
		return false
	var sum: int = 0
	for zz in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and not bool(CustomDuelOps.zflags(duel, p, zz).get("cannot_tribute", false)):
			sum += CustomDuelOps.monster_level(duel, fidx)
	for hs in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if hs == ri:
			continue
		var h_cidx: int = CustomDuelOps.card_idx(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hs)))
		if h_cidx > 0 and CustomDuelOps.is_monster(duel, h_cidx) and not CustomDuelOps.is_extra_deck_monster(duel, h_cidx):
			sum += CustomDuelOps.monster_level(duel, h_cidx)
	return sum >= need


## Ritual materials are the player's choice (they were picked by the game: field in zone order, then the cheapest hand set).
## cand = [[kind(0 field zone, 1 hand), ref, level, raw id]]; exact = the Levels must add up exactly (Contract with the Abyss).
## Offers only cards that still allow a legal completion. Returns false when no prompt is available (CPU/replay/headless).
static func _ritual_pick_materials(duel, p: int, cand: Array, need: int, exact: bool, on_done: Callable) -> bool:
	var chosen: Array = []  # indexes into cand
	var step: Array = [null]
	step[0] = func() -> void:
		var total: int = 0
		for ci in chosen:
			total += int(cand[ci][2])
		if total >= need:
			var zs: Array = []
			var ids: Array = []
			for ci2 in chosen:
				if int(cand[ci2][0]) == 0:
					zs.append(int(cand[ci2][1]))
				else:
					ids.append(int(cand[ci2][3]))
			on_done.call(zs, ids)
			return
		var labels: Array = []
		var tokens: Array = []
		for k in cand.size():
			if chosen.has(k):
				continue
			var rest: Array = []
			for k2 in cand.size():
				if k2 != k and not chosen.has(k2):
					rest.append(int(cand[k2][2]))
			var base: int = total + int(cand[k][2])
			if not _ritual_completable(rest, need - base, exact):
				continue
			var nm: String
			if int(cand[k][0]) == 0:
				nm = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, p, int(cand[k][1]))))
			else:
				nm = CustomDuelOps.display_name(duel, int(cand[k][3]))
			labels.append("%s  Lv %d" % [nm, int(cand[k][2])])
			tokens.append(k)
		if tokens.is_empty():
			return
		var title: String = CustomDuelOps.lang_text("اختر مادة الطقس (%d من %d)" % [total, need], "Elige un material del Ritual (%d de %d)" % [total, need], "Choose a Ritual material (Levels %d of %d)" % [total, need])
		var on_mat := func(tok) -> void:
			chosen.append(int(tok))
			CustomDuelOps.after_queue(duel, func() -> void: (step[0] as Callable).call())
		if not CustomDuelOps.ask_pick(duel, p, title, labels, tokens, on_mat):
			# a single legal card is forced (no prompt); several would have prompted, so this is the no-screen case
			on_mat.call(tokens[0])
	# the first prompt decides whether a screen exists at all
	var probe_total: int = 0
	var first_labels: Array = []
	var first_tokens: Array = []
	for k in cand.size():
		var rest0: Array = []
		for k2 in cand.size():
			if k2 != k:
				rest0.append(int(cand[k2][2]))
		if _ritual_completable(rest0, need - int(cand[k][2]), exact):
			var nm0: String
			if int(cand[k][0]) == 0:
				nm0 = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, p, int(cand[k][1]))))
			else:
				nm0 = CustomDuelOps.display_name(duel, int(cand[k][3]))
			first_labels.append("%s  Lv %d" % [nm0, int(cand[k][2])])
			first_tokens.append(k)
	if first_tokens.is_empty():
		return false
	var title0: String = CustomDuelOps.lang_text("اختر مادة الطقس (0 من %d)" % need, "Elige un material del Ritual (0 de %d)" % need, "Choose a Ritual material (Levels 0 of %d)" % need)
	return CustomDuelOps.ask_pick(duel, p, title0, first_labels, first_tokens, func(tok0) -> void:
		chosen.append(int(tok0))
		CustomDuelOps.after_queue(duel, func() -> void: (step[0] as Callable).call()))


## Can some subset of `lvs` still add up to `missing` (exact) or at least `missing`?
static func _ritual_completable(lvs: Array, missing: int, exact: bool) -> bool:
	if exact and missing < 0:
		return false
	if missing <= 0:
		return true
	if not exact:
		var t: int = 0
		for l in lvs:
			t += int(l)
		return t >= missing
	var reach: Dictionary = {0: true}
	for l2 in lvs:
		var nxt: Dictionary = reach.duplicate()
		for r in reach.keys():
			if int(r) + int(l2) <= missing:
				nxt[int(r) + int(l2)] = true
		reach = nxt
	return reach.has(missing)


static func _ritual_execute(duel, p: int, r_id: int, zs: Array, ids: Array) -> void:
	# Tribute the chosen field monsters, then send the chosen hand monsters one per queue step (re-found by id), then summon.
	for tz in zs:
		CustomDuelOps.tribute_zone(duel, p, int(tz))
	var step: Array = [null]
	step[0] = func(k: int) -> void:
		if k >= ids.size():
			var ri2: int = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [r_id])
			if ri2 >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, ri2, p)
			return
		var di: int = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, [int(ids[k])])
		if di >= 0:
			# Ritual materials are Tributed, not discarded: move the exact pile entry to the GY
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, di, p, CustomDuelOps.LOC_GRAVE)
		CustomDuelOps.after_queue(duel, func() -> void: (step[0] as Callable).call(k + 1))
	CustomDuelOps.after_queue(duel, func() -> void: (step[0] as Callable).call(0))


static func _resolve_ritual_spell(duel, p: int, cid: int) -> void:
	var run_exec := func(r_id: int, zs: Array, ids: Array) -> void: _ritual_execute(duel, p, r_id, zs, ids)
	if cid == 3053:
		var ab: Dictionary = _abyss_plan(duel, p)
		if ab.is_empty():
			return
		var ab_id: int = int(ab["r_id"])
		var ab_on := func(zs: Array, ids: Array) -> void: run_exec.call(ab_id, zs, ids)
		# the player picks the materials; with no prompt (CPU/replay/headless) the planned exact set is used
		if not _ritual_pick_materials(duel, p, ab["cand"], int(ab["need"]), true, ab_on):
			run_exec.call(ab_id, ab["zs"], ab["ids"])
		return
	var target_ids: Array = []
	match cid:
		2904: target_ids = [2966]
		3018: target_ids = [3046]
		3047: target_ids = [3071]
		3083: target_ids = [3084]
	var ri = _find_in_pile(duel, p, CustomDuelOps.LOC_HAND, target_ids)
	if ri < 0:
		return
	var r_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, ri)
	var r_id: int = CustomDuelOps.raw_id(duel, r_idx)
	var need_lv: int = CustomDuelOps.monster_level(duel, r_idx)
	if need_lv <= 0:
		return
	var cand: Array = []  # [kind(0 field zone, 1 hand), ref, level, raw id]
	for zz in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and not bool(CustomDuelOps.zflags(duel, p, zz).get("cannot_tribute", false)):
			cand.append([0, zz, CustomDuelOps.monster_level(duel, fidx), 0])
	for hs in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if hs == ri:
			continue
		var hidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hs)
		var h_cidx: int = CustomDuelOps.card_idx(duel, CustomDuelOps.raw_id(duel, hidx))
		if h_cidx > 0 and CustomDuelOps.is_monster(duel, h_cidx) and not CustomDuelOps.is_extra_deck_monster(duel, h_cidx):
			cand.append([1, hs, CustomDuelOps.monster_level(duel, h_cidx), CustomDuelOps.raw_id(duel, hidx)])
	var on_mats := func(zs: Array, ids: Array) -> void: run_exec.call(r_id, zs, ids)
	if _ritual_pick_materials(duel, p, cand, need_lv, false, on_mats):
		return
	# No prompt (CPU/replay/headless): the old automatic plan (field first, then the cheapest hand set).
	var field_zs: Array = []
	var total: int = 0
	for c in cand:
		if int(c[0]) == 0 and total < need_lv:
			total += int(c[2])
			field_zs.append(int(c[1]))
	var missing: int = maxi(0, need_lv - total)
	var pick_ids: Array = []
	if missing > 0:
		var hand_c: Array = []
		for c2 in cand:
			if int(c2[0]) == 1:
				hand_c.append(c2)
		var best_over: int = 999999
		var best_cnt: int = 999999
		var found: bool = false
		var hn_c: int = mini(hand_c.size(), 12)
		for mask in range(1, 1 << hn_c):
			var sum: int = 0
			var cnt: int = 0
			for b in hn_c:
				if mask & (1 << b):
					sum += int(hand_c[b][2])
					cnt += 1
			if sum >= missing and (sum - missing < best_over or (sum - missing == best_over and cnt < best_cnt)):
				best_over = sum - missing
				best_cnt = cnt
				found = true
				pick_ids = []
				for b2 in hn_c:
					if mask & (1 << b2):
						pick_ids.append(int(hand_c[b2][3]))
		if not found:
			return
	run_exec.call(r_id, field_zs, pick_ids)


## Magical Mallet: pregunta por cada carta de la mano del activador si se baraja. `chosen` guarda las posiciones elegidas.
static func _mallet_ask(duel, p: int, k: int, chosen: Array) -> void:
	var n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	if k >= n:
		_mallet_finish(duel, p, chosen)
		return
	var cname: String = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, k)))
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
