# HERO 32 card matrix (build-135), written from measurement

Every row below is a cell that RAN. Nothing is carried forward from the previous matrix: a card with no cell in this table was not measured here, and a cell that could not be judged carries its reason.

## Inputs

| item | value |
|---|---|
| tree | 4e09d54f, 7a197161, 54da0fa1, 4eed724c and 78138798 for the rows re-run on later tips and f7bf1a3a for the rows re-proved on the 2026-12-12 pin move |
| harness | 8db49fa9 (15,250 lines) / cb68656c (15,306) / a8caddc1 (15,546) / add46f6a (15,569) / de9285f5 (19,435 lines) |
| rig | xvfb, no --headless |
| pack | extra_cards.json rows=883 sha256=58e8669ab7f64ea7 |
| source rows | /downloads/hero32_measure_cells.tsv (pin column kept per row) |

## Counts

74 cells in 19 files: **54 GREEN, 6 RED, 14 UNMEASURED**, xvfb no --headless, harness 8db49fa9 (15,250 lines) at tree 4e09d54f for the first sweep, with rows marked 7a197161 / cb68656c, 54da0fa1 / a8caddc1 4eed724c / add46f6a and 78138798 / add46f6a re-run or newly measured on later tips. Counts are per-run: this table is the state at the newest run of each cell, and the pin column says which.

## Amendments

2026-12-12, main b4045d0c, harness 2d11ac2b (19,351 lines), xvfb no --headless, --game=yugi. The counts line above is the
first-sweep count (harness 8db49fa9 at tree 4e09d54f) and is deliberately NOT restated: the rows added since then are
pinned per row. What changed here and why:

- The 3215 pile row was RED because its cell (hero19_b.json) asked the pile for 0x400, the action code this instrument
  reserves for a card's OWN procedure summon (the contact fusions 3210/3211/3221-3224 use it; ctl_contact_fusion_route.json
  pins that reading). Grandmerge 3215 prints 2 'HERO' Normal Monsters / Must be Fusion Summoned / ... and its only
  route to the field is a Fusion Summon, so the pile must offer nothing without a fusion card and 0x400 would be the bug.
  Measured on main: the same board with Fusion Gate 1547 face up does make the pile offer the Gate's 0x200, so the 0 is a
  refusal and not a dead pile, and 3211 in the same run still returns 0x400 on the same harness. The cell was recut to the
  printed rule and paired with that positive control; both are GREEN at b4045d0c / 2d11ac2b.
- hero3215_grandmerge.json had no recorded row here. It is green on main (asserted+2: field 3215 and ATK 1800) and its row
  is added above.
- The 3227 Honest Neos and 3203 Terra Firma cells in hero19_b.json were RED on main for a reason that is worth writing down
  once, because it will bite the next cell writer: both declared their pick as `answers` plus `allow_open_prompt`, and the
  harness printed ANSWERS CREDIT WITH NO WINDOW / ANSWERS UNACCOUNTED with the answer landing on dlg:msg=-1/type=1 against
  windows=0. The window is a DECLARE PICKER, so the key that answers it is `list_picks`, not `answers` - the same two-line
  fix that landed for 3222. Recut with `list_picks` and both are GREEN at 08042ff7 / 2d11ac2b, asserted+3 each, no !! lines.
- THE SECOND HALF OF THAT LESSON, measured: a picker with ONE legal option is auto-answered by the engine, so a cell that
  declares a pick on a one-candidate board is a REFUSAL (R-AA, "the dlg window was answered by the ENGINE"), not a
  measurement - the 3227 claim on a lone Avian read exactly that way. Both repaired cells therefore put a SECOND legal
  candidate on the board and pick between them, which is also what proves the declared pick is honoured: the companion
  cells that pick the other row read 3700 instead of 3500 (3227: Burstinatrix 1200 -> 3700; 3203: Burstinatrix 1200 ->
  3700 with Avian left on the field), and those two companions are GREEN on the same run.
- PIN MOVE 2026-12-12, after the three commits landed as 1f1d1f21, 05d7dc5c and 598cbdf7 and then the re-cut onto main: the
  3215 pile pair, 3227 and 3203 rows above are pinned abbba395 / 8a1e42b5. Each claim was FIRST measured at 08042ff7 and
  then re-proved at the landed tip, because a matching md5 proves the fixture is the one that shipped, not that the
  neighbours' code still reads the same: since 08042ff7 eleven files under game/duel have changed (+403/-16, including
  custom_effects_monsters_2.gd, where the 3203 and 3227 handlers live) and the harness moved in the same window too (the
  bp_ans audit fix took it from 2d11ac2b @19351 to 8a1e42b5 @19358), which changes no verdict. The pin names the tip the
  verdict was last re-proved at, so the next reader does not have to repeat that run to find out whether it still holds.
  Re-proved here: hero19_b.json at abbba395, 9 cells, 8 judged_passed, 1 UNMEASURED (the pre-existing 3236 CONTROL static
  expect), rc=4. The 3215 Grandmerge Polymerization row keeps its b4045d0c pin: that cell was not re-run at this tip, and a
  pin may only name a tip the verdict was re-proved at.

- PIN MOVE 2026-12-12 (second), after main moved to f7bf1a3a: the 3203, 3215 pile pair, 3227, 3215 clause-2 and both 3251
  rows are re-pinned f7bf1a3a / de9285f5. The pins they carried (abbba395 / 8a1e42b5 and 448baa4d / 8a1e42b5) were checkable,
  not unreachable: abbba395 and 448baa4d are both real commits and both ancestors of origin/main, and the second element of
  every pair is the harness md5, which at abbba395 is 8a1e42b5fa01ec1dd7e9fb69da5cb3b8 @19358. They were only stale, and the
  engine moved under them since: f7bf1a3a carries a deck-art prewarm in normal_duel.gd, a per-frame await loop inside the
  scene these cells run in, so a verdict proved before it is not a verdict at it. Re-proved here, xvfb X11, --game=yugi
  --strict, harness de9285f5 @19435, pack rows=901 sha256=752c3b063a2d8b1d: hero19_b.json 9 cells, 8 judged_passed, 1
  UNMEASURED (the pre-existing 3236 CONTROL static expect), rc=4, its two !! lines being the sanctioned expect_fail control
  ("expected can_special_summon == true" and "expected (CONTROL, must fail) p0.field.any:3210 == true, got false", cell
  control-ok); hero3215_clause2.json 1 cell GREEN asserted+5; hero3251_battle.json 2 cells GREEN asserted+4 each, no !!
  lines. refused_by_rule all zero in all three runs.

## Card rows

| card | cell | verdict | pin / harness | reason when not judged |
|---|---|---|---|---|
| 3200 | 3200 CONTROL: the same board with an empty Graveyard reads the printed 2500 | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p0.atk.0) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3200 | 3200 Escuridao: +100 ATK for each Elemental HERO in my Graveyard, two in the GY reads 2500 -> 2700 | UNMEASURED | 4e09d54f / 8db49fa9 | every asserted key already held its expected value before the act (1 of 1: p0.atk.0) - the cell asserts the board it set up, not a change the act made. Declare allow_static_expect if an unchanged value is the claim - not a pass, not a card finding) |
| 3201 | Voltic 3201: inflicts battle damage -> Special Summon 1 banished Elemental HERO monster | RED | 4e09d54f / 8db49fa9 |  |
| 3203 | 3203 Terra Firma GREEN-AFTER: it Tributes the face-up Elemental HERO Avian 2555 beside it and gains that monster's 1000 ATK until the End Phase, reading 3500 rather than its printed 2500. | GREEN | 4e09d54f / 8db49fa9 |  |
| 3203 | 3203 Terra Firma: Tribute the face-up Elemental HERO the player picks (Avian 2555, 1000) and gain its ATK until the End Phase, 2500 -> 3500, with Avian leaving the field and Burstinatrix 2557 staying at 1200. The pick is declared as list_picks; the answers shape this row used to record is answered by the ENGINE and credited to no window, so it reads RED on main | GREEN | f7bf1a3a / de9285f5 |  |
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
| 3215 | 3215 Grandmerge: with Avian 2555 + Clayman 2558 on the field and no Fusion Gate, the pile offers NOTHING (0). The card prints "Must be Fusion Summoned" and has no own-procedure summon, so the 0x400 this row used to ask for was a rules error in the cell, not a card defect | GREEN | f7bf1a3a / de9285f5 |  |
| 3215 | 3215 positive control for the row above: the same board with Fusion Gate 1547 face up makes the pile offer the Gate's Fusion Summon (0x200 = 512), so the 0 is a refusal and not a dead reader | GREEN | f7bf1a3a / de9285f5 |  |
| 3215 | 3215 Grandmerge is Fusion Summoned by Polymerization 1003 from Avian 2555 + Burstinatrix 2557 and the printed clause sets ATK/DEF to the combined original Levels of the materials x 300, 6 x 300 = 1800 (cell hero3215_grandmerge.json, green on main and recorded here for the first time) | GREEN | b4045d0c / 2d11ac2b |  |
| 3215 | 3215 CLAUSE 2: after the Polymerization summon above, a DECLARED attack (p_attack) on the Level 8 Armed Dragon LV7 2512 in DEFENCE destroys it and the card Tributes itself to Special Summon Shining Phoenix Enforcer 3216 from the Extra Deck, which reads 3400 - 300 for each of the three Elemental HERO cards in the Graveyard (hero3215_clause2.json). The DECLINE branch is not measured: the engine takes the optional without opening a dialog | GREEN | f7bf1a3a / de9285f5 |  |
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
| 3227 | 3227 Honest Neos: discard it, then the HERO the player picks gains 2500 ATK (Avian 2555 1000 -> 3500, Burstinatrix 2557 stays 1200) and 3227 goes to the Graveyard. The pick is declared as list_picks; the answers shape this row used to record is answered by the ENGINE and credited to no window, so it reads RED on main | GREEN | f7bf1a3a / de9285f5 |  |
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
| 3251 | 3251 BATTLE PROTECTION: the opponent's face-up Clay Guardian protects their OTHER Elemental HERO - my 4500 attacker connects on Avian 2555 by input, the 3500 damage lands (P1 8000 -> 4500) and Avian is NOT destroyed (hero3251_battle.json). The protection is continuous (indest_battle written on the other zones at custom_effects_monsters_2.gd:5376), not a prompt at attack declaration: the port never asks | GREEN | f7bf1a3a / de9285f5 |  |
| 3251 | 3251 BATTLE PROTECTION CONTROL: the same attack on the same board with Clay Guardian removed - Avian IS destroyed and the damage is the identical 3500, so the survival above is a property of 3251 and not of the attack route | GREEN | f7bf1a3a / de9285f5 |  |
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


## Corrections from lane 3545, 2026-12-09 (tree `cd955421`, harness `3f29005b`)

Eleven ids were re-measured on the tip of `notes/coin-call-hero-audit`. Every row below is a cell that ran there;
the run line is in `docs/lane-hero3545-2026-12-09.md`. Rows above this section that these cells contradict are named
with the cell that contradicts them, and the row above is left as it was written so the two runs stay comparable.

| card | cell | verdict on cd955421 | what changed or why it disagrees |
|---|---|---|---|
| 3216 | `hero_lane3545_atk.json` :: 3216 +300 ATK for each Elemental HERO in my GY (an effect-destroy puts a HERO in the GY, 2800 -> 3100) | GREEN | closes the UNMEASURED row above: the cell has an act that moves the value |
| 3216 | `hero_lane3545_atk.json` :: CONTROL, the same act destroys a non-HERO and the ATK stays 2800 | GREEN | the other half of the clause |
| 3220 | `hero_lane3545_atk.json` :: 3220 +300 ATK for each monster in my GY (3100 -> 3400) | GREEN | first measurement of the ATK clause |
| 3220 | `hero_lane3545_atk.json` :: CONTROL, a destroyed Spell in the GY leaves it at 3100 | GREEN | |
| 3220 | `hero_lane3545_protect.json` :: cannot be destroyed by card effects | GREEN | pair with the same act on 3216, which is destroyed |
| 3211 | `hero_lane3545_atk_3211.json` :: +400 ATK for each card on the field (two cards -> one, 3800 -> 3400) | RED before `a039ddb5`, GREEN after | the tree had no 3211 arm in the static ATK table at all; the arm was added and the same cell now reads 3400 |
| 3221 | `hero_lane3545_ignition.json` :: once per turn destroy all Spell and Trap Cards on the field | RED before `a039ddb5`, GREEN after | 3221 had no ignition branch and no `IDS` entry; both were added. The face-down control is GREEN both ways |
| 3210 | `hero_lane3545_glow.json` :: rider, destroyed card is a Trap -> change to Defence, with the native Trap 1178 | GREEN | the first version of this cell read RED with 2522 and 2726. Neither is a Trap in the pool's table: 2522 is Brain Control (0x16 Spell) and 2726 Second Coin Toss is typed 0x16 Spell in `extra_cards.json` although its printed card is a Trap. With a card the table really types 0x15 the branch works - and the two non-Traps go to the Spell arm, which is what the code says |
| 3210 | `hero_lane3545_glow.json` :: rider, destroyed card is a Spell -> may attack directly | GREEN | |
| 3214 | `hero_lane3545_name.json` :: the name becomes the sent material's (isnamed Avian true after, false with no activation) | GREEN | first measurement of the name clause |
| 3227 | `hero_lane3545_ignition.json` :: second effect, discard a HERO and gain its ATK (2500 -> 3500), with a BEFORE cell at 2500 | GREEN | first measurement of the second effect |
| 3222 | `hero19_riders.json` :: 3222 Aqua Neos RIDER, discard 1 then destroy 1 random card in the opponent's hand | RED, and the cell is what is wrong | the row above records GREEN on `78138798` and the clause does work on `cd955421`: the run's own lines read p0 hand 6 -> 5 with `gy=[2522]` and p1 hand 5 -> 4 with `gy=[2522]`. The RED is the cell's two stale hand counts (`p0.hand.count` expected 1 on a hand that starts at 6; `p1.hand.count` expected 5 when its own name says 5 -> 4). `hero_lane3545_ignition.json` :: 3222 both GYs 0 -> 1 is GREEN and is the claim to quote |
| 3224 | `hero19_riders.json` :: 3224 Grand Neos RIDER, return the opponent's monster to the hand | RED | the row above records GREEN on `78138798`. Here the bounced card 2620 lands in the Extra Deck pile (`fusion=[2620]`) |
| 3224 | `probe_lane3545_bounce.json` :: the same bounce with the native id 81 | GREEN | so the Extra Deck landing is the extra-pool id (2620 >= 2500) and not a `bounce_zone` defect: the matrix row stands for native ids, and the `hero19_riders` cell needs a native target |
| 3223 | `hero_dark.json` :: the negation targets a face-up Effect Monster | UNMEASURED, cell defect | the cell leaves the target window to the engine (`AUTO-ANSWERED PROMPT ... 'Choose the target'`). `hero_lane3545_dark.json` answers it with `prompt_pick: "Heat"` and is GREEN (2000 -> 1600, negated flag set), with a face-down control and a BEFORE cell |

No mis-typed row in the pool: checked all 883 rows of `extra_cards.json` by passcode against YGOPRODeck's card
dump - zero Spell/Trap/Monster mismatches. 2726 Second Coin Toss is a Continuous Spell in the print, so the pool row
is right; the wrong type was in `hero19_riders.json`'s filler note, which calls 2521/2522 "the 40 stand-in Traps"
when 2522 is Brain Control, a Normal Spell.
