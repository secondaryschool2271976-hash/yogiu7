# The fixture has to assert the state it thinks it built, 2026-12-12

Three instances in two days of one failure: a cell builds a board it did not build, reads a number that is
correct for the board it actually built, and the lane reports a defect that does not exist. In each case the
cell's own expect was satisfied - the fixture was not lying, it was answering a different question.

The rule: **assert the state the cell depends on, in the same cell, on both arms.** A position, a turn, a
coverage line - if the reading only means anything when the board is what the author pictured, the board goes
in the expect.

## 1. `c: 1` in a `field` declaration is Defence Position, and it nearly invented a defect

Building the 3188 damage arms, the "Attack Position" control was written as
`{"card": 3188, "zone": 0, "c": 1}` - the same shape the probe cells use - and it read 1000 damage instead of
2000. The conclusion on the table was "the halving ignores position", which is a defect claim.

The board was in Defence Position both times. `c` is the position and `c: 1` is Defence. The arms are now
`c: 0` and `c: 1` **and both assert `p0.atkpos.0`** (false for Defence, true for Attack), so a board that
drifts costs a red cell instead of a false finding. `hero_3188_defpos_damage.json`.

What made it convincing: the number was exactly what the hypothesis predicted. A wrong fixture that produces
the predicted number is indistinguishable from a real defect by inspection alone.

## 2. `next_turn` is not a turn, and it produced a defect that did not exist

A cell set a custom Trap on the CPU's side with the harness's own native set, then used the `next_turn` op and
read the board. The Trap never activated, so the report was "the CPU never activates a set custom Trap". The
comparison arm that killed it: the SAME shape with 2520 Book of Moon - a Quick-Play Spell that a different lane
had measured activating on the CPU's turn - was ALSO red.

The tell was in the board, not the claim: on that shape **nothing happened at all**. No set, no summon, no
action of any kind, on either arm. `next_turn` writes the turn byte and issues the turn-start command; its own
log line says it did not pass through a phase transition, and the CPU's AI never got a turn. The red was
measuring an empty turn.

The working shape is `turn_run` with `first: 1` and the engine's own frames, where the CPU demonstrably acts -
its setup board reads `P1 field={ 0: "2000@3400", 5: "3513", 6: "2521(fd)", 7: "2521(fd)" }`, i.e. it set
fillers, set the Trap, activated it and moved a stat.

Rule of thumb that would have caught it in one look: **if a cell's board does not change at all, suspect the
fixture before the engine.** A turn where the AI takes no action whatsoever is not a quiet turn, it is a turn
that did not run.

## 3. A census line that was printed, and read as absent

Recorded in `rig-notes/` from another lane, and the same shape: `PRE-FLIGHT WALK complete files=N cells=N`
prints only when the walk reaches its end, above the refusal. A lane read the last line of the log ("nothing
ran") as "the instrument is silent" and concluded the corpus had no coverage - while the census had reported
the coverage the whole time. A true statement about one step, read as a statement about the whole.

## What to do in a cell

- Assert the position (`pN.atkpos.N`), the face-up bit, the turn number, the phase - whatever the reading
  depends on - in the same expect, on every arm.
- Give the negative arm the same board as the positive one, differing in exactly the property under test.
- When a red appears, first ask what the board was, and print it. Two of the three cases above would have
  cost one log line each.
- A red whose number matches the hypothesis exactly is the most dangerous kind: check the fixture before
  writing it up.

## 4. An instrumented first line that does not fire can mean the fixture never got there

The 2713 Patrician run reported "the attack-interception is unreachable on the Core: `f5736f0` is never
dispatched, `attack_decision_ask` is never called". Instrumented at four places, all four silent, and the
dispatch print showed the battle phase going to `0x576e40` instead. The conclusion looked strong.

It was wrong, and the tell was in the same log: the battle byte sat at `f572340` **state 3**, the cursor-target
state, and never moved at 120 or at 400 frames. The harness `attack` op names the defender's zone with `dz`, and
that run did not set it - so the declaration never got past target selection, and every hook downstream of it
was silent because the attack had not happened yet. With `dz` set the same cell printed
`PAT_TRACE f5736f0 ... state=0` and `PAT_TRACE ask def_p=1 zones=[0, 1]`, and the real defect appeared in one
line: the ask answered synchronously and the hold was armed anyway.

The rule, and it is the same one as sections 1-3: **a silent instrument is evidence about the route, not about
the code.** Before concluding that a routine is unreachable, prove the route reached the point just upstream of
it - here, that the attack left target selection. Print the state byte, not just the hook.

Corollary, for this codebase specifically: `invoke_original` dispatches by NAME (`f%06x` of the state-table
address), so a static grep for callers proves nothing in either direction. The only usable evidence is an
instrumented line firing, plus the printed dispatch target.
