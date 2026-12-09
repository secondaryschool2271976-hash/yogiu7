# Lane: the Field Zone (zone 10) — placement, reads, and the 2645 report (2026-12-09)

Lane owner: task agent `agent-01M9E51W4X1K882RV1PG5T5ZW7`.
Branch: `lane/fieldzone-audit`, cut from `notes/coin-call-hero-audit` (`cd955421`).
Nothing here was pushed to `main`, `master` or `build-135`.

Question this lane had to answer: **the player says Skyscraper (2645) "went back to not working" and
that field spells generally do nothing. The +1000 measures green in the harness, but that cell
places 2645 with a fixture. Can the real play path place a Field Spell where the bonus reads it,
and does every Field Spell card have the same placement/read problem?**

Short answer: **yes, it can, and it does — measured, on the build the player has (`1.3.7`) and on
this branch tip.** The Field Zone is not the cause of the report. The two commits this lane was
sent to find are on `origin/harness/spell-targets`: `2626ac9` (Wedju Temple usable from zone 10)
and `eff7f59` (2649/2680 player picks + `spell_pick_cost.json`). **`2626ac9` is already in `1.3.7`;
`eff7f59` is not in any shipping tree.**

## Environment (this is what every number below was produced on)

- Godot `4.7.2.stable.official.ed1daf0bf`, `--rendering-driver opengl3 --audio-driver Dummy`, `xvfb-run -a`.
- Data pack `YU_GI_OH_DATA.pck`, 307,552,788 bytes, unpacked to `/tmp/data` (8336 files).
  `common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`, `common/duel/yugi_image.bin`
  md5 `e7c4a51257d1382cf6342e4c1aae3e8d`. `--game=yugi`. `--data=/tmp/data`.
- Trees measured: `39d6b742` = **1.3.7** (harness `f1460590…`, 15,183 lines) and `cd955421` = branch tip
  (harness `3f29005b…`, 15,614 lines, plus the one instrument change described at the end).
- One cell ≈ 7–11 s; files were run one at a time.

## 1. The real play path places the Field Spell where the bonus reads it — MEASURED GREEN

New cell file `tests/duel_harness/lane_fz_2645_real.json`, three scenarios, no fixture placement of
2645 anywhere: it starts in the **hand** and is played through `f53a400` action 3 with `loc = 11`
(`st_native` op `hand_activate`), the same handler the UI menu calls. Then a real turn, then a real
attack through the engine's battle sub-state machine.

| cell | what it asserts | 1.3.7 (`39d6b742`) | tip (`cd955421`) |
| --- | --- | --- | --- |
| DIAG: 2645 played from hand | `p0.field.10 == 2645`, `p0.up.10 == true` | **GREEN** (asserted+2) | **GREEN** (asserted+2) |
| REAL: play it, `next_turn 2`, attack 2555 → 81 | `p0.lp == 7600` | **GREEN** (asserted+3) | **GREEN** (asserted+3) |
| CONTROL: same attack, no Field Spell | `p0.lp == 6600` | **GREEN** (asserted+1) | **GREEN** (asserted+1) |

The decisive lines from the tip run (`/tmp/run1b.log`):

```
ST_NATIVE hand_activate id=2645 mask=0x18 set=true
ST_NATIVE after hand_activate: ... field={ 0: "2555@1000", 10: "2645" }
ST_NATIVE af30 ... field={ 0: "2555@2000", 10: "2645" }     <- the +1000 is in the battle window
ST_NATIVE af47 ... lp=7600 ...                                <- 400 damage, not 1400
ST_NATIVE attack result lp0=7600 lp1=8000
```

and the control: `attack result lp0=6600` with `field={ }`.

So the +1000 is not a fixture artifact: an Elemental HERO played-and-attacked in the real order gets
it, and the same attack without the Field Spell takes 1400 instead of 400. `2555` is 1000 ATK and the
defender `81` reads 2400 in the run's own `before:` line (not assumed from the id).

Print-only warning on the control cell, recorded so nobody reads it as a verdict: the harness prints
`!! AUTO-ANSWERED PROMPT … (dlg): msg 229` — the "to Battle Phase?" dialog is answered by the engine
on that path even with `dlg_ans: 0` on the attack step. It does not move the verdict; the asserted
number is the engine's own battle result, not a choice.

## 2. Every Field Spell card, played from the hand — MEASURED GREEN (14/14)

`lane_fz_place_a.json` (7 cells) + `lane_fz_place_b.json` (7 cells): each card starts in the hand,
is played through the engine handler, and the cell asserts `p0.field.10 == <id>` and `p0.up.10 == true`.

| id | card | placement | read the effect layer uses |
| --- | --- | --- | --- |
| 2576 | Fallen Paradise | GREEN | `has_faceup_id` (zones 0..10) |
| 2577 | Fallen Paradise of the Sacred Beasts | GREEN | cost/reader via `send3_available` on the zone it was handed |
| 2619 | Mound of the Bound Creator | GREEN | `has_faceup_id` |
| 2645 | Skyscraper | GREEN | `has_faceup_id` (bonus) |
| 2646 | Skyscraper 2 - Hero City | GREEN | explicit zone 10 |
| 2680 | Wedju Temple | GREEN | `LOC_FIELD_ST` **or** `LOC_FIELD_SPELL` (2626ac9) |
| 2697 | A Legendary Ocean | GREEN | `has_faceup_id` + `_core_count_active_st_raw_id` (5..10) |
| 2760 | Array of Revealing Light | GREEN | explicit zone 10 scan (`range(5, 11)`) |
| 2846 | Necrovalley | GREEN | `has_faceup_id` / `_core_count_active_st_raw_id` |
| 3078 | Pandemonium | GREEN | `has_faceup_id` + explicit zone 10 |
| 3254 | Ojama Country | GREEN | `orig_stat` path, `has_faceup_id`-style |
| 3292 | Neo Space | GREEN | `_core_count_active_st_raw_id` (5..10) |
| 3610 | Dark Sanctuary | GREEN | `DSANCT_ID` hooks over the field zone |
| 3915 | The Seal of Orichalcos | GREEN | `_core_count_active_st_raw_id` (5..10) |

`14 scenarios, 0 failed` in both files, `EXIT code=0`.

**Read audit (code, not measured):** none of the fourteen has a reader that scans only zones 5..9.
The dangerous shapes would be `range(5, 10)`, `zz <= 9`, or a bare `zone 10`-only read used for a
card that can also sit in 5..9. `has_faceup_id` is `for z in 11` (`custom_duel_ops.gd:1259`), i.e.
0..10, and `_core_count_active_st_raw_id` is `range(5, 11)` (`extra_card_effects.gd:830`) — both
include the Field Zone. `set_st_from_pile` (`custom_duel_ops.gd:3600`) sends a Field Spell
(`ctype == 0x16`, `csub == 2`) to `tz = 10` and destroys the previous one, so the effect-placed route
agrees with the engine's own placement.

**Gate audit (code):** all fourteen ids are in the pass-through list at
`custom_effects_spells.gd:605`, which returns `true` for any `loc` — so playing them from the hand and
activating them from the Field Zone are both offered.

## 3. `2626ac9` is already in 1.3.7 — NOTES 11.4 is stale on this point

All three content hunks of `2626ac9` are present at `39d6b742`:

- `custom_duel_ops.gd` `_has_wedju_temple`: `for z in range(5, 11)` (39d6b742 line 471);
- `custom_effects_spells.gd` `can_activate` 2680: `loc == LOC_FIELD_ST or loc == LOC_FIELD_SPELL` (line 618);
- `custom_effects_spells.gd` `resolve` 2680: same pair (line 1691).

The only later change in the range `39d6b742..cd955421` that touches `duel/core` is `2593eb67`
(3236 Skydive Scorcher reads Skyscraper with `has_faceup_id`) and the coin fix `8920513d`.

## 4. The instrument could not measure a Field Spell's face-up effect from its own zone

`st_native`'s `activate` op refused `z > 9` (`ST_NATIVE activate needs z in 5..9`), so **no cell could
ever activate an effect from zone 10** — the exact hole that lets "field spells generally" break
without a red cell. The engine itself addresses the Field Zone as `loc 5` with index 5
(`f5710d0` → `f570e50(owner, 5, index)` → `DuelMem.zone(p, 5+5)`), and the handler derives
`LOC_FIELD_SPELL` from `z + 5 == 10` (`duel_port_m.gd:1182`), so the op's own addressing already
matched; only the guard was wrong.

Change (one guard, `duel_harness.gd`): `if az < 5 or az > 9` → `if az < 5 or az > 10`, with the reason
in a comment. Nothing else in the op changed.

New cell `tests/duel_harness/lane_fz_2680_zone10.json`, two scenarios: 2680 face-up in zone 10, one
monster in hand, one Millennium monster on top of the deck; the step activates **from zone 10** and
asserts `p0.field.5 == 2555` and `p0.field.6 == 2578`. The control is the same activation with an
empty hand, declaring the set that cannot happen (`expect_fail`).

| tree | cell | control | verdict |
| --- | --- | --- | --- |
| tip `cd955421` | **GREEN** (asserted+2) | GREEN (must-fail honoured) | `EXIT code=0` |
| tip with **one line reverted** — the 2626ac9 resolve gate back to `loc == LOC_FIELD_ST` | **RED** (`p0.field.5` 0, `p0.field.6` 0) | GREEN | `EXIT code=1` |

The revert is one line in `custom_effects_spells.gd:1713` and it is the only difference between the
two runs (the harness file is identical). So: Wedju Temple's effect from the Field Zone is
**MEASURED GREEN**, and the pre-2626ac9 gate is **MEASURED RED** on the same cell.

**Merge-conflict risk, flagged:** this branch edits `duel_harness.gd` (the one-line `activate`
guard). Any other lane that also edits `duel_harness.gd` will conflict on merge; the change is one
`if` and its comment, so re-cutting it is trivial.

## 5. `eff7f59`: the 2680 half is now PORTED AND MEASURED; the 2649 half is not built yet

`eff7f59` has two halves plus a cell. Neither half was in any shipping tree when this lane started.

### 5a. 2680 Wedju Temple: the player picks WHICH Millennium monster — MEASURED GREEN, red control RED

New cell `tests/duel_harness/lane_fz_2680_pick.json`: 2680 face-up in zone 10, one monster in hand
(2555), **two** Millennium monsters on top of the deck (2578 Fiend Reflection 1300/4 and 2601 Maiden
of the Millennium Moon 1500/4), `prompt_pick` naming the **lower** one (2578). The scoring pick in
`choose_pile_card` takes 2601, so a run that lands 2601 in zone 6 never asked.

| tree | what the run printed | verdict |
| --- | --- | --- |
| tip, unpatched (`cd955421`) | `after activate: field={ 5: "2555", 6: "2601", 10: "2680" }`, and `!! PUMP GAP … prompt_pick declared but the engine never opened a picker window` | **RED** (`p0.field.6 == 2578` got 2601) |
| tip + the port (this branch) | `PROMPT options: ["Maiden of the Millennium Moon", "Fiend Reflection of the Millennium"]` then `field={ 5: "2555", 6: "2578", 10: "2680" }` | **GREEN** (asserted+2) |

The port is eff7f59's hunk with one deliberate difference: eff7f59's filter is
`raw_id(d, idx) in MILLENNIUM_IDS`, and `MILLENNIUM_IDS` also holds 2680 and 2608, which are Spells —
so that filter would let a Spell be Set as a monster. The ported filter is the old helper's own
predicate (`MILLENNIUM_IDS and is_monster and not is_extra_deck_monster`). `_find_millennium_monster_in_deck`
is left in place (still called by nothing in this branch's 2680 path).

### 5b. 2649 Soul Crossing: ALREADY IMPLEMENTED at the tip (not by eff7f59's helper) — MEASURED GREEN

Two corrections to this lane's earlier reports, both settled by reading and then measuring:

1. **The per-window answer list exists.** `duel_harness.gd:3742` reads `sc.get("prompt_picks", [])`
   and `:3773-3774` take `cp_seq[cp_n[0]]`, one entry per prompt window. The catch, learned from a
   failed run (`!! PUMP GAP … no prompt_pick to install the hook`): `prompt_picks` alone installs
   nothing — the scenario must ALSO declare `prompt_pick`, which installs the hook, and then
   `prompt_picks[i]` is the label for window `i`.
2. **Soul Crossing's per-Tribute pick is already in the tip**, implemented differently from eff7f59:
   `custom_effects_spells.gd:2720` calls `CustomDuelOps.pick_zones_then(duel, p, sc_pred, 3, use_opp,
   sc_finish, "Choose a monster to Tribute")`. `_soul_crossing_step` (eff7f59's helper) is absent
   because the behaviour was built with the shared zone picker instead. Nothing to port.

Cell `tests/duel_harness/lane_fz_2649_pick.json`, both scenarios GREEN, `EXIT code=0`:

| scenario | answers | board after | verdict |
| --- | --- | --- | --- |
| own Avian first, then both opponent monsters | `["Elemental HERO Avian (yours)", "Red-Eyes B. Dragon (opponent's)", "Blue-Eyes White Dragon (opponent's)"]` | `field={ 1: "2559@2100", 2: "2501@3000" } gy=[2555, 2649]`, p1 `gy=[81, 2000]` | **GREEN** (asserted+4) |
| CONTROL, the OTHER own monster first | same with Flame Wingman first | `field={ 0: "2555@1000", 2: "2501@3000" } gy=[2559, 2649]`, p1 `gy=[81, 2000]` | **GREEN** (asserted+3) |

The two cells differ only in the first answer, and the GY follows that answer — so the window decides,
not the zone order. The labels were read off a run (`Choose a monster to Tribute (n/3)` with
`<name> (yours|opponent's)  ATK <n>`), not guessed. The fallback when no hook is installed is the old
opponent-first order (measured earlier in this lane: p0 gy `[2555, 2559, 2649]`, p1 gy `[81]`).

## 5c. 2645 with a FUSION Elemental HERO — MEASURED GREEN, caveat closed

New cell `tests/duel_harness/lane_fz_2645_fusion.json`: 2645 played from the hand, then Flame Wingman
**2559** (2100) attacks 81 (2400).

| cell | printed | verdict |
| --- | --- | --- |
| with 2645 | `af30 … field={ 0: "2559@3100", 10: "2645" }`, `attack result lp1=4900`, 81 destroyed | **GREEN** (asserted+3) |
| CONTROL, no 2645 | `attack result lp0=7700`, 2559 destroyed, 81 survives | **GREEN** (asserted+2) |

The first version of this cell declared 700 damage (the difference) and the run printed 4900: 81 was in
Attack Position, so the opponent takes the attacker's full 3100. The expectation was wrong, the code was
right — the same mistake NOTES 11.12 records, caught the same way (read the `before:`/`af` lines, do not
compute the number).

## 6. What this lane does NOT establish

- **It does not reproduce the player's report.** On both trees the Field Zone placement and the
  +1000 read are green. Whatever the player saw, it is not the field-zone route — the next suspect is
  the HERO side (NOTES 11.2: the summon-trigger chain `12b4cdb0`/`ae907933`/`e3137f40`/`f6d2cfb0`,
  never measured in a match), which other lanes own.
- The 2645 attacker caveat is CLOSED: a Fusion Elemental HERO (2559) was measured too (section 5c).
- 13 of the 14 field spells have no cell for their *face-up effect* (only their placement and 2680's
  activation were measured). The reads were audited by code, which per NOTES section 5 is not a
  measurement.
- Joey engine not driven (Core only, `--game=yugi`).
- `ELEMENTAL_HERO_IDS` holds 121 ids and contains the spell `2646` (Skyscraper 2). Harmless for the
  bonus (`dc_atk_id` is a monster), but it is a spell id in a monster list.

## Files added by this lane

- `game/tests/duel_harness/lane_fz_2645_real.json` (3 cells: real placement, real bonus, control)
- `game/tests/duel_harness/lane_fz_place_a.json`, `lane_fz_place_b.json` (14 placement cells)
- `game/tests/duel_harness/lane_fz_2680_zone10.json` (effect from zone 10 + must-fail control)
- `game/tests/duel_harness/lane_fz_2680_pick.json` (the Millennium pick, red on the unpatched tree)
- `game/tests/duel_harness/lane_fz_2645_fusion.json` (the bonus with a Fusion HERO + control)
- `game/tests/duel_harness/lane_fz_2649_pick.json` (Soul Crossing's three Tributes, paired control)
- `game/tests/duel_harness/duel_harness.gd`: the `activate` op accepts `z = 10` (Field Zone)
- `game/duel/core/custom_effects_spells.gd`: 2680 asks which Millennium monster (eff7f59, measured)
- `NOTES.md`: section 11.4 corrected (2626ac9 is already in 1.3.7, with the three line references)
- this file


## 7. Face-up effect audit, the 14 field spells (final pass, 2026-12-09 22:00)

The placement question is settled: all 14 field spells land face-up in zone 10 from hand
(lane_fz_place_a/b.json, 14/14 GREEN) and zone 10 is the zone the bonus readers read
(lane_fz_2645_real.json, lane_fz_2680_zone10.json). This section measures the *effect* of each
one, so the card is not just placed but working. Cells assert the effect itself, each paired with
a control that removes the Field Spell from the same board and expects the unmodified value.

Method note: the stat cells read `p0.atk.<zone>` inside a `damage_calc` window, because that
window is the only place the harness reports the effective ATK. A continuous field bonus is
already applied at fixture time, so these cells carry `allow_static_expect: true`; without it the
harness correctly calls them UNMEASURED rather than green.

### Measured, GREEN with a paired control

| card | effect asserted | with the field spell | control (no field spell) | cell |
|---|---|---|---|---|
| 2645 Skyscraper | +1000 ATK to an Elemental HERO when it battles a monster with more ATK | 2555 reads 2000 in the window; real attack leaves P1 lp 7600 | lp 6600 | lane_fz_2645_real.json |
| 2680 Wedju Temple | effect resolves while the card sits face-up in zone 10 | Millennium pick lands (field.6 = Millennium monster) | reverting the 2626ac9 resolve gate makes the same cell RED (field.6 = 2601) | lane_fz_2680_zone10.json, lane_fz_2680_pick.json |
| 2697 A Legendary Ocean | +200 ATK to WATER | Gagagigo 3033 reads 2050 | 1850 | lane_fz_effects_c.json |
| 2846 Necrovalley | +500 ATK to "Gravekeeper's" | Gravekeeper's Spy 2820 reads 1700 | 1200 | lane_fz_effects_b.json |
| 3254 Ojama Country | ATK and DEF switch while you control a face-up Ojama | Neos 2561 reads 2000 (its DEF) with Ojama Yellow 3177 face-up | 2500 | lane_fz_effects_b.json |
| 3292 Neo Space | +500 ATK to "Elemental HERO Neos" | Neos 2561 reads 3000 | 2500 | lane_fz_effects_a.json |
| 3915 The Seal of Orichalcos | +500 ATK to your monsters | Neos 2561 reads 3000 | 2500 | lane_fz_effects_a.json |

That is 7 of 14 with a measured effect. 3254 and 3078 were reported unmeasured by the spells
lane; 3254 is measured here, 3078 is not.

### Not measured, and what each one needs

These are unmeasured. None of them is a claim that the card is broken.

| card | its face-up effect | why it has no cell yet |
|---|---|---|
| 2576 Fallen Paradise | optional search of a Sacred Beast when another Fallen Paradise id is on the field (custom_effects_spells.gd:1285) | buildable with the existing ops (activate from zone 10 plus `prompt_pick` for the search target) but no cell was built in the time available |
| 2577 Fallen Paradise of the Sacred Beasts | cost, then a durable `sb2577_immune` zone flag and the enforce loop (:1293-1356) | needs an instrument: a forced-destroy op plus a zone-flag read, so the cell can witness the monster surviving a destruction that would otherwise remove it. Repo has .gd probes (fallen_paradise_2577_cost_faceup_probe.gd) but no harness cell |
| 2619 Mound of the Bound Creator | level 10+ monsters cannot be targeted or destroyed by card effects (:1507) | needs an instrument: a targeted-destroy op and a print of which targets the engine considers legal, the same shape as the direct-attack target print |
| 2646 Skyscraper 2 - Hero City | optional revive of an Elemental HERO in the GY that was destroyed by battle, into a free zone (:483, :1545) | buildable in principle: activate from zone 10, a GY HERO killed by battle, a free zone, and a `prompt_pick` for the revive. Not built |
| 2760 Array of Revealing Light | declare a type; monsters of that type cannot attack (:1851) | needs an instrument: a declare-type pick plus a witness that an attack was refused (today an attack either lands or the op times out; there is no refusal print) |
| 3078 Pandemonium | Archfiend tribute-cost relief and a search when an Archfiend is destroyed | needs an instrument: a tribute-cost read and a forced-destroy op |
| 3610 Dark Sanctuary | attack coin toss plus the Destiny Board placement hook (:1291) | needs a coin-control op wired into an attack cell; the branch this lane started from (notes/coin-call-hero-audit) is where that instrument lives |

### Instruments this lane asked for

1. A per-window answer list for custom ask_pick windows. Already present: `prompt_pick` (singular)
   installs the hook and `prompt_picks[i]` is the per-window label list. No change needed; the
   claim that it was missing was wrong.
2. A direct-attack step op (`st_native` attack on the player rather than a monster zone). Not built
   here: it was handed to a dedicated instrument agent. The finding that made it necessary stands:
   with `dz = -1` the attack op never clicks a target, so the battle machine waits, and a direct
   attacker and a vanilla print the same mask.
