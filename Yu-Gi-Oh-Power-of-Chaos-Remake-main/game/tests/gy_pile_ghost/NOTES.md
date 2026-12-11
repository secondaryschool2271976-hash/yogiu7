# gy_pile_ghost: what this cell measures, and what it cost to make it honest

The report (voice 44459994, screenshot 44457098, build Abdo.61, 2026-12-01): Tribute Summon
Gravekeeper's Chief, Special Summon a Gravekeeper's monster from the GY. The summon works and the GY
list is empty of it, but the GY pile still draws the summoned card's image, and the card looks hidden
then shown.

## Read this before quoting a number from here

This cell is NOT a reproduction of that revive on the tip, and one number in it is not a current
defect of his route.

- `special_summon_from_pile` has presented its "move" since c536332e (2026-11-27), and Abdo.61
  contains that commit. His revive DID present a move and still ghosted.
- Both halves he saw were fixed after his build and are in 1.4.1: b308b294 (the pile image
  self-heals after a revive) and 4d22b8e60 ("revive from a pile no longer re-hides the card its own
  move already placed", his "hidden then shown").
- So `gy_revive` measures 0 here, and the row needs a BUILD, not a fix.

What the cell does still measure is the silent-take shape: a take with f570790 that presents no
move, which is what the equip/relocation sites produce (take into a spell/trap zone with f5686e0,
presenting "cmd84" and "table_sync" instead of a move). Neither is a move, so `_move_claims()` does
not see one and the detach gate is kept for an object that will never land.

And the table_sync does not rescue it: `table.sync_from_memory` (`duel_card_table.gd:110`) skips
exactly the zones that need repairing - `:116 if expected.is_empty() and detached.has(key):
continue` and `:123 if inflight[p].has(loc): continue`. The sync walks past the zone it was built to
fix, and the object keeps drawing until the idle backstop. That is a mechanism reachable by a real
op with no broken mail anywhere.

## Run it

    godot --headless --path game res://tests/gy_pile_ghost/gy_pile_ghost.tscn

No engine data. The model is a DuelMem the cell writes; the presentation is the product's own
`DuelPresentation` driven by `advance()`. That is the point: the table cells, `take()`/`land()`,
`_follow_piles()` and the idle resync are the shipped code, not a copy. It renders nothing, so it
says nothing about pixels: it compares the two things the report is about, per frame.

## The pass rule

Two numbers per variant, and nothing is exempt:

- `pile_draws_missing`: frames where the GY pile cell has `count > 0` and its `top` is not the card
  the model holds there. That is the report's ghost, because `replay_viewer._redraw` draws the pile
  whenever `count > 0`, with `top` as the image.
- `zone_other_card`: frames where the destination zone draws a card the model does not hold there.
  A blank zone while an animation owns it is cosmetic and is counted separately (`zone_blank`).

## The variants, and why each one exists

- `gy_revive`: the events `CustomDuelOps.special_summon_from_pile` emits today - "move" (pile to
  zone) then "special" with `native_base_visible`. Measures 0.
- `gy_revive_no_move`: the same summon with only "special". The stream the code emitted before the
  "move" was added. Historical shape: the op presents a move today.
- `gy_revive_hidden`: "move" then "special" without `native_base_visible`. The zone object is then
  hidden for the whole effect: the report's "hidden then shown", fixed by 4d22b8e60.
- `deck_by_id`: `special_summon_by_id` (Apprentice Magician's replacement): "move" of the destroyed
  card to the GY, then "special" with `special_by_id` for the card that arrives in the same zone.
- `deck_by_id_late_move`: the order the report describes. The "special" comes first, so `special_by_id`
  places the replacement's zone object at the start of the effect and it is drawn from frame 0; the
  destroyed card's "move" is presented after it, and when that move starts it calls `table.take()` on
  zone 0, which cleared the slot by position with no check that the object there is the card it moves.
  The replacement lost its image for the length of the move: 10 frames, measured before the fix. FIXED:
  `take()` now takes the card the move claims and leaves a slot that holds a different card alone
  (returns nothing, so the handler flies the claimed card from its own fallback object). Measured after
  the fix: 0 frames, and the number is asserted at 0 so a regression fails this cell.
- `silent_take_stuck`: THE SILENT-TAKE SHAPE. No "move" (a take with f570790 that presents none, as
  the equip/relocation sites do) *and* an `inflight` entry planted on the GY pile that nothing
  clears. The two conditions together: the follower skips a pile that is inflight, so this is the
  only way the ghost can still happen on the code we ship. The fixture is a GY pile because that is
  where the ghost is visible; the number measures the mechanism, not an equip.
- `silent_take_stuck_idle`: the same over 200 frames, to see what repairs it.
- `equip_silent`: THE EQUIP SHAPE, in the op's own call order. `equip_from_monster_zone`
  (`custom_duel_ops.gd:4229`) does f570790 (the 0x78 take out of the monster zone), f5686e0 (into the
  spell/trap zone), then `link_equip` presents "cmd84" and `sync_visuals` presents "table_sync". No
  move is presented anywhere on that path, and the sync skips the zone the detach gated. Measured as
  `zone_ghost` (the monster zone drawing a card the model no longer holds), 200 frames.

## Measured on release/1.4.1 (f01ffee), 60 frames each

    gy_revive                  pile_draws_missing 0   zone_other_card 0   zone_blank 0   zone_hidden 0
    gy_revive_no_move          pile_draws_missing 0   zone_other_card 0   zone_blank 40  zone_hidden 0
    gy_revive_hidden           pile_draws_missing 0   zone_other_card 0   zone_blank 0   zone_hidden 41
    deck_by_id                 pile_draws_missing 0   zone_other_card 0   zone_blank 9   zone_hidden 0
    silent_take_stuck          pile_draws_missing 41  zone_other_card 0   zone_blank 40  zone_hidden 0
    silent_take_stuck_idle     pile_draws_missing 41  zone_other_card 0   zone_blank 40  zone_hidden 0
    equip_silent (200 fr)      pile_draws_missing 0   zone_ghost 0
    deck_by_id_late_move       zone_blank 0 (was 10 before the ownership fix, below)

So the pile cell is not the defect any more on his route, and no variant draws another card's face
in a zone. The two halves of the report are still reproducible by removing the two lines that fixed
them.

The last two rows are the interesting ones, and the 41 is the measured-before FOR THE SILENT-TAKE
SHAPE, not for his revive. Even with both preconditions planted, the ghost lasts 41 frames - the
length of the effect - and then stops: the run logs
`[diag] ctl vis pile inflight leak p0 loc14 cleared` at that frame. `_resync_idle_field()` clears a
pile `inflight` entry that is still set once the field is quiet, and the follower then repairs the
pile on the next frame. Its early returns mean it cannot run while an effect owns the zone, which is
why the ghost lives exactly as long as the effect and not one frame longer.

## The red arm

Revert these two and `gy_revive_no_move` goes from 0 to 60 frames of the ghost:

1. `duel_presentation.gd`, `_follow_piles()`: return immediately at the top.
2. `custom_duel_ops.gd`, `special_summon_from_pile`: drop the `_present(duel, "move", {...})` call.

Then:

    gy_revive_no_move   pile_draws_missing 60 first=0   final_pile[count=3 top=2503] model[count=2 top=2502]

The pile keeps the summoned card for every frame while the model has it in the zone - the report,
exactly. Restore both and it is 0 again.

The reason it takes both: the pile has three keepers. The "move" event's `take()` reads the new top
from memory; `_follow_piles()` re-reads GY and BANISH every frame; and `_resync_idle_field()` clears a
leaked pile `inflight` entry and re-reads the pile once the field is quiet. Any one of them keeps the
pile on the model, which is why the report needed the first two gone and why even the third alone
limits the damage to the length of the effect.

## The equip arm, and what it proves

`equip_silent` measures the one shape the survey found that presents no move at all, and on this tree
it is 0: the detach guard (98357c45) asks the move queue when a `field_detach` arrives, finds nothing
for that object, and clears the gated zone at the detach instead of leaving it to the resync.

Shown failable the same way, by disabling that guard (`if false and not _move_claims(...)`):

    equip_silent   zone_ghost 119 first=0   exit 1
    FAIL equip_silent zone_ghost=119 expected 0 (the detach guard covers the equip shape)

The 119 is the animation plus the 90-tick mismatch counter: without the guard the key stays, the sync
skips the zone, the detach key is only dropped once the field is quiet, and the repair then waits out
`_field_mismatch_ticks`. So the guard is what keeps this at 0, and the arm is what would notice if a
future change stopped covering the equip/relocation ops.

## The third instance: a move that clears a slot it no longer owns

`deck_by_id_late_move` is the Deck-Special-Summon ghost, and it is neither of the other two shapes.
No pile is involved and no detach is involved, so the detach guard cannot reach it.

The mechanism, at the lines: `special_summon_by_id` (`custom_duel_ops.gd:3969`) presents `special`
with `special_by_id`, and `_place_special` puts the replacement's object in the zone at the START of
the effect - that is the fix that made the card visible from frame 0. The destroyed card's move then
starts, and `duel_presentation.gd:1689` calls `table.take(_duel_ref, src[0], src[1], src[2])`; in
`duel_card_table.gd` `take()` the field branch is `field[p][z] = {}` - it clears the slot by
position, with no check that the object standing there is the card the move claims. So the move of
the destroyed card wipes the replacement that arrived after it, and the zone draws nothing until the
next sync re-places it. Measured window: 10 frames, the length of the move.

The order is the report's, not an op's. `special_summon_by_id`'s own call order is place, present,
sync - the destroyed card's move is presented by the destroy path, a different op - so this cell does
not claim the op emits this order. What it claims is that when the two land this way, which is what
the report describes (drawn, then loses its image when the destroyed card leaves), the image is lost
for the length of the move.

Measured effect of the ownership check, as an experiment only (not landed): with the move's `take()`
skipping the slot when it holds a different card, `deck_by_id_late_move` goes 10 -> 0, every other arm
is unchanged, and the cell exits 1 because the asserted number moved. That is the fix this row wants;
it is not in this commit.

## What this cell does NOT cover

- `link_equip` itself. `equip_silent` writes the event order the op emits (detach, cmd84, table_sync)
  but does not call the op, so a change to the op's order would not fail this cell.
- The "move" event reaching the presentation in the real scene (event collection, the adapter, the
  drain order). Here the events are enqueued directly, with the words `CustomDuelOps` uses.
- Pixels. A pile or zone that draws the right card in the wrong place is invisible to this cell.
- The deck and fusion piles. `_follow_piles()` deliberately covers only GY and BANISH: the deck's top
  and face also change by `cmd 0x20`/`pile_top`, which memory does not hold, so following memory
  every frame there would fight those animations.
- The "choppy" half of the report. That is frame pacing, not a table cell.
