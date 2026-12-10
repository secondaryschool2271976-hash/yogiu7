# gy_pile_ghost: what this cell measures, and what it cost to make it honest

The report (voice 44459994, screenshot 44457098, build Abdo.61): Tribute Summon Gravekeeper's Chief,
Special Summon a Gravekeeper's monster from the GY. The summon works and the GY list is empty of it,
but the GY pile still draws the summoned card's image, and the card looks hidden then shown.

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
  zone) then "special" with `native_base_visible`.
- `gy_revive_no_move`: the same summon with only "special". This is the stream the code emitted
  before the "move" was added, and it is also what any route produces that writes memory without
  presenting a move.
- `gy_revive_hidden`: "move" then "special" without `native_base_visible`. The zone object is then
  hidden for the whole effect: the report's "hidden then shown".
- `deck_by_id`: `special_summon_by_id` (Apprentice Magician's replacement): "move" of the destroyed
  card to the GY, then "special" with `special_by_id` for the card that arrives in the same zone.
- `gy_revive_no_move_stuck`: no "move" (a route that moves memory silently) *and* an `inflight` entry
  planted on the GY pile that nothing clears. The two conditions together: the follower skips a pile
  that is inflight, so this is the only way the ghost can still happen on the code we ship.
- `gy_revive_no_move_stuck_idle`: the same over 200 frames, to see what repairs it.

## Measured on release/1.4.1 (f01ffee), 60 frames each

    gy_revive                  pile_draws_missing 0   zone_other_card 0   zone_blank 0   zone_hidden 0
    gy_revive_no_move          pile_draws_missing 0   zone_other_card 0   zone_blank 40  zone_hidden 0
    gy_revive_hidden           pile_draws_missing 0   zone_other_card 0   zone_blank 0   zone_hidden 41
    deck_by_id                 pile_draws_missing 0   zone_other_card 0   zone_blank 9   zone_hidden 0
    gy_revive_no_move_stuck    pile_draws_missing 41  zone_other_card 0   zone_blank 40  zone_hidden 0
    ..._stuck_idle (200 fr)    pile_draws_missing 41  zone_other_card 0   zone_blank 40  zone_hidden 0

So the pile cell is not the defect any more, and no variant draws another card's face in a zone.
The two halves of the report are still reproducible by removing the two lines that fixed them.

The last two rows are the interesting ones. Even with both preconditions planted, the ghost lasts
41 frames - the length of the effect - and then stops: the run logs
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

## What this cell does NOT cover

- The "move" event reaching the presentation in the real scene (event collection, the adapter, the
  drain order). Here the events are enqueued directly, with the words `CustomDuelOps` uses.
- Pixels. A pile or zone that draws the right card in the wrong place is invisible to this cell.
- The deck and fusion piles. `_follow_piles()` deliberately covers only GY and BANISH: the deck's top
  and face also change by `cmd 0x20`/`pile_top`, which memory does not hold, so following memory
  every frame there would fight those animations.
- The "choppy" half of the report. That is frame pacing, not a table cell.
