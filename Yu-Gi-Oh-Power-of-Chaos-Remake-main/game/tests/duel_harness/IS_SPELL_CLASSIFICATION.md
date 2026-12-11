# The 61 is_spell call sites: what each one asks (re-derived 2026-12-11 15:54)

THIS FILE EXISTS BECAUSE THE FIRST VERSION OF THIS CLASSIFICATION DIED WITH A CONTEXT BOUNDARY. It is written down
in the tree so it cannot happen again.

THE RULE: `CustomDuelOps.is_spell` is a ROW test (ctype == 0x16). A card sitting in a Spell/Trap ZONE is not a row,
so a Crystal Beast placed face-up there as a Continuous Spell answers FALSE to every call site that reads a zone
unless that site ORs in `CustomDuelOps.is_continuous_spell_in_st`. That is the whole defect class.

GROUP A - PRINTED TYPE. A card in a pile (hand, Deck, GY, banished) or an equip link. A pile card is not in a zone,
so the printed ctype is the truth and a Crystal Beast changes nothing here. NO WORK.
GROUP B - ZONE QUESTIONS. The card is sitting in a Spell/Trap zone and the clause asks whether it is a Spell.
These are the only sites a Crystal Beast as a Continuous Spell can change. ALL THREE ARE ALREADY TAUGHT (each ORs
in is_continuous_spell_in_st) and measured through 3641 / zz_crystal_readers.json. NO OUTSTANDING WORK.
GROUP C - TYPE LABELS AND WEIGHTS. Deciding a card's type for a counter index, a guess or a display, from a HAND
or FIELD index rather than a zone-vs-pile question. No card clause turns on them. NO WORK.

VERDICT (Main's question - does the bucket have a card whose clause can be measured, or is it a code shape?):
only Group B has cards, and it is complete. There is no fourth bucket: a grep for zone-based type tests that BYPASS
is_spell (`ctype(duel, zone_idx(...))`) returns exactly ONE site, custom_effects_monsters_2.gd:635, and it asks
== 15, a monster type, not a Spell.

## Reconciling the number
`grep -rn "is_spell(" duel/core/*.gd` returns 62 lines. Four are not call sites: the definition in
custom_duel_ops.gd, the one-line helper in custom_card_effects.gd, and two comment lines that mention the name.
That leaves 58 real call sites, which is what this table classifies. If a future grep returns more than 58, a new
site was added and it belongs in this table before it belongs in a card.

## The table


| file:line | function | group | the call |
|---|---|---|---|
| `custom_card_effects.gd:41` | ritual_offer_refused | **A** | `if idx <= 0 or not CustomDuelOps.is_spell(duel, idx):` |
| `custom_duel_ops.gd:1382` | is_change_quickplay_idx | **A** | `if not is_spell(duel, idx):` |
| `custom_duel_ops.gd:4756` | equip_from_monster_zone | **A** | `state(duel)["equip_links"]["%d:%d" % [p, eq_z]] = {"target_p": p, "target_z": tgt_z, "card_id": cid, "equip_sp` |
| `custom_duel_ops.gd:4787` | equip_spell_blocked | **A** | `if card_idx == 0 or not is_spell(duel, card_idx):` |
| `custom_duel_ops.gd:5083` | link_equip | **A** | `var is_equip_spell := is_spell(duel, zone_idx(duel, eq_p, eq_z))` |
| `custom_duel_ops.gd:6381` | _net_rep_apply | **A** | `st["equip_links"]["%d:%d" % [fp, floc]] = {"target_p": tp, "target_z": tz9, "card_id": cid, "equip_spell": is_` |
| `custom_duel_ops.gd:7391` | choose_pile_card | **A** | `var s = base_atk(duel, idx) + monster_level(duel, idx) * 50 + (500 if is_spell(duel, idx) else 300)` |
| `custom_effects_monsters_1.gd:851` | can_activate | **A** | `return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2537, z) and CustomDuelOps.ch` |
| `custom_effects_monsters_1.gd:1137` | resolve | **A** | `sb_flt = func(d, idx, _s): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.raw_id(d, idx) in [2548, 25` |
| `custom_effects_monsters_1.gd:2046` | on_summon_or_flip | **A** | `if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_GRAVE, gi)):` |
| `custom_effects_monsters_1.gd:2079` | on_summon_or_flip | **A** | `return (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)) and nm.find("cyber") >= 0` |
| `custom_effects_monsters_1.gd:2537` | on_battle_damage | **A** | `1: return CustomDuelOps.is_spell(d, idx)` |
| `custom_effects_monsters_1.gd:2539` | on_battle_damage | **A** | `return CustomDuelOps.is_trap(d, idx) or CustomDuelOps.is_spell(d, idx)` |
| `custom_effects_monsters_1.gd:3017` | on_end_phase | **A** | `if not CustomDuelOps.ask_pile_card(duel, pl, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.i` |
| `custom_effects_monsters_1.gd:3018` | on_end_phase | **A** | `CustomDuelOps.choose_pile_then(duel, pl, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_sp` |
| `custom_effects_monsters_1.gd:3323` | modify_continuous | **A** | `if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, i)):` |
| `custom_effects_monsters_2.gd:673` | _copycat_has_equip | **A** | `if idx != 0 and CustomDuelOps.is_spell(duel, idx) and CustomDuelOps.csub(duel, idx) == 3:` |
| `custom_effects_monsters_2.gd:677` | _copycat_has_equip | **A** | `if CustomDuelOps.is_spell(duel, gidx) and CustomDuelOps.csub(duel, gidx) == 3:` |
| `custom_effects_monsters_2.gd:2704` | on_summon_or_flip | **A** | `if not (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)):` |
| `custom_effects_monsters_2.gd:2764` | on_summon_or_flip | **A** | `if nei != 0 and not CustomDuelOps.is_spell(duel, nei) and not CustomDuelOps.is_trap(duel, nei):` |
| `custom_effects_monsters_2.gd:3080` | on_summon_or_flip | **A** | `return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 2` |
| `custom_effects_monsters_2.gd:3208` | on_summon_or_flip | **A** | `if CustomDuelOps.is_spell(duel, idx) or CustomDuelOps.is_trap(duel, idx):` |
| `custom_effects_monsters_2.gd:3283` | on_summon_or_flip | **A** | `CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.is_spel` |
| `custom_effects_monsters_2.gd:3288` | on_summon_or_flip | **A** | `var el_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) ` |
| `custom_effects_monsters_2.gd:3366` | on_summon_or_flip | **A** | `var ch_pred := func(d, idx, _s): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 3` |
| `custom_effects_monsters_2.gd:3457` | on_attack_declare | **B** | `if CustomDuelOps.is_face_up(duel, def_p, cel_z) and (CustomDuelOps.is_spell(duel, CustomDuelOps.zone_idx(duel,` |
| `custom_effects_monsters_2.gd:3466` | on_attack_declare | **B** | `CustomDuelOps.choose_zone_then(duel, atk_p, func(d, pl, zz, idx): return pl == def_p and zz >= 5 and zz < 10 a` |
| `custom_effects_monsters_2.gd:3744` | on_battle_damage | **A** | `var si = CustomDuelOps.choose_pile_card(duel, opp_p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDu` |
| `custom_effects_monsters_2.gd:4251` | _sy_add_or_set | **A** | `return rid in YUBEL_MENTIONING_ST and (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx))` |
| `custom_effects_monsters_2.gd:4678` | on_destroyed | **A** | `CustomDuelOps.pick_pile_then(duel, opp, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_` |
| `custom_effects_monsters_2.gd:5872` | _is_normal_spell_row | **A** | `if not CustomDuelOps.is_spell(duel, idx):` |
| `custom_effects_monsters_2.gd:6067` | _is_continuous_spell_row | **A** | `if not CustomDuelOps.is_spell(duel, idx):` |
| `custom_effects_spells.gd:164` | _red_eyes_insight_target | **A** | `return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return (CustomDuelOps` |
| `custom_effects_spells.gd:941` | can_activate | **A** | `return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.` |
| `custom_effects_spells.gd:1039` | can_activate | **A** | `return not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps` |
| `custom_effects_spells.gd:1505` | resolve | **A** | `var ri_sflt := func(d, idx, _i): return (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)) and ` |
| `custom_effects_spells.gd:1664` | resolve | **C** | `var ht: int = 0 if CustomDuelOps.is_monster(duel, hidx) else (1 if CustomDuelOps.is_spell(duel, hidx) else 2)` |
| `custom_effects_spells.gd:1677` | resolve | **C** | `var ft: int = 0 if CustomDuelOps.is_monster(duel, fidx) else (1 if CustomDuelOps.is_spell(duel, fidx) else 2)` |
| `custom_effects_spells.gd:2202` | resolve | **B** | `CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == p and zz >= 5 and zz != z and Custo` |
| `custom_effects_spells.gd:2269` | resolve | **C** | `var actual: int = 0 if CustomDuelOps.is_monster(duel, idx) else (1 if CustomDuelOps.is_spell(duel, idx) else 2` |
| `custom_effects_spells.gd:2359` | resolve | **A** | `CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_spel` |
| `custom_effects_spells.gd:2464` | resolve | **A** | `var ds_spells: Array = CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): ` |
| `custom_effects_spells.gd:2469` | resolve | **A** | `var ds_gy: Array = CustomDuelOps.matching_pile_indices(duel, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): r` |
| `custom_effects_spells.gd:2659` | resolve | **A** | `CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _i): return CustomDuelOps.is_spe` |
| `custom_effects_spells.gd:2693` | resolve | **A** | `var sr_hflt := func(d, idx, i) -> bool: return i != sr_hand and CustomDuelOps.is_spell(d, idx)` |
| `custom_effects_spells.gd:2709` | resolve | **A** | `var sr_gflt := func(d, idx, i) -> bool: return i != sr_gy and CustomDuelOps.is_spell(d, idx)` |
| `custom_effects_spells.gd:2974` | send3_available | **C** | `n[0 if CustomDuelOps.is_monster(duel, hidx) else (1 if CustomDuelOps.is_spell(duel, hidx) else 2)] += 1` |
| `custom_effects_spells.gd:2981` | send3_available | **C** | `n[0 if CustomDuelOps.is_monster(duel, fidx) else (1 if CustomDuelOps.is_spell(duel, fidx) else 2)] += 1` |
| `custom_effects_spells.gd:3058` | _find_spell_in_pile | **A** | `return CustomDuelOps.choose_pile_card(duel, p, loc, func(d, idx, _i): return CustomDuelOps.is_spell(d, idx))` |
| `custom_effects_spells.gd:3064` | _count_spells_in_pile | **A** | `if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, p, loc, i)):` |
| `custom_effects_traps.gd:148` | _wj_spell_in_hand | **A** | `if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)):` |
| `custom_effects_traps.gd:486` | resolve | **A** | `CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _s): return CustomDuelOps.is_spel` |
| `custom_effects_traps.gd:1143` | resolve | **A** | `var hs_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_spell(d, idx)` |
| `custom_effects_traps.gd:1215` | resolve | **A** | `var ss_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_spell(d, idx)` |
| `custom_effects_traps.gd:1390` | resolve | **A** | `CustomDuelOps.choose_pile_then(duel, opp, CustomDuelOps.LOC_DECK, func(d, idx, _i): return CustomDuelOps.is_sp` |
| `custom_effects_traps.gd:1531` | on_standby_tick | **C** | `var actual = 1 if CustomDuelOps.is_spell(duel, idx) else (2 if CustomDuelOps.is_trap(duel, idx) else 0)` |
| `custom_effects_traps.gd:1762` | _count_pile_spells | **A** | `if CustomDuelOps.is_spell(duel, CustomDuelOps.pile_idx(duel, p, loc, i)):` |
| `custom_legendary.gd:408` | on_targeted_for_attack | **A** | `return CustomDuelOps.is_spell(d, idx) if want_spell else CustomDuelOps.is_trap(d, idx)` |

## Counts: A=49, B=3, C=6, TOTAL=58
