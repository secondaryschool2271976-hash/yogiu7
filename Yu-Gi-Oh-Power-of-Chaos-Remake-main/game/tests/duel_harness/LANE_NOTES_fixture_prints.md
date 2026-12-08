# Lane notes: read the fixture's own print before calling anything red

Written 2026-12-08 after three reds in one day that were mine, not the product's.

## 1. deck_top's LAST element is the top of the deck

`deck_top: [[2904, 3018, 3047, 3053], []]` puts **3053** on top. The harness prints the result on
its own SETUP/state line: `deck_top [3047, 2904, 3018]` gives `decktop=3018`. So list row 0 is the
card on top of the deck, and the rows read from the top down.

I read the same four numbers as a mirror (row i -> entry n-1-i) and reported a product defect on
that basis. There is no inversion: `duel_list_window._pick` stores the row index, `f4073a0` keeps
it in 0xa11622, and `f4073b0`/`f4073f0` both address the entry as `0xa11624 + index*4`. The cell
went green the moment the expectation matched the deck's real order.

## 2. A red whose only complaint is an unconsumed pick is a wrong-key red

- On the `net_destroyed` route the pick is steered by the act's numeric `answer` (the list row),
  NOT by `pick_ids`. Declaring `pick_ids` there leaves them unconsumed, the automatic choice takes
  row 0, and the cell reads as a wrong-card red.
- `ojama_match.json`'s "banished Ojama King goes back to the Extra Deck" cell is red only because
  `PUMP GAP: 1 of 1 declared list_picks were never used (no list window opened for them)`. All six
  of its asserts pass. It is a picker-shape red, not a Deck-membership red, and no pump changes it.

Read the guard line before the assertion lines.

## 3. Headless is a different measurement when a pick is named

Headless never queues optional prompts; it runs the automatic option and stops the cell at setup
with:

    !! this scenario needs a prompt, but the display server is headless and optional prompts are
    never queued headless (the automatic option runs instead). Run it under: xvfb-run -a <godot> ...
    !! NO EXPECTATION REGISTERED: act kind 'activate' - no verdict: the scenario stopped at setup

Measured on the same board and seed, 3084 with seed 8: xvfb destroyed the declared 37, headless
destroyed 81. Same branch, same verdict, different monster. A cell that names a pick says `[xvfb]`
in its own name.

## 4. Fixture limits fail at setup, which reads like "nothing to report"

- An eight-monster side is rejected: `FIXTURE REJECTED` on zones 5-7, then `NOTHING RAN`. Monster
  zones are 0-4, so a level probe is five ids at most.
- `deck_top` must be `[[player0], [player1]]`; a flat list is rejected the same way.

## 5. Seeded rolls: two traps

- `reseed_custom_rand` re-srands `custom_rng` at every phase change, overwriting the harness
  `rng_seed`. Declare the phase and roll in that phase.
- The die sequence is not shared across cards: seed 8 opens the picker for 3084 and not for 2935,
  because the two roll after a different number of draws. Discover each card's seeds on its own
  board.

## 6. Readers that return nothing, and the row claim (measured 2026-12-08)

- **`p0.st.5` is a reader that does not exist.** S/T zones 5-9 print INSIDE the `field` dict, so
  `p0.field.5` is the reader. `p0.st.5` answers `<null>` and the cell goes red with the product
  looking broken. Cost one run on 2911; it is the third reader error in this lane and every one of
  them cost a run.
- **`pick_ids` cannot answer a destroyed-trigger pick.** `net_destroyed` has no candidate list, so a
  declared `pick_ids` there is a loud failure by design ("NET_DESTROYED pick unresolvable"), not a
  silent row 0. A card whose pick is a card id needs an `activate` act.
- **A zone picker that offers two or more candidates is a list window**, so `list_picks` answers it by
  ROW. `list_picks` rows are the weaker claim: the rows are zone-labelled ("Face-down monster 1"), so
  the cell proves the picker honours the row the player names, not that the row names the card the
  player meant. Say `WEAKER CLAIM (row, not card id)` in the cell name (2839, 2587).
- **`summon_hook` names no card.** It reads `p` and `z` and derives the id from the zone. Adding
  `act.card` makes the pre-flight read `loc='hand'` and reject the cell PF16.
- Field `c` codes: `0` face-up attack, `1` face-up defense (and a SET S/T), `11` face-down defense.
