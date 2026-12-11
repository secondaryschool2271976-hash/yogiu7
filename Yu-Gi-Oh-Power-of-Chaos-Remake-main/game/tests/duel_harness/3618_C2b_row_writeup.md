# 3618 Evil HERO Vicious Claws, clause 2 - cell C2b, written up as it stands (2026-12-11, end of session)

Repo state: tip b58de8d1 for docs; the cell work ran in a tree at e58d0a42 plus the uncommitted `vc_pred` fix.
No verdict. Zero green cells. This is a cell problem so far, not a card finding.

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

`answers` declared ON THE DESTROY STEP, two of them. Every shape that reached the window declared two answers
there; every shape that produced no summon declared none or one, or carried only `pick_ids`. Adding the board
print to the shapes that reach no window prints nothing, which is how that was established rather than assumed.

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

The single read that separates them: print the grave at the moment the target window is built. If the Blue-Eyes
is in the grave when the window opens it was restored; if it is not, the destroy had not landed yet.

That read has NOT been taken. The instrument was written and inserted immediately before `choose_zone_then`
(printing both fields zone by zone and the whole grave), it was run twice on shapes that reach no window, and it
printed nothing because the clause never got there. The shape that reaches the window is shape 2 above
(`answers: [1,1]` on the destroy step), and the read is one run away on that shape.

## The ordering candidate is confirmed in the code, and it is a general engine fact

`CustomDuelOps.destroy_zone` (custom_duel_ops.gd) calls the engine's destroy primitive at `duel.f54de00(p, z, 1, 1,
by_battle)` and only afterwards clears the zone state and records the send. The destroyed hooks - and therefore
3618's clause - are dispatched from INSIDE that primitive, which is why the window it builds still sees the
monster the destroy was aimed at sitting in its zone. Nothing restores it; it was never removed yet.

That is candidate 1, and it is a property of every `on_destroyed` hook, not of this card: a hook that reads the
field during a destroy sees the dying monster still in place. Any clause that picks a target at that moment is
picking from a board that includes the card that just died.

## And the apparent non-determinism was a code change, not the cell
An earlier version of this note recorded that the same file summoned in one run and not in the next, and called the
cell nondeterministic. That was wrong, and it was wrong in a way worth keeping: the runs differed because the
card-side file differed between them.
| Runs | Card-side file | Result |
|------|----------------|--------|
| 14 | `custom_effects_monsters_2.gd:4484`, 3618's `vc_pred` inside the Dark Fusion destroy route, with `and _idx != 0` added (`return zz < 10 and _idx != 0`) | no summon in any run; both assertions fail |
| 4 | the same line as the tip has it, `return zz < 10` | summon in every run; only the target assertion fails |
NOTE ON WHICH PREDICATE: 3618 has two. `vc_pred` at custom_effects_monsters_2.gd:4484 is the one the fix touched - `return zz < 10`. Its OTHER predicate, `_vclaws_pred()` at :583, is `return zz < 5 and idx != 0 and is_face_up(...) and name_matches(d, idx, "hero")` and already carries an `idx != 0` term; it is not the line in this table, and a reader who greps 3618 and lands on :583 has found the other one.
So the fix that was written to stop the clause offering an empty zone also stops the clause from summoning at all.
It does not merely lack a red behind it - it breaks the feature, and the bisect is what showed that. The lesson is
in INSTRUMENT_GAPS entry 25: bisect your own edits before calling a cell flaky.

## Per-dialog answer index, measured

On 3618's own optional-effect dialog, **0 is the decline and 1 is the accept**. Measured, and it contradicts the
README's note about another card's dialog where the activation is 0. Answer indices are per-dialog and do not
transfer between cards.

## Where it stands

No verdict. Four answer shapes refused, two RED, one GREEN control and one REFUSED control, two board-read runs
with no window reached, zero green cells. The clause's own monster is always a legal target (the card says "any
card on the field"), so a one-sided board is not available and a cell that made one would be testing a card it
had changed.

Next session, in order: run shape 2 with the board print, take the grave line, name the candidate. Only then a fix.
