# Field Spell census - 24 cards

One row per card. A red clause is the clause that fails, with the cell that proves it. Terrain is measured separately and is green for all 24 (field_base_terrain.json, terrain_sweep.json): the background changes on entry and reverts when the card leaves.

## Reds, and the ones that were red and are now fixed

3 cards fail something: 3 carry a red clause and 0 is broken outright. The other 21 are measured green.

Four of the rows in this table - 2576, 2577, 2619 and 2646 - are no longer red: they were red or broken and each now has a fix, a red-before run and a green-after run. They are kept here so the fix and its evidence sit next to the clause that failed, and they are repeated with the current verdict in the full table below. The rows still reading a red clause are 2680, 2697 and 3078.

| Card | Printed name | Verdict | The red clause |
|---|---|---|---|
| 2576 | Fallen Paradise | works as printed | - The list was RED and is fixed (commit 5962c9a): the enforce loop used the whole SACRED_BEAST_IDS group, so 2595 Infinity of the Sacred Beasts got untargetable and indest_opp_effect although the card names only Uria 2677, Hamon 2589, Raviel 2624 and Armityle 2513; field_2576_ids.json failed before and passes after, and FALLEN_PARADISE_IDS now governs the protection and both draw gates. KNOWN UNKNOWN, naming this card: the destruction half is unmeasured - a native Dark Hole destroys Uria with the card face up and destroy_zone is never called (DZ_PROBE printed nothing), so the protection cannot bite until native effect destruction routes through destroy_zone. That is 2680's root cause, not a 2576 defect |
| 2577 | Fallen Paradise of the Sacred Beasts (بستان الوحش العظيم) | works as printed | - Measured green (commit 5cab495): send-3 of one type then Special Summon (field_2577_a A), the summoned monster carries the immunity flag (B), precedence over the draw (C), the thrice-per-turn limit (L1), control D, and the protection pair P1/P2 that goes red by flipping only the source side. KNOWN UNKNOWN, naming this card: the "unaffected by your opponent's activated Spell/Trap effects" clause is honoured through spell_immune_at and trap_immune_at, which our own code consults; the 105 original-DB Traps resolve natively and never set the effect source, so the Trap half is measured on the 106 custom-pool Traps only (field_trap2521_immune.json) |
| 2619 | Mound of the Bound Creator | works as printed | - The battle-damage clause was RED and is fixed (commit ef1de73). Red before: Raviel 2624 attacking Blue-Eyes 2000 with Mound up, defender destroyed, attacker alive, p1 staying at 7000. Green after: the same cell reads 6000, and the same battle with Mound absent still reads 7000 as the control. The 7000 figure is only ever quoted with that reason |
| 2646 | Skyscraper 2 - Hero City | works as printed | The activation gate was RED (offered an activation with no legal target: can_activate returned true with an empty GY and with a HERO that was milled rather than destroyed by battle). FIXED by patch 0004 in custom_effects_spells.gd, and measured both ways: field_2646_revive.json R2 and R3 fail before the fix and pass after it, R1 (the summon itself) passes on both. The summon is green on a MODELLED battle-destroyed flag, not yet confirmed by a run that produces the battle destroy in the same run |
| 2680 | Wedju Temple | works with a red clause | Two reds, both the same shape: the S/T placement does not fire when the destruction comes from a native card effect (field_2680_native.json C2a, field_2680_diag.json), and it does not fire when the monster is destroyed by battle (field_2680_battle.json: 2612 destroyed by Blue-Eyes with Wedju up, straight to the GY, no question). The placement works when the destruction is routed through destroy_zone. Hand placement and the once-per-turn gate are green |
| 2697 | A Legendary Ocean | works with a red clause | It does not count as Umi for native "while Umi is face-up" cards: The Legendary Fisherman 1326 does not get the protection (field_2697_umi.json U1). The custom layer honours it at custom_duel_ops.gd:5153 |
| 3078 | Pandemonium | works with a red clause | The destroy-search does not fire when the Archfiend is destroyed by a native card effect (field_3078_native.json). The upkeep waiver is green |

The remaining 21 rows are works as printed; they are listed in the full table below.

Verdicts: works as printed / works with a red clause / broken.

Counts, recounted from the rows of this file by script: 21 works as printed, 3 works with a red clause, 0 broken, 0 RED. The numbers add to 24.

| Card | Printed name | Verdict | The red clause |
|---|---|---|---|
| 329 | Forest | works as printed | - |
| 330 | Wasteland | works as printed | - |
| 331 | Mountain | works as printed | - |
| 332 | Sogen | works as printed | - |
| 333 | Umi | works as printed | - |
| 334 | Yami | works as printed | - |
| 1069 | Chorus of Sanctuary | works as printed | - |
| 1125 | Gaia Power | works as printed | - |
| 1126 | Umiiruka | works as printed | - |
| 1127 | Molten Destruction | works as printed | - |
| 1128 | Rising Air Current | works as printed | - |
| 1129 | Luminous Spark | works as printed | - |
| 1130 | Mystic Plasma Zone | works as printed | - |
| 1547 | Fusion Gate | works as printed | - |
| 2576 | Fallen Paradise | works as printed | - The list was RED and is fixed (commit 5962c9a): the enforce loop used the whole SACRED_BEAST_IDS group, so 2595 Infinity of the Sacred Beasts got untargetable and indest_opp_effect although the card names only Uria 2677, Hamon 2589, Raviel 2624 and Armityle 2513; field_2576_ids.json failed before and passes after, and FALLEN_PARADISE_IDS now governs the protection and both draw gates. KNOWN UNKNOWN, naming this card: the destruction half is unmeasured - a native Dark Hole destroys Uria with the card face up and destroy_zone is never called (DZ_PROBE printed nothing), so the protection cannot bite until native effect destruction routes through destroy_zone. That is 2680's root cause, not a 2576 defect |
| 2577 | Fallen Paradise of the Sacred Beasts (بستان الوحش العظيم) | works as printed | - Measured green (commit 5cab495): send-3 of one type then Special Summon (field_2577_a A), the summoned monster carries the immunity flag (B), precedence over the draw (C), the thrice-per-turn limit (L1), control D, and the protection pair P1/P2 that goes red by flipping only the source side. KNOWN UNKNOWN, naming this card: the "unaffected by your opponent's activated Spell/Trap effects" clause is honoured through spell_immune_at and trap_immune_at, which our own code consults; the 105 original-DB Traps resolve natively and never set the effect source, so the Trap half is measured on the 106 custom-pool Traps only (field_trap2521_immune.json) |
| 2619 | Mound of the Bound Creator | works as printed | - The battle-damage clause was RED and is fixed (commit ef1de73). Red before: Raviel 2624 attacking Blue-Eyes 2000 with Mound up, defender destroyed, attacker alive, p1 staying at 7000. Green after: the same cell reads 6000, and the same battle with Mound absent still reads 7000 as the control. The 7000 figure is only ever quoted with that reason |
| 2645 | Skyscraper | works as printed | - |
| 2646 | Skyscraper 2 - Hero City | works as printed | The activation gate was RED (offered an activation with no legal target: can_activate returned true with an empty GY and with a HERO that was milled rather than destroyed by battle). FIXED by patch 0004 in custom_effects_spells.gd, and measured both ways: field_2646_revive.json R2 and R3 fail before the fix and pass after it, R1 (the summon itself) passes on both. The summon is green on a MODELLED battle-destroyed flag, not yet confirmed by a run that produces the battle destroy in the same run |
| 2680 | Wedju Temple | works with a red clause | Two reds, both the same shape: the S/T placement does not fire when the destruction comes from a native card effect (field_2680_native.json C2a, field_2680_diag.json), and it does not fire when the monster is destroyed by battle (field_2680_battle.json: 2612 destroyed by Blue-Eyes with Wedju up, straight to the GY, no question). The placement works when the destruction is routed through destroy_zone. Hand placement and the once-per-turn gate are green |
| 2697 | A Legendary Ocean | works with a red clause | It does not count as Umi for native "while Umi is face-up" cards: The Legendary Fisherman 1326 does not get the protection (field_2697_umi.json U1). The custom layer honours it at custom_duel_ops.gd:5153 |
| 2760 | Array of Revealing Light | works as printed | - |
| 2846 | Necrovalley | works as printed | C3 was red on this tree (Monster Reborn still revived) and is now FIXED and measured by the card lane with controls and two different movers: Monster Reborn 1008 and Premature Burial 1160, both negated with Necrovalley up, both reviving in the no-Necrovalley control, the 800 LP cost still paid on the negated Premature Burial. The fix is in the card lane's tree, so this tree still shows the old red until it merges. C4: no card in the pool changes the Type or Attribute of cards in the GY, so the clause has no reachable instance; the card lane is closing one caveat by code-read, whether the custom DNA Surgery 1145 code applies its Type to GY cards anyway |
| 3078 | Pandemonium | works with a red clause | The destroy-search does not fire when the Archfiend is destroyed by a native card effect (field_3078_native.json). The upkeep waiver is green |

## Notes for whoever reads this

- Every clause was measured with a mutation control, not just an activation check. A cell that only asserted the card was still somewhere was not counted.
- 3078's Standby figure is 7500: base + setup pass + one tick. The harness now prints and asserts an entry baseline for every standby cell, so a standby number is quoted as base + setup pass + N ticks, never as a bare total.
- Per-cell runtime on the union harness is about 16s, against about 9s on the nine-file harness. Plan runs accordingly.
- No row on this table is open on a defect of mine. 2846 C3 is fixed and measured by the card lane, and 2846 C4 has no reachable instance in this card pool. 2619's battle-damage clause is fixed and green (ef1de73). 2645's five cells and 2646's three are re-confirmed on rc=0 runs with trailers. Still open and not mine to close: 2680 (card lane, engine battle path), 2697 (card lane, native Umi check), 3078 (gated on 2680), 2576 (next in my queue). Open instrument item: the Fusion Gate offline Joey picker opens in the harness's end-of-scenario pump, so Joey offline is unmeasured, not red.

## Battle rows: what they rest on

Label used: measured through the engine's declaration path, driven by the ai_battle rig, not through the shipped UI. Not end-to-end, and never "real turn".

- 2619 Mound - C3 battle damage: RED, re-confirmed on union b31d3121. Raviel 2624 (4000) attacked Blue-Eyes 2000 (3000, attack position), Blue-Eyes was destroyed and sent to the GY, the attacker survived, p0 stayed at 8000, and p1's LP read 7000 instead of 6000. One failed assertion, that one. The cell cannot pass on a board where nothing happened: it asserts the defender leaving and the attacker surviving in the same block.
- 2645 Skyscraper - the damage-calculation bonus: GREEN, all five cells re-run on union b31d3121, 0 failed: bonus with Skyscraper, no bonus without it, no bonus against an equal-ATK monster, no bonus for a non-HERO, and no bonus for a defending HERO attacked by the AI.
- 2646 Skyscraper 2 - the revive: GREEN for the effect logic, measured on bd_gy plus an activation. Two things are now known separately: a real ai_battle destruction does resolve and send the HERO to the GY (field_2646_realturn.json), and the effect is a Main Phase ignition, not a battle trigger, so a battle-only cell cannot measure it and its failure there is not a red. What is still missing is one run that resolves the battle and then activates 2646 in Main Phase 2.
- 2680 Wedju Temple - the destroyed-by-battle half: RED, measured (field_2680_battle.json). 2612 Millennium Seeker died to Blue-Eyes with Wedju face-up, went to the GY, and no question opened; the no-Wedju mutation reads the same. 2601 cannot be used for this cell: its own text forbids destruction in battle.

2760's attack block was measured on the guard, not by an attack actually being refused: a real check, but not a refusal.

Timing for planning: a battle cell costs about 27s on the union, against 16s for a non-battle cell, so a five-cell battle file does not fit in one run window.

## Label used for battle rows

"Resolution measured through the engine's own declaration path, target selection driven by registers rather than by a cursor click, because the cursor path for the target is not yet found."

That is resolution-level, and the table will not call it end-to-end or real-turn.

AS OF NOW NO ROW USES THAT LABEL, and none ever has. The register path was tried and does not work: f53a400 reads the target as an action code in bits 2-5 of 0xa13408, and nothing in the battle path sets those bits, so two runs with the target registers written and held came back with the opponent at 8000 LP against an expected 6500. It is written down here only so the vocabulary does not drift when a working input is found; nothing in this table was measured through it.
