# The seeded stream: what rng_seed controls, and where it stops

Read this before writing a coin or dice cell, and before concluding that a card is broken because its roll does not follow
your seed.

## What works

`rng_seed` (duel_harness.gd:3542) builds an `MsvcRand`, seeds it, and stores it at `state["custom_rng"]`. `dice_roll` and
`coin_toss` read that stream through `custom_rand` when `duel.rng != null`, and `duel_base.gd:21` declares
`var rng := MsvcRand.new()`, so that property is never null and the `randi()` fallback is unreachable. A seeded cell
therefore names a known die or toss, and accept-either is not needed.

Proved in 866b5e4e, before any phase change:
- seed 1234 -> die 1 -> all opponent monsters destroyed;
- seed 13 -> die 4 -> exactly one opponent monster destroyed;
- seed 1 -> die 6 -> the controller's own monsters destroyed;
- the same seed repeats, three seeds move, xvfb and `--headless` agree cell by cell, and the MSVC LCG computed
  independently in Python (`state = state*214013 + 2531011; raw = (state >> 16) & 0x7fff; die = raw % 6 + 1`) predicts the
  same three branches.

## The qualifier: rng_seed does not survive a phase change

`reseed_custom_rand` (custom_duel_ops.gd:1686) re-seeds the same slot with `0x5eed1234 ^ (t*7919) ^ (ph*104729)` at every
phase change. That reseed is correct game behaviour - one stream for the whole duel would let a player count tosses - but
it overwrites the seed a cell set.

Measured after one real phase crossing (f17dd302, RESEED-1234 / RESEED-13):
- seed 1234 no longer gives die 1, and seed 13 no longer gives die 4;
- both land on the same board - Zorc destroys its own monsters, P0 at 0 LP, `gy=[3084, 2522]` - the die-6 branch;
- reproducible across runs.

So the die still rolls and is still deterministic. It just stops following the seed. **A seeded cell is only valid before
the first phase change.** For anything later: coin and dice cells past a phase boundary are not controllable on this
harness, because the only way to cross a boundary is a click driver whose landing point the engine decides.

## The phase step in `seq` (scaffold, with two known gaps)

`seq` accepts a step `{"op":"engine_standby", ...}`. It pumps the engine's own frames and clicks the phase icon the way the
flow blocks do (`ui_phase_hover` + `ui_mouse_click`); frames alone never leave M1 (`phases_seen=[]` over 900 iterations).

Gap 1, the stop condition does not fire. `until_phase` is checked against a poll taken every 200 idle frames, and that poll
can miss the Standby phase between two samples, so the pump runs to its frame budget and stops there. It lands
deterministically anyway (two runs: `phases_seen=[5, 2] end_phase=2 end_turn=4`, Wave-Motion Cannon's counter 3), which is
enough to compare two seeds and not enough to place a transition at a chosen phase. The fix is a finer poll or a
phase-change callback rather than a frame count.

Gap 2, the type-8 end-of-turn discard window raises a PUMP GAP even when `discard_pick` is declared on the scenario. The
message reads "type-8 discard window opened with no `discard_pick` declared; the engine picks the card, not the cell", and
a reader will conclude the cell forgot to declare one. It did not: the declaration is present and the gap still raises. This
is a guard firing when it should not, which is the opposite of the usual failure and therefore easy to miss.

## A separate result worth keeping

Per-phase effects are measurable today. Wave-Motion Cannon's counter only moves in its controller's Standby Phase, and it
moved 1 -> 3 across the phase step. A cell that does not care exactly how many turns pass can measure the per-phase class
now, by reading the landing point instead of assuming it.
