# Elemental HERO class, card by card (2026-12-13, base main 69a50398 = 1.8.4)

Written by the Elemental HERO lane. Every row is one of four things and says which:

- **FIXED** - a clause was missing from the tree, a cell measured it RED first, an arm was added, the same cell now reads GREEN with a must-fail twin.
- **READ** - the printed clauses were read against the code on this tree and every one of them has an arm. No cell was written by this lane; where a cell already exists the matrix `HERO32_MATRIX_INDEX.md` names it.
- **GAP** - a printed clause has no arm, with the reason it was not written tonight.
- **VANILLA** - no printed effect to measure.

Instrument for every measurement below: base main 69a503984592cffcc6afe6695170dc3ed6de65f4, harness `duel_harness.gd` md5 ee1d9a3b710da18a7b62a6ffd27f37c6 @21,319 lines, Godot 4.7.2 stable (sha256 cadd3204...29e4), data pack md5 25c970ccefa30bb49e661e3e05916ecd, xvfb (not `--headless`), `--game=yugi`.

## Fixed in this lane

| card | clause | red before | green after | twin |
|---|---|---|---|---|
| 3260 Absolute Zero | "If this card leaves the field: Destroy all monsters your opponent controls." | 4 keys failed: both opponent monsters still on the field, neither in the GY (`hero3260_leavefield.json`) | GREEN asserted+5, rc 0 | the same effect-destruction on the same board with Mudballman 3146 leaving instead: the same key fails, declared `expect_fail` |
| 3220 Shining Neos Wingman | "If this card destroys a monster by battle: Inflict damage to your opponent equal to that monster's original ATK." | p1.lp 5900 where the card prints 4900 (`hero3220_burn.json`) | GREEN asserted+4, p1.lp 4900 | the same attack with a plain 4500 attacker asserting the claim's own 4900: RED at 4500 |
| 3262 Brave Neos | "When this card destroys an opponent's monster by battle: You can add 1 Spell/Trap from your Deck to your hand that specifically lists the card 'Elemental HERO Neos' in its text." | Neo Space 3292 stayed in the Deck (`hero3262_search.json`) | GREEN asserted+4, 3292 in hand and out of the Deck | (a) attacker swapped for 3220, asserting the add: RED; (b) A Legendary Ocean 2697 on top of the Deck, asserting it IS added: RED, so the clause is a filtered search and not a top-of-Deck take |

| 3220 Shining Neos Wingman | "If this card is Special Summoned: You can destroy cards your opponent controls up to the number of different Attributes among the monsters on the field." | no arm existed (see the gap list below) | GREEN asserted+4, rc 0, via `hero3220_clause4.json`: Polymerization fuses 3220 from Neos 2561 + Flame Wingman 2559 ON THE FIELD while p1 controls Avian 2555 (WIND) and Burstinatrix 2557 (FIRE), three Attributes on the field against two opponent cards, and both are destroyed | the same Polymerization and the same materials with the opponent's side EMPTY, asserting the claim's own destruction keys - RED, declared expect_fail |

| 3203 Terra Firma | "You can Tribute 1 face-up \"Elemental HERO\" monster; this card gains ATK equal to the Tributed monster's ATK, until the End Phase." | the arm was there (custom_effects_monsters_2.gd:2086 resolve, :1342 can_activate) and no cell could fail on it | GREEN asserted+3, rc 0, via `hero3203_atk.json`: the effect tributes Burstinatrix 2557 (ATK 1200) and 3203 reads `p0.atk.0` 2500 -> 3700, with 2557 in the GY and off the field. 1200 is chosen so a code adding a constant (1000, or its own 2500) reads a different number | the same activation with a NON-Elemental HERO across the board (2620) asserting the claim's own three keys - RED, declared expect_fail. The card's ARRIVAL is measured in the same file: Polymerization 1003 fuses Ocean 3158 + Woodsman 3154 from the hand into 3203 (GREEN), with the same Polymerization and Avian 2555 in place of Woodsman as the RED twin |
| 3203 Terra Firma, "until the End Phase" | same clause, second half | not measurable yet | NAMED GAP: the boost is turn-bound in the product (`CustomCardEffects.eff_atk` counts a `temp_atk` entry only while `entry[1] >= turn`, custom_card_effects.gd:2106-2111, written at custom_duel_ops.gd:2367-2377), but no route here can read `eff_atk` on a later turn. The `st_native` act answers a field monster's activation windows at the END of the act (duel_harness.gd ANSWER TAIL / cell-end pump), so a `next_turn` or `end_phase` step always runs BEFORE the effect resolves - measured: the EP cell resolved the tribute after the End Phase step and read 3700. `end_phase_tick` cannot follow an activation (its own comment: "this act has no step list"). ARRIVAL NOW MEASURED (2026-12-14): the same two cells carry a `3203 FUSION ARRIVAL` claim and twin - Polymerization 1003 with Ocean 3158 + Woodsman 3154 in the HAND fuses into 3203 (claim GREEN: 3203 on the field, both materials and the Spell in the GY), and the twin with Avian 2555 in place of Woodsman never arrives (RED, expect_fail). The rig lesson: a FIELD-material fusion is the wrong shape here - the declare picker took Woodsman off the field and returned Ocean to the hand, so the f40/f60 field picks then addressed an emptied zone (id 0). Hand materials with picks at `loc: 11` is the shape the tree's own working Polymerization cells use, and a step-level `answers` on that route is never consumed, which refuses the cell R-DU. | - |

| 3228 Marine Neos | "Once per turn: You can destroy 1 random card in the opponent's hand." | the old green rested on `p1.hand.count`, and the harness itself warns that reader is PADDED TO SIX (4 declared arrives as 4 + 2 fillers), so a count there cannot witness a hand being destroyed | GREEN, rc 0, via `hero3228_rider.json`: 3228 alone on p0's field against TWO declared cards in p1's hand (2555 Avian, 2566 Sparkman), and the claim is `p1.grave.count == 1` - taking the whole hand reads 2, taking nothing reads 0, and the random card is deliberately not named | the same board and the same ignition asserting `p1.grave.count == 0` - RED, declared expect_fail |
| 3205 Wild Wingman, the gate | "You can discard 1 card to target 1 Spell/Trap Card on the field; destroy that target." | the two refusal arms read UNMEASURED, because a static cell whose only key is `expect_can` cannot be witnessed - nothing in the cell moves | GREEN, rc 0, via `hero3205_gate.json`: with no Spell/Trap anywhere on the field the ignition is not offered and `p0.hand.has:2555` still holds | GATE WITNESS (declared `expect_fail` + `mutant`): the same activation on a board that DOES hold a set Trap Hole 335, with that zone's 12-bit card index cleared in memory (zone(1,5) = 10561940), so the only legal target disappears and the witness goes RED on the claim's own key |
| 2567 Tempest | "You can send 1 other card you control to the GY, then target 1 monster you control; while this card is face-up on the field, that monster cannot be destroyed by battle." | the two halves were measured SEPARATELY and never linked: `zz_designation_2567_cost.json` measured the cost, and `zz_bt_2567.json` measured the protection reader by SEEDING `tempest_prot_by` by hand. Nothing proved the card stamps that flag itself | GREEN asserted+3, rc 0, via `hero2567_stamp.json`: Tempest's own activation sends Mudballman 3146 to the GY (`p0.grave.has:3146` true, `p0.field.any:3146` false) and stamps `p0.flag.0.tempest_prot_by` = 1182 on the target it chose, measured then asserted. With `zz_bt_2567.json` (seeded flag survives 4500, unflagged control dies) the chain is now card -> stamp -> survival | the same card and the same activation with Tempest ALONE on my side, so the cost cannot be paid (`can_activate` needs `total_field_cards >= 2`) - RED on all three keys, declared expect_fail |

| 3174 Blazeman | "If this card is Normal or Special Summoned: You can add 1 \"Polymerization\" from your Deck to your hand." and "...send 1 \"Elemental HERO\" monster from your Deck to the GY, except \"Elemental HERO Blazeman\", and if you do, this card's Attribute and ATK/DEF become the same as the monster sent to the GY..." | the search cells could not fail (EH-3174E/F both answer yes and both assert the arrival), and the copy clause had no cell at all | GREEN asserted+2 each, rc 0, via `hero3174_blazeman.json`: the summon trigger accepted puts Polymerization 1003 in the hand and out of the deck; the Main Phase ignition sends Heat 3152 (1600/1200 FIRE) to the GY and Blazeman reads `p0.atk.0` 1600 where its own ATK is 1200 | two twins, both declared expect_fail: the same summon and deck with the trigger DECLINED (1003 stays in the deck), and the same board and deck with Blazeman SET face-down so the ignition is not offered (ATK stays 1200) |

| 2556 Bubbleman | "If this is the only card in your hand, you can Special Summon it (from your hand). When this card is Summoned: You can draw 2 cards. You must control no other cards and have no cards in your hand to activate and to resolve this effect." | only diagnostic probes existed, and the DRAW clause had no cell at all | GREEN asserted+4, rc 0, via `hero2556_bubbleman.json`: with `hand_exact` (without it the fixture pads every hand to six, so "the only card in your hand" could never be true) Bubbleman summons itself from a one-card hand and the declared top card of the deck reaches the hand | two twins, both declared expect_fail: the same card in a hand of TWO stays in the hand, and the same summon with ONE other card I control draws nothing - the second one is the printed gate |

| 3166 Captain Gold | "You can discard this card to the Graveyard; add 1 \"Skyscraper\" from your Deck to your hand." | the claim existed and nothing could make it fail | GREEN asserted+3, rc 0, via `hero3166_captaingold.json`: 3166 leaves the hand for the Graveyard and Skyscraper 2645 arrives | the same discard with Avian 2555 on top of the Deck instead - the can gate needs 2645 to be findable, so the activation is refused and all three claim keys fail, declared expect_fail |

| 3174 Blazeman, third line | "You can only use 1 \"Elemental HERO Blazeman\" effect per turn, and only once that turn." | no cell at all | GREEN asserted+2, rc 0, via `hero3174_hopt.json`: with the per-player flag `blazeman_turn` seeded for THIS turn the summon-trigger search is not offered and Polymerization stays in the Deck - the state the card is in after its other effect was used | two arms, and the file needs both: a MUTANT first (the same board with the flag seeded for a PAST turn, asserting the static claim's own keys, RED and declared expect_fail + mutant) and a WITNESS last (no seed, the search fires). A static expectation is only a measurement when a mutation on the same board turns it red earlier in the file |

The add set for 3262 is measured off the pool, not guessed: every row of `assets/cards/extra_cards.json` searched for "Elemental HERO Neos" (and the older "Elemental Hero Neos" spelling) gives nine Spells/Traps - 3186, 3287, 3290, 3292, 3294, 3295, 3297, 3311, 3314.

## Gaps, with the reason each was not written

| card | printed clause | what is missing |
|---|---|---|
| ~~3220 Shining Neos Wingman~~ | CLOSED 2026-12-14: the clause is implemented and measured - see the fixed table above. | - |
| 3265 Divine Neos | "...and until the End Phase it also gains the banished monster's effects." | The +500 ATK half is implemented (custom_effects_monsters_2.gd, the 3265 arm). Grafting one card's effect list onto another card for a turn is a capability the tree does not have; nothing in `duel/core` copies an effect list between cards. |
| 3271 Liquid Soldier | "If this card is used as Fusion Material for a 'HERO' monster, and sent to the GY or banished: You can draw 2 cards, then discard 1 card." | No arm in `CustomEffectsMonsters2.on_sent_to_gy`. The material record it would read exists - `_note_fusion_materials` writes `state["fused_ids"]` per fused zone - but nothing reads it for this card, and the ordering between the material hitting the GY and the fused zone being written was not measured. |
| 3273 Solid Soldier | "If this card is sent from the Monster Zone to the GY by a Spell effect: You can target 1 'HERO' monster in your GY, except 'Elemental HERO Solid Soldier'; Special Summon it in Defense Position." | No arm. The cause signal exists (`state["resolving_card"]`, the reader 3905 uses to prove a Spell caused a summon) but no cell was built that drives a Spell-caused send of this card. |
| 2562 Neos Alius | "While this card is a Normal Monster on the field, you can Normal Summon it to have it become an Effect Monster ... this card's name becomes 'Elemental HERO Neos'." | The tree has no Gemini mechanic at all (`grep -i gemini duel/core` finds only Toon Gemini Elf's name). Instead `extra_card_effects.gd:270` counts Alius as Neos unconditionally, which `neospace_3292_aura_probe.gd` already calls the Gemini simplification. The re-Normal-Summon is not measurable without the mechanic. |

## Read card by card, clauses against code

Each line names the clause arms found on this tree. A card here is "no missing clause found by reading", not "measured green": the cell column points at `HERO32_MATRIX_INDEX.md` where one exists.

| card | printed clauses | arms found | cell |
|---|---|---|---|
| 2555 Avian | none | VANILLA | many |
| 2556 Bubbleman | CLAUSE 1: "If this is the only card in your hand, you can Special Summon it (from your hand)." CLAUSE 2: "When this card is Summoned: You can draw 2 cards. You must control no other cards and have no cards in your hand to activate and to resolve this effect." | `custom_effects_monsters_1.gd:267` (the summon) and `:2226` (the draw and its two-part gate) | **MEASURED 2026-12-14** by `hero2556_bubbleman.json` (3 cells GREEN, rc 0). Before this the card had ONLY diagnostic probes (probe_lane12d/e/f) - no cell with a witness - and clause 2 had no cell at all. CLAIM: hand_exact one card, it Special Summons itself, the hand goes to 0 and the declared top card reaches the hand; TWIN 1: the same card in a hand of TWO is refused; TWIN 2: the same summon with one other card I control draws nothing, which is the printed gate measured rather than assumed |
| 2557 Burstinatrix | none | VANILLA | yes |
| 2558 Clayman | none | VANILLA | yes |
| 2559 Flame Wingman | battle-destroy burn = destroyed monster's ATK | `acid == 2559 or 2565 or 3281` | yes |
| 2560 Infernal Rage | add a "Favorite" card; Tribute if fused with a Normal monster | two arms + the summon hook | yes (hero2560_favorite_location) |
| 2561 Neos | none | VANILLA | yes |
| 2563 Neos Kluger | pre-damage burn; SS Neos Wiseman | two burn arms; the Wiseman arm no-ops because 3296 is a different row (documented in the arm) | yes |
| 2564 Neos Knight | half the Warrior material's ATK; second attack | `_note_fusion_materials` + the second-attack gate | yes |
| 2565 Shining Flare Wingman | +300 per E-HERO in GY; battle-destroy burn | both arms | yes |
| 2566 Sparkman | none | VANILLA | yes |
| 2567 Tempest | send 1 card, protect 1 monster from battle destruction | `2567` arms in monsters_1 | **MEASURED 2026-12-14**: the link from the card's own activation to the stamped protection by `hero2567_stamp.json` (2 cells GREEN, rc 0 - the cost card reaches the GY and `tempest_prot_by` = 1182 lands on the target it chose), on top of `zz_bt_2567.json` for the survival itself |
| 2568 Thunder Giant | discard 1, destroy a monster with lower original ATK | can_activate + resolve arms | yes |
| 2569 Voltic Thunder | field nuke when behind on cards; Tribute | three arms | yes |
| 2570 Wildheart | unaffected by Trap effects | the Trap-immunity reader | yes |
| 3145 Steam Healer | battle-destroy gain LP = ATK | `acid == 3145` | yes |
| 3146 Mudballman | none | VANILLA | yes |
| 3147 Mariner | direct attack while a face-down S/T exists | `cid == 3147` | yes |
| 3148 Phoenix Enforcer | cannot be destroyed by battle | `cid == 3148` | yes |
| 3149 Bladedge | piercing | the piercing table | yes |
| 3150 Wildedge | attack every monster once | `cid == 3150` + max_attacks | yes |
| 3151 Plasma Vice | piercing; discard 1 destroy an Attack Position monster | piercing table + can_activate/resolve | yes |
| 3152 Heat | +200 per E-HERO you control | the static ATK table | yes |
| 3153 Lady Heat | End Phase 200 per face-up E-HERO | the End Phase arm | yes |
| 3154 Woodsman | Standby add Polymerization from Deck or GY | the Standby arm | yes |
| 3157 Knospe | +100/-100 per battle damage; cannot be attacked while another E-HERO; direct attack | three arms | yes |
| 3158 Ocean | Standby return 1 HERO from field or GY | the Standby arm (both locations) | yes (5 GREEN tonight) |
| 3159 Stratos | destroy S/T up to HERO count, or add 1 HERO | both options in one arm | yes |
| 3166 Captain Gold | CLAUSE 1: "You can discard this card to the Graveyard; add 1 \"Skyscraper\" from your Deck to your hand." CLAUSE 2: "If \"Skyscraper\" is not face-up on the field, destroy this card." | hand ignition + continuous | **CLAUSE 2 MEASURED** with a control (`hero_audit_3157_3166_clauses.json`); **CLAUSE 1 had a claim that could NOT fail** until 2026-12-14 - `hero3166_captaingold.json` adds the witness (2 cells GREEN, rc 0): the discard adds Skyscraper 2645 and the card reaches the GY, and with NO Skyscraper in the Deck the same discard is refused and the card stays in the hand |
| 3174 Blazeman | add Polymerization; send an E-HERO from Deck and copy its stats | both arms | **MEASURED 2026-12-14** by `hero3174_blazeman.json` (4 cells GREEN, rc 0). The search had two cells that COULD NOT FAIL (`probe_3174_fixed.json` EH-3174E/F: both answer yes, both assert the arrival), so the pair here adds the witness - decline the trigger and 1003 stays in the deck. The copy clause had no cell at all: the ignition sends Heat 3152 from the deck to the GY and Blazeman reads 1600 where its own ATK is 1200, with the twin SET face-down so the ignition is not offered and the ATK stays 1200 | ; the THIRD line (the shared once-per-turn) is measured by `hero3174_hopt.json` with a mutant and a witness
| 3175 Necroshade | one Tribute-free Normal Summon of a Level 5+ E-HERO | the Tribute-waiver reader | yes |
| 3182 Sunrise | +200 per attribute; SS add Miracle Fusion; negate | three arms | yes |
| 3183 Wake Up Your Elemental HERO | +300 per material; multiple attacks; destroy+burn at battle end | four arms | yes |
| 3184 Darkbright | piercing; DEF after the Damage Step; destroy on destruction | three arms | yes |
| 3187 Shadow Mist | SS add a "Change" Quick-Play; sent to GY add a HERO | both arms | yes |
| 3188 Rampart Blaster | attack in Defence with no opponent monsters, ATK halved | the gate + the damage arm | **MEASURED 2026-12-13**: `probe_clause_3188_red.json` 3 cells GREEN (gate true with an empty opponent field; false with an opponent monster; false for Mudballman 3146) and `hero_3188_defpos_damage.json` 4 cells GREEN (Defence attack halves to 1000, Attack position does not, plus the 3248 no-regression witness), rc 0 on both. |
| 3200 Escuridao | +100 per E-HERO in GY | static ATK arm; the fusion row exists (`extra_card_effects.gd:110`) | yes |
| 3201 Voltic | battle damage SS a banished E-HERO | the battle-damage arm | yes |
| 3202 Inferno | +1000 in the Damage Step vs WATER | both sides | yes |
| 3203 Terra Firma | Tribute 1 E-HERO, gain its ATK | MEASURED 2026-12-14 (hero3203_atk.json, claim GREEN + twin RED); the End Phase expiry is a named gap - see the fixed table | yes |
| 3204 The Shining | +300 per banished E-HERO; return up to 2 on leaving | static table + `on_sent_to_gy` | yes |
| 3205 Wild Wingman | discard 1 destroy a S/T | can_activate/resolve | **MEASURED 2026-12-13** by `lane_hero2534_c.json` (claim GREEN: discard 2630, the opponent's set Trap Hole 1002 leaves zone 5; its RED CONTROL on the same board asserting the Trap Hole survived is GREEN-as-declared) and `hero_ign.json` (claim GREEN). The refusal arm is now MEASURED too, by `hero3205_gate.json` (2 cells GREEN, rc 0): a mutant cell clears the set Spell's own zone word (zone(1,5) = 0xa12994, u4 clear 0xfff, 0xf322 -> 0xf000) so the positive gate and the discard both fail, and the static arm ('no Spell/Trap anywhere, the ignition is not offered') names that mutant and counts. The older GATE arms inside `lane_hero2534_c.json` and `hero_ign.json` are still the un-witnessed shape; the measured arm is the new file. |
| 3206 Neo Bubbleman | Nomi summon; name treated as Bubbleman; destroy the battled monster | three arms | yes (8 cells) |
| 3210 Glow Neos | destroy 1 face-up card, then riders | can_activate/resolve + riders | yes |
| 3211 Magma Neos | +400 per card on field; spin on EP return | static table + the EP rider | yes |
| 3212 Spirit of Neos | shuffle itself, SS Neos | the ignition arm | yes |
| 3213 Nova Master | draw on battle destroy | `acid == 3213` | yes |
| 3214 Prisma | reveal a Fusion, send a named material, take its name | can_activate/resolve + the name reader | yes |
| 3215 Grandmerge | ATK/DEF = combined Levels x 300; Tribute to SS an E-HERO Fusion | fusion hook + battle-end arm | yes (4 cells) |
| 3216 Shining Phoenix Enforcer | +300 per E-HERO card in GY; cannot be destroyed by battle | static table + `cid == 3216` | **MEASURED 2026-12-13**: battle clause by `hero3216_battle.json` (2 cells GREEN, rc 0: attacked by 4500, survives, not in the GY, controller takes the 2000; twin with Mudballman 3146 destroyed, declared expect_fail, RED). ATK clause by `lane_hero3545_atk.json` per the HERO32 matrix. |
| 3221 Storm Neos | once per turn destroy all S/T | can_activate/resolve | yes |
| 3222 Aqua Neos | discard 1, destroy a random card in the opponent's hand | can_activate/resolve | yes |
| 3223 Dark Neos | negate 1 face-up Effect Monster | can_activate/resolve | yes |
| 3224 Grand Neos | return 1 opponent monster to the hand | can_activate/resolve | yes |
| 3225 Chaos Neos | coin toss 3: destroy their monsters / negate / return yours | the coin arm | yes |
| 3226 Flare Neos | +400 per S/T on the field | static table | yes |
| 3227 Honest Neos | discard: +2500 to a HERO; second effect | hand ignition + resolve | yes |
| 3228 Marine Neos | once per turn destroy a random card in the opponent's hand | can_activate/resolve (`_destroy_random_from_hand`) | **MEASURED 2026-12-13** by `hero3228_rider.json` (2 cells GREEN, rc 0): 3228 alone on p0's field and TWO declared cards in p1's hand, the ignition answered on the activation itself (no window opens), the claim is p1.grave.count == 1 and the twin asserts 0 on the same board and goes RED. The older arm (`hero_ign.json`) asserted p1.hand.count 5 -> 4, which the harness flags as the padded-six reader (W04) and this file does not use. Contact fusion and the no-End-Phase-return arm: `hero19_a.json` and `hero19_ep.json`. |
| 3235 Necroid Shaman | on SS destroy 1 and revive 1 from their GY | the special-summon hook | **THE OUTCOME IS MEASURED** (`probe_clause_3235.json` + two controls) but **BOTH CHOICES ARE THE CODE'S**: the arm takes the first face-up monster left to right and the first monster in the Graveyard's pile order, so on a board with two candidates the player never targets. Measured 2026-12-14 by `hero3235_choices.json` (2 cells, RED as declared). The fix is written and NOT landed - `choose_zone_then` + `pick_pile_then` make the controller choose, and both fall back to an automatic pick headlessly, where the only observable change was the revive taking the highest-ATK monster instead of pile order. What is missing is a rig that can present a pick window on this summon-hook route |
| 3250 Great Tornado | halve the ATK/DEF of every face-up opponent monster | the fusion-summon arm | yes |
| 3251 Clay Guardian | other E-HEROes cannot be destroyed by battle or card effects | the continuous flag writer | yes (2 cells) |
| 3261 Air Neos | ATK = LP difference; EP return | static table + the EP list | yes |
| 3263 Core | double ATK on being targeted; EP destroy; Tribute to revive | four arms | yes |
| 3264 Cosmo Neos | EP return + destroy all their cards | both arms | yes |
| 3266 Electrum | attributes; shuffle banished on fusion summon; +300 per shared-attribute monster | both arms | ATK clause **MEASURED 2026-12-13** by `lane_hero2534_a.json` (2 cells GREEN, rc 0: a WIND monster sent to the GY takes the +300 with it, 3200 -> 2900, and a DARK monster control leaves 2900 both ways). The banish-shuffle clause is **NOT MEASURABLE on this tree**: it needs a Fusion Summon of a 4-material monster, and the native Polymerization route cannot complete one - `extra_card_effects.gd:134-136` says the native engine handles at most 3 slots and the rest are paid by CustomFusionN, which the harness's native route does not drive. The pre-existing `poly_hero_measure_b.json` KNOWN-BAD cell still reads RED at 1.8.4 for that reason, and a hand-route cell I built read the same. Route limitation, not a card finding. |
| 3267 Gaia | halve an opponent monster's ATK and gain it | the fusion-summon arm | yes |
| 3268 Nebula Neos | EP return + banish face-down; draw + negate | both arms (the negate has a known stale-board race, todo-01M93NB6TQB2W826YTT9B6GWYD) | yes |
| 3269 Flash | on battle destruction banish itself + 3 E-HEROes to add a Normal Spell | the destruction arm | yes |
| 3270 Ice Edge | destroy a Set S/T on direct battle damage; discard for a direct attack | both arms | yes |
| 3272 Poison Rose | +200/-200 per battle damage; opponent must attack it | the battle-damage arm + the attack-target gate | yes |
| 3273 Solid Soldier | NS: SS a Level 4 or lower HERO; **clause 2 is a GAP above** | clause 1 arm only | yes (clause 1) |
| 3281 Favorite HERO Shining Flare Wingman | +300 per HERO; burn on battle destroy | the shared burn arm + static table | yes |
| 3293 Neo Space Connector | NS: SS a Neo-Spacian or Neos from hand or Deck; Tribute to add one | both arms | yes |

## What this pass does NOT prove

- "READ" is a reading result on one tree, not a measurement. A clause with an arm can still be wrong; only a cell that can fail says otherwise.
- No card here was measured on Joey or Kaiba tonight. Every verdict above is `--game=yugi`; the only cross-engine HERO comparison on record is 3206, which agreed cell for cell between yugi and kaiba.
- The 3262 cell's optional window is answered by the end-of-cell pump (`pump_at_end+1`), the same shape the Ocean cells carry: the board it asserts is read after that answer, so the add is measured, but the window being answered during the act is not.
