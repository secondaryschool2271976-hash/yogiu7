# 3310 Rainbow Neos: the Ultimate Crystal material, the recipe, and what is still not built

Lane: "the card-content half of Rainbow Neos". Date: 2026-12-15.
Tree: `secondaryschool2271976-hash/yogiu7`, base commit `02cc6e7e96bce5b813567b39575c7ef1208ddc77`.
Instrument: Godot `4.7.2.stable.official.ed1daf0bf`, duel harness md5 `50e15266ee56427476c9d90b6632dd91` (23,411 lines), `--data` = repo root.
Status: NOT COMMITTED AND NOT PUSHED. This document travels with the patch; the build in flight on `f5f0c963` does not contain it.

## 1. What was actually missing

`3310` Rainbow Neos prints `"Elemental HERO Neos" + 1 "Ultimate Crystal" monster`. Before this change the pool had **no card
in that archetype at all** - a text scan of `assets/cards/extra_cards.json` for "Ultimate Crystal" returned exactly one
row, 3310's own description - and `EXTRA_FUSION_RECIPES` had no row for 3310. Both halves were missing, so fixing either
alone changed nothing.

The archetype's membership is from Yugipedia, "List of 'Ultimate Crystal' cards": four OCG/TCG members.
- **Rainbow Dragon** `79856792` and **Rainbow Dark Dragon** `79407975` - Main Deck Effect Monsters.
- Rainbow Overdragon and Ultimate Crystal Rainbow Dragon Overdrive - Fusion Monsters.

Only the first two can be a Fusion Material from the hand, so only those two were added.
**Rainbow Overdragon and Ultimate Crystal Rainbow Dragon Overdrive are deliberately NOT added: they are Fusion Monsters whose own summon routes do not exist in this tree, and two more unsummonable cards would have been worse than two absent ones.**

## 2. The cards

| internal_id | index | password | name | stats | Arabic name |
|---|---|---|---|---|---|
| 3979 | 2092 | 79856792 | Rainbow Dragon | LIGHT Dragon L10 4000/0, effect, prop 873930752 | تنين قوس قزح |
| 3980 | 2093 | 79407975 | Rainbow Dark Dragon | DARK Dragon L10 4000/0, effect, prop 1410801664 | تنين قوس قزح المظلم |

**Sources, per field.** Passcode, stats, attribute, race, level and the English text: `db.ygoprodeck.com/api/v7/cardinfo.php?id=<passcode>`.
Arabic name and Arabic description: `arab-duelists.com/cards/<passcode>`, copied verbatim (the pack's own source, and its
Arabic archetype string "البلور المطلق" is the same one 3310's own description already uses). Art:
`arab-duelists.com/media/cards/<passcode>.jpg`, scaled uncropped to 200x290 and encoded WEBP.

`prop` was not typed in: it was computed from the field values and then decoded back with the engine's own bit reader
(bits 0-8 DEF/10, 9-17 ATK/10, 18-19 class, 20-24 race, 25-28 level, 29-31 attribute) and checked against the row.

Art gate: `game/tests/verify_art.py --batch` PASS for both, `mad=0.00`, oracle name and art-page name both matching.
Both faces were then opened and looked at: correct card, correct Arabic name, 4000/0, correct passcode, watermark band as
every other face carries. `pack_art.py` added exactly two entries, 2016 -> 2018, no existing entry rewritten or reordered.

## 3. The code

- `duel/core/custom_effects_monsters_2.gd`: `IDS` entry for 3979 and 3980; `can_normal_summon` refuses both the Normal
  Summon and the Normal Set; `can_special_summon` holds each printed condition; `special_summon` pays 3980's cost.
  - 3979: all seven Crystal Beast cards with different names on the field (Monster Zone **or** Spell/Trap Zone, because a
    Crystal Beast can sit there as a Continuous Spell and the text says "cards") and/or in the GY. The list is
    `CustomDuelOps.CRYSTAL_BEAST_IDS`, the same one 3924-3930's own clauses read.
  - 3980: seven DARK monsters with different names in the GY, and the banish is the cost, paid before the card lands.
- `duel/core/extra_card_effects.gd`: `SPEC_ULTIMATE_CRYSTAL = 9062` with `ULTIMATE_CRYSTAL_IDS [3979, 3980]`, its
  `spec_match` arm, and `EXTRA_FUSION_RECIPES[3310] = [2561, SPEC_ULTIMATE_CRYSTAL]`. The token is the archetype and not
  the raw id, because 3310 prints the archetype and both members are legal materials.

Gates: `check_pool_indices.py` OK `rows=930 index=1115..2093 internal_id=1924..3980 warnings=0`;
`audit_custom_effects_ids.py` `routing-loss total: 0`, no `HOOK_ONLY_IDS` drift.

## 4. What is measured

Two new fixtures, both `EXIT code=0`, no failed cell.

**`tests/duel_harness/probe_3310_rainbow_neos.json`** (6 cells, `asserted=6`, 3 must-fail arms ran)
- 3310 Fuses from 2561 Neos + 3979 under Polymerization, `field={ 0: "3310@4500" }` - GREEN.
- CONTROL: same hand, same extra deck, 2555 Avian instead of the Ultimate Crystal. The fusion really happens, into 2564
  Neos Knight, and the cell goes RED on the claim's own key (`expected p0.field.0 == 3310, got 2564`).
- 3979 cannot be Normal Summoned, and cannot be Normal Set: two read-only `can_normal` claims, each with a mutant that
  inverts the claim and must go RED. Both mutants did.

**`tests/duel_harness/probe_3310_rainbow_neos_ss.json`** (6 cells, `asserted=13`)
- 3979 Special Summons itself with all seven Crystal Beasts owned (3 on the field, 4 in the GY), lands in Monster Zone 3
  (read off the run's own field print, not assumed), GY keeps its four - GREEN. Control with six refuses and goes RED.
- 3980 Special Summons itself and banishes exactly seven: `banish=[3641, 3622, 3175, 2550, 2544, 2528, 2524]` - GREEN.
  Control with six refuses and goes RED on both keys.
- 3310 Fuses from 2561 + 3980 - GREEN, with the same Avian control RED.

**An instrument fact worth keeping.** A board where 3310 cannot fuse cannot activate Polymerization at all: the engine's
own hand mask loses the activate bit `0x8` and the harness refuses the act as `R-AB` rather than forcing it. That is why
both fusion controls use a second legal fusion target instead of an empty one - an empty-target control measures the
engine's legality rule, not the recipe.

## 5. What is NOT built, one row each

Each of these is a clause with no `can_activate`/`resolve` arm: the card does nothing when a player activates it, which is
player-visible and must not live only in a report.

1. **3979 Rainbow Dragon, clause 1 (Quick Effect)**: send all face-up "Crystal Beast" monsters you control to the GY; this
   card gains 1000 ATK for each monster sent to the GY.
2. **3979 Rainbow Dragon, clause 2 (Quick Effect)**: banish all "Crystal Beast" monsters from your GY; shuffle all cards
   on the field into the Deck.
3. **3980 Rainbow Dark Dragon, clause 1 (Quick Effect)**: banish all other DARK monsters from your field and GY; this card
   gains 500 ATK for each card banished this way.

Also named in the code and not measured: 3980's choice of WHICH seven when the GY holds more than seven distinct DARK
names (no picker; the arm takes pile order). Invisible on any board with exactly seven.

3310's own row and its effect handler are untouched by this change.

## 6. One stale sentence corrected in place

`tests/duel_harness/nocode_fusion.json` cell NC-4 said the Ultimate Crystal material "does not exist in the base card
database or the custom pool". That is false as of this change, and the note is corrected in place rather than answered by
a newer line further down. The cell's verdict is unchanged and was measured on both trees: REFUSED (`R-AB`) on `02cc6e7`
with 928 rows, REFUSED (`R-AB`) with the two rows added. The hand in that cell is Neos + Avian, which holds no Ultimate
Crystal monster, so the generic route still cannot produce 3310 and the cell is still right about what it tests.
