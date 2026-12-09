# Lane: Spell cards, second third (2026-12-09)

Scope: every spell card in the game, counted in ascending `internal_id`, second third.

**Enumerated pool.** `common/bin/card_prop.bin` (1115 rows, `type = (prop>>20)&0x1f == 22`) merged with the
883 rows of `assets/cards/extra_cards.json` gives **406 spell cards**. Split into three equal lanes of 135.

**This lane: `internal_id` 1131 - 2846, 135 cards** (indices 135..269 of the sorted 406).

Subtype spread in this lane: 61 Normal, 18 Quick-Play, 15 Equip, 10 Field, 10 Continuous, 1 Ritual.
(Subtype bits in this data: `(prop>>17)&7` -> 0 Normal, 2 Field, 3 Equip, 4 Continuous, 5 Quick-Play, 6 Ritual.)

## Run line (every measurement below)

```
xvfb-run -a Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy \
  --path game res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data \
  --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```

Harness `md5 3f29005bb0963558b7c32c1699f9b813` / 15,614 lines, pack `card_id.bin` md5
`00129527721aa4f71e1d8e5e519029f9`, `display=X11`, `--game=yugi` (Core engine only).

## Result

| verdict | cards |
|---|---|
| WORKS | 20 |
| WORKS (fixed) | 1 |
| WORKS (cost only) | 1 |
| PARTIAL | 1 |
| UNMEASURED | 14 |
| NO CELL | 98 |
| **total** | **135** |

`NO HANDLER` = an extra-pool card (id >= 2500) with no entry in `CustomEffectsSpells.IDS`: the router
skips it, so it resolves as a vanilla Spell. 0 cards in this lane.

## The one defect found and fixed

**2646 Skyscraper 2 - Hero City could not be activated from the hand.** `CustomEffectsSpells.can_activate`
gated the card on its own FACE-UP ignition predicate (a free monster zone and an "Elemental HERO" in the GY
that was destroyed by battle) and applied it to the hand activation too, so with an empty GY the Field Spell
answered `can_activate=false` and could not be played at all.

Fix: the same predicate now carries a location guard (`cid == 2646 and loc != LOC_HAND`), the shape
`CustomCardEffects.can_activate` already uses for 2576/2577/2760.

| tree | cell `sp2_field.json` cell 1 | verdict |
|---|---|---|
| unpatched (`git stash` of the one-line change) | `can_activate: false`, `p0.field.10 == 0` | **RED** |
| with the guard | `p0.field.10 == 2646` | **GREEN** |

The control in the same file (2645 Skyscraper, same family, no hand gate) is GREEN on both trees, so the
route itself is proven and the red belongs to 2646.

## What cannot be measured here, and why

**The 12 original-game Equip Spells in this lane.** Their effect is the native engine's, so the cell has to go
through `st_native hand_activate`. The activation opens the equip-target window as message-id prompt 101 with
an empty literal (the trimmed pack has no `common/db/dlg_eng.json`), the engine answers it, no target is
chosen, and the ATK never moves:

```
!! AUTO-ANSWERED PROMPT ... (dlg): msg 101 literal '' - no declared answer was consumed for this window
ST_EQ eq0=0 link0=0 atk0=800 base0=800
```

`diag_equip` is print-only, and `equip_links` is custom state, so a native equip link has no reader either.
Affected: 1160, 1182, 1313, 1419, 1420, 1422, 1448, 1449, 1450, 1540, 1548, 1550. This is a pack/instrument
gap, not a card verdict, and it is the single biggest hole in the Equip category.

**2752 Magic Reflector** places a counter of kind `reflector`; the harness `pN.counter.Z` reader hardcodes the
`spell` counter kind, so the outcome has no reader. Its activation gate also needs two own face-up Spells
(`count_st(p,true) > 1`), which the first cell got wrong.

**2576 Fallen Paradise**: the two existing cells (`field_2576_2514.json`) both come back UNMEASURED - every
key already holds its value before the act (NO DELTA), so they assert the board they built, not the card.

**2577** `field_2577_send3.json` cell S1 is RED: it sends three cards from hand and expects `p0.grave.has:2521`,
and 2521 is not in the GY afterwards. Not diagnosed in this session (the other two cells of that file are
GREEN, and `field_2577_limit.json` did not get a run).

## Cells added by this lane

| file | cells | state |
|---|---|---|
| `tests/duel_harness/sp2_field.json` | 4 | 4 GREEN with the 2646 fix, cell 1 RED without it |
| `tests/duel_harness/sp2_b2.json` | 8 | 3 GREEN (2697, 2680, 2760), 4 RED native equips (instrument), 2646 RED before the fix |
| `tests/duel_harness/sp2_b3.json` | 10 | 7 GREEN, 3 RED (2810 prompts, 2743/2752 wrong fixture) |
| `tests/duel_harness/sp2_b4.json` | 3 | 2 GREEN, 1 RED on a wrong claim (2743 grave count) |
| `tests/duel_harness/probe_sp2.json` | 8 | 6 GREEN, 2 NO_DECLARED_CLAIM (step-level expect on `diag_equip`, which never runs) |

## Card table

| id | type | name | handler | verdict | existing cells (mentions) | why |
|---|---|---|---|---|---|---|
| 1131 | Continuous | Messenger of Peace | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1157 | Normal | Nobleman of Crossout | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1158 | Normal | Nobleman of Extermination | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1159 | Normal | The Shallow Grave | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1160 | Equip | Premature Burial | native engine | **UNMEASURED** | necrovalley_c3_pb.json | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1161 | Continuous | Inspection | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1162 | Continuous | Prohibition | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1179 | Quick-Play | Sebek's Blessing | native engine | **NO CELL** | qp_draw_window.json | no cell exercises this card yet |
| 1181 | Normal | Riryoku | native engine | **NO CELL** | zz_lv6_riryoku.json | no cell exercises this card yet |
| 1182 | Equip | Sword of Dragon's Soul | native engine | **UNMEASURED** | - | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1183 | Normal | Seal of the Ancients | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1203 | Quick-Play | Graceful Dice | native engine | **NO CELL** | qp_draw_window.json | no cell exercises this card yet |
| 1205 | Normal | Exchange | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1211 | Normal | Thousand Knives | native engine | **NO CELL** | probe_1201_diag.json | no cell exercises this card yet |
| 1212 | Normal | Dark Magic Curtain | native engine | **NO CELL** | mil2608_ankh_keeps_2632.json | no cell exercises this card yet |
| 1213 | Normal | Mystic Box | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1220 | Normal | Soul Exchange | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1221 | Normal | Card Destruction | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1230 | Normal | Nightmare's Steelcage | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1232 | Quick-Play | Multiply | native engine | **NO CELL** | qp_draw_window.json | no cell exercises this card yet |
| 1248 | Normal | Makiu | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1258 | Normal |  | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1311 | Continuous | Burning Land | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1312 | Normal | Cold Wave | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1313 | Equip | Fairy Meteor Crush | native engine | **UNMEASURED** | - | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1314 | Quick-Play | Limiter Removal | native engine | **NO CELL** | nm_limiter.json | no cell exercises this card yet |
| 1315 | Normal | Rain of Mercy | native engine | **NO CELL** | probe_sp2.json | no cell exercises this card yet |
| 1316 | Quick-Play | Monster Recovery | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1318 | Normal | Insect Imitation | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1319 | Normal | Dimensionhole | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1320 | Continuous | Ground Collapse | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1352 | Continuous | Insect Barrier | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1414 | Normal | Chosen One | native engine | **NO CELL** | oc_1414_mon.json,oc_1414_nm.json | no cell exercises this card yet |
| 1416 | Ritual | Curse of the Masked Beast | native engine | **NO CELL** | phoenix_2630.json | no cell exercises this card yet |
| 1417 | Continuous | Mask of Dispel | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1419 | Equip | Mask of the Accursed | native engine | **UNMEASURED** | - | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1420 | Equip | Mask of Brutality | native engine | **UNMEASURED** | sp2_b2.json | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1421 | Normal | Return of the Doomed | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1422 | Equip | Lightning Blade | native engine | **UNMEASURED** | probe_sp2.json,sp2_b2.json,sp2_equip.json | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1426 | Continuous | Jam Breeding Machine | native engine | **NO CELL** | jam.json | no cell exercises this card yet |
| 1427 | Continuous | Infinite Cards | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1429 | Continuous | Card of Safe Return | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1448 | Equip | Scroll of Bewitchment | native engine | **UNMEASURED** | - | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1449 | Equip | United We Stand | native engine | **UNMEASURED** | group_c_recorded.json,sp2_b2.json | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1450 | Equip | Mage Power | native engine | **UNMEASURED** | probe_sp2.json,sp2_b2.json,sp2_equip.json | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1451 | Quick-Play | Offerings to the Doomed | native engine | **NO CELL** | qp_draw_window.json | no cell exercises this card yet |
| 1538 | Continuous | The Dark Door | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1539 | Normal | Spiritualism | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1540 | Equip | Cyclon Laser | native engine | **UNMEASURED** | - | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1541 | Continuous | Spirit Message "I" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1542 | Continuous | Spirit Message "N" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1543 | Continuous | Spirit Message "A" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1544 | Continuous | Spirit Message "L" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1545 | Normal | Bait Doll | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1546 | Quick-Play | De-Fusion | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1547 | Field | Fusion Gate | native engine | **WORKS** | ctl_contact_fusion_pile.json,ctl_contact_fusion_route.json,fgate_menu.json | sp2 probe cell: native hand_activate lands it in the field zone (GREEN) |
| 1548 | Equip | Ekibyo Drakmord | native engine | **UNMEASURED** | - | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1549 | Normal | Miracle Dig | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1550 | Equip | Dragonic Attack | native engine | **UNMEASURED** | - | native Equip target window is a msg-id prompt; trimmed pack has no dialog text, so the harness cannot choose the target and the ATK effect never applies (ST_EQ eq0=0, AUTO-ANSWERED msg 101) |
| 1551 | Normal | Spirit Elimination | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1552 | Continuous | Vengeful Bog Spirit | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1902 | Quick-Play | Scapegoat | native engine | **NO CELL** | - | no cell exercises this card yet |
| 2507 | Normal | Ancient Chant | custom (IDS) | **NO CELL** | fd_optional_batch1.json,fd_optional_batch1_joey.json,lv9.json | no cell exercises this card yet |
| 2517 | Quick-Play | Blaze Cannon | custom (IDS) | **NO CELL** | lv9.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2520 | Quick-Play | Book of Moon | custom (IDS) | **WORKS** | batch_54_p_thundergiant.json,fiend_skull.json,kitab.json | sp2_b3: target flipped face-down, p0.up.0 false (GREEN) |
| 2522 | Normal | Brain Control | custom (IDS) | **NO CELL** | arm_menu_probe.json,batch_54_y_xycannon.json,batch_54_z_cbyte.json | no cell exercises this card yet |
| 2530 | Normal | Contract with Exodia | custom (IDS) | **NO CELL** | des_2770_all.json,hero8_2621_gy.json,hero8_2621_gy_half.json | no cell exercises this card yet |
| 2547 | Normal | Dimension Fusion | custom (IDS) | **WORKS (cost only)** | hero97_ss_hook.json,sp2_b3.json,ss_multi_summon_one_event.json | sp2_b3: LP 8000->6000 (GREEN); the banished monster's return is NOT asserted |
| 2548 | Normal | Dimension Fusion Destruction | custom (IDS) | **NO CELL** | sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2549 | Normal | Boss Evolution | custom (IDS) | **NO CELL** | sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2571 | Quick-Play | Enemy Controller | custom (IDS) | **NO CELL** | hero97_copycat.json,qp7_setup_clear.json,sweep_st_all.json | no cell exercises this card yet |
| 2576 | Field | Fallen Paradise | custom (IDS) | **UNMEASURED** | field_2576_2514.json,field_2576_dh.json,field_2576_ids.json | field_2576_2514.json is UNMEASURED: both cells assert static flags (NO DELTA) |
| 2577 | Field | Fallen Paradise of the Sacred Beasts | custom (IDS) | **PARTIAL** | field_2577_a.json,field_2577_c.json,field_2577_limit.json | field_2577_send3.json: 2 GREEN, 1 RED (p0.grave.has:2521 false); field_2577_limit.json not re-run |
| 2579 | Quick-Play | Fist of Fate | custom (IDS) | **NO CELL** | sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2597 | Continuous | Level Limit - Area B | custom (IDS) | **NO CELL** | sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2598 | Normal | Lightning Vortex | custom (IDS) | **NO CELL** | dark_sanctuary.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2599 | Normal | Magical Mallet | custom (IDS) | **NO CELL** | soul_crossing.json,ss_hand_multi_prompt.json,sweep_st_all.json | no cell exercises this card yet |
| 2604 | Continuous | Marshmallon Glasses | custom (IDS) | **NO CELL** | continuous_spells_5.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2607 | Normal | Metamorphosis | custom (IDS) | **NO CELL** | choice_cases.json,hero_3206_neobubbleman.json,hero_3206_sd_joey.json | no cell exercises this card yet |
| 2608 | Normal | Millennium Ankh | custom (IDS) | **NO CELL** | horus_batch.json,mil2608_ankh_keeps_2632.json,mil2632_deck_search.json | no cell exercises this card yet |
| 2610 | Continuous | Millennium Revelation | custom (IDS) | **NO CELL** | mr2610_gate.json,mr2610_reborn_chain.json,poly_rev.json | no cell exercises this card yet |
| 2615 | Normal | Miracle Fusion | custom (IDS) | **NO CELL** | deck_proof_cells.json,hero3182_miracle_pos.json,sweep_st_all.json | no cell exercises this card yet |
| 2619 | Field | Mound of the Bound Creator | custom (IDS) | **WORKS** | fd_optional_batch1.json,fd_optional_batch1_joey.json,field_2619.json | existing field_2619.json: 6 GREEN (survival, battle burn, destroy-to-search) + 2 UNMEASURED static-flag cells |
| 2622 | Quick-Play | Obliterate!!! Blaze | custom (IDS) | **NO CELL** | fd_optional_batch1.json,fd_optional_batch1_joey.json,sweep_st_all.json | no cell exercises this card yet |
| 2645 | Field | Skyscraper | custom (IDS) | **WORKS** | skyscraper_2645_bonus.json,sp2_field.json,sweep_resume.json | sp2_field: lands in the field zone (GREEN); NOTES 11.12 skyscraper_2645_bonus.json measured the +1000 in damage calc |
| 2646 | Field | Skyscraper 2 - Hero City | custom (IDS) | **WORKS (fixed)** | group_c_2646_skyscraper2.json,probe_e_chunk1.json,probe_hero_ids.json | sp2_field: RED on the unpatched tree (can_activate=false with an empty GY), GREEN with the loc guard in custom_effects_spells.gd |
| 2647 | Normal | Smashing Ground | custom (IDS) | **WORKS** | sp2_b3.json,sweep_st_all.json,sweep_t.json | sp2_b3: opponent's only monster destroyed (GREEN) |
| 2649 | Quick-Play | Soul Crossing | custom (IDS) | **NO CELL** | soul_crossing.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2653 | Quick-Play | The Breaking Ruin Boss | custom (IDS) | **NO CELL** | brg.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2654 | Normal | The Claw of Hermos | custom (IDS) | **NO CELL** | leg7_green_a.json,leg7_green_b.json,leg7_red_before.json | no cell exercises this card yet |
| 2655 | Normal | The Eye of Timaeus | custom (IDS) | **NO CELL** | leg_all.json,leg_joey.json,leg_joey_battle.json | no cell exercises this card yet |
| 2656 | Normal | The Fang of Critias | custom (IDS) | **NO CELL** | leg7_green_a.json,leg7_green_d.json,leg7_green_f.json | no cell exercises this card yet |
| 2659 | Normal | The True Name | custom (IDS) | **NO CELL** | choice_cases.json,kitab_cases.json,kitab_joey.json | no cell exercises this card yet |
| 2666 | Quick-Play | Thunderforce Attack | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2673 | Normal | Toon Table of Contents | custom (IDS) | **NO CELL** | probe_three_families.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2679 | Continuous | Wave-Motion Cannon | custom (IDS) | **NO CELL** | kitab_cells10.json,kitab_cells10c.json,kitab_cells12.json | no cell exercises this card yet |
| 2680 | Field | Wedju Temple | custom (IDS) | **WORKS** | fd_optional_batch1.json,fd_optional_batch1_joey.json,group_c_recorded.json | sp2_b2: lands in the field zone (GREEN) - placement only, the mill effect is not asserted |
| 2695 | Normal | Ookazi | custom (IDS) | **WORKS** | core_regression.json,hero8_2798_2875_window.json,hero8_2798_second_harm.json | probe cell: 800 damage, p1 8000->7200 (GREEN) |
| 2697 | Field | A Legendary Ocean | custom (IDS) | **WORKS** | field_terrain.json,group_a_2697_stats.json,hero19_3209.json | sp2_b2: field zone + WATER 2851 1700->1900 (GREEN, 2 claims) |
| 2698 | Continuous | The A. Forces | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2704 | Normal | Double Snare | custom (IDS) | **NO CELL** | choice_cases.json,choice_controls.json,gryphons_feather_duster_3118.json | no cell exercises this card yet |
| 2716 | Normal | After the Struggle | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2717 | Quick-Play | Super Rejuvenation | custom (IDS) | **NO CELL** | qp7_setup_clear.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2719 | Normal | A Wingbeat of Giant Dragon | custom (IDS) | **WORKS** | sp2_b4.json,sweep_resume.json,sweep_st_all.json | sp2_b4: Blue-Eyes returned to hand + opponent's S/T destroyed (GREEN, 2 claims) |
| 2722 | Normal | Creature Swap | custom (IDS) | **WORKS** | sp2_b3.json,sweep_resume.json,sweep_st_all.json | sp2_b3: control swap (GREEN, 2 claims) |
| 2725 | Normal | Reinforcement of the Army | custom (IDS) | **WORKS** | probe_three_families.json,rota2725_deck_search.json,sp2_b3.json | sp2_b3: lvl4 Warrior from deck to hand (GREEN) |
| 2726 | Continuous | Second Coin Toss | custom (IDS) | **NO CELL** | hero8_2726_stage1.json,hero8_2726_stage2.json,hero8_2726_stage3.json | no cell exercises this card yet |
| 2727 | Normal | Fengsheng Mirror | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2729 | Equip | Fusion Sword Murasame Blade | custom (IDS) | **WORKS** | flip_3059.json,hero97_copycat.json,probe_sp2.json | probe cell: equip link 2729 -> z0 (GREEN, 2 claims) |
| 2736 | Normal | The Puppet Magic of Dark Ruler | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2743 | Quick-Play | Emergency Provisions | custom (IDS) | **WORKS** | sp2_b3.json,sp2_b4.json,sweep_resume.json | sp2_b4: +1000 LP with two own face-up Spells (GREEN on LP); the cell's grave.count claim was wrong (2, not 1) |
| 2748 | Normal | Dragon's Gunfire | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2752 | Normal | Magic Reflector | custom (IDS) | **UNMEASURED** | sp2_b3.json,sweep_resume.json,sweep_st_all.json | can_activate needs two own face-up Spells; the counter it places is kind 'reflector' and the harness counter reader only reads 'spell' - no reader exists for the outcome |
| 2753 | Continuous | Convulsion of Nature | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2755 | Equip | Smoke Grenade of the Thief | custom (IDS) | **WORKS** | sp2_field.json,sweep_2754.json,sweep_resume.json | sp2_field: equip link 2755 -> z0 (GREEN) |
| 2756 | Equip | Heart of Clear Water | custom (IDS) | **WORKS** | sp2_field.json,sweep_2754.json,sweep_resume.json | sp2_field: equip link 2756 -> z0 on an 800 ATK monster (GREEN) |
| 2760 | Field | Array of Revealing Light | custom (IDS) | **WORKS** | group_c_recorded.json,probe_sp2.json,sp2_b2.json | sp2_b2: lands in the field zone (GREEN); the Type-declare window was auto-answered by the engine |
| 2775 | Normal | Stamping Destruction | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2784 | Continuous | Spring of Rebirth | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2786 | Normal | The Warrior Returning Alive | custom (IDS) | **WORKS** | sp2_b3.json,sweep_2754.json,sweep_resume.json | sp2_b3: Warrior 2555 GY->hand (GREEN, 2 claims) |
| 2788 | Continuous | Spiritual Energy Settle Machine | custom (IDS) | **NO CELL** | continuous_spells_5.json,sweep_2754.json,sweep_resume.json | no cell exercises this card yet |
| 2789 | Normal | The Secret of the Bandit | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2793 | Normal | Book of Life | custom (IDS) | **NO CELL** | kitab.json,kitab_cases.json,kitab_family_spells.json | no cell exercises this card yet |
| 2804 | Continuous | Call of the Mummy | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2806 | Normal | Reversal Quiz | custom (IDS) | **NO CELL** | dh.json,sweep_2754.json,sweep_resume.json | no cell exercises this card yet |
| 2807 | Continuous | Banner of Courage | custom (IDS) | **NO CELL** | banner2807.json,sweep_2754.json,sweep_resume.json | no cell exercises this card yet |
| 2808 | Normal | Hieroglyph Lithograph | custom (IDS) | **WORKS** | sp2_b3.json,sweep_2754.json,sweep_resume.json | sp2_b3: LP 8000->7000 (GREEN) |
| 2809 | Normal | Different Dimension Capsule | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2810 | Continuous | Card Shuffle | custom (IDS) | **WORKS** | sp2_b3.json,sp2_b4.json,sweep_2754.json | sp2_b4: LP 8000->7700 with both shuffle prompts answered (GREEN) |
| 2830 | Normal | Book of Taiyou | custom (IDS) | **NO CELL** | bdf_toon_five_presence.json,kitab.json,kitab_cases.json | no cell exercises this card yet |
| 2831 | Normal | Question | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2834 | Normal | Timidity | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2838 | Continuous | Mirage of Nightmare | custom (IDS) | **NO CELL** | continuous_spells_5.json,sweep_2754.json,sweep_resume.json | no cell exercises this card yet |
| 2845 | Continuous | Dark Snake Syndrome | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2846 | Field | Necrovalley | custom (IDS) | **WORKS** | field_terrain.json,group_c_2846_necrovalley_stats.json,necrovalley_2846.json | sp2 probe cell: activate lands it in the field zone (GREEN); existing field_terrain.json asserts terrain 6 |

## Open

1. 98 cards in this lane have no cell at all. The cheapest next block is the 61 Normal spells (most are one
   LP/destroy/draw assertion) and the 18 Quick-Play spells.
2. The native-equip instrument gap blocks the whole original-game Equip category, in every lane, not just this one.
3. 2577 S1 needs a diagnosis; 2576 needs cells with a real delta.

## Update: same session, after the follow-up (supersedes the rows above)

**Counts now: 32 WORKS, 1 of them a card fixed (2646), 13 UNMEASURED, 90 NO CELL.**

Seven more cards measured green in `sp2_b5.json` (7 cells, EXIT 0):

| id | card | claim that passed |
|---|---|---|
| 2598 | Lightning Vortex | discard 2521, the opponent's face-up monster is destroyed |
| 2748 | Dragon's Gunfire | with a Dragon, the 800-damage option (p1 8000->7200) |
| 2775 | Stamping Destruction | opponent's S/T destroyed and 500 damage (2 claims) |
| 2522 | Brain Control | pay 800, the opponent's monster changes side (2 claims) |
| 2653 | The Breaking Ruin Boss | Obelisk 2500 Special Summoned from the hand |
| 2597 | Level Limit - Area B | the Level 8 monster is changed to Defense Position |
| 2698 | The A. Forces | two Warriors -> +400 ATK on the first (1400) |

**2576 Fallen Paradise is WORKS, not unmeasured.** `sp2_f2576.json` replaces the two static-flag cells with a
mutation pair through the opponent's Dark Hole (335, native activation from p1's hand):

| cell | board | verdict |
|---|---|---|
| with 2576 face-up in the field zone | Hamon 2589 survives, the non-named 37 dies | **GREEN** (3 claims) |
| the same board without 2576 | Hamon dies | **GREEN** (1 claim) |

**2577 is WORKS and both reds were the cell's claim, not the card.** The "Choose the type" window picks Spell,
so the send-3 takes the 2522s in hand and 2521 stays; `field_2577_send3.json` S1 and S2 both claimed
`p0.grave.has:2521`. Corrected to `:2522` with a note in each cell, and the file is now 3/3 GREEN (S1 also
shows Raviel 2624 on the field, so the send-3 and the Special Summon both happened).

**The equip gap is not a pack trim.** The pack these runs used IS the 307 MB README pack, and it contains
`common/db/dlg_eng.json` (4315 entries); prompt 101 there reads "Designate the monster that you wish to equip."
The empty literal is the harness: `duel_harness.gd:10206` prints the prompt record's own `text`, and
`autoload/assets.gd:303` loads dialog text through `read_json("common/db/dlg_%s.json")`, which resolves under
the project (`res://`) and not under `--data`. The repo has no `data/` dir, so the harness's dialog table is
empty while the shipped pack has the strings. No card is broken by this; the 12 native Equip Spells stay
UNMEASURED because the harness cannot name a monster for prompt 101, which is an instrument need (routed to
main, since this lane does not edit `duel_harness.gd`).

**2752 Magic Reflector** stays UNMEASURED for the reader reason: it places a counter of kind `reflector` and
`pN.counter.Z` only reads kind `spell`. The instrument need is `pN.counter.Z.<kind>` (or a `reflector` kind);
the cell would then assert `p0.counter.5.reflector == 1` after targeting the face-up Spell at z6.

## Update 2: the designate window is the real blocker (not just equips)

**Counts now: 36 WORKS, 19 UNMEASURED, 80 NO CELL of 135.**

Five more green in `sp2_b6.json` (3) and `sp2_b7.json` (0 new, see below): 1159 The Shallow Grave (each player
Special Summons from their own GY), 1221 Card Destruction (the hand is discarded and 2521 reaches the GY),
2571 Enemy Controller (the opponent's monster is changed to Defense Position), 1549 Miracle Dig, 1902 Scapegoat.

Two of those first came back RED because MY expectation was wrong, and the effect had worked:

- **1549 Miracle Dig**: I claimed `p0.grave.count == 3`; the run printed 4. Three monsters came back from the
  banished pile and the Spell itself went to the GY, which is 4. The card is fine; the claim forgot the card.
- **1902 Scapegoat**: I claimed the Sheep Token is 1921; the board showed 1922 in all four monster zones. The
  token id was the cell's error (1921 and 1922 are the two token rows the fixtures already use). Four tokens,
  card fine.

### One root cause behind every native "designate a card" card

`sp2_b6.json` and `sp2_b7.json` show the same failure shape on six different original-game cards, and it is the
same shape the 12 native Equip Spells showed:

| card | what it needs to designate | prompt the engine opens | result |
|---|---|---|---|
| 1422/1420/1450/1449/1182 (equips) | a monster | msg 101 | no link, `ST_EQ eq0=0`, ATK flat |
| 1451 Offerings to the Doomed | a face-up monster | msg 123 | nothing destroyed |
| 1319 Dimensionhole | your monster | msg 126 | monster stayed on the field |
| 1213 Mystic Box | one monster each side | msg 148 | nothing moved |
| 1316 Monster Recovery | your monster | msg 125 | monster stayed on the field |
| 1539 Spiritualism | the opponent's S/T | msg 166 | S/T stayed in the zone |

Every one of those windows opens as a dialog record with no text (`literal ''`) and the ENGINE answers it, so no
target is ever chosen and the card's resolution stops at its first step. The prompt ids are real messages that
exist in the shipped pack (`common/db/dlg_eng.json` has 4315 entries; 101 is "Designate the monster that you wish
to equip"), so this is not missing game data and not a broken card: it is the harness having no way to name a
zone for a designate window. It blocks the whole class, in every lane, not only this one.

**I also tried the route the spells-1 lane reports as working** (`st_650_pair.json`: set from hand, `next_turn`
n:2, then `activate` on zone 5 with `pick_loc 0, pick_i 0`, in `sp2_equip2.json`, 6 cells). It did not reproduce
on this tree and this pack: all five equips came back `ST_EQ eq0=0 link0=0 atk0=800` with msg 101 still open, and
the control cell ended with the dialog still open (UNMEASURED, "the engine asked and nobody answered"). So the
working route in that file does not transfer to an Equip Spell here; 650 is a Trap that equips, and its
activation path is not the same one. The 12 native Equip Spells stay UNMEASURED until the designate pick exists.

### Labelled UNMEASURED, not FAILS

- 1160, 1182, 1313, 1419, 1420, 1422, 1448, 1449, 1450, 1540, 1548, 1550: native Equip Spells, designate window.
- 1319, 1451, 1213, 1316, 1539: designate window (each with the prompt id above).
- 2752 Magic Reflector: the counter reader cannot see kind `reflector`.
- 1230 Nightmare's Steelcage: `p0.canatk.0` still reads true after the card is activated and two opponent turns
  pass, and the card opens no prompt, so this is not the designate class. The restriction is the native engine's
  and I did not find its flag in the custom code; the cell cannot yet tell "not implemented" from "the reader
  does not see it". Not called a defect, and not called a pass.

## Update 3: cheap pile and LP movers, and why an attack-restriction cell cannot be read here

**Counts now: 40 WORKS, 20 UNMEASURED, 75 NO CELL of 135.**

Four more green in `sp2_b8.json`: 1183 Seal of the Ancients (pays its 1000 LP), 2507 Ancient Chant (Ra 2501 from
the deck to the hand), 2806 Reversal Quiz (hand and field both emptied into the GY, 2 claims), 2809 Different
Dimension Capsule (a card leaves the deck into the face-down banished pile).

**1552 Vengeful Bog Spirit is UNMEASURED, not a FAIL, and so is 1230 Nightmare's Steelcage.** Both are
original-game attack restrictions, and `pN.canatk` reads `CustomCardEffects.can_attack` - the CUSTOM predicate.
A native card under 2500 that is not one of the five `NATIVE_OVERRIDES` (1532, 489, 540, 1048, 1521) has no
custom handler, so whatever the native engine does about the attack never reaches that reader. A code read
confirms there is no reference to card 1230 anywhere in `duel/core/*.gd`, while the custom predicate does carry
clauses for cards it implements (2760 Array of Revealing Light, 2666 Thunderforce Attack, 3135 Inferno Fire
Blast, 2977 Diffusion Wave-Motion). So the cell cannot tell "the engine does not restrict this" from "the reader
cannot see the engine's restriction", and both stay UNMEASURED with that reason. The same applies to 1131
Messenger of Peace, 1352 Insect Barrier and 1538 The Dark Door, which is why none of them got a cell.

The rule this lane now applies: for an original-game card, only assert what a reader can actually see
(`pN.lp`, the piles, `pN.field.Z`, `pN.up.Z`, `pN.atkpos.Z`, `pN.atk.Z`). A custom-only predicate like
`pN.canatk` is a claim about the port's own rules, not about the native engine, and reading a native card's
attack restriction through it would have produced a false RED.
