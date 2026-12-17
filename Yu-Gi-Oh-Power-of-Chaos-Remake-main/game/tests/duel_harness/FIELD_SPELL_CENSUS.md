# Field Spell census: every printed clause, one cell each, and what is measured

Measured on main `3b0a7ac` with harness md5 `9e85e4d9be051acfdb0f2008678ebcac`,
engine image `common/duel/yugi_image.bin` md5 `e7c4a51257d1382cf6342e4c1aae3e8d`,
pack `common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`
(`assets/cards/extra_cards.json` rows=942). Every line below comes from a run that
printed `== CELLS declared=` and `== EXIT code=`, not from reading a cell's name.

## Why the census is 17 cards and 43 clauses

`extra_cards.json`, `subcategory == "field"`: **17 cards**. Counting the printed
clauses in their own text: **43 clauses**. The row this file serves carried
"16 cards, 40 clauses" from NOTES.md; those numbers are retired here because they
are a quoted figure, not a list. If one card is meant to be excluded, the card has
to be named; nothing in the data supports dropping one silently.

The count is 43 and it was 43 all along. Patch 24 briefly made it 44 on the reading
that 2619 had four clause rows; 2619 prints three sentences (the protection, the battle
1000, the add-a-DIVINE), and the table's "clause 2" and "clause 3" rows were one
sentence described twice while the Dark Hole cell that measures clause 1's destroy half
was filed under clause 2. Patch 27 merges them and the denominator returns to 43. The
one genuine table defect from that pass stands: a stale duplicate row for 2680 clause 2
(a "NO RUN" row left behind when the blocked row replaced it) is gone.

The 17th and 18th surprises are worth stating: `2680 Wedju Temple` and `3941
Nightmare Throne` both carry `subcategory "field"` and both are playable, and
`3915 The Seal of Orichalcos` prints six clauses on its own (a third of the
difference between 40 and 43).

## How a row is judged

- **MEASURED** means a claim cell ran GREEN *and* an arm in the same run moved the
  other way: a witness or mutant that goes RED on the claim's own key, a contrast
  board with the Field Spell removed, or a `expect_fail` control that failed as
  designed. Both arms must be in one run with a trailer.
- **PARTIAL** means the claim ran GREEN but no arm in that run could have failed
  on the same key. That is not a measurement and is not counted as one.
- **UNMEASURED** means the cell exists but the instrument refused it, or the
  declaration was never read, or every asserted key already held before the act.
- **NO CELL** means the corpus has nothing that asserts the clause at all.

Two instrument rules that invalidate a cell rather than failing it:

1. A Field Spell cell declares `loc "st"`, never `"field"`: the face-up dispatch
   sits behind `loc == CustomDuelOps.LOC_FIELD_ST` in `custom_effects_spells.gd`.
   A cell written with `loc "field"` skips the gate and measures nothing while
   looking like it ran.
2. A static claim needs `allow_static_expect` **and** `static_expect_mutant`
   naming a twin that sits **earlier in the file**, declares `expect_fail: true`
   and `mutant: true`, and declares every key the claim asserts. A witness that
   sits after the claim is refused, not excused.

## The census

### 2576 Fallen Paradise - 2 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | opponent cannot target or destroy the Sacred Beasts | **MEASURED** | `field_2576_dh.json`: claim GREEN (Uria survives the opponent's Dark Hole, Gaia and Blue-Eyes die) + mutation GREEN-as-designed (without the Field Spell Uria dies) |
| 2 | draw 2 while a Sacred Beast is controlled, once per turn | **MEASURED** | `fs_2576_clause2_draw.json` 2/2 GREEN, 4 assertions on each arm. The old `field_terrain.json` measured only the offer; this cell measures the printed draw. Empty hand via `hand_exact: true` so the draw is the only thing that can move the hand count. Claim: hand 0 -> 2, the Deck drops by 2 (42 -> 40), and both cards stay put (2677 still in zone 0, 2576 still in zone 10). Mutant twin, first in the file, same board with the Sacred Beast removed: `can_activate: false` - the effect is not even offered - and it failed as designed on the claim's own keys (`p0.hand.count == 2.0, got 0`, `p0.field.0 == 2677.0, got 0`) with `CONTROL OK`. Gate: `can_opt(2576)` plus `_has_any_id_on_field(duel, p, FALLEN_PARADISE_IDS)` (`custom_effects_spells.gd:2228`; the list at `custom_duel_ops.gd:76` is 2513, 2589, 2624, 2677), draw `draw_replicated(duel, p, 2)`. The once-per-turn half is the same `can_opt` marker, and this cell does not spend it twice - a second activation in the same turn is a separate cell that nobody has written |

### 2577 Fallen Paradise of the Sacred Beasts - 2 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | send 3 same-type cards, then SS a Sacred Beast, unaffected by the opponent's activated Spell/Trap | **MEASURED, both halves** | Send-3 half: `field_2577_a.json` A and B GREEN - the declare is a row picker (row 0 = Monster), the three cards go to the GY and 2624 is Special Summoned (`p0.field.0` 2624), and B reads the flag the summon writes (`p0.zflag.0.spell_immune_opp`). The repair was `declare_picks: [0]` plus `list_picks: [0,0]`, two rows and not three because the third pick has a single candidate left and the code takes it without a window. Protection half: `fs_2577_clause1_prot.json` 2/2 GREEN, 7 assertions each. One act does both jobs - it runs the real send-3 summon in a `p16_steps` cell (`activate` 2577 from `fspell`, with `declare_picks`/`list_picks` on the STEP, because a window that opens while a step runs is answered by the step and not by the act), then a `source` step with `kind: spell`, then a `position` step. Claim: with `src_p: 1` the opponent's Spell cannot change the summoned monster's battle position (`p0.atkpos.0` true, and the three cards are in the GY, so the cell is not asserting a board it set up). Contrast: the same act with `src_p: 0` - the controller's own Spell - changes the position (`p0.atkpos.0` false), which is what the card prints. The gate is real code: `CustomDuelOps.change_position` consults `spell_unaffected` (`custom_duel_ops.gd:5566`), which reads `spell_immune_opp` when `effect_source_p` is the other player (`:5539`), and the flag comes from the card's own summon (`custom_effects_spells.gd:2299` sets `sb2577_immune`, and the enforce loop at `custom_effects_monsters_1.gd:3388` turns it into `spell_immune_opp` on every pass). Caveat: both cells carry `pump_at_end+1` for the summon's windows. A third arm covers destruction, `fs_2577_clause1_destroy.json` 2/2 GREEN: an opponent's Spell destroy (`source` with `src_p: 1`, then `destroy` p0 z0) leaves 2624 on the field, and the control - a 2624 the card did NOT summon, so it carries no `sb2577_immune` - goes to the GY under the same step. The destroy path gates on a different reader than the position path (`spell_immune_at`, `custom_duel_ops.gd:8679`, called from `destroy_zone` at `:4140`), which is why the two arms are separate cells. I first wrote here that destruction was NOT covered because `destroy_zone` does not consult `spell_unaffected`; the probe measured the opposite, and the reader it actually uses is `spell_immune_at` |
| 2 | draw 2 with a Level 10 Sacred Beast | **MEASURED** | `fs_2577_clause2_draw.json` 2/2 GREEN. The hand is emptied with `hand_exact: true` plus `hand: [[],[]]` on purpose: the same face-up activation runs the send-3 clause FIRST when three same-type cards are in hand, so an empty hand is what puts the draw branch under test. Claim: hand 0 -> 2, the Deck drops by 2 (42 -> 40), and both cards stay where they were (2589 still in zone 0, 2577 still in zone 10). Mutant twin, first in the file, same board with the Level 10 Sacred Beast removed: it failed as designed on the claim's own keys (`!! expected (CONTROL, must fail) p0.hand.count == 2.0, got 0`, `p0.deck.count == 40.0, got 41`, `p0.field.0 == 2589.0, got 0`) and printed `CONTROL OK`. It also shows the gate is a real offer gate, not just a draw guard: with no Level 10 Sacred Beast face up the harness read `can_activate: false`, so the effect is not even offered. The predicate is `_has_original_level_10_sacred_beast` (`custom_effects_spells.gd:3770`: face up, in `SACRED_BEAST_IDS`, printed Level 10) and the draw is `draw_replicated(duel, p, 2)` at `:2348`. Instrument facts: `hand_exact` is a BOOLEAN (true = the declared hand is the whole hand, no filler padding), and `clear_hand` clears the OPPONENT's hand, not yours - two runs were spent before that was clear |

Verdict: no longer the worst card in the census. The send-3 half now measures and the flag it writes is read; what remains is the protection half, and that one is blocked on an op that does not exist. The next attempt should replace the `banish` step with a `destroy` step behind a `source` step (kind spell, src_p 1 against src_p 0), and it must confirm that P2 goes RED **for the right reason** - because the destroy happened and the controller's own Spell took the card - not because the destroy never happened at all.

### 2619 Mound of the Bound Creator - 3 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | Level 10+ monsters cannot be targeted or destroyed by card effects | **MEASURED, both halves** | Destroy half: the `field_2619.json` Dark Hole cell is GREEN on this tip - with Mound face up Hamon 2589 survives the opponent's Dark Hole while Gaia 37 and Blue-Eyes 2000 die - and its mutation is GREEN-as-designed (without Mound, Hamon dies). The flag is `p0.zflag.0.indest_effect`, written by the continuous-enforce pass and read by `destroy_zone` (`custom_duel_ops.gd:4191`). Targeting half: `fs_2619_clause1_target.json` 2/2 GREEN, 3 assertions each. The instrument is a real opponent's Spell that targets - 2522 Brain Control pays 800 LP and targets 1 face-up monster the opponent controls through `choose_zone_then`, which wraps its predicate with `not zone_untargetable_for` (`custom_duel_ops.gd:6226` -> `:5886`). Two monsters sit on p0's field so the act can really run: Hamon (Level 10, protected) and 37 (plain). Claim: with Mound up the picker can only offer 37, so 37 changes hands (`p0.field.1` 0), Hamon stays (`p0.field.0` 2589) and p1 pays the 800 (`p1.lp` 7200). Mutant twin, first in the file, same board without Mound: it failed as designed (`!! expected (CONTROL, must fail) p0.field.0 == 2589.0, got 0`, `p0.field.1 == 0.0, got 37`) with `CONTROL OK`, because there the Level 10 monster is a legal target and the picker takes it. Instrument fact: `choose_zone_then`'s picker opened no window, so a declared `list_picks` came back R-DU as never read; the cell declares none |
| 2 | a Level 10+ monster destroys a monster by battle -> the destroyed monster's controller takes 1000 | **MEASURED** | `field_2619_c3.json` GREEN on this tip: Raviel (Level 10, no burn of its own) destroys Blue-Eyes by battle with Mound face up and p1 LP reads 6000, with the mutation GREEN-as-designed at 7000 without Mound. The old row labelled this clause twice - once as a Dark Hole cell that actually measures clause 1's destroy half - which is what made the card look like it had four clauses |
| 3 | when this card is destroyed, add 1 DIVINE monster | **MEASURED, with a caveat** | `field_2619_c4sub.json`: claim GREEN (Obelisk 1910 comes to the hand) + mutation GREEN (no BOSS monster in the Deck: nothing to add). Caveat: the claim carries `pump_at_end+1`, so its answer was consumed by the end-of-cell pump rather than by the act |

### 2645 Skyscraper - 1 clause
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | an Elemental HERO attacking a stronger monster gains 1000 during damage calculation | **MEASURED** | `skyscraper_2645_bonus.json`: claim GREEN (+1000 inside the damage window) + control GREEN-as-designed (the same attack without the Field Spell reads 1000). Its non-Hero arm is UNMEASURED (static, no named mutant) |

### 2646 Skyscraper 2 - Hero City - 1 clause
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | once per turn, revive an Elemental HERO destroyed by battle | **MEASURED** | `fs_2646_clause1.json`: claim GREEN (2555 comes out of the GY to zone 0, `p0.grave.has:2555` false) + witness GREEN-as-designed (the same board without the battle-destroyed marker: "CONTROL OK: false expectation failed as intended", `p0.field.0` came back 0). Two things had to be right: the act uses the FACE-UP ignition `loc "fspell"` at zone 10 rather than activating the card from hand (`group_c_2646_skyscraper2.json` activates from hand, which only places it, and that is why it opened no window and was refused R-UA), and the cell must declare NO `list_picks`: with one HERO in the GY the pick has a single candidate and the handler takes it without a window, so a declared row is charged R-UA as never read |

### 2680 Wedju Temple - 3 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | place 1 monster from hand in the Spell & Trap Zone, then 1 Millennium monster from the Deck | **MEASURED on `--game=joey`** | `wedju_2680_millennium.json`: claim GREEN with 7 assertions (2510 from the hand to zone 5, 2578 from the Deck to zone 6, 2680 in zone 10, 2509 still in hand) + its must-fail control GREEN-as-designed + the scope arm GREEN (with NO Millennium monster in the Deck the activation is still offered, the hand monster is still placed and nothing comes from the Deck). The repair was `prompt_pick` -> `list_picks: [0]`: the pick is a ROW, and one row, because the second placement has a single candidate and the handler takes it without a window. The file also has to run on the JOEY image: on `--game=yugi` all three cells are not-judgeable because they declare `jst_up`, a joey-only placement block a Core run never executes |
| 2 | once per turn | **BLOCKED by an engine mismatch** | the third cell of `wedju_2680_millennium.json` runs on the joey image and is GREEN (a scope arm for clause 1), but `wedju_2680_battle_arrival.json` cannot run on joey at all: its acts are act kind `st_native`, which writes the yugi/kaiba memory map, so the harness refuses them **R-EK** on `--game=joey`, and its S/T board keys are joey-only, which the yugi image does not translate. One of the two has to be ported before this file measures anything |
| 3 | a Millennium monster destroyed is placed in the Spell & Trap Zone instead of the GY | **BLOCKED, same mismatch** | `wedju_2680_battle_arrival.json`: four cells, all `st_native` acts on a joey board |

### 2697 A Legendary Ocean - 3 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | always treated as "Umi" | **UNMEASURED, and the alias has no reader** | `fs_2697_clause1.json` was written and withdrawn: the name reader `pP.isnamed.Z.<words>` (`duel_harness.gd:17841`) calls `CustomDuelOps.name_matches`, and that function returned **false** for A Legendary Ocean in the Field Zone while its witness (2645 Skyscraper in the same zone) correctly returned false too, so the reader works and the alias is simply not in the name resolver. The mechanism, checked in the tree: `name_matches` (`custom_duel_ops.gd:2181`) carries explicit alias arms for 3214 Prisma, 3206 Neo Bubbleman, 3950 Dark Magician the Dragon Knight and 3405 Exxod, and NO "umi" arm; nothing anywhere calls `name_matches(..., "Umi")`; and `is_umi_active` (`custom_duel_ops.gd:8893`, which DOES include 2697) has **no callers at all** - it is dead code. The alias is honoured only where a card checks the id directly: the WATER Level reduction (`:1745`), the trap-monster Level rule (`:1738`), the terrain table, and Daedalus (`custom_effects_monsters_2.gd:1634`). So this is NOT a player-visible card defect today - nothing in the pool asks for "Umi" by name - it is a latent gap: the first card printed to look up "Umi" by name will not see A Legendary Ocean |
| 2 | all WATER monsters gain 200 ATK/DEF | **MEASURED** | `lane_fz_effects_c.json`: claim GREEN (Gagagigo 2050) + witness GREEN-as-designed (1850 on the board without it) |
| 3 | Level of all WATER monsters in both hands and on the field reduced by 1 | **MEASURED** | `alo_2697_summon_level.json` 6/6 GREEN: Level 5 WATER summons with no tribute and reads Level 4, the same card without the Field Spell cannot be summoned, Level 4 WATER still summons, Level 8 LIGHT is untouched and still pays two tributes |

### 2760 Array of Revealing Light - 1 clause
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | a monster of the declared Type cannot attack the turn it is summoned | **MEASURED** | `fs_2760_clause1.json`: claim GREEN with 4 assertions, and the decisive line is the engine's own offer bit - `CAG_STEP p=0 z=0 cid=2510 a3=1 f571810=0 offer=false \| custom can_attack=false` - with the witness GREEN-as-designed on the same board without the Field Spell (`offer=true`, `expected can_attack == false`). Getting there needed three instrument facts, all recorded in the cell note: the declare CANNOT be answered from a cell (`ask_declare_race` queues the pick, no declaration channel reads it, and a `declare_picks [14]` step left the flag at the engine's fallback value 1), so the cell uses the engine's own fallback - an opponent's Dragon 81 makes the declared race Dragon (rid 1) - and asserts `p0.zflag.10.declared_race == 1` so it cannot pass on a board where the declare never happened; the summon is op `core_summon` action 0, because the `p16_steps` op `summon` fires the trigger only; and the attack question is op `can_attack` with `expect_can` false, which reads the engine's offer rather than a board key |

### 2846 Necrovalley - 4 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | Gravekeeper's monsters gain 500 ATK/DEF | **MEASURED** | `lane_fz_effects_b.json`: claim GREEN (Spy 1700) + witness GREEN-as-designed (1200 without it) |
| 2 | cards in the GY cannot be banished | **MEASURED** | `fs_2846_clause2.json` 2/2 GREEN with 8 assertions on each arm. The instrument is a real card effect and not a harness pile op: 3100 Freed banishes LIGHT monsters out of the GY as its cost, so the refusal is the port's own gate at `custom_duel_ops.gd:3087-3100` (`move_pile_card` returns 0 on any GY-to-elsewhere move while `is_necrovalley_active`), the one place every port route out of the GY passes through. Claim: 2531 and 2000 stay in the GY, the banish pile stays empty, the target (37/426) stays on the board, and `p0.canopt.3100.0` is still true - the once-per-turn was not burned by a cost that could not be paid. Mutant twin, first in the file, same board and same act with Necrovalley removed: it failed as designed on six of the claim's own keys (`!! expected (CONTROL, must fail) p0.banish.has:2531 == false, got true`, `p0.grave.has:2531 == true, got false`, `p0.canopt.3100.0 == true, got false`) and printed `CONTROL OK`. Two instrument facts: the claim is a no-change board, so it needs `allow_static_expect` plus a `static_expect_mutant` that sits EARLIER in the file, and it declares ONE `list_picks` row - the refusal path opens exactly one GY picker (`loc 14`, `selection_limit 1`) and never reaches the target row, which is why the old `prompt_pick`/`pile_picks` version was refused R-DU |
| 3 | negate any effect that would move a card in the GY to a different place | **MEASURED** | `fs_2846_clause3_move.json` 2/2 GREEN. The instrument is a real card effect that moves a GY card to the FIELD, not a banish: 3298 O - Oversoul Special Summons 1 Elemental HERO from the GY, and the gate is `move_pile_card` (`custom_duel_ops.gd:3087-3100`, returns 0 on any GY-to-elsewhere move while `is_necrovalley_active`) plus the redundant early refusal in `special_summon_from_pile` (`:4909`). Claim: the activation really runs (the log shows `ST_NATIVE hand_activate id=3298`, and Oversoul itself lands in the GY), and 2555 Elemental HERO Avian stays in the GY with the field empty. Mutant twin, first in the file, same hand/GY/act with Necrovalley removed: it summoned Avian and failed as designed on the claim's own keys (`!! expected (CONTROL, must fail) p0.grave.has:2555 == true, got false`, `p0.field.0 == 0.0, got 2555`) with `CONTROL OK`. The claim is a no-change board, so it carries `allow_static_expect` and the mutant above. Instrument fact: `kind: activate` with `loc: hand` is refused R-UA for a hand Spell - the old `necrovalley_2846.json` cells hit exactly that - so the act has to be `st_native` with a `hand_activate` step |
| 4 | negate any effect that changes Type or Attribute in the GY | **NAMED GAP, could not be measured** | Nothing in the pool can observe this clause and nothing in the port implements it. Checked three ways: (a) no row of the 942-card data prints an effect that changes a Type or Attribute of a card in the GY - a scan of every card's English description for `graveyard`/`GY` with a change verb and an Attribute or Type word returns 27 loose candidates and none of them changes a Type or Attribute in the GY (the closest are 2532-2537, "this card's name becomes 'Cyber Dragon' while in the GY" - a NAME change read by `name_matches`, not a Type or Attribute change); (b) no gate exists - every `is_necrovalley_active` call in the tree sits on a pile move (`custom_duel_ops.gd:3087`, `:4909`, `:5285`), a per-card legality check, or a search filter, and none sits on an Attribute or Type write; (c) there is no Attribute/Type writer that targets a GY entry at all, because a GY card's Attribute and Type are read from the card data. So the clause is latent in the same way as 2697 clause 1: the first card printed to change a Type or Attribute in the GY will see its change go through. That is a gap in the port, not a player-visible defect today, because no card in the pool asks for it. CORRECTION: the first version of this row reported "0 cards" from a scan that read `id` and `text`, keys the card data does not have (`internal_id` and `descriptions.eng` are the real ones), so that scan proved nothing. The verdict did not change when the scan was redone, but the evidence sentence did |

### 3078 Pandemonium - 2 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | no LP payment for Archfiends in the Standby Phase | **MEASURED** | `lane3_3078_pandemonium_lp.json`: claim GREEN (LP stays 8000) + control GREEN-as-designed (without it the Archfiend pays) |
| 2 | an Archfiend destroyed by a card effect -> add a lower-Level Archfiend | **MEASURED** | `field_3078_native.json`: the claim is GREEN (the opponent's Dark Hole destroys Desrook with Pandemonium up and Vilepawn reaches the hand) and its twin is GREEN-as-designed - the same destroy with no Pandemonium, asserting the CLAIM's own key, reported `!! expected (CONTROL, must fail) p0.hand.has:3058 == true, got false` and `CONTROL OK: false expectation failed as intended`. The old twin was an ABSENCE claim (hand.has:3058 false) which the harness could not measure, because every key of an absence claim already holds before the act; it now asserts the claim's key on the board where nothing is added, which is a shape the harness can count |

### 3254 Ojama Country - 2 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | discard an Ojama card -> SS an Ojama from the GY | **MEASURED** | `lane_fz_3254_clause1_ojama_card.json` HAND HALF cell GREEN with 3 assertions: Ojamagic (a Spell, and an Ojama card) in the hand is a legal cost and the Ojama monster in the GY is summoned. The other two cells in that file are refused (R-KEY: `allow_static_expect` never consulted; R-DU: declared answers no window read) and are cell defects, not card findings |
| 2 | while you control a face-up Ojama, switch original ATK/DEF of all monsters | **MEASURED** | `lane_fz_effects_b.json`: claim GREEN (Neos reads 2000, its DEF) + witness and control (2500 without it) |

### 3292 Neo Space - 2 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | Neos and its Fusion Monsters gain 500 ATK | **MEASURED on this tip** | `lane_fz_effects_a.json` 8/8 GREEN: claim (Neos 3000 in the damage window) + witness GREEN-as-designed (2500 on the board without Neo Space), and the same pair again for 3915 |
| 2 | those Fusion Monsters skip the End Phase shuffle | **MEASURED** | `hero_neos_ep_batch.json` 10/10 GREEN: five claim+twin pairs (3210 Glow Neos, 3222 Aqua Neos, 3223 Dark Neos, 3224 Grand Neos, 3225 Chaos Neos). Each claim ticks the End Phase and the card returns itself to the Extra Deck; each twin runs the same tick with Neo Space face up, where the shuffle is waived and the card stays, and each twin is GREEN-as-designed (it failed on the claim's key). 3225's pair carries both halves of its clause: the shuffle and the Set of the opponent's monster |

### 3610 Dark Sanctuary - 2 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | a Spirit Message is Summoned as a Normal Monster, unaffected, cannot be targeted for attacks | **IMPLEMENTED AND WIRED; no corpus instrument can measure it** | The clause is real code and every player-facing declaration path consults it: `CustomCardEffects.can_attack_target` refuses the target (`custom_card_effects.gd:1940`, through `is_spirit_monster`, `custom_duel_ops.gd:1507`, which reads the `sanct` trap-monster mark), and it is called from the human cursor-target state machine (`duel_port_m.gd:1782`, state 3), the CPU's best-target chooser (`duel_port_o.gd:116`), `joey_port_c.gd:255`, and the resolution guard (`custom_effects_monsters_1.gd:2514`). `fs_3610_clause1.json` records the engine's own answer: `ATKTGT p1 z0 -> false` for the Spirit Message and `ATKTGT p1 z1 -> true` for the plain monster beside it, which is self-discriminating but cannot be a claim because a probe-only act moves no board. `fs_3610_clause1_attack.json` shows why the attack instrument cannot stand in for it: its CONTRAST cell (the same attack on the plain monster) is a plain GREEN cell that moves the board, and its CLAIM cell is `expect_fail` (the known-red mechanism `lane2_r7.json` uses for 2875) because the st_native `attack` op writes the battle registers and calls `eng.f53a400()` (`duel_port_f.gd:184`), which sits BELOW target selection, so it can declare an attack the player's own path refuses. VERDICT: not a card defect and not a harness defect - the port validates where a player acts, and the harness's attack op drives a lower layer on purpose. The row stays unmeasured because the corpus has no instrument that both moves the board and passes through the port's target selection; that is the named gap, and closing it needs a cell that drives the cursor path (the `_m_battle` state-3 route), which no op exposes today. Instrument facts learned here: turn 0 has no Battle Phase, so a `next_turn` step with `n: 1, phase: 2` comes first (the phase must be the main phase), and a `pretm` trap-monster in the S/T zone counts as the monster in zone 0 for attack targeting |
| 2 | opponent's attack: toss a coin, heads negates and burns half the ATK | **MEASURED (heads arm)** | `coin_toss_3610_dark_sanctuary.json`: `ds_coin_heads_negates_and_halves_atk_damage` GREEN with 4 assertions (the attack is negated and half the ATK is inflicted, on a seeded coin). The tails arm and the no-3610 control in the same file are UNMEASURED (static absences with no named mutant), so the tails half of the clause is not measured |

### 3797 Clock Tower Prison - 3 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | place a Clock Counter in the opponent's Standby Phase | **MEASURED** | `fs_3797_clause1.json`: claim GREEN (`p0.counter.10.clock` 1 and the card still in zone 10) + witness GREEN-as-designed (the same pass with no Clock Tower Prison: `!! expected (CONTROL, must fail) p0.counter.10.clock == 1.0, got 0`). The instrument is act kind `draw_standby` with `standby_p: 1` and `n: 0`, which runs a REAL Standby pass for engine player 1 through `CustomCardEffects.on_phase_tick` (`duel_harness.gd:9212`). That is the only instrument in this harness that runs a named player's Standby Phase: `next_turn` issues the turn-start command with no phase transition (the harness prints that itself) and the `turn` op only flips the turn-player byte, which is why two earlier attempts read a counter of 0 |
| 2 | with 4+ counters, no battle damage | **MEASURED** | `hero11_3797_no_battle_damage.json`: claim GREEN + control **goes RED as designed** (800 damage lands with the card off the board) |
| 3 | with 4+ counters, destroyed -> SS Dreadmaster | **MEASURED** | `lane_fz_3797_clause3_summon_only.json`: claim GREEN (Dreadmaster out of the Deck) + control GREEN-as-designed (3 counters, one short, nothing summoned) |

### 3798 Dark City at Midnight - 3 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | Special Summoning a Level 8+ Destiny HERO gives Warriors +300 ATK | **MEASURED** | `fs_3798_clause1.json` 2/2 GREEN. The route is a card whose own effect does the Special Summon: 3613 Drilldark Normal Summoned with `act kind core_hand_action action 0` (the real Normal Summon - `summon_trigger` fires the trigger only), its own effect answered Yes through the cell's `answers: [1]` (the engine asks "Activate the effect of Destiny HERO - Drilldark?"), and 3916 Dreadmaster arrives in zone 2. Claim asserts three keys: `p0.field.0` 3641 (the Warrior stays), `p0.atk.0` 1900 (1600 + 300, so the bonus is Dark City's and not the summon's own), `p0.field.2` 3916 (the Level 8 DESTINY HERO arrived). Witness GREEN-as-designed: the same Drilldark summon with no Dark City face up, `!! expected (CONTROL, must fail) p0.atk.0 == 1900.0, got 1600`, and nothing else on the board. Three earlier routes stay recorded as dead: the Clock Tower Prison route (two Field Spells cannot be face up at once, "FIELD ENTRY LOST AT SETUP"), the Plasma 3683 route (`special_summon` does not perform a card's own tribute procedure), and `summon_trigger how: normal` (it does not summon at all - the board read came back with Drilldark still in hand). Caveat: the claim carries `pump_at_end+1` - the Yes answer is consumed by the end-of-cell pump rather than by the act - so the cell measures the aftermath, which is what the clause is about |
| 2 | once per turn, if activated this turn: add a Destiny HERO or a card naming one | **MEASURED** | `darkcity_3798.json` 4/4 GREEN: gate (can:true on both steps), monster half (the search adds the Destiny HERO and leaves the decoy), mentions half (reaches 3797 Clock Tower Prison), refusal control (a face-up Dark City not activated this turn is not offered) |
| 3 | destroyed -> SS a Destiny HERO from the Deck | **MEASURED** | `fs_3798_c3_fix.json`: claim GREEN (the destroyed Dark City summons a Destiny HERO from the Deck behind the Yes) + decoy GREEN (no Destiny HERO in the Deck: no window, nothing summoned) + provenance GREEN (the summon is treated as Clock Tower Prison's, so Dreadmaster's clause 1 fires) |

### 3915 The Seal of Orichalcos - 6 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | all your monsters gain 500 ATK | **MEASURED** | `zz_seal_of_orichalcos_48179391.json` OC3 (Blue-Eyes 3000 -> 3500) + OC3-CONTROL GREEN-as-designed (claims the printed 3000), and OC3b (the bonus follows the controller: the opponent's Seal gives p0's monster nothing) + its control |
| 2 | once per turn it cannot be destroyed by card effects | **MEASURED** | OC1 GREEN + OC1-CONTROL GREEN-as-designed (the destroy went through on the control board), and OC2 (with the turn's use spent the same effect takes it) + OC2-CONTROL |
| 3 | with 2+ Attack Position monsters the opponent cannot target the lowest ATK | **MEASURED** | OC4 GREEN + OC4-CONTROL GREEN-as-designed (the lowest is attackable), and OC4b (with ONE face-up Attack Position monster the restriction is off) + its control |
| 4 | on activation, destroy all Special Summoned monsters you control | **MEASURED** | OC5 GREEN (the Special Summoned monsters die, the placed one stays) + OC5-CONTROL GREEN-as-designed (claims the placed monster was the one destroyed) |
| 5 | you cannot Special Summon from the Extra Deck | **MEASURED** | `zz_seal_of_orichalcos_48179391.json` OC6c + OC6 + OC6d in one run with a trailer: with the Seal face up the Fusion Monster stays in the Extra Deck (2559 never leaves the fusion pile, never lands in zone 0), the baseline arm puts Flame Wingman on the field with no Seal, and the scope arm lands Flame Wingman while the Seal is on the OPPONENT's side. OC6c needed `force_action: true` at the ACT level (not on a step): the refusal named it and the repair is exactly that |
| 6 | once per Duel | **MEASURED** | `fs_once_per_locks.json`: claim GREEN with 3 assertions - the first Seal activation is forced into the Field Zone, the SECOND copy in the same hand is refused by the engine (`expect_refused` on the step) and stays in hand. Its witness goes RED as designed on the same instrument with the store untouched ("CONTROL OK: false expectation failed as intended"), which is what proves the refusal comes from the once-per-Duel store and not from something else. The earlier static cell in `zz_orichalcos_once_per_duel.json` is now redundant for this clause |

14 of this card's 18 cells ran on this tip in three runs that each printed a trailer,
and every one of them is GREEN with its twin failing as designed. The five
static-claim repairs the previous lane made ARE present in this tree: every claim
names its twin in `static_expect_mutant`, every twin sets `mutant: true`, and every
witness sits BEFORE its claim.

### 3941 Nightmare Throne - 3 clauses
| # | printed clause | status | cell / evidence |
|---|---|---|---|
| 1 | on activation, take a 0 ATK/DEF Fiend from the Deck and add it or destroy it | **MEASURED, with a caveat** | `zz_add16_nt.json`: claim GREEN + RED TWIN failed as designed. Caveat: the claim carries `pump_at_end+1`, so the answer was consumed by the end-of-cell pump rather than by the act |
| 2 | a Yubel leaving by card effect -> add a Yubel one Level off, then optionally SS it | **MEASURED** | `zz_add16_nt_fx.json` (three cells in one run with a trailer): DECK arm GREEN (a face-up Yubel 3234 L12 leaves by card effect, the Level-11 Yubel 3231 is added from the Deck and then Special Summoned ignoring its Summoning conditions), GY arm GREEN (the same trigger takes the Level-11 from the GY, and declining the Summon leaves it in the hand), and the RED TWIN GREEN-as-designed (with Nightmare Throne not on the field the same destroy and answers put no Yubel in the hand) |
| 3 | once per turn activation | **MEASURED** | `fs_once_per_locks.json`: claim GREEN with 3 assertions - the first Nightmare Throne activation lands in the Field Zone and the SECOND copy in the same hand is refused by the engine and stays in hand - with a witness that goes RED as designed with the store untouched ("CONTROL OK: false expectation failed as intended") |

## Instrument traps found while working this census

- `op "summon"` under act kind `p16_steps` fires the summon TRIGGER only; it does
  not Normal Summon. A cell that uses it as a summon can go RED for the wrong
  reason, and one of my own witnesses did exactly that before I caught it. A real
  summon is act kind `core_hand_action` with action 0.
- Step ops are per act kind: `hand_activate` and `can_attack` exist under
  `st_native`; `summon`, `turn` and `pump` exist under `p16_steps`. An op used
  under the wrong kind is an unknown-op guard, not a failure, and the cell stops.
- A killed bash call leaves a Godot process alive, and the next run then REFUSES to
  start rather than measure beside it ("HARNESS REFUSED: 1 other Godot process
  alive"). Kill stray processes before every run.
- `declare_picks`/`answers` that the run never reads are charged as R-UA or R-DU.
  The declare for 2760 is queued (`ask_or_queue`) and is not answered by a plain
  `pump` step, which is part of why that clause needs more than one cell.
- A named player's STANDBY PHASE runs only through act kind `draw_standby` with
  `standby_p` (and `n: 0` when no draw is wanted), which calls
  `CustomCardEffects.on_phase_tick` directly (`duel_harness.gd:9212`). `next_turn`
  issues the turn-start command with NO phase transition (the harness prints that
  itself), the `turn` op only flips the turn-player byte, and `engine_standby` pumps
  frames with the phase parked at 2 (measured: `phases_seen=[2] sp_entries=0`).
  Anyone measuring a "during your opponent's Standby Phase" clause should start at
  `draw_standby` and not spend three runs like this lane did.

## Where the row stands, counted

- Clause rows measured on this tip with an arm that moves the other way: **38** of **43**
  2576 C1, 2576 C2, 2577 C1, 2577 C2, 2619 C1, 2619 C2, 2619 C3, 2645 C1, 2646 C1, 2680 C1, 2697 C2,
  2697 C3, 2760 C1, 2846 C1, 2846 C2, 2846 C3, 3078 C1, 3078 C2, 3254 C1, 3254 C2, 3292 C1, 3292 C2,
  3610 C2, 3797 C1, 3797 C2, 3797 C3, 3798 C1, 3798 C2, 3798 C3, 3915 C1, 3915 C2, 3915 C3, 3915 C4,
  3915 C5, 3915 C6, 3941 C1, 3941 C2, 3941 C3
- Cards with at least one clause measured on this tip: **17 of 17**.
- Clause rows still unmeasured, each with its reason in the table above (5 of 43):
  2680 C2/C3
  (blocked: `st_native` acts cannot run on the joey image and the joey board keys do
  not translate to yugi), 2697 C1 ("always treated as Umi": nothing asserts the
  name), 2846 C4 (named gap: no card in the pool changes a Type
  or Attribute in the GY, and no gate exists for one), 3610 C1
  (implemented and wired, but no corpus instrument reaches it - see the row). One half of a row already counted stays
  named and is not counted twice: 3610 C2's tails arm.
- Cards with nothing measured on this tip: **none**. All 17 have at least one printed
  clause measured with a discriminating arm; 3610's first clause is recorded but not
  counted, and its second clause is measured on the heads arm.
- The numbers to stop quoting: "16 cards, 40 clauses" (counted off the card data it is
  17 and 44) and "zero of sixteen measured" (it is 38 of 43 clause rows and 17 of 17
  cards with a clause measured on this tip, and the 5 open rows each carry a named
  reason and a next step).

## The named gaps, in the order they are worth closing

1. **2760 is done** (see above); what it taught is worth reusing: when an effect's
   prompt cannot be answered from a cell, look for the engine's own fallback and
   arrange the board so the fallback makes the choice you need, then assert the
   fallback's own flag so the cell cannot pass on a board where nothing was declared.
2. **2680 clause 2 and clause 3** are the next cheap rows: clause 2 is the third cell of the
   same file (now that its picks are declared) and clause 3 lives in
   `wedju_2680_battle_arrival.json`. Run both on `--game=joey`.
3. **2577's protection half** needs its `banish` op replaced (see above).
4. **3915's clause 5** needs OC6c repaired with `force_action: true` (its own
   refusal names it), and clause 6 (`zz_orichalcos_once_per_duel.json`) has not been
   run on this tip.
5. **3610's clause 1** needs act kind `can_attack_probe` to become a claim: the
   engine's answer is already recorded (`ATKTGT false` for the letter, `true` for the
   plain monster) but the harness will not count a cell with no top-level expect.
6. **3610's clause 1** wants a `can_attack_target` cell, not the LP-keyed
   `auto_turn` cells: assert the Spirit Message is not offered as an attack target
   while a plain monster is. The LP assertion in those cells is what makes them fail
   and it is not the clause.