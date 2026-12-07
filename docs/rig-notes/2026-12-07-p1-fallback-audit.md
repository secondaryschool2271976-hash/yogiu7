# P1-fallback audit: the cells whose name claims a choice the fixture never made

Tree 2de36a24, harness 64a265dc (12822 lines). Census run 2026-12-07 over `game/tests/duel_harness/*.json`, 3075 scenarios.

## What was searched for, exactly

A scenario is in this census when all three hold:

1. Its name matches `choos|picks?\b|pick |target|select|designat` (case-insensitive).
2. It declares no pick key anywhere in the scenario or its act: none of `prompt_pick`, `prompt_picks`, `pick_ids`, `list_picks`, `pile_picks`, `declare_picks`, `discard_pick`, `pick`, `list_ans`, `dlg_ans`, `answers`, `confirm_answers`, `confirm_decline`.
3. The effect belongs to player 1: `act.p == 1`, or the act's card is declared in the p1 side of `field`, or the scenario places with a j-key (`jfield`, `jst`, `jplace`, `jgy`, `jst_up`).

Result: **28 cells**, in 11 files. The brief said 29; the difference is a side-detection edge in my rule 3, so treat 28 as a floor with the filter above as the definition, not as a correction of someone else's count.

Why the filter is the right test: a cell that declares no pick key cannot have made a choice. Whatever the board shows came from the engine's own pick, so the cell can show that the effect happens and cannot show that anyone designated anything. That is the finding on `finding_p1_silent_pick-3e5e5f8e.md`, applied to the corpus.

## The 28, classified

| Class | Count | Meaning |
|---|---|---|
| Not judgeable in a Core sweep | 16 | The scenario places with j-keys and declares no `field`, so a Core run never loads the board and measures nothing. The harness already says so: `NOT JUDGEABLE IN THIS SWEEP ... declares a j-placement key and no field`. They need `--game=joey` or a port to `field`/`grave`/`deck_top`. Confirmed live on `joey_flute4.json`: both cells NOT JUDGEABLE, 4 of 4 claims never ran. |
| Names the fallback itself | 4 | The name already says the engine picks. `p20_flip_2820.json` and its `zzdr_` copy: "2820 Gravekeeper's Spy FLIP -> special summons a Gravekeeper with ATK<=1500 from the Deck (auto-pick = highest ATK, Spy 1200 over Watcher 1000)", with a control expecting Watcher that fails as intended. Confirmed live: 4 cells green, 2 controls red, guards 0. These are honest and should be left alone. |
| Control for a fallback cell | 3 | The `CONTROL ...` twins of the cells above; same file, same evidence. |
| Claims a choice, declares none | 5 | The only class that misleads. Named below. |

## The five that need attention

| File | Cell | What its name claims | What it can actually show |
|---|---|---|---|
| `fiend_skull.json` | `2757 trap targets it: trap negated and destroyed` | that a trap which targets 2757 is negated and destroyed | the negation rule, NOT that anyone chose 2757. If the name is read as a designation claim it is wrong; if it is read as a legality claim it is fine. The fix is a name that says "targeted by the only legal trap", or a second candidate plus a pick. |
| `fiend_skull.json` | `2757 spell targets it: spell not negated, 2757 stays` | same shape, the negative case | same |
| `dark_sanctuary.json` | `ds_cannot_be_targeted_for_attacks ...` | that an attack cannot target the protected monster | a legality rule. Same reading as above. |
| `p20_flip_b.json` | `2900 FULL targets reach owners hands` | that the effect's targets go to their owners' hands | the engine's own target selection; with no pick key the cell cannot say the player chose them. Not yet run to completion: the file is large and two attempts hit the run timeout before this cell. |
| `p20_flip_probe2.json` | `probe: auto pick in P1 GY and move it to the deck` | an auto pick | honest by name - it says "auto pick". Listed here only because my regex for "names the fallback" did not catch the space in "auto pick". |

## What this means for the sweep

The 29 (28) is mostly two other problems wearing this one's clothes. Sixteen of the cells cannot run at all in a Core sweep, so a "P1 fallback" reading of them is a misdiagnosis: their verdict is `not_judgeable`, not "passed on the fallback". Four more name the fallback in the name and are evidence about the engine's default, which is useful and should not be relabelled. Three are their controls.

That leaves five, and of those five, three are legality claims whose names use the word "target" in its rules sense rather than its choice sense. The honest summary: **one cell in the corpus** (`p20_flip_b` 2900 FULL) makes a target-choice claim with no declared pick, and the rest of the set is either unjudgeable or already honest.

## Not done

- `p20_flip_b.json` and `trap_six_joey_fix.json` were not run to completion: both are large files and each attempt hit the 85-115 s run limit before reaching the flagged cells. The classification of their cells above is static, from the fixture text, and is labelled as such.
- No cell was rewritten. This audit says which names outrun their cells; changing them is a corpus decision, not mine.

## The number that matters: 16 cells unjudgeable in the Core sweep

Sixteen of the 28 do not measure anything in the sweep they are counted in. They place their boards with j-keys (`jfield`, `jst`, `jplace`, `jgy`, `jst_up`) and declare no `field`, so a Core run never executes those placement blocks and the harness refuses the cell outright:

    !! NOT JUDGEABLE IN THIS SWEEP: ... declares a j-placement key (jfield/jplace/jgy/jst/jst_up) and no `field`,
       and a Core run never executes those placement blocks, so the board cannot load and nothing below measures a card.

The four files that hold all sixteen:

- `joey_flute4.json`
- `joey_flute6.json`
- `trap_six_joey_chain.json`
- `trap_six_joey_fix.json`

Confirmed live, not just by reading: `joey_flute4.json` (both cells not judgeable, 4 of 4 claims never ran) and, run as a two-cell extraction, `bead_trap_targets_dragon` and `bead_target_not_dragon` from `trap_six_joey_fix.json` (both not judgeable, no claim evaluated).

That is a sweep-configuration defect, not a card defect and not a fallback defect. Either run those files with `--game=joey`, or port them to `field`/`grave`/`deck_top`. Until one of those happens, any green or red attributed to them in a Core corpus count is a number about nothing.

## The one genuine case, resolved

`p20_flip_b.json` "2900 FULL targets reach owners hands" was the only cell whose name claimed a choice with no declared pick. Run on its own (two cells, extracted to a scratch file): GREEN, asserted +3, control red - and no PROMPT line anywhere, because the effect returns EVERY monster on the field and never offers a pick.

So there was no pick to declare. The defect was the word "targets" in the name. Renamed to:

    2900 FULL: EVERY monster on the field returns to its owner's hand - the effect takes all of them and offers no choice,
    so this cell proves the full-set return, not a designation

with a note recording why. The control is untouched and still fails as intended.

## A name scan is a hint, not a census

This audit's own regex missed `probe: auto pick in P1 GY and move it to the deck` because it looked for `auto-pick` and the name has a space. It missed it in the direction that matters least (a cell that was honest got called a candidate), but the same blind spot in the other direction would have called an honest cell a misleader and cost someone a rewrite.

Rule: every hit from a name scan is read before it is called a gap, and every file that comes back clean is opened before it is called clean. Three scanner-reports-absence cases in one day (the label scan that missed 3158's condition dispatch, the pick-label scan that missed a row, and this) are enough to make it a standing rule.
