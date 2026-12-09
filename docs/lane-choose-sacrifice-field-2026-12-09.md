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

- **MEASURED, and it does not witness the pick:** `tests/duel_harness/p2529_settrap_picker.json` (Compulsory
  Evacuation Device, a return-to-hand target = this lane) is **RED on this tree**: 2 of 4 cells rejected,
  `!! AUTO-ANSWERED PROMPT ... msg -1 literal 'Choose the target' - no declared answer was consumed for this
  window, so the ENGINE answered it`, and `expected p0.dlgseen == 2.0, got 1`. The cell was written against a
  harness that opened two dialogs; the current one opens one, so the cell is stale and **cannot be quoted as
  evidence that 2529's target is the player's**. It is the same class of defect the lane is hunting, in the
  instrument rather than the card, and it needs re-cutting before anyone cites it.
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

## 5. What the next run should do, in order

1. Re-cut `p2529_settrap_picker.json` against harness `3f29005b` (one declare window, `answers` + `list_picks`
   both declared - NOTES 11.10), then run it. That gives the lane its first honest CHOOSES cell for a field
   target, and it is one of the four cards the user's complaint is about.
2. Drive 2594 properly: place a Sacred Beast trap or use the fusion/`special_summon` act kind to get Uria onto
   the field, then activate the quick effect with two face-down S/Ts on the other side. `lane_choose_field_2594.json`
   is the cell waiting for that setup.
3. Then 2516 and 2779, each as a pair (two picks, two outcomes) plus a must-fail control that claims the
   automatic board.
4. 2919 Formation Union: same shape, with a Union monster in hand and two legal hosts.

## 6. Run line used here (measured)

```
xvfb-run -a /downloads/godotbin/Godot_v4.7.2-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy \
  --path <repo>/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game \
  res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data \
  --scenarios=res://tests/duel_harness/<file>.json --game=yugi
```

Godot `4.7.2.stable.official.ed1daf0bf`; data pack from the README MediaFire link, `common/bin/card_id.bin`
md5 `00129527721aa4f71e1d8e5e519029f9` (the pack the README pins); harness `md5=3f29005bb0963558b7c32c1699f9b813`,
15,614 lines. One cell ~10-14 s on this box (1 vCPU), so files run one at a time.
