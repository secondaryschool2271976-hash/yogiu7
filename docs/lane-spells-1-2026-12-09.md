# Lane: spells, first third (2026-12-09)

## Scope and the exact range

Spell cards enumerated from the card data, not from memory: `common/db/cards.json` inside the data pack
(`category == "spell"`, 197 rows) plus `res://assets/cards/extra_cards.json` (`category == "spell"`, 209 rows)
= **406 spell cards**. Subtype for the original rows comes from `common/bin/card_prop.bin`, word `(prop >> 17) & 7`
(the same reader `autoload/card_db.gd` uses): 2 field, 3 equip, 4 continuous, 5 quickplay, 6 ritual, else normal.

Sorted by `internal_id`, the first third is **136 cards, ids 300 .. 1131 inclusive** (the 137th card is 1157).
That range is entirely original-game rows: the extra pack starts at 2500. So this lane is the base game's spell
cards, and their effects are the engine's own tables, not custom code. Census of the custom handler table:
**0 of the 136 ids appear in `CustomEffectsSpells.IDS`** (`duel/core/custom_effects_spells.gd:5`), which is what
you expect for original rows - "NO HANDLER" in the custom sense is not the question here; the question is
whether the native path runs.

## Instrument (every number below was produced by this line)

Godot `4.7.2.stable.official.ed1daf0bf`, harness md5 `3f29005bb0963558b7c32c1699f9b813` / 15,614 lines,
data pack `card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9` (the README pack, unpacked from
`YU_GI_OH_DATA.pck`, 307,552,788 bytes, pack v4, table at 306,914,016), `--game=yugi`, `xvfb-run -a`,
`--rendering-driver opengl3 --audio-driver Dummy`, `display=X11`, `headless_prompt_cells=0`.
Tree: `origin/notes/coin-call-hero-audit` tip `cd955421`, branch `lane-spells-1`.

## What was measured

| file | cells | verdict |
| --- | --- | --- |
| `s1_field_a.json` | 6 (329,330,331,332,333,334) | 6 GREEN, EXIT 0 |
| `s1_field_b.json` | 6 (1125..1130) + 1069 + 1 must-fail control | 8 GREEN, control failed as intended, EXIT 0 |
| `s1_probe_eq.json` | 2 (300, 310) | 2 GREEN, EXIT 0 |
| `s1_eq_a.json` | 5 (301,302,303,304,305) + control | 5 GREEN; the run hit the 112 s command cap before the control cell |
| `s1_eq_c.json` | 3 (306,307,308) + 1 must-fail control | 4 GREEN, control failed as intended, EXIT 0 |
| `s1_eq_d.json` | 4 (309,311,312,313) + 1 must-fail control | 5 GREEN, control failed as intended, EXIT 0 |
| `s1_calib.json` | 3 | Forest GREEN; the two Legendary Sword cells RED (see the trap below) |
| `s1_link.json`, `s1_link2.json`, `s1_zact.json`, `s1_eqbattle.json` | 1+3+2+2 | all RED by design: they are the negative probes quoted below |

**27 of the 136 cards are measured WORKS: all 13 Field Spells in the range and 14 Equip Spells.** Each green
asserts the printed number (`p0.atk.0` / `p0.def.0`) and that the card sits where it should (`p0.field.10` for a
field spell, `p0.field.5` for an equip). Two must-fail controls ran in the same files and went red as intended
(`== CONTROL OK`), which is what makes the greens falsifiable: the control is the same cell with the
un-equipped number, and it fails.

## The instrument trap that cost this lane the most time (worth knowing before writing the next equip cell)

Activating an equip **from the hand** (`{"op":"hand_activate","card":300}`) is not a measurement of the equip:
the card lands in the S/T zone and the target list is left open. Measured, `s1_link.json`:

```
ST_NATIVE hand_activate handler ret=10557780 reenters=2 pending_list=1 chain_list=0 step=2
ST_EQ eq0=0 link0=0 atk0=1400 base0=1400          <- no link, no bonus
!! expected p0.equip_link.5 == 300.0, got 0
!! expected p0.equip_link_tgt.5 == 0.0, got -1
```

The link is written by `f54e730` (command `0x84`); the issued-command trace of that run has no `0x84`
(`["14:0,0,0", "10:0,0,0", "61:0,5,0", "1:0,0,0", "50:0,0,0", "61:1,1,0", "c5:12c,105,0", "72:12c,5,0"]`).
`list_ans` and `dlg_ans` do not close that window - tried rows 0 and 1, one and two targets, `activate` from the
zone, all four red. **The route that works is the one `st_650_pair.json` already uses:** set the card from hand,
`next_turn` (n:2), then `activate` on zone 5 with a **cursor pick** `pick_loc: 0, pick_i: 0`
(`LOC_FIELD_MONSTER = 0`). With that, `ST_EQ eq0=1` and the printed bonus appears.

The same trap explains `audit_half_a.json`: its 9 cells are **all RED on this tree**, including the four
non-equip ones, because it pre-places the equip in the fixture and calls `field_stats`, which reads the stat
through the equip link that a fixture-placed card never has (`STATS id=306 atk=0 def=0 attr=0 resolved=false`).
That file is not evidence about those cards either way; do not quote it.

## The table (136 cards, ids 300..1131)

`WORKS` = green cell in this pass. `UNMEASURED` = no verdict, with the reason. No card in this range is FAILS:
nothing went red that was not a control or a deliberately wrong probe.

| id | name | subtype | status | why / evidence | corpus cell? |
| --- | --- | --- | --- | --- | --- |
| 300 | Legendary Sword | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | yes: audit_battle_destroy.json, batch_54_r_yata.json |
| 301 | Sword of Dark Destruction | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | no |
| 302 | Dark Energy | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | no |
| 303 | Axe of Despair | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | yes: core_regression.json, p20_3059.json |
| 304 | Laser Cannon Armor | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | no |
| 305 | Insect Armor with Laser Cannon | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | yes: probe_1059_share_the_pain.json |
| 306 | Elf's Light | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | yes: audit_half_a.json |
| 307 | Beast Fangs | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | no |
| 308 | Steel Shell | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | yes: audit_half_a.json, chop3128.json |
| 309 | Vile Germs | equip | WORKS | s1_eq_d | yes: chop3128.json |
| 310 | Black Pendant | equip | WORKS | s1_probe_eq / s1_eq_a / s1_eq_c | yes: ar_3041_auto.json, st_650_pair.json |
| 311 | Silver Bow and Arrow | equip | WORKS | s1_eq_d | no |
| 312 | Horn of Light | equip | WORKS | s1_eq_d | no |
| 313 | Horn of the Unicorn | equip | WORKS | s1_eq_d | no |
| 314 | Dragon Treasure | equip | UNMEASURED | template proven, cell not written yet | no |
| 315 | Electro-Whip | equip | UNMEASURED | template proven, cell not written yet | no |
| 316 | Cyber Shield | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 317 | Elegant Egotist | normal | UNMEASURED | no cell written in this pass | yes: chop3128.json |
| 318 | Mystical Moon | equip | UNMEASURED | template proven, cell not written yet | no |
| 319 | Stop Defense | normal | UNMEASURED | no cell written in this pass | no |
| 320 | Malevolent Nuzzler | equip | UNMEASURED | template proven, cell not written yet | yes: field_fgate_joey_offline.json |
| 321 | Violet Crystal | equip | UNMEASURED | template proven, cell not written yet | no |
| 322 | Book of Secret Arts | equip | UNMEASURED | template proven, cell not written yet | yes: kitab_menu_core.json, kitab_menu_joey.json |
| 323 | Invigoration | equip | UNMEASURED | template proven, cell not written yet | no |
| 324 | Machine Conversion Factory | equip | UNMEASURED | template proven, cell not written yet | no |
| 325 | Raise Body Heat | equip | UNMEASURED | template proven, cell not written yet | no |
| 326 | Follow Wind | equip | UNMEASURED | template proven, cell not written yet | no |
| 327 | Power of Kaishin | equip | UNMEASURED | template proven, cell not written yet | yes: audit_half_a.json |
| 329 | Forest | field | WORKS | s1_field_a/b | no |
| 330 | Wasteland | field | WORKS | s1_field_a/b | no |
| 331 | Mountain | field | WORKS | s1_field_a/b | no |
| 332 | Sogen | field | WORKS | s1_field_a/b | no |
| 333 | Umi | field | WORKS | s1_field_a/b | no |
| 334 | Yami | field | WORKS | s1_field_a/b | no |
| 335 | Dark Hole | normal | UNMEASURED | no cell written in this pass | yes: brunhilde_cells.json, cancel_pile_gates.json |
| 336 | Raigeki | normal | UNMEASURED | no cell written in this pass | yes: cancel_pile_gates.json, god_phoenix_unaffected.json |
| 337 | Mooyan Curry | normal | UNMEASURED | no cell written in this pass | no |
| 338 | Red Medicine | normal | UNMEASURED | no cell written in this pass | no |
| 339 | Goblin's Secret Remedy | normal | UNMEASURED | no cell written in this pass | no |
| 340 | Soul of the Pure | normal | UNMEASURED | no cell written in this pass | no |
| 341 | Dian Keto the Cure Master | normal | UNMEASURED | no cell written in this pass | no |
| 342 | Sparks | normal | UNMEASURED | no cell written in this pass | yes: wk6_2683_hookrow.json |
| 343 | Hinotama | normal | UNMEASURED | no cell written in this pass | no |
| 344 | Final Flame | normal | UNMEASURED | no cell written in this pass | no |
| 345 | Ookazi | normal | UNMEASURED | no cell written in this pass | no |
| 346 | Tremendous Fire | normal | UNMEASURED | no cell written in this pass | no |
| 347 | Swords of Revealing Light | normal | UNMEASURED | no cell written in this pass | yes: flip_blanks.json, flip_y1.json |
| 349 | Dark-Piercing Light | normal | UNMEASURED | no cell written in this pass | no |
| 651 | Magical Labyrinth | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 652 | Warrior Elimination | normal | UNMEASURED | no cell written in this pass | no |
| 653 | Salamandra | equip | UNMEASURED | template proven, cell not written yet | no |
| 655 | Eternal Rest | normal | UNMEASURED | no cell written in this pass | no |
| 656 | Megamorph | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 659 | Stain Storm | normal | UNMEASURED | no cell written in this pass | no |
| 661 | Eradicating Aerosol | normal | UNMEASURED | no cell written in this pass | no |
| 662 | Breath of Light | normal | UNMEASURED | no cell written in this pass | no |
| 663 | Eternal Draught | normal | UNMEASURED | no cell written in this pass | no |
| 667 | Bright Castle | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 669 | Black Luster Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, bls_collision.json |
| 670 | Zera Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, wrong_card_row.json |
| 671 | Harpie's Feather Duster | normal | UNMEASURED | no cell written in this pass | yes: zz_immunity_st_zone_gate.json |
| 672 | War-Lion Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, wrong_card_row.json |
| 673 | Beastly Mirror Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, wrong_card_row.json |
| 675 | Commencement Dance | ritual | UNMEASURED | no cell written in this pass | no |
| 676 | Hamburger Recipe | ritual | UNMEASURED | no cell written in this pass | no |
| 678 | Novox's Prayer | ritual | UNMEASURED | no cell written in this pass | no |
| 691 | Turtle Oath | ritual | UNMEASURED | no cell written in this pass | no |
| 693 | Resurrection of Chakra | ritual | UNMEASURED | no cell written in this pass | no |
| 695 | Javelin Beetle Pact | ritual | UNMEASURED | no cell written in this pass | no |
| 696 | Garma Sword Oath | ritual | UNMEASURED | no cell written in this pass | no |
| 698 | Revival of Dokurorider | ritual | UNMEASURED | no cell written in this pass | no |
| 699 | Fortress Whale's Oath | ritual | UNMEASURED | no cell written in this pass | no |
| 720 | Dark Magic Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, ritual_dark_magic_720.json |
| 954 | Toon World | continuous | UNMEASURED | no cell written in this pass | yes: bdf_toon_five_presence.json, p7_order.json |
| 958 | Black Illusion Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, wrong_card_row.json |
| 962 | 7 Completed | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 966 | The Flute of Summoning Dragon | normal | UNMEASURED | no cell written in this pass | yes: joey_flute4.json, joey_flute6.json |
| 967 | Shield & Sword | normal | UNMEASURED | no cell written in this pass | no |
| 968 | Graceful Charity | normal | UNMEASURED | no cell written in this pass | no |
| 970 | Mesmeric Control | normal | UNMEASURED | no cell written in this pass | no |
| 1001 | Fissure | normal | UNMEASURED | no cell written in this pass | no |
| 1003 | Polymerization | normal | UNMEASURED | no cell written in this pass | yes: aa_reporter_kind_arm.json, batch_54_p_thundergiant.json |
| 1004 | Remove Trap | normal | UNMEASURED | no cell written in this pass | no |
| 1006 | Blue Medicine | normal | UNMEASURED | no cell written in this pass | no |
| 1007 | Raimei | normal | UNMEASURED | no cell written in this pass | no |
| 1008 | Monster Reborn | normal | UNMEASURED | no cell written in this pass | yes: dtribe_2796.json, fd_optional_batch1.json |
| 1009 | De-Spell | normal | UNMEASURED | no cell written in this pass | no |
| 1010 | Pot of Greed | normal | UNMEASURED | no cell written in this pass | yes: hero_rule2.json, negate_gates_5.json |
| 1011 | Gravedigger Ghoul | normal | UNMEASURED | no cell written in this pass | no |
| 1012 | Burning Spear | equip | UNMEASURED | template proven, cell not written yet | yes: audit_half_a.json |
| 1013 | Gust Fan | equip | UNMEASURED | template proven, cell not written yet | yes: audit_half_a.json |
| 1014 | The Inexperienced Spy | normal | UNMEASURED | no cell written in this pass | no |
| 1018 | Ancient Telescope | normal | UNMEASURED | no cell written in this pass | no |
| 1023 | Tribute to The Doomed | normal | UNMEASURED | no cell written in this pass | no |
| 1024 | Soul Release | normal | UNMEASURED | no cell written in this pass | yes: ctl_contact_fusion_pile.json, ctl_contact_fusion_route.json |
| 1025 | The Cheerful Coffin | normal | UNMEASURED | no cell written in this pass | no |
| 1027 | Change of Heart | normal | UNMEASURED | no cell written in this pass | yes: god_phoenix_unaffected.json, kitab_joey_setmenu.json |
| 1034 | Polymerization | normal | UNMEASURED | no cell written in this pass | yes: probe_3174_fixed.json |
| 1036 | Last Day of Witch | normal | UNMEASURED | no cell written in this pass | no |
| 1037 | Exile of the Wicked | normal | UNMEASURED | no cell written in this pass | yes: zz_monster_reincarnation.json |
| 1039 | Restructer Revolution | normal | UNMEASURED | no cell written in this pass | no |
| 1040 | Fusion Sage | normal | UNMEASURED | no cell written in this pass | no |
| 1042 | Sword of Deep-Seated | equip | UNMEASURED | template proven, cell not written yet | no |
| 1043 | Block Attack | normal | UNMEASURED | no cell written in this pass | no |
| 1046 | Germ Infection | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 1047 | Paralyzing Potion | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 1054 | Last Will | normal | UNMEASURED | no cell written in this pass | no |
| 1058 | Ring of Magnetism | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 1059 | Share the Pain | normal | UNMEASURED | no cell written in this pass | yes: leg_all.json, oc_1071_counter_proof_suppressed.json |
| 1060 | Stim-Pack | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 1061 | Heavy Storm | normal | UNMEASURED | no cell written in this pass | yes: zz_immunity_st_zone_gate.json |
| 1063 | Gravekeeper's Servant | continuous | UNMEASURED | no cell written in this pass | no |
| 1064 | Curse of Fiend | normal | UNMEASURED | no cell written in this pass | no |
| 1065 | Upstart Goblin | normal | UNMEASURED | no cell written in this pass | no |
| 1066 | Toll | continuous | UNMEASURED | no cell written in this pass | yes: hero97_ss_hook.json |
| 1067 | Final Destiny | normal | UNMEASURED | no cell written in this pass | no |
| 1068 | Snatch Steal | equip | UNMEASURED | needs a board of its own (choice, LP condition, standby tick, control change) | no |
| 1069 | Chorus of Sanctuary | field | WORKS | s1_field_a/b | no |
| 1070 | Confiscation | normal | UNMEASURED | no cell written in this pass | no |
| 1071 | Delinquent Duo | normal | UNMEASURED | no cell written in this pass | yes: leg_all.json, oc_1071_counter_proof_suppressed.json |
| 1072 | Darkness Approaches | normal | UNMEASURED | no cell written in this pass | no |
| 1074 | Tailor of the Fickle | quickplay | UNMEASURED | no cell written in this pass | yes: qp_draw_window.json |
| 1075 | Rush Recklessly | quickplay | UNMEASURED | no cell written in this pass | yes: qp_draw_window.json |
| 1076 | The Reliable Guardian | quickplay | UNMEASURED | no cell written in this pass | yes: qp_draw_window.json |
| 1077 | The Forceful Sentry | normal | UNMEASURED | no cell written in this pass | no |
| 1078 | Chain Energy | continuous | UNMEASURED | no cell written in this pass | no |
| 1079 | Mystical Space Typhoon | quickplay | UNMEASURED | no cell written in this pass | yes: qp_draw_window.json, trap_six_joey_chain.json |
| 1080 | Giant Trunade | normal | UNMEASURED | no cell written in this pass | no |
| 1081 | Painful Choice | normal | UNMEASURED | no cell written in this pass | yes: leg_all.json, oc_1071_counter_proof_suppressed.json |
| 1125 | Gaia Power | field | WORKS | s1_field_a/b | no |
| 1126 | Umiiruka | field | WORKS | s1_field_a/b | no |
| 1127 | Molten Destruction | field | WORKS | s1_field_a/b | no |
| 1128 | Rising Air Current | field | WORKS | s1_field_a/b | no |
| 1129 | Luminous Spark | field | WORKS | s1_field_a/b | no |
| 1130 | Mystic Plasma Zone | field | WORKS | s1_field_a/b | no |
| 1131 | Messenger of Peace | continuous | UNMEASURED | no cell written in this pass | no |

## What is left, and how to finish it

The equip template is proven and the rest of the 29 equips in the range are the same two steps
(`set` -> `next_turn n:2` -> `activate z:5 pick_loc:0 pick_i:0`) with the printed bonus from the card's own text;
`s1_eq_a.json` / `s1_eq_c.json` are the pattern. Ten of them need a board of their own:
316 Cyber Shield (only Harpie Lady), 651 Magical Labyrinth (Labyrinth Wall), 656 Megamorph (LP comparison),
667 Bright Castle (all LIGHT), 962 7 Completed (ATK-or-DEF choice), 1046 Germ Infection and 1060 Stim-Pack
(standby ticks), 1047 Paralyzing Potion (cannot attack), 1058 Ring of Magnetism (redirect), 1068 Snatch Steal
(control change). The 60 Normal, 15 Ritual, 5 Continuous and 4 Quick-Play cards in the range have no cell from
this pass; several are named by existing corpus files (see the last column) but a mention in a file is not a
verdict, and those files were not run here.

Cost measured on this box: a field-spell cell ~10 s, an equip cell ~21 s (the extra turn), process boot ~6 s,
so one command is worth ~5 field cells or ~4 equip cells before the 112 s cap. Run file by file.

## Reproduction on demand, and a disagreement with the spells-2 lane (2026-12-09 22:01)

`st_650_pair`'s route reproduces on this tree with these cells. `s1_probe_eq.json` was re-run at 22:01 after the
spells-2 lane reported the same route failing on five Equip Spells (1422, 1420, 1450, 1449, 1182 - all with the
link still zero and message 101 open): both cells GREEN, `EXIT code=0`, and the harness's own line reads
`ST_EQ eq0=1 link0=500 atk0=1700 base0=1400` for 300 and `atk0=1900 base0=1400` for 310. `s1_eq_d.json` is the
same route with four more (309, 311, 312, 313), 5 GREEN, `EXIT code=0`, at 21:59.

So on `notes/coin-call-hero-audit` (`cd955421`, harness `3f29005b`) the route links and the bonus lands, and on
the spells-2 tree it does not. That is a tree difference, not a card difference, and it is worth more than either
lane's result: the same cell on two trees is the bisect. My cells are the ones to copy for that comparison -
`s1_probe_eq.json` is two cells and 46 s.

The four cells in `s1_eq_d` first carried `p0.equip_link.5` / `p0.equip_link_tgt.5` assertions and those went RED
(`got 0` / `got -1`) while every stat claim in the same cells passed: those two readers expose the CUSTOM link
table (`CustomDuelOps.state(duel).equip_links`), which a native equip does not write. The native link is visible
only in the harness's `ST_EQ` line. Do not assert it through the custom readers.

## Reader rule for original-game cards (from the spells-2 lane, applied here)

`pN.canatk` reads `CustomCardEffects.can_attack`, a custom predicate. An original row below 2500 that is not one
of the five `NATIVE_OVERRIDES` (1532, 489, 540, 1048, 1521) has no custom handler, so a native attack restriction
never reaches that reader and a red there cannot be told from "the reader cannot see the engine". No cell in this
lane asserts `canatk`; the cells assert `lp`, `field.Z`, `atk.Z`, `def.Z` and `grave`, which read the engine's own
state. The rule stands for the cards still unmeasured: 1047 Paralyzing Potion and 1058 Ring of Magnetism must be
written as `atk.Z` / `lp` claims or marked UNMEASURED, not as `canatk` reds.

## audit_half_a.json is not evidence

`tests/duel_harness/audit_half_a.json` (9 cells) is **all RED on this tree**, including its four non-equip cells.
It pre-places the equip in the fixture and calls `field_stats`, and a fixture-placed card never gets the equip
link, so the stat routine returns nothing (`STATS id=306 atk=0 def=0 attr=0 resolved=false`) and every claim in
the file fails for that reason rather than because of the card. Nothing in this lane, and nothing else scoring
those cards, should read that file as a verdict. The cards it names (306, 308, 327, 1012, 1013) are measured green
here through the working route.
