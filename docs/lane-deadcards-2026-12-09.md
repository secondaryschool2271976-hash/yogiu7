# Lane: dead cards (125 / Class A) — 2026-12-09

> **Read this before believing any negative result in this file.** This branch was cut from `cd955421`, so it contains
> only the fixes that were on that commit plus this lane's own. "This card does nothing" measured here means nothing
> until the census says the fix is not on another lane's branch. 3275 Bubble Blaster is the worked example: it read 800
> on every probe here, and its handler has been in `custom_effects_spells.gd` since the spells-3 lane (merged to
> `release/next` at `3e108f91`, which measured ST_EQ eq0=1, 800 -> 1600, control stays 800). My branch's copy of that
> file contains zero references to 3275. Confirm on `release/next`, not here.

Scope: NOTES section 10's "125 cards whose text claims an effect and have no code", the list it points at
(`dead-cards-0c33c416.md`), a prioritised table, and the simplest implementations with cells.

**The file `dead-cards-0c33c416.md` does not exist.** It is not in any branch, tag or blob of this repo
(`git rev-list --all --objects | grep dead` returns nothing for it, and `git log --all -S'dead-cards'` finds only the two
commits that MENTION the name: `7abe7f46` in NOTES and `1684f70b` in the harness README). The audit that survived is
`game/tests/duel_harness/CARD_AUDIT_CLASS_A.md`: the 125 rows at `0c33c416` were cut to **38 cards** at `fc3b2d5b`
(its own section 1 records 105 → 48 → 41 → 39 → 38 as other lanes landed handlers). That file is the audit of record
and this lane worked from it, not from a number in a chat message.

## 1. The list on this tree, re-scanned (not measured)

Presence scan re-run at `cd955421` (this branch's base): every `.gd` under `game/duel/`, comments and `"""` blocks
stripped, each id looked for as a standalone integer. **35 of the 38 are still named nowhere**:

```
219 257 287 366 367 371 372 373 391 392 393 396 397 398 421 615 627 634 641 744 761 796 1113 1121 1170 1201 1202
1231 1252 1350 1434 1518 3275 3310 3311
```

Three came off since `fc3b2d5b`: **741** Red-Eyes Black Metal Dragon, **1249** Cyber Harpie, **1901** Kuriboh.

A presence scan says "no code names this id". It does not say the card is broken: the engine produces several of these
behaviours from the card data with no GDScript naming the id. That is what the next section measures.

## 2. Measured: four of the list are ENGINE-HANDLED, not dead

`game/tests/duel_harness/deadlane_probe_stats.json`, 6 cells, run on this tree with Godot 4.7.2, pack
`card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`, harness `3f29005b` (15,614 lines):

| cell | printed clause | reading |
| --- | --- | --- |
| 367 Shadow Ghoul, empty own GY | +100 ATK per monster in your own GY | `367@1600` |
| 367 Shadow Ghoul, 3 monsters in own GY | same clause | `367@1900` |
| 761 Insect Queen alone | +200 ATK per Insect-Type on the field | `761@2400` |
| 1252 Fairy King Truesdale, face-up DEF | +500 ATK/DEF to your Plants | `1252@2700` |
| 627 Witch's Apprentice + a DARK beside it | +500 ATK to DARK, −400 to LIGHT | `627@1050`, `367@2100` |
| CONTROL: vanilla 2000 alone | none | `2000@3000` |

`EXIT code=0`, 6/6 GREEN, `asserted=7`. With `--control`: `controls=7 caught=7 holes=0`.

**367, 627, 761, 1252 come off the list.** Their clauses are computed by the engine from card data; nothing in
`game/duel/` needs to name them, and writing a handler for them would double-count. This is the same shape as the
491 Hoshiningen and 1111 Flash Assailant probes recorded in `CARD_AUDIT_CLASS_A.md` section 4, and it is the reason a
presence scan is a map and not a verdict.

The cells carry `allow_static_expect` because an unchanged value IS the claim here: the harness otherwise reports
`NO DELTA` and calls the cell UNMEASURED, which is correct for a cell that meant to measure a change.

### 2b. Measured: 1113 Dark Zebra is ENGINE-HANDLED too - the arm was written, measured, and reverted

Printed: "If this is the only card in your control during your Standby Phase, it is automatically placed in Defense
Position. You cannot change the position of this card during the same turn." Nothing in `game/duel/` names 1113.

I wrote the arm first (count the controller's occupied zones at the top of `CustomEffectsMonsters1.on_standby_tick`, and
when 1113 is the only one, `change_position(..., 1, 1)` plus `set_zflag_net(..., "cannot_pos_turn", turn)`), then
measured it against the unpatched tree with the arm stashed and `grep 1113` reading 0:

| tree | 1113 alone on P0's field, Standby tick | 1113 beside a second monster |
| --- | --- | --- |
| unpatched (arm absent) | Defence Position | Attack Position |
| patched | Defence Position | Attack Position |

The fixture setup already runs one real Standby pass, and the engine applies the clause during it. The arm changed
nothing observable, so by this lane's rule it does not ship: it is reverted. `probe_1113_engine_handled.json` stays as
the evidence file and greens on both trees on purpose - it witnesses the engine, it is not a fix.

UNMEASURED, still: the second sentence. The harness has no act that attempts a same-turn position change and reads the
refusal (ask #3, section 10).

### 2c. Measured: 257 Beastking of the Swamps and 641 Mystical Sheep #1 are ENGINE-HANDLED (fusion substitute)

Both print the same clause: "You can substitute this card for any 1 Fusion-Material Monster. You cannot substitute for
any other Fusion-Material Monsters in the current Fusion." Neither id appears anywhere in `game/duel/`.

The harness's `fusion_list` act calls the engine's own validator (`f563e50`) for each fusion monster in the fusion pile
and prints the result. Probed on the tree with no code changes (`probe_257_641_substitute.json`, all cells `record_only`
because the validator's answer is a print and not an expect key):

| materials in hand | fusion target | engine validator |
| --- | --- | --- |
| 37 Gaia + 38 Curse of Dragon (sanity) | 36 Gaia the Dragon Champion | 1 |
| 37 Gaia + **257** | 36 | 1 - the substitute is accepted |
| 141 Flame Manipulator + **641** | 14 Flame Swordsman | 1 - the substitute is accepted |
| **257 + 641** (two substitutes) | 36 | 0 - refused, which is the second sentence |
| 37 + 2555 (unrelated monster, control) | 36 | 0 |

So the engine already implements both sentences, and a handler would double-count. No code ships for these two.

What this is NOT: a green cell. The validator's verdict has no reader in the harness, so these cells are RECORD, not
passes. Ask #5 in section 10 is to expose it.

### 2d. 3275 Bubble Blaster: probed, the +800 does not appear, and the card is not this lane's file

Printed: "You can only equip this card to 'Elemental Hero Bubbleman'. Increase the ATK of the equipped monster by 800
points. If the equipped monster would be destroyed as a result of battle, destroy this card instead..."

Two probes, both on the tree with no code changes (`probe_3275_bubble_blaster.json`, `probe_3275_activate.json`):

| probe | what the run read |
| --- | --- |
| 2556 Bubbleman + 3275 placed in P0's S/T zone 5, `preequip` linking them, Standby tick | `field={0: "2556@800", 5: "3275"}` - no +800 |
| the same board with 37 Gaia instead of Bubbleman (illegal equip, control) | `field={0: "37@2300", 5: "3275"}` - no +800 either |
| 3275 activated from the hand onto Bubbleman, asserting `p0.atk.0 == 1600` | RED, `got 800` |

Two honest limits. `preequip` links a card that is already placed and skips its activation, so the first two probes
cannot tell "no handler" from "the handler runs at activation"; and the activation probe printed no after-state line,
so I cannot show from that run that the equip resolved and was linked at all. Neither probe is a cell I would call a
card defect on its own.

**Resolution (2026-12-09, after the probes):** there is no defect. 3275's handler lives in
`duel/core/custom_effects_spells.gd` on the spells-3 lane, which measured it green on the trusted equip route (ST_EQ
eq0=1, ATK 800 -> 1600, control stays 800) and merged it to `release/next` at `3e108f91`. Checked by source: that
branch's copy of the file lists 3275 in its IDS and carries a `name_matches(..., "elemental hero bubbleman")` guard for
it; this branch's copy has zero references. So my three probes measured a tree that never had the handler, which is
exactly what the note at the top of this file warns about. Nothing is owed here and nothing was implemented.

## 3. Measured: 1350 The Fiend Megacyber was genuinely dead, and is implemented

**Printed text:** "If your opponent has 2 or more monsters than you have on the field, you can summon this card
without offering any Tributes." The condition is the DIFFERENCE, not a count of the opponent's monsters.

**Before (unpatched tree, same board, same pack):** `can_special_summon: false` →
`!! expected can_special_summon == true` and `!! expected p0.field.0 == 1350.0, got 0`. Cell RED, `EXIT code=1`.

**The change** (`duel/core/custom_effects_monsters_1.gd`): `1350` added to `IDS`, a `can_special_summon` arm that
returns true only when `count_monsters(opp) - count_monsters(p) >= 2` from the hand, and `1350` added to the
no-cost `special_summon_from_pile` arm beside 2531 Cyber Dragon / 2556 Bubbleman. Native id in a custom `IDS` follows
the existing pattern (2785, 2790, 2794, 2795 are native ids in the same list); `NATIVE_OVERRIDES` was NOT touched.

**After:** `game/tests/duel_harness/deadlane_1350_megacyber.json`, 2 cells, `EXIT code=0`, both GREEN,
`asserted=3`. With `--control`: `controls=3 caught=3 holes=0`.

| tree | cell 1 (3 vs 0) | control (2 vs 1) |
| --- | --- | --- |
| unpatched | **RED** (`can_special_summon=false`, zone empty) | GREEN (refused, as printed) |
| patched | **GREEN** (`can_special_summon=true`, `p0.field.0 == 1350`) | GREEN (refused, as printed) |

The control arm is what makes the green mean something: it proves the gate is counting the difference rather than
answering true for any board.

### 3b. 1518 The Rock Spirit (same pattern, measured)

Printed: "This monster can only be Special Summoned by removing 1 EARTH monster in your Graveyard from play. Increase
the ATK of this monster by 300 points during your opponent's Battle Phase." EARTH is attribute 5
(`custom_effects_traps.gd:1741` records the pool-wide order 1 LIGHT, 2 DARK, 3 WATER, 4 FIRE, 5 EARTH, 6 WIND,
7 DIVINE).

`duel/core/custom_effects_monsters_1.gd`: `1518` in `IDS`, a `can_special_summon` arm that requires the hand and an
EARTH monster in the GY, and a `special_summon` arm that pays the cost through the existing
`_pay_gy_attr_banish` helper before the card lands.

`game/tests/duel_harness/deadlane_1518_rock_spirit.json`, 2 cells:

| tree | cell 1 (EARTH 37 in GY) | control (LIGHT 2000 in GY) |
| --- | --- | --- |
| unpatched | **RED**, 4 claims failed (`can_special_summon=false`, zone empty, 37 still in the GY, nothing banished) | GREEN (refused, as printed) |
| patched | **GREEN** — `1518@1700` on the field, `banish=[37]`, `gy=[]` | GREEN (refused, as printed) |

`EXIT code=0`, `asserted=5`; with `--control`: `controls=5 caught=5 holes=0`.

**The second sentence is NOT implemented and is NOT claimed:** the +300 ATK during the opponent's Battle Phase needs a
phase the custom layer does not read for this card, and no cell measured it.

### 3c. 373 Gate Guardian (same pattern, measured)

Printed: "This card can only be Special Summoned by offering 'Sanga of the Thunder', 'Kazejin' and 'Suijin' on your
side of the field as a Tribute." `370` Sanga, `371` Kazejin, `372` Suijin, all read from the pool dump by name.

`duel/core/custom_effects_monsters_1.gd`: `373` in `IDS`, a `can_special_summon` arm requiring all three face-up on the
field and the card in the hand, and a `special_summon` arm that Tributes the three through `tribute_zone` before the
summon.

`game/tests/duel_harness/deadlane_373_gate_guardian.json`, 2 cells:

| tree | cell 1 (all three on the field) | control (Suijin missing) |
| --- | --- | --- |
| unpatched | **RED**, 5 claims failed (gate false, no card on the field, none of the three in the GY) | GREEN (refused) |
| patched | **GREEN** — the run prints `field={3: "373@3750"} gy=[370, 371, 372]` | GREEN (refused) |

`EXIT code=0`, `asserted=6`; `--control`: `controls=6 caught=6 holes=0`. The zone claim is `p0.field.3` and not
`p0.field.0` because the summon takes the first FREE zone and the three Tributes were sitting in 0-2; that was read off
the run, not assumed.

## 4. Two instrument facts this lane paid for

1. **`can_attack_probe` cannot measure a position or Tribute rule.** It prints
   `CAG p=0 z=0 cid=2000 can_attack=true` for a vanilla in Defence Position, because `CustomCardEffects.can_attack` is
   the CUSTOM gate; the position and Tribute rules live in the engine's own attack UI. 744 Panther Warrior and 796
   Total Defense Shogun cannot be measured with it. (`deadlane_probe_attack.json`, 4 cells, all
   `NO_DECLARED_CLAIM` — the act also reads `expect_can` from INSIDE `act`, not from the scenario, so a scenario-level
   `expect_can` registers nothing. Not committed: a file of no-claim cells is a red in a corpus run.)
2. **The `ai_battle` shape copied from `p20_flip_2603.json` declared no attack.** Canary: P0's 81 (2400) against P1's
   1901 (300 ATK), `{"kind":"ai_battle","p":1,"card":1901,"turn_p":0,"bp":true,"frames":120}` →
   `!! expected p1.lp == 5900.0, got 8000`, `EXIT code=1` at 24.8 s for one cell. So every battle-driven card below is
   UNMEASURED, not fixed and not broken, until a lane finds the shape that declares the attack. (Three probes in the
   README's own history failed the same way; this is the same class, and the log is the evidence.)

## 5. The table, by effect type (priority = what a cell can decide cheaply)

| # | ids | effect type | what a cell needs | status |
| --- | --- | --- | --- | --- |
| 1 | 1350 | Special Summon condition (difference) | `special_summon` + `expect_can` | **DONE, measured** |
| 2 | 1518 | Special Summon, cost = banish 1 EARTH from GY (+300 ATK in the opponent's BP) | `special_summon` + a GY pile pick; the +300 needs a phase | **DONE for the summon + cost, measured**; the +300 in the opponent's Battle Phase is UNMEASURED |
| 3 | 373 | Special Summon by Tributing Sanga + Kazejin + Suijin on the field | `special_summon` + `tribute_zone` (helpers exist) | **DONE, measured** |
| 4 | 391 | Special Summon from the Deck by Tributing Zoa equipped with Metalmorph | equip link + `special_summon` | queue, medium |
| 5 | 1113 | Standby Phase: the only card you control goes to Defence | `standby_tick` exists | **engine-handled, measured** (section 2b); the position-lock sentence is UNMEASURED |
| 6 | 257, 641 | Fusion substitute (one material, no other substitutions) | fusion material path | **engine-handled** (section 2c); the evidence is a print, so no cell claim yet |
| 7 | 396, 397, 421, 634 | may attack the player directly | a battle driver that DECLARES the attack | **unmeasured** (4 cards, one line of code each) |
| 8 | 744, 796 | Tribute to attack / attack while in Defence | a real attack from Defence Position | **unmeasured** |
| 9 | 219, 287, 366, 1170, 1231 | battle-window clauses (draw on battle damage, DEF halved by LIGHT, coin on attack, equip on attack, damage reduced to 0 + −500 ATK) | a working battle driver | **unmeasured** |
| 10 | 371, 372 | once per Duel, reduce an attacking monster's ATK to 0, owner chooses | `attack_declare` hook + a Yes/No dialog answer | **unmeasured** |
| 11 | 392, 393, 398 | destroy at the End Phase of the 2nd/5th turn after the attack | a real turn advance (README: none exists) | **blocked by instrument** |
| 12 | 615 | halve 3 turns, then double | a real turn advance | blocked (already parked in Class A §7.1) |
| 13 | 1201 | negate a single-target Spell while face-down | the target window never reaches the harness (Class A §7.6) | blocked (parked) |
| 14 | 1434 | 500 damage each time you gain LP | an LP-gain event hook (none in the custom layer) | blocked by missing hook |
| 15 | 1202 | summon after Time Wizard's call, then a Spell from the Deck | Time Wizard's resolution + a Deck pick | queue, hard |
| 16 | 3275 | Bubble Blaster: equip only to Bubbleman, +800 ATK, destruction replacement | equip flow | **probed, no +800 either way; belongs to custom_effects_spells.gd, not this lane's file** (section 2d) |
| 16b | 3310, 3311 | Rainbow Neos / Reverse of Neos | fusion summon, End Phase destruction | queue, hard |
| 17 | 1121 | both players show their hands | nothing to measure (presentation only) | not a code gap |

Count: 7 measured engine-handled (§2: 367, 627, 761, 1252; §2b: 1113; §2c: 257, 641) + 3 measured and fixed (§3, §3b, §3c) + 25 queued/unmeasured/blocked = 35.

## 6. What is NOT claimed

- Nothing in rows 2-17 is fixed, and none of it is called broken. They are unmeasured.
- 396/397/421/634 are the four cheapest implementations on the list (one `return true` each in
  `can_direct_attack`, the same shape as 2768/2795) and they were **not** written, because the only cell that could
  witness them needs a battle driver this lane could not make declare an attack. A green was not available, so the
  code was not written.
- The 125 number in NOTES is not reproducible from this tree: the file it cites does not exist, and the audit of
  record says 38. Whoever quotes 125 should quote it with that history.

## 7. Run lines used

```
xvfb-run -a <godot 4.7.2> --rendering-driver opengl3 --audio-driver Dummy --path game \
  res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data \
  --scenarios=res://tests/duel_harness/<file>.json --game=yugi [--control]
```
Pack: MediaFire `YU_GI_OH_DATA.pck`, 307,552,788 bytes, extracted to `/tmp/data` (8,336 files, 306,787,695 bytes),
`common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`, `common/duel/yugi_image.bin` md5
`e7c4a51257d1382cf6342e4c1aae3e8d`. Harness `md5=3f29005bb0963558b7c32c1699f9b813`, 15,614 lines, `display=X11`.

## 8. The attack driver: what works, and the exact op that is missing

Main routed two working attack cells at this lane (`coin_call_2877_kryuel.json` on `lane/coin2877-3610-2774`,
`lane_fz_2645_real.json` on `lane/fieldzone-audit`). Both use the same shape, and it **works on this tree**:

```json
"act": {"p": 0, "kind": "st_native", "steps": [
  {"op": "next_turn", "n": 2},
  {"op": "attack", "z": 0, "dz": 0, "frames": 260, "dlg_ans": 0}]}
```

**Canary, GREEN (measured 2026-12-09):** P0's 2555 (1000) attacks P1's 81 (2400) →
`ST_NATIVE attack z=0 id=2555 atk=1000 mask=0x4`, `attack result lp0=6600 lp1=8000`, cell GREEN, 6.1 s.
My earlier `ai_battle` shape was the problem, not the tree; the README canary class stands and this shape replaces it.

**What it still cannot do: declare a DIRECT attack.** The op takes `dz` = the defender's MONSTER zone and drives the
engine's zone-target path. With `dz: 0` the attack lands on that monster even when
`CustomCardEffects.can_direct_attack` returns true:

| arm | board | reading |
| --- | --- | --- |
| 396 Leghul, `can_direct_attack` forced true | 396 (300) vs a Defence Position 2000 (2500 DEF) | `attack z=0 id=396 atk=300 mask=0x4`, `result lp0=5800 lp1=8000` — the attack went at the monster and the ATTACKER took 2200 |
| CONTROL 2555 (1000), no clause | same board | `attack z=0 id=2555 atk=1000 mask=0x4`, `result lp0=6500 lp1=8000` — also at the monster |

The mask is **0x4 in both arms**, identical for a direct attacker and a vanilla, so this path does not consult the
direct-attack clause at all. The `can_direct_attack` arm for 396/397/421/634 was therefore **reverted, not shipped**:
it was written, measured, changed nothing observable, and a clause that cannot be witnessed is not a fix.

**The instrument ask (for whoever owns `duel_harness.gd`):** one `st_native` step op that declares an attack on the
PLAYER rather than on a monster zone — e.g. `{"op":"attack","z":0,"dz":-1}` routed to the engine's direct-attack
target instead of `f570cb0`'s zone mask, or a printed mask line that exposes which target the engine considers legal.
The cell that would then exist asserts: P0's 396 (300 ATK) attacks while P1 controls a Defence Position 2000 (2500
DEF) → `p1.lp == 7700` and `p1.field.0 == 2000`; control with 2555 (1000 ATK) on the same board → `p1.lp == 8000`.
The same op unblocks 744 Panther Warrior and 796 Total Defense Shogun (attack from Defence Position) and the
battle-window group in row 9 of the table.

## 9. Instrument ask #2: the +300 that 1518 The Rock Spirit gains in the OPPONENT's Battle Phase

The clause's first sentence is implemented and measured (section 3b). The second one is not:
"Increase the ATK of this monster by 300 points during your opponent's Battle Phase."

**Why it cannot be done in the custom layer as the code stands.** The continuous stat hook is
`ExtraCardEffects.compute_stat_bonuses_core` (`extra_card_effects.gd:882`), which returns `Vector2i.ZERO` for any
`raw_id < 2500` (its first lines). 1518 is a native id, so a bonus added there would be dead code unless that guard is
changed - and that guard is what keeps the engine's own native stat table authoritative for 1,114 cards. The
alternative, a `match` arm in the same function, hits the same guard first.

**What the cell would need from the harness.** One act that (a) leaves P0's The Rock Spirit face-up, (b) puts the duel
in P1's BATTLE PHASE (`(0xa133f2 >> 1) & 7 == 3` with bit 0 = 1), and (c) reads `p0.atk.0` (`CustomDuelOps.eff_atk`)
while that phase holds. `st_native`'s `next_turn` lands in the next turn's Main Phase 1, and `set_phase` on an act
writes the phase register for the act's own drive, so the read either happens outside the phase or reads a register the
cell wrote itself. A step op that enters the OPPONENT's Battle Phase through the engine (the same way `p_attack` enters
it for the attacking side) is what is missing; the assert would be `p0.atk.0 == 2000` in that phase with
`p0.atk.0 == 1700` in P0's own Battle Phase as its control.

## 10. More instrument asks

**Ask #3 - a same-turn position change that can be read as refused (1113 Dark Zebra, second sentence).**
`change_position` refuses when `position_locked` sees `cannot_pos_turn == turn_number`, but no act in the harness tries
a position change on the card it just locked, so the refusal is not observable and the sentence stays UNMEASURED.
The cell would be: P0's field holds 1113 alone, `standby_tick turn_p 0` (which places it in Defence), then an act that
attempts `change_position(p0, z, 0, 1)` on the same turn and prints the result. Asserts: `p0.atkpos.0 == false` after
the attempted change, with a control cell on a board where the lock was not set (a second monster out, so the clause
never fired) where the same attempted change reads `p0.atkpos.0 == true`. What is missing is the second half: a step op
that attempts a position change on a given zone and reports whether it took.

**Ask #4 - a deck special summon attempted through the engine (391 Metalzoa).**
Printed: "This monster can only be Special Summoned from your Deck to your side of the field by offering 'Zoa' equipped
with 'Metalmorph' as a Tribute." Ids: 390 Zoa, 657 Metalmorph, 391 Metalzoa. The row cannot even be *probed* for
"does the engine already do it", which is now this lane's first question for every row: `summon_hook` only fires the
on-summon hook for a card already in a zone (it pays no cost and moves nothing), and `can_special_summon` is a custom
predicate, so on a native card it cannot tell "the engine does not allow this" from "the reader cannot see the engine's
rule". The cell would be: P0's field holds 390 equipped with 657, 391 sits in the deck, and one act asks the engine for
its legal special summons (or attempts the deck summon) and prints what it offered. Asserts: `p0.field.N == 391` with
`p0.grave.has:390 == true` and `p0.deck` short one, control cell with Zoa unequipped where nothing is offered.

**Ask #5 - expose the engine's fusion validator result as a claim (257, 641).** `fusion_list` already computes
`f563e50(p, fidx, out)` per fusion monster and prints it as `result`. A cell needs it as an expect key, e.g.
`expect_fusion_ok: 36` reading true/false for that target. The cells would then be: hand 37 + 257, fusion pile [36],
assert fusion_ok for 36 true, with the control hand 37 + 2555 asserting false; and hand 257 + 641 asserting false for the
"no second substitute" sentence. Today those five probes are RECORD cells and cannot become passes.

## 11. Bucket 1 - the 17 cards already in custom_effects_monsters_1.gd (measuring work, not writing work)

All 17 ids are already named in `game/duel/` (1 to 4 files each), so this bucket is not "no code". Only 2700 Asura
Priest and 2739 Twin-Headed Behemoth appear in any harness fixture; the other 15 appear in none. The work is a cell per
card that measures what the existing handler actually does.

| id | card | state |
| --- | --- | --- |
| 2623 | Proto-Cyber Dragon | **MEASURED GREEN** - `deadlane_2623_proto_cyber_dragon.json` |
| 2761 | Thunder Nyan Nyan | **MEASURED GREEN** via `summon_post`, static (section 11a) |
| 2782 | Cave Dragon | **MEASURED GREEN** for the Normal Summon clause (section 11c); the attack clause needs the battle driver |
| 2742 | Possessed Dark Soul | **MEASURED GREEN** - `deadlane_2742_possessed_dark_soul.json` (section 11d) |
| 2721 | Gray Wing | **MEASURED GREEN** - `deadlane_2721_gray_wing.json` (section 11e); the double attack itself is unmeasured |
| 2730 | Fushi No Tori | **MEASURED GREEN** - spirit return via `seq` (section 11g) |
| 2712 | Airknight Parshath | **MEASURED GREEN** for the draw and for piercing (sections 11h, 11k) |
| 2611 | Millennium Scorpion | **FIXED + MEASURED**: the arm added 500, the print says 300 (section 11i) |
| 2710 | Lesser Fiend | **MEASURED GREEN** - the monster it destroys is banished (section 11j) |
| 2723 | Spear Dragon | **MEASURED GREEN** for the position change and for piercing (sections 11h, 11k) |
| 2665 | Thestalos the Firestorm Monarch | needs a Tribute Summon (same step as 2701) |
| 2701 | Great Long Nose | needs a Tribute Summon: seq's normal_summon has no Tribute path (run prints mask=0x0) |
| 2739 | Twin-Headed Behemoth | **MEASURED GREEN** - destroyed, it is scheduled and revives at 1000/1000 on the End Phase tick (section 11l) |
| 2731 | Frontier Wiseman | **FIXED + MEASURED** - the destruction half is written in `custom_effects_spells.gd` (section 11m) |
| 2762 | Serpentine Princess | needs a return-from-field-to-Deck step; `seq`'s bounce returns to the hand |
| 2777 | Twin-Headed Wolf | **DEAD CARD CONFIRMED BY CELL** - the FLIP resolves with a second Fiend out; needs a guard in the engine's flip dispatch (section 11o) |
| 2700 | Asura Priest | **MEASURED GREEN** - `p0.maxatk.0` reads 5 beside two opponent monsters and 1 for a plain monster (section 11p). Low-severity deviation recorded, unfixed: the cap is 5, the text says "all monsters" |

### 11a. 2761 Thunder Nyan Nyan - measured through `summon_post`, as a declared static claim

Printed: "If there is a non-LIGHT monster on your side of the field, destroy this face-up card." The handler is the
`cid == 2761` arm in `on_continuous_enforce` (`custom_effects_monsters_1.gd:2984`).

First attempt declared 2761 as a `field` entry beside 37 Gaia. The setup's own enforce pass destroyed it before the act,
and the harness refused the cell: "FIELD ENTRY LOST AT SETUP ... declared 2761 ... board now holds 0", "BOARD NOT
LOADED". No verdict was possible.

The instrument lane pointed at `summon_post`, which places cards after the deal and is not walked by that guard. That
works around the refusal - and it also shows the ordering: the run's `before:` line already reads `gy=[2761]`, so the
setup enforce pass runs *after* `summon_post` placement. The destruction is therefore still pre-act and there is no
delta to point at, which is why the cell declares `allow_static_expect`.

`deadlane_2761_thunder_nyan_nyan.json`, two cells:

| cell | claim | verdict |
| --- | --- | --- |
| 37 Gaia (EARTH) on P0's field, 2761 via `summon_post`, Standby tick | `p0.grave.has:2761` true, `p0.field.1 == 0` | GREEN, asserted=2 |
| 2000 (LIGHT) instead, same claims, must fail | the same two claims | GREEN as a control |

`--control`: `controls=2 caught=2 holes=0`. A delta would need the `place_after_setup` step the instrument lane offered.

### 11c. 2782 Cave Dragon - Normal Summon clause measured

Printed: "Cannot be Normal Summoned while you control a monster. This card cannot declare an attack unless you control
another Dragon-Type monster." Both arms are custom (`custom_effects_monsters_1.gd:178` for the summon gate, `:3142` for
the attack gate), so the custom predicate is the implementation here and asserting it is measuring the rule, not a
reader blind spot.

`deadlane_2782_cave_dragon.json`: with 37 Gaia on P0's field and 2782 in hand, `p0.cannormal.2782.0 == false` (GREEN,
the run prints `can_normal_summon(2782)=false`); with an empty field the same claim is the must-fail control and the run
prints `can_normal_summon(2782)=true`. `--control`: `controls=1 caught=1 holes=0`. Declared static because `can_normal`
is a read-only act.

UNMEASURED: the attack clause. It needs the battle driver that declares an attack, the same one 396/397/421/634 wait on.

### 11b. 2623 Proto-Cyber Dragon - measured

Printed: "This card's name becomes 'Cyber Dragon' while on the field." `deadlane_2623_proto_cyber_dragon.json`, two
cells: 2623 on P0's field asserts `p0.isnamed.0.cyber_dragon == true` (GREEN, asserted=1), and the same claim against
2000 as the must-fail control (GREEN as a control). `--control`: `controls=1 caught=1 holes=0`. Declared static
(`allow_static_expect`) because a name is not something the act changes.

### 11d. 2742 Possessed Dark Soul - measured with a real board change

Printed: "You can Tribute this face-up card; take control of all face-up Level 3 or lower monsters your opponent
currently controls." Handler present at `custom_effects_monsters_1.gd:965` (and `:1630`).

`deadlane_2742_possessed_dark_soul.json`, two cells. The act is
`{"p":0,"kind":"activate","card":2742,"loc":"field","z":0,"dlg_ans":1}` - the pre-flight rejects the same act without
`card` (PF17) and treats a missing `loc` as hand (PF16), which is worth knowing for any ignition effect on a face-up
monster.

| cell | board | what the run shows | verdict |
| --- | --- | --- | --- |
| main | P0 2742; P1 2555 (Level 3) + 2000 (Level 8) | `after: field={1: "2555@1000"} gy=[2742]` on P0 and `P1 field={1: "2000@3000"}` | GREEN, asserted=2 |
| control | P0 2742; P1 2000 only | nothing is taken, both claims fail | GREEN as a control |

`--control`: `controls=2 caught=2 holes=0`. This is a real delta, not a static claim: the Tribute, the change of
controller, and the Level 8 monster staying put all move between the before and after lines.


### 11e. 2721 Gray Wing - measured, and a `clear_hand` trap worth passing on

Printed: "Discard 1 card from your hand during your Main Phase 1. This monster can attack twice during the Battle Phase
of this turn." The activation gate is `custom_effects_monsters_1.gd:963` (field, Main Phase 1, non-empty hand, flag not
already set) and the flag it writes is `multi_atk_2`.

`deadlane_2721_gray_wing.json`: with 2721 on P0's field in Main Phase 1 and a full hand, the act
`{"kind":"activate","card":2721,"loc":"field","z":0,"dlg_ans":1}` discards one card (the run's after line moves 2522 to
the GY) and `p0.zflag.0.multi_atk_2 == 1` (GREEN, asserted=1). `--control`: `controls=1 caught=1 holes=0`.

**`clear_hand` takes a player index** (`duel_harness.gd:3993-3998`): `clear_hand: 0` clears P0's hand, `clear_hand: 1`
clears P1's, and it does take declared cards with it. My first control wrote `"clear_hand": true`, which lands on P1, so
it emptied the opponent's hand and read CONTROL BROKEN - the key did what it was told and my fixture asked the wrong
question. The control that works is the phase: the same board declared with `"phase": 3` is outside Main Phase 1, the
activation is not legal, and `p0.zflag.0.multi_atk_2` reads false.

UNMEASURED: the double attack itself (two legal attacks in the Battle Phase). That is the battle driver again.

### 11f. What bucket 1 still needs

- 2701 Great Long Nose and 2730 Fushi No Tori are spirits: the return-to-hand is armed by the summon hook
  (`spirit_return_turn`, `custom_effects_monsters_1.gd:1720`) and executed by the End Phase tick (`on_end_phase`,
  `:2773`). One cell cannot do both, so these need an act that runs a summon hook and then a phase tick.
- 2739 Twin-Headed Behemoth: CLOSED in 11l, and it corrects this section. `st_native`'s step loop does carry a
  destruction and a following turn/phase write, so the two-act cell this section called missing does exist. What did
  not exist was the tick: the `end_phase` op runs only the custom `on_end_phase` hooks, so nothing on the delayed queue
  ever fires through it. The tick has to reach `on_phase_tick`.
- 2710 Lesser Fiend, 2611 Millennium Scorpion, 2712 Airknight Parshath, 2723 Spear Dragon, 2777 Twin-Headed Wolf all
  need a declared attack or a battle destruction.
- 2665 Thestalos wants a Tribute Summon and 2762 Serpentine Princess wants the card returned from the field to the
  Deck.

So what this bucket still needs is: a Tribute Summon path for 2665 and 2701, a return-to-Deck step for 2762, a Flip
monster destroyed by battle for 2777, and the battle driver for the rest. 2730 and 2739 are closed (11g, 11l) and 2731
is fixed (11m).

### 11g. 2730 Fushi No Tori - the `seq` act does the summon and the turn in one cell

`seq` (`duel_harness.gd:9545`) runs several steps in one duel: `normal_summon`, `next_turn`, `end_turn`, and plain
`activate`. That closes the two-act gap for spirits.

`deadlane_2730_fushi_no_tori.json`: hand 2730, `{"kind":"seq","steps":[{"op":"normal_summon","p":0,"card":2730},
{"op":"end_turn","p":0,"frames":220}]}`. The run shows `SEQ normal_summon ... id=2730 mask=0x11 normal=true`, the card on
the field at `field={0: "2730@1200"}`, and after `end_turn` it is back in the hand with the field empty. Claims:
`p0.hand.has:2730` true and `p0.field.0 == 0`. Control: the same sequence with 2555 Avian (a non-Spirit) leaves it on
the field, so the same claims fail. `--control`: `controls=2 caught=2 holes=0`.

Two things this taught. A `seq` act takes its before-snapshot after the steps run, so the harness reads the return as an
unchanged value and the cell needs `allow_static_expect`; the control is what proves the claim is about the card. And
`seq`'s `normal_summon` step has no Tribute path, so 2701 Great Long Nose (Level 5) cannot be summoned that way: the run
prints `mask=0x0 normal=false`. 2701 stays queued behind a Tribute-summon step.

### 11h. 2712 Airknight Parshath and 2723 Spear Dragon - real battles, measured

Battle shape (from `bdf_2883_falcos_deck.json`): `st_native` steps `next_turn n:1`, `next_turn n:1`, then
`attack {p, z, dz, dlg_ans:1, frames:300}`. `deadlane_2712_2723_piercing.json`, four cells, all GREEN, and
`--control`: `controls=5 caught=5 holes=0`.

| cell | board | claims | verdict |
| --- | --- | --- | --- |
| 2712 | 2712 (1900) attacks 2555 (1000 ATK) | `p1.lp == 7100`, `p0.hand.count == 7`, `p1.grave.has:2555` | GREEN, asserted=3 |
| 2712 control | 37 Gaia (2300) attacks the same | `p0.hand.count == 7` must fail | GREEN as a control |
| 2723 | 2723 (1900) attacks 2555 | `p0.atkpos.0` false, `p1.grave.has:2555` | GREEN, asserted=2 |
| 2723 control | 37 Gaia attacks the same | `p0.atkpos.0` false must fail | GREEN as a control |

So Parshath draws on battle damage and Spear Dragon really does change to Defence Position after attacking.

### 11k. The piercing clauses - measured with a Defence-position defender

The defender's position is the field entry's `c` byte: `c: 0` face-up Attack, `c: 1` face-up Defence, `c: 11`
face-down Defence (the recipe from the hero-2534 lane's doc, which also warns that the state line prints the face-up
bit but not the position, so the position has to be proved by the damage number).

`deadlane_2712_2723_piercing_def.json`, 2555 in Defence Position (`c: 1`, 1000 DEF), attacked by a 1900 ATK monster:

| cell | claim | result |
| --- | --- | --- |
| 2712 Airknight Parshath | `p1.lp == 7100` (1900 - 1000 = 900 piercing), `p1.grave.has:2555`, `p0.hand.count == 7` | GREEN, asserted=3 |
| control: 37 Gaia (2300, no piercing) on the same board | `p1.lp == 7100` must fail | GREEN as a control, `got 8000` - no piercing, no damage |
| 2723 Spear Dragon | `p1.lp == 7100`, `p1.grave.has:2555` | GREEN, asserted=2 |

`--control`: `controls=5 caught=5 holes=0`. My first attempt claimed 6900 because I assumed 2555's DEF was 800; the run
said 7100 and 2555's DEF is 1000. The lesson is the same one the hero lane wrote: the number is the proof, so the
number has to be read off the card, not guessed.

### 11i. 2611 Millennium Scorpion - a real card bug, found by the cell, fixed

Printed: "Each time this card destroys 1 monster on your opponent's side of the field by battle and sends it to the
Graveyard, this card gains 300 ATK." The arm at `custom_effects_monsters_1.gd:2451` added **500**, with a comment that
said "+500 ATK" - the older print of the card.

`deadlane_2611_millennium_scorpion.json`: 2611 (base 2000) attacks 2555 and destroys it.

| tree | claim | result |
| --- | --- | --- |
| unpatched | `p0.atk.0 == 2300` (2000 + 300) | **RED, got 2500** - the arm added 500 |
| patched (500 -> 300) | the same claim, plus `p1.grave.has:2555` | **GREEN**, asserted=2 |
| control, both trees | 37 Gaia destroys the same monster, claim `p0.atk.0 == 2600` (what a +300 gain would read) | GREEN as a control, `got 2300` |

`--control` on the patched tree: `controls=2 caught=2 holes=0`. The first control I wrote claimed 2300 for Gaia and read
CONTROL BROKEN, because Gaia's own ATK is 2300 - a control value has to be one only the effect could produce.

### 11j. 2710 Lesser Fiend - measured

Printed: "Banish any monster destroyed by battle with this card." `deadlane_2710_2611_battle.json`: 2710 (2100) attacks
2555 and destroys it, and the claims are `p1.banish.has:2555` true with `p1.grave.has:2555` false - the destroyed card
really goes to the banish pile, not the Graveyard. GREEN, asserted=2.

### 11l. 2739 Twin-Headed Behemoth - MEASURED GREEN, and the earlier "no revive" was the instrument

My first run of this card said "destroyed and sent to the GY, but no revive". That reading was wrong, and the reason
matters for every delayed-effect card in the queue: the `end_phase` step of `st_native` (`duel_harness.gd:8983`) calls
`CustomEffectsTraps/Spells/Monsters1/Monsters2.on_end_phase` directly and never calls
`CustomCardEffects.on_phase_tick`, which is the only caller of `_run_delayed_tasks`
(`custom_card_effects.gd:887` -> `:1892`). So a `schedule_delayed` task cannot fire through that op at all. The card
was never the problem; the tick was missing.

The handler is `on_destroyed` -> `schedule_delayed(t, PHASE_EP, p, 2739, "revive_behemoth")`
(`custom_effects_monsters_1.gd:2580`) and the revive itself is in `_execute_delayed`
(`custom_card_effects.gd:1953-1964`), which special-summons it and sets 1000/1000.

`deadlane_2739_twin_headed_behemoth.json` now holds four cells, all GREEN on this branch, `--control` reporting
`controls=5 caught=5 holes=0`, `asserted=9`:

| cell | what it asserts | result |
| --- | --- | --- |
| destroy only | `p0.grave.has:2739`, `p0.delayed.has:2739 == 1`, `p0.delayed.action:revive_behemoth == 1` | **GREEN** - the delay arms on the destruction |
| destroy + EP tick (`next_turn n:1 phase:5`) | `p0.field.0 == 2739`, `p0.atk.0 == 1000` | **GREEN** - the card comes back and its ATK is 1000 |
| control, same destruction + **M1** tick (`phase:2`) | the same two claims, `expect_fail` | **GREEN** as a control - nothing revives, so the revive is the End Phase tick and not the turn advance |
| control, 2611 destroyed + EP tick | the same two claims, `expect_fail` | **GREEN** as a control - a different card does not revive |

The phase-gate control is the one that makes the claim exact: the same board, the same destruction, the same turn
advance, and the only difference is the phase the tick lands in. Without it "it came back after a turn passed" would be
indistinguishable from "it came back in the End Phase".

**What the tick is, and what it is not.** The harness says out loud that it cannot prove a real M2 -> End Phase
transition (`duel_harness.gd:4271-4275`: "the engine never advances from M2 into the End Phase under the frame pump"),
so the tick here is written as the phase byte, the same way the instrument's own `end_phase_tick` act delivers it. I
checked that phase 5 is a state the engine really enters rather than a number I invented: `auto_turn` on the same board
prints `AT phases_seen=[2, 5, 0, 1, 3, 4]` (`probe_2739_auto_turn_ep.json`), so phase 5 is the engine's own End Phase.

**The one thing still missing, and it is an instrument gap.** The ideal cell is one run: 2739 attacks Gaia, is destroyed
by battle, and the engine's own turn machine carries it into the End Phase. `auto_turn` can do the first half
(`probe_2739_auto_turn_ep.json` GREEN: the battle resolves, P0 lp 8000 -> 5900, 2739 in the GY, Gaia at 2300) but the
run then stalls in state 5 / phase 3 and never leaves the Battle Phase, at 5000 and again at 9000 frames. So a
destroy-by-battle-then-End-Phase cell needs a fix in `auto_turn`'s battle tail, which belongs to the lane that owns
`duel_harness.gd`. What is measured here is the destroy and the End Phase tick as two steps of one cell, not a battle.

**2731 Frontier Wiseman - retried with a custom-switch equip, and it is a candidate defect.** My first attempt used 303
Axe of Despair, which is not in `custom_effects_spells.gd`'s equip switch (line 830), so its activation went to the
engine's designate window and nothing resolved - no after line, no ATK change even in the control. With 3016 Gravity
Axe (in that switch) the route works: the control without the Wiseman shows Gaia 2300 -> 2800 and the Axe in zone 5.

With the Wiseman on the field, the same activation leaves `field={0: "2731@1600", 1: "37@2300", 5: "3016"}`: the ATK
did not move, so the Spell's effect WAS negated, but the Axe is still in the Spell/Trap zone and `p0.grave.has:3016` is
false. The printed text is "Negate any Spell effects that target a Warrior-Type monster you control, and if you do,
destroy that card." So the negation half works and the destruction half does not.

`deadlane_2731_frontier_wiseman.json` holds both cells: the main cell asserts `p0.grave.has:3016` and `p0.atk.1 == 2300`,
and the control (no Wiseman, same Axe) asserts the ATK rise and reads GREEN as a control with `got 2800`. On the
unpatched tree the main cell reads **RED** on `expected p0.grave.has:3016 == true, got false` - the honest reading was
"negated but not destroyed", not "the card does nothing". That half is now written; see 11m.

### 11m. 2731's destruction half - FIXED and MEASURED

The destruction half was not a monsters_1 change. 2731 was implemented only as protection: the enforce pass at
`custom_effects_monsters_1.gd:2994` sets `spell_immune` on Warrior-Type monsters while Wiseman is face-up, and
`custom_duel_ops.gd:2952` keeps such a monster from being destroyed by Spell effects. Nothing anywhere negated a Spell
and destroyed it: `custom_card_effects.gd` has no `negate*` function at all, and `custom_duel_ops.gd` only ever asks
whether a zone is immune.

The fix is `wiseman_negates_equip_target(duel, caster_p, st_z, tgt)` in `custom_effects_spells.gd`, with **one call
site**: the first line of the equip pick callback `eq_on_pick` inside `resolve()`, which returns before `link_equip`
when the arm fires. The condition is the same one the protection uses - the target's controller controls a face-up 2731
(`find_zone_of_id(..., 2731, true)`), the target zone is a face-up monster whose race is Warrior (15) - plus a
Skill Drain guard, because a negated Wiseman must not negate. When it fires it destroys the Spell card itself with
`destroy_zone(duel, caster_p, st_z)` and the equip never links.

Measured, in `deadlane_2731_frontier_wiseman.json`, on this branch (`54d2c73b` + the fix):

| run | result |
| --- | --- |
| unpatched main cell | **RED** - `expected p0.grave.has:3016 == true, got false` |
| patched main cell | **GREEN**, `asserted=4` - `after: field={0: "2731@1600", 1: "37@2300"} gy=[3016]` (ATK unmoved AND the Axe in the Graveyard) |
| patched control (no Wiseman, same Axe) | **GREEN** - `got 2800`, Axe equipped |

`--control` on the patched tree: `controls=2 caught=2 holes=0`.

Two limits stated plainly:

- **Scope of the arm.** It fires on the equip branch of this file's `resolve()`, which is the route every equip Spell in
  the switch takes (3016 Gravity Axe among them). It does not cover a Spell that targets a Warrior outside that branch,
  because no other Spell activation path in this file hands me the target. The card's printed text is wider than the
  arm; what the cell measures is the equip route, and that is what "GREEN" here means.
- **Shared path.** The arm sits on the shared Spell activation path. Any lane that merges this should re-run the spells
  lanes' equip cells; it can only fire when the target's controller has a face-up 2731 and the target is a Warrior-Type
  monster.

### 11p. 2700 Asura Priest - implemented, and UNMEASURED for an instrument reason

The table used to say "cells exist in other fixtures; to be verified rather than assumed". Verified, and that sentence
was wrong for this branch: no fixture in `game/tests/duel_harness/` places card 2700 anywhere. Every occurrence of the
number 2700 in the fixtures I checked (`st_attack_meta.json`, `deadlane_2710_2611_battle.json`, `p1_b27.json`,
`c16_2902_noatk.json`, `hero19_missing4.json`, `zz_3916_dreadmaster.json`) is an ATK value, not a card id.

**The clause is implemented.** "This card can attack all monsters your opponent controls once each" is read as an
attack-count cap in `CustomEffectsMonsters1.max_attacks` (`custom_effects_monsters_1.gd:3184`), which returns 5 for
`cid in [2546, 2676, 2700]` (`:3203`). So 2700 is not a dead card for this clause, and it needs no fix on the strength of
the code.

**Why a board cell was needed at all.** Two attacks in one Battle Phase cannot be written in this instrument.
`st_native`'s `attack` op refuses unless the attacker's phase is a main phase 2 or 4 (`duel_harness.gd:9218`), and after
the first attack the phase is 3 (Battle), so the second `attack` step guard-fails. Bumping the turn between them does not
work either, because `next_turn` resets the per-turn attack bookkeeping the clause is about. `p0.canatk` reads
`CustomCardEffects.can_attack`, the custom predicate, not this counter. So the count itself is the measurable claim, and
the instrument lane added the reader for it.

**MEASURED GREEN.** `pN.maxatk.Z` (`duel_harness.gd:11342`, reading `CustomCardEffects.max_attacks`, the function the
engine's own extra-attack accounting calls) is on this branch. `deadlane_2700_asura_priest.json`:

| cell | board | claim | result |
| --- | --- | --- | --- |
| main | 2700 beside two opponent monsters | `p0.maxatk.0 == 5` | **GREEN** |
| control | 40 Celtic Guardian on the same board | `p0.maxatk.0 == 1` | **GREEN** |

`--control`: `controls=2 caught=2 holes=0`, `asserted=2`. Both cells carry `allow_static_expect: true`, because a
maxatk claim is a board property and the act changes nothing: without it the harness returns UNMEASURED ("every
asserted key already held its expected value before the act"), which is correct behaviour and reads like a failure.

The instrument commit is on this branch as a **cherry-pick** `9d9f1b4a` (source `969a6d13`). It conflicted in one place
and the resolution is worth knowing before the merge: their commit also refactors the `counter` key to
`_counter_read(duel, p, q)`, which this branch does not have, so I kept this branch's
`CustomDuelOps.get_counter(duel, p, int(parts[2]), "spell")` line and took only the `maxatk` block.

**Card deviation, LOW severity, recorded and NOT fixed: the cap is 5, the text says "all monsters".**
`max_attacks` returns a flat 5 for 2700 (`custom_effects_monsters_1.gd:3203`), while the printed text is "This card can
attack all monsters your opponent controls once each". Below six opposing monsters the two agree, because a monster with
no legal target cannot declare an attack and the surplus declarations are inert. At six or more, the flat cap is one
attack short: the sixth monster is never attacked, so the card does something the text does not say. A fix means
returning the opponent's monster count instead of 5 for this id, which also touches 2546 and 2676 if they share the
line, so it needs its own arm and its own cell. It is an edge case and not a change for this pass; it is written here so
it is not rediscovered as a surprise.

### 11o. 2777 Twin-Headed Wolf - dead card confirmed with a cell, and the hook it needs

Printed: "While you control another Fiend monster, negate the effects of Flip monsters destroyed by battle with this
card." The card's own comment says it is not implemented (`custom_effects_monsters_1.gd:147`), and the cell now measures
both halves of that.

`deadlane_2777_twin_headed_wolf.json` (two cells):

| cell | board | result |
| --- | --- | --- |
| main | 2777 + La Jinn (a second Fiend) attacks a face-down 461 The Immortal of Thunder | **RED** - `expected p1.lp == 8000.0, got 6000` |
| control | the same attack with **no** second Fiend, so the clause is off | **GREEN** - `p1.lp == 6000`, the FLIP resolved |

The 6000 is the FLIP doing its work: 8000 + 3000 (the gain) - 5000 (the rider that takes 5000 when the card leaves the
field). So the control is not only a control, it is the proof that this Flip effect runs at all and that the number the
main cell wants (8000) is a number only the negation could produce.

The Fiends are measured, not remembered: `p0.race` reads 3 for 2777, 3 for La Jinn (378) and 3 for Summoned Skull (21),
2 for Dark Assailant (240) and 19 for 461 (`probe_2777_race_and_flip.json`, a probe whose deliberately bogus expects
print the values).

**Why this is queued and not fixed in this pass.** The negation has to suppress a NATIVE Flip effect. 461's flip is the
engine's own effect-table row, not a custom handler, so the negation hooks that exist do not reach it:
`on_destroyed`'s negation branch (`custom_card_effects.gd:1325`, where Ha Des 2744, Ultimate Obedient Fiend 2922 and
Baou 3052 live) only stops the CUSTOM `on_destroyed` handlers, and it runs after the flip has already resolved - the
+3000 is on the board before the destroy. The flip dispatch itself is in the port: `duel_port_m.gd:1594` calls
`CustomCardEffects.on_summon_or_flip(..., "flipped")` and the native row runs through the engine's effect table.

So a fix needs three things this lane cannot add in one additive function: a guard at the engine's flip resolution
point, a "destroyed by battle with 2777" record taken at damage calculation (the condition is not knowable at flip
time without it), and the "another Fiend" read from the board. That is ported-engine work; the cells are written and
waiting for it.

### 11n. 2762 Serpentine Princess - `seq`'s bounce cannot reach it

`seq`'s `bounce` step calls `CustomDuelOps.bounce_zone` (`duel_harness.gd:9634`), which returns the card to its owner's
hand. It takes no destination, so it cannot express "shuffled from the field into your Deck", which is the trigger
2762's handler watches (`on_continuous_enforce`: had_serpentine and no longer on the field and 2762 in the Deck). The
card stays queued behind a return-to-Deck step.
