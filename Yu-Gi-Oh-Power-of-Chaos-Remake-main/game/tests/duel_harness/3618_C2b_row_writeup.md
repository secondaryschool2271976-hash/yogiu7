# 3618 Evil HERO Vicious Claws, clause 2 - cell C2b: GREEN (measured 2026-12-11, 3 of 3)

VERDICT: the clause works. `bf_3618_c2b.json` runs GREEN three times on the tip: `asserted+2`, `failure_events+0`. It
Special Summons 3618 from the GY when a monster the player controls is destroyed, then destroys the opponent's monster.

THE CARRIER THAT WORKS, and it is a mixed one: the summon is answered by a BUTTON in the pump step (`answers: [1]`)
and the target by a LIST ROW at cell level (`list_picks: [1]`). Two button answers do not destroy anything - `[1,0]`
and `[1,1]` both summon and both leave the opponent's monster at 2000. One button plus one list row destroys it. A
button and a list row are not alternative carriers for one window; they answer different windows in the same
resolution.

THE WINDOW, printed where it is built: `CZT ROWS n=2 cancelable=true | p0 z0 id3618, p1 z0 id2000`. Two occupied rows,
the card just summoned and the opponent's monster. No empty zone is offered on this board.

WHAT WAS RETRACTED: the empty-zone predicate change (`zz < 10 and _idx != 0`) was written because the window was
believed to offer empty zones. It does not, on the board that reaches this window, and the clause destroys correctly
with the tip's predicate. The change is dropped, not held.

Everything below is the history of how the cell was found, kept because four of the five explanations in it were
wrong and the reasons are instructive.

## What the cell is trying to measure, in one sentence

That when a monster the player controls is destroyed while 3618 is in the GY, the clause Special Summons 3618
and then, because a Dark Fusion lister is in the GY, offers a target and destroys the card the player picks.

## Every shape tried, with the exact result

| # | Shape | Result |
|---|-------|--------|
| 1 | cell-level `answers: [1]`, `list_picks: [1]` | `CHOICE declare row=0 of 2 declared=[0.0]`; row spent on the wrong window, summon never happened, RED |
| 2 | `answers: [1,1]` on the destroy step | reached the window; row list read (see below); the destroy assertion failed, `expected p1.field.0 == 0.0, got 2000`, REFUSED |
| 3 | `answers: [1]` on the destroy step, `pick_ids: [2000]` | `PICK_ID row 0 for card 2000 ((original card)) of 3 option(s)`, `UNUSED DECLARATION`, `expected p1.field.0 == 0.0, got 2000`, REFUSED |
| 4 | `answers: [0]` on the destroy step, `pick_ids: [2000]` | `expected p0.field.any:3618 == true, got false` - no summon at all. So on THIS dialog 0 is the decline |
| 5 | `answers: [1]` alone, `list_picks: [2]` | `WINDOW ANSWERED AT CELL END ... 2 answer(s) and 0 pick(s) were consumed`, `1 of 1 declared list_picks were never used`, REFUSED |
| 6 | pinned board, `pick_ids: [2000]` on the list route, no answers on the step | no summon, `PICK_IDS UNUSED`, RED |

Controls, which are the only greens produced:

| Control | Result |
|---------|--------|
| destroy step alone, 3618 removed from the grave | GREEN, `asserted+1`, p0 z0 emptied |
| destroy step with `answers: [0]`, 3618 removed from the grave | REFUSED, `1 of 1 declared answers were never used` (the step opens no window of its own) |
| empty p0 field, nothing destroyed | RED, `expected p0.field.any:3618 == true, got false` |

## The window as it actually reads

Printed from inside the choice builder on the shape that reached it (shape 2):

```
CZT ROWS n=2 cancelable=true | 0: p0 z0 idx1918 Evil HERO Vicious Claws (yours) ATK 2500
                             || 1: p1 z0 idx817 Blue-Eyes White Dragon (opponent's) ATK 3000
```

Row 0 is the card the clause just summoned. Row 1 is the opponent's monster. The opponent's card IS offered.
Order in every run: the player's zones ascending, then the opponent's.

On a board where the player's own monster survived the destroy step the same window printed three rows -
`0: p0 z0 Blue-Eyes (yours), 1: p0 z1 Vicious Claws (yours), 2: p1 z0 Blue-Eyes (opponent's)` - so the count
depends on the board while the order does not.

## The one variable that separates the run that reached the window from the runs that did not

The answers have to be carried by a PUMP STEP after the destroy step, not declared on the destroy step itself:

    "act": {"kind": "p16_steps", "steps": [{"op": "destroy", "p": 0, "z": 0},
                                           {"op": "pump", "answers": [1, 0]}]}

Every shape that reached the window had that shape. Every shape that declared its answers on the destroy step,
or carried only `pick_ids`, produced no summon and reported the declaration unused.

## The instrumentation changed the outcome, because it did not compile

The same scenario summoned in some runs and not others all evening. Six explanations were written down and five
were withdrawn:

| Version | Claim | Why it was wrong |
|---------|-------|------------------|
| 1 | a print before the window stopped the window | a bare print in the same place summons 2 of 2 |
| 2 | the outcome varies between runs of an unchanged file | the file was not unchanged |
| 3 | the `vc_pred` fix broke the clause | the fix alone summons 2 of 2 |
| 4 | reading the grave pile stops the clause | every pile read tested is harmless |
| 5 | one `raw_id(duel, p, z)` call stops the clause | a three-argument `raw_id` is a PARSE ERROR - the call never ran |
| 6 | the file did not compile, so every effect in it did nothing | measured: 1 parse error, 22,006 follow-on errors, 242,316 log lines |

The engine said so once at the top of the log: `Parse Error: Too many arguments for "raw_id()" call. Expected at most
2 but received 3.` A clean run is 99 log lines with no parse errors. The matrix and the full history are in
INSTRUMENT_GAPS entry 25.

The harness now refuses a run whose effect scripts do not compile, naming the file and running zero cells, so this
cannot happen unnoticed again. The method lesson survives both versions: bisect the instrument before the feature,
and read the log's size before its verdict.

Consequence for the read: the print route cannot deliver the grave line on this cell, because the instrument
needed to read it is the thing that loses the window. The direct read needs a deferred print at the end of
resolution, or a value written to state and printed by the harness after the act.

Two instrument facts measured along the way, both worth more than the cell:

- `pick_ids` resolves to the FIRST option carrying the id, and the first option may be the player's own card.
  With two Blue-Eyes on the field `pick_ids [2000]` printed `PICK_ID row 0 for card 2000 of 3 option(s)` and row 0
  was the player's own monster. A destroy routed that way hits your own card and the cell can read as if it answered.
- A declared `answers` list answers a target window as a BUTTON, so a `list_picks` for the same window is never
  used (`2 answer(s) and 0 pick(s) were consumed`). The button carrier wins.

## The two candidates, both still open

1. **The clause resolves before the destroy lands.** Row 0 is a monster the destroy had not yet removed when the
   window was built. If so the problem is ordering, not the card.
2. **The clause restores the destroyed monster as part of its own resolution.** Row 0 is a monster that was
   destroyed and put back, and the question becomes why its own effect returns it.

The single read that separates them: the grave at the moment the target window is built. If the Blue-Eyes is in
the grave when the window opens it was restored; if it is not, the destroy had not landed yet.

That read has NOT been taken directly. The evidence in hand favours candidate 1: on the three-row run the window
itself printed `0: p0 z0 Blue-Eyes (yours)`, so the monster the destroy was aimed at was still in its zone at
window-build time, and the destroy step is proven to work by the green control. A monster still in its zone is
the destroy not having landed yet, not a monster that was destroyed and put back. Read from the board row rather
than the grave, so it is strong but not the direct read.

## The ordering candidate is confirmed in the code, and it is a general engine fact

`CustomDuelOps.destroy_zone` (custom_duel_ops.gd) calls the engine's destroy primitive at `duel.f54de00(p, z, 1, 1,
by_battle)` and only afterwards clears the zone state and records the send. The destroyed hooks - and therefore
3618's clause - are dispatched from INSIDE that primitive, which is why the window it builds still sees the
monster the destroy was aimed at sitting in its zone. Nothing restores it; it was never removed yet.

That is candidate 1, and it is a property of every `on_destroyed` hook, not of this card: a hook that reads the
field during a destroy sees the dying monster still in place. Any clause that picks a target at that moment is
picking from a board that includes the card that just died.

## Per-dialog answer index, measured

On 3618's own optional-effect dialog, **0 is the decline and 1 is the accept**. Measured, and it contradicts the
README's note about another card's dialog where the activation is 0. Answer indices are per-dialog and do not
transfer between cards.

## Where it stands (corrected 2026-12-11 evening)

No verdict. Four answer shapes refused, two RED, one GREEN control and one REFUSED control, two board-read runs
with no window reached, zero green cells. The clause's own monster is always a legal target (the card says "any
card on the field"), so a one-sided board is not available and a cell that made one would be testing a card it
had changed.

Next session, in order: run shape 2 with the board print, take the grave line, name the candidate. Only then a fix.
