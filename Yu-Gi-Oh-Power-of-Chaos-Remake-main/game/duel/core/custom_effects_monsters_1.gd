class_name CustomEffectsMonsters1
extends RefCounted
## Faithful implementations for all 184 custom Monster cards with internal_id < 2800 (2500..2795)
## across both Core (Duel / DuelMem) and Joey (JoeyEngine / JoeyMem).

const IDS: Array[int] = [
	1350, # The Fiend Megacyber (native id): the whole printed effect is the Special Summon condition below.
	1518, # The Rock Spirit (native id): Special Summon by banishing 1 EARTH monster from the GY.
	373, # Gate Guardian (native id): Special Summon by Tributing Sanga of the Thunder, Kazejin and Suijin.
	2500, 2501, 2502, 2503, 2504, 2505, 2506, 2508, 2509, 2510,
	4020, # The Tricky: Special Summon itself from the hand by discarding 1 card (2027-01-01 batch).
	4022, # Zero Gardna: Tribute itself for a turn of battle protection (2027-01-01 batch).
	4025, # Alector, Sovereign of Birds: hand Special Summon + once-per-turn negate (2027-01-01 batch).
	2511, 2512, 2513, 2514, 2515, 2516, 2518, 2519, 2523, 2524,
	2525, 2526, 2527, 2528, 2531, 2532, 2533, 2534, 2535, 2536,
	2537, 2538, 2539, 2540, 2541, 2542, 2543, 2544, 2545, 2546,
	2550, 2551, 2552, 2554, 2556, 2559, 2560, 2562, 2563, 2564,
	2565, 2567, 2568, 2569, 2570, 2572, 2573, 2574, 2575, 2578,
	2580, 2581, 2582, 2583, 2584, 2585, 2586, 2587, 2588, 2589,
	2590, 2591, 2592, 2593, 2594, 2595, 2596, 2600, 2601, 2602,
	2603, 2611, 2612, 2613, 2614, 2616, 2617, 2618, 2620, 2623,
	2624, 2625, 2626, 2627, 2628, 2630, 2633, 2634, 2635, 2636,
	2637, 2638, 2639, 2640, 2641, 2642, 2643, 2648, 2651, 2657,
	2660, 2661, 2662, 2663, 2664, 2665, 2667, 2668, 2669, 2670,
	2671, 2672, 2674, 2675, 2676, 2677, 2678, 2681, 2682, 2683,
	2684, 2685, 2687, 2688, 2689, 2690, 2691, 2692, 2693, 2694,
	2699, 2700, 2701, 2702, 2703, 2705, 2706, 2709, 2710, 2712,
	2713, 2721, 2723, 2728, 2730, 2731, 2732, 2733, 2735, 2738,
	2739, 2741, 2742, 2744, 2746, 2754, 2757, 2758, 2761, 2762,
	2763, 2765, 2767, 2768, 2770, 2771, 2772, 2777, 2778, 2782,
	2785, 2790, 2794, 2795, 3247, 3207, 3208, 3218, 3219, 4010,
]

const TOON_MONSTERS_M1 := [2667, 2668, 2669, 2670, 2671, 2672]
## The Toon monsters that print "If "Toon World" on the field is destroyed, destroy this card." MEASURED
## 2026-12-09: searching every row of assets/cards/extra_cards.json for that clause returns exactly these five
## ids, so this list is the printed text, not a guess. 2668 Toon Cyber Dragon is a Toon and is NOT here because it
## does not print the clause, so destroying Toon World must not touch it.
const TOON_DEATH_IDS := [2667, 2669, 2670, 2671, 2672]
const SPIRIT_MONSTERS_M1 := [2675, 2700, 2701, 2703, 2730, 2732, 2733, 2735, 2763, 2767, 2768]
const MILLENNIUM_ST_MONSTERS := [2578, 2586, 2601, 2633, 2634]
const UNION_MONSTERS_M1 := [2690, 2692]


## Cards this module implements whose only arms are HOOKS (an event dispatch such as can_attack_defense),
## with no can_activate / resolve / can_special_summon / can_normal_summon arm and therefore no IDS entry.
## handles() answered false about them, so every census built on handles() counted them as unimplemented while
## the hook ran. MEASURED 2026-12-12 at main 42113bd: 3188 Rampart Blaster is GREEN in hero_3188_defpos_damage.json
## (DEF-position direct attack halves the damage) and handles() said false.
## Keep in step with tools/audit_custom_effects_ids.py: an id named in a non-routing function belongs here.
## 2026-12-16: the ten base-pack ids below were counted as "unroutable through every module's handles()" by
## tools/audit_custom_effects_ids.py, and that line was read as "the clause compiles and never fires". It is not: every
## one of them has a live arm that dispatches by EVENT, not through the router, and each is measured by a cell -
## 489/540/585/729/1048/1330/1337/1521 in on_summon_or_flip (flip_summon, battle and, for the ones in
## CustomCardEffects.NATIVE_OVERRIDES, the card-effect flip route), 796 in can_attack_defense (called by the engine's
## own attack gate at duel_port_e.gd:871), 954 in on_destroyed. The audit already prints them under "hook-only ids with
## no route (informational, they dispatch by event)"; registering them here is what makes handles() and the census
## agree so the next reader does not file them as dead code again. MEASURED 2026-12-16 on aa2b4a5e:
## tests/duel_harness/zz_flip_effect_route.json, zz_toonworld_954_destroy.json, hero_defpos_gate_hook.json, and the
## pre-existing flip cells named in the report.
const HOOK_ONLY_IDS: Array[int] = [3188, 3248, 3704, 489, 540, 585, 729, 796, 954, 1048, 1330, 1337, 1521, 4009]


static func handles(cid: int) -> bool:
	return cid in IDS or cid in HOOK_ONLY_IDS


static func is_spirit(cid: int) -> bool:
	return cid in SPIRIT_MONSTERS_M1


static func normal_tribute_requirement(cid: int) -> int:
	if cid in [2500, 2501, 2502, 2503, 2661, 2662, 2663]:
		return 3
	# The fan gods print "Requires 3 Tributes to Normal Summon" in the same words as the official rows, so they
	# answer this question the same way. Keyed on FAN_GOD_IDS rather than a second list: 3992 has a row today and
	# 3990/3991 join it the moment their rows land, with no edit here.
	if cid in CustomDuelOps.FAN_GOD_IDS:
		return 3
	if cid == 2574: # Exodia the Legendary Defender (c5008836): Tribute Summon with 5 Tributes.
		return 5
	return -1


## Exodia the Legendary Defender (c5008836): "Cannot be Special Summoned. Must be Tribute Summoned with 5 Tributes. Its ATK/DEF
## become the total of the original ATK/DEF of the monsters Tributed for its Summon." The player picks 5 of their own monsters
## (the picks are paid here, before the native zero-Tribute Normal Summon runs), and the totals wait in `exodia_pending` until
## the summon fires on_summon_or_flip. `on_done` gets true (paid, summon next) or false (cancelled or not enough Tributes).
static func _exodia_eligible(duel, p: int, picked: Array) -> Array:
	var out: Array = []
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p, z) == 0 or picked.has(z):
			continue
		if bool(CustomDuelOps.zflags(duel, p, z).get("cannot_tribute", false)):
			continue
		out.append(z)
	return out


static func exodia_pay(duel, p: int, on_done: Callable) -> void:
	p &= 1
	if _exodia_eligible(duel, p, []).size() < 5:
		on_done.call(false)
		return
	var go := func() -> void:
		_exodia_collect(duel, p, [], on_done)
	var q: String = CustomDuelOps.lang_text("هل تقدّم 5 وحوش قرابين لاستدعاء إكسوديا المدافع الأسطوري؟", "¿Ofrendar 5 monstruos para invocar a Exodia, el Defensor Legendario?", "Tribute 5 monsters to Summon Exodia the Legendary Defender?")
	var no := func() -> void:
		on_done.call(false)
	if not CustomDuelOps.ask_optional(duel, p, q, go, no):
		go.call()


static func _exodia_collect(duel, p: int, picked: Array, on_done: Callable) -> void:
	var need: int = 5 - picked.size()
	var elig: Array = _exodia_eligible(duel, p, picked)
	if elig.size() < need:
		on_done.call(false)
		return
	if need > 0 and elig.size() > need:
		var labels: Array = []
		var tokens: Array = []
		for z in elig:
			var idx: int = CustomDuelOps.zone_idx(duel, p, z)
			var nm: String = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, idx))
			if not CustomDuelOps.is_face_up(duel, p, z):
				nm = CustomDuelOps.lang_text("وحش مقلوب", "Monstruo boca abajo", "Face-down monster")
			labels.append("%s  ATK %d" % [nm, CustomDuelOps.base_atk(duel, idx)])
			tokens.append(z)
		var title: String = CustomDuelOps.lang_text("اختر قربانًا (%d من 5)" % (picked.size() + 1), "Elige una Ofrenda (%d de 5)" % (picked.size() + 1), "Choose a Tribute (%d of 5)" % (picked.size() + 1))
		var on_pick := func(tok) -> void:
			picked.append(int(tok))
			_exodia_collect(duel, p, picked, on_done)
		if CustomDuelOps.ask_pick(duel, p, title, labels, tokens, on_pick):
			return
		# No prompt available (CPU, replay, headless): the weakest monsters.
		var order: Array = elig.duplicate()
		order.sort_custom(func(a, b) -> bool: return CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, a)) < CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, b)))
		picked.append(int(order[0]))
		_exodia_collect(duel, p, picked, on_done)
		return
	if need > 0:
		picked.append_array(elig)
	# Totals are read BEFORE the Tributes leave the field (a stolen monster goes to its owner's Graveyard).
	var atk_sum: int = 0
	var def_sum: int = 0
	for z in picked:
		var idx2: int = CustomDuelOps.zone_idx(duel, p, int(z))
		atk_sum += maxi(0, CustomDuelOps.base_atk(duel, idx2))
		def_sum += maxi(0, CustomDuelOps.base_def(duel, idx2))
	for z in picked:
		CustomDuelOps.tribute_zone(duel, p, int(z))
	CustomDuelOps.state(duel).get_or_add("exodia_pending", {})[p] = {"atk": atk_sum, "def": def_sum}
	# Joey queues the Tribute commands: the Summon waits until the zones are really free.
	CustomDuelOps.after_queue(duel, func() -> void: on_done.call(true))


## The Exodia that was just Tribute Summoned keeps the totals per card instance (its zone flags are wiped when other monsters
## leave). The owner's machine sends them to the other machine (op 21).
static func exodia_fix_on_summon(duel, p: int, z: int) -> void:
	p &= 1
	var st: Dictionary = CustomDuelOps.state(duel)
	var pend: Dictionary = st.get("exodia_pending", {})
	if not pend.has(p) or CustomDuelOps.net_remote_owner(duel, p):
		return
	var rec: Dictionary = pend[p]
	pend.erase(p)
	var key: String = "%d" % CustomDuelOps.zone_idx(duel, p, z)
	st.get_or_add("exodia_fixed", {})[key] = {"cid": 2574, "atk": int(rec["atk"]), "def": int(rec["def"])}
	if CustomDuelOps.net_rep_active(duel):
		CustomDuelOps.net_send_fixed_atk(duel, p, z, 2574, int(rec["atk"]), int(rec["def"]))


# Twin-Headed Wolf (2777): its effect (negate Flip effects of monsters it destroys by battle) is not implemented.
## Cards whose own Normal Summon rule is a count of the monsters the player controls (a Tribute count
## the card states itself, not the Level's). The rule in can_normal_summon and the refusal message the
## player sees both read this one table, so the reason shown and the rule cannot drift apart.
const NORMAL_SUMMON_TRIBUTE_COUNT := {2574: 5, 2581: 2}


## Tribute count this card's own rule asks for, or -1 when the rule is not a count of the player's
## monsters (a card that can never be Normal Summoned, or one with no requirement of its own).
static func normal_summon_tribute_count(cid: int) -> int:
	return int(NORMAL_SUMMON_TRIBUTE_COUNT.get(cid, -1))


static func can_normal_summon(duel, p: int, cid: int, is_set := false) -> bool:
	p &= 1
	# The Winged Dragon of Ra - Sphere Mode (2503) is the ONE card here that cannot be Normal Set: its own text says
	# "Requires 3 Tributes from either side of the field to Normal Summon to that side of the field (cannot be Normal
	# Set)" - and the same in spa/fra/ger/ita/ara ("kann nicht Normal gesetzt werden", "لا يمكن وضعه محجوبا بشكل عادي").
	# Obelisk 2500, Ra 2501 and Slifer 2502 say "cannot be Normal Set" too and are refused at the EGYPTIAN_GOD_IDS line
	# below, so they are not this list's business. The three Wicked cards were on this line until 2026-12-09 and are
	# NOT: 2661 Avatar, 2662 Dreadroot and 2663 Eraser each print "Must be Normal Summoned/Set by Tributing 3 monsters"
	# in all seven languages the pack carries, so refusing their Set was the defect this line caused.
	if cid == 2503 and is_set:
		return false
	# Obelisk/Slifer/Ra printed text: "cannot be Set" (arabic-cards.json: لا يمكن وضعه بشكل محجوب).
	if cid in CustomDuelOps.EGYPTIAN_GOD_IDS and is_set:
		return false
	if cid in [2504, 2505, 2508, 2509, 2512, 2515, 2516, 2518, 2525, 2527, 2528, 2573, 2574, 2575, 2581, 2585, 2589, 2593, 2594, 2595, 2602, 2624, 2625, 2627, 2635, 2637, 2639, 2642, 2648, 2657, 2669, 2677, 2682, 2683, 2706, 2790]:
		if not is_set and NORMAL_SUMMON_TRIBUTE_COUNT.has(cid):
			return CustomDuelOps.count_monsters(duel, p, false) >= int(NORMAL_SUMMON_TRIBUTE_COUNT[cid])
		return false
	if cid == 2782: # Cave Dragon: Cannot be Normal Summoned while you control a monster.
		return CustomDuelOps.count_monsters(duel, p, false) == 0
	if cid == 2684 and not is_set: # Winged Kuriboh LV9: you can only control 1 face-up copy
		return CustomDuelOps.find_zone_of_id(duel, p, 2684, true) < 0
	return true


static func can_special_summon(duel, p: int, cid: int, loc: int, _slot: int) -> bool:
	p &= 1
	var opp = 1 - p
	var pf = CustomDuelOps.pflags(duel, p)
	if int(pf.get("ss_lock_until_ep", -1)) == CustomDuelOps.turn_number(duel):
		if str(pf.get("ss_lock_kind", "")) == "divine" and cid not in CustomDuelOps.EGYPTIAN_GOD_IDS:
			return false
		if str(pf.get("ss_lock_kind", "")) == "machine":
			var idx_tmp = CustomDuelOps.card_idx(duel, cid)
			if CustomDuelOps.monster_race(duel, idx_tmp) != 7:
				return false
	if CustomDuelOps.free_monster_zone(duel, p) < 0 and cid not in [2505, 2508, 2513, 2518, 2554, 2589, 2594, 2624, 2625, 2627, 2628, 2635, 2639, 2648, 2657, 2669, 2677, 2790]:
		return false
	if cid in [2501, 2503, 2661, 2662, 2663, 2574, 2581] or cid in SPIRIT_MONSTERS_M1:
		return false
	if cid == 2744 and loc == CustomDuelOps.LOC_GRAVE: # Dark Ruler Ha Des: Cannot be Special Summoned from the GY
		return false
	match cid:
		2505: # Holactie: Tribute Slifer, Obelisk, Ra
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.has_faceup_id(duel, p, 2500) and CustomDuelOps.has_faceup_id(duel, p, 2501) and CustomDuelOps.has_faceup_id(duel, p, 2502)
		2508: # Armed Dragon LV10: Tribute Armed Dragon LV7
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.find_zone_of_id(duel, p, 2512, true) >= 0
		2509: # Armed Dragon LV10 White: Banish Armed Dragons field/GY total Lv=10
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2509) and _find_armed_lv10_combo(duel, p).size() > 0
		2513, 2514: # Armityle contact fusion (Uria + Hamon + Raviel)
			if loc != CustomDuelOps.LOC_FUSION:
				return false
			return (CustomDuelOps.find_zone_of_id(duel, p, 2677, true) >= 0 or CustomDuelOps.find_zone_of_id(duel, p, 2594, true) >= 0) \
				and (CustomDuelOps.find_zone_of_id(duel, p, 2589, true) >= 0 or CustomDuelOps.find_zone_of_id(duel, p, 2525, true) >= 0) \
				and (CustomDuelOps.find_zone_of_id(duel, p, 2624, true) >= 0 or CustomDuelOps.find_zone_of_id(duel, p, 2595, true) >= 0)
		2515, 2527, 2528: # BLS Envoy / CED / Chaos Sorcerer (banish 1 LIGHT + 1 DARK from GY)
			return loc == CustomDuelOps.LOC_HAND and _find_attr_in_gy(duel, p, 1) >= 0 and _find_attr_in_gy(duel, p, 2) >= 0
		2516: # BLS Envoy of Evening Twilight: equal number LIGHT & DARK in GY (>0)
			if loc != CustomDuelOps.LOC_HAND:
				return false
			var lc = _count_attr_in_gy(duel, p, 1)
			var dc = _count_attr_in_gy(duel, p, 2)
			return lc > 0 and lc == dc
		2518: # Blue-Eyes Shining Dragon: Tribute 1 BEUD
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.find_zone_of_id(duel, p, CustomDuelOps.NATIVE_BEUD, true) >= 0
		4025: # Alector: "If your opponent controls 2 or more face-up monsters of the same Attribute, you can Special
			# Summon this card (from your hand). ... There can only be 1 face-up 'Alector, Sovereign of Birds' on the
			# field." The two-or-more test is per Attribute: two face-up monsters of DIFFERENT Attributes do not qualify.
			# The only-1 clause is enforced at this gate (a second copy cannot be summoned while one is face-up); the
			# continuous half of it - what happens to a second copy that reaches the field another way - has no facility
			# and is a NAMED GAP, not measured.
			if loc != CustomDuelOps.LOC_HAND:
				return false
			if CustomDuelOps.count_faceup_id(duel, p, 4025) > 0:
				return false
			var al_attr := {}
			for al_z in 5:
				if CustomDuelOps.zone_idx(duel, opp, al_z) != 0 and CustomDuelOps.is_face_up(duel, opp, al_z):
					var al_a: int = CustomDuelOps.monster_attr(duel, CustomDuelOps.zone_idx(duel, opp, al_z))
					al_attr[al_a] = int(al_attr.get(al_a, 0)) + 1
			for al_k in al_attr:
				if int(al_attr[al_k]) >= 2:
					return true
			return false
		4020: # The Tricky: "You can Special Summon this card (from your hand) by discarding 1 card." The cost is
			# any card, not a monster, so the only condition is another card in hand to pay with. No once-per-turn in
			# the print: the summon is its own limit, and a returned Tricky may be summoned again.
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 2
		2531: # Cyber Dragon: only opp controls monster
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.count_monsters(duel, p, false) == 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0
		373: # Gate Guardian: "can only be Special Summoned by offering 'Sanga of the Thunder', 'Kazejin' and
			# 'Suijin' on your side of the field as a Tribute." All three must be face-up on the field: the printed
			# text names the field, not the hand or the GY. Nothing named this id in game/duel/ before this arm.
			return loc == CustomDuelOps.LOC_HAND \
				and CustomDuelOps.find_zone_of_id(duel, p, 370, true) >= 0 \
				and CustomDuelOps.find_zone_of_id(duel, p, 371, true) >= 0 \
				and CustomDuelOps.find_zone_of_id(duel, p, 372, true) >= 0
		1518: # The Rock Spirit: "can only be Special Summoned by removing 1 EARTH monster in your Graveyard from
			# play." EARTH is attribute 5 (custom_effects_traps.gd:1741 records the pool-wide order). Nothing named
			# this id anywhere in game/duel/ before this arm; the harness answered can_special_summon=false with an
			# EARTH monster sitting in the Graveyard (deadlane_1518_rock_spirit.json, red before, green after).
			return loc == CustomDuelOps.LOC_HAND and _find_attr_in_gy(duel, p, 5) >= 0
		1350: # The Fiend Megacyber: "If your opponent has 2 or more monsters than you have on the field, you can
			# summon this card without offering any Tributes." The printed text is the DIFFERENCE, not a count of the
			# opponent's monsters, so 3 against 1 is not enough. It was absent from the tree (no module named the id)
			# and the harness answered can_special_summon=false with the opponent three monsters up:
			# deadlane_probe_ss.json, red before this arm, green after it, same board and pack.
			return loc == CustomDuelOps.LOC_HAND \
				and CustomDuelOps.count_monsters(duel, opp, false) - CustomDuelOps.count_monsters(duel, p, false) >= 2
		2535: # Cyber Dragon Nachster: discard 1 other monster
			# "You can only use each effect of 'Cyber Dragon Nachster' once per turn": two effects, two keys. This is the
			# discard effect and it takes slot 1; the GY revive at the 2535 branch of on_summon_or_flip keeps slot 0. With
			# one shared key the discard would close the revive for the turn, which the printed text does not say.
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2535, 1) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 2 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, s): return s != _slot and CustomDuelOps.is_monster(d, idx), false) >= 0
		2543: # DMG Magician's Apprentice: discard 1 card
			# "You can only Special Summon this card once per turn this way": the discard summon is its own once-per-turn
			# and takes slot 1. Slot 0 belongs to the add-on-summon effect (the 2543 branch of on_summon_or_flip), so using
			# one does not close the other.
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2543, 1) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 2
		2554: # Egyptian God Slime (Extra Deck): Tribute 1 Lv10 Aqua with 0 ATK
			return loc == CustomDuelOps.LOC_FUSION and _find_god_slime_tribute(duel, p) >= 0
		2556: # Bubbleman: only card in hand
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) == 1
		2575: # Exodius: shuffle all monsters in GY into Deck
			return loc == CustomDuelOps.LOC_HAND and _count_monsters_in_gy(duel, p) > 0
		2582: # Gandora-G: control Shining Sarcophagus
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2582) and _has_shining_sarc(duel, p)
		2585: # Gigarays Gandora: send 2 other monsters from hand/field to GY
			return loc == CustomDuelOps.LOC_HAND and _count_other_monsters_hand_field(duel, p, _slot) >= 2
		2589: # Hamon: send 3 face-up Continuous Spells
			return loc == CustomDuelOps.LOC_HAND and _collect_faceup_st_sub(duel, p, 0x16, 4).size() >= 3
		2602: # Malefic Cyber End: banish Cyber End Dragon from Extra Deck
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, 2538) >= 0 and not _has_malefic_on_field(duel)
		2624: # Raviel: Tribute 3 Fiends
			return loc == CustomDuelOps.LOC_HAND and _collect_monster_zones(duel, p, func(d, _pl, _z, idx): return CustomDuelOps.monster_race(d, idx) == 3).size() >= 3
		2625: # Raviel Shimmering Scraper: Tribute 3 monsters
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.count_monsters(duel, p, false) >= 3
		2627: # Red-Eyes Darkness Dragon: Tribute 1 Red-Eyes Black Dragon
			return loc == CustomDuelOps.LOC_HAND and _find_red_eyes_zone(duel, p) >= 0
		2628: # Red-Eyes Darkness Metal Dragon: banish 1 face-up Dragon you control
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2628) and not CustomDuelOps.choose_zone(duel, p, func(d, pl, z, idx): return pl == p and z < 5 and CustomDuelOps.is_face_up(d, pl, z) and CustomDuelOps.monster_race(d, idx) == 1, false, false).is_empty()
		2635: # Silent Magician: Tribute 1 Spellcaster
			return loc == CustomDuelOps.LOC_HAND and not CustomDuelOps.choose_zone(duel, p, func(d, pl, z, idx): return pl == p and z < 5 and CustomDuelOps.monster_race(d, idx) == 18, false, false).is_empty()
		2639: # Silent Swordsman: Tribute 1 Warrior
			return loc == CustomDuelOps.LOC_HAND and not CustomDuelOps.choose_zone(duel, p, func(d, pl, z, idx): return pl == p and z < 5 and CustomDuelOps.monster_race(d, idx) == 15, false, false).is_empty()
		2648: # Sorcerer of Dark Magic: Tribute 2 Lv6+ Spellcasters
			return loc == CustomDuelOps.LOC_HAND and _collect_monster_zones(duel, p, func(d, _pl, _z, idx): return CustomDuelOps.monster_race(d, idx) == 18 and CustomDuelOps.monster_level(d, idx) >= 6).size() >= 2
		2657: # Legendary Exodia Incarnate: Tribute 1 Forbidden One
			return loc == CustomDuelOps.LOC_HAND and _collect_monster_zones(duel, p, func(d, _pl, _z, idx): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.FORBIDDEN_ONE_IDS).size() >= 1
		2668: # Toon Cyber Dragon
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.count_monsters(duel, p, false) == 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0
		2669: # Toon Dark Magician Girl
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.has_toon_world(duel, p) and CustomDuelOps.count_monsters(duel, p, false) >= 1
		2677: # Uria: send 3 face-up Traps
			return loc == CustomDuelOps.LOC_HAND and _collect_faceup_st_sub(duel, p, 0x15, -1).size() >= 3
		2683: # Winged Kuriboh LV6: banish 1 E-HERO Fusion or Winged Kuriboh from hand/face-up field/GY
			return (loc == CustomDuelOps.LOC_HAND or loc == CustomDuelOps.LOC_GRAVE) and CustomDuelOps.can_hopt(duel, p, 2683) and _can_summon_wk6(duel, p, loc, _slot)
		2687: # XY-Dragon Cannon (2686 + 2690)
			return loc == CustomDuelOps.LOC_FUSION and _has_all_zones(duel, p, [2686, 2690])
		2688: # XYZ-Dragon Cannon (2686 + 2690 + 2692)
			return loc == CustomDuelOps.LOC_FUSION and _has_all_zones(duel, p, [2686, 2690, 2692])
		2689: # XZ-Tank Cannon (2686 + 2692)
			return loc == CustomDuelOps.LOC_FUSION and _has_all_zones(duel, p, [2686, 2692])
		2691: # YZ-Tank Dragon (2690 + 2692)
			return loc == CustomDuelOps.LOC_FUSION and _has_all_zones(duel, p, [2690, 2692])
		2706: # Gradius' Option: control face-up Gradius
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.has_faceup_id(duel, p, CustomDuelOps.NATIVE_GRADIUS)
		2790: # Lava Golem: Tribute 2 opp monsters to SS to opp field
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.count_monsters(duel, opp, false) >= 2 and int(pf.get("normal_summoned_turn", -1)) != CustomDuelOps.turn_number(duel)
		4010: # Yasha, the Skeletal Mayakashi: "You can discard 1 other "Mayakashi" monster; Special Summon this card
			# from your hand." The discard is a COST and it has to be ANOTHER Mayakashi, so the gate is a second
			# Mayakashi in the hand beside this one - the shape 2535 Nachster already uses for its discard-summon.
			# Slot 1, so a later clause of this card can take slot 0 without the two closing each other.
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 4010, 1) \
				and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 2 \
				and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, s): return s != _slot and CustomDuelOps.raw_id(d, idx) in CustomEffectsTraps.MAYAKASHI_IDS, false) >= 0
	return false


static func _evening_finish(duel, p: int, cid: int, loc: int, slot: int, attr: int) -> int:
	if _count_attr_in_gy(duel, p, 1) <= 0 or _count_attr_in_gy(duel, p, 1) != _count_attr_in_gy(duel, p, 2):
		return -1
	while true:
		var gi: int = _find_attr_in_gy(duel, p, attr)
		if gi < 0:
			break
		CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi)
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
	if z >= 0:
		CustomDuelOps.set_zflag_net(duel, p, z, "evening_banished_attr", attr)
	return z


## Invocacion Especial cuyo coste envio monstruos del campo al Cementerio: en Joey ese traslado sigue encolado,
## asi que se invoca cuando la cola termina (Core: de inmediato). Devuelve la zona (Core) o 0 si se aplaza.
static func _gigarays_cost(duel, p: int, loc: int, slot: int, cid: int) -> int:
	var cands: Array = []  # [kind ("f" field zone / "h" hand slot), index, label]
	var sfx_f: String = CustomDuelOps.lang_text(" (الملعب)", " (campo)", " (field)")
	var sfx_h: String = CustomDuelOps.lang_text(" (اليد)", " (mano)", " (hand)")
	# The eligible set and the payment come from the shared helper; the labels below stay here, because this card's
	# prompt is its own text (suffixes and the face-down monster row).
	for e in CustomDuelOps.field_hand_cost_candidates(duel, p,
			func(_d, _pl, _z, idx): return CustomDuelOps.is_monster(duel, idx), -1, slot, false):
		var kind: String = str(e[0])
		var ix: int = int(e[1])
		if kind == "f":
			# A set monster never shows its name in a list (own side included); the zone number tells them apart.
			var cost_nm: String = CustomDuelOps.display_name(duel, CustomDuelOps.zone_id(duel, p, ix)) if CustomDuelOps.is_face_up(duel, p, ix) else CustomDuelOps.lang_text("وحش مقلوب %d" % (ix + 1), "Monstruo boca abajo %d" % (ix + 1), "Face-down monster %d" % (ix + 1))
			cands.append(["f", ix, cost_nm + sfx_f])
		else:
			# RAW ID, NOT INDEX - the same slip as the Forbidden Droplet picker, and the FIELD branch three lines
			# above already reads `zone_id(...)` correctly (2026-12-28). An index misses or names another card.
			cands.append(["h", ix, CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, int(e[2]))) + sfx_h])
	var finish := func(picks: Array) -> int:
		var cur_slot: int = CustomDuelOps.pay_field_hand_cost(duel, p, picks, slot)
		return _summon_after_cost(duel, p, CustomDuelOps.LOC_HAND, cur_slot, cid)
	if cands.size() < 2:
		return finish.call(cands)
	if cands.size() > 2:
		var title: String = CustomDuelOps.lang_text("اختر وحشاً لإرساله إلى المقبرة", "Elige un monstruo para enviar al Cementerio", "Choose a monster to send to the GY")
		var labels1: Array = []
		for c in cands: labels1.append(c[2])
		var second := func(first: Array) -> void:
			var rest: Array = []
			var labels2: Array = []
			for c in cands:
				if not (c[0] == first[0] and c[1] == first[1]):
					rest.append(c)
					labels2.append(c[2])
			CustomDuelOps.ask_pick(duel, p, title + " (2/2)", labels2, rest, func(second_pick: Array) -> void: finish.call([first, second_pick]))
		if CustomDuelOps.ask_pick(duel, p, title + " (1/2)", labels1, cands, second):
			return -1
	# No prompt possible (CPU, remote, replay) or exactly two candidates: automatic, field first then the hand.
	var auto: Array = []
	var fields: Array = cands.filter(func(c): return c[0] == "f")
	fields.reverse()
	var hands: Array = cands.filter(func(c): return c[0] == "h")
	auto.append_array(fields)
	auto.append_array(hands)
	return finish.call(auto.slice(0, 2))


static func _summon_after_cost(duel, p: int, loc: int, slot: int, cid: int) -> int:
	var go := func() -> int:
		var sz: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
		return sz
	if not CustomDuelOps.is_joey(duel):
		return int(go.call())
	CustomDuelOps.after_queue(duel, func() -> void: go.call())
	return 0


static func special_summon(duel, p: int, cid: int, loc: int, slot: int) -> int:
	p &= 1
	var opp = 1 - p
	if not can_special_summon(duel, p, cid, loc, slot):
		return -1
	match cid:
		4025: # Alector: no cost - the condition was the whole gate - so the card simply arrives from the hand.
			return CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, slot, p, true, false)
		2505: # Holactie
			for req in [2500, 2501, 2502]:
				CustomDuelOps.tribute_zone(duel, p, CustomDuelOps.find_zone_of_id(duel, p, req, true))
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2508: # Armed Dragon LV10
			CustomDuelOps.tribute_zone(duel, p, CustomDuelOps.find_zone_of_id(duel, p, 2512, true))
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2509: # Armed Dragon LV10 White
			# Coste: "Armed Dragon" del campo y/o Cementerio con Niveles que sumen 10. Si hay mas de
			# una combinacion posible, el jugador local elige carta a carta; si no, se paga solo.
			var combo = _find_armed_lv10_combo(duel, p)
			if combo.is_empty():
				return -1
			if _armed_white_ask(duel, p, cid, loc, slot, _armed_cands(duel, p), 0, 0, []):
				return -1
			return _armed_white_finish(duel, p, cid, loc, slot, combo)
		2513, 2514: # Armityle
			var uria = CustomDuelOps.find_zone_of_id(duel, p, 2677, true)
			if uria < 0: uria = CustomDuelOps.find_zone_of_id(duel, p, 2594, true)
			var hamon = CustomDuelOps.find_zone_of_id(duel, p, 2589, true)
			if hamon < 0: hamon = CustomDuelOps.find_zone_of_id(duel, p, 2525, true)
			var raviel = CustomDuelOps.find_zone_of_id(duel, p, 2624, true)
			if raviel < 0: raviel = CustomDuelOps.find_zone_of_id(duel, p, 2595, true)
			CustomDuelOps.banish_zone(duel, p, uria)
			CustomDuelOps.banish_zone(duel, p, hamon)
			CustomDuelOps.banish_zone(duel, p, raviel)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2515, 2527, 2528:
			# Cost "banish 1 LIGHT and 1 DARK monster from your GY": the player picks each one.
			# choose_pile_then keeps the off-screen fallback (CPU, replay, no local player).
			var gb_fin := func() -> void: _summon_after_cost(duel, p, loc, slot, cid)
			var gb_r: int = _pay_gy_attr_banish(duel, p, [1, 2], gb_fin)
			if gb_r != 0:
				return -1
			return _summon_after_cost(duel, p, loc, slot, cid)
		2516: # BLS Envoy Evening Twilight
			# Coste: desterrar TODOS los LUZ o TODOS los OSCURIDAD del Cementerio (misma cantidad de
			# cada uno). Con jugador local elige (Si = LUZ, No = OSCURIDAD); sin el, LUZ como antes.
			var ask_text: String = CustomDuelOps.lang_text(
				"اختر العنصر المستبعد من المقبرة للاستدعاء الخاص.\nنعم = كل وحوش الضوء، لا = كل وحوش الظلام.",
				"Elige que desterrar del Cementerio para la Invocacion Especial.\nSi = todos los de LUZ, No = todos los de OSCURIDAD.",
				"Choose what to banish from your GY for the Special Summon.\nYes = all LIGHT, No = all DARK.")
			var yes_light := func() -> void:
				_evening_finish(duel, p, cid, loc, slot, 1)
			var no_dark := func() -> void:
				_evening_finish(duel, p, cid, loc, slot, 2)
			if CustomDuelOps.ask_optional(duel, p, ask_text, yes_light, no_dark):
				return -1
			return _evening_finish(duel, p, cid, loc, slot, 1)
		2518:
			CustomDuelOps.tribute_zone(duel, p, CustomDuelOps.find_zone_of_id(duel, p, CustomDuelOps.NATIVE_BEUD, true))
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2531, 2556, 2668, 1350:
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		373: # Gate Guardian: the three named monsters are the cost and leave the field before the card lands.
			for gg_req in [370, 371, 372]:
				CustomDuelOps.tribute_zone(duel, p, CustomDuelOps.find_zone_of_id(duel, p, gg_req, true))
			var gg_z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return gg_z
		1518: # The Rock Spirit: the cost is paid first (banish 1 EARTH from the GY), then the card lands.
			var rs_fin := func() -> void: _summon_after_cost(duel, p, loc, slot, cid)
			var rs_r: int = _pay_gy_attr_banish(duel, p, [5], rs_fin)
			if rs_r != 0:
				return -1
			return _summon_after_cost(duel, p, loc, slot, cid)
		4020: # The Tricky: "You can Special Summon this card (from your hand) by discarding 1 card." The discard
			# is the engine's own discard COST helper, which asks the local player which card to pay with and pays with a
			# legal candidate when nobody is owed the question - never with the card itself (exclude_cid). The Tricky is
			# then found by id rather than by slot, because paying the cost shifts the hand.
			var t_then := func() -> void:
				var t_slot: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)
				if t_slot < 0:
					return
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, t_slot, p, true, false)
			CustomDuelOps.discard_cost(duel, p, t_then, 1, false, cid)
			return -1
		2535: # Nachster
			var n_pred := func(d, idx, s): return s != slot and CustomDuelOps.is_monster(d, idx)
			var di: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, n_pred, false)
			if di < 0:
				return -1
			# The effect is used the moment the cost is paid, so the mark goes right after the discard. It cannot go
			# before the callback: the callback re-reads can_special_summon, and a mark placed there would make the
			# card refuse its own summon. The summon below happens inside a void callback, and that is why this body
			# returns -1 on every path.
			var n_done := func(pick: int) -> void:
				if pick < 0 or not can_special_summon(duel, p, cid, loc, slot):
					return
				var new_slot: int = slot - 1 if pick < slot else slot
				CustomDuelOps.discard_hand_slot(duel, p, pick, 1)
				CustomDuelOps.mark_hopt(duel, p, 2535, 1)
				var nz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, new_slot, p, true, false)
			if CustomDuelOps.ask_hand_pick(duel, p, CustomDuelOps.lang_text("اختر الوحش الذي ستتخلص منه", "Elige el monstruo que descartar", "Choose the monster to discard"), n_pred, n_done):
				return -1
			n_done.call(di)
			return -1
		2543: # DMG Apprentice
			var a_pred := func(_d, _idx, s): return s != slot
			var ai: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, a_pred, false)
			if ai < 0:
				return -1
			CustomDuelOps.mark_hopt(duel, p, 2543, 1)
			var a_done := func(pick: int) -> void:
				if pick < 0:
					return
				var a_slot: int = slot - 1 if pick < slot else slot
				CustomDuelOps.discard_hand_slot(duel, p, pick, 1)
				var az: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, a_slot, p, true, false)
				if az >= 0:
					CustomDuelOps.set_zflag_net(duel, p, az, "name_is_dmg", true)
			if CustomDuelOps.ask_hand_pick(duel, p, CustomDuelOps.lang_text("اختر البطاقة التي ستتخلص منها", "Elige la carta que descartar", "Choose the card to discard"), a_pred, a_done):
				return -1
			a_done.call(ai)
			return -1
		4010: # Yasha: the Mayakashi discard is the cost, then this card arrives from the hand. Same bookkeeping as
			# 2535 and 2543: the discarded slot shifts the hand, so the index the pile call receives is adjusted
			# first. The once-per-turn mark goes with the discard, not before it, for the reason 2535 records.
			var y_pred := func(d, idx, s): return s != slot and CustomDuelOps.raw_id(d, idx) in CustomEffectsTraps.MAYAKASHI_IDS
			var yi: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, y_pred, false)
			if yi < 0:
				return -1
			# THE SYNC PATH RETURNS THE ZONE, unlike 2535/2543 which return -1 on every path. Those two summon in a
			# callback whose value nobody reads, so a summon that landed and one that never happened look identical
			# from outside - the harness prints "SPECIAL SUMMON DID NOT HAPPEN ... zone -1" for both (measured
			# 2026-12-19 on this card: the summon HAD happened and the print still fired, and a cell that read the
			# print would have called a working arm dead). THIS PARAGRAPH USED TO END "with one legal discard candidate
			# ask_hand_pick opens no window and the whole effect runs here, so this arm can answer honestly" - THAT IS
			# NO LONGER TRUE (2026-12-20): the one-candidate rule landed and ask_hand_pick now opens a one-row window
			# even with a single legal discard. This synchronous path therefore runs only where the caller has already
			# supplied the pick; a cell that expects it to answer on its own will strand on that window.
			var y_done := func(pick: int) -> int:
				if pick < 0 or not can_special_summon(duel, p, cid, loc, slot):
					return -1
				var y_slot: int = slot - 1 if pick < slot else slot
				CustomDuelOps.discard_hand_slot(duel, p, pick, 1)
				CustomDuelOps.mark_hopt(duel, p, 4010, 1)
				return CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, y_slot, p, true, false)
			if CustomDuelOps.ask_hand_pick(duel, p, CustomDuelOps.lang_text("اختر وحش ماياكاشي الذي ستتخلص منه", "Elige el monstruo Mayakashi que descartar", "Choose the Mayakashi monster to discard"), y_pred, y_done):
				return -1
			return int(y_done.call(yi))
		2554: # Egyptian God Slime
			var tz = _find_god_slime_tribute(duel, p)
			if tz < 0:
				return -1
			CustomDuelOps.tribute_zone(duel, p, tz)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2575: # Exodius
			for i in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
				var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
				if CustomDuelOps.is_monster(duel, idx):
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, i, p, CustomDuelOps.LOC_DECK)
			CustomDuelOps.shuffle_deck(duel, p)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2582: # Gandora-G
			CustomDuelOps.mark_hopt(duel, p, 2582)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2585: # Gigarays Gandora
			# Cost: send 2 other monsters from your hand and/or field to the GY. The player picks both from ONE list
			# (field and hand together); it used to take the field monsters first and then the lowest hand cards.
			return _gigarays_cost(duel, p, loc, slot, cid)
		2589:
			var zones = _collect_faceup_st_sub(duel, p, 0x16, 4)
			for i in 3:
				CustomDuelOps.send_zone_to_gy(duel, p, zones[i])
			return _summon_after_cost(duel, p, loc, slot, cid)
		2677:
			# Cost: send 3 face-up Traps you control to the GY. The player picks them (it used to take the first
			# three). A prompt's answer arrives later, so the Special Summon finishes inside `uria_finish`.
			var uria_pred := func(d, pl, zz, idx): return pl == p and zz >= 5 and zz < 10 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.ctype(d, idx) == 0x15
			var uria_z := [-1]
			var uria_finish := func(zs: Array) -> void:
				if zs.size() < 3:
					return
				for zp in zs:
					CustomDuelOps.send_zone_to_gy(duel, p, int(zp[1]))
				uria_z[0] = _summon_after_cost(duel, p, loc, slot, cid)
			var uria_ask: bool = CustomDuelOps.pick_zones_then(duel, p, uria_pred, 3, false, uria_finish,
					CustomDuelOps.lang_text("اختر فخاً لإرساله إلى المقبرة", "Elige una Trampa para enviar al Cementerio", "Choose a Trap to send to the GY"))
			return -1 if uria_ask else int(uria_z[0])
		2602:
			var ei = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, 2538)
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_FUSION, ei)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2624, 2625:
			# Cost: Tribute 3 monsters. The player picks them one by one (it used to take the first three zones).
			# With a prompt open the answer arrives later, so the Special Summon finishes inside `rav_finish`.
			var rav_pred := func(d, _pl, _z, idx): return cid == 2625 or CustomDuelOps.monster_race(d, idx) == 3
			var rav_z := [-1]
			var rav_finish := func(zs: Array) -> void:
				if zs.size() < 3:
					return
				for zp in zs:
					CustomDuelOps.tribute_zone(duel, p, int(zp[1]))
				var rz = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
				if rz >= 0:
					rav_z[0] = rz
					CustomCardEffects.on_continuous_enforce(duel)
					CustomCardEffects.check_and_apply_win(duel)
					CustomDuelOps.sync_visuals(duel)
			var rav_ask: bool = CustomDuelOps.pick_zones_then(duel, p, rav_pred, 3, false, rav_finish,
					CustomDuelOps.lang_text("اختر وحشاً للتضحية به", "Elige un monstruo para sacrificar", "Choose a monster to Tribute"))
			return -1 if rav_ask else int(rav_z[0])
		2627:
			# Cost: Tribute 1 "Red-Eyes Black Dragon". The player picks it when there is more than one face-up on
			# the field (it used to take the first one). A prompt's answer arrives later, so the Special Summon
			# finishes inside `rdd_finish`.
			var rdd_pred := func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NATIVE_RED_EYES
			var rdd_z := [-1]
			var rdd_finish := func(zs: Array) -> void:
				if zs.is_empty():
					return
				CustomDuelOps.tribute_zone(duel, p, int(zs[0][1]))
				var rz = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
				if rz >= 0:
					rdd_z[0] = rz
					CustomCardEffects.on_continuous_enforce(duel)
					CustomCardEffects.check_and_apply_win(duel)
					CustomDuelOps.sync_visuals(duel)
			var rdd_ask: bool = CustomDuelOps.pick_zones_then(duel, p, rdd_pred, 1, false, rdd_finish,
					CustomDuelOps.lang_text("اختر تنين العيون الحمراء للتضحية به", "Elige el Dragón de Ojos Rojos para sacrificar", "Choose the Red-Eyes Black Dragon to Tribute"))
			return -1 if rdd_ask else int(rdd_z[0])
		2628:
			CustomDuelOps.mark_hopt(duel, p, 2628)
			var rd_paid := [false]
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 1, false, false, func(pick: Dictionary) -> void:
				CustomDuelOps.banish_zone(duel, p, int(pick["z"]))
				rd_paid[0] = true)
			if not rd_paid[0]:
				return -1
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2635, 2639:
			var need_race = 18 if cid == 2635 else 15
			# THE SUMMON BELONGS IN THE CALLBACK (2026-12-14). This arm used to tribute in the callback, set a
			# flag, and summon AFTER `if not sm_paid[0]: return -1` - so on the only path a human ever takes (two or
			# more legal Tributes, i.e. a real pick window) the callback ran later, the tribute was paid, and the
			# function had already returned -1: the cost was gone and the card never arrived. Measured on 2639 with
			# two Warriors on the field: "after tribute z=0 loc=11 slot=0 hand_n=6 idx_in_hand=0 free_zone=2" and no
			# summon line at all. With ONE legal Tribute the pick is not asked, the flag is set immediately and the
			# summon happens - which is why no cell caught it: a one-candidate cell never opens the window.
			# Same shape as 2648/2657/2669/2683: tribute and summon both inside the finish lambda, the zone returned
			# through a holder, and the outer return stays -1 when the pick was deferred.
			var sm_z := [-1]
			var sm_finish := func(pick: Dictionary) -> void:
				CustomDuelOps.tribute_zone(duel, p, int(pick["z"]))
				var rz = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
				if rz >= 0:
					sm_z[0] = rz
					CustomCardEffects.on_continuous_enforce(duel)
					CustomCardEffects.check_and_apply_win(duel)
					CustomDuelOps.sync_visuals(duel)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.monster_race(d, idx) == need_race, false, false, sm_finish)
			return int(sm_z[0])
		2648:
			# Cost: Tribute 2 Level 6 or higher Spellcasters. The player picks them (it used to take the first two).
			var sod_pred := func(d, _pl, _z, idx): return CustomDuelOps.monster_race(d, idx) == 18 and CustomDuelOps.monster_level(d, idx) >= 6
			var sod_z := [-1]
			var sod_finish := func(zs: Array) -> void:
				if zs.size() < 2:
					return
				for zp in zs:
					CustomDuelOps.tribute_zone(duel, p, int(zp[1]))
				var rz = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
				if rz >= 0:
					sod_z[0] = rz
					CustomCardEffects.on_continuous_enforce(duel)
					CustomCardEffects.check_and_apply_win(duel)
					CustomDuelOps.sync_visuals(duel)
			var sod_ask: bool = CustomDuelOps.pick_zones_then(duel, p, sod_pred, 2, false, sod_finish,
					CustomDuelOps.lang_text("اختر ساحراً للتضحية به", "Elige un Lanzador para sacrificar", "Choose a Spellcaster to Tribute"))
			return -1 if sod_ask else int(sod_z[0])
		2657:
			# Cost: Tribute 1 "Forbidden One" monster. The player picks it when there is more than one on the field
			# (it used to take the first zone).
			var lei_pred := func(d, _pl, _z, idx): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.FORBIDDEN_ONE_IDS
			var lei_z := [-1]
			var lei_finish := func(zs: Array) -> void:
				if zs.is_empty():
					return
				CustomDuelOps.tribute_zone(duel, p, int(zs[0][1]))
				var rz = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
				if rz >= 0:
					lei_z[0] = rz
					CustomCardEffects.on_continuous_enforce(duel)
					CustomCardEffects.check_and_apply_win(duel)
					CustomDuelOps.sync_visuals(duel)
			var lei_ask: bool = CustomDuelOps.pick_zones_then(duel, p, lei_pred, 1, false, lei_finish,
					CustomDuelOps.lang_text("اختر وحشاً من عائلة المحظور للتضحية به", "Elige un monstruo Prohibido para sacrificar", "Choose a Forbidden One monster to Tribute"))
			return -1 if lei_ask else int(lei_z[0])
		2669:
			# Cost: Tribute 1 monster. The player picks it (the automatic picker chose one for him).
			var tdm_pred := func(_d, pl, zz, _idx): return pl == p and zz < 5
			var tdm_z := [-1]
			var tdm_finish := func(zs: Array) -> void:
				if zs.is_empty():
					return
				CustomDuelOps.tribute_zone(duel, p, int(zs[0][1]))
				var rz = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
				if rz >= 0:
					tdm_z[0] = rz
					CustomCardEffects.on_continuous_enforce(duel)
					CustomCardEffects.check_and_apply_win(duel)
					CustomDuelOps.sync_visuals(duel)
			var tdm_ask: bool = CustomDuelOps.pick_zones_then(duel, p, tdm_pred, 1, false, tdm_finish,
					CustomDuelOps.lang_text("اختر وحشاً للتضحية به", "Elige un monstruo para sacrificar", "Choose a monster to Tribute"))
			return -1 if tdm_ask else int(tdm_z[0])
		2683: # Winged Kuriboh LV6
			CustomDuelOps.mark_hopt(duel, p, 2683)
			# The choice callbacks below run inside lambdas: GDScript captures a local scalar by value, so
			# `cur_slot`/`banished` have to live in a Dictionary (a reference) or the handler reads them
			# unchanged after the callback and returns -1 with the cost already paid.
			var wk6 := {"slot": slot, "done": false, "deferred": false}
			# The monster cannot pay its own cost. It is excluded by identity (the card index of the slot it was
			# handed in) instead of by the (loc, slot) pair the caller passed: when that pair does not match the
			# pile the card is really in, the old test stopped excluding the card and, with it in front, the
			# chooser saw no material at all and the handler returned -1 before paying anything.
			var wk6_own: int = CustomDuelOps.pile_idx(duel, p, loc, slot) if slot >= 0 and slot < CustomDuelOps.pile_count(duel, p, loc) else 0
			# The summon after the cost. When the cost is picked in a window (the pick comes back later, not inside
			# the choose_* call) the callback runs this once the cost is paid; a handler that returned -1 first
			# dropped the summon and the card paid nothing, or paid and never arrived.
			var wk6_tail = func() -> int:
				# The cost can come out of the same pile the card sits in (hand or GY), so its index there
				# moves. Look the card up by id in both piles after paying instead of trusting the index
				# tracked across the callbacks, and fall back to the tracked slot only if it is nowhere.
				var wk6_loc: int = loc
				var wk6_slot: int = CustomDuelOps.find_pile_index_by_id(duel, p, loc, 2683)
				if wk6_slot < 0:
					for alt in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
						if alt == loc:
							continue
						var alt_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, alt, 2683)
						if alt_i >= 0:
							wk6_loc = alt
							wk6_slot = alt_i
							break
				if wk6_slot < 0:
					wk6_slot = int(wk6["slot"])
				var z = CustomDuelOps.special_summon_from_pile(duel, p, wk6_loc, wk6_slot, p, true, false)
				return z
			wk6["tail"] = wk6_tail
			# THE COST IS ONE CHOICE OVER THREE PLACES. The printed text is "from your hand, face-up field, or GY", so
			# the player picks ONE row out of a list that says where each copy is. This block used to try the GY, then the
			# face-up field, then the hand and never asked, so a legal field copy was invisible while a GY copy existed -
			# the same defect 3249 had with Deck-versus-GY. choose_rows_then keeps two copies of one card apart by the
			# location in their row (custom_duel_ops.gd, the sixth picker).
			var wk6_pred = func(d, idx, _i):
				var rid = CustomDuelOps.raw_id(d, idx)
				return idx != wk6_own and (rid == 2681 or (rid in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_extra_deck_monster(d, idx)))
			var wk6_rows: Array = []
			for wk6_gi in CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_GRAVE, wk6_pred):
				wk6_rows.append([CustomDuelOps.LOC_GRAVE, int(wk6_gi)])
			for wk6_fz2 in 5:
				var wk6_fidx2: int = CustomDuelOps.zone_idx(duel, p, wk6_fz2)
				if wk6_fidx2 != 0 and CustomDuelOps.is_face_up(duel, p, wk6_fz2) and bool(wk6_pred.call(duel, wk6_fidx2, wk6_fz2)):
					wk6_rows.append([CustomDuelOps.LOC_FIELD_MONSTER, wk6_fz2])
			for wk6_hi in CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, wk6_pred):
				wk6_rows.append([CustomDuelOps.LOC_HAND, int(wk6_hi)])
			if wk6_rows.is_empty():
				return -1
			var wk6_pay = func(src_loc: int, src_ix: int) -> void:
				if src_loc == CustomDuelOps.LOC_FIELD_MONSTER:
					CustomDuelOps.banish_zone(duel, p, src_ix)
				else:
					if loc == src_loc and src_ix < int(wk6["slot"]):
						wk6["slot"] = int(wk6["slot"]) - 1
					CustomDuelOps.banish_from_pile(duel, p, src_loc, src_ix)
				wk6["done"] = true
				if bool(wk6["deferred"]):
					(wk6["tail"] as Callable).call()
			CustomDuelOps.choose_rows_then(duel, p, wk6_rows, CustomDuelOps.lang_text("اختر البطاقة التي تُنفى كتكلفة", "Elige la carta a desterrar como coste", "Choose the card to banish as the cost"), wk6_pay)
			if not bool(wk6["done"]):
				wk6["deferred"] = true
				return -1
			return wk6_tail.call()
		2687, 2688, 2689, 2691:
			var mats = [2686, 2690] if cid == 2687 else ([2686, 2690, 2692] if cid == 2688 else ([2686, 2692] if cid == 2689 else [2690, 2692]))
			for m_id in mats:
				var mz = CustomDuelOps.find_zone_of_id(duel, p, m_id, true)
				if mz >= 0:
					CustomDuelOps.banish_zone(duel, p, mz)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		2706: # Gradius' Option
			var gz = CustomDuelOps.find_zone_of_id(duel, p, CustomDuelOps.NATIVE_GRADIUS, true)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			if z >= 0 and gz >= 0:
				CustomDuelOps.set_zflag_net(duel, p, z, "gradius_link", gz)
			return z
		2790: # Lava Golem
			var opp_zs = _collect_monster_zones(duel, opp, func(_d, _pl, _z, _idx): return true)
			for i in 2:
				CustomDuelOps.tribute_zone(duel, opp, opp_zs[i])
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, opp, true, false)
			if z >= 0:
				CustomDuelOps.set_pflag_net(duel, p, "cannot_normal_summon_turn", CustomDuelOps.turn_number(duel))
			return z
	return -1


## Winged Kuriboh LV6 (2683): the monster a chain link belongs to, as [player, zone], or [-1, -1] when the
## link is not an opponent's monster on the field. The chain entry names the card that activated in entry+2
## (player | zone << 4 for Core, a packed ref for Joey), which is the same field negate_chain_entry reads to
## destroy "that card". A monster effect activated from the hand or the GY therefore answers [-1, -1]: the
## printed clause is "when your opponent activates a monster effect ON THE FIELD", and a card that answered true
## without a monster to destroy would be offering a Tribute that pays for nothing.
static func _wk6_chain_monster(duel, p: int, ctx: Dictionary) -> Array:
	var e: int = int(ctx.get("target_entry", -1))
	if e < 0:
		return [-1, -1]
	var ep := -1
	var ez := -1
	if CustomDuelOps.is_joey(duel):
		var je: int = e if e >= 0xa55b40 else (0xa55b40 + e * 20)
		var jref: int = duel.m.u16(je + 2)
		ep = ((jref >> 14) & 1) ^ (jref & 1)
		ez = (jref >> 1) & 31
	else:
		var ce: int = e if e >= 0xa15e80 else (0xa15e80 + e * 0x14)
		var cflags: int = duel.m.u16(ce + 2)
		ep = cflags & 1
		ez = (cflags >> 4) & 0x3f
	if ep != (1 - (p & 1)) or ez < 0 or ez > 4:
		return [-1, -1]
	var idx: int = CustomDuelOps.zone_idx(duel, ep, ez)
	if idx == 0 or not CustomDuelOps.is_monster(duel, idx) or not CustomDuelOps.is_face_up(duel, ep, ez):
		return [-1, -1]
	return [ep, ez]


static func can_activate(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	if cid == 4025: # Alector: "Once per turn: You can target 1 face-up card on the field; that target's effects are
		# negated during this turn." Any face-up card, either side, so the gate only needs one to exist.
		return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_hopt(duel, p, 4025) \
			and not CustomDuelOps.collect_matching_zones(duel, func(_d, _pl, _zz, idx): return idx != 0 and CustomDuelOps.is_face_up(_d, _pl, _zz)).is_empty()
	if cid == 4022: # Zero Gardna: a Tribute-Self ignition, usable in either player's turn.
		return loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5
	var opp = 1 - p
	var ev := str(ctx.get("event", "free"))
	var t = CustomDuelOps.turn_number(duel)
	if z >= 0 and z < 5 and loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.is_face_up(duel, p, z):
		return false
	if z >= 0 and z < 5 and bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
		return false
	# Destiny HERO - Denier (3207) clause 2: "If you have a "Destiny HERO" monster on your field or in your GY,
	# other than "Destiny HERO - Denier": You can Special Summon this card from your GY. You can only use this
	# effect of "Destiny HERO - Denier" once per Duel." A GY ignition, so it activates from the GY only, and the
	# once-per-Duel limit is the engine's opd store - nothing applies that on this card's behalf, so it is applied
	# here. The partner clause is the control: no other Destiny HERO on field or in GY means no activation.
	if cid == 3207:
		if loc != CustomDuelOps.LOC_GRAVE or not CustomDuelOps.can_opd(duel, p, 3207):
			return false
		if CustomDuelOps.free_monster_zone(duel, p) < 0:
			return false
		return _denier_partner(duel, p)
	# Destiny HERO - Doom Overlord (3208) clause 2: "You can send 1 "Destiny HERO" monster from your Deck to the GY;
	# add 1 "Clock Tower Prison" or "Dark City at Midnight" from your Deck or GY to your hand, also you cannot Special
	# Summon for the rest of this turn, except DARK "HERO" monsters." A field ignition: the cost needs a Destiny HERO in
	# the Deck and the effect needs one of the two named cards in the Deck or the GY, so with neither card in the pool
	# this answers false and the refusal is measurable while the add is not.
	if cid == 3208:
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or not CustomDuelOps.can_hopt(duel, p, 3208, 1):
			return false
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i) -> bool: return _is_destiny_hero_idx(d, idx), true) < 0:
			return false
		return _doom_target_index(duel, p, CustomDuelOps.LOC_DECK) >= 0 or _doom_target_index(duel, p, CustomDuelOps.LOC_GRAVE) >= 0
	# Evil HERO Adusted Gold (3218): "You can discard this card; add 1 \"Dark Fusion\", or 1 card that specifically
	# lists \"Dark Fusion\" in its text, from your Deck to your hand, except \"Evil HERO Adusted Gold\"." A hand
	# ignition whose only requirement is a legal card in the Deck, so with an empty legal set it answers false and the
	# refusal is measurable (zz_adusted_3218's no-target control).
	if cid == 3218:
		if loc != CustomDuelOps.LOC_HAND or not CustomDuelOps.can_hopt(duel, p, 3218):
			return false
		return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i) -> bool: return _is_dark_fusion_lister_idx(d, idx), true) >= 0
	match cid:
		2500: # Obelisk: Tribute 2 monsters, destroy all opp monsters
			# c10000000: cost = Release 2 monsters you control (Obelisk itself may be one) and Obelisk has not attacked
			# this turn; target = the opponent controls a monster.
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.count_monsters(duel, p, false) >= 2 \
				and CustomDuelOps.count_monsters(duel, opp, false) > 0 and not CustomDuelOps.has_attacked(duel, p, z)
		2501: # Ra: Pay 1000 LP destroy 1 monster (or LP->100 on summon handled in trigger)
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_pay_lp(duel, p, 1000) and CustomDuelOps.count_total_monsters_on_field(duel) > 0
		2503: # Sphere Mode: Tribute to SS Ra
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2501) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2501) >= 0)
		2504: # Immortal Phoenix: Pay 1000 LP send 1 monster to GY
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_pay_lp(duel, p, 1000) and CustomDuelOps.count_total_monsters_on_field(duel) > 0
		2508: # Armed Dragon LV10: Send 1 hand card, destroy all face-up opp monsters
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and CustomDuelOps.count_monsters(duel, opp, true) > 0
		2511, 2512: # Armed Dragon LV5 / LV7
			# c46384672 / c73879377 cfilter: the monster discarded as cost must leave at least one face-up opponent monster with ATK <= its ATK.
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or CustomDuelOps.count_monsters(duel, opp, false) == 0:
				return false
			return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return _armed_discard_ok(d, p, idx), true) >= 0
		2514: # Armityle Phantom of Fury: give control to opponent
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2514, z) and CustomDuelOps.free_monster_zone(duel, opp) >= 0 and CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2]
		2515, 2528: # BLS Envoy / Chaos Sorcerer banish 1 monster
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or not CustomDuelOps.can_opt(duel, p, cid, z):
				return false
			if cid == 2515 and int(CustomDuelOps.zflags(duel, p, z).get("bls_effect_turn", -1)) == t:
				return false
			if cid == 2528:
				return CustomDuelOps.count_monsters(duel, opp, true) + CustomDuelOps.count_monsters(duel, p, true) > 0
			return CustomDuelOps.count_total_monsters_on_field(duel) > 0
		2519: # BEUD God-Surpassing Servant
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP and (int(CustomDuelOps.zflags(duel, p, z).get("beud_uses_turn", -1)) != t or int(CustomDuelOps.zflags(duel, p, z).get("beud_uses_count", 0)) < 3)
		2524: # Breaker the Magical Warrior
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.get_counter(duel, p, z, "spell") >= 1 and (CustomDuelOps.count_st(duel, opp, true) + CustomDuelOps.count_st(duel, p, true)) > 0
		2525: # Calamity Hamon: reveal in hand add Sacred Beast Spell & discard 1
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2525) and _has_sacred_beast_st_in_deck(duel, p, true)
		2526: # Cerulean Sacred Phoenix: destroy Nephthys cards, destroy opp monsters
			var ce_can := false
			for ce_k in 11:
				var ce_i: int = CustomDuelOps.zone_idx(duel, p, ce_k)
				if ce_i != 0 and CustomDuelOps.is_face_up(duel, p, ce_k) and CustomDuelOps.raw_id(duel, ce_i) in CustomDuelOps.NEPHTHYS_IDS:
					ce_can = true
			if not ce_can:
				ce_can = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NEPHTHYS_IDS, false) >= 0
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and ce_can and CustomDuelOps.can_hopt(duel, p, 2526) and CustomDuelOps.count_monsters(duel, opp, false) > 0
		2527: # CED Envoy of End
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2527, z) and CustomDuelOps.can_pay_lp(duel, p, 1000) and int(CustomDuelOps.pflags(duel, p).get("ced_locked_turn", -1)) != t
		2532: # Cyber Dragon Core GY effect
			return loc == CustomDuelOps.LOC_GRAVE and CustomDuelOps.can_hopt(duel, p, 2532) and CustomDuelOps.count_monsters(duel, p, false) == 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.cyber_dragon_name_in(d, idx, CustomDuelOps.LOC_DECK), true) >= 0
		2537: # Cyber Dragon Zwei: reveal Spell -> name becomes Cyber Dragon
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2537, z) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.is_spell(d, idx), false) >= 0
		2539: # Cyber End Decisive Strike (Quick/Chain handled)
			return false
		2542: # DMG Dragon Knight: discard 1, destroy 1 face-up card
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2542, z) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return CustomDuelOps.is_face_up(d, pl, zz), true, true).is_empty()
		2545, 2546, 2593, 2635, 2638, 2639, 2643, 2648, 2660, 2741, 2772, 2785:
			# Chain negates
			if ev != "chain_negate":
				return false
			var is_sp := bool(ctx.get("is_spell", false))
			var is_tr := bool(ctx.get("is_trap", false))
			if cid == 2545:
				return is_sp and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0
			if cid == 2546:
				return is_sp and int(ctx.get("chain_p", -1)) == opp and CustomDuelOps.can_opt(duel, p, 2546, z)
			if cid in [2593]:
				return is_sp
			if cid in [2635, 2639]:
				return is_sp and CustomDuelOps.can_opt(duel, p, cid, z)
			if cid == 2638:
				return is_sp and int(ctx.get("chain_p", -1)) == opp and CustomDuelOps.can_hopt(duel, p, 2638) and _has_shining_sarc(duel, p)
			if cid == 2643:
				return int(ctx.get("chain_p", -1)) == opp and CustomDuelOps.can_hopt(duel, p, 2643) and bool(ctx.get("targets_sarc_or_mentor", false))
			if cid == 2648:
				return is_tr
			if cid == 2660:
				return (is_sp or is_tr) and CustomDuelOps.can_opt(duel, p, 2660, z)
			if cid == 2741:
				return is_tr and bool(ctx.get("is_normal_trap", true)) and CustomDuelOps.can_pay_lp(duel, p, 1000)
			if cid == 2772:
				return is_sp and bool(ctx.get("is_normal_spell", true)) and CustomDuelOps.can_pay_lp(duel, p, 1000)
			return false
		2560: # Flame Wingman - Infernal Rage: Tribute if Fusion w/ Normal -> SS E-HERO <= Lv7
			# "from your Deck or Extra Deck" (2026-12-25): the offer gate asks BOTH piles with the one printed predicate,
			# so a legal card that is only in the Deck no longer leaves the effect unofferable. The predicate is the same
			# text the resolve below uses and it is applied identically to both piles by two_pile_has_candidate.
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and _fused_with_normal(duel, p, z) and CustomDuelOps.can_hopt(duel, p, 92560) and CustomDuelOps.two_pile_has_candidate(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_FUSION, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 7 and not CustomCardEffects.can_normal_summon(d, p, CustomDuelOps.raw_id(d, idx), false))
		2567: # E-HERO Tempest: send 1 other card you control to GY, protect 1 monster from battle
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and (CustomDuelOps.total_field_cards(duel, p) >= 2)
		2568: # E-HERO Thunder Giant: discard 1, destroy monster < ATK
			var my_atk = CustomDuelOps.eff_atk(duel, p, z)
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2568, z) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and not (pl == p and zz == z) and CustomDuelOps.base_atk(d, idx) < my_atk, true, true).is_empty()
		2569: # Voltic Thunder Tribute
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and _fused_with_normal(duel, p, z) and CustomDuelOps.can_hopt(duel, p, 92569) and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true) >= 0
		2572: # Exiled Force
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.count_total_monsters_on_field(duel) >= 1
		2578, 2586, 2601, 2633, 2634: # Millennium monsters: hand -> Continuous Spell, or Continuous Spell -> SS
			if loc == CustomDuelOps.LOC_HAND:
				return CustomDuelOps.can_hopt(duel, p, cid) and CustomDuelOps.free_st_zone(duel, p) >= 0
			if loc == CustomDuelOps.LOC_FIELD_ST:
				if cid in [2578, 2601]:
					return false # c63947968 / c37552929: the Continuous Spell effect is a trigger on the opponent's chain (on_millennium_chain), not an ignition
				var has_ankh = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2608) >= 0
				# 2633/2634/2586: the hand effect and the Continuous Spell effect each have their own once-per-turn (slot 1).
				var st_slot: int = 1 if cid in [2586, 2633, 2634] else 0
				return CustomDuelOps.can_hopt(duel, p, cid, st_slot) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and (has_ankh or CustomDuelOps.can_pay_lp(duel, p, 2000))
			return false
		2581, 2582, 2585: # Gandora / Gandora-G / Gigarays
			if cid == 2582 and not CustomDuelOps.can_hopt(duel, p, 2582, 1):
				return false
			if cid == 2585 and (not CustomDuelOps.can_opt(duel, p, 2585, z) or _count_distinct_ids_in_gy(duel, p, CustomDuelOps.GANDORA_IDS) < 1):
				return false
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.get_lp(duel, p) > 1
		2590: # Horus Black Flame Deity (hand reveal -> send 1, send 1 on field)
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2590) and _has_faceup_name(duel, p, "king's sarcophagus") and _has_archetype_on_field(duel, p, CustomDuelOps.HORUS_IDS)
		2594: # Inferno Uria: hand search Trap OR field Quick destroy S/T
			if loc == CustomDuelOps.LOC_HAND:
				return CustomDuelOps.can_hopt(duel, p, 2594) and _has_sacred_beast_st_in_deck(duel, p, false)
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2594, z) and (CustomDuelOps.count_st(duel, opp, true) + CustomDuelOps.count_st(duel, p, true)) > 0
		2595: # Infinity Raviel: hand search SB monster OR field Tribute 2 SB destroy all opp monsters
			if loc == CustomDuelOps.LOC_HAND:
				return CustomDuelOps.can_hopt(duel, p, 2595) and _has_sacred_beast_monster_in_deck(duel, p, 2595)
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2595, z) and _collect_monster_zones(duel, p, func(d, _pl, zz, idx): return zz != z and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SACRED_BEAST_IDS).size() >= 2
		2596: # King of the Swamp: discard to add Polymerization
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.NATIVE_POLYMERIZATION) >= 0
		2600: # Magical Scientist: pay 1000 LP, SS Lv<=6 Fusion
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_pay_lp(duel, p, 1000) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _s): return CustomDuelOps.monster_level(d, idx) <= 6, true) >= 0
		2612: # Millennium Seeker: GY swap target
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_hopt(duel, p, 2612, 1) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE) > 0
		2613: # Millennium-Eyes Illusionist: discard -> equip opp monster to Relinquished/Eyes Restrict
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.can_hopt(duel, p, 2613) and CustomDuelOps.free_st_zone(duel, p) >= 0 and _has_archetype_on_field(duel, p, CustomDuelOps.EYES_RESTRICT_IDS) and CustomDuelOps.count_monsters(duel, opp, false) > 0
		2614: # Millennium-Eyes Restrict
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2614, z) and CustomDuelOps.free_st_zone(duel, p) >= 0 and (CustomDuelOps.count_monsters(duel, opp, false) > 0 or CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE) > 0)
		2624: # Raviel: Tribute 1 monster gain ATK
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2624, z) and CustomDuelOps.count_monsters(duel, p, false) >= 2
		2625: # Raviel Shimmering Scraper: hand discard double ATK OR GY tribute 1 add to hand
			if loc == CustomDuelOps.LOC_HAND:
				return CustomDuelOps.can_hopt(duel, p, 2625) and CustomDuelOps.has_faceup_id(duel, p, 2624)
			if loc == CustomDuelOps.LOC_GRAVE:
				return CustomDuelOps.can_hopt(duel, p, 2625) and CustomDuelOps.count_monsters(duel, p, false) > 0
			return false
		2626: # Reactor Slime: MP spawn 2 Tokens OR BP Quick Tribute set Metal Reflect Slime
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or not CustomDuelOps.can_hopt(duel, p, 2626):
				return false
			if CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP:
				return CustomDuelOps.free_st_zone(duel, p) >= 0 and _find_metal_reflect(duel, p) >= 0
			return CustomDuelOps.free_monster_zone(duel, p) >= 0
		3247: # Hand of Nephthys: Tribute this card and 1 other monster; SS 1 "Sacred Phoenix of Nephthys" (2630) from your hand or Deck
			# Ignition effect (Main Phase, own turn). "1 other monster" is one other monster you control (parent confirmed). The Tribute frees two zones, so no zone check.
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2] and CustomDuelOps.count_monsters(duel, p, false) >= 2 and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2630) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2630) >= 0)
		2628: # Red-Eyes Darkness Metal Dragon: SS 1 Dragon from hand or GY
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2628, z) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and (_find_race_in_pile(duel, p, CustomDuelOps.LOC_HAND, 1, 2628) >= 0 or (not CustomDuelOps.is_necrovalley_active(duel) and _find_race_in_pile(duel, p, CustomDuelOps.LOC_GRAVE, 1, 2628) >= 0))
		2663: # The Wicked Eraser: MP self-destruct
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.turn_player(duel) == p and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2]
		2664: # Ra Sun God of Darkness: discard Sun God cards -> opp sends monsters
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2664, z) and CustomDuelOps.count_monsters(duel, opp, false) > 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SUN_GOD_IDS, false) >= 0
		2667: # Toon Cannon Soldier: Tribute 1 monster, 500 dmg
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.count_monsters(duel, p, false) >= 1
		2676: # Tyrant Burst Dragon: equip to 1 monster you control
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.free_st_zone(duel, p) >= 0 and CustomDuelOps.count_monsters(duel, p, true) >= 2
		2677: # Uria: destroy 1 Set S/T opp controls
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2677, z) and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == opp and zz >= 5 and zz < 10 and not CustomDuelOps.is_face_up(d, pl, zz), false, true).is_empty()
		2682: # Winged Kuriboh LV10: Opp BP Tribute -> destroy ATK pos & burn
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.turn_player(duel) == opp and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP
		2683: # Winged Kuriboh LV6 (2): "When an opponent's monster declares an attack, or when your opponent
			# activates a monster effect on the field: You can Tribute this card; destroy that monster, and if you
			# do, inflict damage equal to its original ATK."
			# TWO TRIGGER EVENTS, TWO BRANCHES, because the monster to destroy is named by a different field in
			# each: an attack declaration carries atk_p/atk_z, a chain link carries its entry. A gate that answered
			# true with no monster to destroy would offer a Tribute that pays for nothing, so each branch checks its
			# own named monster is really there.
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z > 4 or not CustomDuelOps.is_face_up(duel, p, z):
				return false
			if ev == "attack_declare":
				var wk6_gaz: int = int(ctx.get("atk_z", -1))
				return int(ctx.get("atk_p", -1)) == opp and wk6_gaz >= 0 and wk6_gaz < 5 \
					and CustomDuelOps.zone_idx(duel, opp, wk6_gaz) != 0 and CustomDuelOps.is_face_up(duel, opp, wk6_gaz)
			if ev == "chain_negate":
				return bool(ctx.get("is_monster", false)) and int(_wk6_chain_monster(duel, p, ctx)[0]) >= 0
			return false
		2684: # Winged Kuriboh LV9 (Quick Effect): SS itself from the hand, only as Chain Link 3+
			if loc != CustomDuelOps.LOC_HAND or CustomDuelOps.free_monster_zone(duel, p) < 0:
				return false
			if CustomDuelOps.find_zone_of_id(duel, p, 2684, true) >= 0: # you can only control 1 face-up copy
				return false
			var tl9 := int(ctx.get("target_link", -1))
			return tl9 >= 1 or (tl9 < 0 and CustomDuelOps.chain_depth(duel) >= 2)
		2685: # Winged Kuriboh Sabatiel LV10: reveal in hand pay half LP search Poly/Fusion OR opp turn LP<=1000 SS
			if loc != CustomDuelOps.LOC_HAND or not CustomDuelOps.can_hopt(duel, p, 2685):
				return false
			if CustomDuelOps.turn_player(duel) == opp and CustomDuelOps.get_lp(duel, p) <= 1000 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				return true
			return CustomDuelOps.get_lp(duel, p) > 1 and _find_fusion_spell_in_deck(duel, p) >= 0
		2687, 2688, 2689, 2691: # Union Contact Fusions discard 1 -> destroy target
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) == 0:
				return false
			if cid == 2687:
				return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == opp and zz >= 5 and CustomDuelOps.is_face_up(d, pl, zz), false, true).is_empty()
			if cid == 2688:
				return (CustomDuelOps.count_monsters(duel, opp, false) + CustomDuelOps.count_st(duel, opp, true)) > 0
			if cid == 2689:
				return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == opp and zz >= 5 and zz < 10 and not CustomDuelOps.is_face_up(d, pl, zz), false, true).is_empty()
			return not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and not CustomDuelOps.is_face_up(d, pl, zz), false, true).is_empty()
		2690, 2692: # Union equip/unequip
			if loc == CustomDuelOps.LOC_FIELD_MONSTER:
				return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.free_st_zone(duel, p) >= 0 and ((cid == 2690 and CustomDuelOps.has_faceup_id(duel, p, 2686)) or (cid == 2692 and (CustomDuelOps.has_faceup_id(duel, p, 2686) or CustomDuelOps.has_faceup_id(duel, p, 2690))))
			if loc == CustomDuelOps.LOC_FIELD_ST:
				return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.free_monster_zone(duel, p) >= 0
			return false
		2705: # Woodland Sprite: send 1 Equip Card equipped to this card -> 500 dmg
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.equip_count_on_monster(duel, p, z) > 0
		2721: # Gray Wing: MP1 discard 1 -> double attack
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_M1 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and int(CustomDuelOps.zflags(duel, p, z).get("multi_atk_2", -1)) != t
		2742: # Possessed Dark Soul: Tribute -> take all opp face-up Lv<=3
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_level(d, idx) <= 3, false, true).is_empty()
		2758: # Spirit Ryu (Battle Step)
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.monster_race(d, idx) == 1, false) >= 0
		2765: # Throwstone Unit: Tribute 1 Warrior, destroy monster w/ DEF <= this ATK
			var my_atk2 = CustomDuelOps.eff_atk(duel, p, z)
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and _collect_monster_zones(duel, p, func(d, _pl, _z, idx): return CustomDuelOps.monster_race(d, idx) == 15).size() >= 1 and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_def(d, pl, zz) <= my_atk2, true, true).is_empty()
		2778: # Winged Minion: Tribute -> +700 ATK/DEF to 1 Fiend
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return zz < 5 and not (pl == p and zz == z) and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 3, true, false).is_empty()
		2794: # Des Lacooda: flip face-down DEF
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2794, z)
	return false


static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> void:
	p &= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	match cid:
		4025: # Alector: target 1 face-up card, either side, and negate its effects for this turn. The negation is the
			# zone flag the activation gate already reads (CustomEffectsStaples.effects_negated_at), stamped with this
			# turn's number, so it lapses by itself when the turn ends. The once-per-turn is spent here, not at the gate.
			var al_pick := func(d, pl, zz, idx) -> bool: return idx != 0 and CustomDuelOps.is_face_up(d, pl, zz)
			CustomDuelOps.choose_zone_then(duel, p, al_pick, true, true, func(al_t: Dictionary) -> void:
				CustomDuelOps.mark_hopt(duel, p, 4025)
				CustomDuelOps.set_zflag_net(duel, int(al_t["p"]), int(al_t["z"]), "effects_negated_until", t))
			return
		4022: # Zero Gardna: "You can Tribute this card to activate its effect. If you do, monsters you control
			# cannot be destroyed by battle, and you take no Battle Damage, during this turn." The Tribute is the cost
			# and lands first; the two halves are the flags the engine's own battle paths read (no_battle_damage_turn
			# and the per-zone indest_battle stamp), both turn-scoped by the same turn number, and they cover the
			# monsters I control when it resolves - the print has no "and monsters Summoned after".
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z >= 5:
				return
			if not CustomDuelOps.tribute_zone(duel, p, z):
				return
			CustomDuelOps.set_pflag_net(duel, p, "no_battle_damage_turn", t)
			for zg_z in 5:
				if CustomDuelOps.zone_idx(duel, p, zg_z) != 0 and CustomDuelOps.is_face_up(duel, p, zg_z):
					CustomDuelOps.stamp_indest_battle(duel, p, zg_z)
			return
		3218: # Evil HERO Adusted Gold: discard this card (hand -> GY) as the cost, then add Dark Fusion or a card that
		# lists it from the Deck to the hand. The cost is paid by moving the card that was activated, found by id in the
		# hand, so the activation itself is the discard and no separate window is raised.
			if CustomDuelOps.can_hopt(duel, p, 3218) and not CustomDuelOps.net_remote_owner(duel, p):
				var ag_pick: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i) -> bool: return _is_dark_fusion_lister_idx(d, idx), true)
				if ag_pick >= 0:
					var ag_hand: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3218)
					if ag_hand >= 0:
						CustomDuelOps.mark_hopt(duel, p, 3218)
						CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, ag_hand, p, CustomDuelOps.LOC_GRAVE)
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ag_pick)
		3208: # Destiny HERO - Doom Overlord clause 2: send 1 Destiny HERO from the Deck to the GY, add Clock Tower Prison
			# or Dark City at Midnight from the Deck or GY, then lock Special Summons to DARK "HERO" monsters for the turn.
			# BOTH PICKS ARE THE PLAYER'S. The send used to be choose_pile_card - the engine scored the pile and moved
			# the winner - and the add loop took the Deck first and the GY only when the Deck had nothing, so on a board
			# with a named card in both piles the GY was unreachable. Slot 1 is clause 2's own once-per-turn: the printed
			# text says each effect once per turn, and sharing slot 0 with clause 1's summon trigger (line 1833) meant
			# either half locked the other out for the turn.
			if CustomDuelOps.can_hopt(duel, p, 3208, 1) and not CustomDuelOps.net_remote_owner(duel, p):
				CustomDuelOps.mark_hopt(duel, p, 3208, 1)
				var doom_send_pred := func(d, idx, _i) -> bool: return _is_destiny_hero_idx(d, idx)
				var doom_target_pred := func(d, idx, _i) -> bool: return CustomDuelOps.name_matches(d, idx, "clock tower prison") or CustomDuelOps.name_matches(d, idx, "dark city at midnight")
				var doom_take := func(dloc: int) -> void:
					CustomDuelOps.choose_pile_then(duel, p, dloc, doom_target_pred, true, func(di: int) -> void:
						if di >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, dloc, di)
							CustomDuelOps.set_pflag_net(duel, p, "ss_lock_until_ep", t)
							CustomDuelOps.set_pflag_net(duel, p, "ss_lock_kind", "dark_hero"))
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, doom_send_pred, true, func(doom_send: int) -> void:
					if doom_send < 0:
						return
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, doom_send, p, CustomDuelOps.LOC_GRAVE)
					var doom_has_deck: bool = _doom_target_index(duel, p, CustomDuelOps.LOC_DECK) >= 0
					var doom_has_gy: bool = _doom_target_index(duel, p, CustomDuelOps.LOC_GRAVE) >= 0
					if doom_has_deck and doom_has_gy:
						var doom_title := CustomDuelOps.lang_text("اختر مكان البطاقة المضافة", "Elige de dónde añadir la carta", "Choose where to add the card from")
						var doom_labels := [CustomDuelOps.lang_text("مجموعتك", "Tu Deck", "Your Deck"), CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
						if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
							return CustomDuelOps.ask_pick(duel, p, doom_title, doom_labels, [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE], doom_take)):
							return
					elif doom_has_deck or doom_has_gy:
						doom_take.call(CustomDuelOps.LOC_DECK if doom_has_deck else CustomDuelOps.LOC_GRAVE))
		3207: # Destiny HERO - Denier clause 2: Special Summon this card from your GY, once per Duel
			var den_gy: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3207)
			if den_gy >= 0 and CustomDuelOps.can_opd(duel, p, 3207) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				CustomDuelOps.mark_opd(duel, p, 3207)
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, den_gy, p, true, false)
		2500: # Obelisk: Release 2 monsters you control (the player picks them, Obelisk itself allowed), destroy all opp monsters
			if CustomDuelOps.count_monsters(duel, p, false) >= 2:
				CustomDuelOps.set_zflag_net(duel, p, z, "cannot_atk_turn", t)
				var ob_second := func(first) -> void:
					var fz: int = int(first["z"])
					var ob_finish := func(second) -> void:
						CustomDuelOps.tribute_zone(duel, p, fz)
						CustomDuelOps.tribute_zone(duel, p, int(second["z"]))
						for zz in 5:
							if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
								CustomDuelOps.destroy_zone(duel, opp, zz)
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5 and zz != fz, false, false, ob_finish,
							CustomDuelOps.lang_text("اختر الوحش الثاني للتضحية به (2 من 2)", "Elige el segundo monstruo para sacrificar (2 de 2)", "Choose the 2nd monster to Tribute (2 of 2)"))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, ob_second,
					CustomDuelOps.lang_text("اختر وحشاً للتضحية به (1 من 2). يمكنك اختيار العملاق نفسه", "Elige un monstruo para sacrificar (1 de 2). Puedes elegir al propio Obelisco", "Choose a monster to Tribute (1 of 2). Obelisk itself may be chosen"))
		2501: # Ra pay 1000 LP destroy 1
			if CustomDuelOps.pay_lp(duel, p, 1000):
				var pick_run676 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, pick_run676)
		2503: # Sphere Mode -> Tribute to SS Ra (4000/4000)
			var controller = p
			CustomDuelOps.tribute_zone(duel, controller, z)
			var ri = CustomDuelOps.find_pile_index_by_id(duel, controller, CustomDuelOps.LOC_HAND, 2501)
			var rloc = CustomDuelOps.LOC_HAND
			if ri < 0:
				ri = CustomDuelOps.find_pile_index_by_id(duel, controller, CustomDuelOps.LOC_DECK, 2501)
				rloc = CustomDuelOps.LOC_DECK
			if ri >= 0:
				# ignore_conditions: the card's own text says "ignoring its Summoning conditions", and without the
				# argument the pile route refuses Ra ("Cannot be Special Summoned") AFTER Sphere Mode is Tributed -
				# the cost is paid and nothing arrives. The same clause one card over already passes it: 2504's End
				# Phase summons 2503 with "-1, true" (custom_effects_monsters_1.gd:2983, measured 2026-12-10).
				var rz = CustomDuelOps.special_summon_from_pile(duel, controller, rloc, ri, controller, true, false, -1, true)
				if rz >= 0:
					CustomDuelOps.set_stat_val(duel, controller, rz, 4000, 4000, false)
		2504: # Immortal Phoenix pay 1000 LP send 1 monster to GY
			if CustomDuelOps.pay_lp(duel, p, 1000):
				var pick_run693 := func(pick) -> void:
					CustomDuelOps.send_zone_to_gy(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return zz < 5 and not (pl == p and zz == z), true, true, pick_run693)
		2508: # Armed Dragon LV10 send 1 card -> destroy all face-up opp
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				var ad_after := func() -> void:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz):
							CustomDuelOps.destroy_zone(duel, opp, zz)
				CustomDuelOps.discard_cost(duel, p, ad_after, 1, true)
		2511: # Armed Dragon LV5 send 1 monster -> destroy opp monster w/ ATK <= sent
			# The player picks the monster to send (it decides which targets qualify), like LV7 below.
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return _armed_discard_ok(d, p, idx), true, func(hi: int) -> void:
				var satk = CustomDuelOps.base_atk(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi))
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE)
				var pick_run708 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_atk(d, pl, zz) <= satk, true, true, pick_run708), true)
		2512: # Armed Dragon LV7 send 1 monster -> destroy all opp monsters w/ ATK <= sent
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return _armed_discard_ok(d, p, idx), true, func(hi: int) -> void:
				var satk = CustomDuelOps.base_atk(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi))
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE)
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.eff_atk(duel, opp, zz) <= satk:
						CustomDuelOps.destroy_zone(duel, opp, zz), true)
		2514: # Phantom of Fury give control to opp
			CustomDuelOps.mark_opt(duel, p, 2514, z)
			var nz = CustomDuelOps.change_control(duel, p, z, opp, false)
			if nz >= 0:
				CustomDuelOps.set_zflag_net(duel, opp, nz, "control_changed_turn", t)
				CustomDuelOps.set_zflag_net(duel, opp, nz, "orig_owner", p)
		2515, 2528:
			CustomDuelOps.mark_opt(duel, p, cid, z)
			if cid == 2515:
				CustomDuelOps.set_zflag_net(duel, p, z, "bls_effect_turn", t)
			CustomDuelOps.set_zflag_net(duel, p, z, "cannot_atk_turn", t)
			# 2515's printed clause is "This card cannot attack the turn this effect is activated" (2026-12-26). The
			# key above is read only by the double-attack branch (:2812) and by :3678; the ATTACK GATE reads the other
			# spelling, cannot_attack_turn (custom_card_effects.gd:1835), and both modes ask that gate: Core at
			# duel_port_e.gd:873 inside f571810, Joey at joey_port_c.gd:199 inside _jc_attack_eval. So the clause was
			# written in a spelling no gate reads; both are written here and the older key is kept for :3678.
			if cid == 2515:
				CustomDuelOps.set_zflag_net(duel, p, z, "cannot_attack_turn", t)
			# The target is the player's choice (it was auto-picked).
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and not (pl == p and zz == z) and (cid == 2515 or CustomDuelOps.is_face_up(d, pl, zz)), true, true, func(pick: Dictionary) -> void:
				CustomDuelOps.banish_zone(duel, int(pick["p"]), int(pick["z"])))
		2519: # BEUD God-Surpassing Servant
			var zf = CustomDuelOps.zflags(duel, p, z)
			if int(zf.get("beud_uses_turn", -1)) != t:
				CustomDuelOps.set_zflag_net(duel, p, z, "beud_uses_turn", t)
				CustomDuelOps.set_zflag_net(duel, p, z, "beud_uses_count", 0)
			CustomDuelOps.set_zflag_net(duel, p, z, "beud_uses_count", int(zf.get("beud_uses_count", 0)) + 1)
			var pick_run739 := func(pick) -> void:
				CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and ((zz < 5 and t in CustomDuelOps.zflags(d, pl, zz).get("ss_turn_hist", [])) or not CustomDuelOps.is_face_up(d, pl, zz)), true, true, pick_run739)
		2524: # Breaker remove 1 spell counter -> destroy 1 S/T
			if CustomDuelOps.get_counter(duel, p, z, "spell") >= 1:
				CustomDuelOps.add_counter(duel, p, z, "spell", -1)
				var pick_run745 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz >= 5, true, true, pick_run745)
		2525, 2594, 2595:
			if loc == CustomDuelOps.LOC_HAND:
				CustomDuelOps.mark_hopt(duel, p, cid)
				var sb_flt: Callable
				if cid == 2525:
					sb_flt = func(d, idx, _s): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.raw_id(d, idx) in [2548, 2577, 2629]
				elif cid == 2594:
					sb_flt = func(d, idx, _s): return CustomDuelOps.is_trap(d, idx) and CustomDuelOps.raw_id(d, idx) in [2553, 2707]
				else:
					sb_flt = func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SACRED_BEAST_IDS and CustomDuelOps.raw_id(d, idx) != 2595
				# The player picks which card to add (it was auto-picked).
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, sb_flt, true, func(di: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di)
					CustomDuelOps.discard_cost(duel, p, func() -> void: pass))
			elif cid == 2594:
				CustomDuelOps.mark_opt(duel, p, 2594, z)
				# "You can target 1 Spell/Trap on the field; destroy it." The target is the player's to pick; the
				# first candidate taken automatically was the automatic pick the player complained about.
				CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz >= 5, true, true, func(uria_tgt: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, int(uria_tgt["p"]), int(uria_tgt["z"])))
			elif cid == 2595:
				CustomDuelOps.mark_opt(duel, p, 2595, z)
				var sb = _collect_monster_zones(duel, p, func(d, _pl, zz, idx): return zz != z and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SACRED_BEAST_IDS)
				if sb.size() >= 2:
					# The player chooses which 2 other Sacred Beasts to Tribute.
					var rv_run := func(zs: Array) -> void:
						if zs.size() < 2:
							return
						CustomDuelOps.tribute_zone(duel, p, int(zs[0][1]))
						CustomDuelOps.tribute_zone(duel, p, int(zs[1][1]))
						var cnt = 0
						for zz in 5:
							if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.destroy_zone(duel, opp, zz):
								cnt += 1
						CustomDuelOps.add_stat_mod(duel, p, z, cnt * 1000, 0, false)
					var rv_pred := func(d, pl, zz, idx) -> bool:
						return pl == p and zz < 5 and zz != z and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SACRED_BEAST_IDS
					_pick_zones(duel, p, rv_pred, 2, false, rv_run)
		2526: # Cerulean Sacred Phoenix (c24175232): destroy 1 to (opp monsters) "Nephthys" cards in your hand and/or face-up field, then destroy that many opp monsters
			CustomDuelOps.mark_hopt(duel, p, 2526)
			var ce_max: int = CustomDuelOps.count_monsters(duel, opp, false)
			var ce_n: Array = [0]
			var ce_ids: Array = CustomDuelOps.NEPHTHYS_IDS
			var ce_fpred := func(d, pl, zz, idx) -> bool: return pl == p and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.raw_id(d, idx) in ce_ids
			var ce_hflt := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in ce_ids
			var ce_step: Array = [null]
			var ce_finish := func() -> void:
				if int(ce_n[0]) <= 0:
					return
				var ce_opred := func(_d, pl, zz, _idx) -> bool: return pl == opp and zz < 5
				_pick_zones(duel, p, ce_opred, mini(int(ce_n[0]), CustomDuelOps.count_monsters(duel, opp, false)), true, func(zs: Array) -> void:
					for ce_z in zs:
						CustomDuelOps.destroy_zone(duel, opp, int(ce_z[1])))
			ce_step[0] = func() -> void:
				var ce_has_f := false
				for ce_zz in 11:
					var ce_ix: int = CustomDuelOps.zone_idx(duel, p, ce_zz)
					if ce_ix != 0 and bool(ce_fpred.call(duel, p, ce_zz, ce_ix)):
						ce_has_f = true
				var ce_has_h: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ce_hflt, false) >= 0
				if int(ce_n[0]) >= ce_max or not (ce_has_f or ce_has_h):
					ce_finish.call()
					return
				var ce_next := func() -> void:
					CustomDuelOps.after_queue(duel, func() -> void: (ce_step[0] as Callable).call())
				var ce_do_f := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, ce_fpred, true, false, func(pk: Dictionary) -> void:
						if CustomDuelOps.destroy_zone(duel, p, int(pk["z"])):
							ce_n[0] = int(ce_n[0]) + 1
						ce_next.call())
				var ce_do_h := func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ce_hflt, false, func(hi: int) -> void:
						CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
						ce_n[0] = int(ce_n[0]) + 1
						ce_next.call())
				var ce_pick_src := func() -> void:
					if ce_has_f and ce_has_h:
						var ce_q: String = CustomDuelOps.lang_text("تدمير من الميدان؟ (لا = من اليد)", "¿Destruir del campo? (No = de la mano)", "Destroy from the field? (No = from the hand)")
						if not CustomDuelOps.ask_optional(duel, p, ce_q, ce_do_f, ce_do_h):
							ce_do_f.call()
					elif ce_has_f:
						ce_do_f.call()
					else:
						ce_do_h.call()
				if int(ce_n[0]) == 0:
					ce_pick_src.call()
				else:
					var ce_more: String = CustomDuelOps.lang_text("تدمير بطاقة نفتيس أخرى؟", "¿Destruir otra carta \"Nephthys\"?", "Destroy another \"Nephthys\" card?")
					if not CustomDuelOps.ask_optional(duel, p, ce_more, ce_pick_src, ce_finish):
						ce_finish.call()
			(ce_step[0] as Callable).call()
		2527: # Chaos Emperor Dragon
			CustomDuelOps.mark_opt(duel, p, 2527, z)
			if CustomDuelOps.pay_lp(duel, p, 1000):
				# CLAUSE 4, "you cannot activate other cards or effects during the turn you activate this card's effect":
				# this is the TREE-WIDE lock, the same flag 2622 Obliterate!!! writes and CustomDuelOps.other_effects_locked
				# reads - consulted by CustomCardEffects.can_activate (extra pool, both engines) and by the two port
				# validators (duel_port_h.gd f551a40, joey_port_y.gd f59dd90) for base-set cards. Until 2026-12-16 the
				# only flag written here was ced_locked_turn, which nothing but this card's own can_activate read, so the
				# printed clause did nothing at all. Measured: ced_2527_lock.json.
				CustomDuelOps.set_pflag_net(duel, p, "no_other_effects_turn", t)
				CustomDuelOps.set_pflag_net(duel, p, "ced_locked_turn", t)
				var opp_sent = 0
				for pl in 2:
					for zz in 11:
						if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
							if CustomDuelOps.send_zone_to_gy(duel, pl, zz) and pl == opp:
								opp_sent += 1
					for hi in range(CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND) - 1, -1, -1):
						if CustomDuelOps.move_pile_card(duel, pl, CustomDuelOps.LOC_HAND, hi, pl, CustomDuelOps.LOC_GRAVE) > 0 and pl == opp:
							opp_sent += 1
				CustomDuelOps.damage(duel, opp, opp_sent * 300, false)
		2532: # Cyber Dragon Core GY banish
			var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2532)
			if gi >= 0:
				# "You can banish this card from your GY": the Yes/No is the optional decision. Declining leaves
				# the card in the GY, summons nothing and does not use the once-per-turn.
				var core_banish := func() -> void:
					# Necrovalley (2846): the banish is the cost, so a refused banish must not Special Summon.
					if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi) <= 0:
						return
					# The once-per-turn is spent only now that the cost is paid.
					CustomDuelOps.mark_hopt(duel, p, 2532)
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.cyber_dragon_name_in(d, idx, CustomDuelOps.LOC_DECK), true, func(di: int) -> void:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, di, p, true, false))
				if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("استبعاد هذه البطاقة من المقبرة؟", "¿Desterrar esta carta del Cementerio?", "Banish this card from your GY?"), core_banish):
					core_banish.call()
		2537: # Cyber Dragon Zwei reveal Spell
			CustomDuelOps.mark_opt(duel, p, 2537, z)
			CustomDuelOps.set_zflag_net(duel, p, z, "name_cyber_dragon_turn", t)
		2542: # DMG Dragon Knight discard 1 destroy 1 face-up
			CustomDuelOps.mark_opt(duel, p, 2542, z)
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				var dk_after := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return CustomDuelOps.is_face_up(d, pl, zz) and not (pl == p and zz == z), true, true, func(pick: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"])))
				CustomDuelOps.discard_cost(duel, p, dk_after)
		2545, 2546, 2593, 2635, 2638, 2639, 2643, 2648, 2660, 2741, 2772:
			var target_entry := int(ctx.get("target_entry", -1))
			if cid == 2545 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				# "You can discard 1 card": the player picks which card (before it always discarded hand slot 0).
				var te_2545: int = target_entry
				CustomDuelOps.discard_cost(duel, p, func() -> void:
					if te_2545 >= 0:
						CustomDuelOps.negate_chain_entry(duel, te_2545, true))
			elif cid in [2546, 2635, 2639, 2660]:
				CustomDuelOps.mark_opt(duel, p, cid, z)
			elif cid in [2638, 2643]:
				CustomDuelOps.mark_hopt(duel, p, cid)
				CustomDuelOps.zone_flag_int(duel, p, z, "lv_bonus", 1, true)
			elif cid in [2741, 2772]:
				CustomDuelOps.pay_lp(duel, p, 1000)
			if target_entry >= 0 and cid != 2545:
				var destroy_neg = cid not in [2635, 2638, 2639, 2643, 2660, 2741, 2772]
				CustomDuelOps.negate_chain_entry(duel, target_entry, destroy_neg)
			if cid == 2546:
				var pick_run843 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, _zz, _idx): return pl == opp, true, true, pick_run843)
		2560: # Infernal Rage Tribute -> SS E-HERO <= Lv7
			CustomDuelOps.mark_hopt(duel, p, 92560)
			CustomDuelOps.tribute_zone(duel, p, z)
			# ONE list over the two piles, and the pick carries the pile it came from, so the summon lands from whichever
			# pile the player chose. The predicate is the printed one and it is the same text the offer gate above uses:
			# Level 7 or lower, "Elemental HERO", and not Normal Summonable/Set - which in the Extra Deck is every Fusion
			# Monster and in the Deck is asked of the engine's own reader rather than of a list kept here.
			CustomDuelOps.choose_two_piles_then(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_FUSION, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 7 and not CustomCardEffects.can_normal_summon(d, p, CustomDuelOps.raw_id(d, idx), false), CustomDuelOps.lang_text("اختر وحشا لاستدعائه", "Elige un monstruo para Invocar", "Choose a monster to Special Summon"), func(sl: int, si: int) -> void:
				CustomDuelOps.special_summon_from_pile(duel, p, sl, si, p, true, false))
		2567: # Tempest send 1 other card -> battle protect
			var tempest_idx: int = CustomDuelOps.zone_idx(duel, p, z)
			var tempest_target_run := func(pick_tgt) -> void:
				# La proteccion se replica (op 13, tempest_prot_by): la destruccion en batalla se evalua en las dos maquinas.
				CustomDuelOps.set_zflag_net(duel, p, int(pick_tgt["z"]), "tempest_prot_by", tempest_idx)
			var pick_cost_run853 := func(pick_cost) -> void:
				CustomDuelOps.send_zone_to_gy(duel, p, int(pick_cost["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(_d, pl, zz), true, false, tempest_target_run)
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz != z, false, false, pick_cost_run853)
		2568: # Thunder Giant discard 1 destroy < ATK
			CustomDuelOps.mark_opt(duel, p, 2568, z)
			var my_atk = CustomDuelOps.eff_atk(duel, p, z)
			var tg_after := func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and not (pl == p and zz == z) and CustomDuelOps.base_atk(d, idx) < my_atk, true, true, func(pick: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"])))
			CustomDuelOps.discard_cost(duel, p, tg_after)
		2569: # Voltic Thunder
			CustomDuelOps.mark_hopt(duel, p, 92569)
			CustomDuelOps.tribute_zone(duel, p, z)
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS, true, func(gi: int) -> void:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false))
		2572: # Exiled Force
			CustomDuelOps.tribute_zone(duel, p, z)
			var pick_run873 := func(pick) -> void:
				CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
			CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, pick_run873)
		2578, 2586, 2601, 2633, 2634: # Millennium hand <-> S/T
			CustomDuelOps.mark_hopt(duel, p, cid, 1 if (loc == CustomDuelOps.LOC_FIELD_ST and cid in [2586, 2633, 2634]) else 0)
			if loc == CustomDuelOps.LOC_HAND:
				var slot_i := int(ctx.get("hand_slot", CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)))
				if slot_i >= 0:
					CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_HAND, slot_i, p, true)
			elif loc == CustomDuelOps.LOC_FIELD_ST:
				var has_ankh = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2608) >= 0
				var can_lp: bool = CustomDuelOps.can_pay_lp(duel, p, 2000)
				var mil_cost := func(use_ankh: bool) -> void:
					# Official cost: pay 2000 LP, or reveal Millennium Ankh from the hand (a choice when both are possible).
					if not use_ankh and not CustomDuelOps.pay_lp(duel, p, 2000):
						return
					_millennium_st_summon(duel, p, cid, z)
				if has_ankh and can_lp:
					var asked: bool = CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("كشف أنخ الألفية (لا LP)؟ أو دفع 2000 LP", "Revelar Ankh del Milenio o pagar 2000 LP", "Reveal Millennium Ankh, or pay 2000 LP"), [CustomDuelOps.lang_text("كشف أنخ", "Revelar Ankh", "Reveal Ankh"), CustomDuelOps.lang_text("دفع 2000 LP", "Pagar 2000 LP", "Pay 2000 LP")], [true, false], mil_cost)
					if not asked:
						mil_cost.call(true)
				elif has_ankh or can_lp:
					mil_cost.call(has_ankh)

		2581, 2582: # Gandora / Gandora-G pay half LP banish all other cards
			if cid == 2582:
				CustomDuelOps.mark_hopt(duel, p, 2582, 1) # each Gandora-G effect has its own once per turn
			CustomDuelOps.pay_half_lp(duel, p)
			var cnt = 0
			for pl in 2:
				for zz in 11:
					if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0:
						if cid == 2582:
							# c02333466: "destroy as many other cards as possible, and if you do, banish them"
							var gg_id: int = CustomDuelOps.zone_id(duel, pl, zz)
							if CustomDuelOps.destroy_zone(duel, pl, zz):
								cnt += 1
								var gg_gi: int = CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_GRAVE, gg_id)
								if gg_gi >= 0:
									CustomDuelOps.banish_from_pile(duel, pl, CustomDuelOps.LOC_GRAVE, gg_gi)
						elif CustomDuelOps.banish_zone(duel, pl, zz):
							cnt += 1
			if cid == 2581:
				CustomDuelOps.add_stat_mod(duel, p, z, cnt * 300, 0, false)
			elif cid == 2582 and cnt > 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# "Special Summon 1 monster from your Deck whose name is mentioned on a 'Shining Sarcophagus' card
				# you control" - the player picks WHICH one. With two legal candidates in the Deck the scoring pick
				# (highest ATK) was summoning one he did not choose; the automatic pick stays for the case with
				# nobody to ask.
				var sarc_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SHINING_SARC_IDS and CustomDuelOps.monster_level(d, idx) <= 7
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, sarc_pred, true, func(si: int) -> void:
					if si < 0:
						return
					var sz = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, si, p, true, false)
					if sz >= 0:
						CustomDuelOps.zone_flag_int(duel, p, sz, "lv_bonus", cnt, true))
		2585: # Gigarays Gandora
			var g_count = _count_distinct_ids_in_gy(duel, p, CustomDuelOps.GANDORA_IDS)
			if g_count < 1:
				return # with no "Gandora" in the GY none of the effects applies, so nothing is paid
			CustomDuelOps.mark_opt(duel, p, 2585, z)
			CustomDuelOps.pay_half_lp(duel, p)
			for pl in 2:
				for zz in 11:
					if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0:
						if g_count >= 2:
							CustomDuelOps.banish_zone(duel, pl, zz)
						else:
							CustomDuelOps.destroy_zone(duel, pl, zz)
			if g_count >= 3:
				for pl in 2:
					for gi in range(CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
						CustomDuelOps.banish_from_pile(duel, pl, CustomDuelOps.LOC_GRAVE, gi)
		2590: # Horus Deity
			CustomDuelOps.mark_hopt(duel, p, 2590)
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 2:
				var hd_after := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, _zz, _idx): return true, true, true, func(pick: Dictionary) -> void:
						CustomDuelOps.send_zone_to_gy(duel, int(pick["p"]), int(pick["z"])))
				CustomDuelOps.discard_cost(duel, p, hd_after)
		2596: # King of the Swamp discard -> add Polymerization
			var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2596)
			if hi >= 0:
				CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
				var pi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.NATIVE_POLYMERIZATION)
				if pi >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, pi)
		2600: # Magical Scientist
			if CustomDuelOps.pay_lp(duel, p, 1000):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _s): return CustomDuelOps.monster_level(d, idx) <= 6, true, func(fi: int) -> void:
					var fz = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, fi, p, true, false)
					if fz >= 0:
						CustomDuelOps.set_zflag_net(duel, p, fz, "cannot_direct_turn", t)
						CustomDuelOps.set_zflag_net(duel, p, fz, "return_extra_ep", t))
		2612: # Millennium Seeker
			CustomDuelOps.mark_hopt(duel, p, 2612, 1)
			# c05130393: target 1 monster in the opponent's GY (not ? ATK). The opponent MAY choose 1 monster (not ? ATK) from their Deck.
			# Not chosen, or the target has higher ATK: Special Summon the target to my field and shuffle the chosen card back.
			# Otherwise the opponent adds the chosen monster to their hand.
			var ms_gflt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.base_atk(d, idx) >= 0
			CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, ms_gflt, true, func(gi: int) -> void:
				var ms_cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gi))
				var ms_tatk: int = CustomDuelOps.base_atk(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, gi))
				var ms_take := func() -> void:
					var ti: int = CustomDuelOps.find_pile_index_by_id(duel, opp, CustomDuelOps.LOC_GRAVE, ms_cid)
					if ti >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
						CustomDuelOps.special_summon_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, ti, p, true, false)
				var ms_dflt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.base_atk(d, idx) >= 0
				var ms_chose := func() -> void:
					CustomDuelOps.pick_pile_then(duel, opp, opp, CustomDuelOps.LOC_DECK, ms_dflt, true, func(di: int) -> void:
						var ms_catk: int = CustomDuelOps.base_atk(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_DECK, di))
						if ms_tatk > ms_catk:
							ms_take.call()
							CustomDuelOps.shuffle_deck(duel, opp)
						else:
							CustomDuelOps.add_from_pile_to_hand(duel, opp, CustomDuelOps.LOC_DECK, di)
							CustomDuelOps.shuffle_deck(duel, opp))
				if CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_DECK, ms_dflt, true) < 0:
					ms_take.call()
				elif not CustomDuelOps.ask_optional(duel, opp, CustomDuelOps.lang_text("اختيار وحش من دك الخاص (ميلينيوم سيكر)؟", "¿Elegir un monstruo de tu Deck (Millennium Seeker)?", "Choose a monster from your Deck (Millennium Seeker)?"), ms_chose, ms_take):
					ms_take.call())
		2613, 2614:
			if cid == 2613:
				CustomDuelOps.mark_hopt(duel, p, 2613)
				var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2613)
				if hi >= 0:
					CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
			else:
				CustomDuelOps.mark_opt(duel, p, 2614, z)
			var ez = CustomDuelOps.find_zone_of_id(duel, p, 2614, true)
			if ez < 0: ez = CustomDuelOps.find_zone_of_id(duel, p, CustomDuelOps.NATIVE_RELINQUISHED, true)
			if ez >= 0:
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(pick: Dictionary) -> void:
					var tidx = CustomDuelOps.zone_idx(duel, opp, int(pick["z"]))
					var eq_z = CustomDuelOps.free_st_zone(duel, p)
					if eq_z >= 0 and tidx > 0:
						var tatk = CustomDuelOps.base_atk(duel, tidx)
						var tdef = CustomDuelOps.base_def(duel, tidx)
						var tcid: int = CustomDuelOps.raw_id(duel, tidx)
						var tmp: int = duel.m.local(4)
						duel.m.set_u32(tmp, CustomDuelOps.zone_entry(duel, opp, int(pick["z"])))
						if CustomDuelOps.is_joey(duel):
							duel.f570790(opp, int(pick["z"]), 0)
							duel.f5686e0(p, eq_z, tmp, 1)
						else:
							duel.f542c40(opp, int(pick["z"]))
							duel.f5423a0(p, eq_z - 5, tmp, 1)
						# El rival mueve su monstruo a mi zona de Magia/Trampa (op 18) y recibe el enlace
						# de equipo (op 9: el equipo es de mi lado, asi que link_equip no lo envia solo).
						CustomDuelOps.net_rep_monster_to_st(duel, opp, int(pick["z"]), p, eq_z, tcid)
						CustomDuelOps.net_rep_send_move(duel, 9, p, eq_z, 0, p, 0, false, tcid, 0, ez)
						CustomDuelOps.link_equip(duel, p, eq_z, p, ez)
						CustomDuelOps.add_stat_mod(duel, p, ez, tatk, tdef, false))
		2624: # Raviel Tribute 1 -> gain ATK until EP
			CustomDuelOps.mark_opt(duel, p, 2624, z)
			var pick_run1003 := func(pick) -> void:
				var gain = CustomDuelOps.base_atk(duel, int(pick["idx"]))
				CustomDuelOps.tribute_zone(duel, p, int(pick["z"]))
				CustomDuelOps.add_stat_mod(duel, p, z, gain, 0, true)
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5 and zz != z, false, false, pick_run1003)
		2625: # Raviel Shimmering Scraper
			CustomDuelOps.mark_hopt(duel, p, 2625)
			if loc == CustomDuelOps.LOC_HAND:
				var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2625)
				if hi >= 0:
					CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
					var rz = CustomDuelOps.find_zone_of_id(duel, p, 2624, true)
					if rz >= 0:
						var cur = CustomDuelOps.eff_atk(duel, p, rz)
						CustomDuelOps.add_stat_mod(duel, p, rz, cur, 0, true)
						CustomDuelOps.set_zflag_net(duel, p, rz, "attack_all_turn", t)
			elif loc == CustomDuelOps.LOC_GRAVE:
				var pick_run1020 := func(pick) -> void:
					CustomDuelOps.tribute_zone(duel, p, int(pick["z"]))
					var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2625)
					if gi >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, gi)
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, pick_run1020)
		2626: # Reactor Slime
			CustomDuelOps.mark_hopt(duel, p, 2626)
			if CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP:
				CustomDuelOps.tribute_zone(duel, p, z)
				for srcloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
					var si = CustomDuelOps.find_pile_index_by_id(duel, p, srcloc, 2606)
					if si >= 0:
						var tz = CustomDuelOps.set_st_from_pile(duel, p, srcloc, si, p, false)
						if tz >= 5:
							CustomDuelOps.set_zflag_net(duel, p, tz, "can_activate_set_turn", t)
						break
			else:
				for _i in 2:
					CustomDuelOps.spawn_token(duel, p, 3, false)
				CustomDuelOps.set_pflag_net(duel, p, "ss_lock_until_ep", t)
				CustomDuelOps.set_pflag_net(duel, p, "ss_lock_kind", "divine")
		3247: # Hand of Nephthys
			var hn_self_z: int = z
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == p and zz < 5 and zz != hn_self_z and CustomDuelOps.zone_idx(d, pl, zz) != 0, false, false, func(pick: Dictionary) -> void:
				# The Tributes are the COST and are paid only inside the branch that actually summons. They used to be paid
				# here, before the hand-or-Deck question, so declining both answers paid both Tributes and summoned nothing.
				var hn_pick_z: int = int(pick["z"])
				var hn_pay := func() -> void:
					CustomDuelOps.tribute_zone(duel, p, hn_pick_z)
					CustomDuelOps.tribute_zone(duel, p, hn_self_z)
				var hn_h: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2630)
				var hn_d: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2630)
				var hn_from_hand := func() -> void:
					hn_pay.call()
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2630), p, true, false)
				var hn_from_deck := func() -> void:
					hn_pay.call()
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2630), p, true, false)
					CustomDuelOps.shuffle_deck(duel, p)
				if hn_h >= 0 and hn_d >= 0:
					CustomDuelOps.optional_one_of(duel, p, [
						CustomDuelOps.lang_text("استدعاء من اليد؟", "¿Invocar de la mano?", "Special Summon from your hand?"),
						CustomDuelOps.lang_text("استدعاء من المجموعة؟", "¿Invocar del Deck?", "Special Summon from your Deck?")], [hn_from_hand, hn_from_deck], 0)
				elif hn_h >= 0:
					hn_from_hand.call()
				elif hn_d >= 0:
					hn_from_deck.call())
			return
		2628: # Red-Eyes Darkness Metal Dragon
			CustomDuelOps.mark_opt(duel, p, 2628, z)
			# "1 Dragon monster from your hand or GY": the player picks the card (from the hand and the GY together).
			var rd_flt := func(d, idx, _s) -> bool:
				return CustomDuelOps.monster_race(d, idx) == 1 and CustomDuelOps.raw_id(d, idx) != 2628
			var rd_hand := func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, rd_flt, true, func(i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, i, p, true, false))
			var rd_gy := func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, rd_flt, true, func(i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, i, p, true, false))
			var rd_has_h: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, rd_flt, true) >= 0
			var rd_has_g: bool = not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, rd_flt, true) >= 0
			if rd_has_h and rd_has_g:
				CustomDuelOps.optional_one_of(duel, p, [
					CustomDuelOps.lang_text("استدعاء تنين من اليد؟", "¿Invocar un Dragón de la mano?", "Special Summon a Dragon from your hand?"),
					CustomDuelOps.lang_text("استدعاء تنين من المقبرة؟", "¿Invocar un Dragón del Cementerio?", "Special Summon a Dragon from your GY?")], [rd_hand, rd_gy], 0)
			elif rd_has_h:
				rd_hand.call()
			elif rd_has_g:
				rd_gy.call()
		2663: # Wicked Eraser self-destruct
			CustomDuelOps.destroy_zone(duel, p, z)
		2664: # Sun God of Darkness
			CustomDuelOps.mark_opt(duel, p, 2664, z)
			# "discard any number of Sun God cards, then choose that number of your opponent's used Main Monster Zones;
			# your opponent must send the monsters in those zones to the GY". The first discard is the cost; each extra one is asked.
			var ra_flt := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.SUN_GOD_IDS
			var ra_n: Array = [0]
			var ra_finish := func() -> void:
				var ra_pred := func(_d, pl, zz, _idx) -> bool: return pl == opp and zz < 5
				_pick_zones(duel, p, ra_pred, int(ra_n[0]), true, func(zs: Array) -> void:
					for ra_z in zs:
						CustomDuelOps.send_zone_to_gy(duel, opp, int(ra_z[1])))
			var ra_step: Array = [null]
			ra_step[0] = func() -> void:
				var ra_room: bool = int(ra_n[0]) < CustomDuelOps.count_monsters(duel, opp, false) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ra_flt, false) >= 0
				var ra_disc := func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ra_flt, false, func(hi: int) -> void:
						CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
						ra_n[0] = int(ra_n[0]) + 1
						CustomDuelOps.after_queue(duel, func() -> void: (ra_step[0] as Callable).call()))
				if not ra_room:
					if int(ra_n[0]) > 0:
						ra_finish.call()
				elif int(ra_n[0]) == 0:
					ra_disc.call()
				else:
					CustomDuelOps.optional_one_of(duel, p, [
						CustomDuelOps.lang_text("التخلص من بطاقة زعيم الشمس أخرى؟", "¿Descartar otra carta Sun God?", "Discard another Sun Boss card?"),
						CustomDuelOps.lang_text("كفى", "Basta", "Stop here")], [ra_disc, ra_finish], 1)
			(ra_step[0] as Callable).call()
		2667: # Toon Cannon Soldier
			var pick_run1062 := func(pick) -> void:
				CustomDuelOps.tribute_zone(duel, p, int(pick["z"]))
				CustomDuelOps.damage(duel, opp, 500, false)
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, pick_run1062, "", true)
		2676: # Tyrant Burst Dragon equip
			var tb_run := func(pick: Dictionary) -> void:
				var eq_z = CustomDuelOps.free_st_zone(duel, p)
				if eq_z < 0:
					return
				var tz := int(pick["z"])
				CustomDuelOps.equip_from_monster_zone(duel, p, z, eq_z, tz)
				# Tyrant Burst Dragon: el monstruo equipado gana 400 ATK/DEF y puede atacar 3 veces (max_attacks lo pone
				# apply_equip_flags en las dos maquinas).
				CustomDuelOps.add_stat_mod(duel, p, tz, 400, 400, false)
			CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5 and zz != z, true, false, tb_run, "", true)
		2677: # Uria destroy 1 Set S/T
			# Once per turn is spent when the target is chosen, so Cancel leaves it available.
			var pick_run1082 := func(pick) -> void:
				CustomDuelOps.mark_opt(duel, p, 2677, z)
				CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz >= 5 and zz < 10 and not CustomDuelOps.is_face_up(d, pl, zz), false, true, pick_run1082, "", true)
		2684: # Winged Kuriboh LV9: Special Summon itself from the hand
			var hi9 := CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2684)
			if hi9 >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi9, p)
		2682: # Winged Kuriboh LV10 nuke
			CustomDuelOps.tribute_zone(duel, p, z)
			var total = 0
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_atk_pos(duel, opp, zz):
					var batk = CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, opp, zz))
					if CustomDuelOps.destroy_zone(duel, opp, zz):
						total += batk
			CustomDuelOps.damage(duel, opp, total, false)
		2683: # Winged Kuriboh LV6 (2): Tribute this card; destroy that monster, and if you do, burn its ORIGINAL ATK.
			# The target is read BEFORE the cost is paid: an attack declaration names the attacker in atk_p/atk_z, a
			# chain link names the monster whose effect activated in its entry. base_atk is the printed ATK, read
			# from the card's own prop bits, so a monster whose ATK is boosted on the board burns its printed number
			# and not the one the board shows. "and if you do" is the tribute_zone return: a Tribute that cannot be
			# paid (an empty zone, a cannot_tribute token) destroys nothing and burns nothing.
			var wk6_ev: String = str(ctx.get("event", "free"))
			var wk6_tp := -1
			var wk6_tz := -1
			if wk6_ev == "attack_declare":
				if int(ctx.get("atk_p", -1)) == opp:
					wk6_tp = opp
					wk6_tz = int(ctx.get("atk_z", -1))
			else:
				var wk6_c: Array = _wk6_chain_monster(duel, p, ctx)
				wk6_tp = int(wk6_c[0])
				wk6_tz = int(wk6_c[1])
			if wk6_tp >= 0 and wk6_tz >= 0 and wk6_tz < 5:
				var wk6_tidx: int = CustomDuelOps.zone_idx(duel, wk6_tp, wk6_tz)
				var wk6_atk: int = CustomDuelOps.base_atk(duel, wk6_tidx) if wk6_tidx != 0 else 0
				if wk6_tidx != 0 and CustomDuelOps.tribute_zone(duel, p, z):
					if CustomDuelOps.destroy_zone(duel, wk6_tp, wk6_tz):
						CustomDuelOps.damage(duel, opp, wk6_atk, false)
		2685: # Winged Kuriboh Sabatiel LV10
			CustomDuelOps.mark_hopt(duel, p, 2685)
			if CustomDuelOps.turn_player(duel) == opp and CustomDuelOps.get_lp(duel, p) <= 1000:
				var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2685)
				if hi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true, false)
					var best = CustomDuelOps.choose_zone(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true)
					if not best.is_empty():
						CustomDuelOps.damage(duel, opp, CustomDuelOps.eff_atk(duel, opp, int(best["z"])), false)
			else:
				CustomDuelOps.pay_half_lp(duel, p)
				var fi = _find_fusion_spell_in_deck(duel, p)
				if fi >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, fi)
				var hi2 = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2685)
				if hi2 >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi2, p, CustomDuelOps.LOC_DECK)
					CustomDuelOps.shuffle_deck(duel, p)
		2687, 2688, 2689, 2691:
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				var un_after := func() -> void:
					# The target is the player's choice (it was auto-picked).
					var un_flt: Callable
					var un_a := true
					if cid == 2687:
						un_flt = func(d, pl, zz, _idx): return pl == opp and zz >= 5 and CustomDuelOps.is_face_up(d, pl, zz)
						un_a = false
					elif cid == 2688:
						un_flt = func(_d, pl, _zz, _idx): return pl == opp
					elif cid == 2689:
						un_flt = func(d, pl, zz, _idx): return pl == opp and zz >= 5 and zz < 10 and not CustomDuelOps.is_face_up(d, pl, zz)
						un_a = false
					else:
						un_flt = func(d, pl, zz, _idx): return pl == opp and zz < 5 and not CustomDuelOps.is_face_up(d, pl, zz)
						un_a = false
					CustomDuelOps.choose_zone_then(duel, p, un_flt, un_a, true, func(pick: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, opp, int(pick["z"])))
				CustomDuelOps.discard_cost(duel, p, un_after)
		2690, 2692: # Union equip / unequip
			CustomDuelOps.mark_opt(duel, p, cid, z)
			if loc == CustomDuelOps.LOC_FIELD_MONSTER:
				var tz = CustomDuelOps.find_zone_of_id(duel, p, 2686, true)
				if tz < 0 and cid == 2692:
					tz = CustomDuelOps.find_zone_of_id(duel, p, 2690, true)
				var eq_z = CustomDuelOps.free_st_zone(duel, p)
				if tz >= 0 and eq_z >= 0:
					CustomDuelOps.equip_from_monster_zone(duel, p, z, eq_z, tz)
			elif loc == CustomDuelOps.LOC_FIELD_ST:
				CustomDuelOps.special_summon_from_st(duel, p, z)
		2705: # Woodland Sprite
			# Cost: send 1 Equip Card equipped to this card to the GY. The player picks which one when it has more
			# than one equipped (it used to take the first equip link).
			var ws_links: Dictionary = CustomDuelOps.state(duel).get("equip_links", {})
			var ws_pred := func(_d, pl, zz, _idx) -> bool:
				var wkey: String = "%d:%d" % [pl, zz]
				if not ws_links.has(wkey):
					return false
				var lk: Dictionary = ws_links[wkey]
				return int(lk.get("target_p", -1)) == p and int(lk.get("target_z", -1)) == z
			var ws_finish := func(zs: Array) -> void:
				if zs.is_empty():
					return
				CustomDuelOps.send_zone_to_gy(duel, int(zs[0][0]), int(zs[0][1]))
				CustomDuelOps.damage(duel, opp, 500, false)
			CustomDuelOps.pick_zones_then(duel, p, ws_pred, 1, false, ws_finish,
					CustomDuelOps.lang_text("اختر بطاقة التجهيز لإرسالها إلى المقبرة", "Elige la carta de Equipo para enviar al Cementerio", "Choose the Equip Card to send to the GY"))
		2721: # Gray Wing
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				var gw_after := func() -> void:
					CustomDuelOps.set_zflag_net(duel, p, z, "multi_atk_2", t)
				CustomDuelOps.discard_cost(duel, p, gw_after)
		2742: # Possessed Dark Soul
			CustomDuelOps.tribute_zone(duel, p, z)
			for zz in 5:
				var idx = CustomDuelOps.zone_idx(duel, opp, zz)
				if idx != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.monster_level(duel, idx) <= 3:
					CustomDuelOps.change_control(duel, opp, zz, p, false)
		2758: # Spirit Ryu
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.monster_race(d, idx) == 1, false, func(hi: int) -> void:
				CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
				CustomDuelOps.add_stat_mod(duel, p, z, 1000, 1000, true), true)
		2765: # Throwstone Unit
			var wz = _collect_monster_zones(duel, p, func(d, _pl, _z, idx): return CustomDuelOps.monster_race(d, idx) == 15)
			if not wz.is_empty():
				var my_atk = CustomDuelOps.eff_atk(duel, p, z)
				var ts_run := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				var ts_trib := func(tp: Dictionary) -> void:
					CustomDuelOps.tribute_zone(duel, p, int(tp["z"]))
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_def(d, pl, zz) <= my_atk, true, true, ts_run)
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.monster_race(d, idx) == 15, false, false, ts_trib)
		2778: # Winged Minion
			CustomDuelOps.tribute_zone(duel, p, z)
			var pick_run1191 := func(pick) -> void:
				CustomDuelOps.add_stat_mod(duel, int(pick["p"]), int(pick["z"]), 700, 700, false)
			# Its own zone is still occupied here (the engine clears it later), so it must be excluded explicitly or the
			# +700 lands on the emptied zone of the Tribute.
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return zz < 5 and not (pl == p and zz == z) and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 3, true, false, pick_run1191)
		2794: # Des Lacooda
			CustomDuelOps.mark_opt(duel, p, 2794, z)
			CustomDuelOps.change_position(duel, p, z, 1, 0)


## Materiales de la ultima comprobacion de fusion de `cid`: Neos Knight guarda la mitad del ATK original del Guerrero
## usado (no Neos); Infernal Rage y Voltic Thunder guardan si se uso un Monstruo Normal. Sin materiales guardados
## (invocada por otro medio) no hay bono ni se pueden Tributar.
static func _note_fusion_materials(duel, p: int, z: int, cid: int) -> void:
	var mats: Array = CustomDuelOps.take_fusion_check(duel, p, cid)
	var key: String = CustomDuelOps.fusion_key(p, z)
	var st: Dictionary = CustomDuelOps.state(duel)
	# MEASURED 2026-12-11: this hook runs TWICE for one summon on the engine's own Polymerization route. The first
	# call takes the record and writes the real stores; the second finds nothing to take, and because the write below
	# is unconditional it overwrote them with an empty record. Neos Knight (2564) read 2500 on a board where 2900 is
	# correct: knight_bonus[0:0] was written 400 and then 0 in the same summon. The guard that used to sit here was
	# removed because it keyed on the card's row index and refused the SECOND COPY's write; keyed by zone, a second
	# call for the SAME zone with nothing to take is the one that must not write. A first call with an empty record
	# still writes it, so the 3687 empty-mark case keeps the behaviour it had.
	if mats.is_empty() and st.get_or_add("fused_ids", {}).has(key) and not (st["fused_ids"][key] as Array).is_empty():
		return
	st.get_or_add("fused_normal", {})[key] = false
	st.get_or_add("knight_bonus", {})[key] = 0
	var normal := false
	var bonus: int = 0
	for mi in mats:
		var mx: int = int(mi)
		if mx == 0:
			continue
		if CustomDuelOps.is_normal_monster(duel, mx):
			normal = true
		var rid: int = CustomDuelOps.raw_id(duel, mx)
		if cid == 2564 and bonus == 0 and rid != 2561 and rid != 2562 and CustomDuelOps.monster_race(duel, mx) == 15:
			bonus = CustomDuelOps.base_atk(duel, mx) >> 1
	# The material count is recorded so a burn that pays per material reads the REAL count, not a constant.
	st.get_or_add("fused_count", {})[key] = mats.size()
	# The material ids themselves, not only the count: Wake Up Your Elemental HERO (3183) counts the Fusion
	# Monsters used and Grandmerge (3215) adds up their original Levels, and neither number can be recovered
	# from a count. Recorded on every fusion, consumed by modify_continuous for the card that asks.
	st.get_or_add("fused_ids", {})[key] = mats.duplicate()
	st["fused_normal"][key] = normal
	st["knight_bonus"][key] = bonus
	# Cyber End Dragon the Decisive Strike Dragon (2539): "Fusion Summoned using only LIGHT monsters".
	var all_light: bool = not mats.is_empty()
	for mi2 in mats:
		if int(mi2) == 0 or CustomDuelOps.monster_attr(duel, int(mi2)) != 1:
			all_light = false
	st.get_or_add("fused_light", {})[key] = all_light


static func _fused_with_normal(duel, p: int, z: int) -> bool:
	var fn: Dictionary = CustomDuelOps.state(duel).get("fused_normal", {})
	return bool(fn.get(str(CustomDuelOps.zone_idx(duel, p, z)), false))


static func on_summon_or_flip(duel, p: int, z: int, cid: int, kind: String) -> void:
	p &= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	var zf = CustomDuelOps.zflags(duel, p, z)
	CustomDuelOps.set_zflag_net(duel, p, z, "summoned_turn", t)
	# Infernal Rider's activation is optional. Once accepted, the source choice is mandatory when both piles qualify.
	if cid == 3219 and (kind == "normal" or kind == "special" or kind == "tribute"):
		if not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.can_hopt(duel, p, 3219):
			var ir_deck := CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3700) >= 0
			var ir_gy := not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3700) >= 0
			if ir_deck or ir_gy:
				var ir_add := func() -> void:
					CustomDuelOps.mark_hopt(duel, p, 3219)
					var title := CustomDuelOps.lang_text("اختر مكان إضافة الدمج المظلم", "Elige de dónde añadir Fusión Oscura", "Choose where to add Dark Fusion from")
					CustomDuelOps.choose_named_deck_or_gy(duel, p, 3700, title, func(src: int, i: int) -> void:
						CustomDuelOps.add_from_pile_to_hand(duel, p, src, i))
				if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 3219), ir_add):
					ir_add.call()
	if cid == 2574 and (kind == "normal" or kind == "tribute"):
		exodia_fix_on_summon(duel, p, z)
	# Destiny HERO - Denier (3207) clause 1: "If this card is Normal or Special Summoned: You can take 1 of your
	# "Destiny HERO" monsters from your Deck, GY, or that is banished, and place it on top of your Deck. You can
	# only use this effect of "Destiny HERO - Denier" once per turn." A Tribute Summon IS a Normal Summon, so
	# "tribute" belongs with "normal" here. The top write is the primitive that already exists - move_pile_card
	# with to_bottom false reaches _core_put_pile_entry and the deck's top writer - and the once-per-turn limit is
	# the hopt store, applied here because the activation dispatch applies no counter of its own.
	if cid == 3207 and (kind == "normal" or kind == "tribute" or kind == "special") \
			and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.can_hopt(duel, p, 3207):
		var den_top := func() -> void:
			if not CustomDuelOps.can_hopt(duel, p, 3207):
				return
			# Deck, then GY, then banishment: the player takes it from whichever of the three holds one.
			for den_loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
				var den_i: int = CustomDuelOps.choose_pile_card(duel, p, den_loc, func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and (CustomDuelOps.raw_id(d, idx) in ExtraCardEffects.DESTINY_HERO_IDS or CustomDuelOps.raw_id(d, idx) == 3207), true)
				if den_i >= 0:
					CustomDuelOps.mark_hopt(duel, p, 3207)
					CustomDuelOps.move_pile_card(duel, p, den_loc, den_i, p, CustomDuelOps.LOC_DECK)
					return
		CustomDuelOps.optional_effect(duel, p, 3207, den_top)
	# Destiny HERO - Doom Overlord (3208) clause 1: "If this card is Normal or Special Summoned: You can target 1
	# monster your opponent controls; banish it until the next Standby Phase. ... You can only use each effect of
	# "Destiny HERO - Doom Overlord" once per turn." The return is the delayed-task route 3024 already uses
	# ("return_banished_id" -> special_summon_from_pile out of LOC_BANISH); what changes is WHEN: the opponent's own
	# next Standby Phase, because the banished monster belongs to them. Each clause has its own once-per-turn slot, so
	# this arm marks the hopt store and clause 2 marks its own.
	if cid == 3208 and (kind == "normal" or kind == "tribute" or kind == "special") \
			and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.can_hopt(duel, p, 3208):
		var doom_ban := func() -> void:
			if not CustomDuelOps.can_hopt(duel, p, 3208):
				return
			CustomDuelOps.choose_zone_then(duel, opp, func(d, pl, zz, _i) -> bool: return pl == opp and zz < 5 and CustomDuelOps.zone_idx(d, pl, zz) != 0, false, false, func(tgt: Dictionary) -> void:
				var tid: int = CustomDuelOps.raw_id(duel, int(tgt["idx"]))
				CustomDuelOps.mark_hopt(duel, p, 3208)
				CustomDuelOps.banish_zone(duel, opp, int(tgt["z"]))
				CustomDuelOps.schedule_delayed_on_turn_of(duel, t + 1, CustomDuelOps.PHASE_SP, opp, 3208, "return_banished_id", {"p": opp, "card_id": tid}))
		CustomDuelOps.optional_effect(duel, p, 3208, doom_ban)
	# 4009 Hajun, the Winged Mayakashi: "If this card is Normal or Special Summoned: You can Special Summon 1
	# "Mayakashi" monster from your Deck, except "Hajun, the Winged Mayakashi". You can only use this effect of
	# "Hajun, the Winged Mayakashi" once per turn." A Tribute Summon IS a Normal Summon, so "tribute" belongs with
	# "normal" here, the same way 3207 and 3208 read it. The summon comes from the DECK and 4010 is the only other
	# Mayakashi in the pool - that pair is why MAYAKASHI_IDS in custom_effects_traps.gd holds two ids, and a later
	# trim back to one leaves this arm searching a pool with nothing in it.
	# THE SECOND SENTENCE IS NOT IMPLEMENTED: "You cannot Special Summon monsters from the Extra Deck, except
	# "Mayakashi" monsters" is a continuous restriction, and the tree has only the blanket extra_deck_locked
	# (custom_duel_ops.gd:2118). Named here so the next reader does not read this arm as the whole card.
	if cid == 4009 and (kind == "normal" or kind == "tribute" or kind == "special") \
			and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.can_hopt(duel, p, 4009):
		# The offer is made only when there is something to summon, the way 3219 gates its own optional: an empty
		# pool must not open a "you can" window that can only be declined.
		var hj_ok: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomEffectsTraps.MAYAKASHI_IDS and CustomDuelOps.raw_id(d, idx) != 4009, false) >= 0
		if hj_ok:
			var hj_ss := func() -> void:
				if not CustomDuelOps.can_hopt(duel, p, 4009) or CustomDuelOps.free_monster_zone(duel, p) < 0:
					return
				var hj_i: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomEffectsTraps.MAYAKASHI_IDS and CustomDuelOps.raw_id(d, idx) != 4009, true)
				if hj_i < 0:
					return
				CustomDuelOps.mark_hopt(duel, p, 4009)
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, hj_i, p)
			CustomDuelOps.optional_effect(duel, p, 4009, hj_ss)
	if kind == "special":
		var hist: Array = zf.get("ss_turn_hist", [])
		hist.append(t)
		CustomDuelOps.set_zflag_net(duel, p, z, "ss_turn_hist", hist)
		if cid in CustomDuelOps.RA_IDS and CustomDuelOps.can_reborn_ra(duel, p, cid):
			CustomDuelOps.set_zflag_net(duel, p, z, "reborn_ra_ss", t) # Millennium Revelation: must go to the GY in the End Phase
		if cid == 2560 or cid == 2564 or cid == 2569 or cid == 2539:
			_note_fusion_materials(duel, p, z, cid)
		CustomFusionN.on_special_summon(duel, p, z, cid)
	if cid in SPIRIT_MONSTERS_M1 and (kind == "normal" or kind == "tribute" or kind == "flip_summon" or kind == "flipped"):
		CustomDuelOps.set_zflag_net(duel, p, z, "spirit_return_turn", t)

	# Reactive Slifer on opponent's summoned Attack Position monster
	if (kind == "normal" or kind == "tribute" or kind == "special") and CustomDuelOps.is_atk_pos(duel, p, z) and CustomDuelOps.has_faceup_id(duel, opp, 2502):
		if not CustomDuelOps.is_skill_drain_active(duel):
			# c10000020: destroyed only if its ATK was not 0 before and is 0 after the -2000.
			var slifer_pre_atk: int = CustomDuelOps.eff_atk(duel, p, z)
			CustomDuelOps.add_stat_mod(duel, p, z, -2000, 0, false)
			if slifer_pre_atk != 0 and CustomDuelOps.eff_atk(duel, p, z) <= 0:
				CustomDuelOps.destroy_zone(duel, p, z)
				return

	# Reactive Cyber Dragon Vier when Cyber Dragon is Summoned
	if CustomDuelOps.cyber_dragon_name_on_field(duel, p, z) and CustomDuelOps.can_hopt(duel, p, 2536) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
		var vi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2536)
		if vi >= 0:
			var vier_run := func() -> void:
				var vi2: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2536)
				if vi2 >= 0 and CustomDuelOps.can_hopt(duel, p, 2536) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
					CustomDuelOps.mark_hopt(duel, p, 2536)
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, vi2, p, true, true)
			CustomDuelOps.optional_effect(duel, p, 2536, vier_run)

	# Skull Knight #2 (2709): "if Tributed for the Tribute Summon of a Fiend monster, Special Summon 1
	# Skull Knight #2 from your Deck". A Tribute is not a destruction, so the old on_destroyed entry
	# (was_tributed_for_p) could never fire; this runs on the summoner's Tribute Summon instead, using
	# last_tribute_ids (noted by duel_port_n._n_note_tributes / joey_port_u._ju_pay_tributes before the
	# Tributes reach the GY). The summon uses the proven special_summon_from_pile primitive.
	if kind == "tribute" and z >= 0 and z < 5 and not CustomDuelOps.net_remote_owner(duel, p) \
			and CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p, z)) == 3 \
			and CustomDuelOps.free_monster_zone(duel, p) >= 0:
		var sk_trib: Array = CustomDuelOps.state(duel).get("last_tribute_ids", {}).get(p, [])
		if 2709 in sk_trib:
			var si2709: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2709)
			if si2709 >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, si2709, p, true, false)

	# Evil HERO Infernal Prodigy (3696): "Once per turn, during the End Phase, if this card was Tributed this turn to
	# Tribute Summon a "HERO" monster: Draw 1 card." The record is the same one Skull Knight #2 reads above
	# (last_tribute_ids, noted before the Tributes reach the GY), but the printed condition is the SUMMONED monster
	# being a HERO, not a Fiend, so this is its own arm and not a branch of that one. The draw is scheduled for this
	# turn's End Phase; the once-per-turn is taken here, where the trigger is.
	if kind == "tribute" and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.is_hero_cid(cid) \
			and CustomDuelOps.can_hopt(duel, p, 3696):
		var prod_trib: Array = CustomDuelOps.state(duel).get("last_tribute_ids", {}).get(p, [])
		if 3696 in prod_trib:
			CustomDuelOps.mark_hopt(duel, p, 3696)
			CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 3696, "ep_draw_prodigy", {})

	# Reactive Millennium-Eyes Illusionist in GY when Relinquished/Eyes Restrict is Special Summoned SLOT 1, not 0 (2026-12-16): the card prints 'You can only use EACH effect ... once per turn', so the GY recovery is its own once-per-turn and must not be closed by the discard-and-equip (which keeps slot 0 at :994/:1538). Armed by zz_2613_two_clauses.json, whose first cell was RED on the shared slot and green after this change, and whose control went BROKEN before it and passes after.
	if kind == "special" and cid in CustomDuelOps.EYES_RESTRICT_IDS and CustomDuelOps.can_hopt(duel, p, 2613, 1) and not CustomDuelOps.is_necrovalley_active(duel):
		var mi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2613)
		if mi >= 0:
			CustomDuelOps.mark_hopt(duel, p, 2613, 1)
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, mi)

	# Precious Cards from Beyond (3051): Tribute Summon with 2 or more Tributes (Level 7+) -> draw 2
	if kind == "tribute" and CustomDuelOps.has_faceup_id(duel, p, 3051) and CustomDuelOps.monster_level(duel, CustomDuelOps.zone_idx(duel, p, z)) >= 7:
		CustomDuelOps.draw(duel, p, 2)

	# Reactive Wicked Avatar normal summon lockdown
	if cid == 2661 and kind == "tribute":
		CustomDuelOps.set_pflag_net(duel, opp, "cannot_activate_st_until_turn", t + 3)

	if CustomDuelOps.is_skill_drain_active(duel):
		return
	# "When this card is Summoned" only: flipping face-up (attack/effect) is not a Summon.
	if kind == "flipped" and cid in [2556, 2738]:
		return

	match cid:
		489: # Needle Ball FLIP: pay 2000 LP to inflict 1000 damage to the opponent (optional)
			if kind == "flip_summon" or kind == "flipped":
				if CustomDuelOps.can_pay_lp(duel, p, 2000):
					var nb_run := func() -> void:
						CustomDuelOps.pay_lp(duel, p, 2000)
						CustomDuelOps.damage(duel, opp, 1000, false)
					CustomDuelOps.optional_effect(duel, p, 489, nb_run)
		1048: # The Stern Mystic FLIP: reveal every face-down card on the field (no flip effect is activated), then
			# return them to their original positions. Printed text: "Reveal all face-down cards on the field
			# (Flip Effects are not activated), then return them to their original positions."
			if kind == "flip_summon" or kind == "flipped":
				var revealed_1048: Array = []
				for fp in 2:
					for fz in 11:
						# The card whose flip triggered this effect is not one of the cards it reveals: by the time its
						# own FLIP effect resolves it is face-up, and returning it would turn the card that just flipped
						# itself face-down again. Skip it in BOTH halves, not just the return pass.
						if fp == (p & 1) and fz == z:
							continue
						if CustomDuelOps.zone_idx(duel, fp, fz) == 0 or CustomDuelOps.is_face_up(duel, fp, fz):
							continue
						revealed_1048.append([fp, fz])
						if fz < 5:
							# A face-down monster stays in Defense Position, it only turns face-up. flip_effects=false is the
							# printed "(Flip Effects are not activated)", not an optimisation: change_position now raises the FLIP
							# event on a face-down -> face-up flip, and this card's whole point is that it does not.
							CustomDuelOps.change_position(duel, fp, fz, 1, 1, false)
						else:
							# Spell/Trap zones: change_position only handles monsters, so set the face-up flag here.
							var faddr: int = CustomDuelOps.zone_addr(duel, fp, fz)
							duel.m.set_u8(faddr + 6, duel.m.u8(faddr + 6) | 2)
				CustomDuelOps.sync_visuals(duel)
				# Second half of the printed text: every card this effect revealed goes back where it was, face-down.
				for rv in revealed_1048:
					var rp: int = int(rv[0])
					var rz: int = int(rv[1])
					if rz < 5:
						CustomDuelOps.change_position(duel, rp, rz, 1, 0)
					else:
						var raddr: int = CustomDuelOps.zone_addr(duel, rp, rz)
						duel.m.set_u8(raddr + 6, duel.m.u8(raddr + 6) & ~2)
				CustomDuelOps.sync_visuals(duel)
		1521: # Tornado Bird FLIP: 2 Spell/Trap Cards on the field return to their owner's hand
			# The range is 5..10, not 5..9: zone 10 is the Field Spell zone and a face-up Field Spell there IS a Spell Card
			# on the field, so the card must be able to return it. Measured 2026-12-12 (fl2_1521b.json, second arm): with
			# `zz < 10` the only returnable card was the set one in zone 5 and the Field Spell stayed, one card short of the
			# two the text asks for. 585 Greenkappa, the sibling "choose 2 Spell/Trap cards on the field", already reads
			# `zz >= 5 and zz < 11`, so this is the module agreeing with itself rather than a new rule.
			if kind == "flip_summon" or kind == "flipped":
				var tb_pred := func(_d, _pl, zz, idx): return zz >= 5 and zz < 11 and idx != 0
				var tb_second := func(first_p: int, first_z: int) -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, idx): return zz >= 5 and zz < 11 and idx != 0 and not (pl == first_p and zz == first_z), true, true, func(second: Dictionary) -> void:
						CustomDuelOps.bounce_zone(duel, int(second["p"]), int(second["z"])))
				CustomDuelOps.choose_zone_then(duel, p, tb_pred, true, true, func(first: Dictionary) -> void:
					CustomDuelOps.bounce_zone(duel, int(first["p"]), int(first["z"]))
					tb_second.call(int(first["p"]), int(first["z"])))
		585: # Greenkappa FLIP: choose 2 Spell/Trap cards on the field and destroy them. A face-down one is
			# revealed first; the printed parenthetical only decides what happens if it is not a Spell or Trap, and a
			# face-down card in a Spell/Trap zone is one, so both picks are destroyed here. Added 2026-12-07: the card
			# is base-pack and the ported engine's own row does nothing (measured: both face-down cards stayed in place,
			# no prompt, no guard).
			if kind == "flip_summon" or kind == "flipped":
				var gk_pred := func(_d, _pl, zz, idx): return zz >= 5 and zz < 11 and idx != 0
				var gk_second := func(f_p: int, f_z: int) -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, idx): return zz >= 5 and zz < 11 and idx != 0 and not (pl == f_p and zz == f_z), true, true, func(second: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, int(second["p"]), int(second["z"])))
				CustomDuelOps.choose_zone_then(duel, p, gk_pred, true, true, func(first: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, int(first["p"]), int(first["z"]))
					gk_second.call(int(first["p"]), int(first["z"])))
		1330: # Bite Shoes FLIP: change the battle position of 1 face-up monster on the field.
			# Added 2026-12-07: no case anywhere and the flip moved nothing (measured: 37 kept Attack Position, no
			# prompt, no guard).
			if kind == "flip_summon" or kind == "flipped":
				var bs_flt := func(_d, pl, zz, idx): return zz < 5 and idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and not (pl == (p & 1) and zz == z)
				CustomDuelOps.choose_zone_then(duel, p, bs_flt, true, true, func(pick: Dictionary) -> void:
					var bsp: int = int(pick["p"])
					var bsz: int = int(pick["z"])
					var to_def: bool = CustomDuelOps.is_atk_pos(duel, bsp, bsz)
					CustomDuelOps.change_position(duel, bsp, bsz, 1 if to_def else 0, 1))
		729: # Dark-Eyes Illusionist FLIP: designate 1 monster; while this card stays face-up that monster cannot
			# attack. Added 2026-12-07: the card had no case anywhere in the custom layer and its flip moved nothing
			# (measured on c3ee6246, f_729.json: p1.canatk.0 stayed true). The designation is stored on 729's own
			# zone and read back by CustomCardEffects.can_attack, so it stops applying the moment 729 leaves the
			# field without needing a cleanup hook.
			if kind == "flip_summon" or kind == "flipped":
				var de_flt := func(_d, pl, zz, idx): return zz < 5 and idx != 0 and not (pl == (p & 1) and zz == z)
				CustomDuelOps.choose_zone_then(duel, p, de_flt, true, true, func(pick: Dictionary) -> void:
					CustomDuelOps.set_zflag_net(duel, p & 1, z, "designated_p", int(pick["p"]))
					CustomDuelOps.set_zflag_net(duel, p & 1, z, "designated_z", int(pick["z"])))
		1337: # Bombardment Beetle FLIP: flip 1 face-down Defense Position monster on the opponent's side of the
			# field face-up; if it is an Effect Monster, destroy it, and a Normal Monster goes back to its original
			# position face-down. Added 2026-12-07: the card had no case anywhere in the custom layer and the ported
			# engine's effect table has no row for it, so its flip moved nothing (measured on c3ee6246 with
			# flip_nofixture.json: the Effect arm left 427 face-down and on the field).
			if kind == "flip_summon" or kind == "flipped":
				# "on the opponent's side of the field" is the whole target: the filter used to accept any face-down
				# monster on EITHER side, so with only its own face-down Effect Monster the Beetle flipped and destroyed
				# its controller's monster (measured). The self-skip below stays for the flip_summon order.
				var bb_flt := func(_d, pl, zz, idx): return pl == opp and zz < 5 and idx != 0 and not CustomDuelOps.is_face_up(duel, pl, zz)
				CustomDuelOps.choose_zone_then(duel, p, bb_flt, true, true, func(pick: Dictionary) -> void:
					var bp: int = int(pick["p"])
					var bz: int = int(pick["z"])
					# The Beetle itself is already face-up when its own FLIP resolves; skip it if the picker offers it.
					if bp == (p & 1) and bz == z:
						return
					# flip_effects=false: the monster this card reveals is destroyed by the same effect, so its FLIP effect
					# never activates. The print has no "Flip Effects are not activated" line - the destroy is what silences
					# it. This is the behaviour the card had before change_position raised a FLIP event, kept deliberately.
					CustomDuelOps.change_position(duel, bp, bz, 1, 1, false)
					var bidx: int = CustomDuelOps.zone_idx(duel, bp, bz)
					if CustomDuelOps.is_effect_monster(duel, bidx):
						CustomDuelOps.destroy_zone(duel, bp, bz)
					else:
						CustomDuelOps.change_position(duel, bp, bz, 1, 0)
					CustomDuelOps.sync_visuals(duel))
		540: # Hane-Hane FLIP: "You can return 1 monster on the field to its owner's hand." The player picks
			# which one, so this goes through choose_zone_then and never a scored pick. Added as a native
			# override because the ported engine's own flip for 540 returned nothing (measured on .97 and
			# .98 by traps_native_flip_sep.json, 4/4 cells red on both routes).
			if kind == "flip_summon" or kind == "flipped":
				var hh_pred := func(_d, _pl, zz, idx): return zz < 5 and idx != 0
				CustomDuelOps.choose_zone_then(duel, p, hh_pred, true, true, func(pick: Dictionary) -> void:
					CustomDuelOps.bounce_zone(duel, int(pick["p"]), int(pick["z"])))
		2501: # Ra LP -> 100 ATK boost on Normal/Tribute Summon (opcional: "you can")
			if kind == "normal" or kind == "tribute":
				var cur_lp = CustomDuelOps.get_lp(duel, p)
				if cur_lp > 100:
					var pay = cur_lp - 100
					var ra_pay := func() -> void:
						CustomDuelOps.set_lp(duel, p, 100)
						CustomDuelOps.record_lp_paid(duel, p, pay)
						CustomDuelOps.add_stat_mod(duel, p, z, pay, pay, false)
					CustomDuelOps.optional_effect(duel, p, 2501, ra_pay)
		2503: # Sphere Mode: arrives on the side its Tributes came from, then shifts to its owner at the next turn EP
			var sp_side: int = int(CustomDuelOps.state(duel).get("sphere_side", p & 1))
			CustomDuelOps.state(duel).erase("sphere_side")
			var sp_z: int = z
			var sp_p: int = p & 1
			if sp_side != (p & 1):
				# "Normal Summon to that side of the field": the engine summons on the summoner's side, so the card
				# moves to the side its three Tributes came from. It returns to its owner, which is the summoner.
				var sp_moved: int = CustomDuelOps.change_control(duel, p, z, sp_side, false)
				if sp_moved >= 0:
					sp_z = sp_moved
					sp_p = sp_side
			CustomDuelOps.schedule_delayed(duel, t + 1, CustomDuelOps.PHASE_EP, sp_p, 2503, "return_sphere", {"z": sp_z, "orig_p": p & 1})
		2506: # Amulet Dragon: banish Spells from GYs +100 each
			if kind == "special" and not CustomDuelOps.is_necrovalley_active(duel):
				var ban = 0
				for pl in 2:
					for gi in range(CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
						if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_GRAVE, gi)):
							CustomDuelOps.banish_from_pile(duel, pl, CustomDuelOps.LOC_GRAVE, gi)
							ban += 1
				CustomDuelOps.add_stat_mod(duel, p, z, ban * 100, 0, false)
		2516: # BLS Envoy Evening Twilight
			if kind == "special":
				CustomDuelOps.set_pflag_net(duel, p, "skip_bp_turn", t)
				var battr := int(zf.get("evening_banished_attr", 1))
				if battr == 1:
					# "LIGHT: Target 1 monster on the field; banish it." The target is the player's to pick.
					CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5 and not (_pl == p and zz == z), true, true, func(bls_tgt: Dictionary) -> void:
						CustomDuelOps.banish_zone(duel, int(bls_tgt["p"]), int(bls_tgt["z"])))
				elif CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0:
					# "Banish 1 random card from your opponent's hand" (antes siempre la de la ranura 0).
					var bls_hn: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
					var bls_hi: int = (CustomDuelOps.custom_rand(duel) % bls_hn) if duel.rng != null else (randi() % bls_hn)
					CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_HAND, bls_hi)
		2523: # Brain Controller: search Brain Control
			# El texto solo cubre Invocacion Normal/Especial (no Volteo).
			if kind != "flip_summon" and kind != "flipped" and CustomDuelOps.can_hopt(duel, p, 2523) and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2522) >= 0:
				var bc_run := func() -> void:
					var bi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2522)
					if bi >= 0 and CustomDuelOps.can_hopt(duel, p, 2523):
						CustomDuelOps.mark_hopt(duel, p, 2523)
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, bi)
				CustomDuelOps.optional_effect(duel, p, 2523, bc_run)
		2524: # Breaker: +1 Spell Counter
			if kind == "normal" or kind == "tribute":
				CustomDuelOps.add_counter(duel, p, z, "spell", 1)
		2532: # Cyber Dragon Core: Normal Summon -> add Cyber S/T or Cyber support
			if kind == "normal" and CustomDuelOps.can_hopt(duel, p, 2532):
				var pred_cyber = func(d, idx, _s):
					var nm = CustomDuelOps.card_name(d, CustomDuelOps.raw_id(d, idx)).to_lower()
					return (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)) and nm.find("cyber") >= 0
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, pred_cyber, false) >= 0:
					var cc_run := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, pred_cyber, false, func(si: int) -> void:
							if CustomDuelOps.can_hopt(duel, p, 2532):
								CustomDuelOps.mark_hopt(duel, p, 2532)
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, si))
					CustomDuelOps.optional_effect(duel, p, 2532, cc_run)
		2533: # Cyber Dragon Drei: Normal -> Cyber Dragons Lv5
			if kind == "normal":
				var drei_run := func() -> void:
					for zz in 5:
						if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.cyber_dragon_name_on_field(duel, p, zz):
							CustomDuelOps.set_zflag_net(duel, p, zz, "set_level_5", true)
					CustomDuelOps.set_pflag_net(duel, p, "ss_lock_until_ep", t)
					CustomDuelOps.set_pflag_net(duel, p, "ss_lock_kind", "machine")
				CustomDuelOps.optional_effect(duel, p, 2533, drei_run)
		2534: # Cyber Dragon Herz: SS -> Lv5
			if kind == "special" and CustomDuelOps.can_hopt(duel, p, 2534):
				var herz_run := func() -> void:
					if not CustomDuelOps.can_hopt(duel, p, 2534):
						return
					CustomDuelOps.mark_hopt(duel, p, 2534)
					CustomDuelOps.set_zflag_net(duel, p, z, "set_level_5_turn", t)
					CustomDuelOps.set_pflag_net(duel, p, "ss_lock_until_ep", t)
					CustomDuelOps.set_pflag_net(duel, p, "ss_lock_kind", "machine")
				CustomDuelOps.optional_effect(duel, p, 2534, herz_run)
		2535: # Nachster: SS 2100 ATK/DEF Machine from GY
			if not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.can_hopt(duel, p, 2535):
				var nach_flt := func(d, idx, _s) -> bool: return CustomDuelOps.monster_race(d, idx) == 7 and (CustomDuelOps.base_atk(d, idx) == 2100 or CustomDuelOps.base_def(d, idx) == 2100)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, nach_flt, true, func(gi: int) -> void:
					if gi < 0 or CustomDuelOps.free_monster_zone(duel, p) < 0:
						return
					# The card the player picked, kept by id: the pile index can move before the answer arrives.
					var nach_rid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi))
					var nach_run := func() -> void:
						if not CustomDuelOps.can_hopt(duel, p, 2535):
							return
						var gi2: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, nach_rid)
						if gi2 < 0 or CustomDuelOps.free_monster_zone(duel, p) < 0:
							return
						CustomDuelOps.mark_hopt(duel, p, 2535)
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi2, p, true, false)
						CustomDuelOps.set_pflag_net(duel, p, "ss_lock_until_ep", t)
						CustomDuelOps.set_pflag_net(duel, p, "ss_lock_kind", "machine")
					CustomDuelOps.optional_effect(duel, p, 2535, nach_run))
		2539: # Cyber End Decisive Strike: search Limiter Removal for 4000 LP
			if kind == "special" and bool(CustomDuelOps.state(duel).get("fused_light", {}).get(CustomDuelOps.fusion_key(p, z), false)) and CustomDuelOps.can_hopt(duel, p, 2539) and CustomDuelOps.can_pay_lp(duel, p, 4000):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.name_matches(d, idx, "limiter removal"), true, func(li: int) -> void:
					CustomDuelOps.mark_hopt(duel, p, 2539)
					CustomDuelOps.pay_lp(duel, p, 4000)
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, li))
		2543: # DMG Apprentice: add Shining Sarcophagus
			if CustomDuelOps.can_hopt(duel, p, 2543):
				CustomDuelOps.mark_hopt(duel, p, 2543)
		2551: # Doom Virus Dragon: Crush Card Virus effect
			if kind == "special":
				CustomDuelOps.set_pflag_net(duel, opp, "crush_virus_until_turn", t + 6)
				for zz in 5:
					var idx = CustomDuelOps.zone_idx(duel, opp, zz)
					if idx != 0 and CustomDuelOps.eff_atk(duel, opp, zz) >= 1500:
						CustomDuelOps.destroy_zone(duel, opp, zz)
				for hi in range(CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) - 1, -1, -1):
					var hidx = CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_HAND, hi)
					if CustomDuelOps.is_monster(duel, hidx) and CustomDuelOps.base_atk(duel, hidx) >= 1500:
						CustomDuelOps.move_pile_card(duel, opp, CustomDuelOps.LOC_HAND, hi, opp, CustomDuelOps.LOC_GRAVE)
		2556: # Bubbleman: draw 2 if only card
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) == 0 and CustomDuelOps.total_field_cards(duel, p) == 1:
				var bub_run := func() -> void:
					if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) == 0 and CustomDuelOps.total_field_cards(duel, p) == 1:
						CustomDuelOps.draw(duel, p, 2)
				CustomDuelOps.optional_effect(duel, p, 2556, bub_run)
		2560: # Flame Wingman Infernal Rage: add Favorite card
			if kind == "special" and CustomDuelOps.can_hopt(duel, p, 2560):
				# "You can add 1 card with 'Favorite' in its name from your Deck or GY to your hand": the player chooses.
				var fav_pred := func(d, idx, _s): return CustomDuelOps.card_name(d, CustomDuelOps.raw_id(d, idx)).to_lower().contains("favorite")
				var fav_deck := CustomDuelOps.LOC_DECK
				var fav_gy := CustomDuelOps.LOC_GRAVE
				var fav_has_deck := CustomDuelOps.choose_pile_card(duel, p, fav_deck, fav_pred, true) >= 0
				var fav_has_gy := CustomDuelOps.choose_pile_card(duel, p, fav_gy, fav_pred, true) >= 0
				var fav_take := func(loc: int) -> void:
					CustomDuelOps.choose_pile_then(duel, p, loc, fav_pred, true, func(fi: int) -> void:
						if fi >= 0 and CustomDuelOps.can_hopt(duel, p, 2560):
							CustomDuelOps.mark_hopt(duel, p, 2560)
							CustomDuelOps.add_from_pile_to_hand(duel, p, loc, fi))
				var fav_asked := false
				if fav_has_deck and fav_has_gy:
					var title := CustomDuelOps.lang_text("اختر مكان البطاقة", "Elige de dónde añadir la carta", "Choose where to add the card from")
					var labels := [CustomDuelOps.lang_text("مجموعتك", "Tu Deck", "Your Deck"), CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
					fav_asked = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
						return CustomDuelOps.ask_pick(duel, p, title, labels, [fav_deck, fav_gy], fav_take))
				if not fav_asked and (fav_has_deck or fav_has_gy):
					fav_take.call(fav_deck if fav_has_deck else fav_gy)
		2569: # Voltic Thunder: if opp has more cards, nuke field
			if kind == "special" and CustomDuelOps.can_hopt(duel, p, 2569) and CustomDuelOps.total_field_cards(duel, opp) > CustomDuelOps.total_field_cards(duel, p):
				# "You can destroy all other cards on the field" (optional in the text/Ignis).
				var vt_run := func() -> void:
					CustomDuelOps.mark_hopt(duel, p, 2569)
					for pl in 2:
						for zz in 11:
							if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0:
								CustomDuelOps.destroy_zone(duel, pl, zz)
				CustomDuelOps.optional_effect(duel, p, 2569, vt_run)
		2583: # Gandora-X Blackmetal Rampaging Dragon
			if kind == "special" and CustomDuelOps.can_hopt(duel, p, 2583) and CustomDuelOps.get_lp(duel, p) > 1:
				# c100463002: "You can pay half your LP" (optional); damage only if something was destroyed; the ATK gain needs the damage.
				var gb_run := func() -> void:
					if CustomDuelOps.zone_id(duel, p, z) != 2583 or not CustomDuelOps.can_hopt(duel, p, 2583):
						return
					CustomDuelOps.mark_hopt(duel, p, 2583)
					CustomDuelOps.pay_half_lp(duel, p)
					var max_atk = 0
					for pl in 2:
						for zz in 5:
							if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0:
								var oa = CustomDuelOps.eff_atk(duel, pl, zz) if (pl == opp and CustomDuelOps.is_face_up(duel, pl, zz)) else 0
								if CustomDuelOps.destroy_zone(duel, pl, zz) and oa > max_atk:
									max_atk = oa
					if max_atk > 0:
						var gb_dealt: int = CustomDuelOps.damage(duel, opp, max_atk, false)
						if gb_dealt > 0:
							CustomDuelOps.add_stat_mod(duel, p, z, max_atk, 0, false)
				CustomDuelOps.optional_effect(duel, p, 2583, gb_run)
		2584: # Gandora-X Dragon of Demolition (c71525232: only when Summoned from the hand)
			if kind != "flip_summon" and kind != "flipped" and (kind != "special" or int(CustomDuelOps.state(duel).get("ss_src_loc", -1)) == CustomDuelOps.LOC_HAND):
				var gx_run := func() -> void:
					if CustomDuelOps.zone_id(duel, p, z) != 2584:
						return
					# Resolves once per Summon: a second run (field already empty) must not overwrite the ATK with 0.
					var gx_key: String = "gx_done_%d_%d" % [CustomDuelOps.zone_idx(duel, p, z), CustomDuelOps.turn_number(duel)]
					if bool(CustomDuelOps.state(duel).get(gx_key, false)):
						return
					CustomDuelOps.state(duel)[gx_key] = true
					var max_o: int = 0
					for pl in 2:
						for zz in 5:
							if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0:
								var ba: int = CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, pl, zz)) if CustomDuelOps.is_face_up(duel, pl, zz) else 0
								if CustomDuelOps.destroy_zone(duel, pl, zz) and ba > max_o:
									max_o = ba
					var dealt: int = CustomDuelOps.damage(duel, opp, max_o, false)
					CustomDuelOps.set_stat_val(duel, p, z, dealt, -1, false)
				CustomDuelOps.optional_effect(duel, p, 2584, gx_run)
		2587: # Granmarg: Tribute Summon destroy 1 Set card
			if kind == "tribute":
				var pick_run1405 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return not CustomDuelOps.is_face_up(d, pl, zz), false, true, pick_run1405)
		2617: # Mobius: Tribute Summon destroy up to 2 S/T
			if kind == "tribute" and not CustomDuelOps.choose_zone(duel, p, func(_d, _pl, zz, _idx): return zz >= 5, true, true).is_empty():
				# "You can target up to 2 Spells/Traps on the field": the player picks the targets.
				var mob_run := func() -> void:
					var mob_second := func(first_p: int, first_z: int) -> void:
						CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return zz >= 5 and not (pl == first_p and zz == first_z), true, true, func(second: Dictionary) -> void:
							CustomDuelOps.destroy_zone(duel, int(second["p"]), int(second["z"])), "", true)
					CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz >= 5, true, true, func(first: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, int(first["p"]), int(first["z"]))
						mob_second.call(int(first["p"]), int(first["z"])), "", true)
				CustomDuelOps.optional_effect(duel, p, 2617, mob_run)
		2665: # Thestalos: Tribute Summon discard 1 random & burn lv*100
			if kind == "tribute" and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0:
				var hn: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
				var hi: int = (CustomDuelOps.custom_rand(duel) % hn) if duel.rng != null else (randi() % hn)
				var hidx = CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_HAND, hi)
				var dmg = CustomDuelOps.monster_level(duel, hidx) * 100 if CustomDuelOps.is_monster(duel, hidx) else 0
				CustomDuelOps.discard_hand_slot(duel, opp, hi, 1)
				if dmg > 0:
					CustomDuelOps.damage(duel, opp, dmg, false)
		2675: # Tsukuyomi: Normal/Flipped -> Book of Moon 1 monster
			if kind != "special":
				var pick_run1427 := func(pick) -> void:
					CustomDuelOps.change_position(duel, int(pick["p"]), int(pick["z"]), 1, 0)
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, pick_run1427)
		2693: # Zaborg: Tribute Summon destroy 1 monster
			if kind == "tribute":
				var pick_run1432 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, pick_run1432)
		2699: # Hunter with 7 Weapons: declare most common opp race (default Warrior/Dragon)
			if kind == "normal" or kind == "tribute":
				# c01525329: "declare 1 Type of monster" (the player picks from the Type list).
				var hw_title: String = CustomDuelOps.lang_text("الصياد: أعلن نوع وحش", "Cazador: declara un Tipo de monstruo", "Hunter with 7 Weapons: declare a Monster Type")
				var hw_run := func(rid: int) -> void:
					# net: el flag lo escribe solo la maquina del dueno (lista owner-only) y op 13 lo lleva a la otra.
					CustomDuelOps.set_zflag_net(duel, p, z, "declared_race", rid)
				if not CustomDuelOps.ask_declare_race(duel, p, hw_title, hw_run):
					var best_r = 1
					var opp_pick = CustomDuelOps.choose_zone(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true)
					if not opp_pick.is_empty():
						best_r = CustomDuelOps.monster_race(duel, int(opp_pick["idx"]))
					CustomDuelOps.set_zflag_net(duel, p, z, "declared_race", best_r)
		2702: # Marauding Captain: Normal Summon -> SS Lv<=4 from hand
			if kind == "normal" and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# "You can Special Summon 1 Level 4 or lower monster from your hand": the player chooses which one.
				var mc_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) <= 4
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, mc_pred, true) >= 0:
					var mc_run := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, mc_pred, true, func(hi: int) -> void:
							if hi >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
								CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true, false))
					CustomDuelOps.optional_effect(duel, p, 2702, mc_run)
		2728: # Shadow Tamer FLIP: control opp Fiend until EP
			if kind == "flip_summon" or kind == "flipped":
				var pick_run1453 := func(pick) -> void:
					CustomDuelOps.change_control(duel, opp, int(pick["z"]), p, true)
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == opp and zz < 5 and CustomDuelOps.monster_race(d, idx) == 3, true, true, pick_run1453)
		2732: # Otohime: toggle opp monster battle pos
			if kind != "special":
				var pick_run1458 := func(pick) -> void:
					var cur_def = not CustomDuelOps.is_atk_pos(duel, opp, int(pick["z"]))
					CustomDuelOps.change_position(duel, opp, int(pick["z"]), 0 if cur_def else 1, -1)
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, pick_run1458, "", true)
		2735: # Maharaghi: mark scry before next Draw Phase
			if kind != "special":
				CustomDuelOps.set_pflag_net(duel, p, "maharaghi_scry_turn", t + 1)
		2738: # Ryu-Kishin Clown: toggle 1 face-up monster pos
			var pick_run1466 := func(pick) -> void:
				var tz := int(pick["z"])
				var tp := int(pick["p"])
				var cur_def = not CustomDuelOps.is_atk_pos(duel, tp, tz)
				CustomDuelOps.change_position(duel, tp, tz, 0 if cur_def else 1, -1)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, pick_run1466)
		2754: # Dragon Manipulator FLIP: control opp face-up Dragon until EP
			if kind == "flip_summon" or kind == "flipped":
				var pick_run1474 := func(pick) -> void:
					CustomDuelOps.change_control(duel, opp, int(pick["z"]), p, true)
				CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == 1, true, true, pick_run1474)
		2770: # Fiber Jar FLIP: shuffle all hands/fields/GYs & draw 5 each
			# En red el volteo se dispara en las dos maquinas: solo ejecuta la del dueno; sus movimientos (0xf0c2/0xf0c3)
			# y sus robos (comandos del motor) le llegan a la otra. Si no, el rival roba por su cuenta y se descuadra.
			if (kind == "flip_summon" or kind == "flipped") and not CustomDuelOps.net_remote_owner(duel, p):
				for pl in 2:
					for zz in 11:
						if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
							CustomDuelOps.spin_zone(duel, pl, zz, false)
					for hi in range(CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_HAND) - 1, -1, -1):
						CustomDuelOps.move_pile_card(duel, pl, CustomDuelOps.LOC_HAND, hi, pl, CustomDuelOps.LOC_DECK)
					for gi in range(CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
						CustomDuelOps.move_pile_card(duel, pl, CustomDuelOps.LOC_GRAVE, gi, pl, CustomDuelOps.LOC_DECK)
					CustomDuelOps.shuffle_deck(duel, pl)
				for pl in 2:
					CustomDuelOps.draw_replicated(duel, pl, 5)
		2794: # Des Lacooda: Flip Summon -> draw 1
			if kind == "flip_summon":
				CustomDuelOps.draw(duel, p, 1)


static func on_attack_declare(duel, atk_p: int, atk_z: int, _def_p: int, _def_z: int) -> bool:
	atk_p &= 1
	var def_p = 1 - atk_p
	var cid = CustomDuelOps.zone_id(duel, atk_p, atk_z)
	if not can_attack(duel, atk_p, atk_z, cid):
		return false
	# Toon Dark Magician Girl (c90960358, e5/e6): si el rival controla un Toon boca arriba, no puede atacar directo y solo
	# puede atacar monstruos Toon boca arriba.
	if cid == 2669 and not CustomDuelOps.is_skill_drain_active(duel):
		var dmg_opp_toon := false
		for tzz in 5:
			if CustomDuelOps.zone_idx(duel, def_p, tzz) != 0 and CustomDuelOps.is_face_up(duel, def_p, tzz) and CustomDuelOps.zone_id(duel, def_p, tzz) in CustomDuelOps.TOON_IDS:
				dmg_opp_toon = true
		if dmg_opp_toon:
			if _def_z < 0 or _def_z > 4:
				return false
			if not CustomDuelOps.is_face_up(duel, def_p, _def_z) or not (CustomDuelOps.zone_id(duel, def_p, _def_z) in CustomDuelOps.TOON_IDS):
				return false
	if not CustomDuelOps.is_skill_drain_active(duel):
		if bool(CustomDuelOps.state(duel).get("mfd_handled", false)):
			CustomDuelOps.state(duel).erase("mfd_handled") # Mirror Force Dragon already resolved in the Joey attack step (mfd_attack_gate)
		elif _def_z >= 0 and CustomDuelOps.has_faceup_id(duel, def_p, 2616): # Mirror Force Dragon: destroy all opp cards when a monster you control is targeted for an attack
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, atk_p, zz) != 0:
					CustomDuelOps.destroy_zone(duel, atk_p, zz)
			for sz in range(5, 11):
				if CustomDuelOps.zone_idx(duel, atk_p, sz) != 0:
					CustomDuelOps.destroy_zone(duel, atk_p, sz)
			return false
		# Patrician of Darkness (2713): "You choose the attack targets for your opponent's attacks." The choice is
		# ASKED here and the port holds the declaration for the answer (CustomDuelOps.attack_decision_*). The
		# register write patrician_redirect did instead is overwritten by the engine on the next declaration pass
		# and the attack then never advanced - an attack that stalls, measured on todo-01M9D6TTQ3MA7BGDWW7FRWP821.
		# Where nobody can be asked (CPU seat, headless, replay) the old best-score redirect still runs, so those
		# boards are unchanged.
		if _def_z >= 0 and CustomDuelOps.has_faceup_id(duel, def_p, 2713):
			var pt_zones: Array = []
			for pzz in 5:
				if CustomDuelOps.zone_idx(duel, def_p, pzz) != 0:
					pt_zones.append(pzz)
			var pt_text: String = CustomDuelOps.lang_text("اختر وحشًا يهجم عليه الخصم", "Elige el monstruo que ataca el rival", "Choose the monster the opponent attacks")
			if not CustomDuelOps.attack_decision_ask(duel, def_p, atk_p, atk_z, _def_z, pt_zones, pt_text) \
					and CustomDuelOps.attack_decision_default(duel):
				CustomDuelOps.patrician_redirect(duel, atk_p, atk_z, def_p, _def_z)
		# A DECLARED TARGET THAT IS NOT LEGAL IS NOT RESOLVED. can_attack_target prints the restrictions (2554
		# Egyptian God Slime, 2702 Marauding Captain, 2993 Kay'est, 2589 Hamon, 2503 Sphere Mode, 3075 Staunch
		# Defender) and the declaration path never consulted it, so an attack on a forbidden monster was accepted -
		# measured today on 2554. The defending side is asked among the LEGAL zones and may refuse; where nobody
		# can be asked the declaration goes ahead as before, so no CPU or replay board changes with this patch.
		if _def_z >= 0 and _def_z < 5 and not CustomCardEffects.can_attack_target(duel, atk_p, atk_z, def_p, _def_z):
			var lg_zones: Array = CustomDuelOps.legal_attack_targets(duel, atk_p, atk_z, def_p)
			var lg_text: String = CustomDuelOps.lang_text("هدف الهجوم غير مسموح: اختر هدفًا صحيحًا أو ألغِ الهجوم", "Ese objetivo no es legal: elige uno legal o niega el ataque", "That target is not legal: choose a legal one or negate the attack")
			CustomDuelOps.attack_decision_ask(duel, def_p, atk_p, atk_z, _def_z, lg_zones, lg_text)
	match cid:
		2509: # Armed Dragon LV10 White: start of Damage Step destroy 1 card
			var pick_run1520 := func(pick) -> void:
				CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
			# c83575471: "destroy 1 card on the field" (cualquier carta, no solo las del rival).
			CustomDuelOps.choose_zone_then(duel, atk_p, func(_d, _pl, _zz, _idx): return true, true, true, pick_run1520, "", true)
		2537: # Cyber Dragon Zwei: +300 ATK during Damage Step
			if _def_z >= 0:
				CustomDuelOps.add_stat_mod(duel, atk_p, atk_z, 300, 0, true)
		2575: # Exodius: send 1 monster from hand or Deck to GY
			# c13893596: "Send 1 monster from your hand OR Deck to the GY" (the player picks the pile and the card).
			# En red solo ejecuta la maquina del dueno: el traslado (0xf0c2) replica al rival; si ambas lo hacen la mano/mazo se corrompe.
			if not CustomDuelOps.net_remote_owner(duel, atk_p):
				var ex_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx)
				var ex_on := func(loc: int, i: int) -> void:
					var rid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, atk_p, loc, i))
					if loc == CustomDuelOps.LOC_DECK:
						CustomDuelOps.send_from_deck_to_gy(duel, atk_p, i)
					else:
						CustomDuelOps.move_pile_card(duel, atk_p, CustomDuelOps.LOC_HAND, i, atk_p, CustomDuelOps.LOC_GRAVE)
					if rid in CustomDuelOps.FORBIDDEN_ONE_IDS and CustomDuelOps.zone_idx(duel, atk_p, atk_z) != 0:
						# Victoria replicada: una bandera por pieza (op 13), visible en las dos maquinas.
						CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "exodius_piece_%d" % CustomDuelOps.FORBIDDEN_ONE_IDS.find(rid), true)
				pick_hand_or_deck(duel, atk_p, ex_flt, ex_on,
					CustomDuelOps.lang_text("إرسال وحش من اليد إلى المقبرة", "Enviar un monstruo de la mano al Cementerio", "Send a monster from your hand to the GY"),
					CustomDuelOps.lang_text("إرسال وحش من الدك إلى المقبرة", "Enviar un monstruo del Deck al Cementerio", "Send a monster from your Deck to the GY"))
		2664: # Ra Sun God of Darkness: pay LP to 1 -> gain LP paid + GY Sun Gods ATK
			# "You can pay LP so that you only have 1 left": optional.
			if CustomDuelOps.get_lp(duel, atk_p) > 1:
				var ra_lp_run := func() -> void:
					var lp = CustomDuelOps.get_lp(duel, atk_p)
					if lp <= 1 or CustomDuelOps.zone_id(duel, atk_p, atk_z) != 2664:
						return
					var paid = lp - 1
					CustomDuelOps.set_lp(duel, atk_p, 1)
					CustomDuelOps.record_lp_paid(duel, atk_p, paid)
					var gy_sum = 0
					for i in CustomDuelOps.pile_count(duel, atk_p, CustomDuelOps.LOC_GRAVE):
						var idx = CustomDuelOps.pile_idx(duel, atk_p, CustomDuelOps.LOC_GRAVE, i)
						if CustomDuelOps.raw_id(duel, idx) in CustomDuelOps.SUN_GOD_IDS:
							gy_sum += CustomDuelOps.base_atk(duel, idx)
					CustomDuelOps.add_stat_mod(duel, atk_p, atk_z, paid + gy_sum, paid + gy_sum, false)
				CustomDuelOps.optional_effect(duel, atk_p, 2664, ra_lp_run)
	return true


static func on_damage_calc(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	atk_p &= 1
	def_p &= 1
	var acid = CustomDuelOps.zone_id(duel, atk_p, atk_z)
	var dcid = CustomDuelOps.zone_id(duel, def_p, def_z) if def_z >= 0 else 0
	if acid == 2580 and def_z >= 0: # Five-Headed Dragon: cannot be destroyed by battle with DARK/WATER/FIRE/EARTH/WIND
		var opp_attr = CustomDuelOps.monster_attr(duel, CustomDuelOps.zone_idx(duel, def_p, def_z))
		CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "indest_battle", opp_attr in [2, 3, 4, 5, 6])
	if dcid == 2580:
		var opp_attr2 = CustomDuelOps.monster_attr(duel, CustomDuelOps.zone_idx(duel, atk_p, atk_z))
		CustomDuelOps.set_zflag_net(duel, def_p, def_z, "indest_battle", opp_attr2 in [2, 3, 4, 5, 6])
	if (acid == 2601 or dcid == 2601) and def_z >= 0 and not CustomDuelOps.is_skill_drain_active(duel): # Maiden of the Millennium Moon: neither monster can be destroyed by this battle
		var mm_t: int = CustomDuelOps.turn_number(duel)
		for mm_side in [[atk_p, atk_z], [def_p, def_z]]:
			var mm_zf: Dictionary = CustomDuelOps.zflags(duel, mm_side[0], mm_side[1])
			if not (mm_zf.get("indest_battle", false) is bool and bool(mm_zf.get("indest_battle", false))):
				mm_zf["indest_battle"] = mm_t
				mm_zf["mm2601_battle"] = mm_t # cleared in on_battle_end: per battle, not per turn
	if acid == 2563 and def_z >= 0: # Neos Kluger pre-damage burn
		CustomDuelOps.damage(duel, def_p, CustomDuelOps.eff_atk(duel, def_p, def_z), false)
	if dcid == 2563 and atk_z >= 0: # Neos Kluger as the defender also battles an opponent's monster
		CustomDuelOps.damage(duel, atk_p, CustomDuelOps.eff_atk(duel, atk_p, atk_z), false)
	# c83257450 "You can make this card gain ATK equal to your LP": optional.
	if acid == 2660 and CustomDuelOps.can_opt(duel, atk_p, 2660, atk_z): # Unstoppable Exodia
		var ue_a := func() -> void:
			if CustomDuelOps.can_opt(duel, atk_p, 2660, atk_z) and CustomDuelOps.zone_id(duel, atk_p, atk_z) == 2660:
				CustomDuelOps.mark_opt(duel, atk_p, 2660, atk_z)
				CustomDuelOps.add_battle_atk(duel, atk_p, atk_z, CustomDuelOps.get_lp(duel, atk_p))
		# THE DAMAGE WINDOW ASKS HERE (CustomDuelOps.damage_window_ask). Until 2026-12-11 this arm called
		# ue_a.call() unconditionally: a dialog could be opened in this hook (2588 Guardian Slime does) but its
		# answer arrived after the damage had been computed, so the card's "يمكنك" was applied as if the player
		# had said yes - measured 2026-12-09 with both routes (optional_effect and ask_optional inline). The
		# window holds the damage step for the answer (duel_port_m.gd f5736f0 state 1), the answer runs ue_a, and
		# the step then re-runs its own calculation, so the gain is inside the window instead of past it. Where
		# nobody can be asked the ask declines and the old unconditional behaviour is kept.
		var ue_text_a: String = CustomDuelOps.lang_text("هل تريد أن يزيد هجوم هذه البطاقة بمقدار نقاط حياتك؟", "¿Hacer que esta carta gane ATK igual a tus LP?", "Make this card gain ATK equal to your LP?")
		if CustomDuelOps.damage_window_ask(duel, atk_p, ue_text_a, ue_a):
			pass
		elif CustomDuelOps.damage_window_default(duel):
			ue_a.call()
	if dcid == 2660 and CustomDuelOps.can_opt(duel, def_p, 2660, def_z):
		var ue_d := func() -> void:
			if CustomDuelOps.can_opt(duel, def_p, 2660, def_z) and CustomDuelOps.zone_id(duel, def_p, def_z) == 2660:
				CustomDuelOps.mark_opt(duel, def_p, 2660, def_z)
				CustomDuelOps.add_battle_atk(duel, def_p, def_z, CustomDuelOps.get_lp(duel, def_p))
		# Same as the attacker arm above, and the same measurement: the answer now lands inside the window.
		var ue_text_d: String = CustomDuelOps.lang_text("هل تريد أن يزيد هجوم هذه البطاقة بمقدار نقاط حياتك؟", "¿Hacer que esta carta gane ATK igual a tus LP?", "Make this card gain ATK equal to your LP?")
		if CustomDuelOps.damage_window_ask(duel, def_p, ue_text_d, ue_d):
			pass
		elif CustomDuelOps.damage_window_default(duel):
			ue_d.call()
	if acid == 2699 and def_z >= 0: # Hunter with 7 Weapons
		var dr := int(CustomDuelOps.zflags(duel, atk_p, atk_z).get("declared_race", -1))
		if dr == CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, def_p, def_z)):
			CustomDuelOps.add_battle_atk(duel, atk_p, atk_z, 1000)
	if acid == 2771 and CustomDuelOps.can_pay_lp(duel, atk_p, 2000) and CustomDuelOps.can_opt(duel, atk_p, 2771, atk_z):
		CustomDuelOps.mark_opt(duel, atk_p, 2771, atk_z)
		CustomDuelOps.pay_lp(duel, atk_p, 2000)
		CustomDuelOps.add_battle_atk(duel, atk_p, atk_z, 3000)
	if dcid == 2771 and CustomDuelOps.can_pay_lp(duel, def_p, 2000) and CustomDuelOps.can_opt(duel, def_p, 2771, def_z):
		CustomDuelOps.mark_opt(duel, def_p, 2771, def_z)
		CustomDuelOps.pay_lp(duel, def_p, 2000)
		CustomDuelOps.add_battle_atk(duel, def_p, def_z, 3000)
	if dcid == 2588 and CustomDuelOps.can_hopt(duel, def_p, 2588, 1): # Guardian Slime +opp ATK to DEF (own once per turn)
		var gs_run1 := func() -> void:
			if CustomDuelOps.can_hopt(duel, def_p, 2588, 1):
				CustomDuelOps.mark_hopt(duel, def_p, 2588, 1)
				CustomDuelOps.add_battle_def(duel, def_p, def_z, CustomDuelOps.eff_atk(duel, atk_p, atk_z))
		var gs_text1: String = CustomDuelOps.effect_prompt(duel, 2588)
		if CustomDuelOps.damage_window_ask(duel, def_p, gs_text1, gs_run1):
			pass
		elif CustomDuelOps.damage_window_default(duel):
			gs_run1.call()
	if acid == 2588 and def_z >= 0 and CustomDuelOps.can_hopt(duel, atk_p, 2588, 1):
		var gs_run2 := func() -> void:
			if CustomDuelOps.can_hopt(duel, atk_p, 2588, 1):
				CustomDuelOps.mark_hopt(duel, atk_p, 2588, 1)
				CustomDuelOps.add_battle_def(duel, atk_p, atk_z, CustomDuelOps.eff_atk(duel, def_p, def_z))
		var gs_text2: String = CustomDuelOps.effect_prompt(duel, 2588)
		if CustomDuelOps.damage_window_ask(duel, atk_p, gs_text2, gs_run2):
			pass
		elif CustomDuelOps.damage_window_default(duel):
			gs_run2.call()


static func on_battle_damage(duel, dmg_p: int, dmg_z: int, opp_p: int, amount: int, is_direct: bool) -> void:
	if amount <= 0:
		return
	var cid = CustomDuelOps.zone_id(duel, dmg_p, dmg_z)
	var t = CustomDuelOps.turn_number(duel)
	match cid:
		2550: # Don Zaloog
			# En red este gancho corre en las dos maquinas: los movimientos solo los hace la del dueno (0xf0c2 replica).
			if not CustomDuelOps.net_remote_owner(duel, dmg_p):
				var zal_a := func() -> void:
					if CustomDuelOps.pile_count(duel, opp_p, CustomDuelOps.LOC_HAND) > 0:
						CustomDuelOps.discard_random(duel, opp_p, 1)
				var zal_b := func() -> void:
					CustomDuelOps.mill(duel, opp_p, 2, 1)
				var zal_texts: Array = [
					CustomDuelOps.lang_text("هل تريد أن يتخلص الخصم من بطاقة عشوائية من يده؟", "¿Hacer que el rival descarte 1 carta al azar de su mano?", "Make your opponent discard 1 random card from their hand?"),
					CustomDuelOps.lang_text("هل تريد إرسال أول بطاقتين من مجموعة الخصم إلى المقبرة؟", "¿Enviar las 2 cartas de arriba del Deck del rival al Cementerio?", "Send the top 2 cards of your opponent's Deck to the Graveyard?")]
				var zal_auto_i: int = 0 if CustomDuelOps.pile_count(duel, opp_p, CustomDuelOps.LOC_HAND) > 0 else 1
				CustomDuelOps.optional_one_of(duel, dmg_p, zal_texts, [zal_a, zal_b], zal_auto_i)
		2641: # Silent Swordsman LV5
			if is_direct:
				CustomDuelOps.set_zflag_net(duel, dmg_p, dmg_z, "lv5_direct_turn", t)
		2651: # Spirit Reaper
			if is_direct:
				CustomDuelOps.discard_random(duel, opp_p, 1)
		2670: # Toon Gemini Elf
			# net: este disparo corre en las dos maquinas; solo la del dueno descarta y el op 0 lo replica.
			if not CustomDuelOps.net_remote_owner(duel, dmg_p):
				CustomDuelOps.discard_random(duel, opp_p, 1)
		2672, 2712: # Toon Masked Sorcerer / Airknight Parshath
			# net: roba solo la maquina del dueno; draw_replicated (op 0) lleva las cartas a la otra.
			if not CustomDuelOps.net_remote_owner(duel, dmg_p):
				CustomDuelOps.draw_replicated(duel, dmg_p, 1)
		2678: # Vampire Lord: mill 1 Trap/Spell
			# net: la declaracion y el envio los resuelve solo la maquina del dueno (0xf0c4 pregunta al rival; op 0 replica).
			if not CustomDuelOps.net_remote_owner(duel, dmg_p):
				var vl_cb := func(decl: int) -> void:
					# Sin eleccion: Magia/Trampa como antes (tipo 3 = cualquiera de las dos).
					var vl_type: int = decl if decl >= 0 else 3
					var vl_filter := func(d, idx, _s) -> bool:
						match vl_type:
							0: return CustomDuelOps.is_monster(d, idx)
							1: return CustomDuelOps.is_spell(d, idx)
							2: return CustomDuelOps.is_trap(d, idx)
						return CustomDuelOps.is_trap(d, idx) or CustomDuelOps.is_spell(d, idx)
					# c53839837: "your opponent sends 1 card of that type from their Deck": the opponent picks the card.
					CustomDuelOps.pick_pile_then(duel, opp_p, opp_p, CustomDuelOps.LOC_DECK, vl_filter, false, func(vl_i: int) -> void:
						CustomDuelOps.send_from_deck_to_gy(duel, opp_p, vl_i))
				if not CustomDuelOps.ask_declare(duel, dmg_p, CustomDuelOps.lang_text("سيد مصاص الدماء: أعلن نوع البطاقة", "Señor de los Vampiros: declara un tipo de carta", "Vampire Lord: declare a card type"), "type", vl_cb):
					vl_cb.call(-1)
		2701: # Great Long Nose: skip opp next Battle Phase
			CustomDuelOps.set_pflag_net(duel, opp_p, "skip_bp_turn", t + 1)
		2703: # Yata-Garasu: skip opp next Draw Phase
			CustomDuelOps.set_pflag_net(duel, opp_p, "skip_dp_turn", t + 1)
		2730: # Fushi No Tori: heal = dmg
			# net: cura solo la maquina del dueno (set_lp emite op 20 absoluto; en Joey el comando nativo se retransmite).
			if not CustomDuelOps.net_remote_owner(duel, dmg_p):
				CustomDuelOps.heal(duel, dmg_p, amount)
		2763: # Hino-Kagu-Tsuchi: opp discards hand at next Draw Phase
			CustomDuelOps.set_pflag_net(duel, opp_p, "discard_all_dp_turn", t + 1)
		2767: # Yamata Dragon: draw until 5 cards in hand
			var hn = CustomDuelOps.pile_count(duel, dmg_p, CustomDuelOps.LOC_HAND)
			if hn < 5:
				CustomDuelOps.draw(duel, dmg_p, 5 - hn)


static func on_battle_end(duel, atk_p: int, atk_z: int, def_p: int, def_z: int, atk_destroyed: bool, def_destroyed: bool) -> void:
	var acid = CustomDuelOps.zone_id(duel, atk_p, atk_z)
	var dcid = CustomDuelOps.zone_id(duel, def_p, def_z) if def_z >= 0 else 0
	var t = CustomDuelOps.turn_number(duel)
	# Position changes after battle
	if acid == 2671 or acid == 2723: # Toon Goblin Attack Force / Spear Dragon
		CustomDuelOps.change_position(duel, atk_p, atk_z, 1, -1)
		if acid == 2671:
			CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "lock_pos_until_turn", t + 2)
	# Marshmallon face-down burn 1000
	if dcid == 2603:
		var mm_fd: bool = bool(CustomDuelOps.zflags(duel, def_p, def_z).get("was_fd_before_ds", false))
		CustomDuelOps.set_zflag_net(duel, def_p, def_z, "was_fd_before_ds", false)
		if mm_fd:
			CustomDuelOps.damage(duel, atk_p, 1000, false)
	# D.D. Warrior Lady banish both
	if (acid == 2541 or dcid == 2541) and def_z >= 0:
		var ddl_p: int = atk_p if acid == 2541 else def_p
		var ddl_run := func() -> void:
			if not atk_destroyed:
				CustomDuelOps.banish_zone(duel, atk_p, atk_z)
			if not def_destroyed:
				CustomDuelOps.banish_zone(duel, def_p, def_z)
		CustomDuelOps.optional_effect(duel, ddl_p, 2541, ddl_run)
	# Battle destruction triggers
	if def_destroyed and def_z >= 0:
		var def_idx = CustomDuelOps.zone_idx(duel, def_p, def_z)
		if def_idx == 0: # the engine already cleared the destroyed monster's zone: use the battle record
			def_idx = int(CustomDuelOps.state(duel).get("battle_rec", {}).get("def_idx", 0))
			if dcid == 0 and def_idx != 0:
				dcid = CustomDuelOps.raw_id(duel, def_idx)
		if acid == 2511 or acid == 2512 or acid == 2591 or acid == 2592:
			CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "evolve_ready_turn", t)
		if acid == 2515 and int(CustomDuelOps.zflags(duel, atk_p, atk_z).get("bls_effect_turn", -1)) != t and CustomDuelOps.can_opt(duel, atk_p, 2515, atk_z * 10 + 1): # BLS Envoy double attack (one effect per turn)
			CustomDuelOps.mark_opt(duel, atk_p, 2515, atk_z * 10 + 1)
			CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "bls_effect_turn", t)
			CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "extra_atk_grant", t)
		if acid == 2544 or acid == 2710: # Dark Magician of Chaos / Lesser Fiend -> banish destroyed monster
			if dcid > 0:
				CustomDuelOps.banish_destroyed_from_gy(duel, def_p, dcid)
		if acid == 2559 or acid == 2565 or acid == 3281: # Flame Wingman / Shining Flare Wingman / Favorite HERO Shining Flare Wingman burn = destroyed ATK
			# 3281's printed clause 2 is "If this card destroys a monster by battle: Inflict damage to your opponent
			# equal to that monster's original ATK." Same shape as 2565's, and the same arm: base_atk reads the
			# destroyed monster's own original ATK, which is what the text asks for (not its ATK at destruction).
			var dmg = CustomDuelOps.base_atk(duel, def_idx)
			CustomDuelOps.damage(duel, def_p, dmg, false)
		if acid == 2589: # Hamon: 1000 dmg
			CustomDuelOps.damage(duel, def_p, 1000, false)
		if acid == 2611: # Millennium Scorpion: +500 ATK each time it destroys an opponent's monster by battle, which
			# is the number our pack prints for it in both languages (assets/cards/extra_cards.json index 1226,
			# internal_id 2611: "this card gains 500 ATK" / "تكسب هذه البطاقة 500 نقطة هجوم", the Arabic read out of
			# translations/arabic-cards.json under key 2611). common/db/cards.json holds 1,114 rows and has no index
			# 1226, so citing that file here was wrong until 2026-12-14; the number itself was right all along.
			# It added 300 between 54d2c73b and here, on a claim that the pack printed 300; the pack does not.
			CustomDuelOps.add_stat_mod(duel, atk_p, atk_z, 500, 0, false)
		if acid == 2574 and CustomDuelOps.monster_attr(duel, def_idx) == 2 and CustomDuelOps.monster_race(duel, def_idx) == 3:
			CustomDuelOps.declare_win(duel, atk_p)
		if CustomDuelOps.has_faceup_id(duel, atk_p, 2744) and not CustomDuelOps.is_skill_drain_active(duel): # Dark Ruler Ha Des: negate monsters destroyed by Fiends
			var atk_idx = CustomDuelOps.zone_idx(duel, atk_p, atk_z)
			if atk_idx != 0 and CustomDuelOps.monster_race(duel, atk_idx) == 3 and dcid > 0:
				var neg_ids: Array = CustomDuelOps.pflags(duel, def_p).get("ha_des_negated_ids", [])
				if dcid not in neg_ids:
					neg_ids.append(dcid)
				CustomDuelOps.set_pflag_net(duel, def_p, "ha_des_negated_ids", neg_ids)
	if atk_destroyed:
		if def_z >= 0 and CustomDuelOps.has_faceup_id(duel, def_p, 2744) and not CustomDuelOps.is_skill_drain_active(duel):
			var def_idx2 = CustomDuelOps.zone_idx(duel, def_p, def_z)
			if def_idx2 != 0 and CustomDuelOps.monster_race(duel, def_idx2) == 3 and acid > 0:
				var neg_ids2: Array = CustomDuelOps.pflags(duel, atk_p).get("ha_des_negated_ids", [])
				if acid not in neg_ids2:
					neg_ids2.append(acid)
				CustomDuelOps.set_pflag_net(duel, atk_p, "ha_des_negated_ids", neg_ids2)
		if atk_p != def_p and (acid == 2635 or acid == 2639):
			pass
	# Masked HERO Anki (3248) clause 2: "When this card destroys an opponent's monster by battle and sends it to the GY:
	# You can add 1 "Change" Quick-Play Spell Card from your Deck to your hand. You can only use this effect of "Masked
	# HERO Anki" once per turn." The limit is the hopt store on this arm; the search is a filter over the Deck, so a
	# Deck with no such card raises no prompt at all (zz_anki_3248_add's no-Change control).
	if acid == 3248 and def_destroyed and def_p != atk_p and not CustomDuelOps.net_remote_owner(duel, atk_p) \
			and CustomDuelOps.can_hopt(duel, atk_p, 3248):
		var anki_fi: int = CustomDuelOps.choose_pile_card(duel, atk_p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.is_change_quickplay_idx(d, idx), true)
		if anki_fi >= 0:
			var anki_search: Callable = func() -> void:
				CustomDuelOps.mark_hopt(duel, atk_p, 3248)
				CustomDuelOps.add_from_pile_to_hand(duel, atk_p, CustomDuelOps.LOC_DECK, anki_fi)
			if not CustomDuelOps.ask_optional(duel, atk_p, CustomDuelOps.effect_prompt(duel, 3248), anki_search):
				anki_search.call()
	if CustomDuelOps.zflags(duel, atk_p, atk_z).get("atk_count_turn", -1) != t:
		CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "atk_count_turn", t)
		CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "atk_count", 0)
	CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "atk_count", int(CustomDuelOps.zflags(duel, atk_p, atk_z).get("atk_count", 0)) + 1)


static func on_destroyed(duel, p: int, cid: int, by_battle: bool, opp_effect: bool, was_tributed_for_p: int) -> void:
	p &= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	match cid:
		954: # Toon World: every Toon that prints "If 'Toon World' on the field is destroyed, destroy this card."
			# dies here, when Toon World is DESTROYED - not when it is absent, which is what the presence check in
			# on_continuous_enforce used to act on. Both sides are swept because the printed text names the card on
			# the field and has_toon_world has always been a both-players check; the id list is the clause list
			# (TOON_DEATH_IDS), so 2668 Toon Cyber Dragon is not touched.
			for tp in 2:
				for tz in 5:
					if CustomDuelOps.zone_id(duel, tp, tz) in TOON_DEATH_IDS:
						CustomDuelOps.destroy_zone(duel, tp, tz)
		2506: # Amulet Dragon: SS 1 Spellcaster from GY
			if not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# "You can target 1 Spellcaster monster in your GY": optional, the player picks the target.
				var am_flt := func(d, idx, _s) -> bool: return CustomDuelOps.monster_race(d, idx) == 18
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, am_flt, true) >= 0:
					var am_run := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, am_flt, true, func(gi: int) -> void:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false))
					CustomDuelOps.optional_effect(duel, p, 2506, am_run)
		2525: # Calamity Hamon: take no damage this turn
			CustomDuelOps.set_pflag_net(duel, p, "no_battle_damage_turn", t)
			CustomDuelOps.set_pflag_net(duel, p, "no_effect_damage_turn", t)
			# El dano de efecto lo aplica la maquina del que lo resuelve: sin la bandera ahi, la inmunidad no existe.
			CustomDuelOps.net_send_flag(duel, p, -1, "no_battle_damage_turn", t)
			CustomDuelOps.net_send_flag(duel, p, -1, "no_effect_damage_turn", t)
		2526, 2630: # Cerulean / Sacred Phoenix revive next Standby Phase
			if cid == 2526 or not by_battle:
				CustomDuelOps.schedule_delayed_on_turn_of(duel, t + 1, CustomDuelOps.PHASE_SP, p, cid, "revive_phoenix", {})
		2563: # Neos Kluger -> Special Summon "Neos Wiseman" (3296) from the hand or Deck
			# RE-ENABLED 2026-12-16. The card prints "If this card is destroyed by battle or card effect: You can Special
			# Summon 1 "Neos Wiseman" from your hand or Deck." What stood here until 2026-11-28 was a stand-in: a fake
			# 2500/2000 token, retired to `pass` in f3bf6cac because Neos Wiseman was not in the game. The real card
			# arrived as 3296 in 6896b2ae with its own code (custom_duel_ops.gd:3794/:3870-3876 card-effect protection,
			# monsters_2.gd:26 its row), so the premise the stand-in was retired for no longer holds.
			if (by_battle or opp_effect) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var nw_loc: int = CustomDuelOps.LOC_HAND
				if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3296) < 0:
					nw_loc = CustomDuelOps.LOC_DECK
				if CustomDuelOps.find_pile_index_by_id(duel, p, nw_loc, 3296) >= 0:
					CustomDuelOps.optional_effect(duel, p, 2563, func() -> void:
						var nw_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, nw_loc, 3296)
						if nw_i >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, nw_loc, nw_i, p, true, false))
		2583: # Gandora-X Blackmetal Rampaging Dragon -> search Final Geas
			# SLOT 1, not 0 (2026-12-15). The card prints "You can only use EACH effect ... once per turn", so the
			# destroyed clause and the Special-Summon clause are two limits and each needs its own slot. Both were on
			# slot 0 (:2293/:2296/:2298 is the summon clause), so using either locked the other - the same defect 3249
			# had. Armed by gandora_2583_clause2.json: its second cell seeds slot 0 and went RED on the shared slot,
			# green after this change, and its first cell proves the search itself works now that Final Geas exists.
			if CustomDuelOps.can_hopt(duel, p, 2583, 1) and not CustomDuelOps.net_remote_owner(duel, p):
				var fi = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.name_matches(d, idx, "final geas"), true)
				if fi >= 0:
					var gandora_search: Callable = func() -> void:
						CustomDuelOps.mark_hopt(duel, p, 2583, 1)
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, fi)
					if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 2583), gandora_search):
						gandora_search.call()
		2618: # Moremarshmallon: if destroyed by card effect -> SS another + 1000 dmg
			if not by_battle and CustomDuelOps.can_hopt(duel, p, 2618) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				CustomDuelOps.mark_hopt(duel, p, 2618)
				for srcloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
					var mi = CustomDuelOps.find_pile_index_by_id(duel, p, srcloc, 2618)
					if mi >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, srcloc, mi, p, true, false)
						CustomDuelOps.damage(duel, opp, 1000, false)
						break
		2635, 2639: # Silent Magician / Silent Swordsman float
			if (by_battle or opp_effect) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# "You can Special Summon 1 Silent ... monster from your hand or Deck, except itself": optional, the player picks.
				var list = CustomDuelOps.SILENT_MAGICIAN_IDS if cid == 2635 else CustomDuelOps.SILENT_SWORDSMAN_IDS
				var sl_flt := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in list and CustomDuelOps.raw_id(d, idx) != cid
				var sl_has: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, sl_flt, true) >= 0 or CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, sl_flt, true) >= 0
				if sl_has:
					var sl_run := func() -> void:
						pick_hand_or_deck(duel, p, sl_flt, func(loc: int, i: int) -> void:
							CustomDuelOps.special_summon_from_pile(duel, p, loc, i, p, true, false),
							CustomDuelOps.lang_text("استدعاء من اليد", "Invocar de la mano", "Special Summon from your hand"),
							CustomDuelOps.lang_text("استدعاء من الدك", "Invocar del Deck", "Special Summon from your Deck"))
					CustomDuelOps.optional_effect(duel, p, cid, sl_run)
		2657: # Legendary Exodia Incarnate: reveal Forbidden Ones in hand, draw 1 each
			if by_battle:
				# "You can reveal any number of Forbidden One monsters in your hand, and draw 1 for each": optional.
				var cnt = 0
				for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
					if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)) in CustomDuelOps.FORBIDDEN_ONE_IDS:
						cnt += 1
				if cnt > 0:
					var le_run := func() -> void:
						# "reveal any number": the player chooses how many of them to reveal (it revealed them all).
						if cnt < 2:
							CustomDuelOps.draw(duel, p, cnt)
							return
						var le_labels: Array = []
						var le_tokens: Array = []
						for k in range(cnt + 1):
							le_labels.append(CustomDuelOps.lang_text("اكشف %d" % k, "Revelar %d" % k, "Reveal %d" % k))
							le_tokens.append(k)
						var le_draw := func(n: int) -> void:
							if n > 0:
								CustomDuelOps.draw(duel, p, n)
						if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("كم بطاقة من عائلة المحظور تكشف؟", "¿Cuántos monstruos Prohibido revelar?", "How many Forbidden One monsters to reveal?"), le_labels, le_tokens, le_draw):
							le_draw.call(cnt)
					CustomDuelOps.optional_effect(duel, p, 2657, le_run)
		2663: # Wicked Eraser: destroy all cards on the field
			for pl in 2:
				for zz in 11:
					if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
						CustomDuelOps.destroy_zone(duel, pl, zz)
		2678: # Vampire Lord: if opp card effect -> revive next Standby Phase
			if opp_effect and not by_battle:
				CustomDuelOps.schedule_delayed_on_turn_of(duel, t + 1, CustomDuelOps.PHASE_SP, p, 2678, "revive_vampire_lord", {})
		2681: # Winged Kuriboh: take no battle damage this turn
			CustomDuelOps.set_pflag_net(duel, p, "no_battle_damage_turn", t)
		2709: # Skull Knight #2: moved to on_summon_or_flip (kind "tribute"); a Tribute is not a
			# destruction and no caller ever passed was_tributed_for_p >= 0, so this entry never fired.
			pass
		2739: # Twin-Headed Behemoth: End Phase revive (Once per Duel) as 1000/1000
			if CustomDuelOps.can_opd(duel, p, 2739):
				CustomDuelOps.mark_opd(duel, p, 2739)
				CustomDuelOps.schedule_delayed(duel, t, CustomDuelOps.PHASE_EP, p, 2739, "revive_behemoth", {})
		2746: # Troop Dragon: battle destroyed -> SS Troop Dragon from Deck
			if by_battle and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var si = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2746)
				if si >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, si, p, true, false)


static func on_sent_to_gy(duel, p: int, cid: int, from_loc: int, _opp_effect: bool) -> void:
	p &= 1
	match cid:
		2534: # Cyber Dragon Herz: add 1 other Cyber Dragon from Deck or GY
			if CustomDuelOps.can_hopt(duel, p, 2534):
				# "You can add...": efecto opcional; sin dialogo (CPU, sin pantalla) se ejecuta solo, como antes.
				# "from your Deck or GY": the same question, asked of the pile the card is actually in. In the Deck only
				# the printed name answers (2531); in the GY the sentence's own zone does (2532-2536, 2537), and 2623,
				# whose sentence names the field, does not.
				var herz_deck_flt := func(d, idx, _s) -> bool: return CustomDuelOps.cyber_dragon_name_in(d, idx, CustomDuelOps.LOC_DECK) and CustomDuelOps.raw_id(d, idx) != 2534
				var herz_gy_flt := func(d, idx, _s) -> bool: return CustomDuelOps.cyber_dragon_name_in(d, idx, CustomDuelOps.LOC_GRAVE) and CustomDuelOps.raw_id(d, idx) != 2534
				var herz_gy_run := func() -> void:
					if not CustomDuelOps.can_hopt(duel, p, 2534):
						return
					CustomDuelOps.mark_hopt(duel, p, 2534)
					# "from your Deck or GY": the player chooses the card; the GY is used when the Deck has none.
					if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, herz_deck_flt, true) >= 0:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, herz_deck_flt, true, func(di: int) -> void:
							if di >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di))
					else:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, herz_gy_flt, true, func(gi: int) -> void:
							if gi >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, gi))
				CustomDuelOps.optional_effect(duel, p, 2534, herz_gy_run)
		2501: # c10000090 Immortal Phoenix (2504): "The Winged Dragon of Ra" sent from the field to your GY while it is in your GY -> Special Summon it
			if from_loc < 11 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var phx_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2504)
				if phx_gi >= 0:
					CustomDuelOps.after_queue(duel, func() -> void:
						var gi2: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2504)
						if gi2 >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi2, p, true, false))
		2544, 2575: # Dark Magician of Chaos / Exodius leave field -> banish instead
			if from_loc < 11:
				var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid)
				if gi >= 0:
					# INTERNAL, not a card effect: the card's own rule is that it is banished instead of going to the
					# Graveyard, so it should never be there at all. The port applies the replacement after the fact,
					# and Necrovalley (2846) must not refuse it: refusing would leave the card in the Graveyard, the one
					# place its rule says it must never be. Known simplification - the right fix is to apply the
					# replacement before the card reaches the Graveyard, which is out of scope here.
					CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, true)
		2588: # Guardian Slime: sent from hand or field to GY -> add Ra S/T
			if (from_loc < 11 or from_loc == CustomDuelOps.LOC_HAND) and CustomDuelOps.can_hopt(duel, p, 2588, 2):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in [2507, 2517, 2610, 2652, 3407], true, func(si: int) -> void:
					CustomDuelOps.mark_hopt(duel, p, 2588, 2)
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, si), true)
static func on_draw(duel, draw_p: int, count: int) -> void:
	var opp = 1 - (draw_p & 1)
	if count <= 0:
		return
	for z in 5:
		if CustomDuelOps.zone_idx(duel, opp, z) != 0 and CustomDuelOps.is_face_up(duel, opp, z):
			var cid = CustomDuelOps.zone_id(duel, opp, z)
			if cid == 2636: # Silent Magician LV4
				var cur = CustomDuelOps.get_counter(duel, opp, z, "spell")
				if cur < 5:
					var add = mini(count, 5 - cur)
					CustomDuelOps.add_counter(duel, opp, z, "spell", add)
					if CustomDuelOps.get_counter(duel, opp, z, "spell") >= 5:
						CustomDuelOps.set_zflag_net(duel, opp, z, "lv4_ready_turn", CustomDuelOps.turn_number(duel))
			elif cid == 2638: # Silent Magician Zero
				var zf = CustomDuelOps.zflags(duel, opp, z)
				CustomDuelOps.zone_flag_int(duel, opp, z, "lv_bonus", count, true)


## Evolucion de Armed Dragon (LV3 -> LV5, LV5 -> LV7): efecto opcional. Al jugador local se le
## pregunta Si/No; en los demas casos (CPU, online, repeticion, Joey) se activa solo, como antes.
static func _evolve_optional(duel, p: int, z: int, from_id: int, to_id: int) -> void:
	var do_evolve := func() -> void:
		if CustomDuelOps.zone_idx(duel, p, z) == 0 or CustomDuelOps.zone_id(duel, p, z) != from_id:
			return
		for srcloc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_HAND]:
			var si = CustomDuelOps.find_pile_index_by_id(duel, p, srcloc, to_id)
			if si >= 0:
				CustomDuelOps.send_zone_to_gy(duel, p, z)
				# Joey: el traslado al Cementerio sigue encolado; invocar despues, con la zona ya libre.
				var ev_loc: int = srcloc
				CustomDuelOps.after_queue(duel, func() -> void:
					var ev_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, ev_loc, to_id)
					if ev_i >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, ev_loc, ev_i, p, true, false))
				return
	var from_name: String = CustomDuelOps.card_name(duel, from_id)
	var to_name: String = CustomDuelOps.card_name(duel, to_id)
	var text: String
	if Assets.lang == "a":
		text = "هل تريد تفعيل تأثير %s؟\nسيُرسل إلى المقبرة ويُستدعى %s استدعاءً خاصًا." % [from_name, to_name]
	elif Assets.lang == "s":
		text = "¿Activar el efecto de %s?\nSe enviará al Cementerio y se invocará por Invocación Especial a %s." % [from_name, to_name]
	else:
		text = "Activate the effect of %s?\nIt will be sent to the Graveyard and %s will be Special Summoned." % [from_name, to_name]
	# ask_optional pone la pregunta en cola si hay otra abierta; sin jugador local (CPU, red,
	# repeticion, headless) la evolucion se activa sola.
	var asked: bool = CustomDuelOps.ask_optional(duel, p, text, do_evolve)
	if from_id == 2640 or from_id == 2641:
		CustomCardEffects._trace_append("SW_ASK from=%d p=%d asked=%s role=%s\n" % [from_id, p, str(asked), CustomDuelOps.net_role(duel, p)])
	if not asked:
		do_evolve.call()


static func on_standby_tick(duel, turn_p: int) -> void:
	turn_p &= 1
	var t = CustomDuelOps.turn_number(duel)
	CustomCardEffects.silent_sw_trace(duel, turn_p)
	for z in 5:
		if CustomDuelOps.zone_idx(duel, turn_p, z) == 0 or not CustomDuelOps.is_face_up(duel, turn_p, z):
			continue
		var cid = CustomDuelOps.zone_id(duel, turn_p, z)
		if CustomDuelOps.is_skill_drain_active(duel):
			continue
		match cid:
			2510: # Armed Dragon LV3 -> SS LV5
				var si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_DECK, 2511)
				var sl = CustomDuelOps.LOC_DECK
				if si < 0:
					si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_HAND, 2511)
					sl = CustomDuelOps.LOC_HAND
				if si >= 0:
					_evolve_optional(duel, turn_p, z, 2510, 2511)
			2573: # Exodia Necross: +500 ATK; destroy unless all 5 Forbidden One pieces are in the GY (Standby Phase only)
				CustomDuelOps.add_stat_mod(duel, turn_p, z, 500, 0, false)
				var necross_ok := true
				for fid in CustomDuelOps.FORBIDDEN_ONE_IDS:
					if CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_GRAVE, fid) < 0:
						necross_ok = false
						break
				if not necross_ok:
					CustomDuelOps.destroy_zone(duel, turn_p, z)
			2636: # Silent Magician LV4 with 5 counters -> LV8
				if CustomDuelOps.get_counter(duel, turn_p, z, "spell") >= 5 and int(CustomDuelOps.zflags(duel, turn_p, z).get("lv4_ready_turn", -1)) < t:
					var si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_DECK, 2637)
					var sl = CustomDuelOps.LOC_DECK
					if si < 0:
						si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_HAND, 2637)
						sl = CustomDuelOps.LOC_HAND
					if si >= 0:
						_evolve_optional(duel, turn_p, z, 2636, 2637)
			2639: # Silent Swordsman: +500 ATK
				CustomDuelOps.add_stat_mod(duel, turn_p, z, 500, 0, false)
			2640: # Silent Swordsman LV3 -> LV5 (not turn summoned)
				if int(CustomDuelOps.zflags(duel, turn_p, z).get("summoned_turn", -1)) < t:
					var si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_DECK, 2641)
					var sl = CustomDuelOps.LOC_DECK
					if si < 0:
						si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_HAND, 2641)
						sl = CustomDuelOps.LOC_HAND
					if si >= 0:
						_evolve_optional(duel, turn_p, z, 2640, 2641)
			2641: # Silent Swordsman LV5 -> LV7 after direct dmg
				var lv5_zf: Dictionary = CustomDuelOps.zflags(duel, turn_p, z)
				var lv5_hit: bool = int(lv5_zf.get("lv5_direct_turn", 999999)) < t
				if lv5_hit:
					# c74388798 flag lasts only until the end of your next turn: this is the one Standby Phase it can be used in.
					lv5_zf["lv5_direct_turn"] = 999999
				if lv5_hit:
					var si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_DECK, 2642)
					var sl = CustomDuelOps.LOC_DECK
					if si < 0:
						si = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_HAND, 2642)
						sl = CustomDuelOps.LOC_HAND
					if si >= 0:
						_evolve_optional(duel, turn_p, z, 2641, 2642)
			2643: # Silent Swordsman Zero: +1 Level
				var zf = CustomDuelOps.zflags(duel, turn_p, z)
				CustomDuelOps.set_zflag_net(duel, turn_p, z, "lv_bonus", int(zf.get("lv_bonus", 0)) + 1)
			2660: # Unstoppable Exodia Incarnate: Lose 1000 LP
				CustomDuelOps.damage(duel, turn_p, 1000, false)
			2790: # Lava Golem: controller takes 1000 dmg
				CustomDuelOps.damage(duel, turn_p, 1000, false)
	# Silent Swordsman (2639) / Silent Swordsman Zero (2643): Ignis c15180041 / c39321065 trigger on EVERY Standby Phase
	# (EVENT_PHASE|PHASE_STANDBY, no turn-player condition), so they also tick on the opponent's Standby Phase.
	if not CustomDuelOps.is_skill_drain_active(duel):
		var other_p: int = 1 - turn_p
		for oz in 5:
			if CustomDuelOps.zone_idx(duel, other_p, oz) == 0 or not CustomDuelOps.is_face_up(duel, other_p, oz):
				continue
			var ocid: int = CustomDuelOps.zone_id(duel, other_p, oz)
			if ocid == 2639:
				CustomDuelOps.add_stat_mod(duel, other_p, oz, 500, 0, false)
			elif ocid == 2643:
				var ozf = CustomDuelOps.zflags(duel, other_p, oz)
				ozf["lv_bonus"] = int(ozf.get("lv_bonus", 0)) + 1


static func on_end_phase(duel, turn_p: int) -> void:
	turn_p &= 1
	var t = CustomDuelOps.turn_number(duel)
	for pl in 2:
		for z in range(4, -1, -1):
			if CustomDuelOps.zone_idx(duel, pl, z) == 0:
				continue
			var cid = CustomDuelOps.zone_id(duel, pl, z)
			var zf = CustomDuelOps.zflags(duel, pl, z)
			# Spirit monsters return to hand on EP if summoned/flipped this turn.
			# Spiritual Energy Settle Machine (2788) los mantiene en el campo mientras este boca arriba.
			if cid in SPIRIT_MONSTERS_M1 and int(zf.get("spirit_return_turn", -1)) == t:
				if not CustomDuelOps.has_faceup_id(duel, pl, 2788):
					CustomDuelOps.bounce_zone(duel, pl, z)
					CustomEffectsTraps.on_spirit_returned(duel, pl)
					continue
			# Millennium Revelation (2610): Ra Special Summoned with Monster Reborn goes to the GY this End Phase
			if cid in CustomDuelOps.RA_IDS and int(zf.get("reborn_ra_ss", -1)) == t:
				CustomDuelOps.send_zone_to_gy(duel, pl, z)
				continue
			# Obelisk / Slifer Special Summoned -> send to GY
			if cid in [2500, 2502] and t in zf.get("ss_turn_hist", []):
				CustomDuelOps.send_zone_to_gy(duel, pl, z)
				continue
			# The fan gods print the same sentence as Obelisk and Slifer: "once per turn, during the End Phase, if
			# this card was Special Summoned: send it to the GY". They ride the same history: on_summon_or_flip
			# records ss_turn_hist for EVERY card on kind == "special" (this file, ~:1956), and both modules are
			# called unconditionally from custom_card_effects.gd:1003, so no extra bookkeeping is needed here.
			if cid in CustomDuelOps.FAN_GOD_IDS and t in zf.get("ss_turn_hist", []):
				CustomDuelOps.send_zone_to_gy(duel, pl, z)
				continue
			# Immortal Phoenix -> send to GY & SS Sphere Mode
			if cid == 2504:
				CustomDuelOps.send_zone_to_gy(duel, pl, z)
				# La Invocacion va por paquete (0xf0c2): solo la maquina del dueno la ejecuta; si ambas lo hacen,
				# la carta sale dos veces del Deck/la mano y la ranura sobrante queda corrupta.
				if not CustomDuelOps.net_remote_owner(duel, pl):
					CustomDuelOps.after_queue(duel, func() -> void:
						for srcloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
							var si: int = CustomDuelOps.find_pile_index_by_id(duel, pl, srcloc, 2503)
							if si >= 0:
								# "Special Summon 1 'The Winged Dragon of Ra - Sphere Mode' ... ignoring its Summoning
								# conditions": the 9th argument is that clause, and without it the pile gate refuses 2503
								# (it is in SS_FORBIDDEN_IDS) and this card's End Phase summons nothing.
								CustomDuelOps.special_summon_from_pile(duel, pl, srcloc, si, pl, true, false, -1, true)
								break)
				continue
			# Magical Scientist Fusion return
			if int(zf.get("return_extra_ep", -1)) == t:
				CustomDuelOps.spin_zone(duel, pl, z, false)
				continue
			# Armityle Phantom of Fury control change EP
			if cid == 2514 and int(zf.get("control_changed_turn", -1)) == t:
				var owner_p := int(zf.get("orig_owner", 1 - pl))
				for zz in 11:
					if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
						CustomDuelOps.banish_zone(duel, pl, zz)
				var ai = CustomDuelOps.find_pile_index_by_id(duel, owner_p, CustomDuelOps.LOC_FUSION, 2513)
				if ai >= 0:
					CustomDuelOps.special_summon_from_pile(duel, owner_p, CustomDuelOps.LOC_FUSION, ai, owner_p, true, false)
				continue
			# 2660 The Unstoppable Exodia Incarnate, clause (4): the printed text is "during the End Phase", NOT
			# "during your End Phase", so that arm runs in EITHER player's End Phase. The gate below is widened by
			# card id rather than moved: every other branch in this pass is a "your End Phase" clause (spirit
			# returns, LV evolution, Gandora, Legendary Exodia's GY add) and must stay on the turn player. The
			# once-per-turn slot (5+z) is keyed per player and per turn, so widening the seat cannot make the Set
			# fire twice in one turn, and there is only one End Phase in a turn for it to fire in.
			if pl == turn_p or cid == 2660:
				match cid:
					2511, 2512, 2591, 2592: # Armed Dragon LV5 -> LV7 / LV7 -> LV10 / Horus LV4 -> LV6 / Horus LV6 -> LV8
						if int(zf.get("evolve_ready_turn", -1)) == t:
							var target_id = 2512 if cid == 2511 else (2508 if cid == 2512 else (2592 if cid == 2591 else 2593))
							# Todos son opcionales ("puedes" / "puedes"): se pregunta al jugador.
							_evolve_optional(duel, pl, z, cid, target_id)
					2544: # DM of Chaos: add 1 Spell from GY, only the turn it was Summoned
						if int(zf.get("summoned_turn", -1)) == t and CustomDuelOps.can_hopt(duel, pl, 2544) and not CustomDuelOps.is_necrovalley_active(duel):
							CustomDuelOps.mark_hopt(duel, pl, 2544)
							var dmoc_pick = func(idx: int) -> void:
								if idx >= 0:
									CustomDuelOps.add_from_pile_to_hand(duel, pl, CustomDuelOps.LOC_GRAVE, idx)
							if not CustomDuelOps.ask_pile_card(duel, pl, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_spell(d, idx), dmoc_pick, true):
								CustomDuelOps.choose_pile_then(duel, pl, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_spell(d, idx), true, func(si: int) -> void:
									CustomDuelOps.add_from_pile_to_hand(duel, pl, CustomDuelOps.LOC_GRAVE, si), true)
					2581: # Gandora send to GY
						if int(zf.get("summoned_turn", -1)) == t:
							CustomDuelOps.send_zone_to_gy(duel, pl, z)
					2584: # Gandora-X halve LP
						CustomDuelOps.pay_half_lp(duel, pl)
					2657: # Legendary Exodia Incarnate: add Forbidden One from GY
						if not CustomDuelOps.is_necrovalley_active(duel):
							CustomDuelOps.choose_pile_then(duel, pl, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.FORBIDDEN_ONE_IDS, false, func(fi: int) -> void:
								CustomDuelOps.add_from_pile_to_hand(duel, pl, CustomDuelOps.LOC_GRAVE, fi))
					2660: # Unstoppable Exodia Incarnate: Set Exodd/Obliterate from Deck
						# Printed (4): "Once per turn, during the End Phase: You CAN Set 1 ...". Two pieces of the printed
						# text were missing: the "can" (the pass went straight to the card picker, so the player was never
						# asked) and the once-per-turn slot (the pass keys its work on (turn_number, phase), so leaving and
						# re-entering the End Phase in the same turn ran it a second time). Slot 5+z keeps this clause out
						# of the keys clauses (2) and (3) already use on this card, which pass the zone itself as the slot.
						var set_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in [2621, 2622, 2707]
						if CustomDuelOps.can_opt(duel, pl, 2660, 5 + z) and CustomDuelOps.free_st_zone(duel, pl) >= 0 \
								and not CustomDuelOps.matching_pile_indices(duel, pl, CustomDuelOps.LOC_DECK, set_pred).is_empty():
							var set_do := func() -> void:
								if CustomDuelOps.zone_id(duel, pl, z) != 2660 or not CustomDuelOps.can_opt(duel, pl, 2660, 5 + z):
									return
								CustomDuelOps.mark_opt(duel, pl, 2660, 5 + z)
								CustomDuelOps.choose_pile_then(duel, pl, CustomDuelOps.LOC_DECK, set_pred, true, func(si: int) -> void:
									if CustomDuelOps.free_st_zone(duel, pl) >= 0:
										CustomDuelOps.set_st_from_pile(duel, pl, CustomDuelOps.LOC_DECK, si, pl, false), true)
							var set_text: String
							if Assets.lang == "a":
								set_text = "هل تريد وضع سحر/فخ \"إكسودو\" أو \"امحهم!!!\" من مجموعتك؟"
							elif Assets.lang == "s":
								set_text = "¿Poner 1 Carta Mágica/Trampa \"Exodd\" o \"Obliterate!!!\" de tu Deck?"
							else:
								set_text = "Set 1 \"Exodd\" or \"Obliterate!!!\" Spell/Trap from your Deck?"
							# ask_optional queues the question when another window is up, and returns false when there is
							# nobody to ask (CPU, net, replay, headless) - then the Set runs as it did before, so the
							# computer's 2660 keeps working. Same shape as _evolve_optional in this file.
							if not CustomDuelOps.ask_optional(duel, pl, set_text, set_do):
								set_do.call()
## The flags this pass OWNS: the ones nothing else in the tree writes. Every pass clears them on the zone and the
## conditions below re-grant the ones that still hold, so a protection a card granted and then lost (a Field Spell
## destroyed, Skill Drain resolving) cannot outlive its source. A card's own identity is not at risk: its `if cid
## == ...` line sits BELOW the clear, in this same pass, and re-sets the flag every frame. That is why Obelisk's
## untargetable survives a Field Spell leaving while Mound of the Bound Creator's grant on him does not.
##
## MEMBERSHIP RULE, audited on build-135 tip 20691af3 with grep over duel/, autoload/, scenes/ and tests/: a key
## belongs here only when this function is its ONLY writer, so a clear can never take away a grant somebody else
## made. Writers found elsewhere, and therefore kept OUT of the list:
##   indest_battle     16 writers elsewhere (battle tricks), and four places already erase it
##   trap_immune_opp   one outside writer, custom_effects_spells.gd:1342 (2577's grant)
##   spell_immune_opp  one outside writer, custom_effects_spells.gd:1341; already cleared every pass below
## indest_effect is owned only because the two grants that lived in CustomEffectsMonsters2 now write a marker
## (sb_indest_marker) that this pass turns into the flag, the same shape 2577 uses with sb2577_immune.
const CONT_PASS_OWNED: Array[String] = ["untargetable", "indest_opp_effect", "indest_monster_effect", "indest_st_effect", "spell_immune", "indest_effect"]


static func on_continuous_enforce(duel) -> void:
	# DERIVED FLAGS, WRITTEN LOCALLY ON PURPOSE. Every flag this function sets is recomputed here, from the
	# replicated board state, on both clients, every frame: there is nothing to replicate, and a set_*_net call
	# would put a packet per zone per frame on the wire. So the direct writes below are the design, not a missed
	# send, and tests/flag_write_check.gd (with tests/tools/check_flags.py) exempts this function by name.
	# A flag set from a RESOLUTION - once, by the machine that ran it - does not belong here: that one goes
	# through set_pflag_net / set_zflag_net so the other client learns it.
	# Mound of the Bound Creator (2619): los monstruos de Nivel 10 o mas no pueden ser objetivo
	# ni destruidos por efectos de carta.
	var mound_bound: bool = CustomDuelOps.has_faceup_id(duel, 0, 2619) or CustomDuelOps.has_faceup_id(duel, 1, 2619)
	# Fallen Paradise (2576): las Bestias Sagradas de su controlador no pueden ser objetivo del rival
	# ni destruidas por sus efectos mientras esta boca arriba.
	var paradise_p := -1
	if CustomDuelOps.has_faceup_id(duel, 0, 2576):
		paradise_p = 0
	elif CustomDuelOps.has_faceup_id(duel, 1, 2576):
		paradise_p = 1
	var has_field = CustomDuelOps.zone_idx(duel, 0, 10) != 0 and CustomDuelOps.is_face_up(duel, 0, 10) \
		or CustomDuelOps.zone_idx(duel, 1, 10) != 0 and CustomDuelOps.is_face_up(duel, 1, 10)
	for pl in 2:
		for z in 5:
			if CustomDuelOps.zone_idx(duel, pl, z) == 0:
				continue
			var cid = CustomDuelOps.zone_id(duel, pl, z)
			var zf = CustomDuelOps.zflags(duel, pl, z)
			# Ownership (see CONT_PASS_OWNED): clear what this pass granted on the previous frame, then let the
			# conditions below re-grant whatever still holds. A grant that belongs to the card's own identity is one
			# of those conditions, a few lines down in this same pass, so it comes back within the same frame.
			for _owned in CONT_PASS_OWNED:
				zf.erase(_owned)
			# Durable markers for grants that another pass derives. CustomEffectsMonsters2 writes sb_indest_marker for
			# Masked HERO Vapor (3686) and for Pandemonium while Watchbear (3063) is face up, the way 2577 writes
			# sb2577_immune; this pass owns indest_effect and re-derives it from the marker, so neither grant has to
			# depend on the order the two passes run in.
			if bool(zf.get("sb_indest_marker", false)):
				zf["indest_effect"] = true
			# Protecciones continuas de las cartas del mazo del usuario.
			if cid == 2618: # Moremarshmallon: con Shining Sarcophagus no puede ser destruido en batalla
				zf["indest_battle"] = _has_shining_sarc(duel, pl)
			if cid == 2633 and not CustomDuelOps.is_skill_drain_active(duel): # Sengenjin Wakes
				zf["indest_monster_effect"] = true
			if cid == 2634 and not CustomDuelOps.is_skill_drain_active(duel): # Shield of the Millennium Dynasty
				zf["indest_st_effect"] = true
			# Skill Drain negates the effects of face-up MONSTERS, so a monster's own destruction protection is not
			# granted while it is up: the write is skipped for that frame and this pass re-grants it the frame Skill
			# Drain leaves the field. The grant Mound of the Bound Creator writes below is a SPELL's, so it stays
			# ungated, and so does the Pandemonium/Watchbear marker above. Gating the read in destroy_zone instead
			# would have switched Mound's Spell protection off under Skill Drain: the blanket-gate error, in reverse.
			if cid == 2504: # Immortal Phoenix: unaffected by other cards' effects
				# Only the destruction half is gated. The targeting half is a separate question and stays unmeasured.
				if not CustomDuelOps.is_skill_drain_active(duel):
					zf["indest_effect"] = true
				zf["untargetable"] = true
			# Three cards printed a destruction protection that was registered nowhere: 2657 The Legendary Exodia
			# Incarnate and 2664 The Winged Dragon of Ra, Sun Boss of Darkness ("Unaffected by other cards' effects")
			# and 3220 Elemental HERO Shining Neos Wingman ("cannot be destroyed by card effects"). The flag is the one
			# both destroy paths read - destroy_zone and native_effect_destroy_blocked - so one line covers a custom
			# effect and a native card alike. Measured on build-135 tip 88b461e6 with harness md5 0350b3c2: Raigeki 336
			# and destroy_zone both destroyed all three before this, both keep all three after it, with a plain Gaia 37
			# dying beside them in every native cell and a Gaia-only control cell for the custom arm.
			# The targeting half of "unaffected by other cards' effects" is NOT claimed here and stays unmeasured.
			if (cid == 2657 or cid == 2664 or cid == 3220) and not CustomDuelOps.is_skill_drain_active(duel):
				zf["indest_effect"] = true
			if cid == 2500 or cid == 2503: # Obelisk / Sphere Mode: el rival no puede elegirlos como objetivo
				zf["untargetable"] = true
			# Horus' Servant (3933): "Your opponent cannot target face-up 'Horus the Black Flame Dragon' monsters with
			# Spells, Traps, or card effects." The cards that carry that exact printed name are 2591, 2592 and 2593; 2590
			# is "Horus the Black Flame Boss" and the 3400-3404 batch is the other Horus line, so neither is covered.
			# untargetable is read only for the OTHER side (zone_untargetable_for), which is the direction the card
			# prints. Gated on Skill Drain because the grant belongs to a face-up monster.
			if CustomEffectsHorus.servant_untargetable(duel, pl, z, cid):
				zf["untargetable"] = true
			if cid == 2660 and not CustomDuelOps.is_skill_drain_active(duel): # Unstoppable Exodia Incarnate
				# This key is read above the Skill Drain gate on the native path, because Fallen Paradise (2576) grants the
				# same key from a Field Spell and a Spell's grant must survive drain. Gating the write is what keeps that
				# read honest: while drain is up the flag carries only the Spell's grant.
				zf["indest_opp_effect"] = true
			if cid == 2554: # Egyptian God Slime: no puede ser destruido en batalla
				zf["indest_battle"] = true
			if cid == 2509: # Armed Dragon LV10 White: su controlador no recibe dano de efectos
				CustomDuelOps.pflags(duel, pl)["no_effect_damage_turn"] = CustomDuelOps.turn_number(duel)
			if cid == 2573: # Exodia Necross: no puede ser destruido en batalla ni por Magia/Trampa
				zf["indest_battle"] = true
				# Only the Spell/Trap half is gated: it is an effect of this monster, and Skill Drain negates it. The
				# battle half is a different clause and is left exactly as it was.
				if not CustomDuelOps.is_skill_drain_active(duel):
					zf["indest_st_effect"] = true
			if cid == 2603 or cid == 2651: # Marshmallon / Spirit Reaper: no pueden ser destruidos en batalla
				zf["indest_battle"] = true
			if cid == 3216: # Elemental HERO Shining Phoenix Enforcer: "This card cannot be destroyed by battle." It
				# was registered nowhere - the only 3216 code was the +300 ATK arm (custom_effects_monsters_2.gd:4695) -
				# so it died to any battle it lost. The same flag both destroy paths and the battle ports read.
				zf["indest_battle"] = true
			if cid == 2519 and not CustomDuelOps.is_skill_drain_active(duel): # Blue-Eyes Ultimate Dragon, the God-Surpassing Servant
				zf["indest_effect"] = true
			if mound_bound and CustomDuelOps.monster_level(duel, CustomDuelOps.zone_idx(duel, pl, z)) >= 10:
				zf["indest_effect"] = true
				zf["untargetable"] = true
			if paradise_p == pl and cid in CustomDuelOps.FALLEN_PARADISE_IDS:
				zf["indest_opp_effect"] = true
				zf["untargetable"] = true
			if cid == 2601: # Maiden of the Millennium Moon: la batalla no la destruye (ni al rival que la combate)
				zf["indest_battle"] = true
			# Guardian Kay'est 2993 and Horus LV6 2592 print "unaffected by Spell effects" (2993, Spanish in the pack:
			# "Esta carta no es afectada por los efectos de Cartas Mágicas"; the Arabic description says the same): a
			# face-up monster's continuous effect, so Skill Drain (2644) negates it while the card is face-up on the
			# field and a Spell affects it like any other monster. The drain test used to cover 2592 alone, in an
			# expression that gated one id and not the other, which is why this read as an oversight, not a rule.
			if (cid == 2993 or cid == 2592) and not CustomDuelOps.is_skill_drain_active(duel):
				zf["spell_immune"] = true
			# Horus LV4 2591: "Control of this face-up card cannot switch." Registered nowhere before this pass did it:
			# the only writer of cannot_switch_control was 3408 Heart of the Blue-Eyes (custom_effects_horus.gd:743),
			# so Change of Heart took 2591 like any other monster (measured 2026-12-09: p0.field.0 read 2591 after
			# the Spell resolved). Written here, per zone, so a copy placed by ANY route carries it, and the zone key
			# is cleared when the zone empties, so it cannot outlive the card. The key is NOT in CONT_PASS_OWNED on
			# purpose: custom_effects_horus.gd:743 and custom_effects_monsters_2.gd:4690 write it too, so a blanket
			# clear here could take away a grant those sites made for another card in another zone.
			if cid == 2591:
				zf["cannot_switch_control"] = true
			zf.erase("spell_immune_opp") # opponent's Spells only: recomputed every enforce
			if cid == 3906: # Valkyrie Brunhilde: "unaffected by your opponent's Spell effects". Set here, in the same pass
				# that erases the flag above, so the flag cannot outlive the card and no other reader has to know about it.
				zf["spell_immune_opp"] = true
			if bool(zf.get("sb2577_immune", false)): # 2577 Fallen Paradise of the Sacred Beasts: the monster it Special Summoned
				zf["spell_immune_opp"] = true
				zf["trap_immune_opp"] = true
			if cid == 2641 or cid == 2637: # Silent Swordsman LV5 / Silent Magician LV8
				if not CustomDuelOps.is_skill_drain_active(duel):
					zf["spell_immune_opp"] = true
			if CustomDuelOps.union_equipped_to(duel, pl, z, 2989): # Metallizing Parasite - Lunatite: the equipped monster ignores the OPPONENT's Spells
				zf["spell_immune_opp"] = true
			# The Toon self-destruct used to live here as `cid in [2667, 2669, 2670, 2671, 2672] and not has_toon_w`,
			# i.e. "destroy when no face-up Toon World is anywhere". All five cards print a different trigger: "If
			# 'Toon World' on the field is destroyed, destroy this card." Absence is not destruction (a Toon Normal
			# Summoned with no Toon World was destroyed on the spot), so the rule now hangs on the destruction of
			# Toon World itself, in on_destroyed (954).
			if cid == 2602 and not has_field:
				CustomDuelOps.destroy_zone(duel, pl, z)
				continue
			if cid == 2706: # Gradius' Option
				var gz := int(zf.get("gradius_link", -1))
				if gz < 0 or CustomDuelOps.zone_id(duel, pl, gz) != CustomDuelOps.NATIVE_GRADIUS or not CustomDuelOps.is_face_up(duel, pl, gz):
					CustomDuelOps.destroy_zone(duel, pl, z)
					continue
			if cid == 2761: # Thunder Nyan Nyan
				var non_light = false
				for zz in 5:
					var idx = CustomDuelOps.zone_idx(duel, pl, zz)
					if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.monster_attr(duel, idx) != 1:
						non_light = true
						break
				if non_light:
					CustomDuelOps.destroy_zone(duel, pl, z)
		var has_wiseman = CustomDuelOps.has_faceup_id(duel, pl, 2731) and not CustomDuelOps.is_skill_drain_active(duel)
		for zz in 5:
			var widx = CustomDuelOps.zone_idx(duel, pl, zz)
			if widx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.monster_race(duel, widx) == 15: # Frontier Wiseman: protect Warriors from Spells
				# Silent Swordsman LV5 now uses spell_immune_opp (set in the enforce loop above), so this loop only carries Wiseman.
				# OR, never an assignment: this loop runs after the per-zone pass above, so `= has_wiseman` erased any
				# spell_immune that pass had just written for a Warrior. A later pass may add a protection; it may not
				# take one away.
				var wzf := CustomDuelOps.zflags(duel, pl, zz)
				wzf["spell_immune"] = bool(wzf.get("spell_immune", false)) or has_wiseman
		var pf = CustomDuelOps.pflags(duel, pl)
		var had_serp := bool(pf.get("serpentine_on_field", false))
		var now_serp = CustomDuelOps.find_zone_of_id(duel, pl, 2762, true) >= 0
		if had_serp and not now_serp and not CustomDuelOps.net_remote_owner(duel, pl) and CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_DECK, 2762) >= 0: # Serpentine Princess: returned from field to Deck -> SS 1 Lv<=3 from Deck
			CustomDuelOps.choose_pile_then(duel, pl, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx) and CustomDuelOps.monster_level(d, idx) <= 3, true, func(si: int) -> void:
				if CustomDuelOps.free_monster_zone(duel, pl) >= 0:
					CustomDuelOps.special_summon_from_pile(duel, pl, CustomDuelOps.LOC_DECK, si, pl, true, false))
		pf["serpentine_on_field"] = now_serp


static func modify_continuous(duel, p: int, z: int, cid: int, out: Dictionary) -> void:
	p &= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
		return
	var zf = CustomDuelOps.zflags(duel, p, z)
	# Global aura modifiers from Wicked Dreadroot, Cyber Dragon Vier, Hunter, etc.
	if cid != 2662 and (CustomDuelOps.has_faceup_id(duel, 0, 2662) or CustomDuelOps.has_faceup_id(duel, 1, 2662)):
		out["half"] = true
	if CustomDuelOps.cyber_dragon_name_on_field(duel, p, z):
		var vier_n = CustomDuelOps.count_faceup_id(duel, p, 2536)
		out["atk_delta"] = int(out.get("atk_delta", 0)) + vier_n * 500
		out["def_delta"] = int(out.get("def_delta", 0)) + vier_n * 500
	match cid:
		2502: # Slifer: +1000 per card in hand
			var bonus = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) * 1000
			out["atk_set"] = bonus
			out["def_set"] = bonus
		2513: # Armityle: +10,000 ATK during your turn
			if CustomDuelOps.turn_player(duel) == p:
				out["atk_delta"] = int(out.get("atk_delta", 0)) + 10000
		2518: # Blue-Eyes Shining Dragon: +300 per Dragon in GY
			out["atk_delta"] = int(out.get("atk_delta", 0)) + _count_race_in_gy(duel, p, 1) * 300
		2524: # Breaker: +300 per Spell Counter
			out["atk_delta"] = int(out.get("atk_delta", 0)) + CustomDuelOps.get_counter(duel, p, z, "spell") * 300
		2543: # DMG Magician's Apprentice: +300 per Shining Sarc monster in GYs
			var c = 0
			for pl in 2:
				for i in CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE):
					if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_GRAVE, i)) in CustomDuelOps.SHINING_SARC_IDS:
						c += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + c * 300
		2545: # Dark Paladin: +500 per Dragon on field & GYs
			out["atk_delta"] = int(out.get("atk_delta", 0)) + _count_race_field_and_gys(duel, 1) * 500
		2546: # Dark Paladin Wave-Motion: +500 per other monster on field
			out["atk_delta"] = int(out.get("atk_delta", 0)) + maxi(0, CustomDuelOps.count_total_monsters_on_field(duel) - 1) * 500
		2552: # Dragon Master Knight: +500 per other Dragon you control
			var dn = 0
			for zz in 5:
				if zz != z and CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p, zz)) == 1:
					dn += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + dn * 500
		2564: # Neos Knight: half the original ATK of the Warrior Fusion Material (not Neos), saved when it was Fusion Summoned
			var kb: Dictionary = CustomDuelOps.state(duel).get("knight_bonus", {})
			out["atk_delta"] = int(out.get("atk_delta", 0)) + int(kb.get(CustomDuelOps.fusion_key(p, z), 0))
		2565: # Shining Flare Wingman: +300 per E-HERO in GY
			out["atk_delta"] = int(out.get("atk_delta", 0)) + _count_ids_in_gy(duel, p, CustomDuelOps.ELEMENTAL_HERO_IDS) * 300
		2575: # Exodius: +1000 per Normal Monster in GY
			var nm = 0
			for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.is_normal_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)):
					nm += 1
			out["atk_set"] = nm * 1000
		2582, 2585: # Gandora-G / Gigarays: +300 per banished card
			var bn = CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_BANISH) + CustomDuelOps.pile_count(duel, 1, CustomDuelOps.LOC_BANISH)
			out["atk_delta"] = int(out.get("atk_delta", 0)) + bn * 300
		2594: # Inferno Uria: +1000 per Trap in GYs
			var tr = 0
			for pl in 2:
				for i in CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE):
					if CustomDuelOps.is_trap(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_GRAVE, i)):
						tr += 1
			out["atk_set"] = tr * 1000
			out["def_set"] = tr * 1000
		2627: # Red-Eyes Darkness Dragon: +300 per Dragon in GY
			out["atk_delta"] = int(out.get("atk_delta", 0)) + _count_race_in_gy(duel, p, 1) * 300
		2635: # Silent Magician: +500 per card in hand
			out["atk_delta"] = int(out.get("atk_delta", 0)) + CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) * 500
		2636: # Silent Magician LV4: +500 per Spell Counter
			out["atk_delta"] = int(out.get("atk_delta", 0)) + CustomDuelOps.get_counter(duel, p, z, "spell") * 500
		2638, 2643: # Silent Magician Zero / Swordsman Zero
			out["atk_delta"] = int(out.get("atk_delta", 0)) + int(zf.get("lv_bonus", 0)) * 500
		2657: # Legendary Exodia Incarnate: +1000 per Forbidden One in GY
			out["atk_set"] = _count_ids_in_gy(duel, p, CustomDuelOps.FORBIDDEN_ONE_IDS) * 1000
		2661: # The Wicked Avatar: highest current ATK on the field + 100
			var hi = 0
			for pl in 2:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.zone_id(duel, pl, zz) != 2661:
						var ba = CustomDuelOps.eff_atk(duel, pl, zz)
						if ba > hi:
							hi = ba
			out["atk_set"] = hi + 100
			out["def_set"] = hi + 100
		2663: # The Wicked Eraser: opp field cards * 1000
			var c = CustomDuelOps.total_field_cards(duel, opp) * 1000
			out["atk_set"] = c
			out["def_set"] = c
		2669: # Toon DMG: +300 per DM / MoBC in GYs
			var dm = 0
			for pl in 2:
				for i in CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE):
					var gid = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_GRAVE, i))
					if gid in CustomDuelOps.NATIVE_DARK_MAGICIAN or gid == CustomDuelOps.NATIVE_MAGICIAN_BLACK_CHAOS:
						dm += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + dm * 300
		2677: # Uria: +1000 per Continuous Trap in your GY
			var ctr = 0
			for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
				if CustomDuelOps.is_trap(duel, idx) and CustomDuelOps.csub(duel, idx) == 4:
					ctr += 1
			out["atk_set"] = ctr * 1000
		2684: # Winged Kuriboh LV9: opp GY Spells * 500
			var sp = 0
			for i in CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, i)):
					sp += 1
			out["atk_set"] = sp * 500
			out["def_set"] = sp * 500
		2706: # Gradius' Option: copy selected Gradius ATK/DEF
			var gz := int(zf.get("gradius_link", -1))
			if gz >= 0 and CustomDuelOps.zone_id(duel, p, gz) == CustomDuelOps.NATIVE_GRADIUS:
				out["atk_set"] = CustomDuelOps.eff_atk(duel, p, gz)
				out["def_set"] = CustomDuelOps.eff_def(duel, p, gz)


## Evil HERO Adusted Gold (3218): "1 \"Dark Fusion\", or 1 card that specifically lists \"Dark Fusion\" in its text,
## from your Deck to your hand, except \"Evil HERO Adusted Gold\"." The set is measured: searching every row of
## assets/cards/extra_cards.json for the printed phrase "Dark Fusion" returns 3699 Dark Calling, the four Evil HERO
## fusions whose text says they must be Special Summoned with it (3653, 3618, 3617, 3666), 3695 Evil HERO Dead-End
## Prison and 3219 Evil HERO Infernal Rider ("add 1 \"Dark Fusion\" from your Deck or GY to your hand"; "monsters that
## must be Special Summoned with \"Dark Fusion\""). 3700 Dark Fusion is in this list because it IS the card, not because
## a search finds its own name in its own text - 3700's text does not contain the phrase. 3218 is excluded by id
## because the card cannot add itself.
## 3219 WAS MISSING until 2026-12-14, and the miss was player-facing: the filter below is both the refusal check
## (custom_effects_monsters_1.gd:840) and the add (:1073), so a player holding Adusted Gold with Infernal Rider in the
## Deck got a search that silently could not find it. zz_adusted_3218_infernal_3219.json read RED on that, on
## expect_can and on the add, and reads GREEN with 3219 in the list. The same constant is the tree's reading of "a
## monster that mentions Dark Fusion" for Vicious Claws 3618 (custom_effects_monsters_2.gd:4937), so adding 3219 also
## lets a GY Infernal Rider satisfy that clause - intended, since 3219's text names Dark Fusion twice.
const DARK_FUSION_LISTERS_M1 := [3700, 3699, 3653, 3618, 3617, 3666, 3695, 3219]

static func _is_dark_fusion_lister_idx(duel, idx: int) -> bool:
	return CustomDuelOps.raw_id(duel, idx) in DARK_FUSION_LISTERS_M1

## Evil HERO Adusted Gold (3218): "Cannot attack unless you control a Fusion Monster." A continuous restriction, so it
## belongs in can_attack. The row is asked first, because CardDB frame_type \"fusion\" is the printed condition and is
## not the same question as \"was Fusion Summoned\". When the row carries no frame_type at all - the harness's fake
## CardDB exposes names only - the measured id list answers instead, so a name-only row cannot silently answer \"no
## Fusion\" and make the card unable to attack for a reason that does not exist in the game.
const FUSION_MONSTER_IDS_M1 := [2506, 2513, 2514, 2519, 2538, 2539, 2540, 2542, 2545, 2546, 2551, 2552, 2554, 2559, 2560, 2563, 2564, 2565, 2567, 2568, 2569, 2580, 2614, 2616, 2620, 2660, 2676, 2687, 2688, 2689, 2691, 2694, 2741, 2757, 2772, 2881, 3000, 3145, 3146, 3147, 3148, 3150, 3151, 3179, 3180, 3182, 3183, 3184, 3188, 3200, 3202, 3203, 3204, 3205, 3210, 3211, 3213, 3215, 3216, 3220, 3221, 3222, 3223, 3224, 3225, 3226, 3228, 3233, 3235, 3246, 3250, 3251, 3260, 3261, 3262, 3263, 3264, 3265, 3266, 3267, 3268, 3278, 3280, 3281, 3310, 3507, 3508, 3509, 3510, 3511, 3512, 3666, 3258, 3653, 3660, 3662, 3685, 3686, 3625, 3687, 3688, 3248]

static func _row_frame_type_m1(duel, rid: int) -> String:
	if Engine.get_main_loop() == null:
		return ""
	var root = Engine.get_main_loop().get("root") as Node
	var db = root.get_node_or_null("CardDB") if root != null else null
	if db == null or not db.has_method("by_id"):
		return ""
	var row: Dictionary = db.by_id(rid)
	if row.is_empty():
		return ""
	var ft: String = str(row.get("frame_type", "")).to_lower()
	if ft == "":
		ft = str(row.get("card_shape", "")).to_lower()
	return ft

static func _controls_fusion_m1(duel, p: int) -> bool:
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) == 0 or not CustomDuelOps.is_face_up(duel, p, zz):
			continue
		var rid: int = CustomDuelOps.zone_id(duel, p, zz)
		var ft: String = _row_frame_type_m1(duel, rid)
		if ft != "":
			if ft == "fusion":
				return true
			continue
		if rid in FUSION_MONSTER_IDS_M1:
			return true
	return false


static func can_attack(duel, p: int, z: int, cid: int) -> bool:
	p &= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	var zf = CustomDuelOps.zflags(duel, p, z)
	if int(zf.get("cannot_atk_turn", -1)) == t:
		return false
	if cid == 3218 and not _controls_fusion_m1(duel, p):
		return false
	if cid == 2503: # Sphere Mode
		return false
	if cid in TOON_MONSTERS_M1 and int(zf.get("summoned_turn", -1)) == t:
		return false
	if cid == 2782: # Cave Dragon requires another Dragon
		var has_other = false
		for zz in 5:
			if zz != z and CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p, zz)) == 1:
				has_other = true
				break
		if not has_other:
			return false
	# Malefic on field stops other monsters from attacking
	for zz in 5:
		if zz != z and CustomDuelOps.zone_id(duel, p, zz) == 2602 and CustomDuelOps.is_face_up(duel, p, zz):
			return false
	if int(CustomDuelOps.pflags(duel, p).get("skip_bp_turn", -1)) == t:
		return false
	return true


## DEFENCE POSITION ATTACK (the gate's second permission). duel_port_e.gd f571810 allowed an attack only in
## attack position, plus ONE hardcoded id (0x31c / 796). A card whose printed text lets it attack while in face-up
## Defence Position declares it here, the same shape as can_direct_attack below, so the gate stops naming a card.
static func can_attack_defense(duel, p: int, _z: int, cid: int) -> bool:
	# 796 Total Defense Shogun: "This card can attack without being shifted to Attack Position." This is the card the
	# engine's gate used to grant by hardcoded id (0x31c). The id is gone from the gate, so the clause lives here with
	# every other card that prints one, and the gate has no card-specific knowledge left in it.
	if cid == 796:
		return true
	# 3188 Rampart Blaster: "This card can attack while in face-up Defense Position, but only if your opponent
	# controls no monsters, and if it does, this card's ATK is halved during damage calculation only." The condition
	# is part of the PERMISSION, not of the damage, so an opponent with a monster means no Defence Position attack at
	# all. The halving is the direct-attack halving in battle_damage_final (custom_duel_ops.gd), because the
	# condition above means this attack is necessarily direct.
	if cid == 3188:
		var opp: int = 1 - (p & 1)
		for zz in 5:
			if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
				return false
		return true
	return false


static func can_direct_attack(duel, p: int, _z: int, cid: int) -> bool:
	if cid == 2768 or cid == 2795: # Inaba White Rabbit / Servant of Catabolism
		return true
	# Masked HERO Anki (3248): "This card can attack directly, but when it does so using this effect, the battle damage
	# inflicted to your opponent is halved." The permission is unconditional; the halving lives in battle_damage_final.
	if cid == 3248:
		return true
	# Toon Dark Magician Girl (c90960358, e4): ataca directo si el rival no controla Toon boca arriba; no pide Toon World.
	if cid in TOON_MONSTERS_M1 and (cid == 2669 or CustomDuelOps.has_toon_world(duel, p)):
		var opp = 1 - (p & 1)
		for zz in 5:
			if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.zone_id(duel, opp, zz) in CustomDuelOps.TOON_IDS:
				return false
		return true
	return false


static func has_pierce(duel, p: int, z: int, cid: int) -> bool:
	var zf_hp: Dictionary = CustomDuelOps.zflags(duel, p, z)
	if bool(zf_hp.get("pierce", false)):
		# A stamp of the turn the pierce was granted on (H - Heated Heart 3615) makes it last that turn only;
		# no stamp keeps the older permanent behaviour (Obliterate!!! Blaze 2622).
		var pt_hp: int = int(zf_hp.get("pierce_turn", -1))
		if pt_hp < 0 or pt_hp == CustomDuelOps.turn_number(duel):
			return true
	return cid in [2538, 2539, 2712, 2723]


static func max_attacks(duel, p: int, z: int, cid: int) -> int:
	var t = CustomDuelOps.turn_number(duel)
	# multi_atk_n: a turn-scoped attack count chosen when the granting card resolves, held as [turn, count].
	# Read BEFORE the card-id arms below on purpose: a card that also has a hardcoded arm (2540 Cyber Twin
	# Dragon, 2546, 2700...) must obey the flag, or the flag is inert for exactly the cards most likely to
	# need it. The net flag serializer (custom_duel_ops.gd _net_flag_send) carries an Array as exactly two
	# integers, which is this pair's shape; a third field would need a wire format change.
	var n_att = CustomDuelOps.zflags(duel, p, z)
	if int(n_att.get("multi_atk_n_turn", -1)) == t:
		return maxi(1, int(n_att.get("multi_atk_n", 1)))
	if cid == 2519:
		return 3
	if cid == 2539 and CustomDuelOps.eff_atk(duel, p, z) > CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, z)):
		return 3
	# 3704 Destiny HERO - Double Dude: "This card can attack twice during each Battle Phase." An id arm rather
	# than a zone flag on purpose - it is stateless and continuous, so the second attack ends by itself when the
	# card leaves the field, and there is no flag for a leave hook to miss.
	if cid == 2540 or cid == 2564 or cid == 2785 or cid == 3704:
		return 2
	if cid in [2546, 2676, 2700]:
		return 5
	if bool(CustomDuelOps.zflags(duel, p, z).get("attack_all_turn", -1) == t):
		return 5
	if bool(CustomDuelOps.zflags(duel, p, z).get("extra_atk_grant", -1) == t) or int(CustomDuelOps.zflags(duel, p, z).get("multi_atk_2", -1)) == t:
		return 2
	return 1


static func check_win(duel) -> int:
	for pl in 2:
		for z in 5:
			if CustomDuelOps.zone_idx(duel, pl, z) == 0:
				continue
			var cid = CustomDuelOps.zone_id(duel, pl, z)
			if cid == 2505 and CustomDuelOps.is_face_up(duel, pl, z):
				return pl
			if cid == 2575 and CustomDuelOps.is_face_up(duel, pl, z):
				var sent_f := 0
				for fo_k in 5:
					if bool(CustomDuelOps.zflags(duel, pl, z).get("exodius_piece_%d" % fo_k, false)):
						sent_f += 1
				if sent_f >= 5:
					return pl
			if cid == 2674 and CustomDuelOps.is_face_up(duel, pl, z):
				var my_n = CustomDuelOps.count_monsters(duel, pl, false)
				var opp_n = CustomDuelOps.count_monsters(duel, 1 - pl, false)
				if my_n == 5 and opp_n == 0:
					var found: Array[int] = []
					for zz in 5:
						var zid = CustomDuelOps.zone_id(duel, pl, zz)
						if zid in CustomDuelOps.FORBIDDEN_ONE_IDS and zid not in found and CustomDuelOps.is_face_up(duel, pl, zz):
							found.append(zid)
					if found.size() == 4:
						return 1 - pl
	return -1


# --- Private Helpers -----------------------------------------------------------------------------

## The player picks `n` distinct zones (own or opponent's, as `target_opp` says) that satisfy `pred(d, pl, zz, idx)`; `done` gets the zones as [[p, z], ...].
## Fewer than `n` matches: `done` gets what exists.
## Destiny HERO - Denier (3207) clause 2 condition: "If you have a "Destiny HERO" monster on your field or in
## your GY, other than "Destiny HERO - Denier"". Denier itself is in the GY when this is asked, so the GY scan
## skips the card's own pile index, and any other copy of Denier is skipped by id because 3207 is not in the
## archetype list. A Destiny HERO on the field satisfies it on its own.
## Destiny HERO - Doom Overlord (3208) clause 2. The two cards it fetches are named, not numbered. They DO have rows -
## Clock Tower Prison is 3797 and Dark City at Midnight is 3798 - so the name test is not a stand-in for a missing row
## (this note claimed neither had a row in either pool until 2026-12-14, and that was false). It is kept because the
## printed text names them, which is also why nothing here has to move when an id does.
static func _is_destiny_hero_idx(duel, idx: int) -> bool:
	return CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.name_matches(duel, idx, "destiny hero")


static func _doom_target_index(duel, p: int, loc: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _i) -> bool: return CustomDuelOps.name_matches(d, idx, "clock tower prison") or CustomDuelOps.name_matches(d, idx, "dark city at midnight"), true)


static func _denier_partner(duel, p: int) -> bool:
	for zz in 5:
		var zi: int = CustomDuelOps.zone_idx(duel, p, zz)
		if zi == 0:
			continue
		var fid: int = CustomDuelOps.raw_id(duel, zi)
		if fid != 3207 and fid in ExtraCardEffects.DESTINY_HERO_IDS:
			return true
	var own: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3207)
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		if i == own:
			continue
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.raw_id(duel, idx) in ExtraCardEffects.DESTINY_HERO_IDS:
			return true
	return false


static func _pick_zones(duel, p: int, pred: Callable, n: int, target_opp: bool, done: Callable, chosen: Array = []) -> void:
	done = CustomDuelOps._own_cbn(duel, done)
	if chosen.size() >= n:
		done.call(chosen)
		return
	var taken: Array = chosen.duplicate()
	var flt := func(d, pl, zz, idx) -> bool:
		return not ([pl, zz] in taken) and bool(pred.call(d, pl, zz, idx))
	if CustomDuelOps.choose_zone(duel, p, flt, true, target_opp).is_empty():
		done.call(chosen)
		return
	CustomDuelOps.choose_zone_then(duel, p, flt, true, target_opp, func(pick: Dictionary) -> void:
		var nxt: Array = taken.duplicate()
		nxt.append([int(pick["p"]), int(pick["z"])])
		_pick_zones(duel, p, pred, n, target_opp, done, nxt))


## The player picks 1 card matching `flt` from the hand or the Deck (asks which pile when both have one). `on_pick(loc, i)`.
static func pick_hand_or_deck(duel, p: int, flt: Callable, on_pick: Callable, hand_text: String, deck_text: String) -> void:
	var has_h: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, flt, true) >= 0
	var has_d: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, flt, true) >= 0
	var run_h := func() -> void:
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, flt, true, func(i: int) -> void: on_pick.call(CustomDuelOps.LOC_HAND, i))
	var run_d := func() -> void:
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, flt, true, func(i: int) -> void: on_pick.call(CustomDuelOps.LOC_DECK, i))
	if has_h and has_d:
		CustomDuelOps.optional_one_of(duel, p, [hand_text, deck_text], [run_h, run_d], 1)
	elif has_h:
		run_h.call()
	elif has_d:
		run_d.call()


static func _collect_monster_zones(duel, p: int, pred: Callable) -> Array[int]:
	var out: Array[int] = []
	for zz in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, zz)
		if idx != 0 and pred.call(duel, p, zz, idx):
			out.append(zz)
	return out


static func _collect_faceup_st_sub(duel, p: int, cat: int, sub: int) -> Array[int]:
	var out: Array[int] = []
	for zz in range(5, 10):
		var idx = CustomDuelOps.zone_idx(duel, p, zz)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.ctype(duel, idx) == cat:
			if sub < 0 or CustomDuelOps.csub(duel, idx) == sub:
				out.append(zz)
	return out


## Armed Dragon LV5/LV7 cost filter (official cfilter): a monster in hand whose ATK has a face-up opponent monster with ATK <= it.
static func _armed_discard_ok(duel, p: int, idx: int) -> bool:
	if not CustomDuelOps.is_monster(duel, idx):
		return false
	var satk: int = maxi(0, CustomDuelOps.base_atk(duel, idx))
	var opp: int = 1 - (p & 1)
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.eff_atk(duel, opp, zz) <= satk:
			return true
	return false


## Special Summon cost "banish 1 monster of each listed Attribute from your GY": the player picks each one.
## Returns -1 when a pick is missing (nothing banished), 0 when paid at once, 1 when a picker is open and
## on_paid finishes the summon after the last answer (a real UI picker answers later, so never read it synchronously).
static func _pay_gy_attr_banish(duel, p: int, attrs: Array, on_paid: Callable) -> int:
	for a in attrs:
		if _find_attr_in_gy(duel, p, int(a)) < 0:
			return -1
	var ctl := {"async": false, "done": false}
	var step: Array = [Callable()]
	var idx_i: Array = [0]
	step[0] = func() -> void:
		if int(idx_i[0]) >= attrs.size():
			if bool(ctl["async"]):
				on_paid.call()
			else:
				ctl["done"] = true
			return
		var at: int = int(attrs[int(idx_i[0])])
		var before: int = int(idx_i[0])
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == at, false, func(gi: int) -> void:
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			idx_i[0] = int(idx_i[0]) + 1
			(step[0] as Callable).call())
		if int(idx_i[0]) == before and not bool(ctl["done"]):
			ctl["async"] = true
	(step[0] as Callable).call()
	if bool(ctl["done"]):
		return 0
	return 1 if bool(ctl["async"]) else -1


static func _find_attr_in_gy(duel, p: int, attr: int) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == attr, false)


static func _count_attr_in_gy(duel, p: int, attr: int) -> int:
	var n = 0
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.monster_attr(duel, idx) == attr:
			n += 1
	return n


static func _count_race_in_gy(duel, p: int, race: int) -> int:
	var n = 0
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.monster_race(duel, idx) == race:
			n += 1
	return n


static func _count_race_field_and_gys(duel, race: int) -> int:
	var n = 0
	for pl in 2:
		for z in 5:
			var idx = CustomDuelOps.zone_idx(duel, pl, z)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, z) and CustomDuelOps.monster_race(duel, idx) == race:
				n += 1
		n += _count_race_in_gy(duel, pl, race)
	return n


static func _count_ids_in_gy(duel, p: int, id_list: Array) -> int:
	var n = 0
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)) in id_list:
			n += 1
	return n


static func _count_distinct_ids_in_gy(duel, p: int, id_list: Array) -> int:
	var seen: Array[int] = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var rid = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i))
		if rid in id_list and rid not in seen:
			seen.append(rid)
	return seen.size()


static func _count_monsters_in_gy(duel, p: int) -> int:
	var n = 0
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)):
			n += 1
	return n


static func _count_other_monsters_hand_field(duel, p: int, skip_hand_slot: int) -> int:
	var n = CustomDuelOps.count_monsters(duel, p, false)
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if i != skip_hand_slot and CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)):
			n += 1
	return n


static func _armed_cands(duel, p: int) -> Array:
	var lv_of := {2510: 3, 2511: 5, 2512: 7, 2508: 10, 2509: 10}
	var cands: Array = []
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0:
			var rid = CustomDuelOps.raw_id(duel, idx)
			if lv_of.has(rid):
				cands.append({"where": "field", "idx": z, "lv": int(lv_of[rid]), "id": int(rid)})
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var rid2 = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i))
		if lv_of.has(rid2):
			cands.append({"where": "gy", "idx": i, "lv": int(lv_of[rid2]), "id": int(rid2)})
	return cands


static func _armed_feasible(cands: Array, k: int, need: int) -> bool:
	if need == 0:
		return true
	if need < 0 or k >= cands.size():
		return false
	return _armed_feasible(cands, k + 1, need - int(cands[k]["lv"])) or _armed_feasible(cands, k + 1, need)


## Recorre los candidatos: lo forzado se decide solo y solo se pregunta cuando incluir u omitir
## la carta siguen dando una suma de 10. Devuelve true si dejo el coste pagado o una pregunta abierta.
static func _armed_white_ask(duel, p: int, cid: int, loc: int, slot: int, cands: Array, k0: int, total: int, chosen: Array) -> bool:
	var k := k0
	var tot := total
	var sel: Array = chosen.duplicate()
	while k < cands.size():
		var need: int = 10 - tot
		if need == 0:
			break
		var lv: int = int(cands[k]["lv"])
		var can_inc: bool = lv <= need and _armed_feasible(cands, k + 1, need - lv)
		var can_exc: bool = _armed_feasible(cands, k + 1, need)
		if can_inc and not can_exc:
			sel.append(cands[k])
			tot += lv
		elif can_inc and can_exc:
			var c: Dictionary = cands[k]
			var kk: int = k
			var tt: int = tot
			var base_sel: Array = sel.duplicate()
			var nm: String = CustomDuelOps.card_name(duel, int(c["id"]))
			var wh_ar: String = "من الملعب" if str(c["where"]) == "field" else "من المقبرة"
			var wh_es: String = "del campo" if str(c["where"]) == "field" else "del Cementerio"
			var wh_en: String = "from the field" if str(c["where"]) == "field" else "from the Graveyard"
			var text: String = CustomDuelOps.lang_text(
				"انفِ %s (%s، المستوى %d) كجزء من التكلفة؟\nنعم = أنفيها، لا = أتركها." % [nm, wh_ar, lv],
				"¿Desterrar a %s (%s, Nivel %d) como parte del coste?\nSí = desterrarla, No = dejarla." % [nm, wh_es, lv],
				"Banish %s (%s, Level %d) as part of the cost?\nYes = banish it, No = keep it." % [nm, wh_en, lv])
			var yes := func() -> void:
				var s2: Array = base_sel.duplicate()
				s2.append(c)
				if not _armed_white_ask(duel, p, cid, loc, slot, cands, kk + 1, tt + lv, s2):
					_armed_white_finish(duel, p, cid, loc, slot, _find_armed_lv10_combo(duel, p))
			var no := func() -> void:
				if not _armed_white_ask(duel, p, cid, loc, slot, cands, kk + 1, tt, base_sel):
					_armed_white_finish(duel, p, cid, loc, slot, _find_armed_lv10_combo(duel, p))
			return CustomDuelOps.ask_optional(duel, p, text, yes, no)
		k += 1
	if 10 - tot != 0:
		return false
	_armed_white_finish(duel, p, cid, loc, slot, sel)
	return true


static func _armed_white_finish(duel, p: int, cid: int, loc: int, slot: int, combo: Array) -> int:
	if combo.is_empty() or not can_special_summon(duel, p, cid, loc, slot):
		return -1
	var steps: Array = combo.duplicate()
	steps.sort_custom(func(a, b): return (str(a["where"]) == "field" and str(b["where"]) != "field") or (str(a["where"]) == str(b["where"]) and int(a["idx"]) > int(b["idx"])))
	CustomDuelOps.mark_hopt(duel, p, 2509)
	for step in steps:
		if str(step["where"]) == "field":
			CustomDuelOps.banish_zone(duel, p, int(step["idx"]))
		else:
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(step["idx"]))
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
	return z


static func _find_armed_lv10_combo(duel, p: int) -> Array:
	# Armed Dragon monsters on the field and/or in the GY whose total Levels equal 10.
	var lv_of := {2510: 3, 2511: 5, 2512: 7, 2508: 10, 2509: 10}
	var cands: Array = []
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0:
			var rid = CustomDuelOps.raw_id(duel, idx)
			if lv_of.has(rid):
				cands.append({"where": "field", "idx": z, "lv": int(lv_of[rid])})
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var rid2 = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i))
		if lv_of.has(rid2):
			cands.append({"where": "gy", "idx": i, "lv": int(lv_of[rid2])})
	var n := cands.size()
	var best: Array = []
	for mask in range(1, 1 << n):
		var total := 0
		var chosen: Array = []
		for k in n:
			if (mask >> k) & 1:
				total += int(cands[k]["lv"])
				chosen.append(cands[k])
		if total == 10 and (best.is_empty() or chosen.size() < best.size()):
			best = chosen
	# Banish GY cards from the highest index down so earlier indexes stay valid.
	best.sort_custom(func(a, b): return (str(a["where"]) == "field" and str(b["where"]) != "field") or (str(a["where"]) == str(b["where"]) and int(a["idx"]) > int(b["idx"])))
	return best


## Millennium monster in the Continuous Spell zone: Special Summon it and apply its follow-up.
## 2586/2633/2634 (after the cost), 2578/2601 (trigger, no cost).
static func _millennium_st_summon(duel, p: int, cid: int, z: int) -> void:
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	# The card names no position, so the player is asked which one it arrives in (2026-12-24). The summon is
	# deferred until that answer, so every "then, you can ..." clause below runs inside the answer callback.
	CustomDuelOps.summon_position_or_default(duel, p, func(dp: bool) -> void:
		var mz: int = CustomDuelOps.special_summon_from_st(duel, p, z, true, -1, dp)
		if mz < 0:
			return
		_millennium_st_followup(duel, p, cid, mz))


static func _millennium_st_followup(duel, p: int, cid: int, mz: int) -> void:
	if cid == 2578:
		# "then, you can gain LP equal to half the ATK of 1 face-up monster on the field with ATK != 0"
		var fm_run := func() -> void:
			var best: Dictionary = CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_atk(d, pl, zz) != 0, true, true)
			if not best.is_empty():
				CustomDuelOps.heal(duel, p, int(CustomDuelOps.eff_atk(duel, int(best["p"]), int(best["z"])) / 2))
		CustomDuelOps.optional_effect(duel, p, 2578, fm_run)
	elif cid == 2601:
		# "Until the end of this turn, your opponent cannot target your Level 5+ Illusion/Spellcaster monsters with card effects"
		# (applied to the ones on the field now; this game has no separate Illusion type, so Spellcaster)
		var tn: int = CustomDuelOps.turn_number(duel)
		for zz in 5:
			var mi: int = CustomDuelOps.zone_idx(duel, p, zz)
			if mi != 0 and CustomDuelOps.monster_race(duel, mi) == 18 and CustomDuelOps.monster_level(duel, mi) >= 5:
				CustomDuelOps.set_zflag_net(duel, p, zz, "untargetable_until_turn", tn)
	elif cid == 2586:
		# "then, you can add 1 Wedju Temple from your Deck to your hand": optional
		var wj_run := func() -> void:
			var wi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2680)
			if wi >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, wi)
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2680) >= 0:
			CustomDuelOps.optional_effect(duel, p, 2586, wj_run)
	elif cid == 2633:
		# "then you can add 1 \"Millennium\" monster": optional, the player picks the card.
		var sg_flt := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.MILLENNIUM_IDS and CustomDuelOps.is_monster(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx)
		var sg_run := func() -> void:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, sg_flt, true, func(mi: int) -> void:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, mi))
		CustomDuelOps.optional_effect(duel, p, 2633, sg_run)
	elif cid == 2634:
		# "then you can add 1 Millennium Ankh": optional (c01164211 SelectYesNo).
		var sh_run := func() -> void:
			var ai: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2608)
			if ai >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ai)
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2608) >= 0:
			CustomDuelOps.optional_effect(duel, p, 2634, sh_run)


## 2578 / 2601 (c63947968 / c37552929): while this card is a face-up Continuous Spell and the opponent
## activates a card or effect (a new chain link by the other player), its controller may Special Summon it.
## Own once-per-turn (hopt slot 1). Called from CustomCardEffects.on_chain_link_added.
static func on_millennium_chain(duel, last_p: int) -> void:
	var rp: int = 1 - last_p
	# No drain gate: the clause is this card's own effect WHILE IT IS A CONTINUOUS SPELL ("If your opponent activates a
	# card or effect, while this card is a Continuous Spell: You can Special Summon this card"), and 2644 negates the
	# effects of face-up monsters only. The card becomes a monster when the effect resolves, after it has applied
	# (cell: drain_spell_owned_probe arm 7, controls arms 8 and 9).
	if CustomDuelOps.free_monster_zone(duel, rp) < 0:
		return
	for cid in [2578, 2601]:
		for zz in range(5, 10):
			if CustomDuelOps.zone_idx(duel, rp, zz) == 0 or CustomDuelOps.zone_id(duel, rp, zz) != cid or not CustomDuelOps.is_face_up(duel, rp, zz):
				continue
			if not CustomDuelOps.can_hopt(duel, rp, cid, 1):
				continue
			var st_z: int = zz
			var st_cid: int = int(cid)
			CustomDuelOps.optional_effect(duel, rp, st_cid, func() -> void:
				if CustomDuelOps.zone_id(duel, rp, st_z) != st_cid or not CustomDuelOps.can_hopt(duel, rp, st_cid, 1):
					return
				CustomDuelOps.mark_hopt(duel, rp, st_cid, 1)
				_millennium_st_summon(duel, rp, st_cid, st_z))
			break


static func _find_god_slime_tribute(duel, p: int) -> int:
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.monster_race(duel, idx) == 14 and CustomDuelOps.monster_level(duel, idx) == 10 and CustomDuelOps.eff_atk(duel, p, z) == 0:
			return z
	return -1


static func _has_faceup_name(duel, p: int, substr: String) -> bool:
	for z in range(0, 11):
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.name_matches(duel, idx, substr):
			return true
	return false


static func _has_shining_sarc(duel, p: int) -> bool:
	return _has_faceup_name(duel, p, "shining sarcophagus")


static func _has_malefic_on_field(duel) -> bool:
	return CustomDuelOps.has_faceup_id(duel, 0, 2602) or CustomDuelOps.has_faceup_id(duel, 1, 2602)


static func _find_red_eyes_zone(duel, p: int) -> int:
	for rid in CustomDuelOps.NATIVE_RED_EYES:
		var z = CustomDuelOps.find_zone_of_id(duel, p, rid, true)
		if z >= 0:
			return z
	return -1


static func _has_all_zones(duel, p: int, reqs: Array) -> bool:
	for r in reqs:
		if CustomDuelOps.find_zone_of_id(duel, p, int(r), true) < 0:
			return false
	return true


static func _can_summon_wk6(duel, p: int, loc: int, slot: int) -> bool:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		if loc == CustomDuelOps.LOC_GRAVE and i == slot:
			continue
		var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		var rid = CustomDuelOps.raw_id(duel, idx)
		if rid == 2681 or (rid in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_extra_deck_monster(duel, idx)):
			return true
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z):
			var rid = CustomDuelOps.raw_id(duel, idx)
			if rid == 2681 or (rid in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_extra_deck_monster(duel, idx)):
				return true
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if loc == CustomDuelOps.LOC_HAND and i == slot:
			continue
		if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)) == 2681:
			return true
	return false


static func _has_archetype_on_field(duel, p: int, id_list: Array) -> bool:
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.raw_id(duel, idx) in id_list:
			return true
	return false


static func _has_sacred_beast_st_in_deck(duel, p: int, is_sp: bool) -> bool:
	var list = [2548, 2577, 2629] if is_sp else [2553, 2707]
	for sid in list:
		if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, sid) >= 0:
			return true
	return false


static func _has_sacred_beast_monster_in_deck(duel, p: int, except_id: int) -> bool:
	for sid in CustomDuelOps.SACRED_BEAST_IDS:
		if sid != except_id and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, sid) >= 0:
			return true
	return false


static func _find_race_in_pile(duel, p: int, loc: int, race: int, except_id := -1) -> int:
	return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _s): return CustomDuelOps.monster_race(d, idx) == race and CustomDuelOps.raw_id(d, idx) != except_id, true)


static func _find_metal_reflect(duel, p: int) -> int:
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
		var idx = CustomDuelOps.find_pile_index_by_id(duel, p, loc, 2606)
		if idx >= 0:
			return idx
	return -1


static func _find_fusion_spell_in_deck(duel, p: int) -> int:
	var fi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, CustomDuelOps.NATIVE_POLYMERIZATION)
	if fi >= 0:
		return fi
	return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2615)
