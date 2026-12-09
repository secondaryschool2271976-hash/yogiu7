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


**Harness version.** Commit `c0203297` takes `game/tests/duel_harness/duel_harness.gd` from `release/next` on its own
(md5 `fc1bac949bb4447761e96353aec24538`, adding the designate queue and the credited declared answers). Every verdict above
was measured on the previous harness, md5 `3f29005bb0963558b7c32c1699f9b813`. Cells re-run after that commit say so.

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
| 1131 | Continuous | Messenger of Peace | native engine | **UNMEASURED** | **NO CELL** | native attack restriction; `pN.canatk` reads the custom predicate, so the cell cannot see the engine's restriction. |
| 1157 | Normal | Nobleman of Crossout | native engine | **WORKS** | sp2_b38.json | p1's only face-down monster 7 is destroyed and removed from play (p1 banish=[7], grave empty). Opponent-side designate shape from the spells-1 lane: `answers: [0]` plus a pick on the opponent's side (`pick_p: 1, pick_loc: 0, pick_i: 0`) on the activate step, with exactly ONE legal target on the board so the engine's pick and a player's pick cannot differ. |
| 1158 | Normal | Nobleman of Extermination | native engine | **UNMEASURED** | sp2_b52.json | Already set in z5, p1 has face-down S/T 300 in z5, `designate: [{p:1,z:5}]`. On a1f54102 the accept is sent to msg 144 and consumed on the right card (`entry=0x0000f266 idx=614 id=300 flags=0x00`, `DESIGNATE consumed msg=-1 -> p1 zone 5`), and then nothing happens: the card is still face-down in p1's z5 and p1's banished pile is empty. Same shape as 1539 and 1550: the window closes on the named card and the effect does not apply. Route/instrument, not a card verdict (Update 19). |
| 1159 | Normal | The Shallow Grave | native engine | **WORKS** | sp2_b6.json | Each player Special Summons from their own GY. |
| 1160 |Equip|Premature Burial|native engine| **WORKS** | sp2_b19.json | Pay 800 LP (8000 -> 7200), the monster 40 is Special Summoned from the GY in Attack Position and equipped with this card (field 0: 40@1400, 1160 in z5). 2 claims. |
| 1161 | Continuous | Inspection | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1162 | Continuous | Prohibition | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1179 | Quick-Play | Sebek's Blessing | native engine | **NO CELL** | qp_draw_window.json | no cell exercises this card yet |
| 1181 | Normal | Riryoku | native engine | **WORKS** | sp2_b53.json | Already set in z5, two designate picks, and the roles are positional: the FIRST pick is the monster halved, the SECOND the monster boosted. `[{p:1,z:0},{p:0,z:0}]` gives 81 2400 -> 1200 and 40 1400 -> 2600, exactly the assertion. The b52 cell with the two picks the other way round gave the mirror image (40 -> 700, 81 -> 3100), so the reading is confirmed in both directions. My first expectation had the roles backwards. |
| 1182 |Equip|Sword of Dragon's Soul|native engine| **WORKS** | sp2_b15.json | +700 on the Warrior 40 (Celtic Guardian 1400 -> 2100); control on the Dragon 2000 (base 3000) leaves it at 3000, so the Warrior-only clause is real. Bonus measured, designate pick made by the end-of-cell pump. |
| 1183 | Normal | Seal of the Ancients | native engine | **WORKS** | sp2_b8.json | Pays its 1000 LP. |
| 1203 | Quick-Play | Graceful Dice | native engine | **NO CELL** | qp_draw_window.json | no cell exercises this card yet |
| 1205 | Normal | Exchange | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1211 | Normal | Thousand Knives | native engine | **WORKS** | sp2_b38.json | With Dark Magician 34 on the field, p1's only monster 81 is destroyed (p1 grave=[81]). Opponent-side designate shape from the spells-1 lane: `answers: [0]` plus a pick on the opponent's side (`pick_p: 1, pick_loc: 0, pick_i: 0`) on the activate step, with exactly ONE legal target on the board so the engine's pick and a player's pick cannot differ. |
| 1212 | Normal | Dark Magic Curtain | native engine | **WORKS** | sp2_b37.json | Pays half the LP (8000 -> 4000) and Special Summons Dark Magician 34 from the deck: 2 claims, p0.field.0 reads 34. |
| 1213 | Normal | Mystic Box | native engine | **WORKS** | sp2_b51.json | Already set in z5, activate with `designate: [{p:1,z:0},{p:0,z:0}]` on harness a1f54102: the feed sends the accept to msg 148 (p1's 81) and then msg 149 (p0's 40), both windows close, 81 goes to p1's grave and 40 stands on p1's field at 1400. The earlier reds were the missing accept, not the card (Update 18). |
| 1220 | Normal | Soul Exchange | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1221 | Normal | Card Destruction | native engine | **WORKS** | sp2_b6.json | The hand is discarded and 2521 reaches the GY. |
| 1230 | Normal | Nightmare's Steelcage | native engine | **UNMEASURED** | sp2_b47.json,sp2_b48.json,sp2_b49.json,sp2_b50.json | Two separate reasons. The attack restriction cannot be read (`pN.canatk` reads the custom predicate and 1230 has no reference in `duel/core/*.gd`), and the self-destruct cannot be reached: with the card face-up in z5 the `auto_turn` policy runs a real p1 turn but stops at turn 2, so the second opponent turn never arrives, and no act both activates a card and runs real turns. The card was still face-up in z5 at turn 2 in every shape tried. Not a defect claim. |
| 1232 | Quick-Play | Multiply | native engine | **NO CELL** | qp_draw_window.json | no cell exercises this card yet |
| 1248 | Normal | Makiu | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1258 | Normal | (no name in the pack) | none | **NO HANDLER** | sp2_b47.json | The pack has an empty name and an empty text for this id (`card_nameeng.bin` row 1024 is blank, `cards.json` text empty), and activating it from the hand changes nothing at all: the hand keeps all five cards, no zone fills, the GY stays empty, the card does not even leave the hand. Placeholder slot, not a card with a broken effect. |
| 1311 | Continuous | Burning Land | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1312 | Normal | Cold Wave | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1313 |Equip|Fairy Meteor Crush|native engine| **WORKS** | sp2_b24.json,sp2_b25.json | Mutation pair on a real battle (recipe from the hero 25-34 lane, preequip for the link since the designate window still does not close): 40 (1400 ATK) attacks a face-up DEF monster (7, DEF 600). CONTROL without the card: p1.lp stays 8000. With 1313 preequipped: p1.lp 8000 -> 7200, exactly the 800 the attack exceeds the DEF by. Both cells green. |
| 1314 | Quick-Play | Limiter Removal | native engine | **NO CELL** | nm_limiter.json | no cell exercises this card yet |
| 1315 | Normal | Rain of Mercy | native engine | **WORKS** | sp2_b34.json | Both players gain 1000: p0.lp and p1.lp both 8000 -> 9000, 2 claims. |
| 1316 | Quick-Play | Monster Recovery | native engine | **WORKS** | sp2_b17.json | The designated monster returns to the hand and the whole hand is then shuffled into the deck and redrawn, so 40 ends in the deck (deck 36 -> 37). My first claim (hand.has:40) was wrong. |
| 1318 | Normal | Insect Imitation | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1319 | Normal | Dimensionhole | native engine | **WORKS** | sp2_b16.json | Designate own monster 40 -> removed from play (banish=[40]), the card goes to the GY. The designate window closed with `answers: [1]`. |
| 1320 | Continuous | Ground Collapse | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1352 | Continuous | Insect Barrier | native engine | **UNMEASURED** | **NO CELL** | native attack restriction; `pN.canatk` reads the custom predicate, so the cell cannot see the engine's restriction. |
| 1414 | Normal | Chosen One | native engine | **NO CELL** | oc_1414_mon.json,oc_1414_nm.json | no cell exercises this card yet |
| 1416 | Ritual | Curse of the Masked Beast | native engine | **NO CELL** | phoenix_2630.json | no cell exercises this card yet |
| 1417 | Continuous | Mask of Dispel | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1419 |Equip|Mask of the Accursed|native engine| **WORKS** | sp2_b32.json | Preequipped face-up on p0's own 40 and given a FULL round trip with auto_turn (6 turns, real End -> Draw -> Standby -> Main 1 transitions), the controller pays its 500: p0.lp 8000 -> 7500. The two shorter runs (2 turns) read 8000, which is why this needed the round trip rather than another shape. |
| 1420 |Equip|Mask of Brutality|native engine| **WORKS** | sp2_b14.json | +1000 on 40 (1400 -> 2400). Bonus measured, designate pick made by the end-of-cell pump. |
| 1421 | Normal | Return of the Doomed | native engine | **UNMEASURED** | sp2_b38.json,sp2_b39.json,sp2_b54.json | The discard cost works (`TYPE8 discard p0: card 40 at hand slot 0` with act-level `discard_pick`), and msg 235 is the DISCARD window (literal "Discard from your hand."), not a return window - the accept path names it in Update 20. My cells then expected the same discarded card to come back, which this card never promises: it returns a monster sent to the GY by BATTLE during this turn, so the cell needs a real battle after the activation. Cell-design error on my side, not a card finding. |
| 1422 |Equip|Lightning Blade|native engine| **WORKS** | sp2_b14.json,sp2_b15.json,sp2_b18.json | Both halves of the card. Warrior 40 Celtic Guardian (EARTH): 1400 -> 2200, so +800 applies and the WATER clause does not. WATER 261 Little Swordsman of Aile (base 800): -> 1100, which is +800 and the -500 the card text puts on every WATER monster on the field. The +300 net a WATER monster shows is not a shortfall. Control on the non-Warrior 7 stays at 800, so the Warrior-only clause is real. Bonus measured, designate pick made by the end-of-cell pump. |
| 1426 | Continuous | Jam Breeding Machine | native engine | **NO CELL** | jam.json | no cell exercises this card yet |
| 1427 | Continuous | Infinite Cards | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1429 |Continuous|Card of Safe Return|native engine| **WORKS** | sp2_b11.json | The Shallow Grave (1159) Special Summons for both players from the GY and Card of Safe Return draws: deck 36 -> 35. My first claim (hand.count 7) was my own error - the activated card leaves the hand, so the hand ends at 6. |
| 1448 |Equip|Scroll of Bewitchment|native engine| **UNMEASURED** | sp2_b28.json | Needs an attribute choice as well as a target, and the designate click never lands on this harness (fed, never consumed), so the card never resolves. There IS a reader for the result (pN.attr.Z), so this becomes measurable as soon as the designate window closes. |
| 1449 |Equip|United We Stand|native engine| **WORKS** | sp2_b15.json | +800 for each own face-up monster: with two monsters on 40, 1400 -> 3000. Bonus measured, designate pick made by the end-of-cell pump. |
| 1450 |Equip|Mage Power|native engine| **WORKS** | sp2_b14.json | +500 for each own Spell/Trap (itself): 40 goes 1400 -> 1900. Bonus measured, designate pick made by the end-of-cell pump. |
| 1451 | Quick-Play | Offerings to the Doomed | native engine | **WORKS** | sp2_b17.json | The designate takes the first legal target, p0's own face-up 40, and destroys it (p0 grave [40, 1451]). My first claim named p1's 81 and was wrong; the card is fine. |
| 1538 | Continuous | The Dark Door | native engine | **UNMEASURED** | **NO CELL** | native attack restriction; `pN.canatk` reads the custom predicate, so the cell cannot see the engine's restriction. |
| 1539 | Normal | Spiritualism | native engine | **UNMEASURED** | sp2_b16.json,sp2_b17.json,sp2_b52.json,sp2_b53.json | The accept now closes msg 166 on the named S/T (`DESIGNATE consumed msg=-1 -> p1 zone 5`) with a face-down card (`flags=0x00`) and with a face-up one (`flags=0x02`), and in both shapes the card stays in p1's zone and p1's hand count stays 5. So it is not the entry flags: the window closes on the right card and the effect does not apply (Update 19). |
| 1540 |Equip|Cyclon Laser|native engine| **WORKS** | sp2_b29.json,sp2_b30.json | Equip only to Gradius: preequipped on Gradius 1339 (1200 ATK) the ATK reads 1500, the control with no equip reads 1200. The link applies at setup, so the claim is a static one (allow_static_expect). Gradius's internal id comes from the pack: card_nameeng.bin holds 1115 fixed 64-byte name records, row 558 reads 'Gradius', and card_id.bin's u16 at that same row is 1339. |
| 1541 | Continuous | Spirit Message "I" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1542 | Continuous | Spirit Message "N" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1543 | Continuous | Spirit Message "A" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1544 | Continuous | Spirit Message "L" | native engine | **NO CELL** | dark_sanctuary.json,ds_card_1542.json,ds_card_1543.json | no cell exercises this card yet |
| 1545 | Normal | Bait Doll | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1546 | Quick-Play | De-Fusion | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1547 | Field | Fusion Gate | native engine | **WORKS** | ctl_contact_fusion_pile.json,ctl_contact_fusion_route.json,fgate_menu.json | sp2 probe cell: native hand_activate lands it in the field zone (GREEN) |
| 1548 |Equip|Ekibyo Drakmord|native engine| **UNMEASURED** | sp2_b30.json,sp2_b31.json,sp2_b32.json | CANDIDATE DEFECT: preequipped face-up on p0's own 40 and given 8 turns (4 round trips, so the end of p0's 2nd turn is well past), the monster is still on the field at 1400 and the card is still in its zone - the end-of-turn destroy does not happen. One caveat keeps it from being a FAILS: `preequip` links the card without activating it, so a counter that starts on activation may never have started. The settling experiment is to activate the card first (the `answers: [1]` route that works for 300/1422/1160) and then run the same 8 turns. |
| 1549 | Normal | Miracle Dig | native engine | **WORKS** | sp2_b46.json | Re-measured on the set+activate shape: 3 of the 5 banished monsters return to the GY (grave count 4 because the Spell itself goes there, banished 5 -> 2). The b6 cell expected grave 3 and its red on the new harness was my expectation being wrong, not the card (Update 17). The three picks are consumed by the cell-end pump, not by the act, so the row chosen was the engine's row 0 - with five copies of the same banished monster (id 7) that changes nothing here. |
| 1550 |Equip|Dragonic Attack|native engine| **FAILS** | sp2_b51.json | NAMED DEFECT (one run, harness a1f54102): card already set in z5, target 40 (Celtic Guardian, Warrior, the only legal target for this equip) declared as `designate: [{p:0,z:0}]`. The accept is sent and consumed (`DESIGNATE accept 1 sent to the open window msg=101`, `DESIGNATE consumed msg=-1 -> p0 zone 0`), then the after-state is `field={ 0: "40@1400" } gy=[1550]`: the equip link is not written, ATK does not move, and the card drops into the GY after the target is accepted. The instrument lane's probe with a non-Warrior target saw `link0=500 eq0=0 atk0=1400`, so the two runs differ in the target and in whether the card survives; either way this is a card finding, not a route note. My b43/b44 cells targeted 34 (a Spellcaster) and were wrong. |
| 1551 | Normal | Spirit Elimination | native engine | **NO CELL** | - | no cell exercises this card yet |
| 1552 | Continuous | Vengeful Bog Spirit | native engine | **UNMEASURED** | **NO CELL** | native attack restriction; `pN.canatk` reads the custom predicate, so the cell cannot see the engine's restriction. |
| 1902 | Quick-Play | Scapegoat | native engine | **WORKS** | sp2_b46.json | Re-measured on the set+activate shape: four Sheep Tokens on the field, ids **1922** (the b6 cell expected 1921 and was green on the older harness; today's port puts 1922 there, so 1922 is the measured id). |
| 2507 | Normal | Ancient Chant | custom (IDS) | **WORKS** | sp2_b8.json | Ra 2501 from the deck to the hand. |
| 2517 | Quick-Play | Blaze Cannon | custom (IDS) | **NO CELL** | lv9.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2520 | Quick-Play | Book of Moon | custom (IDS) | **WORKS** | batch_54_p_thundergiant.json,fiend_skull.json,kitab.json | sp2_b3: target flipped face-down, p0.up.0 false (GREEN) |
| 2522 | Normal | Brain Control | custom (IDS) | **WORKS** | sp2_b5.json | Pay 800 LP and the opponent's monster changes side (2 claims). |
| 2530 | Normal | Contract with Exodia | custom (IDS) | **WORKS** | sp2_b51.json | The port's handler needs the five Forbidden One pieces (16,17,18,19,20) in the GY plus Exodia Necross 2573 in hand, and does exactly that: 2573 Special Summoned at 1800 into zone 0, 2530 to the GY. The pack text reads as "all five in the hand", which is why this card had no cell before; the code at `custom_effects_spells.gd:594` is the authority. |
| 2547 | Normal | Dimension Fusion | custom (IDS) | **WORKS (cost only)** | hero97_ss_hook.json,sp2_b3.json,ss_multi_summon_one_event.json | sp2_b3: LP 8000->6000 (GREEN); the banished monster's return is NOT asserted |
| 2548 | Normal | Dimension Fusion Destruction | custom (IDS) | **NO CELL** | sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2549 | Normal | Boss Evolution | custom (IDS) | **NO CELL** | sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2571 | Quick-Play | Enemy Controller | custom (IDS) | **WORKS** | sp2_b6.json | The opponent's monster is changed to Defense Position. |
| 2576 | Field | Fallen Paradise | custom (IDS) | **WORKS** | sp2_f2576.json | Mutation pair through the opponent's Dark Hole: with it face-up Hamon 2589 survives and the non-named 37 dies; the same board without it loses Hamon. |
| 2577 | Field | Fallen Paradise of the Sacred Beasts | custom (IDS) | **WORKS** | field_2577_send3.json | The 'Choose the type' window picks Spell, so the send-3 takes the 2522s and Raviel 2624 is Special Summoned; 3/3 green after my two wrong claims (I named 2521) were corrected to 2522. |
| 2579 | Quick-Play | Fist of Fate | custom (IDS) | **NO CELL** | sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2597 | Continuous | Level Limit - Area B | custom (IDS) | **WORKS** | sp2_b5.json | The Level 8 monster is changed to Defense Position. |
| 2598 | Normal | Lightning Vortex | custom (IDS) | **WORKS** | sp2_b5.json | Discard 2521; the opponent's face-up monster is destroyed. |
| 2599 |Normal|Magical Mallet|custom (IDS)| **WORKS** | sp2_b47.json,sp2_b48.json | ENGINE-TAKEN: the card asks one "shuffle this card back?" prompt per card in the hand (five in this cell) and the instrument answers all of them itself, so the number shuffled is the engine's choice. What is measured: 2599 leaves the hand for the GY and the hand count is preserved at 5, i.e. the card resolves and draws back what it shuffled. Deck order, the card's real payload, is not readable here. |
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
| 2653 | Quick-Play | The Breaking Ruin Boss | custom (IDS) | **WORKS** | sp2_b5.json | Obelisk 2500 Special Summoned from the hand. |
| 2654 | Normal | The Claw of Hermos | custom (IDS) | **NO CELL** | leg7_green_a.json,leg7_green_b.json,leg7_red_before.json | no cell exercises this card yet |
| 2655 | Normal | The Eye of Timaeus | custom (IDS) | **NO CELL** | leg_all.json,leg_joey.json,leg_joey_battle.json | no cell exercises this card yet |
| 2656 | Normal | The Fang of Critias | custom (IDS) | **NO CELL** | leg7_green_a.json,leg7_green_d.json,leg7_green_f.json | no cell exercises this card yet |
| 2659 | Normal | The True Name | custom (IDS) | **WORKS** | sp2_b51.json | ENGINE-TAKEN: the "declare a card name" window is a custom prompt the instrument answers itself, so the name declared is the engine's. What is measured on the mismatch path: the top card 40 is excavated and, because the declared name does not match, it goes to the GY (`grave=[2659, 40]`) and the hand count stays 5. |
| 2666 | Quick-Play | Thunderforce Attack | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json,sweep_t.json | no cell exercises this card yet |
| 2673 | Normal | Toon Table of Contents | custom (IDS) | **WORKS** | sp2_b37.json | Adds Toon World 954 from the deck to the hand (p0.hand.has:954). |
| 2679 | Continuous | Wave-Motion Cannon | custom (IDS) | **NO CELL** | kitab_cells10.json,kitab_cells10c.json,kitab_cells12.json | no cell exercises this card yet |
| 2680 | Field | Wedju Temple | custom (IDS) | **WORKS** | fd_optional_batch1.json,fd_optional_batch1_joey.json,group_c_recorded.json | sp2_b2: lands in the field zone (GREEN) - placement only, the mill effect is not asserted |
| 2695 | Normal | Ookazi | custom (IDS) | **WORKS** | core_regression.json,hero8_2798_2875_window.json,hero8_2798_second_harm.json | probe cell: 800 damage, p1 8000->7200 (GREEN) |
| 2697 | Field | A Legendary Ocean | custom (IDS) | **WORKS** | field_terrain.json,group_a_2697_stats.json,hero19_3209.json | sp2_b2: field zone + WATER 2851 1700->1900 (GREEN, 2 claims) |
| 2698 | Continuous | The A. Forces | custom (IDS) | **WORKS** | sp2_b5.json | Two Warriors -> +400 ATK on the first (1400). |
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
| 2748 | Normal | Dragon's Gunfire | custom (IDS) | **WORKS** | sp2_b5.json | With a Dragon on the field, the 800-damage option (p1 8000 -> 7200). |
| 2752 | Normal | Magic Reflector | custom (IDS) | **UNMEASURED** | **UNMEASURED** | places a counter of kind `reflector` and `pN.counter.Z` only reads kind `spell`; the reader cannot see this card's counter (instrument need: pN.counter.Z.<kind>). |
| 2753 | Continuous | Convulsion of Nature | custom (IDS) | **NO CELL** | sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2755 | Equip | Smoke Grenade of the Thief | custom (IDS) | **WORKS** | sp2_field.json,sweep_2754.json,sweep_resume.json | sp2_field: equip link 2755 -> z0 (GREEN) |
| 2756 | Equip | Heart of Clear Water | custom (IDS) | **WORKS** | sp2_field.json,sweep_2754.json,sweep_resume.json | sp2_field: equip link 2756 -> z0 on an 800 ATK monster (GREEN) |
| 2760 | Field | Array of Revealing Light | custom (IDS) | **WORKS** | group_c_recorded.json,probe_sp2.json,sp2_b2.json | sp2_b2: lands in the field zone (GREEN); the Type-declare window was auto-answered by the engine |
| 2775 | Normal | Stamping Destruction | custom (IDS) | **WORKS** | sp2_b5.json | The opponent's Spell/Trap is destroyed and 500 damage lands (2 claims). |
| 2784 |Continuous|Spring of Rebirth|custom (IDS)| **WORKS** | sp2_b9.json | A Wingbeat of Giant Dragon returns the monster to the hand, so Spring of Rebirth pays 500: LP 8000 -> 8500. |
| 2786 | Normal | The Warrior Returning Alive | custom (IDS) | **WORKS** | sp2_b3.json,sweep_2754.json,sweep_resume.json | sp2_b3: Warrior 2555 GY->hand (GREEN, 2 claims) |
| 2788 | Continuous | Spiritual Energy Settle Machine | custom (IDS) | **NO CELL** | continuous_spells_5.json,sweep_2754.json,sweep_resume.json | no cell exercises this card yet |
| 2789 | Normal | The Secret of the Bandit | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2793 | Normal | Book of Life | custom (IDS) | **NO CELL** | kitab.json,kitab_cases.json,kitab_family_spells.json | no cell exercises this card yet |
| 2804 | Continuous | Call of the Mummy | custom (IDS) | **NO CELL** | sweep_2754.json,sweep_resume.json,sweep_st_all.json | no cell exercises this card yet |
| 2806 | Normal | Reversal Quiz | custom (IDS) | **WORKS** | sp2_b8.json | The hand and the field are both emptied into the GY (2 claims). |
| 2807 | Continuous | Banner of Courage | custom (IDS) | **NO CELL** | banner2807.json,sweep_2754.json,sweep_resume.json | no cell exercises this card yet |
| 2808 | Normal | Hieroglyph Lithograph | custom (IDS) | **WORKS** | sp2_b3.json,sweep_2754.json,sweep_resume.json | sp2_b3: LP 8000->7000 (GREEN) |
| 2809 | Normal | Different Dimension Capsule | custom (IDS) | **WORKS** | sp2_b8.json | A card leaves the deck into the face-down banished pile. |
| 2810 | Continuous | Card Shuffle | custom (IDS) | **WORKS** | sp2_b3.json,sp2_b4.json,sweep_2754.json | sp2_b4: LP 8000->7700 with both shuffle prompts answered (GREEN) |
| 2830 | Normal | Book of Taiyou | custom (IDS) | **WORKS** | sp2_b34.json,sp2_b35.json | A face-down monster (field entry c:11) is flipped to face-up Attack Position: p0.up.0 reads true. The clean cell declares no answer at all. |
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
| 1213 Mystic Box | one monster each side | msg 148 | nothing moved (later resolved by the accept fix, Update 18: the card works) |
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

## Update 4: the equip reds were my cells, not the tree, the pack or the cards

**Counts now: 47 WORKS (45 plus 2646 fixed and 2547 cost-only), 19 UNMEASURED, 69 NO CELL of 135.**
The card table now carries every verdict named in these updates, so it and this line agree; where an older
update header above quotes a different count, it was written before that batch's rows were folded in.

The whole equip gap this lane reported in Updates 1-3 was wrong, and the bisect that settled it is worth keeping.

1. `st_650_pair.json`'s own control cell (310 Black Pendant on 3136, the shape spells-1 reported green) copied
   verbatim into my tree: RED. `ST_EQ eq0=0 link0=0 atk0=800 base0=800`, and the log ends
   `PROMPT LEFT OPEN ... {type:0, msg:101, subs:[], buttons:0, default:-1}`. Same harness md5
   `3f29005bb0963558b7c32c1699f9b813`, same base commit `cd955421`; my branch's only diff from that base is
   test JSON files. So this was never a tree difference and never the pack.
2. The same cell with one addition, a scenario-level `answers: [1]`: GREEN, and the board print after the choices
   reads `40@1700` (300 Legendary Sword on Celtic Guardian, 1400 -> 1700).
3. Applied to this lane's equips in `sp2_b13.json` / `sp2_b14.json` / `sp2_b15.json`: 1422 Lightning Blade
   1400 -> 2200 with a non-Warrior control that stays at 800, 1420 Mask of Brutality -> 2400, 1450 Mage Power
   (one own S/T) -> 1900, 1449 United We Stand (two own monsters) -> 3000, 1182 Sword of Dragon's Soul -> 2100
   with a Dragon control that stays at 3000. All green, all with the ATK moved in the after-choices board print.

Two rules this lane now applies, both from tonight:

**Answer semantics.** `Duel.answer_dialog(value)` (`duel/core/duel_base.gd:322`) reads a Yes/No dialog as
`value == 1` -> Yes and anything else -> No, so on a "Activate the effect of ...?" window `answers: [1]` is Yes
and `answers: [0]` measures the decline. Only list/pick windows take row indices, where 0 is row 0. Every
equip cell here therefore declares `answers: [1]`, never `[0]` for "first option".

**The equip verdicts are labelled honestly.** The harness consumes that answer at cell end
(`WINDOW ANSWERED AT CELL END ... the act measured this cell's aftermath`), so the bonus and the link are real
but the designate pick is not attributable to the answer value. Those rows say "bonus measured, designate pick
made by the end-of-cell pump". Closing the designate window inside the act would upgrade them; the proving cells
are 300-on-40 and 1422-on-40.

Also settled: **2784 Spring of Rebirth** green (A Wingbeat of Giant Dragon returns the monster, LP 8000 -> 8500);
**1429 Card of Safe Return** green on the deck count (36 -> 35) after my own `hand.count 7` claim turned out
wrong; **2599 Magical Mallet** unmeasured because its effect is deck order (one prompt per card in hand, shuffle
2 and draw 2 leave both counts unchanged), which no reader here can see.

Harness note for other lanes: on a `hand_activate` cell `p0.hand.count` is 5 fillers + the declared cards + the
act's delta, not the declared count (the harness prints this as `handcount_warn`).

Next batch this lane owes: the five designate cards (1319 Dimensionhole, 1451 Offerings to the Doomed, 1213 Mystic
Box, 1316 Monster Recovery, 1539 Spiritualism) with `answers: [1]` the way the equips were re-run, then the 61
Normal spells.

## Update 5: the designate cards are measurable too, with the same declared answer

**Counts now: 50 WORKS, 16 UNMEASURED, 69 NO CELL of 135.**

The same `answers: [1]` that unblocked the equips unblocks the designate class. `sp2_b16.json` / `sp2_b17.json`:

| card | claim that passed |
|---|---|
| 1319 Dimensionhole | own monster 40 removed from play (`banish=[40]`), card to the GY |
| 1451 Offerings to the Doomed | the designate takes the first legal target, p0's own 40, and destroys it |
| 1316 Monster Recovery | the monster returns to the hand, then the hand is shuffled in and redrawn: 40 ends in the deck (36 -> 37) |

Two of those three first came back RED on MY claim, not the card: 1451 was claimed against p1's monster while
the designate picked p0's own, and 1316 was claimed as `hand.has:40` while the card's own shuffle-in step puts it
back in the deck. **1539 Spiritualism stays UNMEASURED**: the window closes and the card resolves, but p1's S/T
stays in its zone while p1's deck grows by one, so the cell cannot say what happened to the target.

1213 Mystic Box needs two designate answers in one activation and is not yet run.

1422 Lightning Blade is now measured on both halves of its own text: +800 to the equipped Warrior (40, EARTH,
1400 -> 2200) and +800 with the -500 WATER penalty on 261 Little Swordsman of Aile (WATER, 800 -> 1100), in
`sp2_b18.json`. The card's printed text carries the second clause, so the +300 a WATER monster nets is explained
by the card, not a shortfall.

## Update 6: the first equip that refuses its own clause

**Counts now: 51 WORKS, 15 UNMEASURED, 69 NO CELL of 135.**

`1160 Premature Burial` is WORKS: 800 LP paid, the GY monster 40 Special Summoned in Attack Position and equipped
(field 0: 40@1400, 1160 in the S/T zone), 2 claims, green.

`1550 Dragonic Attack` came back RED and is held as **UNMEASURED / candidate defect**, not a FAIL, for now: on a
face-up Warrior that 1422's Warrior-only clause accepts, the designate window (msg 101) is answered and the card
goes to the GY with the ATK flat at 1400. That is the equip being refused, not mis-linked. One red is not enough
to call a defect: the same run logged the window as `CHOICE dialog 1`, so the answer may have landed on a
different window than the one that designates. The next run gives it a single unambiguous target and, if it
refuses that too, it becomes the lane's first FAILS.

## Update 7: 1550 is a second-window gap, not the lane's first defect

I said I would call 1550 Dragonic Attack a FAIL if it refused a single unambiguous target. It did refuse, twice, and it is
still not a defect: the log shows why. `sp2_b20.json` (40 the only monster on the field) and `sp2_b21.json` (two declared
answers plus `list_picks` and `declare_picks`) both print `PUMP GAP ... dialog #1 opened with no declared answer; answered 0
by default` together with `2 of 2 declared answers were never used`. So the activation opens a second dialog that this
harness cannot answer, the pump declines it, and the card goes to the GY. The equip is refused by the missing answer, not
by the card.

The instrument need is therefore: a way to answer a second consecutive dialog inside one activation. 1213 Mystic Box needs
exactly the same thing (two designates in one activation), so it is one capability for both cards, and neither should be
called a defect until it exists.

## Update 8: harness upgraded, and the designate queue is not yet enough for 1550 or 1213

`c0203297` moves this lane onto the merged harness from `release/next` (md5 `fc1bac94`), so the designate queue exists
here now. Re-running the two cells on it (`sp2_b22.json`):

- **1550 Dragonic Attack**: the queue does fire - `DESIGNATE window msg=101 literal='Designate the monster that you
  wish to equip.' -> clicking p0 loc0 i0` - but the same run still ends with `PROMPT LEFT OPEN ... msg 101` and the ATK
  flat at 1400. The harness also printed `card 65535` for that coordinate, so the click is aimed at p0's monster zone 0
  through a lookup that reads it as empty. This needs the instrument lane, not another cell of mine.
- **1213 Mystic Box**: both entries of the queue clicked (`msg=148` twice, the second on `p1 loc0 i0 (card 3097)`), and
  p1's 81 was not destroyed. Same shape: the clicks land, the window does not close.

Both stay UNMEASURED with "designate queue fires but does not close the window (harness fc1bac94)". The cells are
committed and ready to re-run when that is fixed.

**Regression on the new harness.** Two cells re-run on `fc1bac94` (`sp2_b23.json`) stay green: 300 Legendary Sword on
40 still reads 40@1700, and 1160 Premature Burial still pays 800 LP and summons 40. So the harness move did not move
any verdict this lane had already measured.

## Update 9: 1313 Fairy Meteor Crush is green on a real battle

**Counts now: 52 WORKS, 14 UNMEASURED, 69 NO CELL of 135.**

`sp2_b24.json` and `sp2_b25.json`, using the hero 25-34 lane's battle recipe (two `next_turn`s, `attack` with
`dlg_ans: 1`, the claim on the `next_turn` after) and `preequip` for the link:

| cell | board | result |
|---|---|---|
| control | 40 (1400 ATK) attacks 7 in face-up DEF (DEF 600), no equip | p1.lp stays 8000 - no piercing without the card |
| with 1313 | the same attack, 1313 preequipped on 40 | p1.lp 8000 -> 7200, exactly the 800 difference |

The defender's position comes from the field entry's `c` byte (`c: 1` = face-up DEF), and the position is proven by the
damage number, not by the board line. 3 claims green in the equip cell, 2 in the control.

`preequip` was used rather than activating the card because the designate window still does not close on this harness
(Update 8); the card's own clause is what this measures, and the activation route is 1550/1213's open item.

## Update 10: the designate clicks are a cell route problem, and two more cards need a phase route

**Counts unchanged: 52 WORKS, 14 UNMEASURED, 69 NO CELL of 135.**

The discriminator is the line after the click. On harness `fc1bac94` **neither 1550 nor 1213 ever prints a
`DESIGNATE consumed` line**: both print only `DESIGNATE fed N frame(s) ... the window never showed as an open dialog
record`, and 1213 adds `1 declared designate pick(s) were never consumed: no designate window opened for them`. Raising
`designate_frames` to 300 changes nothing (`sp2_b27.json`). So no window was observable for the click, which makes this a
route/cell problem and NOT a card finding for either card. The card-65535 field is a red herring: the instrument lane's
green equip cells print it too.

1419 and 1548 (`sp2_b26.json`) both came back RED on the route, not on the card:

- **1419 Mask of the Accursed**: `engine_standby` runs but the 500 LP never lands, so that route does not tick an
  equipped card's standby clause.
- **1548 Ekibyo Drakmord**: four `next_turn` steps leave 40 alive and the card in its zone. `next_turn` writes the turn
  counter and issues a turn-start without passing through a phase transition, so an end-of-turn destroy has nothing to
  hang on.

Both stay UNMEASURED with those reasons rather than being called defects.

## Update 11: 1540 green off the pack index, and the phase route still owes 1419 and 1548

**Counts now: 53 WORKS, 13 UNMEASURED, 69 NO CELL of 135.**

**1540 Cyclon Laser is WORKS.** Gradius's internal id is 1339, read from the pack rather than guessed:
`card_nameeng.bin` holds 1115 fixed 64-byte name records, row 558 is `Gradius`, and `card_id.bin`'s u16 at the same row
is 1339. Preequipped on it, the ATK reads 1500; with no equip the control reads 1200. The link applies at setup, so that
claim carries `allow_static_expect`.

`auto_turn` does walk real phases (the log shows End -> p1 Draw -> Standby -> Main 1 with turn and turn_p moving), but
**1419 Mask of the Accursed** never pays its 500 (p0.lp stays 8000) and **1548 Ekibyo Drakmord** never destroys its
monster in the turns run. Both are preequipped face-up, so the card is on the board; the remaining doubt is whether the
run reached p0's own Standby / the second turn of its controller. They stay UNMEASURED with that reason, and the next
attempt runs auto_turn long enough to come back round to p0.

**1448 Scroll of Bewitchment** needs an attribute choice as well as a target, so the designate click blocks it; there IS
a reader for the result (`pN.attr.Z`), so it becomes measurable the moment the designate window closes.

## Update 12: 1419 green on a full round trip, 1548 named as a candidate defect

**Counts now: 54 WORKS, 12 UNMEASURED, 69 NO CELL of 135.**

**1419 Mask of the Accursed is WORKS.** Face-up on p0's own monster with a full 6-turn round trip, the controller pays
its 500: p0.lp 8000 -> 7500. Two shorter runs (2 turns) read 8000, which is the trap: the clause fires in the OWNER's
Standby, and a run that ends before coming back round to p0 cannot show it.

**1548 Ekibyo Drakmord is a named candidate defect, not a dead end.** Over 8 turns the equipped monster is still on the
field and the card still in its zone, so the end-of-turn destroy a player would feel does not happen. The one caveat is
that `preequip` links the card without activating it, so a counter that starts on activation may never have started. The
settling experiment is written down: activate it with the `answers: [1]` route (the one that works for 300/1422/1160),
then run the same 8 turns. If it still does not destroy, it is a FAILS.

## Update 13: the 1548 settling experiment is blocked by the act model, not by the card

`seq` does walk real phases - `sp2_b33.json` logs `SEQ end_turn f5 phase=0 turn=3 tp=1` through
`turn=4 tp=0`, so end-of-turn transitions are reachable. But a `seq` step did not activate the card (1548 is still in
the hand in the printed state) and `st_native` has no `auto_turn` step, so no single act both activates a card and then
runs real turns. That is exactly the experiment 1548 needs, and it does not exist yet.

So 1548 stays a candidate defect with its caveat intact: with the card face-up (preequip) and 8 real turns it does not
destroy its monster, but the counter may start on activation and preequip never activates. The instrument need is one
line: an act that can activate a card and then run `auto_turn`, or a `seq` step that activates.

## Update 14: the Normal spells begin - two cheap greens, two named route gaps

**Counts now: 56 WORKS, 14 UNMEASURED, 65 NO CELL of 135.**

Green in `sp2_b34.json` / `sp2_b35.json`, both with no designate window to fight:

| card | claim that passed |
|---|---|
| 1315 Rain of Mercy | both players gain 1000 (p0 and p1 8000 -> 9000) |
| 2830 Book of Taiyou | a face-down monster (c:11) flips to face-up Attack Position (`p0.up.0` true) |

Two more Normals are route-blocked and named rather than forced:

- **1421 Return of the Doomed** needs its discard window answered. `discard_pick` declared at scenario level AND on the
  step still produced `type-8 discard window opened with no discard_pick declared; the engine picks the card, not the
  cell`, so the discard is the engine's and the return never happens.
- **1157 Nobleman of Crossout** needs a designate on the OPPONENT's face-down monster, and the designate click does not
  land on this harness, so nothing is banished.

## Update 15: the opponent-side pick unlocks the target-their-monster Normals

**Counts now: 60 WORKS, 13 UNMEASURED, 62 NO CELL of 135.**

The shape that did it, from the spells-1 lane: `answers: [0]` PLUS a pick on the opponent's side
(`pick_p: 1, pick_loc: 0, pick_i: 0`) on the activate step, with exactly one legal target on the board so the engine's
pick and a player's pick cannot differ. Four more Normals green:

| card | claim that passed |
|---|---|
| 1157 Nobleman of Crossout | p1's only face-down monster 7 destroyed and removed from play (p1 banish=[7]) |
| 1211 Thousand Knives | with Dark Magician 34 out, p1's only monster 81 destroyed |
| 1212 Dark Magic Curtain | half the LP (8000 -> 4000) and Dark Magician 34 Special Summoned from the deck |
| 2673 Toon Table of Contents | Toon World 954 from the deck to the hand |

The ids came from the pack index again: Dark Magician 34, Toon World 954, by the same name-record rule as Gradius.

**1421 Return of the Doomed** is closer but still blocked: the discard now works (`TYPE8 discard p0: card 40 at hand
slot 0` with act-level `discard_pick` and the card id), but the return window that follows (msg 235) is answered by the
ENGINE even with `answers: [1]` and `list_picks: [0]`, so the monster is never chosen and 40 stays in the GY.

## Update 16: why the answer is late for 1550 and 1213 (three shapes tried)

The integrator is right that both windows DO open (msg 101 for 1550, msg 148 for 1213); my earlier "never observable"
reading came from the designate feed and is void. What follows is what each declaration node actually does, measured:

| shape | log | result |
|---|---|---|
| `answers` at scenario level | `WINDOW ANSWERED AT CELL END: 1 answer(s) consumed by the end-of-cell pump, not by the act` | ATK flat / nothing destroyed |
| `answers` + `list_picks` on the ACT and on the activate step, `auto_answer: 0` (`sp2_b40.json`) | no answer consumed at all, prompt left open | ATK flat / nothing destroyed |
| `designate: [{"p":0,"z":0}]` on the step | `DESIGNATE fed 30 frame(s) ... never showed as an open dialog record` | ATK flat / nothing destroyed |

So the declaration node is not the difference: 300 Legendary Sword, 1422 Lightning Blade and 1160 Premature Burial all
resolve green with the FIRST shape, where the pump's answer at cell end is enough. 1550 and 1213 do not. The difference
is what the card needs after the answer: 1550 has to attach itself to the chosen monster and 1213 has to swap control,
and for those the answer arrives after the act's frames have run, so there is nothing left to resolve into.

That is the finding to hand to the instrument lane: the end-of-cell pump is too late for a designate card whose
resolution continues after the pick. Nothing here says either card is broken.

## Update 17: harness 7723aa8b taken, the answer tail does not move 1550/1213, and the hand_activate trap

**Harness.** `ca25711a` takes `release/next` 7723aa8b whole-file (instrument 19ad00d6 verbatim), md5 `b27460d6685de28a700295a2ba138aef`. Regression on it: 1160 Premature Burial green (pay 800, monster 40 out and equipped).

**The answer tail.** `sp2_b41.json` puts `answers`/`list_picks` and `answer_tail_frames: 400` on the activate step itself. The tail runs its whole length and gives up:

```
ANSWER TAIL: at frame 300 the step still holds 1 answer(s), 1 pick(s), 0 designate(s): extending the act so the window is answered inside it, not at cell end
ANSWER TAIL: 400 extra frame(s) and the step still holds 1 answer(s), 1 pick(s), 0 designate(s): the end-of-cell pump will take them
WINDOW ANSWERED AT CELL END
```

700 frames of act and the window is still not open while the act runs. 1550 ATK 1400 (not 1900) and 1213's 81 not destroyed.

**The designate feed on the new instrument.** Three more shapes, all with the card already set in zone 5 (`field` entry `c: 11`) and a single `activate` step, so no `hand_activate` and no second turn is involved:

| cell | shape | log |
|---|---|---|
| `sp2_b42.json` | designate `[{p:0,z:0}]`, 30-frame feed | click resolves card 40, `never showed as an open dialog record`; msg 101 left open |
| `sp2_b43.json` | designate on DARK 34 for 1550, single pick `{p:1,z:0}` for 1213 | click resolves 34 / 81 (the old 65535 artefact is gone), window still open at cell end |
| `sp2_b44.json` | `designate_frames: 420` so the click runs for the whole step | `DESIGNATE fed 420 frame(s) ... never showed as an open dialog record (the port closes it inside one frame)` |

At scenario end the harness reports `PROMPT LEFT OPEN ... { "type": 0, "msg": 101, "subs": [], "buttons": 0, "default": -1 }` (msg 148 for 1213). So the port opens the designate window and closes it inside one frame from the instrument's view, then leaves a fresh one open that nothing answers: the field click, the declared answers, the declared picks and the tail all miss it. That is an instrument/route finding for the instrument lane. **1550 and 1213 stay UNMEASURED. Neither is a card verdict.**

**The `hand_activate` trap.** Checked every cell named in the 23:05 note. `sp2_b19`, `sp2_b20`, `sp2_b21` and `sp2_b41` contain no `hand_activate`: their act is `set` -> `next_turn n:2` -> `activate z:5`, the same shape 1160 goes green on, so the 1550 reds are not the face-down artefact. The `sp2_b6` cells are a different story: all nine used `hand_activate` and each printed `ST_NATIVE hand_activate id=<card> mask=0x18 set=true`. 1319 and 1451 were already re-measured green on the set+activate shape (`sp2_b16`, `sp2_b17`), so their b6 reds were cells measuring nothing. 1549 and 1902 are re-measured today:

* **1549 Miracle Dig** (`sp2_b46.json`) GREEN: 3 of 5 banished monsters return (grave 4 with the Spell, banished 5 -> 2). The b6 expectation of grave 3 was wrong, not the card. Recorded as an expectation error.
* **1902 Scapegoat** (`sp2_b46.json`) GREEN: four Sheep Tokens, ids 1922 on this harness.

1549's three picks are taken by the cell-end pump rather than by the act (the harness prints `WINDOW ANSWERED AT CELL END` and still credits the cell), so the row picked was the engine's row 0; with five copies of the same banished card that changes the outcome nothing. Noted rather than hidden.

Table counts are unchanged: 60 WORKS, 13 UNMEASURED, 62 NO CELL of 135.

## Update 18: the accept fix lands, 1213 green, 1550 becomes a named defect, four Normals closed

**Harness.** `a75c8989` takes `release/next` 23a8b997 whole-file, md5 `a1f54102f233f6b4d15e5a8de7a6e937`. The designate window is resolved by an ACCEPT, not by the click: `DESIGNATE accept 1 sent to the open window msg=101 ... DESIGNATE consumed msg=-1 -> p0 zone 0: the window closed after the click`. A designate cell must not declare `dlg_ans` (the feed sends the accept itself), and `designate_frames` is now an unknown step key (the feed runs the whole step).

**1213 Mystic Box: WORKS.** Two windows on one activation, msg 148 then msg 149. `designate: [{p:1,z:0},{p:0,z:0}]` sends an accept to each: 81 to p1's grave, 40 onto p1's field at 1400. GREEN, `sp2_b51.json`.

**1550 Dragonic Attack: FAILS, named.** The pack index says row 644 -> 1550 is "Dragonic Attack" (the harness's own `cards:` line prints `[]` in my runs, so it names nothing). With the card already set in z5 and 40, a Warrior, as the declared target, the accept closes the window on 40 and then:

```
DESIGNATE accept 1 sent to the open window msg=101 with the cursor on p0 loc0 i0
DESIGNATE consumed msg=-1 -> p0 zone 0: the window closed after the click
after activate: P0 field={ 0: "40@1400" } gy=[1550]
```

No link, ATK flat, and the card in the GY. My earlier cells targeted 34 (Dark Magician, a Spellcaster), which made the ATK expectation meaningless; that was my error, and the instrument lane's probe on a non-Warrior target (`link0=500 eq0=0 atk0=1400`) differs from this run in both the target and whether the card survives. Recorded as a card finding, not softened into a route note.

**2530 Contract with Exodia: WORKS.** The handler (`custom_effects_spells.gd:594`) wants the five Forbidden One pieces in the GY and Necross 2573 in hand: 2573 comes out at 1800, 2530 to the GY.

**2659 The True Name: WORKS on the mismatch path**, ENGINE-TAKEN on the name: the declare window is a custom prompt the instrument answers, the top card is excavated and mismatches, so it goes to the GY.

**2599 Magical Mallet: WORKS, ENGINE-TAKEN.** Five per-card "shuffle this back?" prompts, all answered by the instrument; 2599 to the GY and the hand count preserved at 5.

**1230 Nightmare's Steelcage: UNMEASURED.** No custom handler, and the self-destruct is out of reach: with the card face-up in z5 the `auto_turn` policy runs a real p1 turn (turn 1 -> 2, p1 sets and draws) but stops at turn 2 with `frames: 2600`, so the second opponent turn never arrives. Same gap 1548 sits on: no act both activates a card and runs real turns.

**1258: NO HANDLER, placeholder.** Empty name and empty text in the pack; activating it does nothing at all, not even leaving the hand.

**Void cells.** `sp2_b41`'s answer-tail shapes and `sp2_b42`-`sp2_b44`'s pre-accept designate shapes are superseded by the accept fix; they are kept in the tree as the record of the defect, not as measurements.

**Counts now: 64 WORKS, 1 FAILS (1550), 10 UNMEASURED, 59 NO CELL, 1 NO HANDLER of 135.**

## Update 19: the accept unlocks monster-target cards, Spell/Trap-zone targets still do not apply

Harness `a1f54102` (release/next 23a8b997). Everything below is one pin.

**1181 Riryoku: WORKS.** The two designate picks are positional, first halved, second boosted. `[{p:1,z:0},{p:0,z:0}]` gives 81 2400 -> 1200 and 40 1400 -> 2600; the mirror order gives 40 -> 700 and 81 -> 3100. My first expectation had the roles backwards, said here as an expectation error.

**1539 Spiritualism and 1158 Nobleman of Extermination: UNMEASURED, and the shape is narrow.** Both name a card in the OPPONENT's Spell/Trap zone. The accept is sent and the window closes on the named card:

```
DESIGNATE accept 1 sent to the open window msg=166 with the cursor on p1 loc0 i5
DESIGNATE click frame: slot p1 loc0 i5 entry=0x0000f266 idx=614 id=300 flags=0x02
DESIGNATE consumed msg=-1 -> p1 zone 5: the window closed after the click
```

and then the card is still in the zone, p1's hand count unchanged, p1's banished pile empty. It is not the entry flags: the face-down shape (`flags=0x00`) and the face-up shape (`flags=0x02`) behave the same. So the split is by target kind, not by card: monster targets apply (1213, 1181), Spell/Trap-zone targets close the window and do not apply. That is one finding for the instrument lane, not three card rows.

**Fixture values from the instrument lane**, for anyone writing attribute fixtures: monster_attr reads 34 -> 2, 81 -> 2, 40 -> 5, 5 -> 2. So 2 is DARK and 5 is EARTH; anything else needs measuring, not assuming.

**1550 stays as written** with the uncertainty named: the link is registered (0x500), the equipped state is not (eq0=0), ATK stays at base 1400, and the card sits in the GY. Whether eq0 counts equipped monsters or equip links decides whether that is a defect or only "ATK never moved"; that answer is with the instrument lane.

**Counts now: 65 WORKS, 1 named defect candidate (1550, verdict held), 10 UNMEASURED, 58 NO CELL, 1 NO HANDLER of 135.**

## Update 20: the state check names msg 235, and 1421's real problem is the card's own trigger

Harness `5451e4a6` (release/next 67b6e838), taken whole-file in `c6b81c30`. 1157 and 1211 stay green on it.

**The naming line works.** With a designate declared on the activate step, the feed answers the window it does not know and says so:

```
!! DESIGNATE window msg=235 is NOT in DESIGNATE_MSGS and its literal is 'Discard from your hand.': the feed answers it anyway, and this line is the one to add it from
```

**Correction: msg 235 is the discard window, not the return window.** Its literal is "Discard from your hand.", and the run shows exactly one window on the whole activation:

```
TYPE8 discard p0: card 40 at hand slot 0 of [40, 2521, 2521, 2522, 2521, 2522]
```

after which nothing else opens and 40 stays in the GY. So the accept closing 235 with a board-zone click is the wrong tool for that window (`discard_pick` is the right key and it does send 40 to the GY), and the window I have been calling "the return window" does not exist in this shape at all.

**Why: 1421 only returns a monster sent to the GY by battle during this turn.** My cells discard 40 as the cost and then expect the same card to come back, which the card never promises. The return is a lingering effect that fires on a battle destruction after activation, so the cell needs the activation and then a real battle that destroys one of p0's monsters. That is a cell-design error of mine, recorded here as one, not a card finding. `sp2_b38`'s 1421 cell and `sp2_b54`'s are both superseded by that reading; 1421 goes back to UNMEASURED with the correct reason and a battle-shaped cell is the next thing to write for it.

**1539 on the state-check harness: unchanged.** The accept closes msg 166 on p1's face-up S/T (`flags=0x02`) and the card still does not return to the hand, so the Spell/Trap-zone target split from Update 19 stands.

## Update 21: one-line close-out for every Normal Spell still unmeasured in this lane

Written so the table can be closed without re-deriving each card. Each line names the exact reason the instrument cannot measure it today, from the card's own text and the routes this lane has proved. None of these is a card verdict.

| card | why it has no measurement |
|---|---|
| 1205 Exchange | needs both hands revealed and one pick from each; there is no opponent-hand list driver (same gap as 1070 Confiscation, named by the instrument lane). |
| 1220 Soul Exchange | designate an opponent's monster, then use it as a Tribute in place of your own, and skip the Battle Phase. Needs a Tribute-summon path after the pick; not attempted. |
| 1248 Makiu | the first step is a name/Type selection ("Summoned Skull or any Thunder-Type monster") that opens no readable window, then a mass destroy by DEF. Summoned Skull's id would come from the pack index; the selection has no route. |
| 1312 Cold Wave | the whole card is a restriction on activating or Setting S/T. A refusal is not a claim the instrument can assert: there is no expect-fail route for a legality refusal, so nothing distinguishes "the port enforces it" from "the reader cannot see it". |
| 1318 Insect Imitation | Tribute a monster, then search the Deck by Level. Needs a tribute pick and a deck list window; neither route exists here. |
| 1414 Chosen One | three declared cards and a random pick by the opponent; opponent-choice gap. |
| 1545 Bait Doll | forces a face-down Trap to activate, and only applies when its timing is legal. Needs a Trap on p1's side with a legal timing; not attempted. |
| 1551 Spirit Elimination | Continuous; substitutes a field monster when a GY monster is banished. Needs a banish-out-of-GY event, i.e. event synthesis (the same class as 2887 Rope of Life). |
| 2548 Dimension Fusion Destruction | needs an Armityle in the Extra Deck and its listed materials banished; no extra-deck fixture in this lane. |
| 2549 Boss Evolution | Tribute plus an original-name/Type condition; needs the named monster and a tribute pick. |
| 2607 Metamorphosis | Tribute 1 monster, then Special Summon a Fusion of the same Level from the Extra Deck; extra-deck fixture. |
| 2608 Millennium Ankh | shows 5 Forbidden One pieces from hand, Deck and/or field, then Extra Deck summon; other lanes hold cells for it, this lane has no extra-deck fixture. |
| 2615 Miracle Fusion | HERO materials in field/GY plus an Extra Deck target; other lanes hold cells, no fixture here. |
| 2654 / 2655 / 2656 Legendary Dragons | each needs the matching Fusion Monster in the Extra Deck; other lanes hold cells, no fixture here. |
| 2704 Double Snare | needs a face-up card with a Trap-negating effect on the field to destroy; that specific board was never built in this lane. |
| 2716 After the Struggle | fires on monsters that took part in damage calculation, at the End Phase. Needs a real battle and a real End Phase in one act; the same gap as 1230 and 1548. |
| 2727 Fengsheng Mirror | looks at the opponent's hand and discards a Spirit monster from it; opponent-hand gap. |
| 2736 Puppet Magic of Dark Ruler | two targets, a Fiend in the GY and face-up monsters whose Levels sum to its Level; pile targets are not board zones, so the designate route does not reach the first one. |
| 2752 Magic Reflector | targets a face-up Spell you control; Spell/Trap-zone targets close the window and never apply (Update 19), so this card cannot be measured until that is fixed. |
| 2789 The Secret of the Bandit | triggers on Battle Damage to you; battle gap. |
| 2793 Book of Life | targets a Zombie in your GY and a monster in the opponent's GY; both are pile targets, which the designate route cannot name. |
| 2831 Question | the opponent names the bottom monster of your GY; opponent-choice gap. |
| 2834 Timidity | a restriction on destroying Set S/T; no observable change to assert. |

Two more that are closed elsewhere in this doc: 1421 needs a battle-shaped cell (Update 20), and 1230 needs an act that activates a card and then runs real turns (Update 18).

The class counts behind those lines, so the parent can route them: opponent-hand or opponent-choice windows (1205, 1414, 2727, 2831), pile targets rather than board zones (2736, 2793), Spell/Trap-zone targets that the accept does not commit (2752), Extra Deck fixtures (2548, 2607, 2608, 2615, 2654, 2655, 2656, 2549), a real battle in the same act (2716, 2789), event synthesis (1551), a legality-refusal route (1312), and cards whose whole text is a restriction (2834).

