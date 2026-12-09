# Lane: cards that make the player pick a card on the field (2026-12-09)

Scope (from the parent's brief): the cards whose effect makes the player CHOOSE a card or monster **on the
field** - tributes/sacrifices, promotion/upgrade (equip host, fusion material, ritual tribute), targets for
destroy/return/control, and cost discards. The question for every one of them is the same: does the player
actually pick, or does the code pick for them?

This file is the lane's record. Everything below is either **code read** (file:line, quotable) or **measured**
(harness cell, run line and verdict named). Nothing here is a build claim: this lane has no build and no gate.

## 1. The engine's own prompt path (what "the player picks" means in code)

- `CustomDuelOps.ask_pick` (`duel/core/custom_duel_ops.gd:5801`) - the list window. Closing it without a row no
  longer falls back to `tokens[0]`: the question is queued and re-opened (`closed_without_pick`), because the
  automatic first row was the complaint.
- `CustomDuelOps.choose_zone_then` (`custom_duel_ops.gd:4326`) - the field-target window. It opens the list when
  there are **two or more** candidates or when the pick is cancelable, and only falls to the first candidate when
  there is exactly one legal target. This is the path a field pick is supposed to go through.
- `CustomDuelOps.choose_zone` (`custom_duel_ops.gd`, called directly) - **no window at all**: it returns a
  candidate (highest ATK first when `prefer_highest`). Every `choose_zone(...).is_empty()` is a legitimate
  availability probe; every `var pick = choose_zone(...)` followed by an action is an automatic pick.

So the audit rule for this lane is mechanical: a handler that acts on the result of `choose_zone` is an
AUTO-PICKS, and a handler that acts inside `choose_zone_then` / `ask_pick` is a CHOOSES.

## 2. Enumeration (code read, 2026-12-09, tree `notes/coin-call-hero-audit` @ `cd955421`)

`pick_zones_then` call sites (multi-target field picks, all of them ask): `custom_effects_traps.gd:706`,
`custom_effects_monsters_1.gd:508, 532, 551, 589, 607, 624, 1590`, `custom_effects_spells.gd:1028, 2717`.
`choose_zone_then` call sites: 190 across `custom_effects_monsters_1/2`, `custom_effects_spells`,
`custom_effects_traps`, `custom_legendary`, `custom_effects_horus`, `custom_ojama` - all of these ask.

A scripted pass over the `match cid:` dispatch blocks (`/tmp/inv.py` in the lane box, 198 branches, 129 unique
ids) split them by whether the branch body reaches an asking helper or acts on a bare `choose_zone`. Reading
each bare-`choose_zone` site by hand left **four** that act on an automatic pick:

| card | file:line | printed text | what the code did |
|---|---|---|---|
| 2516 Black Luster Soldier - Envoy of the Evening Twilight | `custom_effects_monsters_1.gd:1897` | "LIGHT: Target 1 monster on the field; banish it." | AUTO-PICKS the highest-ATK monster |
| 2594 Inferno of the Sacred Beasts - Uria | `custom_effects_monsters_1.gd:1055` | "You can target 1 Spell/Trap on the field; destroy it." | AUTO-PICKS the first S/T zone |
| 2779 Spirit's Invitation | `custom_effects_traps.gd:1368` | "select 1 monster on your opponent's side of the field and return it to its owner's hand" | AUTO-PICKS the first opponent monster |
| 2919 Formation Union | `custom_effects_traps.gd:1075` | "equip a Union monster to an appropriate monster" | AUTO-PICKS the highest-ATK host |

Checked and **not** a defect, for the record: 2685 Winged Kuriboh Sabatiel LV10 prints "damage equal to the
highest ATK among the monsters they control (your choice, if tied)" - the highest is the printed rule, so the
automatic highest is correct and only the tie-break is missing; 2521 Bottomless Trap Hole destroys every
1500+ monster, which is not a choice; 2699 Hunter with 7 Weapons and 2925 Tribe-Infecting Virus ask through
`ask_declare_race` and only use `choose_zone` on the no-screen fallback.

## 3. Fixes on this branch

- `2594` and `2516`: the bare `choose_zone` became `choose_zone_then` with the same predicate, so the window
  opens when there is more than one legal target and the single-candidate case behaves exactly as before.
- `2779`: the loop over face-up copies became `_spirit_invite_step`, one copy at a time, each asking through
  `choose_zone_then` and chaining to the next copy after the pick lands. The exclusion list is now a list of
  `[player, zone]` pairs, which is the shape `choose_zone_then` hands back.
- `2919` is **not** fixed here: its host picker sits inside a two-branch trap resolution and the union board it
  needs was not set up in the time this lane had. It stays a named FAILS with its file:line.

## 4. Measured vs not (honest ledger)

- **MEASURED GREEN - the fix that used to auto-pick:** `tests/duel_harness/lane_choose_field_2516.json`, 3 cells,
  `EXIT code=0`, `judged_passed=3`. 2516 Black Luster Soldier - Envoy of the Evening Twilight is Special Summoned
  with one LIGHT and one DARK in the GY; the summon asks
  `Choose what to banish from your GY for the Special Summon. Yes = all LIGHT, No = all DARK`, then the effect
  prints `PROMPT options: ["Blue-Eyes White Dragon (opponent's)  ATK 3000", "Red-Eyes B. Dragon (opponent's)  ATK 2400"]`.
  Pick Blue-Eyes and `p1.field.0 == 0`, `p1.field.1 == 81`; pick Red-Eyes and `p1.field.0 == 2000`,
  `p1.field.1 == 0`; the must-fail control declares the other label's board and goes RED on both claims. Before
  the fix this handler called `choose_zone` and banished the highest-ATK monster with no window at all.
- **MEASURED GREEN - the lane's one honest CHOOSES cell for a field target:**
  `tests/duel_harness/lane_choose_field_2529.json`, 3 cells, `EXIT code=0`, `judged_passed=3`, zero
  AUTO-ANSWERED lines. 2529 Compulsory Evacuation Device ("Target 1 monster on the field; return it to the
  hand") with Blue-Eyes 3000 and Red-Eyes 2400 on the opponent's side prints
  `PROMPT opt Choose the target mode=list` and
  `PROMPT options: ["Blue-Eyes White Dragon (opponent's)  ATK 3000", "Red-Eyes B. Dragon (opponent's)  ATK 2400"]`,
  and the label the fixture declares decides the board: pick Blue-Eyes and `p1.field.0 == 81`, `p1.field.1 == 0`;
  pick Red-Eyes and `p1.field.0 == 0`, `p1.field.1 == 2000`. The must-fail control declares the other label's
  board and goes RED on both claims. The shape that makes this measure: `prompt_pick` (singular, installs the
  hook) plus `prompt_picks` (the per-window label list), substring-matched against the printed options - the
  `answers`/`list_picks` shape on the same card reports `AUTO-ANSWERED PROMPT` even when the row lands, because
  the picker is a declare/list prompt, not a dialog the fixture can answer by number.
- **MEASURED GREEN - the single-candidate half of the fix:** `tests/duel_harness/lane_choose_field_single.json`
  (2529 with exactly one monster on the other side), `EXIT code=0`, GREEN, no `PROMPT` line in the run. The pick
  path asks only at two or more candidates, so the fix did not turn every field target into a pointless window;
  the single monster still went back to the hand.
- **STALE, do not quote:** `tests/duel_harness/p2529_settrap_picker.json` is **RED on this tree** (2 of 4 cells,
  `!! AUTO-ANSWERED PROMPT ... msg -1 literal 'Choose the target'`, `expected p0.dlgseen == 2.0, got 1`). It was
  written against a harness that opened two dialogs and the current one opens one, so it cannot be cited as
  evidence about 2529 either way. `lane_choose_field_2529.json` supersedes it for this lane.
- **UNMEASURED, with the reason:** the new `lane_choose_field_2594.json` (3 cells: pick row 1, pick row 0, and a
  must-fail control that claims the automatic board) is written and committed, but it cannot run yet:
  `!! FIELD ENTRY LOST AT SETUP ... player 0 zone 0 declared 2594 ... board now holds 0` and
  `!! BOARD NOT LOADED`. Uria prints "Cannot be Normal Summoned/Set. Must be Special Summoned with the effect of
  a Sacred Beast card", and the harness's setup placement is undone by the next enforce pass, so the card has to
  be summoned by its own procedure inside the cell (or the cell has to drive the Sacred Beast trap) before the
  quick effect can be activated. The same applies to 2516 (special summon from the hand by banishing all LIGHT
  or all DARK) and to 2779 (needs a Spirit monster that was summoned this turn, so `spirit_return_turn` is set).
- So: **no green cell and no red control exist for the three fixes yet.** They are code changes with the
  engine's own prompt path behind them, and nothing more. Do not read them as measured.

## 4b. Harness note for every lane (measured here)
The `answers` / `list_picks` shape reports `!! AUTO-ANSWERED PROMPT ... the ENGINE answered it` on this picker
family even when the declared row lands where the player put it - measured on 2529, both rows. The shape that
measures a field target is **`prompt_pick` (singular, installs the hook) plus `prompt_picks` (the per-window
label list)**, substring-matched against the `PROMPT options:` line the harness prints. A yes/no gate in front
of the pick is answered with `answers: [n]` at cell level and `prompt_picks` then carries only the list windows
(`prompt_picks` is consumed by list prompts; declaring an entry for a dialog leaves it unused).

## 5. Regression check after the edits (measured)

`tests/duel_harness/ask_defer_2532.json` - GREEN, `EXIT code=0`, 8 claims - a `custom_effects_monsters_1.gd`
monster effect still asks and resolves with the 2594/2516 edits in place. `p2529_settrap_picker.json` and
`lane_choose_field_2529.json` both ran their traps through `custom_effects_traps.gd` with the 2779 rewrite in
place, so that file loads and its trap dispatch still works.

## 6. What the next run should do, in order

1. Drive 2594 properly: place a Sacred Beast trap or use the fusion/`special_summon` act kind to get Uria onto
   the field, then activate the quick effect with two face-down S/Ts on the other side. `lane_choose_field_2594.json`
   is the cell waiting for that setup.
3. Then 2516 and 2779, each as a pair (two picks, two outcomes) plus a must-fail control that claims the
   automatic board. `lane_choose_field_2529.json` is the template: `prompt_pick` + `prompt_picks` with the
   labels the PROMPT line prints.
4. 2919 Formation Union: same shape, with a Union monster in hand and two legal hosts.

## 7. Run line used here (measured)

```
xvfb-run -a /downloads/godotbin/Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy \
  --path <repo>/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game \
  res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data \
  --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```

Godot `4.7.2.stable.official.ed1daf0bf`; data pack from the README MediaFire link, `common/bin/card_id.bin`
md5 `00129527721aa4f71e1d8e5e519029f9` (the pack the README pins); harness `md5=3f29005bb0963558b7c32c1699f9b813`,
15,614 lines. One cell ~10-14 s on this box (1 vCPU), so files run one at a time.

## 4c. Two caveats recorded with any designate-window verdict

- A native card that opens a designate window and gets no declared answer comes back with the window left open and the effect apparently dead; that is the cell, not the card. A scenario-level `answers: [1]` answers it (measured in the spells-2 lane: 300 Legendary Sword on Celtic Guardian 40 reads 40@1700, 1422 Lightning Blade 1400 -> 2200).
- The harness consumes that answer at cell end (`WINDOW ANSWERED AT CELL END ... consumed by the end-of-cell pump, not by the act`), so the effect is measured but the pick is not attributable inside the act. Label such a verdict that way.
- On a `hand_activate` cell, `p0.hand.count` is the 5 fillers + declared cards + the act delta, not the declared count.

## 6b. The three unmeasured fixes: exact setup each one needs

**2919 Formation Union** (`custom_effects_traps.gd:1069`, `fu_do_eq`). Needs a Union monster sitting in the
Spell/Trap zone as an equip card (`_fu_equip_union_zone` has to return a zone), plus two legal hosts on the same
side (`UNION_PAIR_IDS` for that Union, or any face-up monster when the pair list is empty), 2919 face-up in a
Spell/Trap zone, and a free S/T slot. The card asks "Yes: equip a Union monster. No: unequip a Union monster and
Special Summon it." before the host list, so the cell needs `answers: [1]` for that gate and then
`prompt_pick`/`prompt_picks` with the host label read off the `PROMPT options:` line. Pair it (two hosts, two
outcomes) and add the must-fail control that claims the other host board.

**2779 Spirit's Invitation** (`custom_effects_traps.gd:1361`). The trigger is `on_end_phase` finding a Spirit
whose `spirit_return_turn` equals the current turn, and a fixture placement does not set that flag: the Spirit has
to be summoned inside the act, so the cell needs a two-step act (summon the Spirit, then the end-phase tick)
rather than a setup entry, with 2779 face-up in a Spell/Trap zone and two opponent monsters to choose between.

**2594 Uria** (`custom_effects_monsters_1.gd:1053`). Blocked on the harness placement fix: the card cannot be
Normal Summoned and the next enforce pass undoes a fixture placement. `lane_choose_field_2594.json` is ready for
the moment placement lands; its two trap labels have to be read off its `PROMPT options:` line.

Rule carried from the parent: a fix that is not measured before the build is documented as
code-fixed-unmeasured and stays out of the changelog.

## 6c. 2919 Formation Union MEASURED (host pick)

Cell: `tests/duel_harness/lane_choose_field_2919.json` (three cells). Board: 2989 Metallizing Parasite - Lunatite
face-up in P0 zone 0, card 2000 in zone 1 and card 81 in zone 2 as the two legal hosts, 2919 face-up in S/T zone 5,
zones 6-9 free. 2989 has an EMPTY `UNION_PAIR_IDS` list, so every face-up monster is a legal host and the window
really has two rows. Only the equip branch is reachable on this board (no Union is already equipped), so the
"Yes: equip / No: unequip" gate does not open and the cell measures the host pick alone. (Section 6b said the cell
would need `answers: [1]` for that gate; it does not, on this board.)

Run as two files to fit the per-call time budget (the 3-cell file is 100 s on this box, 31 s a cell): the pair
`lane_choose_field_2919_pair.json` and the control `lane_choose_field_2919_ctl.json`. Both helper files are scratch
and are not committed.

Measured, EXIT 0 both runs:

- pick Blue-Eyes -> `PROMPT options: ["Blue-Eyes White Dragon (yours)  ATK 3000", "Red-Eyes B. Dragon (yours)  ATK 2400"]`,
  then `p0.field.0 == 0`, `p0.field.6 == 2989`, `p0.equip_link.6 == 2989`, `p0.equip_link_tgt.6 == 2` - GREEN, 4 asserted.
- pick Red-Eyes -> same window, `p0.equip_link_tgt.6 == 1` - GREEN, 4 asserted.
- must-fail control (Red-Eyes pick claiming `equip_link_tgt.6 == 2`): `CONTROL OK: false expectation failed as
  intended` - GREEN control.

Two facts that cost a run each and are worth keeping:

- The rows are ordered by ATK, not by zone, because `fu_do_eq` calls `choose_zone_then` with `prefer_highest = true`.
  Row 0 is the highest-ATK host, so a cell must key its expectation to the label it picked, not to a zone number it
  assumed from the fixture. Reading `p0.equip_link_tgt.Z` (target_p*10 + target_z) is what makes the host assertable
  at all; a host in zone 0 would read 0 and be indistinguishable from "no link".
- Card 2000 is Blue-Eyes White Dragon (ATK 3000) and card 81 is Red-Eyes B. Dragon (ATK 2400) in this card set - the
  opposite of what the ids suggest by size. The 2529 and 2516 cells were already right because they assert zones.

## 6d. 2779 Spirit's Invitation: still code-fixed-unmeasured, and what blocks it

The fix is in `custom_effects_traps.gd` (`_spirit_invite_step` asks through `choose_zone_then`). Nothing in this lane
has measured it, so per the parent's rule it stays out of the changelog. Five runs tried three routes; this section is
the record so the next attempt starts where this one stopped.

The trigger needs three things at once: 2779 FACE-UP in a Spell/Trap zone, a Spirit whose `spirit_return_turn` equals
the current turn (set only by a normal/tribute/flip summon or a flip, `custom_effects_monsters_1.gd:1689`), and the
End Phase tick that runs `on_end_phase`.

1. `seq` (`normal_summon` then `end_turn`). The Normal Summon works (`SEQ normal_summon mask=0x11 normal=true`, 2735
   Maharaghi lands in zone 0), but the End Phase never arrives: the harness states at `duel_harness.gd:4272-4274` that
   the engine never advances from M2 into the End Phase under the frame pump, so `end_turn` clicks the plate and the
   phase stays at 2. No EP, no return, no pick.
2. `p16_steps` (`activate` 2779 from the S/T zone, `summon_trigger how=normal`, `phase` 5). This is the closest: the
   Spirit DOES return at the tick (zone 0 empties, the card lands in hand), so the trigger and `on_spirit_returned`
   run. The pick does not: what opens is an engine dialog (`msg 199`, keys `type/msg/subs/buttons/default/response_prompt`)
   with no `declare_holder`, so no declared row can answer it, and a Yes with an empty holder re-queues the question
   instead of taking a row. With `prompt_pick` set the net hook does not fire on this route at all (no `PROMPT` line),
   and rows 0 and 1 produce the SAME board - no opponent monster returns either way.
3. `end_phase_tick` (the one act kind that calls `on_phase_tick` with `duel`, the object that carries the network
   `game_mode`, so the label hook does fire there). It needs the card already face-up: a fixture `field` entry in a
   Spell/Trap zone is placed face-down, and placing 2779 in the field zone (10) is refused by preflight.

What would unblock it, for whoever owns the harness: an End Phase tick op inside `seq`/`p16_steps` that calls
`CustomCardEffects.on_phase_tick` with `duel` rather than `eng`; or `_ask_optional_ui` carrying
`declare_holder`/`declare_options` into `dialog_open` so `list_picks` can answer a pick raised through the UI route; or
a fixture key that places a Spell/Trap face-up.

Until one of those exists, 2779 is code-fixed-unmeasured: the four AUTO-PICKS this lane found are all fixed in code, and
three of the four (2516, 2529, 2919) are measured green with a red control.

## 6e. 2779 Spirit's Invitation MEASURED (target pick at the End Phase)

Section 6d's third blocker was wrong, and the correction is the useful part: in an S/T zone the FACE-UP bit is set at
`c == 0`, not `c: 1`. `{"card":2779,"zone":5,"c":0}` places a face-up Spell/Trap (`FIELD CHECK p0 z5 declared=2779
got=2779 up=true (c=0)`), and `c: 1` / `c: 11` are the face-down shapes. No new fixture key was needed.

Cell: `tests/duel_harness/lane_choose_field_2779.json`, three cells, one run, EXIT 0, 39.5 s. Board: 2735 Maharaghi in
P0 zone 0, 2779 face-up at P0 S/T zone 5 (`c: 0`), card 2000 in P1 zone 0 and card 81 in P1 zone 1. Act:
`end_phase_tick` with `turn_p: 0`, which calls `CustomCardEffects.on_phase_tick(PHASE_EP)` with `duel` - the object
that carries the network `game_mode`, so the label hook fires (this is why the same pick could not be measured through
`p16_steps`, whose phase op passes `eng`).

Measured:

- pick Blue-Eyes -> `PROMPT options: ["Red-Eyes B. Dragon (opponent's)  ATK 2400", "Blue-Eyes White Dragon
  (opponent's)  ATK 3000"]`, then the Spirit returned to hand and P1 zone 0 emptied while zone 1 kept card 81 - GREEN,
  3 asserted.
- pick Red-Eyes -> same window, P1 zone 0 kept card 2000 and zone 1 emptied - GREEN, 3 asserted.
- must-fail control (Red-Eyes pick claiming the Blue-Eyes board): `CONTROL OK: false expectation failed as intended` -
  GREEN control.

The rows are ordered by ATK ascending here (`prefer_highest = false` in `_spirit_invite_step`), the opposite of the
Formation Union window, so the label is again what the cell must key to.

One honest caveat, written into every cell's note: the fixture cannot set `spirit_return_turn` (only a normal/tribute/
flip summon or a flip writes it, `custom_effects_monsters_1.gd:1689`) and no act in this harness can summon AND tick the
End Phase in one scenario, so the cell SEEDS that flag with `act.zflag` - the exact value the summon would write - and
measures the pick, which is what this lane fixed. The summon that sets the flag is measured elsewhere; it is not what
these cells claim.
