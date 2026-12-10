# HERO 32 card matrix (build-135), written from measurement

Every row below is a cell that RAN. Nothing is carried forward from the previous matrix: a card with no cell in this table was not measured here, and a cell that could not be judged carries its reason.

## Inputs

| item | value |
|---|---|
| tree | 4e09d54f, 7a197161, 54da0fa1, 4eed724c and 78138798 for the rows re-run on later tips |
| harness | 8db49fa9 (15,250 lines) / cb68656c (15,306) / a8caddc1 (15,546) / add46f6a (15,569) |
| rig | xvfb, no --headless |
| pack | extra_cards.json rows=883 sha256=58e8669ab7f64ea7 |
| source rows | /downloads/hero32_measure_cells.tsv (pin column kept per row) |

## Counts

74 cells in 19 files: **54 GREEN, 6 RED, 14 UNMEASURED**, xvfb no --headless, harness 8db49fa9 (15,250 lines) at tree 4e09d54f for the first sweep, with rows marked 7a197161 / cb68656c, 54da0fa1 / a8caddc1 4eed724c / add46f6a and 78138798 / add46f6a re-run or newly measured on later tips. Counts are per-run: this table is the state at the newest run of each cell, and the pin column says which.

## Card rows

| card | cell | verdict | pin / harness | reason when not judged |
|---|---|---|---|---|
| 3200 | 3200 CONTROL: the same board with an empty Graveyard reads the printed 2500 | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p0.atk.0) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3200 | 3200 Escuridao: +100 ATK for each Elemental HERO in my Graveyard, two in the GY reads 2500 -> 2700 | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p0.atk.0) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3201 | Voltic 3201: inflicts battle damage -> Special Summon 1 banished Elemental HERO monster | RED | 4e09d54f / 8db49fa9 |  |
| 3203 | 3203 Terra Firma GREEN-AFTER: it Tributes the face-up Elemental HERO Avian 2555 beside it and gains that monster's 1000 ATK until the End Phase, reading 3500 rather than its printed 2500. | GREEN | 4e09d54f / 8db49fa9 |  |
| 3203 | POSITIVE ALREADY-WORKING 3203 Terra Firma: the activate+answers shape in this file produces a real green (Tributes Avian, reads 3500) | GREEN | 7a197161 / cb68656c |  |
| 3204 | 3204 The Shining RED-BEFORE (expect_fail): the same two HEROs banished on the OPPONENT's side, so the boost must not apply and 3200 must fail at 2600 | GREEN | 4e09d54f / 8db49fa9 |  |
| 3204 | 3204 The Shining: two of my Elemental HERO monsters banished -> 2600 + 600 = 3200 (static ATK clause, route: field read) | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (2 of 2: p0.atk.0, p0.field.any:3204) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3205 | 3205 ALREADY-WORKING: no Spell/Trap on the field, activation not offered | GREEN | 78138798 / add46f6a |  |
| 3205 | 3205 Wild Wingman: discard 1, destroy the set Spell | GREEN | 78138798 / add46f6a |  |
| 3206 | 3206 Neo Bubbleman ALREADY-WORKING: Skill Drain face-up does not stop the summon (its cost names a real Bubbleman card, not the name ruling) | GREEN | 7a197161 / cb68656c |  |
| 3206 | 3206 Neo Bubbleman: Special Summon from the hand by sending a face-up Elemental HERO Bubbleman you control and Metamorphosis from your hand to the GY | GREEN | 4e09d54f / 8db49fa9 |  |
| 3206 | 3206 Neo Bubbleman: Special Summoned by its own procedure (cost: Bubbleman 2556 on the field + 2607 from hand), it ARRIVES and the game's name lookup reads it as Elemental HERO Bubbleman | GREEN | 7a197161 / cb68656c |  |
| 3206 | 3206 Neo Bubbleman: at the end of the Damage Step it destroys the opponent's monster it battled | GREEN | 4e09d54f / 8db49fa9 |  |
| 3206 | 3206 Neo Bubbleman ALREADY-WORKING: Metamorphosis in hand but no Bubbleman on the field -> cannot Special Summon | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (2 of 2: p0.field.0, p0.grave.has:2607) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3206 | 3206 Neo Bubbleman ALREADY-WORKING: Skill Drain face-up -> its name is not treated as Elemental HERO Bubbleman | UNMEASURED | 7a197161 / cb68656c | every asserted key already held its expected value before the act (1 of 1: p0.isnamed.0.elemental_hero_bubbleman) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3206 | 3206 Neo Bubbleman ALREADY-WORKING: no Metamorphosis in hand -> cannot Special Summon | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (2 of 2: p0.field.0, p0.grave.has:2556) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3206 | 3206 Neo Bubbleman ALREADY-WORKING: the same battle hook with Neos 2561 as the attacker destroys nothing | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p1.field.any:2555) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3209 | 3209 DECLINED: same board, the player says NO to the destroy window (answers [0]) -> Field Spell 2697 stays and no Polymerization is added (route: hand ignition, optional effect declined) | GREEN | 4e09d54f / 8db49fa9 |  |
| 3209 | 3209 Destiny HERO - Dreadnought Servant: face-up Field Spell 2697 on my side, Special Summon 3209 from the hand, then CONFIRM the destroy window (answers [1]) -> 2697 is destroyed and Polymerization 1003 comes from the Deck (route: hand ignition, can_activate + resolve) | GREEN | 4e09d54f / 8db49fa9 |  |
| 3209 | 3209 RED-BEFORE (expect_fail): same hand and deck but no Destiny HERO and no Field Spell on my side, so the ignition must not be offered and 3209 must stay in the hand | GREEN | 4e09d54f / 8db49fa9 |  |
| 3210 | 3210 Glow Neos: contact fusion from the field (Neos 2561 + Glow Moss 3240) summons it from the Extra Deck, materials shuffled into the Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3210 | 3210 Glow Neos: destroy a monster, then it cannot attack this turn | GREEN | 78138798 / add46f6a |  |
| 3210 | CONTACT FUSION CONTROL (expect_fail): 3210 with Aqua Dolphin 3241 instead of Glow Moss, so the summon must be refused and field.0 stays Neos 2561 - this is what a red looks like on this act | GREEN | 7a197161 / cb68656c |  |
| 3211 | 3211 Magma Neos: contact fusion from the field (Neos 2561 + Flare Scarab 3245 + Grand Mole 3244) summons it from the Extra Deck, materials shuffled into the Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3212 | 3212 Spirit of Neos: Main Phase ignition shuffles it into the Deck and Special Summons Elemental HERO Avian 2555 from the Deck | GREEN | 7a197161 / cb68656c |  |
| 3213 | 3213 Nova Master (2600) attacks 2556 Bubbleman (800) DECLARED BY INPUT on 3213: Bubbleman destroyed, 1800 to P1, and the draw | GREEN | 4e09d54f / 8db49fa9 |  |
| 3214 | 3214 Prisma: reveal a Fusion Monster and send its named material Avian 2555 from the Deck to the Graveyard | GREEN | 7a197161 / cb68656c |  |
| 3215 | 3215 Grandmerge (Level 6) cannot attack Bubbleman (Level 4): the declared attack is refused, the board does not change | GREEN | 4eed724c / add46f6a |  |
| 3215 | 3215 Grandmerge: the fusion pile offers its own Fusion Summon (0x400) with Avian 2555 + Clayman 2558 on the field | RED | 7a197161 / cb68656c |  |
| 3216 | 3216 CONTROL: the same board with an empty Graveyard reads the printed 2500 | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p0.atk.0) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3216 | 3216 Shining Phoenix Enforcer: +300 ATK for each Elemental HERO card in my Graveyard, two in the GY reads 2500 -> 3100 | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p0.atk.0) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3220 | AIRNEOS-3220 CONTROL: Shining Neos Wingman prints no End Phase return, so the same route leaves it on the field. The empty zone above is the clause. | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p0.field.any:3220) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3221 | 3221 Storm Neos: contact fusion from the field (Neos 2561 + Air Hummingbird 3242 + Aqua Dolphin 3241) summons it from the Extra Deck, materials shuffled into the Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3222 | 3222 Aqua Neos: contact fusion from the field (Neos 2561 + Aqua Dolphin 3241) summons it from the Extra Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3222 | 3222 Aqua Neos: discard 1, destroy 1 random card in the opponent's hand | GREEN | 78138798 / add46f6a |  |
| 3223 | 3223 Dark Neos: contact fusion from the field (Neos 2561 + Dark Panther 3243) summons it from the Extra Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3224 | 3224 Grand Neos: contact fusion from the field (Neos 2561 + Grand Mole 3244) summons it from the Extra Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3224 | 3224 Grand Neos: return the opponent's only monster to the hand | GREEN | 78138798 / add46f6a |  |
| 3225 | 3225 Chaos Neos: contact fusion from the field (Neos + Dark Panther + Glow Moss) summons it from the Extra Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3226 | 3226 Elemental HERO Flare Neos: with 1 Spell/Trap (2521, zone 5) on the field its ATK should be 2900 (2500 plus 400 for each) | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (2 of 2: p0.atk.0, p0.field.any:3226) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3227 | 3227 Honest Neos: discard it to give the HERO on my field +2500 ATK (Avian 2555 reads 1000 -> 3500) | GREEN | 7a197161 / cb68656c |  |
| 3228 | 3228 Marine Neos: contact fusion from the field (Neos 2561 + Marine Dolphin 3246) summons it from the Extra Deck | GREEN | 4e09d54f / 8db49fa9 |  |
| 3228 | 3228 Marine Neos: destroy 1 random card in the opponent's hand (one card leaves the hand for the GY, which one is random) | GREEN | 78138798 / add46f6a |  |
| 3229 | 3229 Heroic Challenger - Assault Halberd: Special Summon from the hand while the opponent controls a monster and I control none (route: can_special_summon + special_summon, hand SS), pinned by card id | GREEN | 4e09d54f / 8db49fa9 |  |
| 3229 | 3229 RED-BEFORE (expect_fail): the opponent controls NOTHING, so the state condition fails and Assault Halberd stays in the hand | GREEN | 4e09d54f / 8db49fa9 |  |
| 3229 | 3229 RED-BEFORE (expect_fail): the opponent controls a monster but so do I, so the condition fails and Assault Halberd stays in the hand | GREEN | 4e09d54f / 8db49fa9 |  |
| 3229 | 3229 RED-BEFORE (expect_fail): the same attack into Blue-Eyes 2000 (DEF 2500) deals no piercing damage and adds nothing | GREEN | 4e09d54f / 8db49fa9 |  |
| 3229 | 3229 add: the same battle damage adds 1 Heroic card (Heroic Envoy 3185) from the Deck to my hand | GREEN | 4e09d54f / 8db49fa9 |  |
| 3229 | 3229 pierce: Assault Halberd (ATK 1800) attacks Avian 2555 in Defense Position (DEF 1000) and the piercing battle damage is 800 to P1 | GREEN | 4e09d54f / 8db49fa9 |  |
| 3230 | 3230 Yubel ATK, attacked by 2556 Bubbleman (800): not destroyed, no battle damage to its controller, 800 reflected to the attacker's controller | GREEN | 4e09d54f / 8db49fa9 |  |
| 3231 | T1 3231 Yubel - Terror Incarnate ATK, attacked by 2556 Bubbleman (800): not destroyed, no battle damage to its controller, 800 reflected to the attacker controller. | GREEN | 4e09d54f / 8db49fa9 |  |
| 3232 | 3232 Spirit of Yubel ATK, attacked by 2556 Bubbleman (800): not destroyed, no battle damage to its controller | GREEN | 54da0fa1 / a8caddc1 |  |
| 3232 | 3232 WITNESS (paired cell): the same battle with a plain 0-ATK monster, Ojama Green 2999, in p0's zone 0 - the attack lands, the monster is destroyed and p0 takes the 800 | GREEN | 54da0fa1 / a8caddc1 |  |
| 3233 | E1 3233 Yubel - The Loving Defender Forever (ATK 0) is attacked by Bubbleman 2556 (800): not destroyed by battle, no battle damage to either controller, and at the end of the Damage Step 800 is inflicted and 2556 is banished. | GREEN | 78138798 / add46f6a |  |
| 3233 | E3 3233 destroyed by a card effect (native_destroy): cannot be destroyed by card effects, so it stays on the field. | GREEN | 78138798 / add46f6a |  |
| 3233 | E4 ALREADY-WORKING a plain monster (Avian 2555) destroyed by the same card effect: it goes to the GY, so the survival in E3 is 3233's own protection. | GREEN | 78138798 / add46f6a |  |
| 3233 | E2 ALREADY-WORKING a plain monster (Avian 2555) in the same battle: nothing is banished and the opponent takes no damage, so the banish and the 800 belong to 3233's own clause. | UNMEASURED | 78138798 / add46f6a | every asserted key already held its expected value before the act (4 of 4: p0.field.any:2555, p0.lp, p1.lp, p1.banish.has:2556) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3234 | 3234 Yubel - The Ultimate Nightmare ATK, attacked by 2556 Bubbleman (800): not destroyed, no battle damage, 800 reflected and the attacker destroyed | GREEN | 4e09d54f / 8db49fa9 |  |
| 3235 | 3235 Necroid Shaman RED-BEFORE: Special Summoned with an opponent's Flame Wingman 2559 on their field and Mudballman 3146 in their Graveyard. The printed clause must destroy 2559 and Special Summon 3146 to their side; with no handler in the tree nothing happens. | RED | 4e09d54f / 8db49fa9 |  |
| 3236 | 3236 Skydive Scorcher: with Nova Master 3213 (2600) on my field it destroys the 4500 ATK Blue-Eyes 2620 and burns for 4500 (no answers: the single Fusion target is picked by the engine) | GREEN | 7a197161 / cb68656c |  |
| 3236 | 3236 CONTROL: the opponent monster is Avian 2555 (ATK 1000, below my 2600), so it is not destroyed and no burn | UNMEASURED | 7a197161 / cb68656c | every asserted key already held its expected value before the act (2 of 2: p1.field.any:2555, p1.lp) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3237 | HA 3237 Hero Mask: sends 1 Elemental HERO from Deck to GY | GREEN | 7a197161 / cb68656c |  |
| 3261 | AIRNEOS-3261 green-after: Air Neos sits on the field through the End Phase and its printed return sends it back to the Extra Deck, so the zone is empty. | GREEN | 4e09d54f / 8db49fa9 |  |
| 3264 | AIRNEOS-3264: Cosmo Neos prints the End Phase return too, so it leaves the field. Its destroy rider is NOT implemented and is not claimed here. | GREEN | 4e09d54f / 8db49fa9 |  |
| 3265 | 3265 Divine Neos: banish a HERO from the GY, +500 ATK | RED | 78138798 / add46f6a |  |
| 3265 | 3265 CONTROL (cost arm): with no HERO in the GY the activation is not offered (expect_can=false) and the ATK stays 2500 | UNMEASURED | 78138798 / add46f6a | every asserted key already held its expected value before the act (1 of 1: p0.atk.0) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3268 | AIRNEOS-3268: Nebula Neos prints the End Phase return, so it leaves the field. Its banish rider is NOT implemented and is not claimed here. | GREEN | 4e09d54f / 8db49fa9 |  |
| 3277 | HA 3277 Bubble Shuffle: Bubbleman tributed, HERO from hand summoned | RED | 7a197161 / cb68656c |  |
| other | 2616 Mirror Force Dragon: the attack is declared, Mirror Force Dragon wipes the attacker's cards and the attack itself does not resolve (no battle damage) | GREEN | 4eed724c / add46f6a |  |
| other | 2669 Toon Dark Magician Girl cannot attack a non-Toon while the opponent controls a face-up Toon: the attack is refused | GREEN | 4eed724c / add46f6a |  |
| other | 3157 Knospe with another face-up Elemental HERO on its side cannot be targeted for an attack: the attack is refused | GREEN | 4eed724c / add46f6a |  |
| other | GATE WITNESS (paired cell): Avian 2555 (Level 3) attacks plain Bubbleman 2556 and the attack DOES resolve | GREEN | 4eed724c / add46f6a |  |
| other | T2 ALREADY-WORKING a plain 0-ATK monster (Ojama Green 2999) in the same shape: destroyed by battle, its controller takes the 800, nothing reflected | GREEN | 4e09d54f / 8db49fa9 |  |
| other | HA 3186 Double Hero Attack: Flare Neos on field, Flame Wingman in GY -> summoned | RED | 7a197161 / cb68656c |  |

## Real card findings (effect-level, guards fired)

- **3235 Necroid Shaman** - RED: Special Summoned with an opponent's Flame Wingman 2559 on their field and Mudballman 3146 in their Graveyard; the printed clause must destroy 2559 and Special Summon 3146 to their side, and nothing happens. No handler in the tree.
- **3201 Voltic** - RED, guards+1: inflicting battle damage must Special Summon 1 banished Elemental HERO; it does not.

## Route gap (a defect, not an instrument limit)

- **3200 Escuridao** - the card cannot be Fusion Summoned at all: it has no row in any of the four fusion tables. It prints "1 Elemental HERO monster + 1 DARK monster". The HERO-lane board first used here (Avian 2555 WIND + Burstinatrix 2557 FIRE) was illegal under the card's own text, so the absent list window on that board was correct behaviour and not the defect - the board was ours, the missing row is the engine's. The ATK clause itself reads correctly: 2700 with two HEROs in the GY against a 2500 control. Evidence: /tmp/n7_h19m4_summon.log, /tmp/n7_h19m4_lp.log. The card-additions lane owns the fix and proves it with Avian + Necroshade 3175, both legal.

## Unmeasured rows, grouped by why

- **No act moves anything (fixable by a real act, not by a declaration):** 3200's static ATK cell (superseded by the route gap above) and 3216's (3216 does have a fusion row - extra_card_effects.gd:84, 3148 + 2566, which is what it prints - so it is not a route gap and its static cell is what needs a real act), 3226 (ns3226_atk_v4), 3232 (yubel_battle, needs a battle witness), 3206's name clause (hero_3206_neobubbleman). Their acts are `hold`, or a battle that moves no asserted key, so an unchanged value cannot be told from an act that never ran.
- **Declared static and judged (the model to copy):** 3205's not-offered arm - allow_static_expect, counterfactual in the same file, GREEN, log line `NO DELTA, declared static by the fixture ... (p0.hand.has:2555)`.
- **Controls asserting only 'unchanged':** the 3200/3216/3236/3265/3220 controls, 3233 E2 and E3, the five 3206 arms. Each carries its reason in the table; none is a card finding.

## Engines: the 3206 arms on Kaiba and Joey

3206 Neo Bubbleman was the one HERO row whose green stood on a single engine, so its file was run on all three.

- **Yugi** (hero_3206_neobubbleman.json, 8 cells): 4 GREEN, 0 RED, 4 UNMEASURED - the cost arm, the name-clause summon, the Damage Step destroy and the Skill Drain summon green; the four arms whose acts move nothing unmeasured with their reasons.
- **Kaiba** (same file, same 8 cells, harness add46f6a, tree 78138798): 4 GREEN, 0 RED, 4 UNMEASURED - the same eight verdicts cell for cell, no new red. The row is not engine-dependent.
- **Joey**: NOT MEASURABLE, and not for any of the three card-side reasons. The cells place their boards with `field` and `hand`, which the Joey engine does not apply: the run reports FIELD ENTRY LOST AT SETUP on the first two cells and their reds blame the fixture, not the card. That is the same Joey instrument class already named in this project (the engine needs jfield/jplace/jgy/jst), so it is an instrument limit, never a card finding. The file is also slow under Joey (3 of 8 cells inside 110 seconds).

That Kaiba and yugi agreeing cell for cell is why the other 33 cards are left yugi-only: their single-engine coverage is a deliberate extrapolation from this one comparison, not an omission. Only 3206's file has ever been run on Kaiba, and no card has a Joey verdict - the Joey engine cannot place a board from `field`/`hand` yet, so a Joey column would report the instrument, not the cards.

## Control that cannot discriminate

- **3265 Divine Neos, cost-arm control** asserts `p0.grave.has:2521` false and 2521 is a filler id, so the control cannot fail for the reason its name states. The harness prints a fixture warning for it on every run. Fix or rename before it is trusted.

## Counts, recounted per cell (2026-12-10)

The 74/54/6/14 at the top of this file counted ROWS across pins, not cells: the source TSV holds 114 rows for 76 distinct cell texts, and 31 texts were measured on two pins, so a cell measured twice was counted twice. Recounted by cell, keeping each cell's newest run, the board is **76 cells: 54 GREEN, 6 RED, 16 UNMEASURED** - pins 4e09d54f/8db49fa9 (42 cells), 78138798/add46f6a (12), 7a197161/cb68656c (15), 4eed724c/add46f6a (5), 54da0fa1/a8caddc1 (2), each cell carrying its own pin in the row above.

The six RED cells by cell, not by row: 3277 Bubble Shuffle, 3186 Double Hero Attack, 3215's pile cell, 3265's +500, 3235's route cell, 3201 Voltic. Two of the six are route reds (below); the other four are real on the pin that measured them and GREEN on 1.3.10 (below).

## Path: every count on this board is a HANDLER count (2026-12-10)

Every cell above drives the effect handler - act kind `activate`, `st_native`, `fgate2`, `summon_trigger` - and answers its prompts. None of them asks whether a player can reach the effect. That distinction is the whole of a player report that said every Elemental HERO effect is dead while these cells were green.

The first player-path cells in this series are `zz_menupath_hero2.json` (2026-12-10, 6 cells, 6 GREEN, rc=0 on 1.3.7 39d6b742 / harness f1460590): act kind `fmenu_zone` reads the MONSTER ZONE menu with the hover given as real input, and bit 0x8 is the engine's ignition bit, set only when `f570850(index, z, p)` is non-zero. 3205, 3210, 3222, 3224 and 3228 are each offered bit 0x8 on their own legal board (mask 0x28, f570850=1); the 2555 Avian control, which has no ignition effect, is refused (mask 0x20, bit absent, f570850=0).

**The empty-board caveat, stated so nobody repeats it:** the same five cells on an EMPTY opponent board refused 3205, 3210 and 3224. That refusal is correct behaviour - 3205 needs a set Spell to destroy, 3210 and 3224 need an opponent's monster - and it proves nothing about those cards. Only a board that can legally allow the effect answers the question.

## Cross-cut state: judged on 1.3.10, unjudgeable on 1.3.7 (2026-12-10)

Three cells are GREEN on 1.3.10 and UNMEASURED on 1.3.7, and the fixture differs between the two cuts in each case, so these are the INSTRUMENT moving, not the card: 3205 "no Spell/Trap on the field, activation not offered", 3232 "Spirit of Yubel not destroyed, no battle damage", 3233 E3 "cannot be destroyed by card effects". Each gained `allow_static_expect` with a note naming a counterfactual in the same file (the q10/q12/q16 work), which the 1.3.7 cut predates. The card is judged on 1.3.10 and unjudgeable on the build he holds - a state of its own, neither a flip nor a green.

## Build sweep: 1.3.7 (39d6b742) against 1.3.10 (2b759fc8), 2026-12-10

17 board files exist on both cuts and all 17 ran on both with ZERO regressions. A difference counts as a card change only when the fixture is byte-identical on both trees; every line below says which kind it is. The 19 file names in the source TSV are those 17 plus two that are not fixtures: `3232` is a column artifact (those cells live in yubel_battle.json, which ran on both cuts), and hero97_attack_gate.json, which exists on one cut only.

Fixed after 1.3.7, fixture-identical, RED on his build and GREEN on 1.3.10: 3201 Voltic (inflicting battle damage now Special Summons a banished Elemental HERO), 3265 Divine Neos (+500 ATK banish clause), 3277 Bubble Shuffle, 3186 Double Hero Attack.

Route reds - a red that asks a route the route cannot answer, NOT a card defect, each proved by re-running the same card on a route that can: 3215's pile cell (the pile cannot list a category recipe; the card is GREEN by Polymerization on both cuts) and 3235's route cell (a synthetic special summon never delivers the on-Special-Summon hook; the Fusion Gate controls are 2/2 GREEN on both cuts).

Cell changes, not card changes: 3205, 3232, 3233 (see the cross-cut section).

`hero97_attack_gate.json` exists on 1.3.10 and later only: it was added by cb0fffd9 with the attack-declaration fix, so there is nothing to run on 1.3.7 - the fixture is not in that cut, which is a fact about the cut and not a missing measurement. On 1.3.10 (2b759fc8, harness a878c9c8) it is 5 cells, 5 GREEN, 0 RED, rc=0, asserted=18, trailer clean: the gate witness resolves and the four refusals (3215, 3157, 2669, 2616) hold.

3226 Flare Neos is UNMEASURED on both cuts for a stated reason: the ATK clause asserts `p0.atk.0 = 2900` with one Spell/Trap on the field and the value does not move, so the act produces no delta. Unjudgeable here means the cell cannot see a change, not that the card is unreachable.

Rig quirk, recorded so nobody chases it: on this box the FIRST Godot launch after a `pkill` prints only the engine banner and hangs to the timeout; the second launch in a fresh call runs normally. Two rc=124s on 2026-12-09 were that, not cells.

## MENU-DRIVEN DELTA CELLS (zz_menupath_delta.json): 5 cells, 5 GREEN on 1.3.7 and 5 GREEN on 1.3.10

The six fmenu_zone cells above read the mask the zone menu offers. These five TAKE the entry: `card_action`
with action 3 dispatches f53a400 at loc=field, z=0, which is the same entry the menu offers, then answers the
activation prompt and lets the effect resolve, and the cell asserts the board delta the handler cell already
proved. A green here means the effect is reachable and lands through the player path, not only through the
handler.

- 3205 Wild Wingman: the set Spell is destroyed and the only card in my hand is discarded.
- 3210 Glow Neos (phase 2): the opponent's monster is destroyed and p0.zflag.0.no_atk_turn is set.
- 3222 Aqua Neos: my only card is discarded and exactly one card leaves the opponent's hand.
- 3224 Grand Neos: the opponent's only monster returns to the hand.
- 3228 Marine Neos: exactly one card leaves the opponent's hand.

Answer convention: the activation prompt is msg 7 with two buttons, and 0 is the answer that resolves it.
Answering 1 leaves the board untouched and every one of these cells reds with no dialog following: that is the
shape of a wrong answer, not a card defect.

Where a discard is a cost the hand holds exactly one card, so the discard is forced and no cell's claim rests
on which card a picker chose.

1.3.7 (39d6b742, harness f1460590): 5 cells, 5 GREEN, 0 RED, rc=0, asserted=9, auto_answered=0. The pick is
the player's on this cut.
1.3.10 (2b759fc8, harness a878c9c8): 5 cells, 5 GREEN, 0 RED, rc=0, asserted=9, auto_answered=7. Same fixture,
same answers. On this cut the effect's windows arrive after the act's frame budget and the harness answers them
in its closing pump, so the 1.3.10 greens establish reachability and outcome, NOT a specific player pick. Read
them as outcome greens; the clean player-path count is the 1.3.7 one.

No must-fail control is filed with this file. The board that would control it (a card with no legal target)
does not open the entry at all, so every assert already holds before the act and the cell measures nothing: it
came out as a PUMP GAP plus trivially-true asserts and was dropped rather than dressed as a pass. The
counterfactuals for these five cards are the handler cells in hero_ign.json, where 3205 carries an
ALREADY-WORKING cell.
