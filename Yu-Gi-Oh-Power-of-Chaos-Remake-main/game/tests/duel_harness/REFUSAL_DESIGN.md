# Refusal design: cells that cannot fail, refused instead of passed

## RUN FORM, BEFORE ANY NUMBER ON THIS PAGE

`--preflight=res://tests/duel_harness` MUST run under a display:

    xvfb-run -a godot --path game res://tests/duel_harness/duel_harness.tscn -- --preflight=res://tests/duel_harness

In `--headless` every prompt-bearing fixture is refused ("HEADLESS PROMPT CELL (file refused, nothing ran)"), the
run exits 2, and it exits BEFORE the PF25/PF21 headers print - so a headless preflight reports ZERO warnings and
looks clean. A green from a run that never ran is the exact class this lane exists to kill, so a preflight number
quoted without its display mode is not a number. Measured 2026-12-11 at harness md5 361faf50, 19,023 lines, tree
e81bc061: under xvfb the same corpus yields 314 W05 pairs / 120 files and 87 PF25 pairs / 58 files; headless yields
no header at all.

Status: design only, not built. Additive, off by default, one flag
(`--refuse-unanswerable`). Nothing in this page changes a verdict unless the flag is
passed. PF26 and PF27 are untouched. PF25 DOES exist in this tree now - it landed as commit 51eeeb737 ("harness:
PF25, a warning for the zone and pile keys PF21 cannot attribute") and prints its own header; the line that stood
here said it did not exist, which was true before that commit and false at this tip.

Instrument this page was written against: harness md5 33ebfc16b9450625255bc5cd84bf14ed (14,331 lines), tree
corpus-843 at 1f888068. THAT MD5 IS WITHDRAWN - it was a post-series state with no verified base, and it is kept
here as history, not as a quotable instrument. The current one at the time of this edit is md5 361faf50 /
19,023 lines at tree e81bc061.

## What a refusal may NOT do

This is the constraint the four rules below are written against, and it comes first.

1. **It may not turn a red into a green.** A refused cell is not a pass. It is a third
   verdict, printed in its own column and counted in its own total. The pass count, the
   fail count and the trailer's `holes`/`caught` arithmetic do not absorb it.
2. **It may not turn a green into a refusal without the delta being printed.** Any cell
   whose verdict changes under the flag is printed with its file, its cell name, the
   verdict it had without the flag, the refusal reason, and the rule that fired. A cell
   that was GREEN and is now refused is the loudest line in the report.
3. **It may not edit, rename, skip or delete a fixture.** Refusal is a verdict about a
   run. The corpus is not mutated to satisfy it.
4. **It may not refuse on a guess.** A refusal fires only on a mismatch that can be read
   off the cell's own declaration (plus the setup field it declares). No heuristic over
   names, notes or comments; no "probably meant to".
5. **It may not absorb a failed assert.** Refusal is decided before the cell's expects
   are read, or at the moment a question opens. A check that ran is still a check that
   ran; nothing that failed may become "refused" after the fact.
6. **It may not print a bare number.** Every refusal names the cell, the rule, the exact
   declaration it read, and what the harness did instead of what the cell declared.
7. **It may not run by default**, and may not be switched on from inside a fixture. One
   command-line flag, and without it the output is byte-identical to today's.

## The four rules

### R1. A zone-less act under `p16_steps`

A step that names a card and reaches a zone-reading op without declaring `zone` takes the
op's default: `chainlink` 0, `window` 0, `spell_counters` and `arm_st` 5,
`resolve_window` 11. If the
card's real zone is derivable from the declared field and differs from that default, the
step acts on a board the cell never described and the expects read the untouched board.

Fires when: a `p16_steps` step names a card, declares no `zone`, and the declared field
places that card in a different zone. It prints its derivation, not just its verdict: the
step index and card, the exact field entry that places the card (`field[p][k] =
{"card": N, "zone": Z}`), the default the op took, the zone the op actually read, and the
claim that was read against the untouched board. "Derivable" is the load-bearing word in
this rule, so the derivation is printed in full: a reader must be able to check the
refusal without reading the harness.

### R2. An answer given to the wrong question

The pump reads `answers`/`list_picks` as arrays and `dlg_ans`/`answer` as a dialog answer.
A cell that declares one channel while the run opens the other question never consumes
its answer: the engine answers itself and the expects describe the default's board. This
is the run-time half of the pre-flight type check at :503, which only catches a
non-array `answers`.

Fires when: a question opens during the cell and the declared answer channel is not the
one that question reads (dialog answer declared, target picker opened; list pick declared,
yes/no dialog opened). Prints: the question text, the channel the cell declared, the
channel the window reads, and the default that was taken.

### R3. An optional effect with no answer declared

An effect that may ask (`_ask_optional_ui`) with `auto_answer` left at 0 answers itself.
The cell declares no `answers`, no `list_picks`, no `needs_prompt` and no `record_only`,
and its expects describe the post-choice board.

Fires when: the card asks an optional question and the cell declares nothing that answers
it. Prints: the question, the automatic choice the engine made, and the expects that are
being read against it.

### R4. An answerable target picker with no pick declared

A target picker the harness can answer (`act.targets` carrying `expect`, or a picker the
pump reaches) whose cell declares no pick at all: the picker takes option 0 and the
target `expect` is read against a target nobody chose.

Fires when: a target picker opens with more than one option and the cell declares no pick.
Prints: the options, the one taken by default, and the target claim read against it.

## Control pairs: the flag is not trusted until its own mirror passes

Each rule ships with a pair of cells in the tree, one file each:

| rule | must-refuse cell | mirror cell (must stay GREEN, not refused) |
| --- | --- | --- |
| R1 | `p16_steps` step names a card the field places in zone 1, declares no `zone`, op defaults to 0 | same step with `zone: 1` declared |
| R2 | a target picker opens while the cell declares only a dialog answer | same cell declaring the pick the picker reads |
| R3 | an optional effect asks with `auto_answer` at 0 and the cell declares no answer | same cell declaring the answer |
| R4 | a multi-option target picker with no pick declared | same cell with the pick declared |

Acceptance, both ways on the same tree:

- without the flag: the mirror is GREEN, and the must-refuse cell keeps whatever verdict it
  has today (recorded, not assumed);
- with the flag: the must-refuse cell is REFUSED with its derivation, and the mirror is
  still GREEN and is not refused.

A rule whose mirror refuses is a rule that fires on the declaration rather than on the
mismatch, and it does not ship. Eight cells in all, added as new files, never edits to
existing fixtures.

## The delta report

The flag's output is a comparison, not a corpus total. For each cell whose verdict moved:

| from | to | required in the report |
| --- | --- | --- |
| GREEN | REFUSED | file, cell, rule, reason, the expects that had been passing on the default |
| RED | REFUSED | file, cell, rule, reason, and the assert that was failing |
| GREEN/RED | unchanged | counted only |

Four lines at the top: cells refused per rule, reds that became refusals, greens that
became refusals (printed in full, never truncated), and cells whose verdict did not move.
A run where the green-to-refusal list is empty and the refusal count is not is a run that
refused only cells that were already red, and must say so in those words.

Measurement plan: the same tree, the same invocation, census once without the flag and
once with it, and the two verdict tables diffed per cell name. Numbers carry the harness
md5, the line count and the invocation. Not built until the parent says so.
