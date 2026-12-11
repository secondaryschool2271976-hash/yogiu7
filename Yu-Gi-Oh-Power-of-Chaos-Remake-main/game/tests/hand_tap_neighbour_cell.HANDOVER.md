# Hand tap / neighbour cell - UNMEASURED handover

Status: **UNMEASURED**. Written in a box with no content pack, where a duel cannot boot
(`Paths.has_game("yugi")` false, `scene._duel` null after 900 frames). It has never been run.
It is a specification with code around it, not evidence.

## Run it

    godot --path game res://tests/hand_tap_neighbour_cell.tscn -- --data=/path/to/data --mobile-controls=true

## The claim, one claim

A press that drifts on a hand card is a tap, and a tap lands on the card that was PRESSED.

| arm | gesture on hand card B | must happen |
| --- | --- | --- |
| tap_0px | press, release | nothing moves, neighbour included |
| tap_2px | press, 2 px, release | nothing moves, neighbour included |
| band_20px | press, 20 px, release | nothing moves, neighbour included |
| drag_40px | press, 40 px, release | B leaves the hand, no other hand card does |

Every arm snapshots every hand card's id and rect and every occupied field zone before and after, and a
failure names the neighbour by id, because the player's complaint is that the card next to the pressed
one is the one that acts. The drag arm runs last on purpose: it empties a hand slot.

## The arm that decides everything

**band_20px must be RED at 890250e4 (the cell commit alone, before the fix) and green on the branch tip.**
Hashes move when the branch is rebuilt, so use the branch and the commit ORDER: red at the commit that
adds this cell, green at the tip of `fix/hand-tap-press-point`. That arm is the whole claim. If it
comes back green on the un-fixed tree, the cell is not measuring the defect, and nothing else in this
file matters - stop and say so rather than reporting a green.

## It cannot go green on an empty board

`!! HAND_TAP no duel` and exit 2 when the duel never boots; exit 3 when no mobile pointer is found
(pass `--mobile-controls=true`); exit 4 when fewer than three hand cards are dealt. Exit 0 only when
every arm holds. A missing duel is a refusal, never a pass.

## First-run triage, in this order

A first-run failure is not automatically the defect. Check these before reading any verdict:

1. `_field()` uses `CustomDuelOps.zone_id(_duel, p, z)`. That accessor name is taken from this tree's ops
   API and is NOT verified. If it errors, or if `field_before` prints empty while cards are on the field,
   fix the accessor first - an empty snapshot on both sides compares equal and would pass vacuously.
2. The pointer is found by duck-typing `has_method("_scroll_drag")` across the root's children. Exit 3
   means it was not found; that is a harness problem, not a red.
3. `_hit_cards` entry keys (`p`, `loc`, `id`, `rect`) are read from `replay_viewer.gd:838-846` in this
   tree. If `HAND_TAP hand=[]` prints while the hand is visibly full, that is where to look.
4. Only then: is band_20px red?

## Blast radius of the change this cell tests

The fix is in a shared pointer, not in the duel. A tap which drifted past 16 px on a surface with no
scroll under it now dispatches at the press point instead of the lift point, and that reaches the deck
editor and every other screen, not just the duel. The card list is unaffected: there the gesture is
classified at the press, any move past 16 px becomes a scroll that suppresses the tap, and under 16 px
both the old and the new code return the press point.

No deck-editor arm here on purpose: one cell, one claim, measured.
