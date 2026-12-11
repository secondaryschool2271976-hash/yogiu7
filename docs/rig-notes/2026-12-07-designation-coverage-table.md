# Two-candidate designation class: what is measured, 2026-12-07

Tree 2de36a24, harness 64a265dc (12822 lines), Godot 4.7.2, data pack /tmp/data. Twenty-six cards measured, each with a control that names the other candidate and must go red. Every verdict below is a cell that ran to EXIT 0 with `guards_charged=0` and `pump gaps=0`.

The class is 34 ids. The other eight are not measured: 2870, 2877, 3038, 2803 wait on the `net_destroyed` candidate-list hunk in the harness; 2546, 2613, 2689 wait on board states the harness cannot build yet (a chain path, an Eyes Restrict board, an opponent set S/T board); 2674 has no picker at all and is a win-condition check, not an effect.

| Card | Verdict | What the cell proves | What it does NOT prove |
|---|---|---|---|
| 2812 Swarm of Scarabs | green, +4 asserted | `pick_ids` names a non-default row and the named row is the one that resolved; control naming the other row goes red | nothing beyond the row choice; the activation cost path is not asserted |
| 2526 Cerulean Sacred Phoenix | green, +4 | the option gate is declined, then the source list pick names a non-default row | only the source pick; the destroy branch after the pick is not asserted |
| 2572 Exiled Force | green, +3 | row 1 of 3 in the target list is the row that resolved | the tribute cost is not asserted |
| 2568 Thunder Giant | green, +5 | discard row 1 of 6, then target row 1 of 2, both named | the ATK comparison rule that builds the target list is not asserted |
| 3151 Plasma Vice | green, +5 | same two-window shape, both rows named | as above |
| 2542 DMG Dragon Knight | green, +4 | same two-window shape, both rows named | as above |
| 2765 Throwstone Unit | green, +4 | tribute row 1 of 2, then target row 1 of 2 | the ATK condition on the target is not asserted |
| 2886 Dark Jeroid | green, +2 | summon-trigger list, row 1 of 3 | the ATK reduction is not asserted |
| 2693 Zaborg | green, +3 | `summon_trigger` how=tribute, row 1 of 3 | the destroyed monster's own trigger is not asserted |
| 2675 Tsukuyomi | green, +2 | `summon_trigger` how=normal, row 1 of 3 | the position change is not asserted |
| 3100 Freed the Brave Wanderer | green, +5 | two pile windows answered in order, then a list pick | the banish count rule is not asserted |
| 2839 Swarm of Locusts | green, +3 | the window names a row and the row resolves | the rows are zone-labelled ("Face-down Spell/Trap 2"), so this names a ZONE, not a card id - the weaker claim |
| 2587 Granmarg | green, +2 | same, tribute summon shape | same weaker claim: zone-labelled row |
| 2903 Apprentice Magician | green, +2 | the counter lands on the row-1 Spellcaster, not the row-0 one | the counter's later use is not asserted |
| 3270 Ice Edge | green, +2 | a battle-damage-hook window answered with `list_picks`, row 1 of 2, Cancel offered | the direct-attack condition is asserted only through the act's `direct: true` flag |
| 2911 Union Rider | green, +2 | the second Union monster is taken and the first stays | the equip link it creates is not asserted |
| 2995 Guardian Ceal | green, +3 | the equipped card is sent, then the second opponent monster is destroyed | that the send was a cost and not a target |
| 2705 Woodland Sprite | green, +3 (re-run) | second of two identical equips sent (GY witness), first stays, 500 damage lands | the first version of this cell was vacuous (see the doc); the re-run is the evidence |
| 3084 Dark Master - Zorc | green, +3, seed 2 | the 3-5 branch opens a window and row 1 resolves | the 1-2 and 6 branches are not asserted; the seed is part of the claim |
| 2935 Roulette Barrel | green, +5, seed 5 | the two-roll Level window, row 1 of 2 resolves and four monsters stay | other seeds produce different windows; the "choose one of two results" text divergence is not tested |
| 2519 BEUD | green, +3 | a set card is a legal candidate and row 1 of 2 resolves in the Battle Phase | the special-summoned-this-turn candidate class is not asserted |
| 2567 Elemental HERO Tempest | green, +3 | the cost send and the target choice, both named, with the window order proved by the board | HALF-MEASURED: the battle protection is a zflag no act in this cell tests |
| 2590 Horus the Black Flame Deity | green, +3 | hand activation gate, discard cost, then a field target, order proved by the board | the second clause (the special summon from hand when a Horus monster leaves) is not asserted |
| 1532 Skull Lair | green, +3 | N follows the chosen monster's Level: 1 GY monster banished, the Level-1 monster destroyed | the choice of a higher-Level monster (a larger N) is not asserted |
| 3025 Cyber Raider | green, +4 | the destroy branch resolves on row 1 of 2 with the destination witnessed in the GY | the equip-to-itself branch is not asserted (it needs both branches available, which changes the window) |
| 3158 Elemental HERO Ocean | green, +3 | the optional gate is accepted, the standby window offers three Elemental HEROes, row 1 returns to hand | the GY-first path (an automatic pick, no window) is not asserted |

## How to read the number

"Twenty-six measured" means twenty-six cards where a fixture, run on the tree above, made the card ask a question with at least two real candidates, answered a row that is not the engine's default, and had a paired control naming the other candidate go red. It does not mean twenty-six cards are correct. The last column is the honest limit of each claim: four of the twenty-six (2526, 2567, 3025, 3158) assert one branch of a card with more than one, and two (2839, 2587) name a zone rather than a card id.
