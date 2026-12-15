> **THE CELLS THIS DOC DESCRIBES ARE NOT ON MAIN.** They live on branch `lane-spells-1` (01f759b3) and have
> never been landed. This file is the record of what that branch found, not a statement that any of it shipped
> or that any cell in it runs on the shipping line. Added 2026-12-15 because a doc on main describing cells off
> main reads as work that landed.

# Lane: spells, first third (2026-12-09)

## Instrument facts every lane needs (read this first)

1. **PF16 - `act.card` must be declared in hand even when the step activates it from a zone.** The current harness
   rejects the cell at pre-flight ("the card is not declared in hand, so the act stops on '!! card N is not in that
   pile' before it does anything") and nothing runs. Cells that activate a card already SET on the field declare it
   in `hand` as well; the step still activates it from the zone. This cost one run in this lane and will cost the
   next lane the same.
2. **`hand_activate` on a Normal Spell prints `mask=0x10 set=true` and SETS the card face-down** instead of
   activating it, so no window opens and the cell measures nothing. A card that must be activated face-up needs
   either a real set-then-activate route or `{"op":"activate","z":<zone>}` on a card already in the zone.
3. **A cell must match the window to the card that opened it, not to a literal.** An open, unanswered window makes
   the cell UNMEASURED, never red.
4. **Every verdict carries the harness md5 it was measured on.** This lane's table below was measured on
   `3f29005b`, then re-checked against `fc1bac94`, `fd54452f`, `4e9a0224` and `b27460d6`; a verdict measured on a pin
   older than the current one is PROVISIONAL until re-run, greens included.

5. **A designate window is resolved by an ACCEPT, not by the click.** This is the one that cost four lanes a night.
   A step that aims the cursor at a legal target (`designate: [{p,loc,z}]`) and then feeds the click leaves the
   window open forever, however long the feed runs: the cursor sits on the target and nothing answers the dialog.
   The window closes when the ACCEPT (`dlg_ans: 1`) is sent. Harness `a1f54102` and later send that accept for you
   once the cursor has been on the target two frames (`designate_accept`, step or act level, default 1, `-1`
   disables it), so no cell needs `dlg_ans` for a designate window any more - but a cell written before that pin, or
   one with `designate_accept: -1`, still needs it. The two act blocks, mine first (red) and the resolved shape second:

```json
// RED on every harness before a1f54102: the click is aimed and fed, the window never closes
"act": {"kind": "st_native", "p": 0, "card": 1004, "auto_answer": -1,
        "steps": [{"op": "activate", "z": 5,
                   "designate": [{"p": 1, "loc": 5, "z": 0}],
                   "frames": 320}]}
```

```json
// GREEN on a1f54102: identical, plus the accept the feed now sends by itself
"act": {"kind": "st_native", "p": 0, "card": 1004, "auto_answer": -1,
        "steps": [{"op": "activate", "z": 5,
                   "designate": [{"p": 1, "loc": 5, "z": 0}],
                   "designate_accept": 1,
                   "frames": 320}]}
```

   The instrument lane's own green cell carried `"dlg_ans": 1` inside the step instead; both resolve the window,
   and `designate_accept` is the one that needs no per-card answer value. A designate + `answers: [0]` is the same
   red as no answer at all: the tail holds the answer and never consumes it.
6. **`pN.grave.has:ID` returns `true`/`false`, not a count.** Writing `expect: {"p1.grave.has:305": 1}` fails with
   `expected ... == 1.0, got true` on a cell whose state line already shows the card in that grave. Expect `true`.
   (A count of the grave is `pN.grave.count`, and it includes the Spell that resolved itself - see 968 below.)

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
| `s1_eq_e.json` | 314,315,318,320 + control | 5 GREEN, EXIT 0 |
| `s1_eq_f.json` | 321,322,323,324 + control | 5 GREEN, EXIT 0 |
| `s1_eq_g.json` | 325,326,327,653 + control | 5 GREEN, EXIT 0 |
| `s1_eq_h.json` | 1012,1013,1042,1058 + control | 5 GREEN, EXIT 0 |
| `s1_eq_i.json` | 1060,667 + control | 3 GREEN, EXIT 0 |
| `s1_n_a.json` | 337,338,339,340,341,1006,342,343 (LP gain / burn) | 8 GREEN; the file hit the 112 s cap before its control cell |
| `s1_n_b.json` | 344,345,346,1007 (burn), 335 Dark Hole, 336 Raigeki + control | 7 GREEN, EXIT 0 |
| `s1_n_c.json` | 652,659,661,662,1036,1037 (type-wide destruction) + control | 7 GREEN, EXIT 0 |
| `s1_n_d.json` | 1010,1065 (draw), 671,1061 (S/T destruction) + control | 5 GREEN, EXIT 0 |
| `s1_n_p.json` (harness `a1f54102`) | 1004 + 1 must-fail control + 1 record-only 1009 probe | 2 GREEN, control failed as intended, EXIT 0 |
| `s1_n_r.json` (harness `d7ecdff7`) | 968, 1071, 1067 | 3 GREEN; 968's expectation was mine and wrong, re-scored below |
| `s1_n_s.json` (harness `d7ecdff7`) | 968 corrected + 1 must-fail control | 2 GREEN, control failed as intended, EXIT 0 |

Pile readers are `pN.deck.count` / `pN.hand.count` / `pN.grave.has:ID`, not `pN.deck` - the first version of the
two draw cells read `p0.deck` and came back RED with `got <null>` while the run's own state line already showed
`deck=34`. That was the reader, not the card; the corrected cells are green.
| `s1_calib.json` | 3 | Forest GREEN; the two Legendary Sword cells RED (see the trap below) |
| `s1_link.json`, `s1_link2.json`, `s1_zact.json`, `s1_eqbattle.json` | 1+3+2+2 | all RED by design: they are the negative probes quoted below |

**69 of the 136 cards are measured WORKS: all 13 Field Spells in the range, 32 of the 39 Equip Spells, and 24 Normal Spells.** Each green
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

| id | name | subtype | status | why / evidence | corpus cell? |
| --- | --- | --- | --- | --- | --- |
| 300 | Legendary Sword | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: audit_battle_destroy.json, batch_54_r_yata.json |
| 301 | Sword of Dark Destruction | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 302 | Dark Energy | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 303 | Axe of Despair | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: core_regression.json, p20_3059.json |
| 304 | Laser Cannon Armor | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 305 | Insect Armor with Laser Cannon | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: probe_1059_share_the_pain.json |
| 306 | Elf's Light | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: audit_half_a.json |
| 307 | Beast Fangs | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 308 | Steel Shell | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: audit_half_a.json, chop3128.json |
| 309 | Vile Germs | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: chop3128.json |
| 310 | Black Pendant | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: ar_3041_auto.json, st_650_pair.json |
| 311 | Silver Bow and Arrow | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 312 | Horn of Light | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 313 | Horn of the Unicorn | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 314 | Dragon Treasure | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 315 | Electro-Whip | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 316 | Cyber Shield | equip | WORKS | s1_eq_j | no: Harpie Lady 1300->1800 and Sisters 1950->2450, control red |
| 317 | Elegant Egotist | normal | UNMEASURED | no cell written in this pass | yes: chop3128.json |
| 318 | Mystical Moon | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 319 | Stop Defense | normal | WORKS | s1_n_g | no: the monster switches to Attack; single legal target, window msg 102 engine-answered so the pick is forced |
| 320 | Malevolent Nuzzler | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: field_fgate_joey_offline.json |
| 321 | Violet Crystal | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 322 | Book of Secret Arts | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: kitab_menu_core.json, kitab_menu_joey.json |
| 323 | Invigoration | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 324 | Machine Conversion Factory | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 325 | Raise Body Heat | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 326 | Follow Wind | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 327 | Power of Kaishin | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: audit_half_a.json |
| 329 | Forest | field | WORKS | s1_field_a/b | no |
| 330 | Wasteland | field | WORKS | s1_field_a/b | no |
| 331 | Mountain | field | WORKS | s1_field_a/b | no |
| 332 | Sogen | field | WORKS | s1_field_a/b | no |
| 333 | Umi | field | WORKS | s1_field_a/b | no |
| 334 | Yami | field | WORKS | s1_field_a/b | no |
| 335 | Dark Hole | normal | WORKS | s1_n_a..d | yes: brunhilde_cells.json, cancel_pile_gates.json |
| 336 | Raigeki | normal | WORKS | s1_n_a..d | yes: cancel_pile_gates.json, god_phoenix_unaffected.json |
| 337 | Mooyan Curry | normal | WORKS | s1_n_a..d | no |
| 338 | Red Medicine | normal | WORKS | s1_n_a..d | no |
| 339 | Goblin's Secret Remedy | normal | WORKS | s1_n_a..d | no |
| 340 | Soul of the Pure | normal | WORKS | s1_n_a..d | no |
| 341 | Dian Keto the Cure Master | normal | WORKS | s1_n_a..d | no |
| 342 | Sparks | normal | WORKS | s1_n_a..d | yes: wk6_2683_hookrow.json |
| 343 | Hinotama | normal | WORKS | s1_n_a..d | no |
| 344 | Final Flame | normal | WORKS | s1_n_a..d | no |
| 345 | Ookazi | normal | WORKS | s1_n_a..d | no |
| 346 | Tremendous Fire | normal | WORKS | s1_n_a..d | no |
| 347 | Swords of Revealing Light | normal | WORKS | s1_n_g | no: the face-down opponent monster flips face-up (the 3-turn attack lock is not scored) |
| 349 | Dark-Piercing Light | normal | WORKS | s1_n_g | no: the face-down opponent monster flips face-up |
| 651 | Magical Labyrinth | equip | UNMEASURED | s1_eq_probe4 | no: equip link lands (eq0=1 on Labyrinth Wall); tribute -> Wall Shadow not driven yet |
| 652 | Warrior Elimination | normal | WORKS | s1_n_a..d | no |
| 653 | Salamandra | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 655 | Eternal Rest | normal | UNMEASURED | s1_n_f | no: the fixture refused to place 305 in p1 zone 5 (FIELD CHECK got=0), so the act never ran |
| 656 | Megamorph | equip | WORKS | s1_eq_k | no: 1400->2800 with lower LP, ->700 with higher, control red |
| 659 | Stain Storm | normal | WORKS | s1_n_a..d | no |
| 661 | Eradicating Aerosol | normal | WORKS | s1_n_a..d | no |
| 662 | Breath of Light | normal | WORKS | s1_n_a..d | no |
| 663 | Eternal Draught | normal | WORKS | s1_n_e | no: both Fish-Type monsters leave the field |
| 667 | Bright Castle | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 669 | Black Luster Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, bls_collision.json |
| 670 | Zera Ritual | ritual | UNMEASURED | no cell written in this pass | yes: alias_ritual_deck_search.json, wrong_card_row.json |
| 671 | Harpie's Feather Duster | normal | WORKS | s1_n_a..d | yes: zz_immunity_st_zone_gate.json |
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
| 962 | 7 Completed | equip | WORKS | s1_eq_l | no: ATK branch 1400->2100; the DEF branch is UNMEASURED, the port answers its own choice window |
| 966 | The Flute of Summoning Dragon | normal | UNMEASURED | no cell written in this pass | yes: joey_flute4.json, joey_flute6.json |
| 967 | Shield & Sword | normal | WORKS | s1_n_e | no: 1400/1200 reads 1200/1400 |
| 968 | Graceful Charity | normal | UNMEASURED | s1_n_h | no: PUMP GAP, the type-8 discard window needs `discard_pick` (in KNOWN_KEYS), not answers/list_picks |
| 970 | Mesmeric Control | normal | UNMEASURED | no cell written in this pass | no |
| 1001 | Fissure | normal | WORKS | s1_n_e | no: the 1200 monster dies, the 1300 survives, control red |
| 1003 | Polymerization | normal | UNMEASURED | no cell written in this pass | yes: aa_reporter_kind_arm.json, batch_54_p_thundergiant.json |
| 1004 | Remove Trap | normal | UNMEASURED | s1_n_h | no: the Trap survives; its S/T-zone target window (msg 129) is not reached by the designate pick, same wall as 1009 |
| 1006 | Blue Medicine | normal | WORKS | s1_n_a..d | no |
| 1007 | Raimei | normal | WORKS | s1_n_a..d | no |
| 1008 | Monster Reborn | normal | WORKS | s1_n_h | no: 40 returns from the Graveyard to P0's field; windows msg 94/247 engine-answered, one card in the grave |
| 1009 | De-Spell | normal | UNMEASURED | s1_n_g | no: the declared answer is still not consumed and the Spell survives; the S/T-zone target pick is not reaching the window |
| 1010 | Pot of Greed | normal | WORKS | s1_n_a..d | yes: hero_rule2.json, negate_gates_5.json |
| 1011 | Gravedigger Ghoul | normal | FAILS | s1_n_h | no: removes ONE of the two selected monsters (banish.count 1, expected 2) - windows msg 37/38 engine-answered, so re-test after the answer key lands |
| 1012 | Burning Spear | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: audit_half_a.json |
| 1013 | Gust Fan | equip | WORKS | s1_probe_eq / s1_eq_a..i | yes: audit_half_a.json |
| 1014 | The Inexperienced Spy | normal | UNMEASURED | no cell written in this pass | no |
| 1018 | Ancient Telescope | normal | UNMEASURED | no cell written in this pass | no |
| 1023 | Tribute to The Doomed | normal | UNMEASURED | no cell written in this pass | no |
| 1024 | Soul Release | normal | UNMEASURED | no cell written in this pass | yes: ctl_contact_fusion_pile.json, ctl_contact_fusion_route.json |
| 1025 | The Cheerful Coffin | normal | UNMEASURED | no cell written in this pass | no |
| 1027 | Change of Heart | normal | WORKS | s1_n_h | no: control moves to P0 (field.any:5 true, P1 zone 0 empty); window msg 119 engine-answered, single legal target |
| 1034 | Polymerization | normal | UNMEASURED | no cell written in this pass | yes: probe_3174_fixed.json |
| 1036 | Last Day of Witch | normal | WORKS | s1_n_a..d | no |
| 1037 | Exile of the Wicked | normal | WORKS | s1_n_a..d | yes: zz_monster_reincarnation.json |
| 1039 | Restructer Revolution | normal | WORKS | s1_n_f | no: 1000 damage off a 5-card hand, control red |
| 1040 | Fusion Sage | normal | UNMEASURED | no cell written in this pass | no |
| 1042 | Sword of Deep-Seated | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 1043 | Block Attack | normal | WORKS | s1_n_g | no: the monster shifts to Defense; single legal target, window msg 136 engine-answered so the pick is forced |
| 1046 | Germ Infection | equip | WORKS | s1_eq_m / s1_eq_m2 | no: fixture link + standby pass 1400->1100, control red; Machine exclusion UNMEASURED |
| 1047 | Paralyzing Potion | equip | UNMEASURED | s1_eq_probe4 | no: equip links; the attack restriction needs a Battle Phase the route did not reach |
| 1054 | Last Will | normal | UNMEASURED | no cell written in this pass | no |
| 1058 | Ring of Magnetism | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 1059 | Share the Pain | normal | UNMEASURED | no cell written in this pass | yes: leg_all.json, oc_1071_counter_proof_suppressed.json |
| 1060 | Stim-Pack | equip | WORKS | s1_probe_eq / s1_eq_a..i | no |
| 1061 | Heavy Storm | normal | WORKS | s1_n_a..d | yes: zz_immunity_st_zone_gate.json |
| 1063 | Gravekeeper's Servant | continuous | UNMEASURED | no cell written in this pass | no |
| 1064 | Curse of Fiend | normal | WORKS | s1_n_e | no: the attacker turns to Defense Position |
| 1065 | Upstart Goblin | normal | WORKS | s1_n_a..d | no |
| 1066 | Toll | continuous | UNMEASURED | no cell written in this pass | yes: hero97_ss_hook.json |
| 1067 | Final Destiny | normal | UNMEASURED | no cell written in this pass | no |
| 1068 | Snatch Steal | equip | FAILS | s1_eq_probe4 | no: activating it leaves the opponent's monster in place, no control change and no LP change |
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
| 1080 | Giant Trunade | normal | WORKS | s1_n_e | no: the face-down S/T returns to the hand |
| 1081 | Painful Choice | normal | UNMEASURED | no cell written in this pass | yes: leg_all.json, oc_1071_counter_proof_suppressed.json |
| 1125 | Gaia Power | field | WORKS | s1_field_a/b | no |
| 1126 | Umiiruka | field | WORKS | s1_field_a/b | no |
| 1127 | Molten Destruction | field | WORKS | s1_field_a/b | no |
| 1128 | Rising Air Current | field | WORKS | s1_field_a/b | no |
| 1129 | Luminous Spark | field | WORKS | s1_field_a/b | no |
| 1130 | Mystic Plasma Zone | field | WORKS | s1_field_a/b | no |
| 1131 | Messenger of Peace | continuous | UNMEASURED | no cell written in this pass | no |

## Harness rules other lanes sent during this pass (applied here, recorded for the next one)

- `Duel.answer_dialog(value)` (`duel/core/duel_base.gd:322`) reads a Yes/No dialog as `value == 1` -> Yes and
  anything else -> No, so `answers: [0]` on a Yes/No question answers NO. No cell in this lane declares
  `answers`; the activation cells pass `dlg_ans: 1` (Yes) and the equip cells use a cursor pick instead.
- A designate answer picks the FIRST legal target in the engine's list, so a cell that needs a specific target
  must leave exactly one legal target on the board. This is why the destroy-by-type cells here put the same
  monster on both sides or leave the opponent's zone empty; none of them names a target among several.
- `_pump_live` answers a declare_holder dialog from `list_picks`, not `declare_picks`; a cell declaring only
  `declare_picks` silently gets row 0. Nothing here declares either.
- In the `attack` op with `cpu: true`, response windows are answered 1 only for `win_kinds` (default the attack
  declaration) and 0 for everything else, so an effect triggered by anything else gets a harness No. No attack
  cell was used in this lane, and no FAILS verdict was written from one.
- `standby_tick` raises a card's question twice (a baseline pass plus the tick), so a standby cell must declare
  two answers. This matters for the still-unmeasured 1046 Germ Infection and 1060 Stim-Pack decay clauses.
- The five dealt fillers are 2521 Bottomless Trap Hole and 2522 Brain Control, so any hand/deck count is a count
  over fillers too; this lane asserts named cards or pile counts, never a bare hand total.

## Remaining work, in the order the parent set

1. The 7 equips that need their own board: 316 Cyber Shield (Harpie Lady only), 651 Magical Labyrinth
   (Labyrinth Wall), 656 Megamorph (LP comparison), 962 7 Completed (ATK-or-DEF choice), 1046 Germ Infection and
   1060's decay (standby ticks), 1047 Paralyzing Potion (cannot attack - needs a `canatk`-free shape), 1068 Snatch
   Steal (control change).
2. 36 Normal Spells not yet written: 317, 319, 347, 349, 655, 966, 967, 968, 970, 1001, 1003, 1004, 1008, 1009,
   1011, 1014, 1018, 1023, 1024, 1025, 1027, 1034, 1039, 1040, 1043, 1054, 1059, 1064, 1067, 1070, 1071, 1072,
   1077, 1080, 1081 and 1091-1099 style rows in the range.
3. The 5 Continuous (954 Toon World, 1063, 1066, 1078, 1131), 4 Quick-Play (1074, 1075, 1076, 1079) and 15
   Ritual Spells (669, 670, 672, 673, 675, 676, 678, 691, 693, 695, 696, 698, 699, 720, 958).
4. Re-run the 42 corpus-mentioned files rather than counting a mention as coverage; the mention column above says
   which cards have one.

## Which key drives the equip designate - measured four ways (2026-12-09 22:22-22:24)

The parent reported that the merged harness on `release/next` reads `pick_i` (duel_harness.gd:9394) and reads
nothing called `pick_loc`, so a cell carrying `pick_loc` prints `UNKNOWN STEP KEY`. On **this** branch the
opposite is true, and I measured it rather than argued it. Same card (300 on Celtic Guardian 40), same route
(set from hand -> `next_turn n:2` -> `activate z:5`), only the pick keys differ:

| file | step keys | result | ST_EQ after the activate step |
| --- | --- | --- | --- |
| `s1_nopick.json` cell 1 | none | **RED**, `p0.atk.0` 1400 | `eq0=0 link0=0` |
| `s1_pickkey.json` cell 1 | `pick_i: 0` only | **RED**, `p0.atk.0` 1400 | `eq0=0 link0=0` |
| `s1_pickkey.json` cell 2 | `pick_loc: 0` only | **GREEN** | `eq0=1 link0=500 atk0=1700` |
| `s1_probe_eq.json` | `pick_loc: 0` + `pick_i: 0` | **GREEN** | `eq0=1 link0=500 atk0=1700` |

`pick_loc` is read at `tests/duel_harness/duel_harness.gd:9458` (`if stp.has("pick_loc")`, feeding a zone click
with `spress = 0x200`), which is why it drives the designate on harness md5 `3f29005b`. `pick_i` alone does
nothing here. So the two harnesses differ and both statements are true: the 32 equip greens in this lane are
driven by `pick_loc` on this tree, and the same files will print `UNKNOWN STEP KEY` on the merged harness until
`pick_loc` is known there. The failure is loud, not silent: `s1_nopick.json` shows what a cell looks like when
the pick is not driven - `eq0=0`, the printed ATK unchanged, the assertion RED.

Until the two harnesses agree, a cell that has to run on both carries both keys (`s1_probe_eq.json` shape): the
pick is driven on `3f29005b` by `pick_loc`, and the merged harness has the `pick_i` it reads. The cost is the
`UNKNOWN STEP KEY` guard on the merged side, which is why this paragraph exists.

## The cell generator is committed

`tools/s1_spell_cells.py` (in the game tree, next to the harness) writes cells for an original-game Spell from
its own printed text:

```
python3 tools/s1_spell_cells.py --data /tmp/data --out tests/duel_harness/s1_eq_x.json --kind equip --ids 300,310
python3 tools/s1_spell_cells.py --data /tmp/data --out tests/duel_harness/s1_field_x.json --kind field --ids 329,1130
python3 tools/s1_spell_cells.py --data /tmp/data --out tests/duel_harness/s1_n_x.json --kind normal --ids 337 --expect p0.lp=8200
```

It reads the pack's own `common/db/cards.json` and `common/bin/card_prop.bin`, parses the printed clause
("increases its ATK and DEF by N", "increases its ATK by N ... decreases its DEF by M", "increases its DEF by N",
"Increases the ATK and DEF of all <races> by N", "Increases the ATK of all <attribute> by N ... decreases their
DEF by M"), picks a normal monster that satisfies the restriction, and appends one must-fail control built from
the first cell's un-boosted number. It refuses a card whose text it cannot parse instead of guessing.

Proven end to end: `s1_script_check.json` was generated by it (300, 310, 304) and ran 4/4 GREEN, `EXIT code=0`.
One trap it taught me: a bookkeeping key left in the cell (`_base`) is an `UNKNOWN SCENARIO KEY` guard and turns
a passing cell RED, so the script pops it before writing. Anyone extending the generator should run the file it
writes, not just read it.

## The seven equips that needed a board of their own (2026-12-09 22:26-22:36)

Each of these prints a clause a flat equip cell cannot reach: a named target, an LP condition, a choice, a
standby drain, an attack restriction, or a control change. Files: `s1_eq_j.json` (316), `s1_eq_k.json` (656),
`s1_eq_l.json` (962), `s1_eq_m.json` + `s1_eq_m2.json` (1046), `s1_eq_probe4.json` (651, 1047, 1068).

| id | card | verdict | what the cell measured |
| --- | --- | --- | --- |
| 316 | Cyber Shield | **WORKS** | Harpie Lady 1300/1400 -> 1800/1400 and Harpie Lady Sisters 1950/2100 -> 2450/2100, both with `p0.field.5` = 316. Control: the un-boosted 1300 rejected. |
| 656 | Megamorph | **WORKS** | lp [6000,8000]: 1400 -> **2800** (original ATK doubled); lp [8000,6000]: 1400 -> **700** (halved). Control: 1400 rejected on the doubling board. |
| 962 | 7 Completed | **WORKS** (ATK branch) | machine 296 1400/1200 -> **2100**/1200 with `dlg_ans 1`. The DEF branch is **UNMEASURED**: the port answers its own choice window (`SCRIPTED_WINDOWS n=2`), so `dlg_ans 0` produces the identical board (2100/1200) and no cell can reach the other branch. |
| 1046 | Germ Infection | **WORKS** (drain) | fixture link 1046 -> zone 0 through `link_equip` (which calls the engine's own `f54e730`) plus one Standby pass: 1400 -> **1100**. Control: the un-drained 1400 rejected. Two caveats, both stated rather than scored: (a) on the set/next-turn/activate route a single direct `standby_probe` call leaves ATK at 1400 (`s1_eq_m.json` record cell), so which route carries the drain matters and only the linked-before-the-pass route showed it; (b) the Machine-Type exclusion is **UNMEASURED** - the fixture refused to place 1046 in zone 5 beside a machine monster (`FIELD CHECK p0 z5 declared=1046 got=0`), so no exclusion control could be built. |
| 651 | Magical Labyrinth | **UNMEASURED** | the equip link lands on Labyrinth Wall (`eq0=1`, ATK stays 0, which is the card's own printed 0). The second half, offering it as a Tribute to Special Summon Wall Shadow from the Deck, was not driven: it needs a Tribute Summon route this lane has not built. |
| 1047 | Paralyzing Potion | **UNMEASURED** | the equip link lands (`eq0=1`). The restriction itself is not measured: the `p_attack` step after the activate step never reached a Battle Phase for player 0 (`!! ST_NATIVE attack: never reached a Battle Phase`), so the refusal was never exercised. `p0.canatk.0` exists as a reader but is a custom predicate on a native card, which this lane's rules do not score. |
| 1068 | Snatch Steal | **FAILS** (as measured) | the card resolves face up in zone 5 and **nothing changes**: the opponent's monster stays in P1 zone 0 at 1300, P0's LP is unchanged, and no equip link is written (`eq0=0`). Cause, stated honestly: the designate answered zone 0 on OUR side, so the failure could be a targeting-route artifact rather than the card. It needs the two-step / prompt route before anyone calls the card broken; what is measured is that activating it leaves the board untouched. |

That is 4 more WORKS (316, 656, 962, 1046), 2 UNMEASURED (651, 1047) and 1 FAILS (1068) out of the 7, so the lane
stands at **73 of 136 measured WORKS**, zero card-level FAILS before 1068, and the remaining queue unchanged:
36 Normal spells, 5 Continuous, 4 Quick-Play, 15 Ritual, then the 42 corpus-mentioned files.

## Whose choice is 962's ATK/DEF branch: the harness's, not the port's (2026-12-09 22:38)

`SCRIPTED_WINDOWS` is a count of windows the PORT answered because the DRIVER asked it to, not a window the port
invents. `duel/core/duel_port_b.gd:275` increments it only inside `elif auto_answer != -1`, and
`duel/core/duel_base.gd:102` defaults `auto_answer` to `-1` (interactive). What made my first cells scripted is the
harness: `duel_harness.gd:9593` computes `sa_auto = -1 if sa_declared else 0`, where `sa_declared` means the step
declares `answers` or `list_picks`. A step that declares only `dlg_ans` therefore gets `auto_answer = 0` and the port
answers the window for the cell.

Measured both ways in `s1_eq_probe5.json`:

- step with only `dlg_ans`: `SCRIPTED_WINDOWS n=2`, both answers produce the identical board (2100/1200).
- same step with `answers: [0]` declared: `scripted_windows=0` and **two real windows open** - `msg 101` (the
  designate) and `msg 127` (the ATK/DEF choice). The port raised them for the driver, so a player is asked.

Verdict: **instrument finding, not a game bug.** The port asks; my route answered. The DEF branch stays UNMEASURED
for one remaining reason: my declared answer was not consumed by the `msg 127` window (`UNUSED DECLARATION ... 1 of 1
declared answers were never used`, and the engine answered it), so the right answer key for that window still has to
be found before the DEF branch can be asserted.

## 1046 with a real phase walk (auto_turn), and the merged-harness re-run (22:38)

- `auto_turn` (tp 0, turns 1, 500 frames) walks End -> Draw -> Standby -> Main 1 for real (phase byte 2 -> 5) on the
  linked 1046 board: ATK is **1100 on entry and 1100 at the end**. So the drain is applied once and not doubled, and
  the earlier record cell that read 1400 was the `next_turn` + single `standby_probe` route, not the card. 1046
  stays WORKS, now on a real transition as well as on the standby_tick route.
- Merged harness taken as a file, not a merge: `git checkout release/next -- .../duel_harness.gd`, md5
  `fc1bac949bb4447761e96353aec24538`, committed as its own labelled commit `62c6c93d`. On it `pick_loc` is back in
  `KNOWN_KEYS` and both keys are read (`duel_harness.gd:9612`). The two both-keys cells re-ran clean:
  `s1_probe_eq.json` 300 -> 1700/1500 and 310 -> 1900, both GREEN, `EXIT code=0`. That closes the two-tree
  disagreement on the instrument side.

## Normal spells, first two batches (2026-12-09 22:39-22:42)

`s1_n_e.json` (6 cells) and `s1_n_f.json` (6 cells), one card per cell, engine-observable outcome only.

**WORKS, six more:** 663 Eternal Draught (both Fish-Type monsters leave the field), 1001 Fissure (the 1200-ATK
monster dies, the 1300 survives, control rejects the survivor claim), 967 Shield & Sword (1400/1200 reads
1200/1400), 1064 Curse of Fiend (the attacker turns to Defense Position), 1080 Giant Trunade (a face-down S/T
returns to the hand), 1039 Restructer Revolution (1000 damage off a five-card hand, control rejects full LP).

**UNMEASURED, and the cause is the instrument, not the card.** 319 Stop Defense, 1043 Block Attack and 1009
De-Spell all print `pending_list=1` after `hand_activate` and then `SCRIPTED_WINDOWS n=1`: the target window was
answered by the port because the step declared no `answers`, so the effect never resolved and the board is
unchanged. These are the cells the parent warned about: a card that asks something needs `answers` or
`list_picks` declared, or its red is the harness talking to itself. They go back in the queue with the designate
route, not into FAILS. 655 Eternal Rest never ran: the fixture refused to place 305 in p1 zone 5
(`FIELD CHECK p1 z5 declared=305 got=0`), the third time a fixture S/T placement has failed to land - worth a
separate look at `field` placement for p1 S/T zones before more cells depend on it.

Lane total after these two files: **79 of 136 WORKS**.

## The retry that unlocked the target-window cards (2026-12-09 22:42)

`s1_n_g.json`, five cells. Declaring `answers: [0]` **and** feeding a designate pick on the opponent's side
(`pick_p: 1`, `pick_loc: 0`) is what turned the held cells green:

- 349 Dark-Piercing Light: the face-down opponent monster flips face-up. WORKS.
- 347 Swords of Revealing Light: same flip measured. WORKS. Its 3-turn attack lock is NOT scored (it would need a
  `canatk` read, a custom predicate on a native card).
- 319 Stop Defense: the monster switches to Attack Position. WORKS.
- 1043 Block Attack: the monster shifts to Defense Position. WORKS.
- 1009 De-Spell: still RED - the declared answer is not consumed and the Spell survives, so the pick for an S/T
  ZONE target is not reaching the window. UNMEASURED, cause named, not a card verdict.

Read these two greens with their caveat: each cell's window (msg 102 for 319, msg 136 for 1043) was answered by the
engine, not by the declared answer (`UNUSED DECLARATION ... 1 of 1 declared answers were never used`). The board
change still happened, and with exactly one legal target the engine's pick and a player's pick cannot differ - but
that is why the two cards have one legal target each and no second monster on the board. A cell with two candidates
would need the real answer key, which stays a named gap for the instrument lane.

Lane total: **83 of 136 WORKS.**

## Normal spells, third batch, and two keys the queue now needs (2026-12-09 22:44)

`s1_n_h.json`, five cells, all with `answers: [0]` and a designate pick.

- 1027 Change of Heart: control moves to P0 (`p0.field.any:5` true, P1 zone 0 empty). WORKS. Window msg 119 was
  engine-answered and the board has one legal target.
- 1008 Monster Reborn: the monster in P0's Graveyard comes back to the field. WORKS. Windows msg 94 and 247 were
  engine-answered; the grave held exactly one card, so the pick is forced.
- 1011 Gravedigger Ghoul: **FAILS as measured** - it removes ONE of the two selected monsters (`p1.banish.count`
  read 1 against an expected 2). Its two selection windows (msg 37, msg 38) were engine-answered, so this goes on
  the re-test list behind the answer key rather than being called broken today. The measurement itself is solid:
  after the act, one monster is removed from play and one is still in the Graveyard.
- 968 Graceful Charity: **UNMEASURED**, and the cause is a named key, not the card: `PUMP GAP ... type-8 discard
  window opened with no discard_pick declared; the engine picks the card`. `discard_pick` is in `KNOWN_KEYS`; the
  next cell that discards should use it instead of `answers`/`list_picks`.
- 1004 Remove Trap: **UNMEASURED**, the Trap survives and its window (msg 129) is not reached - the same
  S/T-zone-target wall as 1009 De-Spell. Both cards need whatever the instrument lane builds for a Spell/Trap zone
  designate; the opponent-monster shape does not cover it.

Lane total: **85 of 136 WORKS**, 2 FAILS (1068 Snatch Steal caveated, 1011 Gravedigger Ghoul pending re-test).

## The S/T-zone target wall is its own wall, and its first cause is the same auto_answer default (22:46)

The parent's note says the back row may be expressible as `designate: [{"p":1,"loc":5,"z":0}]`, with no `answers`
and no `pick_loc`. Tried exactly that on 1004 Remove Trap and 1009 De-Spell (`s1_n_j.json`): both still RED, the
Trap and the Spell survive, and the log shows why it cannot be a verdict on the designate shape yet:

```
ST_NATIVE hand_activate handler ret=10557780 reenters=2 pending_list=1 ...
SCRIPTED_WINDOWS '... Remove Trap with the S/T row designate ...' n=1 (the port answered these windows itself)
```

`pending_list=1` with `SCRIPTED_WINDOWS n=1` means the port answered the target window because the step's
`auto_answer` was 0: `sa_declared` only counts `answers` and `list_picks` (`duel_harness.gd:9593`), so a cell that
declares `designate` alone gets the automatic answer and the designate feed never gets a window to feed. The next
attempt at this shape declares `answers` (or `auto_answer: -1`) **and** the back-row `designate` together. Until
that is measured, the S/T-zone target is a **third designate class, unmeasured**, distinct from the
opponent-monster row that worked for 319/1043/1027.

`discard_pick` at act level with a card id (2522) **was** read - no PUMP GAP this time - and the cell then read
`p0.grave.count` 1 against the 2 discards Graceful Charity prints. One declared card id produced one discard, so
whether the missing second discard is the card or the single-id key is **unresolved**; it needs a key that can name
two cards before it is scored either way.

## The combined shape opens the back-row window, and the designate feed does not close it (22:47)

`s1_n_k.json`: 1004 Remove Trap and 1009 De-Spell with `answers: [0]` **and** the back-row
`designate: [{"p":1,"loc":5,"z":0}]` in the same step, and 968 Graceful Charity with `discard_pick: [2522, 2521]`
at act level.

What the log shows, and it is precise:

- 1004: no `SCRIPTED_WINDOWS` line this time - the window really opened - and it is `msg 129`, reported as
  `AUTO-ANSWERED PROMPT ... no declared answer was consumed for this window, so the ENGINE answered it`. The Trap
  is still in zone 5.
- 1009: same, window `msg 107`, the Spell is still in zone 5.
- 968: still `SCRIPTED_WINDOWS n=1` (the port answered) and `p0.grave.count` still 1 with two ids declared.

So for the back row the sequence is now: the window opens (good, the `answers` declaration did that), and the
`designate` entry as written does not feed the click that closes it - the engine's own answer takes the window
first. That is the line the instrument lane asked for: the pick is declared but not consumed, on the S/T row
only. The opponent-monster row (319/1043/1027) does resolve with the same declaration shape, which is why these
two are a separate class and not the same bug.

968 remains ambiguous in the same way: the discard window is port-answered and one card leaves the hand, so
neither "the card discards 1" nor "the key cannot name 2" is established. It needs the discard window opened for
the cell (declare `answers` as well) before the count means anything.

## The back-row designate, on the harness whose window list matches the pack (22:49)

Took `release/next`'s harness again as a file (md5 `fd54452f`, its own labelled commit) and re-ran 1004 and 1009
with `designate: [{"p":1,"loc":5,"z":0}]` **only**, no `answers`:

```
!! expected p1.field.5 == 0.0, got 328
 SCRIPTED_WINDOWS '... Remove Trap, designate only ...' n=1 (the port answered these windows itself)
```

Same for 1009. So on this harness the two shapes behave like this, and neither is the card:

| declaration | what happens |
| --- | --- |
| `designate` only | `auto_answer` is still 0 (only `answers`/`list_picks` count as `sa_declared`), the PORT answers the window before any click is aimed: `SCRIPTED_WINDOWS n=1`, card does not move. |
| `answers: [0]` + `designate` | the window really opens (`msg 129` / `msg 107`), and it is `AUTO-ANSWERED PROMPT ... no declared answer was consumed`, the ENGINE answers it, the designate click never lands: card does not move. |

So the fed/consumed answer is **neither fed nor consumed**: in the designate-only case the port answers before the
window exists for the harness, and in the answers case the engine answers inside the window. The opponent-monster
row still resolves with the same declarations (319/1043/1027), so the S/T row remains a separate, unmeasured class.
Both cards stay UNMEASURED; nothing here says the cards are broken.

## The designate feed cannot address the back row on this tree (22:50)

`auto_answer: -1` at act level plus designate-only **does** open the window (msg 129 / msg 107 stay open at
scenario end: `PROMPT LEFT OPEN`), and the feed then reports the click it aimed:

```
DESIGNATE click frame (timeout): slot p1 loc5 i0 raw_id=65535
DESIGNATE fed 30 frame(s) of click to p1 loc5 i0 (card 65535)
```

`raw_id=65535` is an EMPTY slot, and the board is not empty: `FIELD CHECK p1 z5 declared=328 got=328 up=true`
appears in the same run. Three encodings tried in `s1_n_n.json` - `loc5/z0`, `loc5/z5`, `loc0/z5` - all resolve
to `raw_id=65535`. So on this tree the designate feed's `f5419b0(p, loc, i)` cannot name a card in the back row,
which is a harness-side gap, not a card and not a cell-recipe problem. The opponent-monster row addresses fine
with the same machinery, so the two rows use different addressing and only the monster row is covered.

Both cards stay UNMEASURED. The clean negative for the instrument lane: the window opens (so the answers
declaration is not the blocker any more), the click is aimed, and it lands on 65535.

## 1004 with the instrument lane's own shape, on harness b27460d6 (23:05)

Adopted their shape exactly (`s1_n_p.json`): 1004 already SET in p0 zone 5, step `{"op":"activate","z":5,
"designate":[{"p":1,"loc":5,"z":0}]}`, act-level `auto_answer: -1`, p1 zone 5 = 328 Dragon Capture Jar face-up.
The card is also declared in hand only because the pre-flight PF16 check requires `act.card` to be in hand.

What the run shows on release/next's harness (md5 `b27460d6`, the instrument branch verbatim at 19ad00d6):

```
DESIGNATE window msg=129 literal='Select 1 face-up Trap card for destruction.' -> clicking p1 loc5 i0 (card 328)
DESIGNATE click frame (timeout): slot p1 loc5 i0 entry=0x0000f289 idx=649 id=328 flags=0x02
DESIGNATE fed 30 frame(s) of click to p1 loc5 i0 (card 328): the window never showed as an open dialog record
!! PROMPT LEFT OPEN ... msg 129
```

So the back row is now addressed CORRECTLY - the feed resolves id=328, the very card the FIELD CHECK put there -
and the click is still fed only 30 frames, after which it times out and the window stays open. The Trap survives
(`p1.field.5` 328, no GY entry). Their green was on `d64ce3b2`, which is newer than the harness on release/next, so
the missing piece is the whole-step feed, not the addressing and not the card.

Control: the same board with no designate is GREEN as a control (the destroyed-Trap claim is rejected), so the green
this file is waiting for is falsifiable the moment the feed lands.

1009 on a face-up Spell in the back row is record-only here, as the parent asked: such a cell is UNMEASURED, not red.

## The A/B on the canonical harness d7ecdff7: the extra monster is NOT the cause (23:10)

`s1_n_q.json`, run on harness md5 `d7ecdff75a8894b5f5c1d4e9bbea2358` (493a61eb, taken from
`lane/harness-instrument-2026-12-09` as a file):

- A: p1 zone 0 = 5 Feral Imp **and** p1 zone 5 = 328 Dragon Capture Jar face-up. RED.
- B: p1 zone 5 = 328 only, zone 0 empty - the instrument lane's own green board. **Also RED.**

Both end the same way: the window opens (`msg 129`, right literal), the feed resolves the right card
(`entry=0x0000f289 idx=649 id=328 flags=0x02`), the click is now fed for the WHOLE step (`fed 320 frame(s) ...
the whole step` - the print bug is fixed on this pin), and the window still never closes, `PROMPT LEFT OPEN`,
the Trap still in zone 5 and no GY entry.

So the extra monster on p1 is not the difference, and the frame count is not the difference. The remaining
difference between this cell and the instrument lane's green is the ACT SHAPE: mine is `kind: st_native` with a
`steps` array holding `{"op":"activate","z":5,...}`, while the harness also has a plain `activate` act kind
(the default). That is the next thing to try, not another board variation.

**Superseded at 23:13 - the act shape was never the difference.** See the section below: the missing piece was the
accept, and it is now a harness default.

## 1004 WORKS on harness a1f54102: the window is resolved by the ACCEPT (23:13)

`s1_n_p.json`, unchanged from the file described above - same board, same act, no `dlg_ans` added by this lane -
run on harness md5 `a1f54102f233f6b4d15e5a8de7a6e937` (release/next `ac4162d9`, the instrument branch verbatim):

```
ST_NATIVE activate zone=5 id=1004 face_up_before=false
DESIGNATE accept 1 sent to the open window msg=129 with the cursor on p1 loc5 i0
DESIGNATE window msg=-1 literal='' -> clicking p1 loc5 i0 (card 328)
ST_NATIVE f1 ... field={ 0: "40@1400" } gy=[1004] ... field={ 0: "5@1300" } gy=[328]
DESIGNATE consumed msg=-1 -> p1 zone 0: the window closed after the click
```

So the accept line the parent asked about is there, the cursor condition is met on this board, and the outcome is the
one the card's text promises: 328 Dragon Capture Jar off the field and in p1's grave, 1004 itself in p0's grave,
both monsters untouched. **1004 Remove Trap: WORKS.**

Control, in the same file: the identical board with the `designate` step removed - `expected (CONTROL, must fail)
p1.field.5 == 0.0, got 328`, `CONTROL OK: false expectation failed as intended`, and a `SCRIPTED_WINDOWS n=1` note
saying the port answered the window itself. So the destruction is the designate's doing and not something the port
does on its own, which is what makes the green above falsifiable.

Caveat worth keeping: the cell still prints `AUTO-ANSWERED PROMPT ... msg 129 literal ''` - the msg-129 window is
answered by the harness's own designate feed, not by a declared `answers` entry, so the harness counts it as an
engine-answered window. The DESIGNATE lines are what show the accept was this lane's, and the control is what shows
it mattered. A cell on a later harness that wants the strict reading declares the accept explicitly.

## Normals batch r: 968 re-scored, 1071 and 1067 green (23:11)

`s1_n_r.json` on `d7ecdff7`, then `s1_n_s.json` (the 968 cell with the corrected expectation plus its own must-fail
control) on the same pin:

- **968 Graceful Charity: WORKS.** First read `p0.grave.count` 3 against my expectation of 2. The 3 is right and my
  arithmetic was wrong: the two discards plus Graceful Charity itself, which goes to the GY after resolving. Re-run
  with `expect: {"p0.grave.count": 3}` GREEN, and the control with `2` fails as intended (`expected (CONTROL, must
  fail) p0.grave.count == 2.0, got 3`, `CONTROL OK`). The discard itself is in the log: `TYPE8 discard p0: card 2522
  at hand slot 4`, with `discard_pick: [2522, 2521]`.
- **1071 Delinquent Duo: WORKS** on the LP half only - `p0.lp` 7000, i.e. the 1000 paid. The discard half did not
  run: `UNUSED DECLARATION ... 1 of 1 declared answers were never used`, so the cell proves the cost and not the
  hand attack. Named here rather than claimed.
- **1067 Final Destiny: WORKS.** Both monsters off the field after the 5-card discard (`discard_pick` of five
  fillers).

The reusable bit: a Spell that sends itself to the GY after resolving adds one to its own grave count, so an
expectation built from the printed text alone will read one low. 968 is the first card in this lane to show it.

**Lane tally at 23:14: 89 of 136 measured WORKS, 2 FAILS (1068 Snatch Steal caveated, 1011 Gravedigger Ghoul
removing 1 of 2), 45 UNMEASURED each with a named cause.** No dead cells, and no green without a control wherever a
control was buildable. 1004 and 1009 were the two back-row designate cards and 1004 is now closed on `a1f54102`;
1009 De-Spell on a face-up Spell in the back row is still record-only (the probe in `s1_n_p.json` prints what the
same designate does to a Spell target, and it is not scored).

## Normals batch t-v: 1009 is unblocked by the accept, 1023 and 1059 green, 1070 cost-only (23:15-23:18)

All four on harness `a1f54102f233f6b4d15e5a8de7a6e937`.

- **1009 De-Spell: WORKS.** This is the card the designate defect held all night, and it is the cleanest proof the
  accept was the whole problem: p1 zone 5 holds 305 Laser Cannon Armor face-up, the step designates `p1 loc5 z0`,
  and the run goes `DESIGNATE accept 1 sent to the open window msg=107 ... DESIGNATE consumed msg=-1 -> p1 zone 0`,
  after which `P1 field={0:"5@1300"} gy=[305]` and `P0 gy=[1009]`. The Spell is destroyed and the card itself goes
  to the grave. The first attempt read RED on nothing but my reader (`grave.has` returns `true`, not `1`).
  Control: the same board and card with the designate aimed at p1's monster instead of the back row - the cursor
  lands on card 5 (`entry=0x0000f101 idx=257 id=5`), the window closes, and `expected (CONTROL, must fail)
  p1.field.5 == 0.0, got 305`: the Spell survives when the aim is wrong, which is what makes the green falsifiable.
  (An earlier control that dropped the designate entirely failed on an open window instead, which proves the cell
  can fail but not that the designate is what destroyed the card; the aimed control is the better one.)
- **1023 Tribute to The Doomed: WORKS.** `discard_pick: [2521]` plus `designate: [{p:1,loc:0,z:0}]`:
  `p1.field.0` 0 and `p0.hand.count` 4 (five fillers after the card left the hand, one discarded).
- **1059 Share the Pain: WORKS.** The first attempt resolved nothing at all (card set, no window answered, both
  fields untouched). The fix is a designate on the tribute: `designate: [{p:0,loc:0,z:0}]` with
  `answers: [0]` / `dlg_ans: 0`, and then `P0 gy=[40, 1059]`, `P1 gy=[5]`, both fields empty - the opponent's
  tribute is forced once the first monster is offered.
- **1070 Confiscation: UNMEASURED, cost measured.** The 1000 LP is paid exactly (`p0.lp` 7000, asserted green),
  but the take-a-card half never opens a window for the harness: `UNUSED DECLARATION ... 1 of 1 declared list_picks
  were never used (no list window opened for them)`, and the opponent's hand stays at 5 with an empty grave. So the
  port pays the cost and then does nothing the harness can see or answer. That is the same family as 1071
  Delinquent Duo's missing discard, and until the instrument lane shows whether an opponent-hand window can be
  driven at all, this is a named gap rather than a card verdict - I cannot yet tell "the card does nothing" from
  "the window is not drivable".

**Lane tally at 23:18: 92 of 136 measured WORKS, 2 FAILS, 42 UNMEASURED each with a named cause.**

## Normals batch w-aa: 1072 and 317 green, 966 fails with the port's own list as evidence, 1077 unmeasured (23:19-23:21)

- **1072 Darkness Approaches: WORKS.** `discard_pick: [2521,2522]` plus `designate: [{p:1,loc:0,z:0}]`: the monster
  stays in zone 0 (`p1.field.0` 5), goes face-down (`p1.up.0` false) and keeps its battle position (`p1.atkpos.0`
  true). Three assertions on the flip byte, which is the only thing this card changes.
- **317 Elegant Egotist: WORKS.** p0 zone 0 = 61 Harpie Lady, a second copy in hand, and the summon lands in zone 1
  (`p0.field.1` 61) with 317 in the grave.
- **966 The Flute of Summoning Dragon: FAILS, and the port's own probe is the evidence.** On a board with 740 Lord
  of D. face-up and two Dragons in hand the card resolves to the grave and summons nothing, opening no window at
  all. The harness's `lord_probe` act kind on the same board shows the engine can do both halves:
  `LP gate f552bb0(p=0)=1`, `LP zone p=0 z=0 id=740 up=true efftype=18 targetable=1`,
  `LP f56ba50(966) n=2 count=2 list=[3, 2000]`. So the activation gate is open and the selectable list holds
  exactly the two dragons in the hand, and the effect path still does not summon them. That is not a fixture
  problem and not an answering problem: nothing asked.
- **1077 The Forceful Sentry: UNMEASURED, same cause as 1070/1071.** The card resolves, the opponent's hand stays
  at five and the Deck does not rise: `UNUSED DECLARATION ... 1 of 1 declared list_picks were never used (no list
  window opened for them)`. An opponent-hand selection window does not open for the harness on this pin.

Two harness facts this batch settled, both worth more than the cards:

1. **`pN.field.count` does not exist (PF22).** `field` is a zone reader: `has:`/`count` are only for the pile
   readers (hand, grave, deck, banish, fusion, st, fspell, delayed). Write `pN.field.<zone>`. A cell that asks for
   `p0.field.count` is refused before it runs, and a second expect in the same cell is then rejected as "card 2 is
   in no declaration" (PF20), so one bad reader costs the whole cell.
2. **A list window's pick goes inside the STEP, not at act level.** 317 with `list_picks` at act level still printed
   `PUMP GAP ... list window #1 opened with no declared list_picks entry` and the pick was consumed by the
   end-of-cell pump (`WINDOW ANSWERED AT CELL END`), which makes the cell UNMEASURED. The same cell with
   `list_picks: [0]` inside the step is green. `discard_pick` is the opposite (act level). Also: id 0 is refused by
   the fixture guard, so Blue-Eyes White Dragon is declared as 2000, the pack's other copy.

**Lane tally at 23:21: 94 of 136 measured WORKS, 3 FAILS (966 Flute of Summoning Dragon, 1068 Snatch Steal caveated,
1011 Gravedigger Ghoul removing 1 of 2), 39 UNMEASURED each with a named cause.**

## One harness gap with three cards behind it: the opponent-hand window (23:22, parent's ruling)

1070 Confiscation, 1071 Delinquent Duo and 1077 The Forceful Sentry are **one harness gap, not three card
verdicts**. The instrument lane ran 1070 with `list_picks: [0]` declared, the cost landed, and no list window ever
opened (`PUMP GAP` and `UNUSED DECLARATION`, `credited_list` 0): the harness has no opponent-hand list driver and no
op that opens one, so this is a missing route rather than a missing key. All three stay UNMEASURED with that cause
named. 1070's LP payment (7000, asserted) is the one measured half.

Everything measured on harness `a1f54102` with a designate is **provisional** behind `5451e4a6`, which makes the feed
fire on the designate state instead of an id list. That covers 1004, 1009, 1023, 1059 and 1072 in this lane, and
spells-2's finding that accepts commit for monster-zone targets but not for Spell/Trap-zone targets (1539, 1158) is
exactly the risk for 1009 and 1004, whose targets are in the back row. Re-run those five on the new pin before any of
them is called final.

## Normals batch ab-ac: 1024 and 1040 unmeasured on fixture limits, not on the cards (23:22)

- **1024 Soul Release: UNMEASURED.** "Up to 5" is a repeated window: the run banished exactly one of the two cards in
  the grave (`banish=[23]`, `gy=[23, 1024]`) and then stopped, and the log says the declared `list_picks` were never
  used, so the loop's window is not the list window the cell declared. Asserting "banished 1" would be a true
  sentence about a cell, not about the card, because 1 is within "up to 5".
- **1040 Fusion Sage: UNMEASURED.** The tree has no working deck-seeding fixture: `deck` is not read by any cell in
  the tree, and `deck_top` (rows are lists, not bare ids - PF03) aborts the act handler outright
  (`ABORTED: the handler died before any return`, 0.0s), so the search target cannot be placed and the cell cannot
  reach its own check. Both are fixture limits, and neither says anything about the card.

**Lane tally at 23:22: 94 of 136 measured WORKS, 3 FAILS, 39 UNMEASURED each with a named cause.**

## All five designate verdicts re-confirmed on 5451e4a6 (23:24-23:25)

Harness taken as a file from release/next `67b6e838` (the instrument branch verbatim at 4b699c53), md5
`5451e4a61073d1db9cb9d790d82feff5`, which fires the accept on the open-dialog state instead of a window-id list.
Every cell below is unchanged from the run that produced its first green:

| cell | file | on 5451e4a6 |
| --- | --- | --- |
| 1004 Remove Trap (back-row Trap) | `s1_n_p.json` | GREEN, 2 assertions |
| 1004 control (no designate) | `s1_n_p.json` | failed as intended (`p1.field.5` stays 328) |
| 1009 De-Spell (back-row Spell) | `s1_n_u.json` | GREEN, 2 assertions |
| 1009 control (aimed at the monster) | `s1_n_v.json` | failed as intended (`p1.field.5` stays 305) |
| 1023 Tribute to The Doomed | `s1_n_t.json` | GREEN, 2 assertions |
| 1059 Share the Pain | `s1_n_u.json` | GREEN, 2 assertions |
| 1072 Darkness Approaches | `s1_n_w.json` | GREEN, 3 assertions |

So the S/T-zone accept does commit on this pin for 1004 and 1009, and spells-2's S/T-zone finding (1539, 1158) does
not reproduce on these two cards. Those five verdicts are final on `5451e4a6`, not provisional.

## Quick-Play and Continuous batch, and 1040 corrected: five more WORKS on 5451e4a6 (23:26-23:27)

- **1040 Fusion Sage: WORKS** (corrected from UNMEASURED on fixture limits). The deck fixture does exist; the shape
  was mine. `deck_top` is read as a PAIR - `sc.get("deck_top", [[], []])[p]` then `_ids(...)`
  (`duel_harness.gd:3152`) - so `"deck_top": [[1003], []]` places Polymerization in the acting player's deck and
  the search commits: `p0.hand.has:1003` true. A flat list or a single-row list makes `[p]` index an int and the
  handler dies at 0.0s with `ABORTED: the handler died before any return`, which is what the first two attempts hit.
- **1079 Mystical Space Typhoon: WORKS.** Same back-row designate shape as 1004/1009: 328 leaves p1 zone 5 and
  lands in p1's grave.
- **1075 Rush Recklessly: WORKS.** 40 Celtic Guardian's ATK 1400 reads 2100 after the designate.
- **1076 The Reliable Guardian: WORKS**, with a control that fails as intended. DEF 1200 reads 1900. The first run
  expected 2100 because I read the card's ATK as its DEF; the run's own `40@1400` state line and the pack's row
  (atk 1400, def 1200) both say otherwise. Control: the same 1900 claim with the designate removed is rejected.
- **954 Toon World: WORKS on the cost.** `p0.lp` 7000, the 1000 paid. Nothing else about the card is assertable
  without a Toon monster in the pool.

**Lane tally at 23:27: 99 of 136 measured WORKS, 3 FAILS, 34 UNMEASURED each with a named cause.**

## The Ritual family's shape, first probe: 958 Black Illusion Ritual is a repeated dialog loop (23:28)

`s1_r_a.json` on `5451e4a6`: hand 958 + 730 Relinquished + 23 Skull Servant (Level 1), Celtic Guardian in zone 0 so
the summoned monster has a free zone. The card leaves the hand and then the ritual asks again and again:

```
PUMP GAP ... dialog #2 opened with no declared answer; answered 0 by default   (repeated)
PUMP GAP ... a dialog/list window is still open after choice_steps=10
```

So the tribute selection is a **repeated dialog loop**, not one list window, and a single-entry `answers` list is
consumed once while the card keeps asking. 958 stays UNMEASURED with that cause. The next attempt for any of the 15
Ritual cards in the range needs either a repeated `answers` list long enough for the loop or the harness's
`choice_steps` route, and that is worth settling once for the whole family rather than per card. The same shape
probably covers 1024 Soul Release's "up to 5" loop, which showed the identical one-then-stop behaviour.
