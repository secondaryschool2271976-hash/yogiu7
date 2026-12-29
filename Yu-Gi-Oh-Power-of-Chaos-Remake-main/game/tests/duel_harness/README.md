
**A green cell is a statement about the engine, not about what a player sees.** Every cell in this corpus reads engine
memory through the harness. No cell draws a frame, and none measures pixels, animation, sound or anything that appears
on screen. A claim about presentation needs the rendering rig in `tests/summon_shot` or the real scene, never a cell.

**A GREEN STILL CANNOT TELL YOU THAT THE ORIGINAL TREE AND PACK AND ALL SELECTED PATHS AND CELLS WERE TESTED, THAT A
CONTROL FAILED FOR ITS INTENDED REASON, OR THAT THE TEST'S DECLARED ACTION AND ANSWER WERE WHAT REACHED THE ENGINE.**
That sentence is the acceptance review's, kept in its own words, and it is the standard this file is read against:
GREEN means the gate read its own log correctly and found no red in it, and nothing more. The gap it names is closed in
pieces - a frozen manifest with tree, driver and pack identity, per-path driver diagnostics, and a roster
reconciliation - and until each piece is in the code, a green from `corpus_gate.sh` may not be quoted as evidence that
the corpus was measured.

## Before you report a result: name the commit you measured on

**Driver stamp, measured 2026-12-14.** This file is stamped to `duel_harness.gd` md5
`707eea5c87933dc2c8d65b0284f5a55d`, 21,657 lines - the driver it ships with, which is the `main` tip `d10d5572`
driver (`519868af4de3d9a31b477901a9b81cce`, 21,628 lines) plus the 2026-12-14 audit patch.
Every line reference below was measured against that 21,657-line file, and is HISTORICAL as of 2026-12-16: the
driver at main tip 6531e95c is 6e71349561e3643fe033d859b8884ad1, 24,102 lines, so a duel_harness.gd:<line>
below names a line in the older cut and may land on unrelated code in the current one. Measured: the
:12103-12126 reference in rule 18 now points at the responder/rewind code, and the hand_activate op it
describes is at :13316-13375. Follow a line reference only after locating its exact text in the current file -
the text is the address, the number is the historical one. The same file at `origin/build-135` tip `ba3f02e0` is
`3f29005bb0963558b7c32c1699f9b813`, 15,614 lines. Two live refs 6,000 lines apart, so a note that says "the shipping
harness" without naming its ref cannot be read. The figure this file used to carry (076656a6 / 14,336 lines) matches
neither ref and is withdrawn.

**What a sweep's totals will say after this patch.** The pass total will FALL on the first sweep, by however many
cells declare `allow_static_expect` and have the no-delta guard skipped. Those cells are named one by one in the
`== RECORD (record-only, NOT A PASS)` list and the `== EXIT code=0` line now says how many there were. Nothing failed
and nothing got worse: cells that were counting as passes were never measured, and now they say so. To anyone reading
only the totals this looks exactly like a regression, which is why it is written down here.

**What this instrument still cannot see.** A comparison whose TWO sides are derived from the same possibly-wrong
lookup agrees with itself and calls it a pass - measured 2026-12-14 on `board_vs_state_cell.gd`'s CLEAN sweep, where
`_board_id` and `_table_id` both returned -1 for every spell/trap zone and `-1 == -1` passed on every run. A scan of
all 593 `.gd` files found exactly ONE comparison of that literal shape (`board_vs_state_cell.gd:953`). The same defect
one step removed - a variable assigned from one lookup, compared later against another call - cannot be scanned with
a regex: the attempt produced 6,374 hits, nearly all unrelated. That class needs per-function review of the roughly
40 helpers that return an index, and it is a different job from a grep.

**Two run traps, both hit on 2026-12-14.**
- `--scenarios=` is ONE flag with commas, and EVERY entry needs its full `res://` path:
  `--scenarios=res://tests/duel_harness/a.json,res://tests/duel_harness/b.json`. Repeating the flag
  (`--scenarios=a --scenarios=b`) runs only the LAST file and prints nothing about the others, so a sweep shrinks
  silently - and a BARE name does not resolve at all: the loader calls the first one ABSENT and refuses the ENTIRE
  batch (264 files, zero cells) with a log that reads like a crash rather than a refusal. A merged batch is ALL OR
  NOTHING, so chunk any run over more than a handful of files: one bad name costs the whole list and looks like a
  hang. Proven both ways on the same two files on 2026-12-14 (see RIG-NOTES 59).
- `--headless` refuses every fixture that contains a prompt cell (`HEADLESS PROMPT CELL ... FIXTURE REFUSED (nothing
  ran)`). A headless sweep therefore drops the whole prompt-bearing population without failing - a coverage hole,
  not a convenience. Prompt fixtures need `xvfb-run`.

A result is only shippable if the tree it was measured on is the tree the build contains. Three lanes in one morning
reported careful work measured one release behind the shipped tip - a launcher fix cut against 1.4.7's launcher.gd,
a run anchored on a branch whose `origin/main` stopped on 7 Dec, and a fix that looked unlanded because the branch
predated the commit that landed it. In every case the number was right and the address was wrong.

Run `game/tools/lane_base_gate.py` before you call anything shippable, and quote its `BASE` and `VERDICT` lines:

```
python3 game/tools/lane_base_gate.py --base <the commit you measured on> \
    --paths <every file the result depends on, comma separated>
```

One limit, found by the field-art lane the first day it was used: a path that exists in neither the base nor the tip
reports `DIFFERS (absent -> absent)`, because two empty blob ids compare equal only by accident of the lookup. So the
gate covers files that already exist; a NEW file is not gated by it. For new files the evidence is the apply-check
itself plus a `cmp` against the tree the measurement was made on - say which one you used.

One trap, measured 2026-12-11 on the pick-census lane: `--paths` is relative to the **git root**, not to `game/`. The two forms do not differ by formatting, they differ by a verdict:

    # WRONG: game-relative - reads as a real difference for a file that is identical
    python3 tools/lane_base_gate.py --base b271dfbf --tip origin/tmp-1.4.9-test \
        --paths "game/tests/duel_harness/hero_inert8.json"
    FILE     game/tests/duel_harness/hero_inert8.json  DIFFERS (absent -> absent)
    VERDICT  MEASURED ON A TREE THE BUILD DOES NOT CONTAIN

    # RIGHT: git-root-relative
    python3 game/tools/lane_base_gate.py --base b271dfbf --tip origin/tmp-1.4.9-test \
        --paths "Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/hero_inert8.json"
    FILE     Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/hero_inert8.json  IDENTICAL
    VERDICT  MEASURED ON THE RELEASE TREE

A wrong path gives a wrong answer rather than an error, which is the worst kind: nothing in the output says the path was the problem, and it reads exactly like the new-file case above. Two more facts before quoting a verdict: the default tip is `origin/tmp-1.4.8-test`, so a base that is fine reads NOT-ANCESTOR without `--tip origin/tmp-1.4.9-test`; and passing the tip as its own base reads ANCESTOR / all IDENTICAL / MEASURED ON THE RELEASE TREE, which is true and says less than it looks - the FILE lines are the part that carries weight.

It asks both questions that matter. Is the base an ancestor of `origin/tmp-1.4.8-test`? And is every file you name
identical at the tip? Ancestry alone is not enough: the 1.4.7 release commit is a legitimate ancestor of the 1.4.8
tip, and a lane anchored there still measured a `launcher.gd` 128 lines shorter than the one that ships. The gate
prints `VERDICT MEASURED ON A TREE THE BUILD DOES NOT CONTAIN` and exits 1 in exactly that case.

## THE SEVEN RULES A GREEN IS JUDGED BY (2026-12-11)

Read these before you write your first cell. They are requirements, not practice: a report that breaks one of them is
not a report, and a lane that breaks one has not measured anything.

**1. A GREEN WITHOUT A MUST-FAIL CONTROL IS NOT A GREEN.** For every cell you lean on, write the same cell with the
thing under test removed and run it: it must go RED. A control that passes is not a control, it is a second green, and
it proves only that the instrument can say the same thing twice. Remove the thing the card does (the effect, the
search, the destroy, the flag); if you cannot say in one line what you removed, you have not written a control. Two
shapes count, and only these two: `expect_fail: true` on a scenario whose own expect fails once the subject is gone,
and `role: "control"` on a cell that must fail. A `mutant` / `allow_static_expect` pair counts only when the twin went
RED in the same run; the harness checks that and refuses the green without it.
Why this is a rule: five cells shipped as five greens on one box and three of them failed on another, every failure in
the CONTROL. The control had never established its premise, so the five greens were five cells that had never been
tested.

**A red is not a control unless it is declared as one.** The same rule seen from the other side. A static claim (a cell
whose every expect already held before the act) is only a measurement when `allow_static_expect` is declared AND
`static_expect_mutant` names a twin cell in the same file that declared BOTH `expect_fail: true` and `mutant: true` and
whose own checks failed under the mutation (`duel_harness.gd:4354-4365`, the write at `:4365`; the `:3023-3029` this line used to cite is now a blank line - the block moved when `_apply_mutant` grew its 2026-12-11 comment). A cell that merely goes RED is not
registered as a twin, so a correct static cell stays UNMEASURED however right it is, and the harness says so by name:
"no mutant, no green".

**2. NEVER REPORT A NUMBER WITHOUT ITS BASE.** Every number carries, on the same line as the number: the tree sha it
was measured at, the md5 of the instrument that produced it, and that file's line count. A number without them is not
comparable with anything, cannot be re-run, and is withdrawn rather than quoted. Two proof sets stopped reproducing
within a day of being written; the md5 on the line is what let the next reader tell.
The rule covers the instrument's own identity too: a line here that names a reader range, an md5 and a line count is
true of one tree and goes stale on the next patch, so re-read the range instead of trusting the line.

**3. A CELL THAT ONLY WORKS ON ONE BOX IS NOT EVIDENCE.** A green is a claim about the engine, and the engine is the
same on both boxes; the instrument is not. When a cell is green on one box and red on the other, the difference is a
property of the instrument until proven otherwise: the pack, the Godot build, the display, the fonts, the timing. Run
the cell on the second box before you quote it, and when you cannot, name the box in the same line as the verdict.

**4. TICK FOR ANY POST-SUMMON CLAIM.** A `core_hand_action` cell that asserts anything after the summon sets
`tick_after`, and says so in its header. The engine queues a "when this card is Normal Summoned" trigger with
`CustomDuelOps.after_queue`, and that queue is drained only by the phase tick, so at the act's return the window is
still closed: the cell measures a window that has not opened and calls the card broken. 158 cells run
`core_hand_action` and exactly one sets `tick_after` today; `zz_probe_tick_after.json` is the one-board pair that shows
the difference (same board, `tick_after` false then true, the pick lands only in the second).

**5. DECLARE AN ANSWER FOR EVERY WINDOW AN ACT OPENS.** The engine answers the windows a cell does not declare, and the
cell is then refused R-AA, because the choice it measures was not a player's. A window answered by the engine is not a
measurement of the card; it is a measurement of the default.

A window that opens with NO declaration is answered by the engine and the cell is refused R-AA
(`declared answers=0, consumed dlg=1 list=0 :: the dlg window was answered by the ENGINE, so the choice this cell
measures is not a player's`) - whatever colour it earned and whatever `hot_seat` says, because the guard counts
declared answers and not seats. `_note_prompt` (duel_harness.gd:12570 at md5 361faf50, 19,023 lines) has exactly one
early return, `allow_open_prompt`; `hot_seat` (:4626) changes which windows the chooser helpers open and never the
accusation. The corpus lane counted 536 refusals of this shape across 67 saved logs, 411 of them from one probe sweep;
that count is theirs and is not re-measured here, but the shape is a habit rather than a run of accidents.

A declared answer that lands on a DIFFERENT window is a second, separately charged case, not the same one wearing a
different name: `!! ANSWER SPENT ON ANOTHER WINDOW` (duel_harness.gd:12668 at that md5), charged by name in
`_resolve_accusations` and then refused R-AA as well. "Nobody declared an answer" and "the wrong window was answered"
do not share a repair - the first needs a declaration, the second needs the declaration moved to the window it answers.

WHAT A LANE CAN ACTUALLY SEE OF THE DIFFERENCE, measured on this tree: only the `!!` line. Both cases end on the same
R-AA refusal string; the `== CELL` line (:4573) carries `refused_dropped` and no wrong-window count, and the census
line (:3638) has no field for it either. `_wrong_window_charged` (:286) is incremented and never printed - the comment
beside it still says "print-only so far" from before the case was charged. Measured on `zz_anki_3248_direct.json` at
that md5: its claim cell prints both the `!!` line and the R-AA refusal, and its own control cell in the same file is
refused R-AA with the identical string and no `!!` line. Their verdict lines differ only as `refused_dropped+1` against
`refused_dropped+0`, which every other refused cell also produces. So a lane reading the verdict line or the census
cannot tell the two apart, and one repairing an R-AA refusal should grep `ANSWER SPENT ON ANOTHER WINDOW` first: if
that line is there, the declaration exists and is aimed at the wrong window, and adding another answer fixes nothing.

**The same shape, one key over: `act.z` on a hand activation.** The generic activate path reads `act.z` and
defaults it to -1 (`duel_harness.gd:9738-9739`), while the engine hands a hand card its HAND SLOT. A cell that claims
a hand card IS or IS NOT offered and does not declare `z` is therefore measuring the default rather than the card.
Declare `z` as the card's index in that player's hand. And a declaration that names the default is not a
declaration: `z = -1`, like `discard_pick: 0`, is indistinguishable from saying nothing. A census of the corpus on
28 Dec 2026 found 312 cells claiming an offer or a refusal for a hand card, one written with `z = -1`, two with the
real slot and 309 with no `z` at all; the 18 of those whose gate reads `z` now declare it, and not one verdict moved,
which is what a default usually costs - nothing, until the one card where it is the whole answer.

**6. ANSWER A CUSTOM LIST WINDOW BY ROW, NEVER BY CARD ID.** Use `declare_picks` / `list_picks` for a list window.
`pick_ids` addresses a pile view, and against a list window it is a silent no-op: it is credited as a declared answer
and applies nothing, so the window stays open and the cell's claim about it is empty. 2702 Marauding Captain is the
measured instance.

**7. A PATCH THAT APPLIES CLEAN IS NOT A PATCH THAT PARSES.** Applying proves the context matched; only the parser
proves the file still loads. The ship lane proved it by applying a one-line change whose comment had lost its leading
`#`: it applied cleanly and the file would not load.
Three gates, and no one of them implies the others:
- AN APPLY IS PROVEN BY A NON-EMPTY `git diff --stat`, never by an exit code. The ship lane applied a patch, got exit 0
  and the word "applied", and nothing changed: the paths carried no wrapper prefix and git silently skipped the file.
- AND A PATCH THAT ONLY ADDS A FILE IS PROVEN BY `git status --porcelain`, because `git diff --stat` does not count an
  untracked file: a new-file patch shows an EMPTY diff and looks exactly like that silent skip. Both halves are the same
  lesson - read the tree, not the tool's opinion of the tree.
- A PARSE IS PROVEN BY A PROJECT BOOT THAT LOADS AUTOLOADS, not `--check-only`: a single-script load cannot resolve
  autoload identifiers and reports noise that is not a defect. On a fresh checkout the boot needs an import pass first
  (`--headless --path game --import`), or every class_name global reads unresolved.
  A COLD TREE IS NOT A BROKEN CELL: in a fresh worktree the first run pays the whole Godot import (about 25s here, and
  the boot prints nothing about the cell while it does), so a lane that waits 90s for a CELL line and sees none has a
  cold tree, not a broken cell. Warm the tree once, then run.
- A CONTROL IS PROVEN BY A MUTANT THAT WENT RED, because a compile that has never failed is not evidence that it can.
Paste the command and its result on the same line as the number.

## p16_steps DOES chain a second activation, and that is how a two-card cell is written (2026-12-12)

Measured while building the Fusion Recovery (3931) fixture: `p16_steps` runs its steps in order and a second step whose
op is `activate` runs the second card, so "activate a Fusion card, then activate the card under test on the GY the fusion
left behind" is one cell and one act. `STEP can <id> = true/false` is printed per step, so a card whose predicate refuses
is visible by name. `st_native` is NOT the route for that shape: its own step set drives the engine's native S/T menu
(action 3 on an S/T zone) and has no op that activates a CUSTOM card from the hand, so a cell that needs one native
activation and one custom activation cannot be written as one st_native act.

WHAT THIS DOES NOT BUY: the second activation's own pile windows are answered from the scenario's `pile_picks` list, and
a window the engine answers because only one candidate existed consumes no declared pick. A cell that declares one pick
per window it EXPECTS therefore refuses R-DU when a one-candidate window answers itself - measured on the 3931 cell, which
declared 2 and consumed 1. Declare only the windows that really open, and read `decl_unused` before believing the board.

## `st_activate` CLICKS A CARD THAT IS ALREADY ON THE BOARD, so a SET Trap can be activated (2026-12-16)

Until this key existed the rig could not drive a second click stage on a card that was already on the board: the click
drive hovers the card named in `card`, looked up in the HAND, and `phase2` re-reads the hand again. A Trap that must be
SET first and activated later therefore could not be activated from the board at all - the one state the online
Spell/Trap row needed, and the reason a set Trap stayed unresolved through four different drives.

    "st_activate": {"at": 60, "zone": 0, "clicks": 4, "click_mask": 8, "targets": [{"p": 1, "loc": 5, "i": 0, "z": 5}]}

It hovers A's Spell/Trap zone (`loc` 5, `i` = the zone index), re-arms the click budget, and sets `targets` for the
target-selection window exactly as `phase2` does. Test-only: it reads the scenario and changes nothing in the engine.
It closes a CAPABILITY gap, not a defect - the engine's own activation of a base Trap still has no route here (see the
named gap below), so a cell that uses this can prove what the pointer does and not what a base card's resolution does.

TWO THINGS THAT COST AN AFTERNOON EACH, both measured on the same row:

- A set S/T placed BEFORE the engine's opening pass is flipped FACE-UP by that pass. The fixture's `c` flag is honoured
  only for entries placed after the opening (the harness prints `SET/TRAP ENTRIES PLACED AFTER THE OPENING: N entry(ies)
  in zones 5-9 (c honoured...)`), and command 0xf4 is where the flag lives: zones 0-4 are monster (position `c % 10`,
  face down if `c >= 10`), zones 5-10 are Spell/Trap and are face down when `c != 0` (duel_port_a.gd:334-349). A cell
  that places a set Trap before the opening measures a face-up card and will not say so.
- `f541a90(p, loc, i)` returns the RAW id (332 for 1094 Dust Tornado), not the internal id. The state printer maps it
  through `cards.id_of`, so a hover value compared against the internal id looks like the hover is on the wrong card
  when it is exactly right. Compare raw to raw, or map first.

## A DECLARE PICKER IS ANSWERED WITH `list_picks`, AND `allow_open_prompt` MAKES ANY ANSWER UNCREDITABLE (2026-12-11)

Two halves of one rule, because a lane that fixes only the first spends a second round on the second. That is what
happened: the key was changed, the cell stayed red with the same two lines, and the flag was the other half.

**Half one: a declare picker takes `list_picks`, not `answers`.** The run prints `LIVE_CHOICE declare picker: row N ->
value V` when one opens; that line, not the fixture, is how you know which window you are looking at. A cell that
declared `answers` against a declare picker charges `ANSWERS CREDIT WITH NO WINDOW` and `ANSWERS UNACCOUNTED` while its
after-state shows the effect working, so the failure reads like a product defect. Measured on 3222 Aqua Neos: the same
board with `list_picks` is GREEN with three assertions, and the only difference between the two cells is the key. 3268
and 3203's window shape are the same case, and in all three the card was fine and the cell was wrong.

**Half two: `allow_open_prompt: true` makes the cell uncreditable whichever key it uses.** The flag says "no window is
expected here", so the pick is credited (`PUMP ANSWERS declare=row1->1`) while the harness reports `windows=0`, and the
cell charges the same two lines as half one. Measured on `hero_lane3545_ignition`'s 3222 cell: changing the key alone
left it red with both failures; removing the flag as well turned it green; adding the flag to a known-green cell turned
that cell red with exactly those two lines, and removing it turned it green again. That is not a correlation, it is the
flag.

WHY IT IS EASY TO GET WRONG, and why the two halves are one entry: `answers` is the right key for the ordinary prompt,
so it is what everyone reaches for first, and the declare picker's own key name - `list_picks` - appears nowhere in
either failure line. A lane that sees the pair and fixes only the key will be back with the same two lines and no new
information.

## HOW TO READ AN R-AA REFUSAL: the counts are declarations, the window is the evidence (2026-12-11)

    == REFUSED [R-AA] <cell> :: declared answers=0, consumed dlg=0 list=0 :: the dlg window (dlg:msg=229/type=3) was
       answered by the ENGINE, so the choice this cell measures is not a player's; windows this cell opened=1

The three counts are DECLARATION counts. A cell that declared nothing reads `0/0/0` on every such refusal, so the counts
alone can never tell you whether a window really opened - that is not evidence the guard fired on nothing, and two lanes
read it that way tonight. The window is named in the same line, and the evidence is the `!! AUTO-ANSWERED PROMPT ...
(dlg): msg N literal '...'` line above it: `_accuse_pending` is appended only when a window actually opens
(`duel_harness.gd:12595`).
THE RULE, in one line: a REFUSED [R-AA] WITH an `!! AUTO-ANSWERED PROMPT` above it is a real refusal of a cell that
declared nothing for a window that opened - fix the declaration; a REFUSED [R-AA] with NO `!!` line above it is the guard
over-firing and is a defect to report, not a cell to repair.

## ATTACK-WINDOW ANSWERS LIVE AT SCENARIO LEVEL, not on the step (2026-12-11)

`script_attack_windows: true` on an `attack` / `p_attack` / `bp_attack` step makes the op consume THIS CELL's declared
answers and picks while the native attack runs - and it reads them from the SCENARIO, not from the step:
`_script_attack_window` (duel_harness.gd:16539) does `sc.get("answers", [])` consumed in order by `_ans_used`, and
`sc.get("list_picks", [])` for a list window. A step-level `answers` key is invisible to it. When the list runs out the
op raises the pump gap `native attack opened an undeclared dialog dlg:msg=N/type=T`, which names the window and not the
fix.
SO: `{"answers": [0], ...}` at the top of the cell, `{"op": "attack", "z": 0, "dz": 0, "script_attack_windows": true}`
in the step, and one entry per window the attack will meet, in the order it meets them - the main-phase menu (msg 229,
option 0 = enter the Battle Phase) first. Measured: two attacks in one cell, `attack` then `bp_attack`, both with the
opt-in, on a scenario-level `answers: [0]`, reads GREEN with both defender zones empty; the same cell without the
scenario-level list refuses R-AA/R-DU.
THE LIST IS CONSUMED IN ORDER ACROSS THE WHOLE CELL, NOT PER STEP. So the count has to equal the number of windows the
cell actually meets, and both ways of getting it wrong are the instrument working: declare too many and the cell is
refused R-DU with `N of M declared answers were never used`; declare too few and the op raises the PUMP GAP `native
attack opened an undeclared dialog dlg:msg=N/type=T`. The too-many message tells you the right number - the destruction
lane declared ten, was told nine were unused, and the answer was one.
AND THE HANG THAT STARTED THIS: it was never a hang. Same board, scenario-level `answers: [0]`,
`script_attack_windows: true`, `attack` then `bp_attack`, verdict in 20 seconds, GREEN, and the row's actual question
answered - the substitute is consumed after one use. Nothing in the union path was waiting forever; the cell was, and it
had not declared its window. That is this entry's own lesson one level up.
THIS IS THE ONE PLACE THE CELL FORMAT IS NOT UNIFORM: every other answer in a step loop is declared on the step that
raises the window (see the `p16_steps` entry above), and a lane reading the failure cannot tell from it that the answer
it needs is one level up.

**AND THE SAME SPLIT SILENTLY DISARMS THE ANSWER TAIL (measured 2026-12-11).** `sa_declared` (duel_harness.gd:11424) is
computed from the STEP only - `stp.has("answers")` and friends - and `sf2_tail_max` (:11451) is `answer_tail_frames`
when that is true and 0 otherwise, while the tail's own consumption path reads `stp.get("answers", sc.get("answers", []))`
(:11629). So a cell that declares its answers at SCENARIO level, which is what this section tells you to do, gets NO
tail: the step ends at `frames` and the end-of-cell pump answers the window. Measured on `sp2_b12.json` (scenario-level
`answers: [0]`, one step, `frames: 300`): before the fix the log carries `WINDOW ANSWERED AT CELL END` and not one
`ANSWER TAIL` line; with `harness-tail-arms-on-scenario-answers` applied it prints `ANSWER TAIL: at frame 300 the step
still holds 1 answer(s) ... extending the act`, then `120 extra frame(s) ... the end-of-cell pump will take them`, and
the flag still fires. TWO CONSEQUENCES, and the first one cost a lane six runs: raising `frames` cannot clear that flag,
because the mechanism that would use the extra frames was never armed - a ladder over `frames` tests the wrong budget.
And once armed, the extension is capped by `answer_tail_frames` (default 120) - a SECOND budget, and measured the same
day it is NOT the lever either: one cell of `sp2_b12.json` at `answer_tail_frames` 120 and at 300 both print `300 extra
frame(s) ... the end-of-cell pump will take them` and both still raise `WINDOW ANSWERED AT CELL END`, rc=0 each.
THE CAUSE, read at the one line that decides it: the step loop's only in-loop answer is `_answer(duel, dacc)`
(duel_harness.gd:11542), and it sits inside `if dwin and _designate_fed >= 2 and int(stp.get("designate_accept", ...))
>= 0` - THE IN-LOOP ANSWER IS DESIGNATE-ONLY. A plain `type 0, msg 101, buttons 0` dialog is not a designate window, so
the loop never answers it at any frame count, and the post-loop pump answers it instead. Measured on that cell with two
temporary prints: at step end `optional_prompts=0 dialog_open={ "type": 0, "msg": 101, "buttons": 0 } list_open={}`
and `ans_used=0` - the queue is empty, the window is open and unanswered, and the declared answer is still unused while
it sits there. So:
- THE FLAG FIRES FOR EVERY NON-DESIGNATE WINDOW IN A STEP LOOP, BY CONSTRUCTION. It is a statement about WHO answered,
  not about whether the answer was wrong.
- NO FRAME BUDGET CAN CHANGE IT. `frames` and `answer_tail_frames` are both budgets on a loop that was never going to
  answer this window; a ladder over either one is testing a lever that is not connected.
- IT REPORTS ATTRIBUTION, NOT STALENESS. `_check_expect` calls `_pump_choices` (:15558) BEFORE it reads the expects, and
  the pump runs the engine while it answers, so the assertion runs after the pump has finished with the window - the flag
  does not mean the cell asserted a stale board. WHAT "THE PUMP FINISHED" DOES NOT MEAN (2026-12-20): reaching the idle
  cap is the RUN GIVING UP, not the board settling. The cap line now names which stage of the frame loop answered zero,
  because the state-table entry it reads is 0 only at state 10 - so "the pump stopped" and "the board is settled" are two
  different states, and only the first one is what this bullet claims.
  Measured by the engine primitives lane on the unpatched tree at harness md5
  `599b33e0919047b3454b3ed22c20ecb4`: its SANCT_ATTACK arm prints `P1 lp=8000` before the pump, the flag fires, and the
  cell still asserts `p1.lp 7500` and reads GREEN. The consequence is visible and the flag changed nothing about it.
  SO THE DISTINCTION IS FOR ATTRIBUTION, not for confidence: a claim about what the ACT did needs it (the act did not do
  it - the pump did), and a claim about the resulting board does not.
GIVING THE STEP LOOP THE PUMP'S GENERAL ANSWER PATH would remove the flag for these cells. That is a design change to the
instrument every other measurement stands on, not a clause, and it has not been made.

## THREE PLACES AN ANSWER CAN LIVE, AND THE WRONG ONE IS SILENT (2026-12-19)

The attack-window entry above says SCENARIO level and the `p16_steps` entry says STEP level. Both are right, and a lane
that learns one and applies it to the other loses the run without a red that names the cause. The three places, each
with the act kind it belongs to:

- **AN ATTACK WINDOW** (`attack` / `p_attack` / `bp_attack` with `script_attack_windows`) - **SCENARIO level**.
  `_script_attack_window` (duel_harness.gd:16539) reads `sc.get("answers", [])` and never looks at the step. Measured
  2026-12-11, the entry above.
- **A TRIBUTE SUMMON under `core_hand_action`** - answered by **`act.dlg_answer`**; a scenario-level declaration buys
  nothing. Measured 2026-12-10, "A scenario-level `answers` / `list_picks` on a Tribute Summon is never consumed" below.
- **A STEP'S OWN DIALOG under `p16_steps`** - **INSIDE THE STEP DICT**. Measured 2026-12-19 on
  `zz_4009_hajun_deck_summon.json`: a `summon_trigger` step opens the engine's own dialog ("Activate the effect of
  Hajun, the Winged Mayakashi...") and a scenario-level `"answers": [1]` never reaches it - the trailer reads
  `WINDOW ANSWERED AT CELL END ... 1 answer(s) and 0 pick(s) were consumed`, the prompt is still open at cell end, and
  the trigger never resolves. Moving the same `[1]` into the step dict resolves it and the board moves.

A DECLARATION IN THE WRONG ONE IS SILENT UNTIL THE TRAILER: the cell runs, the board does not move, and the only line
that says why is a consumption count at the end. Read the trailer's `declared=` and `consumed=` BEFORE reading the
verdict as a card defect - the wrong place never fails loudly, it just never spends the declaration.

## A KIND THAT PRINTS A PREDICATE WITHOUT COMPARING IT IS NOT A CHECK (2026-12-11)

285 dicts on tip 9d309c20 declare `expect_can: false` across 148 files, bucketed by declared act kind: activate 251, special_summon 31, can_attack_probe 2, st_native 1. By the branch that CHARGES the key the same set is 283 charged and 2 decoration - `can_attack_probe` prints the predicate and never compares it, and its two cells are marked record-only with the key removed by the same patch. `st_native`'s `hand_activate` is a third hole, named separately. The two buckets are different measurements of one set, not two answers: a cell that declares `activate` can charge on ctx or core_link.

Each branch was probed by flipping one cell's `expect_can` and watching the run charge it (`!! expected can_activate == true`, `failure_events+1`). The numbers of record are 285 declared, 283 charged and 2 decoration. 276 and 279 are WITHDRAWN figures: they were built by counting occurrences recursively and then subtracting an "8 unknown" bucket that had been mis-sliced, so the 6 ctx and 2 core_link cells were counted twice. 285 and 287 are the same set on two trees, differing by the two keys the corpus lane's own patch removes.

`can_attack_probe` is the sharper case because the harness already says so on every run:

    CAG p=0 z=0 cid=3188 can_attack=true atk=2000
    !! NO EXPECTATION REGISTERED: act kind 'can_attack_probe' declared an expect and returned without checking one, so this cell cannot go red

The two `can_attack_probe` cells that carried `expect_can` are now `record_only` with that sentence quoted and the key removed: a green there proves nothing about the gate, and leaving the key in place let it read as coverage.

The rule, for any future act kind: a kind that prints a predicate without comparing it is not a check. The harness's "NO EXPECTATION REGISTERED" guard is what proves it, so the cost of finding out is one flipped cell - flip the claim, run it, and if nothing is charged the kind does not read the key. Do that before any kind's cells are counted as coverage.

## KEEP THE WINDOW AND NO-OP THE EFFECT: never witness a green by removing the prompt (2026-12-11)

A green is only a measurement if something beside it goes RED, and what goes red must be the SUBJECT of the claim, not
the window the claim was answered in. So do not witness a green by deleting the prompt from the fixture: the window is
part of the product path, the cell's declared answer exists to answer it, and a fixture without it is a different
scenario - a red from it proves the new scenario fails, not that the original green depended on anything.

Keep the window and no-op the effect instead: leave the fixture, the answers and the picks exactly as they are, and make
the thing under test do nothing (a mutant on the effect, or a cell whose subject is a card the engine refuses). The window
still opens, the cell still answers it, and the claim must still go red. That is a witness for the claim.

What this rests on, so the section is not a slogan:
- entry 13 of INSTRUMENT_GAPS.md, measured on zz_anki_3248_direct: when the ENGINE answers a window instead of the cell,
  the cell is refused R-AA because "the choice this cell measures is not a player's". A witness that removes the window
  removes the very thing that made the claim measurable, so its red cannot be read as evidence about the original cell.
- entry 24: a green carrying `pump_at_end+1` answered a window after the act finished, so what that green proves is
  already narrower than its name. Deleting windows to build witnesses pushes every cell toward that state.
- zz_presence_cell is the shape to copy: five controls, each removing only its subject (an occupied slot read absent, a
  slot past the end read present), with the board and the act identical in every one.
The direct case that named this rule belongs to the lane that hit it; when it lands, its cell name and its numbers go
here rather than a paraphrase of them.

## Read this first: a fusion cell without `picks` is unmeasured, not red

The choice-fusion family - 258 cell shapes in 82 files - was recorded as blocked by the instrument. It was not:
those cells never drove the step after the list. The engine asks which monsters to use as material (message 92
for two, 93 for three) and a cell that declares no `picks` never taps them, so the activation is cancelled and
the cell ends with the spell still in hand. A cell in that shape is UNMEASURED; its red names no card.

The proof is a pair, not a single green: the same board twice, 2545 Dark Paladin with two Dark Magicians in
hand, one material clicked in each run - the first copy in one, the second copy in the other. Both are GREEN,
and the graveyard says which copy was consumed (34 in the first run, 2034 in the second) with the other one
left in hand. A single green would only show that the fusion completes; the pair shows the choice is respected.

**That gap is now closed, and this line stays to say how.** Until today every cell that put a monster from the
fusion pile onto the field did it by activating 1003 and fusing; a card Special Summoned out of the Extra Deck
by its own procedure had no shape and no drive. It does now: the card-action act reaches the fusion pile through
`pile_loc` (12) and `pile_card`, which is the same handler the engine uses for a hand summon (duel_port_f.gd:262).
Measured on 2687, which banishes 2686 and 2690 and lands on the field at 2200.

**The `c` byte on a field entry, measured - and it means different things in the two zone classes.** The
placement command splits on the zone before it reads `c`. In an S/T zone only one face-up bit is written, and it
is set only at `c == 0`. In a monster zone `c` is (position, face-up bit): `c = 1` is position 1 with the bit set
(face-up defence), `c = 11` is position 1 with it clear (face-down defence).

Measured, both halves: the same card (2522 Brain Control, a NORMAL SPELL, not a Trap) at p1 zone 5 reads `5: "2522"` at `c: 0` and `5: "2522(fd)"` at
`c: 11` and at `c: 1` (`batch_54_z_cbyte.json`, evidence for the S/T case only). Monster 2555 at p0 zone 0 reads
`0: "2555@1000"` at `c: 0` and at `c: 1`, and `0: "2555(fd)@1000"` at `c: 11` (`batch_54_z_cbyte_monster.json`).
Note the limit of the print: the state line shows the face-up bit but not attack versus defence, so a cell that
asserts DEFENCE position cannot use this line as its evidence.

**Never assume the zone.** The board is not laid out the way the fixture author pictures it: 2687 lands in zone 2
after its two materials are banished from zones 0 and 1, and another lane lost an hour to a card that lands in
zone 1 because the effect empties zone 0 first. Assert the zone the engine actually used, or assert the card is
on the field without pinning a zone, and never write `p0.field.0` because that is where you would have put it.
This is the same family as the field-placement trap above.

Three hypotheses died on this question, kept here so nobody revives them:

- `closed=-1` as a real close value: it was never a measurement. `closed` was read from `duel.get("answer")`, a
  field that does not exist, so the line printed the absence of a field on every pick. Under
  `list_close_capture` the engine accepts the row (`closed=0`).
- A prompt opening after the close while the pump answers once per cell: measured, `dialog_open={}` and
  `list_open=false` after the close, nothing left open.
- Row 0 colliding with the engine's "nothing chosen" sentinel: refuted - the passing 2545 cells pick row 0 and
  fuse. The experiment that seemed to refute it earlier was corrupted: it restored a value of 0 onto a field
  that was already 0, so it tested nothing. Invalid is not negative.

## A display that disagrees with the game is not proof the display is broken

Measured 2026-12-10 on the Ojama Country battle cell. The panel printed a monster's printed ATK/DEF while a real
battle resolved with that same printed pair, so the display agreed with the battle and both disagreed with the card.
A patch was cut to make the panel print the switched pair, and it was ordered off the release line once the battle
was measured: the panel was reading the engine live, the battle was reading the engine live, and the missing piece
was a 2008 card absent from the field-spell table inside `f546470` (a 2005 engine's table), not a broken display.

- **A fix to a displayed value is not measured until the same run shows the displayed value AND the value the game
  acts on.** A green arm proves the display moved, not that it moved to the right place. For a battle that means the
  applied damage in the same run, with the attacker's internal id printed first so the arithmetic is anchored to a
  monster the cell chose: if the attacker is not the one the formula assumes, the cell is INCONCLUSIVE, not green.
- **Rig gap: the phase plates take no press past the automatic DP->M1 advance** (hover is detected, the press does
  nothing). `--probe-phase=N` forces the cell (5 = EP) while the turn cycle and the CPU's own attack stay the
  product's, so a battle cell can reach a real attack without driving the plates.

## The tell table: eleven lines that decide what a verdict means

Each of these was measured on this rig; they are the readings that separate a verdict from an artefact.

1. **An EOF-anchored hunk dies on the next append.** Anchor to a heading, not to the end of file.
2. **A declared answer nobody consumes is a PUMP GAP, not a pass.** The trailer prints `declared=N consumed=M` for exactly this.
3. **A red cell that says what it measures is worth more than a green that says nothing.**
4. **Read what the log says the window OFFERED, not what ended up in the graveyard afterwards.** A resolved Spell always reaches the GY, so a graveyard line says nothing about a cost.
5. **A RED cell with zero pump gaps and zero plain assertion failures is a SETUP GUARD, not a card.** Ten `horus_batch` cells went red on "FIELD ENTRY LOST AT SETUP" and were card findings to anyone reading only the red count.
6. **"N reds over M complete files" counts red VERDICT LINES, not card defects.** The honest defect figure is the judged ledger.
7. **An answer index is the position in THAT prompt's own button list, not a global yes or no.** Message 7 puts the activation at 0 and the decline at 1; H3407's own cost prompt came out NO on 0.
8. **NEVER RAN and ran-and-found-nothing are different verdicts**, and the audit has to keep them apart.
9. **EMPTY MODE MEANS OPT GATE.** The hook prints `mode=` from `extra.declare_mode`, and a yes/no gate carries none. Across every saved log: 26 prompt lines print `mode=list`, 2 distinct lines print an empty mode, both plain yes/no gates. An empty mode is not a malformed prompt.
10. **THE PUMP-GAP NOUN DISCRIMINATES THE REPAIR.** "declared picks were never used" is a stale pick. "declared answers were never used" is a stale top-level `"answers": [1]` on a card that never asks a yes/no, so the activation assertion was always the measurement. Same line shape, opposite fixes.
11. **A SWAP ARM IS JUDGED BY ITS SAME-SIDE SIBLING, never by itself.** Cells named `[SWAP: ... must fail]` carry `expect_fail` and `expect_guards` on purpose; read alone they look like red files with pump gaps.

### Two repair shapes that are not interchangeable

- **The one-candidate guard is real and measurable.** On 3181 Ojama Match a three-target pick opened two windows and took the third silently, with the option list shrinking from three to two. That single run proves the pick and the guard.
- **`prompt_pick` repairs a cell that asserts an EFFECT OUTCOME. It cannot repair a cell that asserts the PROMPT SURFACE**, because the hook answers instead of the surface. Worked case: `prompt_which_twin` asserts `p0.dlgseen`, `dlgtext`, `listcount` and `listloc`, and every one collapses to nothing under the hook. Leave such a cell red and say why; a `prompt_pick` repair there deletes what the cell measures.

## A placement can be pending: the fact exists and is cheap (2026-12-11)

Chasing a "the card is in the graveyard and still on the field" race, the useful fact to know before anything else
is that `special_summon_from_pile` (`custom_duel_ops.gd:4123`) defers a placement two ways and both are readable
from a tick for the price of an `is_empty()`:

- Joey: `after_queue(duel, ...)` at `:4132`.
- Core: a `duel.set_meta("after_queue_core", ...)` list at `:4143-4150`.

Both are drained from `on_phase_tick` once the command queue is empty, so "is a placement pending" is a cheap
question and does not need a scan of the board. What it does NOT tell you is whether a placement was REFUSED:
both deferral branches require `free_monster_zone(...) < 0` (a full field), so on a board with a free zone the
summon runs synchronously inside the trigger and a refusal there leaves no queued trace at all.

## A store declares its writers in the commit that creates it (2026-12-11)

Every custom-layer store in `custom_duel_ops.state()` is written by the custom layer only. Counted 2026-12-11:
`fused_ids`, `fused_count`, `fused_normal`, `knight_bonus`, `fused_light`, `union_battle_dmg`, `attack_decision`
and `damage_window` each have exactly ONE writer line, and the four `fused_*` writers are four consecutive
statements in one function (`custom_effects_monsters_1.gd:1730`, `:1744`, `:1748`, `:1756`).

That makes every one of them a question rather than a fact: a card that depends on the store is correct only when
the ENGINE happened to reach the custom path that fills it. When the engine takes its own route - native effect,
engine fusion, engine draw - nothing is written and every reader sees an empty store. 3215 Grandmerge and 3183
Wake Up read `fused_ids` this way today.

So: a store declares its writers in the commit that creates it, in the same breath as the write. A store whose
writers are not named is a store somebody reads from the wrong path in six months. The map lives in
`STORE_BYPASS_TABLE.md` in this directory, one row per store, and the question each row answers is "did the engine
reach our writer, yes or no, and if no, which route did it take instead".

## A store declares its writers in the commit that creates it (2026-12-11)

Every custom-layer store in `custom_duel_ops.state()` is written by the custom layer only. Counted 2026-12-11:
`fused_ids`, `fused_count`, `fused_normal`, `knight_bonus`, `fused_light`, `union_battle_dmg`, `attack_decision`
and `damage_window` each have exactly ONE writer line, and the four `fused_*` writers are four consecutive
statements in one function (`custom_effects_monsters_1.gd:1730`, `:1744`, `:1748`, `:1756`).

That makes every one of them a question rather than a fact: a card that depends on the store is correct only when
the ENGINE happened to reach the custom path that fills it. When the engine takes its own route - native effect,
engine fusion, engine draw - nothing is written and every reader sees an empty store. 3215 Grandmerge and 3183
Wake Up read `fused_ids` this way today.

So: a store declares its writers in the commit that creates it, in the same breath as the write. A store whose
writers are not named is a store somebody reads from the wrong path in six months. The map lives in
`STORE_BYPASS_TABLE.md` in this directory, one row per store, and the question each row answers is "did the engine
reach our writer, yes or no, and if no, which route did it take instead".

## Six more rig rules, with where each one came from

- **A patch's `index` line is metadata, not evidence.** A patch applies by context, so it can apply to a base it was not cut against and the apply will look clean. Measured 2026-12-10 on the Magic Reflector patch: its `index` line declared `aa8c6281..1be04eed` while `ba3f02e0`'s file is `fd1ac15d`, and the result of applying it was `cf9e0ef8` - neither declared blob. The only trustworthy check is the blob on both ends: `git rev-parse HEAD:<path>` and `git hash-object` on the working file have to agree, and the diff against the base has to be the patch's hunks and nothing else.
- **A state read immediately after a mutating call reads the pre-settle state.** `destroy_zone`'s monster branch removes through `f54de00` and the removal lands on the next settle: measured `zone_id_before_settle=2628`, then `gone_after_settle=true`, `zone_id_after=0`. Any cell that reads the board right after the call is reading before the change.
- **A control copied from the arm it contrasts with is not a control.** Arm 0 of the indest grant-split cell carried arm 1's protection assertion with the same polarity, so it could only pass if the destroy was refused - while arm 0's own header said the destroy goes through. The verdict came from the assertion, not the code.
- **`git fetch origin build-135` fetches the TAG, not the branch.** Verified on this remote: `refs/tags/build-135` is `f43852a9` and `refs/heads/build-135` is `ba3f02e0`, so a plain fetch leaves a clone that cannot resolve the branch tip and it looks like a base that does not exist. The refspec that works is `git fetch origin refs/heads/build-135:refs/remotes/origin/build-135`. Related, reported by another lane and not measured here: a fresh worktree has no `.godot` import cache and its first Godot run can exceed two minutes importing with no WALK output, which looks exactly like a hang - warm the tree once before timing anything in it.
- **`SCENARIO FIELD NOT PLACED` is a report threshold, not a dropped card.** `duel.gd:188` sets `const SCENARIO_FIELD_WARN_FRAMES := 120` and the message at `:211` says it in its own words: "Diagnostic only: nothing was retried or dropped, and %d frames is a report threshold, not a timeout." It fires on runs where the field spell demonstrably landed. Read the line as "the queue was still draining at 120 frames".
- **The WALK log does not print presentation commands; `duel().recorded` does.** `duel/core/duel_base.gd:74` declares `var recorded: Array[PackedInt32Array] = []` and `issue()` appends `[op, a, b, c]` at `:477`, readable from an eval step. Measured by the online-UI lane on the Ojama battle: 9 entries before the click and 25 after, with the coin readable as an exact value - op 224 for player 0 and 32864 for player 1, the called face in `a` and the drawn result in `b`. A cell that wants to assert about a presentation event reads `recorded`, not the log.

### The online path is reproducible in this sandbox

The data pack extracts to a local folder (root README, MediaFire, 307 MB, 8,336 files) and a stand-in relay on port 8111 speaks the client's host/join/ready/ping/peer_left subset, which ran a real two-process online duel end to end - host rtt 22 ms, 400 frames, guest paired, both sides `RESULT fail=0`. The relay is committed at `rigs/relay/` with `README.md` (what it is for), `RIG-STANDUP.md` (how to stand it up, and the clean-directory run that proved it needs nothing but `ws`), `DATA-PACK.md` and `extract.gd` (where the pack comes from and how it is unpacked). The 307 MB folder and `node_modules` are not committed; rebuild them.

## The engine applies a draw and a position change one frame after the call

Measured 2026-12-10 by the dead-cards lane on 3240 Glow Moss, and it is the shape of every "the effect did nothing" red that
nobody can reproduce. A cell that reads the opponent's hand immediately after `draw()` sees the OLD hand; a before/after
difference over the same call sees nothing; a diagnostic print read `drawn_idx=0 raw=0` while the harness's own after-state
showed the hand at 6. `change_position` behaves the same way: the zone byte read 2 immediately after the call and the cell's
own expect, 30 frames later, read 3.

The mechanism is a command queue, which is why the value is not there yet:

- `CustomDuelOps.draw` (`duel/core/custom_duel_ops.gd:1912`) calls `duel.f54f470` (`duel/core/duel_port_g.gd:878`), which
  calls `f54f140` (`duel_port_g.gd:836`). The move itself is `issue(mask | 0x61, 1, 1, 0)` at `duel_port_g.gd:847`.
- `issue()` (`duel/core/duel_base.gd:464`) appends the command to the engine's queue through `enqueue()` (`duel_base.gd:481`,
  counted at `DuelMem.QUEUE_COUNT`). Nothing moves until the engine's command loop drains it, a later frame.
- `CustomDuelOps.change_position` (`custom_duel_ops.gd:3853`) goes the same way through `duel.f54e660` (`duel_port_g.gd:667`)
  at `custom_duel_ops.gd:3895`, so the position byte is written by the engine on the following frame too.

What a cell must do about it: read the SOURCE of the change rather than the destination (the top of the deck before the draw,
the zone the card is leaving), or assert at the after-state where the harness has already stepped. Asserting post-action state
in the same frame produces false REDs that read as card defects, and it can also produce an accidental GREEN when the stale
value happens to equal the expected one. Neither is visible from the cell's own output.

## Named gaps: what this rig cannot measure yet

### A scenario-level `answers` / `list_picks` on a Tribute Summon is never consumed

Measured 2026-12-10 on `god_core_pick.json` cell 0 ("core god Obelisk 3 tributes vs BTH (pick injection)"), which is RED on the release line: `p0.field.0` is 81 not 2500, `p0.grave.count` is 0, `p0.grave.has:81` is false. Four shapes, same board, same seed, each run alone:

- no declaration at all - `!! AUTO-ANSWERED PROMPT ... (dlg): msg 2 literal '' - no declared answer was consumed for this window` and `!! AUTO_ANSWER 0 IMPLICIT`;
- scenario-level `"answers": [1]` - `PUMP GAP (declared choice not exercised, NOT a PASS under --strict): 1 of 1 declared answers were never used`;
- adding `"list_picks": [0]` - `PUMP GAP ... 1 of 1 declared answers were never used` and `PUMP GAP ... 1 of 1 declared list_picks were never used (no list window opened for them)`;
- `allow_open_prompt: true` with no list_picks - the answers gap again.

In every shape the trailer reads `ANSWERS kind=core_hand_action declared=1 consumed=1`, which is the act's own `dlg_answer` being consumed, and the board is identical. So on this act kind the Tribute window is answered by `act.dlg_answer`, a scenario-level declaration buys nothing, and the cell's red is the summon not completing rather than a declaration artefact.

The consequence for the picks rule: a fourth pick does not move the board either (`p0.field.0` 81, `p0.grave.count` 0 in both the three-pick and four-pick arms), so this cell cannot separate "three picks are not enough" from "the summon never completes for another reason". The three-Tribute "one pick per Tribute plus one" rule is therefore NOT in this README: it is neither confirmed nor refuted, and a rule the corpus file next to it contradicts is worse than a missing rule.

### A cut whose PUMP GAP line is unchanged is a wrong-level cut

After any edit meant to change what a cell declares, the PUMP GAP line has to change, or the edit did not land. Measured by the player-choice lane: a declaration was popped at the scenario top level, the file looked edited, and the run printed the identical `1 of 1 declared list_picks were never used` - a no-op that reads exactly like a correct edit until the gap line is diffed.

### A negate arm cannot host a positive key from its own effect

"the effect was blocked" and "the effect never ran" produce the same board, so a must-not-happen arm that carries a positive key from the effect it is negating measures nothing. The honest verdict is UNMEASURED with that reason, and the proof that the arm is worth anything is the HOLDS sibling whose key does move. Worked example: `necrovalley_2846` cell 0 asserts a card stayed in the GY and a field slot is empty - both already true at setup and equally true if the card did nothing; cell 1 is the real measurement because `field.0` becomes 2555, which is not true at setup.

**Bound keys.** An expect key may carry a bound instead of an exact value - `"p0.dlgseen>=1": true`, with `>=`,
`>`, `<=` or `<` and an integer. The declared value is ignored for a bound key; write `true`. It exists because
exact equality cannot say "the card asked at least once" without pinning a count the board decides, which is how
six cells in the already-held row ended up with no positive key at all. A bound on a reader is a delta like any
other: a bound that already held before the act comes back UNMEASURED rather than passing, and a non-numeric
reading never satisfies a bound.

### A `pile_loc` cell's hand menu is BUILT AND EMPTY, not missing: the fusion-pile exemption is a mechanism

Measured 2026-12-10 on harness `34a60d8e` @16,505, `xvfb-run -a --game=yugi`, scripted_windows=0. All EIGHT
`core_hand_action` cells that declare `pile_loc` (every one of them `pile_loc=12`, the fusion pile) print
`CMENU ... mask=0x0 normal=false set=false ss=false`, and the three flags are the point: the act asked the engine for
the card's hand menu at that pile and the engine evaluated it and offered nothing - Normal Summon, Set and Special
Summon all false. So an empty mask there is the menu answering, not the menu never being built, and a change that
writes the real mask instead of clearing it must exempt `pile_loc` cells on that evidence rather than by assumption.
Five of the eight were measured before the act fix at 07:50 (a `pile_i` read that threw on a cell naming only
`pile_card`) and re-read after it: their masks did not move, 0x0 before and after, so the exemption rests on cells
that ran on both sides of the change.

### `core_hand_action` action numbers are verbs, not a sequence: 0 is Normal Summon and 1 is not a summon

Measured 2026-12-10 by the HERO 35 lane on the release line `cd1130a9` (harness `f0216ea7`), while building the Denier cell. `{"kind": "core_hand_action", "action": N}` writes N into the card-action register and calls `f53a400`, and the register carries the menu's own verb:

| action | verb |
| --- | --- |
| 0 | Normal Summon |
| 4 | Set |
| 10 / 11 | Special Summon (ATK / DEF) |

`action: 1` on a monster in hand is not a summon. The first cut of `zz_denier_3207_top.json` declared it, ran, and reported `p0.field.0` 0 with its declared answer and its declared list pick both listed `UNUSED DECLARATION` and no window anywhere in the log. Read as a card finding that is "the summon trigger never fired"; read correctly it is the act never summoning anything. The numbers are in the comment at `duel_harness.gd:6187` on this tree: take them from there before writing the cell, not from the order you expect.

The refusal shape costs the same kind of red run, so it belongs here too: a cell that asserts a refusal carries `expect_can: false` and NO `expect` block, which is the shape `bead_persist.json` uses. With an `expect` block the harness is right to report `claim=never_ran` (an act that never ran cannot satisfy a post-board assertion) and the cell reads RED although the refusal is exactly what happened. A refused act also consumes no declared choice, so `block_screen` or `answers` on it come back as PUMP GAP and UNUSED DECLARATION.

### 2816 Maiden of the Aqua: the Umi STATE is not implemented, and that is a limit, not a bug (2026-12-09, re-read 2026-12-11)

`CustomDuelOps.is_umi_active` is the only place 2816 appears in the tree and it has no call site: a grep over
`game/duel` and `game/core` returns the definition and nothing else (`custom_duel_ops.gd:7816` at `60d5b3f0`,
and the function name is the handle because the number moves). It is NOT a defect and it must not be wired. The
only two Umi consumers, the 3122 arms in `CustomEffectsMonsters2`, Daedalus's `can_activate` and its `resolve`
(`custom_effects_monsters_2.gd:1376` and `:2309` at `60d5b3f0`), check `CustomDuelOps.NATIVE_UMI` or 2697 directly,
and Daedalus's condition is a COST, "send 1 face-up 'Umi' you control to the Graveyard". Maiden of the Aqua is not a
card named Umi, so with the Maiden alone Daedalus must stay unactivatable; pointing those two sites at
`is_umi_active` would be a rules error, not a repair.

What it costs a cell: 2816's own clause ("while there is no face-up Field Spell, the field is treated as Umi") has
no consumer that reads the Umi STATE, so no cell can measure it, and a tree-wide search for the Umi id finds no stat
or continuous path either, i.e. the real Umi's field boost is not implemented here. What would close it: implement
the Umi state, then point the state readers at it. That is a design change, not a wiring fix inside two call sites.
Blocks: 2816.

### An act cannot answer the window it opens, and pumping inside its frames changes nothing (2026-12-11)

A cell whose act opens a window reads `WINDOW ANSWERED AT CELL END ... the act measured this cell's aftermath`.
The answer is not lost and the cell is not wrong: the harness records that the choice was consumed by the pump
AFTER the act returned. The tempting fix is to pump harder inside the act - and it does not work. The window is
not open at the moment the act's idle chunks run, so an opt-in `pump_in_act` key added to `_idle` changed nothing
(measured on `zz_crystal_destroy`: `pump_at_end` stayed 2 on both answering cells) and was REVERTED rather than
shipped. A declared key that does nothing is worse than no key, because the next lane declares it and believes it.

The real fix, for whoever takes it: the act must WAIT for `dialog_open`/`list_open` to become non-empty and apply
the declared answer inside that loop. That is a frame loop around every act that can open a window, which is a
shared-instrument change, not a per-cell one. Cells waiting on it today: the 3209 cell the ship lane landed, and
the two 3641 reader cells in `zz_crystal_readers.json` (REFUSED because the declared answer lands on the
activation window instead of the pick window). Collect the before/after sample FIRST - about twenty seconds a
file means a twenty-file baseline is a run of its own, not a step at the end.

## The reader vocabulary: `_query()` has 69 readers, and the five this README used to name are a subset

`_query()` in `duel_harness.gd` (line 11897 to 12277 on this tree, harness md5 `9aab984aa6af7084890b59eb0cc6c96d`, 16,358 lines - the range moves with any change to the file, so re-read it rather than trusting this line) is a reader table, and every `pN.<reader>...` key in a fixture is dispatched from it. The handful of readers this README used to describe - `field`, `hand`, `grave`, `up`, `lp` - are five entries in that table, not the vocabulary. Choosing keys from the short list is how a lane concludes "no key can move here" about something the instrument can already read.

The full set, in the order the match arm lists it (69 distinct; `counter`, `atkpos` and `canopd` appear twice in the source):

`ritualrow`, `lp`, `isturn`, `phase`, `turnno`, `counter`, `zb`, `zlock`, `zflag`, `usable`, `freezone`, `field`, `atkpos`, `level`, `canopt`, `cannormal`, `canspecial`, `atk`, `maxatk`, `def`, `race`, `attr`, `isnamed`, `canatk`, `cantgt`, `direct`, `spirit`, `final`, `up`, `eq`, `hasatk`, `flag`, `pflag`, `fusedids`, `netop11`, `netop13`, `netop14`, `netop15`, `netop23`, `netop24`, `canhopt`, `canopd`, `netreq`, `validated`, `tribreq`, `dlgmsg`, `dlgtype`, `dlghas`, `dlgtext`, `listloc`, `listcount`, `dlgseen`, `nsummon`, `equip_link`, `equip_link_tgt`, `winner`, `sbskip`, `sb6d0`, `decktop`, `deckat`, `top`, `terrain`, `field_art`, `field_art_size`, `chaindepth`, `chainneg.<n>`, `delayed`, `events`, `cmds`.

The ones that decide a verdict most often:

- `dlgseen` - dialogs answered during the act, `0` meaning no prompt was ever shown. This is the reader that separates "the card refused" from "the card was never asked".
- `listloc` - where row N of a list window pointed, and `listcount` beside it, so a pick can be asserted rather than inferred from what moved.
- `listopen`, `listkind`, `listcount`, `listloc`, `listrow.I` - the LIVE list window, read from the engine's own buffers
  (`duel.list_open` for p/loc/kind, the count word `0xa11924` and the row buffer `0xa11624` through `CustomDuelOps.raw_id`)
  rather than from the prompt log. `listopen` is 1 while a window is open and 0 when none is; `listkind` is 0 for a native
  window and 1 for `custom_pick`; `listrow.I` is the card id of row I. A window a hook answered, or one still open at the
  assert, is invisible to the log - that is why `probe_pile_view` used to read UNMEASURED for a window its own log showed
  opening. `listcount` and `listloc` answer from the live window when one is open and fall back to the log when none is, and
  every read prints a `LISTREAD ... (src=live|none)` line naming the source, so no cell can quietly change meaning.
  A closed-window claim needs a witness: it holds before the act as well as after, so it is a static claim. Declare
  `allow_static_expect: true` AND `static_expect_mutant` naming an EARLIER cell in the same file that carries
  `expect_fail: true` and `mutant: true` and whose own checks fail; without that witness the harness refuses the green by
  name ("allow_static_expect with no mutation control that went RED before it in this file"). `zz_listreader_ctl.json` is
  the worked example: mutant, positive, negative, rc=0.
  The reader was inverted once and went RED, which is what makes the greens mean something: the positive cell with
  `p0.listcount` declared 3 instead of 2 printed `!! expected p0.listcount == 3.0, got 2` and the file exited 1, while
  the mutant and the negative control in the same run stayed GREEN. That inverted copy is a scratch file
  (`zz_listreader_inv.json`) and is not in the tree; the committed control is the three-cell file above.
  **On the Joey route a pile pick is a NAME PROMPT, not a window, and a Joey cell must be written that way.**
  `ask_pile_card` sends Joey down `ask_pick` (`custom_duel_ops.gd:6128-6144`), which opens an `ask_optional` dialog with
  `declare_mode: "list"` instead of the engine's `list_open`; the Joey engine has no pile-view entry at all
  (`duel_decl.gd:3000` declares `f571330` empty). So a Joey cell asserts `expect_prompt_options` and `answers`, never
  `listopen`. The reader answers that prompt shape with `listkind` 2 and `src=prompt` in the log, `count` from
  `declare_options`, and -1 for `loc` and `listrow.I` because the dialog carries no pile loc and the tokens stay inside
  `ask_pick`'s closures. A dialog the FIXTURE declared (`inject_dialog`) is refused by name - `src=prompt_refused`, the
  read returns -2 - because it carries `response_prompt` and no callable `custom_yes`, and a cell must not be able to
  measure its own fixture and call it the route. `zz_arm_unit.gd` proves all three answers in one call without a duel.
- `usable`, `canatk`, `canspecial`, `cannormal`, `canopd`, `canopt`, `canhopt` - the legality readers. These are what separate a refusal from an unplayable card: an effect that resolves off an illegal activation and an effect that never had a legal window look identical on the board.
- `validated`, `known`, `events`, `turnno`, `tribreq`, `freezone` - the state readers: whether the engine accepted the command, what the harness has seen, whose turn and phase it is, what the summon costs, and whether a zone is free before the act rather than after.

The player prefix (`pN`) is mapped once, before the match, by `_rp()`: identity on Core and Kaiba, `1 - p` on Joey. A reader that must read the raw engine player says so by name in `_RAW_P_KEYS`. `chainneg.<n>` is handled before the match and takes an entry index, not a player.

ONE KEY IS THE EXCEPTION, and it is an argument rather than a prefix: `pP.cantgt.Z.D.E` passes D as written (`int(parts[3])`), because `def_player` is not remapped on Joey - the comment at `duel_harness.gd:12649` says so and the lane's cells are Core-only. A Joey cell using `cantgt` therefore asserts the RAW engine player for D while every other player in the same cell is the scenario's, and the failure that produces looks like a card defect with no cause. `_RAW_P_KEYS` is EMPTY (`const _RAW_P_KEYS: Array = []`), so this is the only place the mapping does not reach; if a second one is ever needed, it belongs in that constant and in this paragraph, not in a comment.

## THE MUTATION STEP: a green that cannot be shown red is not a green (2026-12-09)

Any assertion that is new or changed gets inverted once, and the report names the exact line the inversion produced. A green that has never been shown to be able to be red is a green nobody should rely on. This is the one check the instrument cannot do for the cell author, so it belongs to the author.

The worked example, from the Horus lane. Three cells asserted `p0.hand.count`, and the count sat on five filler cards plus the declared ones plus the act's delta: the number was right for the wrong reason. The three were replaced with named-card claims, `p0.hand.has:81` true, `p0.hand.has:3402` true, and `p0.hand.has:3402` false in the decline arm. Each was then inverted, and each inversion printed its own line:

    expected p0.hand.has:81 == false, got true
    expected p0.hand.has:3402 == false, got true
    expected p0.hand.has:3402 == true, got false

The other six cells in the same file stayed green under the same mutation, which is the second half of the proof: the change was scoped to the three cells that carried the count.

A hand count is almost never a good claim. Prefer naming the card that must arrive or must not arrive, because a count over a board that already holds filler cards is a number that can be right while the cell measures nothing.

**THE HAND IS PADDED TO SIX, NOT "DECLARED PLUS FIVE FILLERS" (measured 2026-12-11).** The declared cards sit at the
front of the hand and fillers (2521/2522) fill the rest up to a total of six: 4 declared arrives as 4 + 2 fillers, 5 as
5 + 1, 6 as 6 + 0. Measured with a `hold` act so nothing could be spent by the act, on declared hands of four, five and
six - all three arrived complete, and the four-card case held all four declared cards at the start of the act. So the
count before the act is ALWAYS 6, and after it 6 minus whatever the act spent.
The old wording in this file and in the two `hand.count` warnings said "5 fillers ... so this number is 5 + declared +
the act's delta". A lane that checked that against a four-card hand counted six and concluded a card had vanished during
setup; it had not, the arithmetic was the file's. A warning that is wrong in a specific direction is worse than a vague
one, because it sends a reader looking for a cause that does not exist.
The consequence still stands and is the part worth carrying: a `hand.count` claim can be right for the wrong reason, so
a claim about a specific card must name the card.

Two shapes that look like a claim and are not, both measured on 2026-12-09:

- `expect_text` is read ONLY by the `battle_damage` branch. Declared on any other act it produces a guard, not a measurement: "expect_text declared but the branch that reads it never ran, so the claim was never evaluated (a declared claim that never runs is not a pass)". The guard is doing its job; the declaration is silently inapplicable outside that one branch, so "I declared the text and it went green" would be wrong.
- The fix for an inapplicable assertion is to give the cell something that can actually change, not to declare a key that satisfies the instrument. The same lane moved its delta into the board so the claim became a card arriving or not arriving, and let the act's print ride along as the record: "SSPRIM pile 2555.0 ret=0" then "SSPRIM pile 3231.0 ret=-1" in the same cell, which proves the primitive runs before the refusal is measured.

### A cell whose two candidate implementations give the same number measures neither (2026-12-11)

The mutation step proves a green can go red. This is the other half: a cell can be able to go red and still not tell two different implementations apart, because the board it chose makes them agree. The rule is short. **If two candidate implementations of the same clause give the same number on the chosen board, the cell measures neither of them.**

The instance that cost a card: 3296 Neos Wiseman's end-of-Damage-Step clause inflicts damage equal to the battled monster's ATK and gains LP equal to that monster's DEF. The cell that covered it used a 1000/1000 defender, so a code that read ATK for the heal and a code that read DEF gave the same 1000 and both went green. The defect sat behind that green. The cell now uses Mystical Elf 800/2000 and asserts both numbers separately, which excludes every wrong reading by value: heal off ATK lands on 8800, burn off DEF lands on 3800, heal equal to the damage dealt lands on 10200, and the card's own answer is 5000 / 10000 (2200 battle damage plus 800 burn, and 2000 LP).

The same shape one level up, in a control rather than a card: a control cell that asserts only values the act does not change cannot go red, so it proves nothing. The harness says so itself ("the cell asserts the board it set up, not a change the act made") and refuses to count it unless the cell declares `allow_static_expect` and names a `static_expect_mutant` twin that went RED earlier in the same file. Two details worth having before writing one:

- The twin must carry a `mutant` object with real memory writes. A twin that merely asserts a false value is absorbed by `expect_fail` and registers nothing (`duel_harness.gd:3021` registers a twin only when the cell has a `mutant`), so it cannot witness anything.
- The control names its twin by exact string, so renaming a mutant silently un-witnesses its control.

Read the address, do not derive it. Two writes in one sitting landed cleanly, printed a tidy before/after, and changed nothing: p1's LP written at 10561200, which is p1's MONSTER ZONE 0 (`pl(1)` 0xa12698 plus `P_ZONES` 0x18), and p0's grave slot 0 written at 10560052, four bytes before the array. The addresses that hold are the ones read out of the readers the assertions use: `pile_addr` (`duel_prims.gd:130`) gives loc 14 -> 0xa12238 + p*PS + i*4, and `DuelMem.pl(p) + P_LP` gives the LP word. A grave entry holds the card's PACK INDEX, not its printed id (`extra_cards.json`, field `index`), and `raw_id()` maps index to id.

### A `p16_steps` cell's answers belong to the STEP that raises the window, and a pump only catches what is still PENDING (2026-12-11, corrected the same hour)

For a `p16_steps` act, `answers` / `list_picks` declared at CELL level can be consumed by a window that opens before the one the cell means, and the cell then reads as a card that does nothing. The declaration has to travel with the window it is meant for, which is the same family as the list-vs-pile route mismatch: the wrong carrier fails silently.

A pump STEP is one way to carry it, but a pump only catches windows that are STILL PENDING when it runs. A window raised inside an earlier step has to be answered by that step, not by a pump after it. This is the correction to an earlier version of this section, which said a pump step answers the cell's windows without that limit; the limit is the whole rule, and a cell written to the old sentence leaves its window unanswered while looking like it declared an answer.

The case that cost the run: 3618 Evil HERO Vicious Claws C2b. The cell-level shape `answers: [1]`, `list_picks: [1]` answered the "Activate the effect of Evil HERO Vicious Claws?" dialog and then printed `CHOICE declare row=0 of 2 declared=[0.0]` - the row went to a window that was not the summon's, the summon never happened, and the cell read RED for a card whose branch was fine.

Measured on the same cell: `answers` on the `destroy` step reached both dialogs ("Activate the effect...?" and "Choose the target"), while the same two answers on a following pump step were reported `2 of 2 declared answers were never used`, with `WINDOW ANSWERED AT CELL END ... consumed by the end-of-cell pump, not by the act`.

Two rules follow. First, the declaration travels with the step that raises the window. Second, a step needs one answer per dialog it will meet - a step with one answer leaves the second window unanswered and the harness prints `PUMP GAP ... dialog #1 opened with no declared answer`, which is the signal to add the answer, not to change the value.

### The id route picks the FIRST match, and the first match may be your own card (2026-12-11)

A zone-pick window can offer the same printed card twice, once on each side of the field. `pick_ids` then cannot say which one it meant: it resolves the id to the first option that carries it, and the first option is not necessarily the opponent's.

Measured on the same 3618 window. With two Blue-Eyes White Dragons on the field the window printed three rows - `0: p0 z0 Blue-Eyes (yours), 1: p0 z1 Vicious Claws (yours), 2: p1 z0 Blue-Eyes (opponent's)` - and `pick_ids [2000]` printed `PICK_ID row 0 for card 2000 of 3 option(s)`, which is the PLAYER'S OWN monster. A destroy routed that way hits your own card and the cell can still read as if it answered.

This is not a near miss. It is an instrument that silently does the wrong thing and reports success, the same class as the hover latch. Two consequences: never name a zone target by id when the same card can be on both sides, and do not treat "the id was consumed" as evidence that the intended card was picked.

The row set depends on the board, and the order inside it does not: the same window printed two rows on one board and three on another, and the extra row was a card on the player's own side that survived into the window. In both runs the order was the player's zones ascending and then the opponent's, so the opponent's card was last and its index moved with the count. A fixed index is only safe on a board whose count is fixed, which is why a cell that must hit the opponent's card should either pin the board exactly and say so, or find a way to name the zone rather than the row.

### A button answer and a list row are not alternatives - they answer different windows in one resolution (2026-12-11)

A resolution can open more than one window, and the two carriers are not competing for the same one. The summon's
dialog is a button list and the target picker is a list of rows: answer the first with `answers` in the step that
raises it and the second with `list_picks`, and the cell measures the card.

Measured on 3618 C2b, same board every time:
- `answers: [1,0]` in the pump step: the summon happens, the opponent's monster is untouched (`p1.field.0 = 2000`).
- `answers: [1,1]` in the pump step: same, the opponent's monster is untouched.
- `answers: [1]` in the pump step PLUS `list_picks: [1]` at cell level: GREEN, `asserted+2`, three runs of three.

So a cell that declares only button answers can look like a card that does not destroy while it answers every dialog
it is given. The signal is the cell-level line `declared answers were never used` or, in the mixed shape, a cell
that summons and does nothing else.

This replaces an earlier version of this section which said the button "beats" `list_picks`. That version came from
a run whose card file did not compile (see INSTRUMENT_GAPS 25), so what it measured was a dead tree, not a carrier.
The withdrawn rule is kept here on purpose: a conclusion drawn from an instrument that later changed has to be
re-tested, not inherited.

## THE STATIC-CLAIM CENSUS: 175 of 263 static claims are not witnessed (2026-12-14)

A static claim (a cell whose every `expect` already held before the act) is only a measurement when
`allow_static_expect` is declared AND a `static_expect_mutant` names a twin that went RED. Measured over the whole corpus
on 2026-12-14 at cefa9ff:

    263 static claims
      139 assert ONE key      75 declare a mutant      64 declare NONE
      124 assert TWO OR MORE  44 declare a mutant      80 declare NONE
        of those 44: 13 COVER every asserted key, 26 are PARTIAL, 5 are PROSE naming no key at all
    WITNESSED 88 of 263.  NOT WITNESSED 175 of 263.

(An earlier figure of 169 in this lane's own report was wrong - it was derived from buckets already counted instead of
from the rows. The row count is the thing that cannot be derived.)

**THE RULE: a static claim asserts ONE key, the discriminating one, and its twin asserts that same key and fails.**
A mutant that witnesses one key of five is not a partial pass, it is a MISSING WITNESS WEARING A DECLARATION, and it is
worse than no mutant at all: the no-mutant cells are countable and these inflate a number that looked audited.

**THE TWO SEVERITIES ARE NOT THE SAME AND MUST NOT BE ADDED TOGETHER IN ONE LINE.** The 64 single-key claims with no
mutant are claims with no witness: bad, countable, fixed by writing one twin. The 26 PARTIAL multi-key claims are worse,
because they read as witnessed. Fix the partials first.

**THE WORKED EXAMPLE, copied from `drain_3243_treated_as.json` TA-D NAME** (five keys, and it shows the failure and the
fix in one cell): its first mutant empties ONE zone of five and witnesses one key - the partial shape. Its second,
`TA-D MUTANT 2 (board)`, empties zones 0, 1 and 2 and places the genuine card in zones 3 and 4, "so all five name
readings flip" - the covering shape. A future author copying the second mutant gets a witness; copying the first gets a
declaration that looks like one.

**THE 13 THAT COVER, as the standard:** `_cen_3251effectprot.json` (3251 protection), `drain_3243_treated_as.json` TA-A
AURA and TA-D NAME, `drain_rmw_mutant_form.json` (310 and 3275), `fusion_gate_mask.json`, `hero3174_hopt.json`,
`hero8_3247_nephthys.json` (CONTROL), `lane_heroes12_2570.json`, `mischief_cells.json`, both `oc_727_toon_world.json`
cells, and `tap_2626_slime_mustfail.json`.

**FIRST SEVEN FIXES, the same shape repeated (seven files, not eight - the lane listed eight, the corpus holds seven):** `hero3210_c0_legality.json`, `hero3222_c0_legality.json`,
`hero3223_c0_legality.json`, `hero3224_c0_legality.json`, `hero3225_c0_legality.json`, `hero3264_c0_legality.json`,
`hero3268_c0_legality.json` - each asserts two keys and its twin names only `p0.fusion.has:<id>`, one of the two. One
sitting fixes all seven, and their twins are already written: they need the second key named, not a new twin invented.

The full per-cell read of all 44 mutant-bearing claims, and the register of the 80 no-mutant cells, are in this lane's
audit notes; the census above is the part that belongs in the record.

### A continuous trap whose resolve branch is a bare `return true` is NOT a stub (2026-12-14)

2734 Bad Reaction to Simochi, 2745 Dragon's Rage, 2769 Fatal Abacus and 2860 Coffin Seller all share one branch in
`custom_effects_traps.gd` (`2734, 2745, 2769, 2860:` -> `return true`), and reading it alone says the card does nothing.
It does nothing AT RESOLUTION, because each is a continuous trap read where the condition fires:
2734 at `custom_duel_ops.gd:1155` (`has_faceup_id(duel, opp, 2734)` inside the LP-gain path), 2745 at
`custom_card_effects.gd:1965` (a Dragon attacking gets pierce while the trap is face-up), and 2769/2860 at
`custom_card_effects.gd:3294` (a monster reaching the GY burns its owner).

**So the cell asserts the STANDING effect on a later event, never a resolve delta.** A resolve-delta cell on any of the
four reads as a dead card, and the report that follows from it is a false card defect. The same shape will recur: before
calling a card unimplemented, grep the id across `duel/core/` - a bare `return true` branch plus a `has_faceup_id` read
somewhere else is a continuous effect, not a hole.

### `allow_open_prompt` is a tell worth grepping for on its own (2026-12-14)

29 cells declare it, and each one is the author saying the prompt the cell answers may never be consumed. That is an
honest declaration where the route genuinely may not prompt, and it is also where a cell stops measuring anything: with
no prompt consumed the answers are ignored and the cell passes on its board alone. Grep `allow_open_prompt` when auditing
a route's pick coverage; the cells that carry it are the ones to read first.

## A TIMEOUT IS NOT A RED, AND A MISSING VERDICT IS NOT A FAILURE (2026-12-09)

A per-file timeout is the absence of an ending, not a verdict. The harness already says so: a cell that blows
its budget fails by name with its last state (1912, 12035), an unfinished chunk prints what it ran so the death
leaves a trace (2044), and the code distinguishes a chunk that died at a timeout from one that hangs (10210).
`AUTO_TIMEOUT` is its own line (9824), and since 9829 it is not a plain print, so a cell cannot read green on an
answer it never used. A timeout never becomes a bucket: it is not a cell state (2773).

What goes wrong is one level up. An aggregate run gives each file a window; a file still running when the window
closes produces no CELL line and no DONE line, and a sweep that scores that silence has invented a state the
instrument never produced. Measured on a 199-file sweep, 2026-12-09: three files came back with four reds each,
and re-run at a longer window one was 2 GREEN and 1 UNMEASURED with no red at all, while another was 1
UNMEASURED with idle_calls=305. It had idled out, not failed. The census then carried rows naming defects that
were timeouts.

The rule:

- An aggregate may only score a row from a `CELL` or `DONE` line. A row with neither is TIMEOUT, never red.
- A TIMEOUT row is re-run at a longer window before it is written as anything, and the row records the window it
  ran under.
- `idle_calls` in the hundreds with no red and no CELL line is an idle-out. Same treatment: a timeout, not a
  finding.

What absence looks like when it is well-formed: every invocation prints `== FILE START path=... scenarios=N` before
its first cell and `== FILE END path=... declared=N executed=N failed_scenarios=N unmeasured=N guards=N` after its
last. A START with no END is a run that never finished, so a sweep reads that pair rather than the exit code of a
killed process or the mere presence of the file. A file with a START and no END is TIMEOUT by definition.

A fixture with the wrong top-level key is refused by name, not by hanging: "!! FIXTURE REFUSED (nothing ran): <path> has
no scenarios array - expected the top-level key "scenarios", found ["cases"]", rc=2. Before that check existed a fixture
keyed `cases` reached a later read, threw a SCRIPT ERROR and then hung, which read as rc=124 - indistinguishable from a
real timeout. **rc=124 with a SCRIPT ERROR line in the log is a fixture defect, not a timeout.**

**A KILLED RUN HAS NO VERDICT AT ALL, AND THE TELL IS THE COUNT, NOT THE TAIL (2026-12-11).** The rule above is
written for a file inside an aggregate; the same thing happens to one file run by hand under an outer `timeout`, and it
cost this lane a false stall report. Measured 2026-12-11 on `hane540_v8.json` @`e81bc061`, harness `361faf50` / 19,023
lines: `timeout 75` killed it inside cell 5 of 6, and the log ended immediately after that cell's `SUPPLIED` line -
which reads exactly like a window that never closed. The same file under `timeout 115` finished all six cells GREEN in
86.9 s, rc=0, `== CELLS declared=6 executed=6`, and the cell that looked hung runs alone in 10.5 s.

Apply it in this order:

- **No `== CELLS` line means the run did not finish.** That is the two-second check. Do it before reading any part of
  the tail.
- **The tell is the count.** `== RUN i/N` prints at cell entry and `== CELL i/N ...` at cell exit, so count them: one
  more RUN than CELL is a run that was cut, and that evidence is in the log whether or not the last line looks like a
  hang. Reading the tail is what everyone does; counting is what decides. (`<-- SLOW` does not help here - it fired on
  all six cells of that file, 10.1 s to 18.5 s, so it does not separate a cut run from a finished one.)
- **A quoted number carries the outer timeout it was produced under.** 75 s and 115 s on this one file gave opposite
  stories while every cell's own numbers are identical either way, so a number from a killed run has no shelf life.
  Same expiry problem as line numbers: the number is not the fact, the number plus its conditions is.
- **A truncated run manufactures whatever the reader is looking for.** This lane was hunting a hang and read one; a
  lane hunting a false green reads the same log as a cell that passed. A truncated run does not look like a stall - it
  has no verdict at all, and whatever is concluded from its tail is the reader's prior, not the instrument's.

This is the same failure as a prompt count that disagrees with the lines above it: the instrument produced a
number that meant something other than what it looked like, and the number was read at face value. A green that
cannot be shown red is not a green; a red that was never measured is not a red.

**WHEN A CELL'S RESULT SURPRISES YOU, CHECK THE FIXTURE BEFORE YOU CHECK THE CODE (2026-12-11).** Same family as the
rule above, one altitude down: a killed run manufactures the ending the reader expects, and a fixture manufactures the
board the reader expects. Two of the three retractions this instrument lane made on 2026-12-11 were fixture
assumptions, not instrument defects - one of them this lane's own (a 75 s outer timeout read as a stall, above), and
one another lane's, below.

**A control that means "this resource is ABSENT" must prove the absence in the same line as the verdict.** Not in a
comment, not by trusting the default deck, not by "the filler cannot hold that card" - print the count it is asserting
about. The case that cost four hours: a control arm for 2746 Troop Dragon named "NO second Troop Dragon in the deck"
was written and never checked, the trigger found a replacement every time, the card in zone 0 was the replacement, and
three patches were written against a symptom that was the card working. Reported by the engine lane on
2026-12-11, and its own log held the number that disproved it.

**What that arm actually read, and why "the filler deck" is the wrong suspect.** `_filler()` (duel_harness.gd:3850-3855,
read at `7673eb1d`) builds exactly 40 cards, `2521 + (i % 2)` for `i in 40`: two ids, alternating, and no path by which
any other card id can enter it. So a real card at slot 10 of a 35-card deck is not the filler. It is the DEFAULT DECK
MODE: unless the cell sets `deck_only` or `seed_deck40`, the declared cards are APPENDED to the 40 fillers rather than
taken out of them (the harness says so itself at :3990-3996: one declared card gives a 41-card pool, `deck=35` after the
opening six), so `deck=35` is the signature of a fixture that put a card in that deck - the opposite of a disproof.
`seed_deck40: true` is the mode where declared cards come OUT of the 40 and the pool stays 40. The `SETUP` line prints
which mode a cell ran in (`decks=filler40` / `seed_deck40` / `deck_only`); read it before reasoning about a pile count,
and when a control needs a card absent, clear it explicitly and print the resulting count next to the verdict.

The actionable form, since a reader meets this as a surprising result and not as a rule: **when a cell's result
surprises you, the fixture is the first suspect, not the card.** The question is not "is this plausible" but "which
line in this log would read differently if the board were what I assumed" - and if no line would, the cell cannot tell
the two apart and the result is unmeasured.

## act.p and expect.p flip the same way, so a mismatched pair prints one player and asserts another

Both are written in the adapter space and both are turned into the engine player by the same flip. That means
`act.p = 1` with `expect.p0.*` compares two different engine players, and a cell can be GREEN while the line it
prints says the opposite. Measured on `dsj_final_counts_monster_letters`: with `act.p = 1` the run printed
`SANCT_FINAL final(p0)=0` and the cell was green with five claims asserted, because the expect read the player
holding the letters. The rule: write `act.p` and `expect.pN` with the same N, and read the printed line back - if
the print and the verdict disagree, the cell is the problem, not the engine.

## The spirit reader answers for a Spirit Message, not for the mark

`pP.spirit.Z` used to ask only `is_spirit_monster`, which is the sanct mark on the zone plus "not the field zone".
Measured on `dsj_final_counts_monster_letters`: a Joey cell that tried four Destiny Board placements in one turn
left zones 1-3 holding filler Traps and still carrying the mark, so the reader answered true for a filler while
the engine answered `final = 0` - and the engine was right. The reader now also requires the zone to hold one of
1541..1544, which is what every cell asserting it means. No existing cell changes: the only cells that assert a
spirit are the nine in `dark_sanctuary.json`, `ds_joey.json` and `ds_spirit_selftest.json`, they assert it on a
real letter, and the selftest stays green both ways.

The mark on a filler is unreachable in real play and is recorded here as hardening only: with one placement the
only mark is on the real letter (measured), and the filler marks need four placements in a single turn, which
Destiny Board does not allow. No engine change was made for it.

## Harness lineage: which md5 is which (2026-12-08)

Measure against the shipped build, not a detached worktree. Two checks, and they catch different things: confirm
`config/version` in `game/project.godot` reads the current release (v1.3.7, tree `48abf241` at the time of writing),
and confirm `tests/duel_harness/duel_harness.gd` is the md5 the pin announcement names. A worktree 151 commits
behind reports v1.3.5, and its numbers describe a build the player is not holding. The harness md5 catches a tree
sha that moved while the harness did not (`f41af2a5` carries the same harness as `9ac3369a`); the version string is
the one a reader can see in the corner of every screenshot, so a frame that disagrees with it is self-evidently
stale.

Take the number from the pin announcement rather than from this file. One dated fact, not a claim about now: as of
2026-12-09 the shipped harness was `9ac3369addf75fcd8eb81c91fc9f6c1d` at 15,204 lines. The announcement is the
source; a md5 written into prose goes stale the moment a harness patch lands, and the harness changed twice in an
hour on the day this was written, which is why this paragraph carries no "current" number at all.


One census md5 is current: `a81aaa88`, on top of the shipped harness at `5d37d639` (`4eeab60f`, 12877 lines), which carries the setup clear. The census builds below it are named so a second census md5 cannot appear without a reason next to it. The census differs from the shipped harness in the CENSUS only; the duel path is the same code.

| md5 | lines | what it is |
| --- | --- | --- |
| `4eeab60f2d79313178d26666669b08e1` | 12877 | the shipped duel harness at `5d37d639`, which carries the setup clear. Use it to run cells. |
| `a81aaa883a823d40957c4d245054bcbd` | 12939 | the census harness, branch `corpus-repair-3-pf08pf13` HEAD, rebased onto the setup clear `5d37d639`. Use it to census the corpus. Branch not on origin: origin carries `corpus-repair-3` and `corpus-repair-1-2` (checked 2026-12-14), so the name alone will not resolve. |
| `75914a0fb086b1a892a0f491182352d5` | 12915 | the earlier census build, cut from `6053f299` before the setup clear. Superseded: a census on a tree without the setup clear marks cells unjudgeable and counts them as failures that are not failures. |
| `34b569224d2c1c97ef0da3d65f218ce2` | 12907 | the first census build, commit `910f9d56`. Superseded by `75914a0f`, which adds the standalone pack line and the denominator. |

What the census harness adds:
- **PF12 is UNVERIFIED when the engine's two card tables are not both reachable.** It no longer falls back to `extra_cards.json` (the custom pack) and `arabic-cards.json` (a translation table). Those are not the card table; treating them as one refused 29 cells whose cards the catalogs simply do not enumerate.
**When you do read the catalogs, two things bite:** the catalog is the MERGED pair - `common/db/cards.json` (1,114 rows) plus `game/assets/cards/extra_cards.json` (917 rows, which is where every 2500+ card and its own `ara` description live) - and `translations/arabic-cards.json` is keyed by INTERNAL_ID, not by the pack's `index`: key 1115 is Nimble Momonga there while internal_id 2500 is Obelisk, so an Arabic lookup by index returns a different card's text with no error at all. Measured 2026-12-14 while auditing the printed-text comments in `custom_effects_monsters_1.gd`.
- **A pack-named count, printed on its own line and on the verdict line.** `ids`, `cells_unnamed` (cells declaring at least one id CardDB cannot name), `cells_all_unnamed` (cells whose every declared id is unnamed), and the distinct unnamed ids ranked by cell count, top 20. A fragment pack prints `ids=-1 ... UNVERIFIED` rather than a confident zero.
- Nothing is refused for declaring an unnameable id. It is counted, so the corpus keeps running while the pack question is open.

Rule: **any lane that needs the census takes this branch; do not re-apply the patches to your own fork.** If a second census md5 shows up, say why before using it.



Runs card effect code against a real duel state without a phone or UI. Lives in `tests/`, which
`export_presets.cfg` already excludes from the APK. It needs the original game data on disk; that data
is never committed.

## The corpus audit list is a map of structure, not a clean bill of health (2026-12-09)

CORPUS_AUDIT_RANKED.md and CORPUS_AUDIT_RANKED.tsv rank 554 of 3,487 cells (322 of 774 scenario files) whose asserts cannot,
by structure, tell a working card from a broken one. The other 1,737 are **not caught by these rules**. That is not
"verified". A cell absent from the list may still pass on nothing; the list only names the shapes a static read can see.

Where the method failed, kept here so it is not rediscovered:
- **Eight cells run with the act removed proved nothing.** The idea was to confirm "every expect is already true on the setup
  board" by running the cell with no act. All eight came back RED, because the harness takes a guard on an act-less cell.
  The setup-satisfied class (T4) is therefore static only, and it is not proof that a cell cannot fail: a survival claim
  fails if the act breaks it.
- **178 text hits for "no answers where a prompt is expected" were false positives** (a name or note that says choose, pick
  or may). The ones read were cells that script their answers in another runner's `script` field, or cells that need none. Not ranked.
- **31 text hits for "expects that match the bug" were false positives** (cells that record a defect correctly, or fixed
  regressions). Not ranked.
- **411 Core cells with act.p on one player and every expect on the other** were not ranked: the ones read were correct
  (attacks, damage, steals). The check is listed for Joey cells only (T5, 58 cells), as p-flip candidates.
- The reliable signal for an unanswered prompt is the run's PUMP GAP line, not text. Only a full X11 run gives it.

## Rig traps: twelve ways a run looks fine and measures the wrong thing (2026-12-09)

Every entry below was hit today by a lane that got a plausible result out of it, and three of them print no error at all. Each entry ends with the line that tells it apart from a real result, because this list is read by someone looking at a log, not by someone reading the file front to back.

**THE PATTERN, AND IT IS WORTH READING BEFORE THE LIST: MOST OF WHAT LOOKS LIKE A CARD DEFECT IS THE RUN.** Measured over
one night (2026-12-11/12): seven findings that looked like product defects were the run, the reader, the board or the
budget, and one was a real card (3254, found by a cell built to the printed text). The three below - a tree with no import cache, a step's two frame budgets, and a fixture
that names its engine - are the same shape as each other and as most of this list: a working thing that looks broken.
When a run surprises you, check the fixture and the invocation before the card.

1. **`git fetch origin build-135` fetches a TAG, not the branch.** A tag named `build-135` exists and the bare name resolves to it, so the fetch succeeds, prints nothing, and leaves the tree without the commit `ls-remote` advertises for the branch. Distinguishing line: `git ls-remote origin build-135` does not match the sha your tree is on. Fix: fetch the sha, or the exact refspec `refs/heads/build-135:refs/remotes/origin/build-135`. Never fetch by a bare name, and print the sha you measured on next to the counts.
2. **A missing `.godot` cache reads as a slow tree.** Godot spends the whole timeout importing and the log holds the banner and nothing else. Distinguishing line: rc=124 with no `== FILE START`. AND THE TAIL IS NOT ALWAYS EMPTY: a tree with no cache can also run far enough to throw a repeating `SCRIPT ERROR` from an autoload (`autoload/platform_input.gd:155` was the one measured 2026-12-11) every frame, so a log whose tail names an autoload and carries no `== RUN` line is this trap and not a broken project. One `--headless --import` before anything else fixes both forms. Fix: let the tree import once, or copy a `.godot` from a tree on the same pack, before timing anything.
   MEASURED AGAIN 2026-12-16 on a fresh worktree: the run died on `_screen_host` at `platform_input.gd:155` and printed
   NO `== CELL` LINE AT ALL, so it reads as a fixture that measured nothing rather than an environment that never started;
   copying `.godot` in from an existing clone made the same fixture run GREEN on the next attempt. A lane chased it for two
   runs. If a run produces no CELL line, check for the autoload error before blaming the cell.
   THIRD CONFIRMATION 2026-12-19: same shape again on a fresh worktree - zero `== CELL` lines, rc=124, the tail repeating
   `_screen_host` at `platform_input.gd:155` - and copying the 68 MB `.godot` from the main checkout made it boot.
3. **`--path .` from the repo root.** The harness scene is not there, the run never starts, and it looks exactly like trap 2: banner, then rc=124. Distinguishing line: also no `== FILE START`. Fix: `--path` the directory that holds `project.godot`.
4. **`--headless` answers prompts.** A cell that declares answers, or that expects a window to stay open, gets its window answered by the engine, so the same cell can read RED under X11 and GREEN under `--headless`. Distinguishing line: `AUTO-ANSWERED PROMPT` in the log, or a non-zero `headless_prompt_cells=` in the trailer. A RED that moves RED to GREEN under `--headless` is not a green.
5. **A fetch by name lands behind.** Even with the refspec, a tree fetched by name can sit one or more commits behind the tree the patch lands on, and nothing in the log says so. This is the likely cause of greens that did not survive the move to the tree they landed on. Distinguishing line: the sha on your run line is not the sha the ship lane names.
6. **Two lanes in one worktree.** A shared path can carry another lane's modified files and deleted fixtures, and a `git commit -a` anywhere in that box sweeps them into a commit whose message is about something else. Distinguishing line: `git status --porcelain` lists paths you never touched. One worktree per lane, named after the lane.
7. **One Godot at a time.** The harness refuses a second concurrent run and prints the guard line. Distinguishing line: rc=3 and no `== GODOT-GUARD` pass line. A refusal is not a result.
8. **`zone -1` means the prompt was never answered.** A board that ends with `zone -1` plus a PUMP GAP measured a question nobody answered. It does not mean the summon failed.
9. **A face-down monster declared for the opponent lands face up.** The engine's placement handler carries the bit for either player, so the drop is between the fixture and that call. Distinguishing line: `FIELD CHECK up=true` on a card the fixture declared with `c=11` at `p1`. Reported by the card defect lane: 2691 YZ-Tank Dragon needs a face-down monster in the opponent's zones and cannot be tested until this is fixed.
10. **A one-sided `field` array aborts the handler.** `field: [[...]]` with no second player dies with "Invalid access of index '1' on a base object of type: 'Array'" at act time, and the cell is recorded ABORTED, neither green nor red. Write both sides: `field: [[...], []]`.
11. **A list pick nothing consumes.** If the effect opens no list window, `list_picks` is never popped and the cell PUMP GAPs on a declaration the engine never asked for. Measured on 3641 Destiny HERO - Celestial: with `list_picks` removed and `answers` kept the cell is GREEN, asserted+6, board banish=[3622, 3641] and two cards drawn. Before declaring a pick, find a cell that already consumes one for that effect family; `leg_all.json` :: `ctd_grave_banish_add_normal_trap` is the grave-activation precedent.

12. **A tree that does not parse looks exactly like a slow tree.** A GDScript parse error aborts the run before the first `== FILE START`: rc=124, the banner, and nothing else - no error line that names the script, no trailer. Distinguishing line: no `== FILE START` and no trailer at all. **What to do:** if a run produces no `== FILE START`, check that the tree parses (one cell, any fixture) before assuming it is slow. Measured 2026-12-09: a misplaced refusal check produced "Identifier p not declared" in the parse log, and the run that followed looked identical to trap 2.

13. **A GY-activation cell whose witness card sits in the wrong player's pile.** `"deck_top": [[], [3910]]` puts the card in player 1's Deck; the effect asks player 0's Deck, `can_activate` answers false, and the run prints `GY_ACTIVATE card=3901 pile_i=0 candidates=[]` - the exact line a card with no branch prints. Distinguishing line: `candidates=[]` on a card that IS already in `GY_ACT_IDS` is a fixture question before it is a code question, so check the seat before you check the code. Hit 2026-12-11 on 3901, and it cost two runs: the first was the wrong seat, the second lost its control.

14. **A control that claims a card the fixture never places is refused, not run.** The pre-flight prints `!! FIXTURE REJECTED (nothing measured) ... card 3901 is in no declaration` and the cell counts as `not_run`, so the arm silently disappears from the file's result and the file looks like it simply has one fewer cell. Distinguishing line: `declared=2 executed=1 ... rejected=1` in the PRE-FLIGHT VERDICT and `not_run=1 ["<cell name>"]` in the CHUNK line. Place the card the claim names somewhere in the fixture - the GY is enough - even when the whole point of the control is that the card is not in the Deck.
15. **A fixture whose cells name JOEY is refused on the default engine.** `wedju_2680_millennium.json` on the default engine: every cell `REFUSED (R-GA: guards=1 arms=0 :: a guard fired and not one assertion was ...)`, the control included; the same file with `--game=joey`: GREEN. Measured 2026-12-11 at 7673eb1d. Distinguishing line: R-GA with `guards=1 arms=0` on a file whose scenario names say joey - a run-configuration error, not a dead cell. A sweep that scores it as a refusal reads a whole file as a corpus of dead cards.
16. **A step has TWO frame budgets, and raising the one you know about cannot fix the other.** `frames` (`stp.get("frames", 200)`) is the step; `answer_tail_frames` (default 120) is how far the step will extend itself when its frames run out with answers unconsumed. Past `frames + tail` it prints `ANSWER TAIL ... the end-of-cell pump will take them` and the pump answers. Distinguishing line: the `ANSWER TAIL` lines name which budget ran out. Measured cost: a lane raised `frames` from 120 to 3200 in six runs and saw the same flag every time, because the tail was never armed for its scenario-level answers at all.

17. **A DELTA COUNTS ONLY WHERE BOTH ARMS PRINTED THE SAME NUMBER OF CELLS, AND A FILE THAT FAILS THAT IS PARTIAL, NOT MEASURED.** The comparison unit is a file's cell list, not its file name. Before any verdict is called a mover, compare the two arms' cell counts. If they differ, or either arm printed no `== CELL` line at all, the row is PARTIAL: it has no verdict, it is not a non-mover either, and it must be re-run at a cap that lets it finish. Distinguishing lines: `NOCELL` (the run was killed before it printed a verdict - delete that row, or a resumable runner skips it forever), and `== FILE END ... declared=N executed=N` with `executed < declared` (the fixture declared cells the run never reached). Measured cost, 2026-12-13/14: `cact_tick_2702_marauding_captain` was reported as a RED-to-GREEN mover from a 1-of-2-cell AFTER arm against a full BEFORE arm, and at the same cap both arms read `GREEN,REFUSED`; `continuous_spells_5`, `cpu_spell_bars` and `cpu_spell_hand` were inside a "38 files countable" figure that became 30 once the truncated rows were dropped. A truncated arm against a full one is not a comparison, and a mover found that way is an artefact of the cap. Print both arms' cell counts next to every mover.

19. **`auto_answer` DOES NOT ANSWER THE ASK - IT REMOVES IT, AND THE EFFECT THEN RUNS** (measured 2026-12-19). `custom_duel_ops.gd:6568` refuses the custom ask whenever `auto_answer != -1`, and `optional_effect` (`custom_duel_ops.gd:7880-7882`) then takes its `body.call()` branch: with the field set the question disappears and the effect resolves as if accepted. So a cell that sets `auto_answer` expecting a card NOT to resolve is measuring the fallback, not a suppression - and a cell that sets it expecting the ASK not to open is correct. Question versus effect: the field changes which questions are asked, never what an effect does. Measured on 3986's absence arm, where the Field Spell reached the hand with the old field set, and on a three-cell sample where removing the field moved one cell from GREEN to REFUSED (R-UA) rather than to RED - a green that depended on the field, not on the card.

20. **A CELL THAT SETS `auto_answer` AND DECLARES AN ANSWER CAN LOSE ITS VERDICT WHEN THE FIELD IS REMOVED** (measured 2026-12-19). Trap 19 says the field removes the ask rather than answering it; the consequence for a cell is that its declared answer becomes unspendable. Nothing about the card is accused either way - the field hides the question the answer was written for, so the verdict the cell prints is the instrument's, not the card's. Measured on 20 cells, sampled from the 121 in the corpus that both set `auto_answer` and assert an absence (population: 1,482 scenarios set the field, 1,430 of those carry a claim, 121 assert that a `has`/`field`/`grave`/`deck`/`hand`/`banish`/`gy` key is false). Six of the 20 change verdict with the field removed and none change toward RED: `drain_hero8_clause2`, `final_geas_3978`, `hero3182_miracle`, `hero3212_search` and `hero3220_clause4` go GREEN to REFUSED (R-UA), and `hero3203_atk` goes RED to REFUSED. That last one is the worst of the three outcomes and the one a later lane is most likely to mistake for a pass: the as-is run was ACCUSING the card, and the run without the field measures nothing, so a reader of the second alone sees "nothing measured" where the first said "the card failed". The other fourteen do not move - ten keep their verdict in both arms, and four read UNMEASURED in both, which is no verdict to lose. Two further cells from the same selection (`hero3223_c0_legality`, `hero3224_c0_legality`) hung at a 52 s cap in both arms and are excluded rather than counted as non-movers: a hang is not a non-mover. A cell that needs both an engine dialog answered and its own custom ask measured should answer with `engine_ans` and leave `auto_answer` unset, so the ask stays visible to the cell that exists to measure it.

21. **FALSIFY THE CLAIM ON A REAL FIXTURE AND READ THE BEFORE VERDICT - IT TELLS YOU WHICH CANDIDATE IS A BUG AND WHICH IS NOT** (measured 2026-12-19). A text scan of a dispatch loop produces candidates, and almost none of them are what they look like. Before patching anything, take the suspected site, break its claim on a real fixture, and read the verdict the harness already prints for that cell: SETUP means the claim never counted, so the site is ELIGIBLE and the hole is real; RED means the claim was already counted and the failure was reported, so the site needs nothing; REFUSED means the cell never reached the claim, so the SITE IS UNJUDGED AND NEEDS A DIFFERENT WITNESS - it is not evidence the code is wrong and it is not evidence the code is right. Worked example, the SETUP-bucket row: eleven candidates from a scan of the step-op dispatch, one eligible. Eligible: `window`, falsified to SETUP and fixed by 0005 (c444cc1d), confirmed on the cell that motivated it. Already counted, RED when falsified: `expect_fd` (`hero_3270_iceedge`, a claim pointed at a zone with no Set card - RED on clean main because that branch increments `_asserted` and still reaches the end-of-loop accounting by another route, which is exactly what reading a branch cannot show you); `direct_attack` (`lane_hi_direct_attack_396`); `st_menu` (`bth_set_attack_1`, `mask_has` 8 -> 1); `sweep_probe` (`qp7_setup_clear`, label -> an impossible value, with the SWEEP line showing the falsified label reaching the op, so the claim really was evaluated and really failed and the verdict was still RED). Unjudged and left named so nobody later reads them as cleared: `standby_probe` (`kitab_1096_core`, `expect_ret: 999`, REFUSED R-AB) and `sample_pos` (`llb_stop_arm`, `expect_flips_max: -1`, RECORD - a record-only cell that never carries a verdict). Excluded by reading, legitimately: `destroy` (`bf_3618_c2b`), whose step is `{"op":"destroy","p":0,"z":0}` with no claim key at all, so every failure in that branch is an operational error - the class that must keep landing in SETUP. Reading is legitimate here because what is excluded is the PRESENCE OF A CLAIM, not the reachability of an accounting path. Deferred for want of a fixture: `extra_mark` (no cell carries `expect_summonable`) and `pile_menu` (none carries `expect_list_rows`) - a site with no user can wait. Dropped: `mask`, because one path already calls `_check_expect(eng, stp)` at `duel_harness.gd:14790`. The ratio is 11:1 and it is the point of the trap: the finding is smaller than the enumeration and better - the hole is one op's shape, not a corpus-wide class, and the instrument is sound everywhere else that could be tested. Reading finds candidates; only a falsified run turns a candidate into a fact.

18. **Before you assert on a value, check that the op you are using can change it.** A witness that cannot move in either arm is not a witness. Three forms of the same mistake, all hit on 2026-12-13/14: a key that is already true before the act, a printed line that is not a verdict, and an assertion the op makes unreachable. Measured cost: the first cut of `spd1_coverage.json` asserted `p1.hand.has:2598 true` on a `hand_activate` step, but that op writes the activation words directly (`duel_harness.gd:12103-12126`: it prints the mask and asserts its bits, then writes action 3 into `0xa13408` with loc 11 and the hand index, and the handler runs) and never asks the gate, so the card left the hand in both arms and the guard-PRESENT arm read RED on the witness alone. The mask bit that same step asserts is the value that moves: 0x10 with the guard, 0x18 with it deleted. An op that goes through the legality gate instead is a capability row, not a fixture edit: an op written to make one cell pass is an instrument proving itself.

### Where the pump is called, and why a branch can still forget it

The pump is not a property of an act kind. Sixteen call sites call `_pump_choices` or `_pump_live`, and they split two ways: the ones inside a specific branch (`kh_chain`, the `p16_steps` step loop, `ai_battle`, `st_native`) and the one at the end of `_check_expect` (duel_harness.gd:12222) that every other cell reaches. That is why no kind can be classified as "opens no picker", and it is also why a branch that opens a picker and forgets to pump is still possible: the branch has to call the pump itself, and nothing structural makes it.

### Recipe: contact fusion

`act: {kind: "core_hand_action", loc: "fusion", action: 10, pile_loc: 12, pile_card: <the fusion monster id>, post_frames: 300}` with the materials in `field`. Measured on 2691 and the shape the 2687 cell already uses.

### Recipe: battle destruction

`act: {kind: "battle_destroy_flow", dp: 0, dz: 0, ap: 1, az: 0}`, where `dp`/`dz` is the destroyed monster and `ap`/`az` the attacker. `deck_top: [[61],[]]` puts a named card on top of the deck so a search has exactly one legal answer.

## Before your first run: the `.godot` class cache, and two act traps

A fresh clone or a fresh worktree has no `.godot` class cache, and the failure does not look like a cache problem. The autoloads die with `Identifier BuildInfo not declared`, `Could not find type Layout`, `ArabicDialogs`, `NativeClock`; the harness never starts; the run looks like a hang with no `EXIT` line, the same shape as the rc=124 trap where there is no evidence either way. One pass of `godot --headless --path game --import` builds the cache in about 22 seconds and everything runs.

The `special_summon` act is gated on the card's own custom special-summon handler, so it refuses a card that has no handler and refuses a vanilla, leaving the card in hand. A route that is definitely not a Normal Summon is `ss_prims` with `{"do":"by_id"}`. And a card that needs tributes cannot be Normal Summoned by a cell without opening the tribute dialog, which ends the cell as PROMPT LEFT OPEN: the cell's fault, not the card's.

## Run

```
godot --headless --path game res://tests/duel_harness/duel_harness.tscn -- \
    --data=/path/to/data \
    --scenarios=res://tests/duel_harness/redeyes.json \
    [--only=<text in scenario name>] [--game=yugi|joey]
```

### A LANE BOX WITH NO GODOT: THE WHOLE RECIPE, MEASURED 2026-12-16

Four lanes said this week that they could not verify anything because there was no runtime on their box. There is
one, it costs about four minutes to stand up, and it measured field-spell cells on `main` at `970a6af` with
instrument `c6638721b7444cd0f99bfc37869aeac8` (23,728 lines). This is the recipe, in the order that works.

1. **Engine.** Godot 4.7.2 stable, linux x86_64, the same URL `.github/workflows/harness-delta.yml` downloads:

       curl -sL -o /tmp/g.zip https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
       unzip -q /tmp/g.zip -d /tmp/godot && chmod +x /tmp/godot/Godot_v4.7.2-stable_linux.x86_64
       /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 --version   # must print 4.7.2.stable.official...

2. **Import once per clone.** `--headless --path game --import`, about 100 s on one core. Skipping it is the
   autoload parse-fail described two sections up.

3. **Data pack: THE REPO ROOT IS A WORKING PACK.** No `/tmp/data_full` is needed. `--data=<repo root>` loads
   `common/bin/card_id.bin` (md5 `00129527721aa4f71e1d8e5e519029f9`, the same pack the pack table above calls the
   one that runs fixtures) and `common/duel/yugi_image.bin`. The run's own `== PACK` and `== HASHES` lines print
   both; quote them or the number is not comparable.

4. **Run**, from `game/`:

       xvfb-run -a -s "-screen 0 800x600x24" /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 --path . \
           res://tests/duel_harness/duel_harness.tscn -- --data=<repo root> \
           --scenarios=res://tests/duel_harness/A.json,res://tests/duel_harness/B.json

   `xvfb-run` exists on the lane box, so prompt cells run too; `--headless` still refuses them.

5. **Cost, and the cap that shapes every plan: SIX TO EIGHT CELLS PER CALL.** Measured on the box above: ~10 s
   engine start plus 10-16 s per cell, so eight damage-window cells finished in 105 s while seven mixed cells hit
   the same ceiling. A detached run is killed the moment the bash call returns, and a call caps at 120 s. Two
   consequences: a sweep larger than eight cells is several calls, and a batch killed mid-file leaves verdict lines
   with no `== CELLS declared=` trailer, which by the rule above is not a measurement at all.

### `--only` IS CHEAPER THAN A FILE WHEN THE FILE CAPS OUT (measured 2026-12-16)

A single cell under `--only="<text in the scenario name>"` costs about 20 s against the 25 s engine start, so three
cells in three `--only` runs took 57 s while the same three, inside their files, took 85 s and the files hit the run
cap before reaching them. When a file holds ten cells and only the last four matter, `--only` is the way to reach
them; when the whole file matters, one merged `--scenarios` run is still cheaper than one run per cell. The filter
prints `filter_skipped=` on the CELLS line, so a filtered run states how many cells it did not judge - a filtered
cell is not a missing cell.

### A fresh worktree does not boot until `--headless --import` has run once (measured 2026-12-10)

A new worktree has no `.godot` import cache, so `BuildInfo`, `Layout`, `ArabicDialogs` and `NativeClock` are
`class_name` scripts with no global class registry yet: every autoload fails to parse (`Identifier "BuildInfo" not
declared`, `Could not find type "Layout"`), the run hangs on a half-loaded tree, and it reads exactly like a broken
release. One import pass builds the cache and the tree runs normally:

    xvfb-run -a -s "-screen 0 800x600x24" <godot> --headless --path . --import    # ~20s, then:
    stdbuf -o0 -e0 <godot> --path . res://tests/duel_harness/<scene>.tscn -- --data=<pack>

Measured on a fresh worktree of release/1.4.1 at 9b5154d1: every autoload parse-failed before the import and the
same tree ran `lane_fz_2649_pick.json` to `2 scenarios, 2 failed` after it.

### NEVER run the harness without `stdbuf -o0 -e0` (rig rule, 2026-12-10)

Godot buffers stdout when it is redirected to a file, so a run that hangs or is killed takes its whole log with it. A
lane lost a 280-second run that way, with not one line of evidence left. Prefix every run:

    stdbuf -o0 -e0 <godot> --headless --path . res://tests/duel_harness/<scene>.tscn -- --data=<pack> > log 2>&1

Proven rather than assumed: under `stdbuf` the same cell killed at 25 seconds by PID left 11 lines including arm 3's
PRINT; without it, two lines and nothing usable. It matters most for exactly the runs where evidence matters most - the
ones that hang.

### One Godot at a time, and what a dead renderer looks like (ported 2026-12-14)

Three run rules from the peer lane's harness runbook, kept as rules and not as a mechanism, because nothing in this
harness holds them for you: a lane that forgets the wrapper gets no protection and no warning.

1. **Wrap every start in the lock.** `flock -w 600 /tmp/duel_harness-godot.lock <godot> ...` (or `flock -w 600 <lock> -c '...'`). One Godot at a time. The harness's own `GODOT-GUARD before run: no other Godot process alive` line is a *reading*, not an exclusion: two starts that overlap both print it before either has taken the box.
2. **`pkill -f Xvfb` before a batch.** A display left behind by a killed run is what the next run's renderer inherits.
3. **`Could not preload cursor_wave.gdshader` means the renderer never came up.** It is not a bad tree, not a stale cache, not a missing import: it is a display or a driver that failed to initialise. Kill the run, clear Xvfb, start again under the lock. Re-importing the tree to "fix" it costs 20 minutes and changes nothing.

4. **Batch size decides whether an interrupted run leaves anything attributable.** A merged `--scenarios=a.json,b.json,...` batch loads every fixture's scenarios before the FIRST `== FILE END`, so a slice killed mid-batch prints verdict lines and finishes no file: at `--batch 20`, a 105-second slice finished ZERO files; at `--batch 2` the same slice finished two. Count progress in `== FILE END` lines, never in minutes, and run long passes at a small batch when the box will interrupt you (2026-12-16, corpus gate).

The peer lane measured the pair: two locked concurrent starts came up clean, and the same overlap without the lock
produced the preload failure. The failure is silent in the verdict - a run that never got a renderer prints no `CELL`
line at all, which is the same shape as a hang.

**And the cache, measured here rather than inherited (2026-12-14).** A fresh clone of this repo at `1963080c` had no
`.godot` cache. The first run parse-failed every autoload (`Identifier "BuildInfo" not declared`, `Could not find type
"Layout"`, `ArabicDialogs`, `NativeClock`), printed no `CELL` line, and grew a 9 MB log of `_screen_host` errors: it
looks exactly like a broken release and it is nothing of the kind. One `godot --headless --editor --quit --path .`
(about 50 seconds on this box; the section above says `--headless --import`, which is the same pass) fixed it, and the
same tree then ran `hero_2683_pick_pair.json` to `2 scenarios, 2 judged_passed, EXIT code=0`. Read that before you
report a tree as broken: the cache is a precondition of the instrument, not a property of the engine.

### A COPIED `.godot` IS THE SAME TRAP AND IT IS QUIETER (measured 2026-12-16)

The two sections above describe a worktree with NO cache: every autoload parse-fails at once, nothing runs, and the
log is a wall of errors. A worktree whose `.godot` was COPIED from a tree at a different commit is the same trap with
the evidence removed: the cache exists, so the tree boots, the cells run, and the only sign is one line per run -

    SCRIPT ERROR: Parse Error: Identifier "UpdateFormat" not declared in the current scope.
              at: GDScript::reload (res://autoload/patch_boot.gd:199)

That is not a product defect and it is not on main. `class_name UpdateFormat` is at `core/update_format.gd:1` and
resolves through `.godot/global_script_class_cache.cfg`; a cache copied from an older commit simply predates the class
and does not list it. Measured on one tree, a fresh worktree of f7b1371, three ways:

- no `.godot` at all: 10,817 `SCRIPT ERROR` lines in 45 seconds (rc=124, not one `== RUN`), starting with UpdateFormat,
  then `BuildInfo`, then `Layout` - the wall the sections above describe.
- after `godot --headless --path . --import` (the cache then lists `UpdateFormat`, `grep -c` = 1): 0 `SCRIPT ERROR`
  lines, 2 cells executed, rc=0.
- `.godot` copied from a tree on another commit (`grep -c UpdateFormat` in the cache = 0): the cache exists, the cells
  run normally, and exactly ONE parse error is printed per run - the quiet shape.

So: import the worktree itself before you read any log out of it, and never copy `.godot` across commits. And when a
log names a `class_name` that "does not exist", one line settles whether it is the code or the cache:

    grep -c <ClassName> .godot/global_script_class_cache.cfg     # 0 means the cache, not the release

A lane read that one line as a product defect and cost a build ten minutes. A false product defect is as expensive as
a false green, in the other direction.

### AN ENGINE PRIMITIVE'S RETURN VALUE IS NOT EVIDENCE THAT THE BOARD CHANGED (measured 2026-12-16)

`CustomDuelOps.special_summon_by_id` returned 0 for a card id the duel does not hold, and had written a 65535
placeholder into the first free monster zone - the step printed `SEQ ss_by_id p0 id=999999 ret=0 zone=-1` against a
field of `0: "65535@0"`. A cell, or an op, that reads the return value alone calls that a successful summon and then
measures a board that holds no card.

So after a primitive that is supposed to move a card, READ THE BOARD for the card - the zone, the pile, the face-up
bit - and charge when it is not where the primitive claims to have put it. That is what the `ss_by_id` step does: it
looks for the card in the player's monster zones and raises `seq-ss-by-id-engine-did-not`, and its print carries both
`ret=` and `zone=` so a reader can see which one disagreed.

The same shape runs the other way: a primitive that returns 0 and changes nothing is indistinguishable, from the
return value, from one that succeeded. The board is the witness.

### Which banish route a cell drives (rig rule, 2026-12-09)

A row whose subject is what happens when a card is banished needs at least one cell through `route: "engine"` on the
`field_banish` act. Destruction, protection and ATK rows do not: nothing about them depends on this.

The two routes differ in bookkeeping, not in outcome, and the difference has already hidden one defect. `route: "custom"`
(the default) is `CustomDuelOps.banish_zone`, which calls `note_banished`, clears the zone state and runs the
`on_left_field` hooks. `route: "engine"` is the engine's own field removal `f54e340`, which reaches `f5443a0` with none of
it. 3090 D.D. Scout Plane's End Phase hook reads `was_banished_this_turn`, so on the custom route it returned and on the
engine route it stayed in the banished pile - and every cell that touched the row drove the custom route, so no verdict
could see it. Measured 2026-12-09: engine RED, custom GREEN, same board (`/tmp/sp_red.log`).

The pile-banish op (`banish_from_pile` -> `move_pile_card`) is the custom route by construction and has no engine
alternative today, so a cell that banishes from a pile inherits that blind spot and should say so in its note.

`--data` is the folder that holds `common/bin/card_id.bin`, `card_intid.bin`, `card_prop.bin`,
`card_pack.bin` and `common/duel/yugi_image.bin` (in the bundled pack these live under `res://data/`).
Exit codes, and each means exactly one thing: `0` every cell that ran was measured and passed; `1` at least one
judged claim failed (or a declared cell never ran, or a cell was refused, or a record-only cell raised events - the
`EXIT NONZERO FROM ...` line names which); `3` the run refused to start because another Godot was alive (below);
`4` no failures, and at least one cell was UNMEASURED. The last line prints the number and its meaning, so the tail
of a log is readable without this table. A run that exits 0 has no unmeasured cells.

### HARD RULE: every run line names the pack and its `card_id.bin` md5

A wrong pack does not fail as a pack problem. It fails as a card problem, which is why this is a rule and not a tip:

```
!! BOARD NOT LOADED: the fixture declares card(s) [3230, 2555] under field and they are ONLY in the deck - a card
   still in the deck was never placed, so every expect on it measures an empty zone.
```

That line reads like a broken fixture. It is a wrong pack: the declared cards cannot be placed from that pack, so
they stay in the deck and every `expect` on them measures an empty zone. Measured 2026-12-09, the same fixture on the
same tree, changing only `--data`:

| pack | `card_id.bin` md5 | what happens |
| --- | --- | --- |
| `/tmp/pk_bd` (6.3 MB) | `00129527721aa4f71e1d8e5e519029f9` | runs these fixtures |
| `/downloads/pocdata` (313 MB) | `928a0ad3daa058fd20037c77ccc3d72a` | every fixture dies at setup with `BOARD NOT LOADED`, including `yubel_3230_ep.json` |

So: write the pack path and that md5 into the run line every time. A run line without them cannot be compared with
another run, and a wrong-pack run sends a lane chasing a card that is fine.

Exit code 3 means the run refused to start: another Godot process was alive when it launched. 3 no longer covers a cell that was not
measured: that is 4 (see the exit-code table above), so a script that special-cases 3 is reading the process guard
and nothing else. The log then
holds the process table and no `SPEED`/`elapsed`/`TRAILER` line, so there is nothing in it to quote as a pass,
a failure or a cost. Kill the other Godot and run again. A run that ends with a Godot it did not start still
prints its verdict, but its timing numbers are stamped `CONTENDED` (`== TIMING CONTENDED`, `SPEED TOTAL ...
| timing=CONTENDED`, `elapsed=... CONTENDED`, `TRAILER ... | timing=CONTENDED`) and may not be quoted as cost.

## Scenario JSON

`hand`, `grave`, `deck_top`, `banish`, `fusion`: `[[player0 cards], [player1 cards]]`.

THERE IS NO `extra` KEY. A card written under `extra` is never dealt anywhere: the harness does not read it, and the
board print then shows `fusion=[]`. A Fusion Monster that Polymerization is meant to summon belongs in `fusion`.
Measured 2026-12-13 on 1003 Polymerization, 2570 Wildheart + 2555 Avian face up, 3205 Wild Wingman (whose materials
ARE those two): with `"extra": [[3205],[]]` the board printed `fusion=[]`, `ST_NATIVE hand_activate id=1003 mask=0x10`
with NO activate bit, and the cell read exactly like a card that cannot be activated from hand - a card defect that
does not exist. With `"fusion": [[3205],[]]` the same board printed `fusion=[3205]` and `mask=0x18`, bit 8 set.
`expect_can` and a step's `can` read `CustomCardEffects.can_activate`, which is the CUSTOM-EFFECT predicate: for a
native card that no custom family claims it returns false by construction, whatever the board. On that same board the
engine's own hand check said the activation was legal. When a cell needs to assert legality, read the engine's hand
mask (`expect_activate_bit`, bit 8) rather than `can`.
`field`: `[[{"card":..,"zone":0,"c":0}], []]` (zone 0-4 monsters, 5-9 spells/traps, 10 field; `c` as in DuelScenario).

TWO BOARD-BUILDING FACTS THAT COST A LANE FOUR RUNS ON 2026-12-17, both measured on `zz_obliterate_2622_lock.json`:

- **An S/T field entry is placed by taking the card out of that player's HAND.** A zone-5..9 entry whose card is not also in that player's `hand` is dropped at setup, and the cell dies with `FIELD ENTRY LOST AT SETUP` and `BOARD NOT LOADED` before its act runs - which reads like a card finding until you read the guard. The reason the trap cells in the corpus work is that 2521/2522 are the filler every hand already holds; 2610 and 343 were both dropped until they were declared in that player's `hand` as well.
- **`engine_draw` takes the card at the TOP of the deck, and a multi-card `deck_top` leaves the LAST-listed card there.** A claim that needs a specific card in hand after the act must list that card LAST: `deck_top [[19,20,343]]` delivered 343, `[[20,343]]` did not. When the card is not in hand the step falls back to the `effect` reader and prints `reader=effect`, which is the tell that the board, not the card, is wrong.
A FOURTH BOARD-BUILDING FACT, MEASURED ON `zz_3249_deck_or_gy.json` (2026-12-17, cost the HERO lane two runs):

- **A FUSION MONSTER SEEDED IN THE GRAVEYARD IS PUT BACK INTO THE EXTRA DECK BY THE RIG BEFORE THE EXPECTS ARE READ.**
  Measured: 3625 Masked HERO Dian seeded in the GY read `fusion=[3625], gy=[]` at cell end. So a fixture that needs a
  GRAVEYARD target must seed a MAIN-DECK card - the lane moved to 3256 - and a cell that asserts a fusion monster in
  the GY is asserting a board the rig does not keep.

AND THE MOST DANGEROUS OF THEM, BECAUSE IT FAILS AT THE WRONG CELL (2026-12-17, cost both standby fixtures a run):

- **A `static_expect_mutant` MUST SIT BEFORE THE CONTROL IT WITNESSES.** Put it after, and the preflight rejects the
  CONTROL with `[PF-STATIC-WITNESS] the named twin '...' sits at #4, AFTER this cell (#3)` - so the fixture reports
  "unmeasured controls" while every cell name is spelled correctly and the board is right. A lane reading that goes
  looking at the board. Reordering the two cells alone, with no content change, took both fixtures from 3 rejected
  controls each to `rejected=0, failed=0, broken=0, unmeasured=0`.

A THIRD RULE, FOR TOUCH, AND IT IS HERE BECAUSE FIVE INJECTION PATHS RETURNING ZERO WERE READ AS "THE INSTRUMENT IS BROKEN"
AND WERE ACTUALLY FIVE PRESSES IN THE WRONG PLACE (2026-12-16, corrected the same hour):

- **MOVE THE POINTER, ASK `get_viewport().gui_get_hovered_control()` WHICH CONTROL IS UNDER IT, AND PRESS ONLY WHERE THE
  ANSWER IS THE CONTROL YOU MEANT.** `get_global_rect()` on a button inside the hub's rebuilt content is about nine pixels
  off in y, which is exactly the difference between the Button and the `VBoxContainer` above it: a press aimed with the
  rect alone lands on the container and fires nothing.
- **A control the probe creates in its own tree is NOT a fair must-fire check.** It sits under the hub's full-screen
  layer, so it is never hit - the zero it returns says nothing about input handling. The hovered-control sweep replaces it.
- **An instrument that reports nothing and an instrument pointed at nothing look identical from outside.** When a tap
  sweep returns zero, the first question is what was under the point, not whether the input path works.

Cards are numeric internal ids or the English name of an extra card (ids 2500+). Original cards need ids.
`act`: `{"p":0,"card":..,"loc":"hand|field|st|grave|deck|banish","z":..,"kind":"activate|special_summon","ctx":{}}`.
`expect_can`: expected result of `can_activate` (or `can_special_summon`).
`expect`: queries such as `p1.lp`, `p0.field.0` (card id in zone), `p0.grave.has:81`, `p0.hand.count`.
Duels start in Main Phase 1, turn 1; override with `"phase"`.

The generic `kind: "activate"` route calls `CustomCardEffects` directly. It does not create an engine chain link,
so a green in `hero_ign.json` proves the effect body on that setup, not menu selection or engine chain execution.
`DIAG3224=1` enables local chain and dialog traces; leave it unset for ordinary runs. The `zone_tap` probe can
reach the chain's response prompt but has not measured a complete player dialog click. The rig cannot reach this
path, product status unknown. The separate `core_hand_action` `dlg_answer` helper sets `0xa13408 |= 2` by hand;
that write is synthetic input, not evidence of what the player's button does.

### The phase field, by name

`0xa133f2` bits 1-3 hold the phase. `custom_duel_ops.gd:6-11` names them: DP 0, SP 1, **M1 2**, BP 3, **M2 4**, EP 5.
The harness prints the name through `PHASE_FIELD_NAMES`, never the bare number. Two consequences worth knowing before
reading a cell:

- A Main Phase ignition effect is offered in M1 and in M2, so a cell that finds it absent in BP is showing correct
  behaviour, not a hole.
- The `next_turn` step writes phase 2 (M1) unless the step declares `"phase"`. It prints
  `phase M1 (default, fixture declares none)` so a cell that never chose a phase is visible as one. Measured: 843 of
  the 905 `next_turn` occurrences in the corpus sit in five sweep files and none of them declares a phase.

## What it covers

- `CustomCardEffects.can_activate`, `resolve_chain_link`, `can_special_summon`, `special_summon` on the Core engine,
  with real card tables, hands, field, GY, banish, LP, once-per-turn flags.
- The state after resolution (piles, zones, LP).

## What it does not cover

- The engine's own activation flow: chain building, chain responses, timing windows, triggers firing from real
  summons or battles, UI prompts and animations.

Two coverage blind spots, found 2026-12-10, both instrument facts and not card facts:

- **No cell in the corpus had ever driven a losing battle from p1's seat, and any cell that does measures the AI.** On
  p1's seat the battle machine does not fight the declaration: `duel_port_m.gd:1674-1690`, `f572340` state 2,
  `if p != 0 and not hot_seat:` asks the engine's own AI (`f57eb90(0)`), and either cancels the attack (`0x8035`,
  state back to 0, return 0) or fights the AI's own target from `0xa1344c`. A losing attack is one the AI declines, so
  it reads as "the declaration landed and nothing happened"; a winning attack from the same seat resolves, which is why
  a p1 witness can look clean. Measured both ways on one board: the same losing p1 attack cancelled with the flag
  absent and resolved with `hot_seat: true` (`ST_NATIVE attack result lp0=8000 lp1=7200 a114c0=0x31 p0field0=2708
  p1field0=0`). **Every p1-seat battle cell in the corpus therefore measures the AI's judgement, not the declaration,
  unless the cell sets `hot_seat`.** p0 never takes that branch, so a p0-seat cell measures the declaration, and the
  attacker's seat is part of what a battle cell declares.
- **To declare again in the same Battle Phase, use `bp_attack`.** The `attack`, `p_attack` and `direct_attack` steps
  all start in Main Phase and enter Battle Phase themselves. After an attack, `bp_attack` starts from the engine's
  existing Battle Phase, at attacker selection on p0's turn. It fails loudly outside that state and never writes the
  phase. Use `{"op":"bp_attack","p":0,"z":0,"expect_refused":false}` for a direct attack on an empty field, or add
  `"dz"` to select the opponent's monster zone. The op sends the same cursor/button input as `p_attack` and requires
  a fresh battle substate transition; stale flags from the preceding attack do not count. The companion `expect_refused`
  arm checks that the game did not accept the declaration. Assert the resulting LP or board separately.

**A staging key that does not fire in your act kind measures nothing, and it looks identical to a dead card.** The
scenario-level `mill` key is read in the `mill` block, which the `kind: joey_net` act runs over its two engines
`[ea, eb]`. In a single-duel `st_native` act that block never runs, so `"mill": 1` does nothing, the card never leaves the
deck, and the cell's red is the fixture rather than the card. Measured 2026-12-10 on 3187 Shadow Mist. What the tell
looks like: the cell declared two claims, the one about where the card should BE (the HERO added to the hand) failed,
and so did the one about where the card should have LEFT FROM (the graveyard). A dead staging key usually shows up in
the assertion about where the card ISN'T, because nothing moved at all, so read that assertion first when a red makes no
sense. The arm that works for a card sent to the GY is the `send_gy` STEP op (`CustomDuelOps.send_zone_to_gy`,
the engine's own send route and not `destroy_zone`), which is also the arm the printed text asks for when it says "sent
to the GY" rather than "destroyed".
- **A 300-frame attack step does not finish inside a 100 s call under llvmpipe.** Reported by the corpus lane,
  2026-12-10, on the sweep files: the step runs past the per-call cap, the file comes back with no CELL line, and that
  reads as a hang rather than as a slow cell. Run one file per call and treat a missing CELL line as unmeasured.

## Prompts need a display (xvfb), not headless

`res://tests/level_line_with_tier_cell.tscn` is one of these: under `--headless` it never finishes and a lane loses time to a red that is only an invocation. Run it under xvfb with a display, the same way as a prompt cell.

**A HEADLESS REFUSAL IS NOT A VERDICT, AND `xvfb-run` IS ON THIS RIG.** A cell that refuses with "needs a player
answer and this run has no display" has not measured the card; it has measured the invocation. Six prompt cells went
green the moment the dead-cards lane re-ran them under `xvfb-run -a`, refusal arms included - measured in that lane's
run, not in this one. So the shape of a trustworthy run is: a cell that cannot start its subject reports RED or
refuses BY NAME, and it never reports green - and the fix for a refusal is the invocation, not the cell.

Optional prompts (`ask_optional` -> `optional_text` / `optional_one_of`) are NEVER queued when
`DisplayServer.get_name() == "headless"` (custom_duel_ops.gd): the effect runs its automatic option instead. A
scenario that depends on a prompt therefore proves something else when it runs headless, and it used to pass in
silence. Run prompt scenarios as:

    xvfb-run -a <godot> --path game res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data --scenarios=...

## PROVISIONING A FRESH BOX: THE DATA PACK IS OBTAINABLE, FROM THE GAME'S OWN LAUNCHER

A fresh worktree has no pack: `git ls-files | grep -i pck` is empty and it must be, because
`data/common/duel/yugi_image.bin` is Konami's. It is a five-minute fetch, not a blocker, and the address is written
in the product: `scenes/launcher/content_setup.gd:53-55` (and `android_content_setup.gd:19`) names
`https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file`, and its comment says why it is a page and
not a URL (the `download*.mediafire.com` link behind it is signed and expires).

Measured 2026-12-12 on a box that had no repo, no Godot and no pack, start to first green cell in about ten minutes:

    curl -sL -A 'Mozilla/5.0' 'https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file' -o mf.html
    URL=$(grep -o 'https://download[^"]*YU_GI_OH_DATA.pck' mf.html | head -1)
    curl -sL -A 'Mozilla/5.0' -e 'https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file' -o /tmp/YU_GI_OH_DATA.pck "$URL"
    md5sum /tmp/YU_GI_OH_DATA.pck    # 25c970ccefa30bb49e661e3e05916ecd, 307,552,788 bytes - the md5 and size content_setup.gd:53 states

The pack is Godot's PCK v4 and needs no engine to unpack: 32-byte header (`GDPC`, version 4, 4.7.2, `pack_flags=2`,
`file_base=128`), then a u64 directory offset at byte 32 (NOT relative to `file_base`), then at that offset
`u32 count` and, per file, `u32 path_len` + name + `u64 offset` (relative to `file_base`) + `u64 size` + 16 md5 bytes
+ `u32 flags`. 8,336 files; the harness wants them under a directory holding `common/`, `yugi/`, `kaiba/`, `joey/`.
The pack that works is the one whose `card_id.bin` md5 is `00129527721aa4f71e1d8e5e519029f9` - a run prints
`== PACK card_id.bin md5=... path=...` on its first lines, so a wrong pack is visible before any cell runs.

Godot 4.7.2 is `github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip`
(sha256 `cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4`), and the class cache is built once per
worktree with `xvfb-run -a <godot> --path game --editor --quit` followed by `git checkout -- game/project.godot`
(`--headless --import` alone does not build it - RIG-NOTES 17).

**!! ROUTE TRAP: a prompt raised inside `net_destroyed` is queued and drained without the harness answering it.**
`net_destroyed` poses as the LOCAL machine of an online duel and answers through `CustomDuelOps.net_test_hook`,
which only sees a window that reaches the hook with its options; a window raised inside that route can be drained by
the drive loop with nobody answering it, and the cell then reads as a CARD FAILURE while the prompt was real.
`native_destroy` opens the same prompts synchronously and the ordinary pump answers them. Measured cost: a lane lost
a green to this before switching routes (2026-12-08). Until the pump is taught to answer prompts raised inside
`net_destroyed`, do not write a windowed cell on that route: use `native_destroy`, or declare `answer` / `answers` /
`pick_ids` / `list_picks` for `net_destroyed` and confirm the log NAMES the window it answered (`NET_DESTROYED ...`).
A cell on that route whose log shows no answered window is measuring the harness, not the card. Affected:
`net_destroyed`, and any act that poses as the network machine and answers via `net_test_hook`. NOT affected:
`native_destroy`, `joey_native_destroy`, `battle_destroy_flow`.

A scenario that needs a prompt declares it (`"needs_prompt": true`, or an act carrying `answers`, `expect_text`
or `dlg_ans`) and now FAILS with its name when the display server is headless. When a scenario carries
`answers` (0 = no, 1 = yes) and/or `list_picks` (row to mark in the engine's list window, default 0), the
harness answers every prompt and list window the act left open BEFORE checking `expect`, so the player-choice
path is exercised instead of the automatic one. The list window has no UI here, so it is closed by calling
`list_gone()` after `list_close()`. `battle_damage` fires
`on_battle_damage`, prints the prompts, answers them in order from `act.answers` and checks `expect_text`; the
opt-in `"carddb": true` key installs a CardDB stub so `display_name()` resolves without the game UI.
- The activated card itself is not moved to the GY by the harness (the engine does that in a real duel).
- Joey native engine: `--game=joey` places cards with `jfield` (monster from hand, `"down":true` for face-down), `jplace`, `jgy`, `jst`/`jst_up` (S/T), and flips with the `joey_flip` act. Write the scenario player in `expect`: `_rp()` maps it once to the engine player (`1 - p` on Joey, identity on Core/Kaiba), so a read uses the same player number as its placement. See `flip_joey_*.json`, `pick_joey_*.json`.
- `summon_post` / `gy_post` (`[[p0],[p1]]`): cards put on the field / in the GY after the deal through the effect ops.
- **THE FLIPPED DEFAULT, AND THE THREE WAYS IT BITES** (2026-12-29, all three measured on the trap-offer row). Joey fixtures write the SCENARIO player and the harness places it on the ENGINE player `1 - p`, so a card placed with `jst: [{"p": 1, ...}]` lives at engine p0 while the frame dump prints it under `P1`. Read the dump's P0/P1 as the SCENARIO's numbering, never as the engine's, or a seat that is right reads as a seat that is wrong. `"down": true` on a `jfield` entry is FACE DOWN and `"pos": "def"` is FACE UP IN DEFENCE: a gate that asks "not in attack position" is not satisfied by a face-down card, so a board built with `down` measures an empty clause (3104 Dark Mirror Force refused to activate on that board and activated on the `pos` one). And the `joey_battle` drive ANSWERS BY DEFAULT: every prompt gets YES unless the act sets `dlg_ans`, and a LIST pick (`declare_mode: "list"`, which `ask_pick` sends) gets row `pick_row`, default 0. A cell that leaves both unset is not neutral - it is a player who says yes to everything and takes the first option. State both when the answer is part of the claim.

## Special Summon audit scenarios (ss_*.json)

`menu_sweep` (both engines) moves each id from the deck to the hand and prints the hand-menu mask (Normal 0x1, Set 0x10,
Special 0xc00); `ss_menu_sweep_*` lists the custom/base Special-Summon-only cards. Joey uses `--game=joey` (engine player
is 1 - scenario player). `core_menu` / `core_hand_action` drive the Core hand mask and card-action handler,
`zone_probe` prints protection flags, `native_destroy` runs the native destroy primitive (Core). Needs `--data` as above.

## The sweep files (sweep_st_all / sweep_resume / sweep_2754 / sweep_2977 / sweep_t)

These cells are named "set-then-activate" and NONE of them activates anything: the script is
`require_st`, `set`, `expect_fd`, `sweep_probe` (label `set`), `next_turn`, `sweep_probe` (label `after`).
It Sets the card, reads the native on-field menu mask and the custom `can_activate` verdict, advances the turn,
and reads both again. The claim each cell carries is the board predicate on its own card's zone, on the
`next_turn` step: `p0.field.5 == <card>` for a Spell/Trap, `p0.field.10 == <card>` for a Field Spell (the engine
Sets those into the Field Zone, so their `expect_fd` names z=10). One CONTROL cell per file carries the same
board with the claim naming a different card id, and it must go RED.

**An `expect` on a `sweep_probe` step is counted and never evaluated.** The `sweep_probe` branch ends with
`continue` (:14149), so it skips the step-loop `_check_expect` at :15356: `_count_declared` counts the key,
COVERAGE reports `declared=1 evaluated=0 NEVER RAN`, and since 2026-12-20 (9c305453) the cell also prints
`== NEVER RAN [R-NR] ... :: REPORT ONLY` beside the GREEN, and is REFUSED (R-NR) under `--nr=refuse` - before that
landing the count was printed and no verdict read it. Measured 2026-12-07 with a
true probe cell and a false one, both green; the same claim moved one step earlier went RED. Put a step claim on
`set`, `next_turn`, `end_phase`, `send_gy`/`destroy` or `discard` - each of those calls `_check_expect` - never
on `sweep_probe`.

## Unified live expects (--control, --strict)

Every scenario kind goes through one `_check_expect` (state queries) and `_check_bool` (`expect_can`). A handler that
returns early without asserting gets a LATE check on the end state. Scenarios with no `expect` are listed as
UNASSERTED and are never a PASS (`--strict` makes them failures). `--control` flips every passing expect to a
deliberately false value and requires the same check to reject it; an accepted flip is a CONTROL HOLE (failure).
The run ends with `== TRAILER executed=N asserted=N unasserted=N late=N | control=on controls=N caught=N holes=N | failed=N`.
`expect_fail_ran=` counts the `expect_fail` scenarios that RAN - not the ones that failed. (`excluded=` is the
failed checks a control absorbed, `broken=` is a control that unexpectedly passed, which is a red of its own.)
**Logs dated before 2026-12-06 print `controls_fail=` for the same number**; it was renamed because a field
whose name reads as failures while it counts executions nearly cost a green its citation.
Self-test: `unify_selftest.json` (scenarios named `false_control` must fail; `good` ones must pass, also with `--control`).

## Native Spell/Trap Set and activation (act.kind = "st_native", Core engine only)

Drives the card action handler f53a400 (the UI menu entry), not can_activate/resolve_chain_link. Steps in `act.steps`:
`set` (action 4 from hand, re-entered until done), `hand_activate`, `activate` (action 3 on S/T zone z=5..9: flips
face-up, queues the chain entry, real frames resolve it), `next_turn`, `expect_fd`, `mask` (hand menu mask bits,
`mask_has`/`mask_not`), `discard`. Step keys: `frames`, `dlg_ans`, `list_ans`, `ui_ans`, `answers`, `list_picks`,
`auto_answer`, `dbg`, `expect`.
`"expect_fail": true` on a scenario marks a deliberate false-expect control: it must fail, else the run fails.
Joey engine is not supported (no native S/T set entry ported). Use `--game=kaiba` for 686.
Files: st_native.json (default game), st_native_kaiba.json.

### Where a window on an st_native act can be owned (measured 2026-12-10)

A step's `frames` ARE the driver: the handler is re-entered once per frame by `eng.f53a400()` inside the step loop
(`duel_harness.gd:9892-9907` on release/1.4.1 at 34917606, `sret = eng.f53a400()` at :9906). Ending a step's budget
early does not leave a window open after the act. It leaves the
act INCOMPLETE, and idling afterwards does not finish it, because `_idle` runs duel frames and a duel frame does not
re-enter the handler. Measured on the 3628 Disk Commander / Monster Reborn board at `frames: 30` and at `frames: 200`,
each run twice, once with a post-act pump declared and once without: all four cells read `p0.field.0 = 0` and the
summon never happened, so there was nothing for a post-act block to answer.

So only two kinds of window can survive an `st_native` act's steps, and neither one needs a pump bolted onto the act:

- a **queued ask**: `ask_or_queue` parks a question that could not open while the screen was busy, and `_pump_choices`
  at cell end reopens it through `next_optional_prompt`. That is reported as WINDOW ANSWERED AT CELL END, which is the
  honest label for a choice the act did not make.
- a **deferred path**: `after_queue` and `defer_until_grave` are drained by a phase tick and by nothing else, so the
  act option that reaches them is `tick_after`, not a post-act answer pass.

**What `pump_at_end` means, and when a cell with one is quotable (parent ruling 2026-12-10).** A `pump_at_end` above
zero means ONE WINDOW WAS ANSWERED OUTSIDE THE REGISTRY'S VIEW. It is not by itself a defect in the cell: the registry
that files windows is fed from `_process`, Godot does not run `_process` inside a `duel.frame` loop, and a prompt raised
inside the act is therefore answered by the pump and never filed while the act runs. The cell is quotable only when the
credit lines account for every declared answer and pick against a named window - one `CREDIT answers landed on
dlg:msg=.../type=...` and one `CREDIT list_picks landed on list:loc=.../mode=...` per declaration. If the credits do not
account for them, the cell stays unquotable, however green it reads. Measured on 3903 SEC-A (sechste_cells.json): three
answers landing on `dlg:msg=94/type=0`, `dlg:msg=247/type=6` and `dlg:msg=-1/type=1` ('Activate the effect of Valkyrie
Sechste?'), one pick landing on `list:loc=-1/mode=1` card 3903 - four declarations, four named windows, nothing surplus -
and the pump takes the last of them only because the registry never saw it. The fix for that shape is in the instrument,
not in the cell: the declaration is correct and must not be moved to make the counter read zero.

**Correction, later the same evening (parent ruling 2026-12-10 20:47).** The paragraph above says a cell with
`pump_at_end` above zero is quotable when the credits account for every declaration. That was the ruling at the time
and it is now narrower: **all four counters block a verdict.** A cell's verdict is not quotable if its own CELL line, or
the run trailer, shows `unconsumed_decl > 0`, `decl_unused > 0`, `pump_at_end > 0`, or any `PUMP GAP` / `R-DU` line -
whatever the exit code says. `pump_at_end` is included because an answer consumed by the end-of-cell pump was not
consumed by the window the cell was measuring, which is the same defect as a declaration that was never spent at all.
The fix belongs in the cell (spend the declaration in its own window) or in the instrument (file the window where the
pump can see it), never in a more forgiving reader.

**A gate that prints a warning and exits 0 is not a gate.** The harness used to name a rule and charge nothing:
`--strict` printed `PUMP GAP (declared choice not exercised, NOT A PASS under --strict)` and then exited 0, because the
charge lived under `_strict_decl`, which `--strict` does not set. Measured on one tree, same cell, explicit `--strict`:
`rc=0`, three GREEN cells, `decl_unused=1` on the same trailer. A reader may not treat an exit code as the verdict; the
counters and the `R-*` lines are the verdict, and the exit code is only one of the ways a run can be non-zero.

The other half costs a run before anyone sees it: a step that declares only `dlg_ans` / `list_ans` / `ui_ans` does NOT
make the prompt interactive. `sa_declared` (`duel_harness.gd:9920` on release/1.4.1 at 34917606) counts SEVEN keys, not
two - `answers`, `list_picks`, `designate`, `discard_pick`, `declare_picks`, `pick_ids`, `pile_picks` - and with
`auto_answer` left at 0 the port answers its own prompt, so the declared answer is never consumed and the cell reports
`credited_dlg=0` next to `AUTO-ANSWERED PROMPT` lines. A reader who takes a two-key version of that list as complete
writes a cell with one of the five newer keys, believes it declares an answer, and gets the same false green. Declare
one of the seven on the step, or `auto_answer: -1` on the act, when the question itself is what the cell measures.

### A battle step must own the "to Battle Phase?" window (`bp_ans`), and until 2026-12-10 declaring it credited nothing

The window the engine opens on the way into a battle is msg 0xe5 (229), "to Battle Phase?": 0 = go to Battle, 1 =
next phase, 2 = back to main. Three step routes answer it and all three read the SAME key, `bp_ans`, an INT on the
attack step - the st_native `attack` op (`duel_harness.gd:10310`), the st_native `direct_attack` op (:10149) and the
`p16_steps` `attack` step (:9229) - each falling back to its own default 0 when the step declares nothing. It is in
`STEP_KEYS_READ` (:344). `dlg_ans` is read on the same ops but only in the `elif curph == 3` branch, which this
window never reaches because it opens in the MAIN phase, so a battle cell that declares `dlg_ans` instead has
declared nothing for it and the port answers it for you.

Until 2026-12-10 none of the three sites CREDITED the declaration, so a cell that declared `bp_ans` had its answer
delivered to the engine and was still charged AUTO-ANSWERED - `declared answers=0, consumed dlg=0`, `auto_answered`
counting the cell, REFUSED R-AA - which reads exactly like a cell that declared nothing. Measured both ways on
`lane_fz_3797_stnative_damage.json`, same fixture, two runs:

- unpatched, `bp_ans` 0 declared: rc=1, both cells REFUSED R-AA, `msg 229 literal '' - no declared answer was consumed`
- patched, `bp_ans` 0 declared: rc=0, both cells GREEN, `CREDIT bp_ans landed on dlg:msg=229/type=3`, auto_answered=0

A battle cell must declare `bp_ans` for the 0xe5 / msg 229 window or R-AA refuses it, because the port will otherwise
answer it for you - and a refused cell is not a card result.

### A NOHANDLER cell's `asserted+` reads 0 while its claim did run (known display limit, 2026-12-10)

A cell named `NOHANDLER <id>` claims the port's DISPATCH TABLE has no handler for that card (never "the card does
nothing for the player": a card can work through the engine without a custom handler). That claim is checked before
the per-cell baselines are taken, so its FAILURE is carried by `failure_events` - a stale claim reads
`RED (failure_events+1 ...)`, measured - but its assertion is not: the cell line still prints `asserted+0`. Moving
the asserted baseline (`_a_before`) would also move `_ga_arms`, which decides the R-GA refusal, so this stays a
display limit rather than a fix. Read `failure_events` and the `!! NOHANDLER ...` line above it, not `asserted+`.

### Same-turn rule for set traps (st_native)
The guard against activating a trap on the turn it was set lives in the UI menu
mask (f5710d0 -> f570e50, zone+0x8f bit 1, armed at turn start by command 0x01),
NOT in the activation handler. Observed: mask 0x0 on the set turn, 0x8 after a
real turn start. Forcing the handler (f53a400 action 3) on the set turn is NOT
refused and flips the card face-up. That forced case is in st_characterization.json
(runner marker "characterization": true, excluded from the pass total).

### trap_six.json
Not a hang. 18 scenarios at ~5s each exit with rc=0 in ~91s ("18 scenarios, 0 failed").
Earlier stalls were run timeouts shorter than the file's runtime.

## Two-client rig: trap-over-relay scenario (`net_client.tscn --scenario=link`)

**`--rig=scene` is load-bearing.** The player-path machine (`_atkplay`) and `--atkplay` exist only inside the scene rig.
Without `--rig=scene` the client runs the engine rig, where every click you read is `_script_attack`'s synthesized press
(`set_frame_input` with a hand-built hover), not a press that went through `scene._input`. A log full of
`atk click ... mask=0000 act=00000000` is that rig talking: it measured the engine, not the finger.


Added for hand/set-trap checks over the relay (host and guest are two processes, `--relay=...`, `--codefile=...`).

- `--mode=field --trap=<id>`: the driver sets a targeting trap (for example Ring of Destruction 939, kaiba) and targets the rival monster at zone 1.
- `--card=<id>`: the holder's set response card (Dragon's Bead 2780, Dramatic Rescue 2971). `--dragon=<id>`: the monster on the holder's field (zone 1) and in its hand. `--handmon=<id>`: an extra monster added to the holder's deck and hand (needed for "special summon from hand" effects).
- `--driver=guest|host`: who drives (default guest, which moves first). With `--driver=host` the host's trap is activated as a response in the guest's turn and the response branch picks the rival Dragon as target. This path is flaky (about half the runs stall with the trap face-up and unresolved); rerun and read `done:` before trusting a result.
- The `done:` line prints field plus hand and GY of both players, so effects that move cards can be asserted from the logs.
- Always run a control with a non-matching target (non-Dragon / non-Amazoness) and check `can_activate(...)=false`.
- Limits: no art, layout or animation timing; Joey is not driven.

Harness query added: `p0.atkpos.<zone>` (true when the monster is in attack position); used by flip_piper.json (Dragon Piper 39, kaiba).
Fixture note: an EMPTY slot reads 0, and 0 is also a real card id - Blue-Eyes is internal_id 0 (table row 816; 2000 is a second Blue-Eyes row at 817) - so a reader that answers 0 has not told you which of the two it saw. Say emptiness with the presence segment (`p0.decktop.present`, `p0.deckat.<i>.present`, `p0.top.present`, `p0.field.<zone>.present`), and name a card by id when the claim is about a card. The advice this line used to carry ("0 is treated as no card, use 2000 for Blue-Eyes") named the wrong problem: 2000 does land on Blue-Eyes, and the defect is the collision at the reader, not the id a lane writes. In scenario field entries `c`: 0 face-up attack, 1 face-up defense (S/T: face-down), 11 face-down defense.

Fixture note (2026-12-08, the same family as `c:` and the zflag keys - each of these cost a cell that reported green while asserting nothing): `expect_can` is read from INSIDE the act for `can_attack_probe`, so a scenario-level `expect_can` asserts nothing and the run says `NO EXPECTATION REGISTERED`. `turn_no` is a `p16_steps` STEP key, not a scenario key: a scenario-level `turn_no` leaves the duel on the same turn, so a cell about "next turn" quietly measures this turn. `set_pflags` IS scenario-level (one dict per player) and `"value": "turn"` writes the turn number into the flag.

Correction (2026-12-08): "no cell in the suite has ever driven a turn past p0's main phase" is FALSE and was nearly written down as a harness limit. `turn_run` WITHOUT a plate script never leaves p0's main phase (state=5 turn=0 at f0 and at the end, measured on 3703's CPU probe), but `ai_battle` with `turn_p` 1 and `bp` true (`p1_b27.json`) and `auto_turn` with an `attack` block (`zz_atk_autoturn.json`) both drive the opponent's side. `auto_turn` with `p: 1` reached `phases_seen=[2,5,0,1,3]` and the engine's own AI normal summoned a card. If you need the opponent's turn, use those two; if you need a plate script, say so explicitly, because turn_run alone is not a turn.

`summon_trigger` fires the trigger hook and does NOT put a card on the field (see :7251); a real Normal Summon is `core_hand_action` with `action` 0. `hero97_real_summon.json` measures the difference on 3703: the real summon reaches `on_summon_or_flip`, moves the target's Level and turns the attack lock on, so a cell built on `summon_trigger` is proving the handler given a synthetic trigger while this one proves the engine path.

### Rig: both sims must hold both hands
`net_client.gd` now places the driver's hand and the holder's hand on both clients (local player is p0 on each side). Before, each client only knew its own hand, so the host's sim saw an empty guest hand and hand-conditioned responses (Dramatic Rescue needs a monster in hand) were never offered. Real play syncs both hands, so the old behaviour was a rig artifact.

## Player card-pick prompts offline (`prompt_pick`, `expect_prompt_options`)

A card effect that lets the player choose one card used to be untestable offline: headless has no list window, so
`ask_pile_card`/`ask_pick` fall back to the automatic pick. The harness can now answer those prompts.

- `"prompt_pick": "<text in the option label>"` installs a prompt hook and sets the duel to the network game mode with
  no second machine, so the Core engine treats player 0 as the local chooser (net role "solo"). Every list prompt is
  printed as `PROMPT options: [...]` and answered with the option whose label contains that text.
- `"expect_prompt_options": ["a", "b"]` asserts the engine's option list carries every candidate the card text names, not only the
  one the fixture picks. A missing option is a failure.
- Without the fix, the run shows no `PROMPT` line and the effect applies the automatic pick (highest ATK, or the
  lowest with `prefer_highest=false`), which is exactly what a fixture's false-expect control asserts.
- Fixtures: `pick_2715_disappear.json` (Disappear 2715), `pick_2766_soul_demolition.json` (Soul Demolition 2766).
  Both run with `--control`; the control scenario expects the highest-ATK card to be taken and must fail.
- Limits: only the Core engine. Joey has its own `custom_prompt` path (`prompt_pick` also drives it) and the real
  phone UI list window is not exercised.

## heal_pending_events (presenter self-heal vs uncollected events)

`heal_pending_events.tscn` (run like choice_run: `-- --data=/tmp/gd2 --only="2870 Pyramid Turtle: destroyed"`). Runs the Pyramid Turtle
deck summon, then drives a presenter (yugi, `net_fast = true`) idle for 8 ticks with engine memory ahead of the table. With
`uncollected_events` true (events not yet collected by the scene) zone 1 must stay empty; with it false the heal must fire
(the control). Before the fix the heal painted the summoned monster after 4 idle ticks online (ghost before the summon).

## Step ops that write a chain entry: the low word is the card INDEX, not the id

`chainlink`, `chainneg` and `window` all write a chain entry the way the engine's own writer does. The entry's
low word holds the card INDEX in the duel's card list (`eng.cards.index_of(id)`), not the card id. `f551a40`
reads the effect type out of that index, so writing an id there makes every answer read as "not a Spell" and
every window/negate cell goes red for the wrong reason. The ops map id -> index themselves and also accept an
explicit `"index"` for fixtures that want the literal value. In the 2660 fixture the numbers 2501/2520/2660 are
indices for that reason.

`window` asserts the thing the scene used to be clicked for: `{"op":"window","p":<responder>,"owner":<entry
owner>,"card":<id>,"zone":<0-4>,"count":<entry n>,"expect":true|false}` writes entry `count-1` and then asks
`f552090(entry, responder)`, the function the chain state machine calls to decide whether to open the response
window at all. Green means the window offers that responder a legal answer; it says nothing about resolution.

## A CARD'S PREDICATE COMES IN THREE SHAPES, so say what you grepped and what you read (2026-12-11)

A grep for a card id finds a handler reliably only in the third of these:
  (a) a NAMED static function, like `_vclaws_pred()` at custom_effects_monsters_2.gd:583;
  (b) a LAMBDA inside a SHARED hook - `vc_pred` at :4484 sits inside `on_destroyed(duel, p, cid, ...)` at :4456, a hook
      for every card, where the id appears three times in a branch and the predicate is a local lambda three levels down
      whose name appears on two lines that both sit inside that branch;
  (c) an inline `cid == N` branch in a big dispatcher.
A NO-HANDLER ROW MUST COME FROM `CustomCardEffects.handles(cid)` (custom_card_effects.gd:57-69), NOT FROM A GREP FOR THE
ID. That function unions the per-family `handles` functions, each of which is `cid in IDS or CONTACT_FUSION_RECIPES.has(cid)`
against a literal array, so all three shapes land in IDS if the card is claimed at all and the table cannot be degraded by
any of them. 3618 is at custom_effects_monsters_2.gd:88. A grep finds shape (c) and the branch for shape (b) but never the
lambda inside it, which is how :4484 was nearly missed - a grep plus a read of the hook that matched is what found it in the
end, and the table is what makes that read cheap.
THE UNION HAS ONE CARD IT DOES NOT COVER - 966 Flute of Summoning Dragon, claimed only by `JoeyFlute.handles`
(duel/joey/joey_flute.gd:10,14-15) - AND THE INSTRUMENT DETECTS THAT. `_nohandler_claim` (`func _nohandler_claim`; duel_harness.gd:19578 at d37c078e - the symbol is the stable handle, the line is pinned to a revision)
computes the blind spot BEFORE it consults the union: it tests `CustomOjama.handles(cid)` (custom_ojama.gd:28) and then
`JoeyFlute.handles(cid)`, and if either matches it takes a named blind-spot branch that ASSERTS NOTHING. So an uncovered
card reads as SILENT, never as unhandled, and no cell can read green on it. The three Ojama cards are double-claimed -
3179 and 3180 in monsters_2's IDS (:66), 3181 in the spells' - and need nothing. The lesson is the distinction, not the
defect: the union is not complete, the instrument knows it is not complete, and "silent" is not "unhandled".

## act kind "ids_census": a dispatch case with no IDS entry is a dead card

`{"act":{"kind":"ids_census","files":["spells","traps","monsters_1","monsters_2"]}}` reads each
`res://duel/core/custom_effects_<file>.gd` as text and compares the passcodes it dispatches on against that
file's `IDS` array. A passcode with a dispatch case but no IDS entry is never reached at all, because
`handles()` returns false and the router skips the card (3249 was lost that way). It fails loudly with the list.

Both dispatch shapes count: a `match cid:` case label AND an `if/elif cid == N:` guard. A first version that
read only `match cid:` reported seven false orphans in custom_effects_spells.gd (3155, 3156, 3160, 3161, 3162,
3170, 3171) for exactly that reason. Ids that `handles()` allows outside IDS (1532 in spells) are counted as
handled, not dead. The fixture declares `"expect_ids_dead": 0` so the cell is a real assertion; the reverse
direction (an IDS entry with no case) is printed as a note, not a red. Record the counts per file, not as one
aggregate: ids=162 cases=156 guards=23 specials=1 dead=0 orphan=0 is spells only.

## act kind "standby_tick": one pass per tick, plus the pass the SETUP already ran

A scenario's board is built by `apply_scenario`, and that already puts the engine through one Standby pass.
Measured with act `engine_standby`, which does nothing but read the board on entry: Exodia Necross (2573, +500
ATK in the Standby Phase, base 1800) reads 2300 before any act runs. One `standby_tick` then adds exactly one
more pass (2800). So a standby cell's number is `base + the setup pass + one pass per standby_tick`, and the
cell should say which of the two it is asserting. `engine_standby` is the act that measures the setup pass
alone; it takes an optional `from_phase` to start from an earlier phase.

### The setup pass can also cost LP, so assert deltas and not absolutes

That same setup pass runs card effects that pay costs, not only the ones that change ATK. With Infernalqueen
Archfiend (2990) on the board, the `before:` line already reads `P0 lp=7500`: the setup pass charged the Archfiend
upkeep (custom_effects_monsters_2.gd:1997-2002, table `ARCHFIEND_UPKEEP` at :41-49 - 500 for 2990, 900 for 2992,
the Pandemonium (3078) exemption, Battle-Scarred (3077) charging the opponent the same amount). A cell that then
forces `from_phase` and lets the engine enter the Standby Phase charges it a second time, because that is a second
entry into a phase the setup already ran. The upkeep code is correct; the second charge is the cell's.

Two rules for a cell writer:

- Assert LP as a DELTA against the value read immediately before the choice, not as a number against 8000. A
  constant offset cancels out of a difference and poisons every absolute. Absolute LP claims are only meaningful
  once the cell has set LP itself.
- A cell that forces a phase says in its own comment that the setup already ran that phase, so the second pass
  reads as the cell's doing rather than as a double charge in card code.

Measured 2026-12-06 on next-build-94-chatpanel, one `engine_standby` with `from_phase=1` and three boards: empty
reads 8000 -> 8000, a 2000-only board reads 8000 -> 8000, a 2990-only board reads 7500 -> 7000. The charge follows
the card, and only that card's own upkeep explains it.

## act kind "auto_turn": the engine's own turn, driven by the phase panel

This replaces the old "nothing runs a turn under the engine's own state machine" gap. `auto_turn` runs a real
turn: the only inputs are the phase panel (0xa114a8 with `phase_hover` = plate, read by `f461350`) and answers to
the engine's own dialogs and lists. It writes no phase register, calls no `standby_tick` and forces no state. The
engine's own state machine (`f53dbf0`, table at 0xa0faf8 indexed by 0xa16180) does the rest.

Measured (real_turn_standby.json, yugi): entry turn 0 phase 2 state 5, 2573 at 2300; plate 5 ends the turn; the
AI plays turn 1 by itself (phases 0, 1, 2, 5); on turn 2 P0 gets phase 0 (DP) then phase 1 (SP) and 2573 goes
2300 -> 2800 at frame 141. One pass, no double, with no register write. real_turn_phases.json reaches
DP, SP, M1, BP, M2 and EP.

### The contract (a cell writer needs this, not the source)

1. Keys a cell declares.
   - scenario level: `field`, `hand`, `grave`, `deck` as usual, plus `expect_baseline_atk` (the watched card's
     ATK on entry, before any act input).
   - Where a Spell/Trap goes: in the scenario `field` array, at zone 5. A top-level `trap` key is in `KNOWN_KEYS`
     but is consumed only inside one specific act, so anywhere else it silently places nothing. Same shape as the
     field spell rule: a Field Spell goes at zone 10 (`fspell`), not in a monster zone.
   - act: `{"kind":"auto_turn","p":0,"frames":N,"dlg_ans":1,"list_ans":0,"watch_p":P,"watch_z":Z}` and,
     optionally, `stop_atk`, `stop_when_phases`, `expect_phases`, `attack`.
   - `watch_z` turns on the per-change ATK print and the `stop_atk` stop; without it the act reports phases and
     turns only.
2. What the act asserts by itself, and what the cell still has to declare.
   - It asserts `expect_baseline_atk` (scenario key) and `expect_phases` (act key: every phase listed must be
     seen). Both land in `asserted`, so do not re-declare them in `expect`.
   - It asserts nothing else. The card's outcome is the cell's `expect` block (`p0.atk.0`, `p1.lp`,
     `p0.grave.has:N`, ...). A cell with only `expect_phases` has asserted the walk, not the card.
   - It never fills in an `expect` for you, so a LATE check means the act returned before the state the `expect`
     describes: fix the stop key, not the expect.
3. New keys and the audit.
   - `expect_baseline_atk` (scenario), `expect_phases` (act), `stop_atk`, `stop_when_phases`, `attack` (act).
   - `expect_phases` must be an ACT key. At scenario level it is flagged `UNKNOWN SCENARIO KEY`, because the
     scenario-level audit whitelists exact names and prefixes only.
   - Any other `expect*` key you invent will be flagged the same way until it is added to the whitelist at
     duel_harness.gd:100 (scenario) and :372 (act).
   - An ACT key an act kind does not read is named and RED now, for the six keys measured on `attack_declare`
     (`ATTACK_DECLARE_UNREAD` in the driver): `expect_can`, `turn`, `turn_p`, `counters`, `zflag`, and the SCENARIO key
     `clear_engine_dialog`. The act prints `!! HARNESS: act kind attack_declare does not honour ... key 'X'` and the cell
     is a red: before this, a cell that declared one was green for a gate nobody set. The cells that prove it are in
     `ad_unread_keys.proof.txt` - a `.txt` on purpose, because the pre-flight walks every `*.json` in this directory and
     those cells red by design on a guarding driver. One key per commit, one cell per key.
   - Do not mirror an answer fix from one act kind to another without a control. The activate path's `auto_answer`
     trap does not exist on `attack_declare`: a 2509 cell that declares nothing still opens its ask with
     `auto_answer` at 0 (`PROMPT LEFT OPEN ... literal "Choose the target"`), so setting it to -1 changes nothing,
     and a pump added there grabs the ask mid-act and answers a target dialog as if it were a declare picker.
     Measured on 2509: it consumed `list_picks` where the cell had declared `answers`, and the state assertion still
     failed. A wrong answer delivered earlier is not progress.
   - Where the `auto_answer` flag actually reaches, counted 2026-12-06 over every `*.json` in this directory:
     73 declaration sites sit on act kinds with no own branch, so they fall through to the generic block and are
     honoured there (duel_harness.gd:7040-7044 sets `auto_answer = -1` when the act declares `answers` or
     `list_picks`); 4 sit on `p16_steps`, which has its own step loop (:5685-5690); 2 sit on `card_action`, which
     consumes a declared `answers` array itself (:3410-3421). Unhandled: 0. An act kind that returns before the
     generic block inherits nothing from this count and needs its own answer path, or a cell showing it needs none.
   - NAMED GAP, not fixed: `attack_declare` does not drive every card's attack-declaration effect to its choice.
     `kt_attack_declare_targeted_set_spell` and `kc_attack_declare_targeted_set_trap` (leg_all.json) and
     `kh_attack_declare_copy_chick_ignition_then_summon_red_eyes` (leg_kh.json) call
     `CustomEffectsMonsters1.on_attack_declare(eng, p, z, 1-p, dz)` and expect `p0.field.5 == 2655` / `2521` and
     `p0.field.0 == 81`. Neither log shows a prompt, a list window or a choice line before or after the act, so the
     effect never reaches its choice and their declared `answers`/`list_picks` can never be consumed: the two PUMP
     GAP guards per cell are a symptom, not the fault. Two candidate causes are eliminated by measurement:
     `auto_answer` is not the gate on this act (the 2509 control above), and there was no engine dialog to clear
     (honouring scenario `clear_engine_dialog` inside the branch changed nothing and its clearing line never
     printed). What is left is a card-effect question: does that direct hook call with those arguments reach the
     card's target selection at all. It belongs to whoever owns `on_attack_declare`, not to the harness.
   - A rig that taps a hand card by id and then clicks without reading the cursor action sets the card face-down
     instead of activating it: a hand Spell in Main Phase 1 offers Set (action 4) FIRST. The run returns rc=0 and
     measures the wrong action. Read the offered mask (`0xa1340a`) and the cursor action (bits 2-5 of `0xa13408`)
     and cycle to Activate before clicking. (Measured on the activate lane.)
   - The Yugi starter deck contains no Elemental HERO, so a HERO card that needs a HERO in the Deck legitimately
     reports `can_activate` false, and the fixture needs `deck_p`. (Measured on the activate lane.)
4. The thing a cell writer gets wrong without reading the source.
   - The phase panel cannot open the Battle Phase while the turn counter `0xa133f0` is 0, because `f571d30`
     (duel_port_m.gd:191) returns 0 there. A scenario's setup leaves the duel on turn 0, so a cell that wants a
     Battle Phase must let `auto_turn` end turn 0 first (it does that automatically) and then look for phase 3 on
     the NEXT turn. A cell that clicks plate 3 on turn 0 sees nothing happen and will blame the card.
   - Phase numbers are the engine's: 0 DP, 1 SP, 2 M1, 3 BP, 4 M2, 5 EP.
   - `stop_atk` stops the run at the moment the number is reached, so the `expect` must describe that moment, not
     a later turn. A cell that also runs three more turns asserts a number it never produced.

### The attack step (measured, works)

`"attack":{"z":0,"target_p":1,"target_z":0}` is the whole input: hover the attacker's zone and hold click+confirm
(0x201), then click the defender. Three things have to be true in that order, and each one was a failure before it
was measured:

1. **The attacker click must be HELD for at least three frames.** Frame 1 the hover arms `0xa1340a` (0x4 for your
   own monster) and bit 0 of `0xa13408`. Frame 2 `f53a1a0` step 0 (duel_port_f.gd:810) picks the first action in
   the 0x59df1c order into bits 2-5 of `0xa13408` and bumps `0xa1340c` to 1 - measured 0x40009, action code
   `(0xa13408 >> 2) & 0xf` = 2, ATTACK. Frame 3 step 1 sets bit 1 only if `f579890() != 0`, and `f579890`
   (duel_port_n.gd:275) is `0xa114a8 & 0x201` - **the click bit itself**. Bit 1 is what makes `f571530` call
   `f53a400`. Release after one frame and `0xa13408` stays 0x40009 with bit 1 clear forever: the action is picked
   and never executed. That is exactly what a single press frame produces.
2. **The battle object must reach state 3.** `0xa133f4` walks 1 -> 2 -> 3 after the commit. State 3 of `f572340`
   (duel_port_m.gd:1595) is the target selection: it calls `f57a060(0xf0 << (((~0xa133f2) & 1) << 4))`, i.e.
   0xf00000 for the opponent's monster zones, and confirms with `f579890() != 0`.
3. **The defender click must carry 0x200 on a frame where `0xa133f4` is ALREADY 3.** Measured: state 3 on the
   first defender frame, `ui_target_selection_mask` = 0xf00000, `0xa114a8` = 0x201, and the next frame
   `0xa133f4` = 4. The hover and the press cannot be in different frames.

What the target is NOT: it is not a `f5713b0` hover. `f5713b0` only asks `f5712b0` for the ACTION mask of the
hovered object, and `f5710d0` (duel_port_m.gd:1200) returns 0 for an object the human does not own unless bits
10-11 of `0xa114b4` are 2 - a mode `f53db10` (duel.gd:263) can write but whose only caller (duel.gd:240) passes
`MODE_HOT_SEAT` or 0. So an opponent's monster never gets a non-zero action mask in a normal duel, the arm falls
back to 0x8, and that 0x8 means "eligible but no action offered", not "not a target".

Zone byte `+6` of a defender, measured with the `zone_bytes` act (probe_z6, asserted=3 failed=0): c=0 -> 0x2,
c=1 -> 0x3, c=2 -> 0x2. Bit 1 is set in all three placements, so `f5713b0`'s `(zone + 6 & 2) != 0` was never the
blocker, and no placement makes a target legal or illegal.

Measured end to end on b92 (yugi, cell_attack_dmg.json): P0 2620 (4500 ATK) attacks P1 2000 (Blue-Eyes, ATTACK
position). The defender is destroyed - P1 graveyard `[2000]`, `0xa114d0` = 0x38 with bit 3 (destroyed) set - and
**P1 LP stays 8000**. With the same defender in DEF position (cell_attack_damage.json) the result is the same:
destroyed, no damage. Neither cell moves LP.

**The DEF cell's expect is wrong, and the damage cell's number was wrong too.** `cell_attack_damage.json` expects
`p1.lp == 6000` for "4500 - 2500 DEF"; attacking a DEFENSE-position monster with higher ATK destroys it and deals
NO damage, so 8000 is the correct result for that board. `cell_attack_dmg.json` is the rules-correct sibling: the
same defender in ATTACK position (3000 ATK), where the rules say 4500-3000 = 1500 to P1, so `p1.lp == 6500`. It
measures 8000. The destruction happens; the damage does not.

That missing damage is NOT an engine defect, and it is the clearest case of the rule below in this file. In the
`ai_battle` rig's own natural pick (`cell_dmg_ai.json`, same board: P0 2620 vs P1 2000 in ATTACK position) the
damage lands: P1 lp 8000 -> 6500, P1 graveyard `[2000]`, trailer executed=1 asserted=2 failed=0. So
`f574420`/`f574d20` ARE reached, and a static search that finds no caller finds nothing about reachability. What
`auto_turn`'s attack step lacks is a stage: after the target click the battle byte `0xa133f4` goes 3 -> 4 -> 1 and
sits at 1 with `0xa114c0` = 0x32, defender destroyed and no damage. The difference between the two paths is the
frame driver, not the engine: `ai_battle` forces the handler state (`0xa16180` = 5), clears `0xa13402` bit 0, sets
`0xa133fc` = 0x15 and runs `run_until_idle(200)` before every frame; `auto_turn` only calls `duel.frame()`.
Adding `run_until_idle(200)` alone was not enough (measured, still 8000), so the missing piece is in that setup,
and it is the next thing to find. **Until it is found, a battle clause that depends on damage is measured through
the `ai_battle` rig, not through `auto_turn`.**

### `ai_battle`: `act.card` is the DEFENDER, `turn_p` is the ATTACKER's turn

Read from the cell, not from a comment: `p20_flip_2603.json` declares
`{"kind":"ai_battle","p":0,"card":2603,"loc":"field","z":0,"turn_p":1,"bp":true,"frames":120}` and expects
`p1.lp == 7000`. Marshmallon (2603) sits face-down on P0's field, P1 attacks it, the flip deals 1000 to P1. The two
fields therefore point at opposite sides: `p` / `card` / `z` name the monster being ATTACKED, and `turn_p` is the
player whose turn it is, i.e. the attacker. The harness writes it as the turn bit and nothing else - `if
act.has("turn_p")` sets bit 0 of `0xa133f2` (`duel_harness.gd:7624`) and the drive then runs the UI as that player.

The failure this prevents (dead-cards lane, 2026-12-09): three battle probes copied this act and used `act.card` as
the attacker with `turn_p` as its own turn. No battle was declared in any of them, and the control arm failed too,
which is how the lane knew its shape was wrong rather than its cards. To declare an attack, name the DEFENDER in
`act.card` and put the ATTACKER's turn in `turn_p`. `p20_flip_2603.json` is the worked example, and its second
scenario (same act, `role: "control"`, `p1.lp == 8000`, the no-damage reading) is the arm that shows the damage line
is measuring the battle and not the board.

## Cross-side crops: ink from the other row is a pass-shaped failure

Measured on the summon-animation rig, 2026-12-09. The two rows' zone rects are only 104 pixels apart in y and share
x: `rect0` zone 2 = (525,352), `rect1` zone 2 = (525,248). A card face is taller than 104 pixels, so a scan of one
row's zone rect can pick up ink from the other row's card. A cell that reads an EMPTY zone can therefore report a
card, and one did: the old 2790 cell reported `identified=62` with first ink at f3 while the view table at the index
it read said -1. The card was on the other row and the rect reached it. `tests/summon_shot` is the only thing in this tree that
renders, which is why a pixel claim has to come from that rig or the real scene and never from a duel cell.

This is the worst direction of wrong: it fails toward a pass, so re-running the same cell reproduces the pass rather
than catching it. Every cell that measures the opponent's side, and every cell whose crop is verified only by "it
found ink", is exposed.

What a cross-side cell must do: print its rect bounds against the card's drawn bounds as part of the verdict, so the
overlap is visible in the log instead of trusted to have been eyeballed once. A fixed margin is not enough - the rows
move with skin and resolution.

**An evidence line prints the index the cell actually used, never a literal.** The same lane's `SHOTCROP` line
printed `zone_id(duel, 0, _dest_zone)` hardcoded (`tests/summon_shot/summon_shot.gd:570` in this tree), so it
printed `card=0` for a card that was on player 1: the measurement was right and the printed evidence was not, and
printed evidence is what the next lane reads. A log that disagrees with the cell is worse than no log.

**Numbering, settled:** duel player index, view-table index and crop-rect index are ONE numbering in this harness,
proven by a zone map printed at shot time - duel1 z=2 = view1 z=2 = rect1 z=2 = the card, with duel0 empty across
all five zones, and 2505 confirming the same for player 0. A cell does not need to translate between them; a cell
that does is the bug.

## Three corrections, and the rule they share

Three readings in one afternoon were wrong in the same way, and the next person should read this before trusting
any register in this harness:

- an "arm" I called the defender's was the attacker's (`0xa13408` bit 1 is set by the frame the click lands, and
  the attacker's own zone was still under the cursor);
- a "target test" I called `f5713b0` was the engine refusing an action mask, not testing a target (`f5710d0`
  returns 0 for an opponent-owned object and the arm falls back to 0x8);
- an "action code" I read was in a field nothing had written yet (`(0xa13408 >> 2) & 0xf` before step 0 ran).

**Before reading an arm, a mask or a phase, establish whose state it is.**

## Writing the phase byte does not enter a phase

`0xa133f2` bits 1-3 are the phase the engine REPORTS. Writing 4 or 5 into them does not run the engine's
phase-entry step, so a fixture that sets the byte and then expects an End-Phase trigger to fire looks like a
phase test and silently measures nothing. The engine enters a phase through a step, and the op for it is
`{"op": "end_phase", "p": 0}` driven from act kind `st_native` with steps, the way `reborn_ra.json` does it.
Measured on the HERO census lane, not here: 3153 Lady Heat burns 8000 -> 7600 with two HEROs face up and
7800 with one, through that op. The `dev_scenario_start` flag in normal_duel.gd (scenario keys
`start_phase`/`start_turn`) sets a STARTING state and is the same trap: it puts the panel and the engine in
the Battle Phase on turn 2 for a rendered run, and it does not exercise phase entry.

### Two definitions of one `f`-routine, and one of them is a stub

An `f`-prefixed call can resolve to a stub in one class and the real implementation in another, and which one you
get depends on the CLASS CHAIN, not on the name. `f402840` is declared twice: `duel/core/duel_decl.gd:33` is
`_unported(0x402840)` - it bumps `unported_calls`, calls `finish()` and returns 0 - while
`duel/core/duel_cmds.gd:479` is the real phase change (command ids 0x50-0x55). The chain is `DuelPrims` ->
`DuelPortA` ... -> `DuelPortO` -> `DuelCmds`, and `DuelDecl extends DuelBase`, so `DuelDecl` is NOT in that chain
and `eng.f402840` reaches the real one. A caller that reached the stub would get a phase that never moved and a
green that measured nothing.

The mitigation is worth more than the warning: the `enter_phase` step prints the phase it read before and after
every call (`STEP enter_phase call=... phase=...`, then `STEP enter_phase DONE from=... want=... phase=...`), so a
stub shows up as a line that never moves instead of a silent pass. An instrument that announces its own no-op beats
a comment warning about it. This op's own proof is not written yet - it prints, and a run still has to show the
phase move and a turn-two attack that needed it.

## A prompt opened by a step that does not pump is a PUMP GAP, not a card verdict

Measured on the HERO fusion lane, 2026-12-09. An optional prompt that opens inside a step which does not pump
dialogs (`destroy`, `send_gy`, and anything after an `ai_battle` op's frames are done) stays open, the effect never
resolves, and the cell reports RED with a PUMP GAP. The verdict then reads like a card defect when it is an
instrument defect - the false-red class this file has hit three times.

What to write instead:

- put the prompt-opening step first, and follow it with a step that pumps - the `seq` lane's `next_turn` pumps every
  frame with `dlg` defaulting to true and `dlg_ans` defaulting to 1, i.e. YES (`duel_harness.gd:10080-10081`);
- declare the answer as a scenario-level `"answers": [n]`, which is what the pump consumes;
- declare NO answer and no `list_picks` that the prompt will not consume. An unconsumed declared answer is itself a
  PUMP GAP red (`_pump_gap`, `func _pump_gap`; duel_harness.gd:19503 at d37c078e - symbol first, line pinned to a revision), so a cell that over-declares fails for its declaration and
  not for its card. One declaration is one verdict: the repeat is printed and not counted twice.

**An optional dialog inside a GY resolution is answered by `answers: [n]`, and by nothing else.** Measured on the
2507 / 2650 / 2658 / 3139 / 3405 / 3504 GY-activation cells, 2026-12-10. `dlg_ans` on the act and `auto_answer` at
scenario level both print `dialog #1 opened with no declared answer` and the cell goes red on a card that works;
`answers: [1]` is the key the pump consumes. The answer also has to be consumed inside the act's own boundary: the
`gy_activate` branch now calls `_pump_choices(duel, sc)` before it returns, because without that the end-of-cell pump
ate the answers and the trailer printed `WINDOW ANSWERED AT CELL END ... the act measured this cell's aftermath` - a
verdict about the instrument printed as a verdict about the card. A new act kind that opens a prompt owes the same
call, and the fact that the branch has to make it is the pump gap this section is about.

**A prompt that opens inside an op that does not pump is answered by the engine's default, not by the cell.** The
window stays open, the enclosing op's loop is not looking at it, and the engine answers it itself - so a cell that
measures that prompt is measuring the default, not the player's answer. The workaround is to drive the hook the
prompt opens from directly instead of through the enclosing op, and a cell that does so must say it in its name or
its `record_reason`: that is a real fidelity loss and it belongs in the verdict, not in a lane's notes.

The shape is worth more than the instance, because the instance is contested: the `st_native` attack op DOES read
`dlg_ans` - `_answer(duel, int(stp["dlg_ans"]))` at `duel_harness.gd:9459`, with `list_ans` and `ui_ans` beside it -
so "this op cannot be answered" is not true as a general statement about the op. When a prompt inside it comes back
unanswerable, the question is which BRANCH the window opened in and whether the op was still in its loop, not
whether the op reads the key. Measured on the Hapi cell above: the prompt opened twice for one destroy and the
second one had no declared answer left, which reads exactly like an op that ignores `dlg_ans`.

**An opponent's optional clause auto-applies by design.** `optional_effect` (`custom_duel_ops.gd:5512-5516`) calls
`ask_or_queue`, and when it cannot ask it runs the body straight through. It can only ask the LOCAL player, so for a
defender who is not the local player the body applies immediately with no prompt at all - the code says so in its own
comment: "en los demas casos (CPU, online, repeticion, headless) se ejecuta solo".

What it looks like when a cell gets this wrong: the cell declares an answer for a prompt that will never open, the
body applies silently, and the harness reports a PUMP GAP - which reads exactly like an op that ignores `dlg_ans`.
Two lanes and one relay misdiagnosed it that way in a single day. Before declaring an answer for an optional clause,
establish WHOSE clause it is: if the card belongs to the non-local player there is no prompt to answer, and the cell
must either move the card to the local side or assert the silent application instead of answering it.

That makes three ways a cell can measure a default instead of a decision: the engine auto-answering under
`--headless`, an op that does not pump, and this one. One family, and every one of them reports as either a green or
a PUMP GAP.

**If a cell's verdict depends on a prompt being auto-answered, its name says so.** Under `--headless` the engine
answers its own prompt and the cell goes green without the card being measured; under xvfb the same cell really opens
the prompt, declares no answer, the harness answers 0 and the cell logs PUMP GAP. A green that exists only because
nobody was asked is not a measurement, and the name is where the next reader finds that out.

## An activation and an ignition differ by `ctx.has("chain_entry")`

An activation and an ignition are not told apart by the card being face up, by the zone, or by the fact that its
effect is running. Those are the slot tests that look sufficient and are not. The field that separates them is
`chain_entry`, and only the engine's own chain resolution sets it: `cctx["chain_entry"] = entry` at
`duel_port_f.gd:1633`, immediately before it calls `resolve_chain_link`. A face-up card placed by a fixture does not
have it; a real activation does. That is how a face-up Sun God was stopped from running its on-activation search -
the cell read `ctx.has("chain_entry")` after the slot test had already passed.

Same shape as the pump gap above: a plausible proxy for "this really happened" that the instrument can satisfy
without the thing happening. When a clause says "when this card is activated", gate it on `chain_entry`, not on
position.

## A real summon, then a real End Phase: op "core_summon" then op "end_phase"

Three symptoms, in the order a cell writer meets them, and the fact behind each:

- **The cell says the card did not return in the End Phase, and `next_turn` was the step meant to get there.**
  `next_turn` does not pass through any phase. It bumps the turn counter, flips the turn player and issues the
  engine's turn-start command, and its own line prints "this did NOT pass through any phase transition (use
  engine_standby when a per-phase effect must actually run)". A cell that ends with `next_turn` has never entered
  an End Phase, so a red there is the cell's.
- **`{"op": "end_phase"}` inside an act of kind `core_hand_action` changes nothing.** `end_phase` is a step of act
  kind `st_native` only; the `core_hand_action` act reads its own `action`/`picks` keys and runs no step list.
- **`{"op": "native_flip_summon"}` inside `st_native` prints "unknown op".** `native_flip_summon` is an act kind,
- **THE PHASE PANEL CANNOT ENTER MAIN PHASE 1, and no plate click will ever do it.** `f461350`
  (`duel/core/duel_port_f.gd:2336`) returns 3 = main 1 to battle (gated by `f571d30`, which refuses while the turn
  counter `0xa133f0` is 0), 4 = main 2 from battle, 5 = end of turn, otherwise -1. Every branch LEAVES main phase 1; none
  arrives at it. The Draw Phase to Main Phase 1 transition is the engine's own turn flow, which is what `auto_turn` runs.
  A monster-zone ignition therefore has to be issued from inside that turn: `act.mz_activate: {"z": <0..4 monster,
  5..9 S/T>}` on an `auto_turn` act writes the same command block the `st_native activate` step writes, with
  `LOC_FIELD_MONSTER` (0) and index z, and it refuses loudly (`MZ ACTIVATION NEVER ISSUED`) if no frame ever reads phase 2
  with the cell's player to move. The `st_native activate` step itself still takes only z 5..9.
  not a step op.

The route that works is act kind `st_native` with steps. `{"op": "core_summon", "card": <id>, "p": 0}` performs a
real Normal Summon (action 0) or Set (action 4) through the core card action handler `f53a400`, the same handler
the `core_hand_action` act drives; a following `{"op": "end_phase", "p": 0}` runs the custom End Phase hooks.
`batch_54_r_yata.json` measures 2703 and 2735 that way, with a non-Spirit control.

Two limits, so a green is read for what it is. `core_summon` answers no dialog: a Tribute Summon still needs the
`core_hand_action` act with `picks`, and a dialog left open by the summon is reported as a guard failure instead
of being measured past. And the `end_phase` step runs the CUSTOM End Phase hooks (`CustomEffectsTraps`,
`CustomEffectsSpells`, `CustomEffectsMonsters1`, `CustomEffectsMonsters2`, each `.on_end_phase`), which is where
this tree implements Spirit return and the other EP clauses, not the engine's own EP transition: the claim is
about the handler, stated as such in the cell note.

One more, about the numbers. With long frame counts the frame pump plays turns by itself and the hand grows, so an
End Phase cell should keep its frames tight and assert `p0.hand.has:<id>` for an id the cell itself declared,
rather than `p0.hand.count`, which counts the five filler Traps the opening deal puts in every hand.

## Message-id prompts are unmeasurable in the harness: the dialog table is not in the pack

`common/db/dlg_<lang>.json` is not in the pack, not in the shipped APK, and not recoverable without the original
import source. A cell that needs the prompt text of a given message id therefore cannot measure it here, and no
amount of harness work changes that. Cells should assert what the prompt DID (the zone, the LP, the card that
moved), not what it said.

## The TRIMMED pack has no dialog strings, no selection frames and no starter deck

Every cell that depends on a dialog string, on a selection candidate list, or on a selection window's frame
image is running against data that does not contain them. This is a property of the trimmed pack the harness
is pointed at with `--data=`, NOT of the game's data: a full data directory carries all three (the UI lane's
`data_real/data` has `common/db/dlg_eng.json` and the `yugi/duel/list/*.txt` list layouts), so a cell that fails
for want of them is unjudgeable on this pack and judgeable on a full one. Measured on 2026-12-09 on the trimmed
pack:

- **`common/db/dlg_eng.json` does not exist**, and neither does any `dlg_<lang>.json`. `autoload/assets.gd:302`
  reads the dialog texts from that path and falls back to the same missing file, so a dialog opens with a
  message NUMBER and no text: a real run printed `{ "type": 0, "msg": 91, "subs": [], "buttons": 0,
  "default": -1 }` with nothing to display and nothing to pick.
- **The selection window frame images are not in the pack** (the UI lane's note: "every selection window
  renders without a frame image and takes no input at all").
- **`yugi/file/starter_deck.json` is missing**, so the real client cannot start a duel at all on this pack: a
  real run of `tests/ui_driver/ui_walk.tscn` on it printed "The duel can't start: the original yugi deck data
  is missing." and sat at LP 0/0.

So a window that opens and takes no input, a dialog with an empty message, and a client that will not start a
duel are properties of THIS PACK, not findings about a card or the engine. Before a red is read as a card
defect, ask which pack it was measured on: if the cell needed a dialog string or a selection window and the run
used the trimmed pack, re-run it against a full data directory before anyone touches the card. Before a red is read as a card
defect, check whether the thing that failed needs one of those three. If it does, the cell is unjudgeable on
this pack: leave it named as an infrastructure gap rather than a defect, and do not spend a night driving a
window that cannot work.

## A fusion with more than one valid pair asks; a fusion with one does not

Measured on 2545 Dark Paladin and 2569 Elemental HERO Thunder Giant:

- **One valid pair in hand.** Polymerization resolves and the Fusion Summon happens with no window and no prompt
  at all. The engine takes the only pair there is.
- **More than one valid pair.** A list window opens, and its entries are the FUSION MONSTER ids, not the
  materials (`LIST ENTRIES [2545,0,0,0,0] rows=1` with two Dark Magicians in hand; `[2569] rows=1` with three
  Elemental HEROes in hand). A dialog follows the list pick. So the engine does not pick silently when there is a
  choice, and the player is the one who picks the fusion monster.

What the dialogs say, from the game's own string table (`common/db/dlg_eng.json`, message ids are indices into
that array): **91** "Select from the list a Fusion Monster that you wish to Special Summon", **92** "Select 2
monsters that you wish to use as Fusion material", **93** "Select 3 monsters that you wish to use as Fusion
material". So the engine asks the player to choose the materials, two or three of them, after the monster.

**Why a multi-pair fusion cell looked like it could not pass.** The list row tap registers, the engine accepts
the row (`closed=0` under `list_close_capture`), and the close hands the value back - but the cell then has to
TAP THE MATERIALS IN THE HAND, and a cell that declares no `picks` never does. The engine asks which monsters to
use (message 92 for two, 93 for three), nothing taps them, the activation is cancelled, the spell stays in hand
and the fusion pile keeps its card. Measured, on the same tip, with the picks declared: 2545 with two Dark
Magicians in hand is GREEN, and the graveyard shows that the copy the taps chose is the copy that was used;
2539 with three Cyber Dragons is GREEN. So the family was never broken, it was never driven.

**What that means for the 258.** A fusion cell in those 82 files that declares no `picks` is UNMEASURED, not
red. The count of 258 is still a count of cell shapes; what changes is the label, and the label was wrong before.

**The trap that makes a lane go and fix a card that was never broken.** A fusion cell whose hand holds more than
one valid pair and which declares no `list_picks` and no dialog answer gets row 0 and answer 0 by default: the
list takes its first row, the dialog is declined, the fusion is cancelled and the spell returns to the deck. The
card then reads as not working. It is a green-that-tests-nothing in reverse, a red that tests nothing. This cost
the 2596 King of the Swamp cell its first attempt: the red looked like a broken substitute clause and was really
the harness declining a dialog the card had opened.

## act kind "end_phase_tick": every EP claim here is a handler-tick claim

The engine never advances from M2 into the End Phase under the frame pump, so no cell in this harness can prove an
EP transition. `end_phase_tick` calls `CustomCardEffects.on_phase_tick` once with `PHASE_EP`, the same entry the game
calls on its own EP tick, and writes no phase byte. It is named for the handler it calls, not for a phase the harness
cannot reach: a cell using it proves what the handler does when ticked, and does not prove the phase happened.

## Reader "pN.isnamed.Z.<words>": does a card count as named that?

`p0.isnamed.0.elemental_hero_avian` asks `CustomDuelOps.name_matches` - the single function every "named X"
effect in this tree calls - whether the card at (P, zone) counts as named "elemental hero avian". Underscores
stand in for spaces, because a key cannot hold a dot. Use it for a card whose effect CHANGES a name: 3214
Prisma's "this card's name becomes the sent monster's name" leaves every zone, pile and stat exactly as it was,
so a board read is green before the effect and after it, and proves nothing about the name. Measured
2026-12-07: the cell is RED on b88b5939 (Prisma sitting on the field answers no to Avian) and GREEN with the
effect in. The reader answers what the name lookup says, not what the card is printed as; a cell that wants the
printed id still reads `pN.field.Z`.

## act kind "ids_census": what the counts mean and where the method stops

The counts are a CODE READ of the four `custom_effects_<file>.gd` files plus the three shared modules
(`custom_duel_ops.gd`, `extra_card_effects.gd`, `custom_card_effects.gd`), not a run. They do not depend on the
character mode, so one mode (yugi) is enough for the census and Kaiba/Joey would re-read the same files. That is
the reason the census is not run in three modes.

The orphan list is "IDS entry with no dispatch case in that file's router". It is NOT "the card does nothing":
- the same card is often implemented in a shared module (id lists and helpers), which the router read does not
  see;
- an id inside a long `elif` chain or a `const` table is easy for a static search to miss. Two searches here did
  miss them: one matched function boundaries with `^func` while every function in those files is `static func`,
  and one excluded the owning file. A static search is not a reachability test; only a cell is.
- kb3039.json is a broken fixture (asserted=0, unasserted=3, failed=4, guards=4, unknown keys). Do not cite it
  either way. p19_3039_defpos.json is the working Kelbek cell and it is green.

## The opening deal SHUFFLES `deck_only`, so deck position cannot keep a card out of a hand

Measured three times on driver 07914f8, seed 1234, same fixture shape (the Brain Controller cell):
- `deck_top [[2522]]`: 2522 in P0's opening hand, deck came out `[1,47,2523,81,34,552]`.
- 2522 last of a ten-card `deck_only` `[34,47,81,5,1,73,552,500,34,2522]`: 2522 STILL in hand
  (`[2523,5,34,34,500,2522]`), deck `[552,1,73,81,47]` - not a prefix of the declared list, with both
  copies of 47 and of 1 straddling the split.
- 2522 last of an eleven-card `deck_only`: 2522 still in hand, deck=6.
`_scenario()` only assembles the deck list (duel_harness.gd:1997-2001); nothing in the harness sets the draw
order. **A card's position in `deck_only` therefore says nothing about whether it is dealt**, and a cell that
needs a card to be in the deck when the act runs cannot get that from where it put it.

What does remove the dependence: `clear_hand: <p>` empties that player's hand at act time (duel_harness.gd:4123),
so whatever the deal drew is gone before the act, and declaring the card twice in `deck_only` leaves a copy in the
deck to be found. The Brain Controller cell uses that shape, with a control cell next to it that proves the hand
stays empty and the card stays in the deck when the effect does not search. Measured: before the act hand=[] and
deck=15, after hand=[2522] and deck=14.

## `deck_top` places each listed card at index 0 IN TURN, so the card that must end on TOP is listed LAST (2026-12-10)

A cell that makes a card search the Deck needs to know which card the search will find, and the order in `deck_top`
decides it. The harness places each listed card at deck index 0 one after another, so the LAST card in the list is
the one at the top when the act runs.

Measured on 3238 Heroic Challenger - Clasp Sword: `deck_top [[3238, 3638]]` with 3708 Thousand Blades summoning
"the first Heroic monster in the Deck" summoned **3638**, not 3238 - the cell went red with `p0.field.any:3238` false
and looked exactly like a broken card. `deck_top [[3638, 3238]]` summons 3238 and the cell is green. When a summon
from the Deck reads wrong, read the deck order before reading the card.

## `deck_top` keeps a card in the deck when the fixture has NO `deck_only`

Measured 2026-12-09 on harness 07e1d288, seed 1234, `--game=yugi`, on the two cells that search the Deck
(3212 Spirit of Neos and 3214 Prisma):
- `deck_only [[2555,2555]]` plus a field entry for 3212: before the act `hand=[3212,2555,2555] deck=0
  decktop=0`. The deal took the whole three-card list, so both Deck searches found nothing and both cells
  printed PUMP GAP.
- `deck_top [[2555]]` and NO `deck_only`: before the act `hand=[2521,2522,2521,2522,2521,2522] deck=36
  decktop=2555`. The filler deck survives the deal and the declared card sits on top of it, so a Deck search
  finds it. Both cells GREEN with the same expects and no assert touched.
So the two keys are alternatives, not a pair: `deck_only` replaces the deck and the deal then eats it, while
`deck_top` places the card on top of the filler deck after the deal. The `clear_hand` recipe in the section
above is the third way, and the one to use when a fixture needs `deck_only` for some other reason.

### On Joey the deck's owner is the other player, and a refused `deck_top` is never placed

`deck_top` is looked up in the ENGINE player, which on Joey is `1 - p` (`duel_harness.gd:3421`, `var pdt: int = 1 - p if pile_joey else p`
if pile_joey else p`). A card declared under `deck_top[0]` must therefore be in ENGINE player 1's deck on Joey - the
other player's filler deck, not the one the fixture's `p` names. Declared on the wrong side it gets "!! deck_top:
card N is not in the deck of engine pX" and the card is on top of nothing.

**Decision (2026-12-09): a refused `deck_top` is never placed.** Moving a card that is not in the deck into it would
let the instrument satisfy the cell's own premise - the same defect class as an opponent's optional clause that
applies itself - and the cell would then measure a board the fixture never built. The refusal stays visible, and a
cell whose deck-top claim was refused is UNMEASURED rather than a guard note: nothing about the top of that deck was
tested, so there is no card verdict to give.

## A cell that reads a static value still needs an act, or it can never go red

A cell that only declares `expect` and no `act` is refused as `NO EXPECTATION REGISTERED: act kind '?' declared
an expect and returned without checking one, so this cell cannot go red`, and it also costs an
`UNDECLARED GUARD`. Measured 2026-12-09 on the four static-ATK cells written for 3200 and 3216: all four came
back RED with that pair of lines and an unchanged board, and adding `"act": {"p": 0, "kind": "hold", "frames": 2}`
turned all four GREEN with no other edit. So a static read (an ATK, a name lookup, a zone count) needs the
`hold` act to have a route to check. This is the same class as PROMPT LEFT OPEN and PUMP GAP: the instrument
refuses quietly and the verdict reads like a card that failed.

## A clause that resolves on activation must not declare `answers`

3212 and 3214 both resolve from the activation itself and open no prompt. With `answers: [1]` declared the
harness printed `PUMP GAP ... 1 of 1 declared answers were never used`, counted that guard as a failure event,
and both cells came back RED **while the board showed the effect had worked**: after the act `decktop=3212` and
`field={1:"2555@1000"}` on 3212, `gy=[2555]` on 3214. Removing `answers` from those two cells made both GREEN
with no other change. A PUMP GAP on an auto-resolving clause is the cell's own declaration being wrong, not the
card: read the `after:` line before calling it a card fault.

## "PROMPT LEFT OPEN" means the cell was never told what to press - not that the card failed

An act that opens an activation prompt needs its answer in the cell (`answers: [1]` for "Activate the effect of
X?"), or the act ends with the dialog still open and the effect never resolves. Measured: the Brain Controller cell
without `answers` came back RED with `!! PROMPT LEFT OPEN ... "Activate the effect of Brain Controller?"` and an
empty hand, while the card itself was fine; with `answers: [1]` the same cell went GREEN and the card moved.
So a RED carrying PROMPT LEFT OPEN is a statement about the CELL, and today a reader cannot tell it from a card
that did not work. Recommendation (not implemented): the census should count cells that ended with a prompt open
as their own bucket, the way it counts `no_declared_claim`, so "the harness was not told what to press" stops
arriving as a card verdict.

## A big log is not a hang: a declined prompt re-asks, and the engine prints a stack error

Declining the pick on card 2971 (the `dr_pick` cell with `"prompt_cancel": true`) makes the engine ask again in a
loop: measured 1024 asks and 10203 log lines for one cell, and every ask also prints
`ERROR: Stack underflow! (Engine Bug)` from GDScript's `exit_function`. The cell still finishes, the board is
untouched and the verdict is an ordinary one, so a log that size is not a hang and those errors are not the harness.
A `prompt_pick` label that matches no offered option now takes the same path, because it is declined instead of
answered (measured 292 asks), so a lane meeting either should read the CELL line and the board rather than the error
count.

## An activation cell sets a13408 bit 1 itself: a green proves the engine, not the finger

Bit 1 of `0xa13408` means "an action has been chosen and may be executed". Without it the action executor at `0x53a400`
is never invoked, so nothing happens however correct the card is. It is written in exactly three places in the game:
`duel_port_o.gd:512` for the CPU's hand-effect preparation, `duel_port_f.gd:888` behind `f579890()`, and this driver at
`duel_harness.gd:5420`, `:6779` and `:8905`.

So every activation cell here sets that bit by hand. That is right for what the driver is for - it tests the engine, not
the finger - but it means a green activation cell is evidence that the engine resolves the card once an action has been
chosen, and it is not evidence that a player can activate the card. No number of cells written this way will ever catch a
defect in the path between the press and that bit; that path has to be driven for real (see the online rig, which presses
through the scene's own input handler) or observed on the screen.

Do not "fix" this by making the driver stop setting the bit: every activation cell would go red for a reason that is not
about the cards.

## A red is a question about the CELL before it is a verdict about the card

Three separate ways a cell has been red tonight for a reason that was not the game, all measured, all in this file's
own history:
1. A MISSING ANSWER. An act that opens an activation prompt needs `answers: [1]` in the cell, or the dialog stays open
   and the effect never resolves. The Brain Controller cell came back RED with `!! PROMPT LEFT OPEN ... "Activate the
   effect of Brain Controller?"` and an empty hand while the card was fine; with the answer it went GREEN and the card
   moved.
2. A DECLARED ANSWER FOR A DIALOG THAT NEVER COMES. The opposite fault: `auto_dlg: true` / `ui_ans` / `jdlg` on an act
   that meets no dialog prints `!! NO AUTO DIALOG`, which charges a failure event and a guard and reddens the cell
   BEFORE its expect is read. The Tornado Bird flip looked like a card red; the board showed 2631 already back in P0's
   hand and the claim was never evaluated. Removing the three keys made it GREEN with the same board.
3. A CHECK THAT COULD NOT EXPRESS THE THING. PF20 rejected three token cells for expecting 1924/1920 in a field slot,
   because a token is CREATED by the act and starts in no pile, so no declaration could ever name it. The fixtures were
   right and the check was wrong; the fix is the token exemption, not an invented declaration.
So when a cell goes red, read the log for these three before concluding anything about a card: a prompt left open, an
answer declared for a dialog that never came, and a reject that says an id is declared nowhere. Each of them has
already cost a night's worth of "the card is broken" that was not true.

A fourth shape does not change a verdict but does make the log lie, and it is worth knowing before it is quoted: a
handler that does its work and then FALLS THROUGH to the end of the chain has its claim read by the generic activate
path, which prints `can_activate: false` and `.. act REFUSED (can_activate=false): reading the expect against the
refused board` for a cell that was never refused. The attack_declare cells did exactly this: same board, same asserts,
same GREEN on both sides of the fix, but six cells printed a refusal that never happened. A line that says an act was
refused is evidence only if the handler actually refused it.

## The rendering driver under xvfb: measure it in your own log, do not assume the flag helps

Corrected 2026-12-06. An earlier version of this section claimed xvfb's default driver cost ~62x per frame. That was
wrong, and the way it went wrong is worth keeping: the run it was inferred from had been killed before it finished, and
the frame count came from counting `JB f` lines - which print only when the engine's state CHANGES, not once per frame.
Counting print lines is not counting frames.

Measured on one box, the reference joey battle cell (`ojama_plain_joey.json` cell 2, verbatim), 6 frames, 0 live Godot
before and after each run, every configuration printing the same line: `OpenGL API 4.5 (Core Profile) Mesa
23.2.1-1ubuntu3.1~22.04.3 - Compatibility - Using Device: Mesa - llvmpipe (LLVM 15.0.7, 256 bits)`.

| configuration | act time for 6 frames | per frame |
| --- | --- | --- |
| xvfb, default driver | 2955ms | 0.49s |
| xvfb, `--rendering-driver opengl3` | 4347ms | 0.72s |
| headless | 4102ms | 0.68s |

On this box the flag switches nothing, because the default under xvfb is already OpenGL llvmpipe. The three numbers are
within run-to-run variance of each other and the flag is not a speedup. A second lane measured the same thing
independently: its default under xvfb is already OpenGL, and the same cell ran 46.3s with the flag against 32.9s
without - variance, not a path.

So the rule is not "always pass the flag". The rule is: read the renderer line in your own log before you attribute a
per-frame cost to anything, and if your default is already OpenGL, say so rather than quoting a speedup you did not get.
Where a box does fall back to a non-OpenGL driver under xvfb, the flag is the thing that brings it back to llvmpipe - but
that is a per-box fact to measure, not a rule to copy.

## act kind "joey_battle": the direct call only reaches the battle table when the act supplies the tap

Swept all 25 joey_battle cells in the corpus (one process per cell, 12 frames each, results in `sweep/results.jsonl`,
2026-12-06). 17 advanced past step 1, 8 stalled at step 1, and the rule below matches all 25.

The rule the 24 well-formed cells follow: the table moves past step 1 if the attacker is fixture player 1, OR if the act
carries `ui_target`. Measured, cell by cell:
- `p: 0` with no `ui_target` -> stalls at step 1: ojama_plain_joey#1, #2, #4, #5, ojama_plain_joey_dlg#0, #1,
  swords_woman_joey#0, #1. `probe` alone does NOT save it - the two `dlg` cells carry `probe: true` and still stall.
- `p: 0` with `ui_target` -> advances: jb5#0, jb7#0-2, leg_joey_battle#0, leg_joey_battle_kc#0, ojama_joey_battle#0-3,
  ojama_plain_joey_ctrl#0, #1, pr3272_joey#0.
- `p: 1` with no UI keys -> advances: ss_cards_c16_joey#1 (step 4), ss_mrs_joey#2 (step 7), #3 (step 4).
- wr3315_joey#0 first came back with no state lines at all, and that was the sweep's own per-cell `timeout 50`: the cell's
  setup_tail is 39s and the whole run is 54s, so it was killed before its act ran. At `timeout 95` it advances to step 4.
  A cell that prints nothing is not evidence about the game until the budget that killed it is named.

So a joey_battle cell whose attacker is fixture player 0 and whose act does not set `ui_target` measures a table that
never leaves step 1: it writes the pair register, calls f5a4090, and waits for a tap nobody sends. That is the gap
`joey_pbattle` fills - it supplies the touch on the attacker, and the same table then walks steps 1 to 11.

## A cell that needs more frames than one run allows is not scoped yet

Do not raise a cap to fit a cell. Measure the frame count at which the battle actually resolves, cut the cell to that
count, and put the measured count in the cell and in the message that quotes it. The reference joey battle resolves by
frame 29 (damage at f24, the destroyed monster in the GY at f28, the table back at step 1 at f29), so the 200 frames the
reference cell asks for are ~170 frames of nothing. Setup alone is ~38s (setup_idle 12.7s + setup_tail 27.0s), which is
why a 200-frame cell cannot fit a single call: 38 + 144 = 182s at 0.72s/frame.
A pile assert is not evidence of absence below ~250 frames. Measured 2026-12-06 on three p_attack cells on yugi and
kaiba: at 80 frames the battle damage has already landed (the lp moves) and the destroyed card is NOT yet in the
graveyard; at 250 frames it is. So `grave.has` / `banish.has` taken at fewer than ~250 frames after a battle reports a
short budget, not a missing card - a false "the defender never reaches the GY" came out of exactly this.

## act kind "p_jst": the Joey S/T set declared by the INPUT, with jst as the control

`jst` (and `jst_up`) put a card into an S/T zone by calling `CustomDuelOps.set_st_from_pile`, which moves
hand -> zone through the engine's own placement primitive with no menu action, no action cost and no turn. A cell
that goes green on that board has proved the zone, not the route a player takes to put a card there.

`p_jst` writes none of `0xa57802`, `0xa5780b`, `0xa5780c`, `0xa5780e` and never writes bits 3-6 of `0xa57804`. It
turns on JoeyPortZJ's own human-input layer (`ui_enabled`, `ui_set_cursor`, `ui_press` through the adapter's
`set_frame_input`), puts the cursor on the hand card and presses it; the engine's own hand menu (`f5b8910` over the
`0x5dd980` action table) offers the actions, and the confirm is pressed on the action the fixture names. The engine
then writes the slot registers itself and the Set is READ BACK from the board.

Keys: `card` (id, must be in that player's hand), `p` (scenario player), `frames` (default 240), `action` (the action
code the fixture expects the engine to offer; **4** is what the engine offers for a hand S/T under mask bit 0x10,
**11** is "place in defence" for a monster), `settle` (frames after the set, default 120), `answer` (for a dialog the
Set opens; an undeclared dialog is a PUMP GAP, not a silent answer).

What it asserts by itself: nothing. The claim is the cell's `expect` (`p0.field.5`, `p0.hand.has:<id>`), and the act
fails with a guard when the engine never takes the Set from the press - that guard is a statement about the route,
not about the card.

Measured (2026-12-06, driver md5 46aac12f59f84a977572770cb612cec2, Godot 4.7.stable.official.5b4e0cb0f, yugi data
pack, `--game=joey`, xvfb + `--rendering-driver opengl3`, no Godot process before or after): `pjst_joey.json`, three
cells, rc=0, executed=3 asserted=6 failed=0 guards=0, `expect_fail_ran=1` `excluded=2`.
- p_jst, 2780 Dragon's Bead in hand: press 0x201 on the hand card at f0 -> menu 0x10 action 4; confirm 0x200 at f4 ->
  `field={5: "2780(fd)"}`, hand 6 -> 5, `SET BY INPUT zone=5 face_up=false`. GREEN on `p0.field.5 == 2780` and
  `p0.hand.has:2780 == false`.
- control, the same board seeded by `jst` with no press: GREEN on the same two keys. The expects describe the board,
  so they cannot tell the route by themselves - which is why the next cell exists.
- negative control, the same board and the same expects with NO press and no `jst`: RED on both keys
  (`expected (CONTROL, must fail) p0.field.5 == 2780.0, got 0`), `expect_fail_ran=1`. The cell can fail.
- `--control` on the p_jst cell alone: rc=0, controls=2 caught=2 holes=0 - both flipped expects were rejected.

Limits: Joey only (there is no Core arm; the act refuses on Core by name). It drives the hand menu, so it measures
the menu entry and the placement - not a turn, not the set-turn mask, and not a chain. `jst` remains the seeding
path for fixtures that only need a card in a zone.

## The four shapes of a false result

Every wrong answer this harness has produced on 2026-12-07 is one of these four. Three of them print a line you can
grep; one prints nothing at all.

1. **An act declares an expect and never checks it.** Caught, and it is the only one that is: the run prints
   `NO EXPECTATION REGISTERED: act kind '<x>' declared an expect and returned without checking one, so this cell
   cannot go red` and charges a failure. The cell is red and can never go green, which is the safe direction. A cell
   in that state measures nothing until the act is fixed.
2. **An act checks the wrong thing.** Not caught, and it looks exactly like a pass. The only defence is that the
   assertion names the card id and the number, not a count and not a shape.
3. **A cell answers nothing and lets a default decide.** A prompt opens, no answer is declared, and the harness
   takes the default - which for an optional question is usually "no". The run prints `PUMP GAP` and, before that,
   `ASK QUEUED`. A card that did nothing because it was declined reads identically to a card whose effect is broken.
4. **A fixture places a card the engine reads as a different class.** The board looks right and the number is real,
   but it is the wrong card's number. The run prints a `PF08` fixture warning naming the card and the zone. A monster
   placed in an S/T zone, or a card that is a monster in this tree and an Equipment in the real game, both land here.

If a red looks like an engine defect, read the warnings before the assertion. On 2026-12-07 two "engine defects"
were shape 3 and shape 4, and both warnings were printed in the log the whole time.

## Fixture facts that cost a cell (measured 2026-12-07)

- **clear_hand is a PLAYER INDEX, not a flag.** It reads `int(sc["clear_hand"])`, so `"clear_hand": true`
  becomes player 1 and empties the OPPONENT's hand. Write `0` for the acting player. A cell that declared an
  empty hand and saw six cards was reading this, not a card effect.
- **The dealt filler is traps and spells, not monsters.** 2521 is a trap and 2522 is a spell (the pre-flight
  says so when a fixture puts them in a monster zone). Any gate that needs a monster in hand is false on the
  natural opening hand; declare one.
- **negate_chain_entry(target_link) needs a real entry.** `-1` early-returns and `0` with no entry destroys
  whatever zeroed memory names. Use `act.chain_entry {p,z,idx}`, which writes link `idx` at 0xa15e80 and sets
  the chain count at 0xa15fc0.
- **The st_native `activate` step does not run the custom resolve.** The card leaves the S/T zone and nothing
  else happens. The act-kind route (`kind: "activate"` + `ctx`) is the one that measures an effect.
- **Races are indices 1..20**, per `custom_duel_ops.gd:4976`, not the printed game's bitmask.
- **tribute_zone does not clear the zone inside the call.** A loop that re-reads the field between payments
  re-picks the SAME zone and pays it twice. 3683 Plasma's 3-Tribute summon chooses all three zones first and
  pays them after; the first version of that arm tributed one monster three times. Same family as any helper
  whose side effect the caller assumes: read what it leaves behind, or choose every target before paying any.
- **A card that can target ITSELF always opens a picker, so the row must be declared.** 3278 Contrast HERO Chaos
  targets "1 face-up card on the field", which includes 3278, so a board of 3278 + one opponent monster has TWO
  candidates and never auto-resolves. Measured row order on that board: row 0 is the opponent's monster, row 1 is
  3278 itself (a first run declared row 1, negated my own card, and read as a card bug until the row was checked).

## qp7_setup_clear.json - the setup-clear test, both directions

Seven cells (sweep S/T 2520, 2571, 2717, 2868, 2901, 2984, 3112), per-cell `clear_engine_dialog` keys stripped, so
each cell's only prompt is the setup's own opening-phase response message (type 1, msg 204).

- On a harness carrying the setup clear (`4eeab60f`, `5d37d639`): 7 of 7 GREEN, 28 asserts, every cell
  `setup_clears+1`, 7 cleared lines.
- On a harness without it (`a8315e4e`): 7 of 7 RED, same 28 asserts, each cell `PROMPT LEFT OPEN` on the msg 204
  dialog.

Both directions are the test. A run of this file that is green on a harness without the clear means the clear has
leaked somewhere it should not, and a run that is red on a harness with it means the clear has stopped working.
Green here means the Set landed and survived a turn change; it says nothing about activation.
## Pack id count: 836, and where that number comes from (2026-12-08)

The census's `ids=` figure is `CardDB.by_id()` walked over 1924..4000 on the data pack the run uses, and on this tree it equals the distinct `internal_id` values in `game/assets/cards/extra_cards.json` exactly: 836 rows, 836 distinct ids, no duplicates, min 1924, max 3696. No base table adds an id in that range: `common/bin/card_intid.bin` in the shipped pack holds no value between 1924 and 4000 at all.

So a count of 832 with max 3694 is a DIFFERENT FILE, not a CardDB that resolves ids the file does not contain. The stale build-100 base `0b20d822` carries 829 ids with max 3694, and the seven ids added since are 3613, 3614, 3615, 3618, 3625, 3695, 3696. Any set of 832 with max 3694 is that older file plus three of those seven, and it cannot contain 3695 or 3696. Fixtures do declare both: 3695 in `hero97_dead_end_prison.json`, 3696 in `hero97_infernal_prodigy.json`, so on a tree carrying the older file `cells_unnamed` rises by at least 2 and 1359 is not quotable there.

Quotable pair, for the tree that lands: 836 ids -> `cells_unnamed` 1359, `cells_all_unnamed` 339, denominator 3077.

## Fixture provenance: the boards in the four PF08 fixes and the PF13 cells (2026-12-08)

These boards are verified against the engine, not against a pack that can name every card in them. Declared ids per cell, split by whether the data pack names them (named = in extra_cards.json; unnamed = absent, so the engine deals a card the pack cannot name):

| file | cell | named | unnamed |
| --- | --- | --- | --- |
| probe_1059_share_the_pain.json | BOARD 1059 | 2555, 2561 | 1059 |
| probe_1059_share_the_pain.json | NATIVE ACTIVATE 1059 | 2555, 2561 | 1059 |
| native_st_overblock.json | A 500 Man-Eater Bug flip | 2634 | 500 |
| native_st_overblock.json | B mutation control | - | 37, 500 |
| native_st_overblock.json | C CONTROL (expect_fail) | 2634 | 500 |
| native_st_overblock.json | DH335 native Spell | 2634 | 37, 335 |
| native_dh_2576.json | WITH Fallen Paradise 2576 | 2576, 2677 | 37, 335 |
| native_dh_2576.json | WITHOUT 2576 (control) | 2677 | 37, 335 |
| native_dh_2576.json | CONTROL (expect_fail) | 2576, 2677 | 37, 335 |

A green on these cells says the act reached the right zone and produced the right events. It does not say every card in the scene is a card the pack knows. The audit lane reached the same split independently. ss_prims.json is a different file, not touched by this commit; its cell A declares 40, 64, 81, 556, 1002, all unnamed.

## CORRECTION (2026-12-08 04:17): the 1359 unnamed figure was a fragment pack

The pack-id section above was written when the data dir had no base card table
(`common/db/cards.json` absent). With the base table present - 1,114 rows, md5
0181d3b43313038a8ee1c19503f55a68 - the same census on the same tree reports:

  CARD SOURCE engine tables (base: 1113 ids + custom: 839 ids) union=1952 ids
  PRE-FLIGHT VERDICT rejected=7 | files=644 cells=3102 | pack_ids=1952 cells_unnamed=0 cells_all_unnamed=0
  == PF-PACK NAMES ids=1952 cells_unnamed=0 cells_all_unnamed=0 of 3077 cells that declare an id (0.0%)

The two lines agree because the census walk starts at 1. It used to start at 0, and the base table carries one
row with \`internal_id 0\` (index 816, the Blue-Eyes entry keyed by password 89631139) which CardDB resolves while
the pre-flight's id-file reader keeps only positive ids - so the census read one higher than the pre-flight
(1950 against 1949 on the tree this section was first written on). No cell can declare id 0: the unnamed-id check
skips k <= 0, and the loader refuses such a row outright ("internal_id must be greater than 0, the card cannot be
played"). Index 817 carries the same card at \`internal_id 2000\`, which is the playable one. The numbers here are
the tip's: the custom pack is 839 rows at this head, three more than the 836 this section first quoted.

A static check agrees: 1,114 base ids + 836 pack ids = 1,950 union, and ZERO cells
declare an id that neither table names.

So `cells_unnamed=1359`, `cells_all_unnamed=339` and `44.2%` describe a pack that
was missing its base table, not the corpus. Do not quote them as corpus facts. The
quotable line on a complete pack is 0 unnamed of 3,077 declaring cells. The section
above is kept as the record of what a fragment pack looks like, because that is a
condition other lanes will hit again.

## Every gate needs a negative control

A gate that refuses everything passes a cell about the one card it was written for. The pair that
proves a rule is three cells, not two: the case the rule must refuse, the same case allowed once the
condition no longer holds, and a case the rule must leave alone. Without the third, a blanket refusal
and a correct restriction look identical, and the cell goes green for the wrong reason.

Written after 2026-12-08: a "cannot be Special Summoned from the GY the turn it was sent there" gate
was measured with two cells, both green, while the code refused EVERY card that entered the GY that
turn. The third cell - an unrestricted Normal Monster sent to the GY this turn, revived by Monster
Reborn - was red against that build and green against the corrected one. It took one run to find.

The same rule applies to a record, not only a gate: if a fixture can pass because a reader fell back
to its own default, the fixture is measuring the default, not the change. Pair it with an instrument
print that shows the value the code actually wrote.

## A cell label is prose; the expect is the measurement (2026-12-08)

The W cells in `battle_atk_survivors.json` are named for the value they were written to prove -
"W 3034 Mirage Knight 2800 vs 1850: window 4650, after 2800" and "W 2660 Unstoppable Exodia 0 + LP 8000:
window 8000, after 0". Both cells are RED, and the judged claims say so plainly:

    !! expected p0.atk.0 == 4650.0, got 6500
    !! expected p0.atk.0 == 8000.0, got 14000

The label describes the intent, not the measurement. A run log prints the label next to `=== W`, so a reader
scanning for a familiar number finds it in the cell name and moves on with a passing impression while the cell
is failing. The three lines that carry the truth are `!! expected ... got ...`, the `== CELL ... RED` line and
the census (`judged_rejected=2`); the name carries none of it. Name a cell for the condition under test
("W 3034 Mirage Knight vs 1850: damage-step gain is paid once"), never for the value you hope to see, and read a
cell's verdict from its claim lines and the census rather than from its name.

## The standby arms pump their answers, and refuse a window they were not told about

`m2_phase` (Monsters2.on_standby_tick) and `standby` (Monsters1.on_standby_tick) both ASK the player questions - 3154
Woodsman's optional, 3158 Ocean's pile pick - and neither arm pumped an answer before this change, so a cell that
declared one had it consumed by nobody and read as a card failure. Both arms now follow the p16_steps rule: auto_answer
goes to -1 ONLY when the cell declares answers or list_picks, because at 0 the engine answers itself, the window never
opens, and the pump finds nothing.

A window that opens and that the cell did not declare is a PUMP GAP naming it, never a silent auto-resolve. A cell that
declares an answer and gets no window at all is charged the same way, so a pump that is unexercised says so out loud.

The standby tick asks TWICE. With 3154 Woodsman on the field and 1003 in the graveyard, the same "Activate the effect of
Elemental HERO Woodsman?" dialog opens, is answered, and opens again, so the exercising cell declares two answers. That
is measured from the log's two LIVE_CHOICE lines, not inferred.

Exercised on the `m2_phase` arm only. `standby_pump.json`'s first cell is GREEN in X11 (answers [1,1], 1003 ends in
hand) and its second cell, the same board with no answer declared, is refused with the window named. The same first cell
in headless is refused, because a headless run cannot make a player choice. The `standby` arm is proven by symmetry and
by the three existing standby cells, whose verdicts are unchanged before and after this change (`AD3 standby -> LV5`
PROMPT LEFT OPEN, now carrying a named PUMP GAP; `AD3 standby no LV5 in deck` GREEN; `AD3 standby Joey` NOT JUDGEABLE),
so no cell exercises Monsters1's pump yet and that is stated rather than implied.

## fmenu_pick: pressing a menu entry, not calling it

`{"kind":"fmenu_pick","p":0,"z":0,"phase":2,"bit":8,"frames":40,"settle":30}` hovers the zone, lets the PORT write the
action mask into 0xa1340a, reads that mask, and clicks only when it advertises the bit the cell asked for. Two loud
failures: the mask never offered the bit, so a click there would be pressing an entry the menu does not offer; and a
click that moved nothing (no mask change, no dialog, no list), which is not the card doing nothing.

The landing test is deliberately not "the mask changed". Measured on 3511, the ignition click left the mask at 0x28 and
opened a dialog instead, and on a slower frame the dialog appeared a frame or two after the click. So a click counts as
landed when the mask, a dialog or a list moved, and `land_frames` (default 8) watches a short window before calling it
dead. An act built on "the mask changed" would be a permanent false red on exactly the cards it is for. The two older
click drivers do not share that assumption: the net-act driver and the uiclick block re-read the mask at the top of
every iteration and keep looping, so they never judge a click on the frame it happened.

NOT EXERCISED ON THIS BRANCH YET. The author's exercise ran on harness 5d0f5845 with 3511 on the field at phase 2 and
read mask 0x28, bit 8 offered. On this branch the same board reads mask 0x20 in both X11 and headless, so bit 8 is
never offered and the act fails the cell on its own no-offer guard. The reachability of that entry differs between the
two lines, and until a board on this branch offers it, the act is in but unproven here.

## REFUSED is a third outcome, not a shade of RED

A cell can end three ways now: GREEN, RED, or REFUSED (<why>). REFUSED means the cell was stopped before the act
measured anything about the card, so it is neither a pass nor a finding: it is counted on its own line (`refused=N` in
the trailer and in `== CELLS`), named per cell, and charged to neither failures nor guards. A cell refused at the
unasserted-expect gate prints `NO EXPECTATION DUE` instead of `NO EXPECTATION REGISTERED`, because its expect was never
due rather than never checked.

THE HEADLESS NO-PROMPT GUARD USES IT. A prompt-shaped cell in a headless run is refused, not failed: the window it
depends on is never queued headless, the effect takes its automatic option, and any claim about the choice describes a
board no player chose. Measured on `refusal_mode_pair.json`: headless -> 2 REFUSED with the reason, `refused=2`,
`failed=0`, `headless_prompt_cells=2` on both sides of the change; the same fixture under X11 -> 4 GREEN, `refused=0`,
exit 0. Before this, those two cells were RED and the report showed a card defect that did not exist.

THE RUN STILL CANNOT READ AS CLEAN. With refusals and no failures the exit line says `EXIT NONZERO FROM OTHER BUCKETS:
prompt_cells_not_record_only=2` and exits 1. That is deliberate: cells that were never judged must not disappear behind
a green-looking summary.

## Five numbers that meant something else

A confident wrong reading has come from a number whose meaning the reader assumed, five times in one day: `hand_slot`,
`table_index`, `internal_id`, the row index, and the option-list position. Each was a real number read as a different
real number, and each produced a report that looked like evidence.

The one to carry: a lane reporting a fixture lie must name the card ids from the card table, not from the order the
option list printed them. The list is not in zone order, so "2591 came first, so 2591 is the card the cell names" is an
assumption - and it produced a confident report that the level-up fixture was inverted. It is not: 2591 is Horus and
2636 is Silent, the cell declares and expects the Silent outcome correctly, and both directions measure green on the
pin. A fixture-lie claim that cannot name the ids from the table is not a finding yet.

## The exit code: 0 measured, 1 failed, 3 refused to start, 4 not measured

Four codes, and each means exactly one thing:

- `0` every cell that ran was measured and passed.
- `1` at least one cell failed, or a declared cell never ran, or a cell was refused, or a record-only cell raised events. The `EXIT NONZERO FROM ...` line names which.
- `3` the run refused to start: another Godot was alive. That is the process guard and it has meant that since it landed.
- `4` no failures, and at least one cell was UNMEASURED.

A run that exits 0 has no unmeasured cells. If you see 4 there is nothing to fix in the card, something to fix in the cell: the reason is on the cell's own `== UNMEASURED` line, and it is one of four - the engine asked and nobody answered, the instrument's own guard, the pack hash, or no delta.

4 is its own code rather than another non-zero for one reason: every lane greps for red. If UNMEASURED returned 1, a lane would see a red that is not a card finding and learn to ignore the exit code, and the code would stop carrying information.

THE LAST LINE PRINTS THE NUMBER AND ITS MEANING, so nobody has to consult this table to read the tail of a log: `== EXIT code=4 (no failures, and at least one cell was UNMEASURED)`. A run that ends in `EXIT 4 NOT MEASURED` also names the count and the cells in the same shape as the census.

NOT PORTED ONTO THIS BRANCH: the other lane's refusal for a cell that opens an optional window and declares no answer at
scenario or step level (`_answer_declaration()` and its key list). Until that lands, such a cell reads PROMPT LEFT OPEN,
which is a different and still-loud verdict.

## A cost-absent control cannot be built by removing declared cards

The harness's filler hand contains Spells of its own (Brain Control turned up in a picker on a board that declared a
single Spell), so a hand in this harness always holds more than one Spell and "pay a Spell as cost" can never be made
impossible by taking cards out of the declaration. The spell lane tried exactly that for a control and got
`can_activate TRUE` with four cards in the GY: the condition it meant to remove was never removed.

A control that silently keeps the condition it was supposed to remove is worse than no control, because it reads as a
card ignoring its own cost. Building it needs a filler hand with no Spells in it, which is a fixture capability and not
something a cell can work around.

## A cell measured on one tree and quoted on another is not a measurement

2026-12-08. Two disagreements in one afternoon were the same mistake: a verdict read on one tree
and reported against another. Book of Moon's response question opens on mask/recut and never opens
on build-100; Ra reads a computed 1000 on one tree and a printed 4000 on the other. Neither is a card
defect and neither is a branch commit: mask/recut has an EMPTY product diff since merge base 6def337b
(`git diff --stat 6def337b HEAD -- game/duel`), so it carries no product change at all, and build-100
is 24 commits AHEAD of it on duel/. The lesson is cheap to state and was expensive to learn twice:
quote the tree sha and the harness md5 on the same line as the verdict, and when two lanes disagree
about a card, compare the two trees' product diffs before comparing the two verdicts.

## A PUMP GAP is not a finding until you know which dialog was involved

2026-12-08. Two rules, both earned by getting them wrong first.

**Which dialog.** The engine raises its own opening-phase response message during setup: type 1, msg 204,
buttons 2, default -1, response_prompt true. It stands while the board is dealt, so a cell that measures what
the ACT does can end up answering that message and reading green, or reporting it open at cell end and reading
PROMPT LEFT OPEN. Neither is about the card. build-100 clears it in the setup phase, once per scenario, before
any act dispatches (b100 duel_harness.gd:2792, and it prints "HARNESS cleared the setup's engine response
dialog"); this lineage does not, so on this harness a declared answer can be consumed by the setup message and
a prompt-shaped green can be the cell answering the opening phase. Measured on the mound_2619 Book of Moon
pair: the same fixture, same product tree, my harness green (it answered msg 204) and build-100's harness RED
with a pump gap (it had cleared msg 204 and the act raised nothing). The card opened no act-time window on
either. **A green on a prompt-shaped cell is only evidence if the log shows which dialog was answered.**

**Which level, and whether it matters.** An answer declared at scenario level, at act level, and at both was
run on build-100's harness against the same cell: all three were charged the same pump gap. The declaration
level is not the discriminator on that path, and a rule that says "check the level first" would send the next
person down a road that does not exist. What a pump gap means is narrower: the pump never consumed the answer
on that act path. Find out whether a prompt opened at all, and if one did, which one.

Carry the harness md5 on the result line itself. A cell quoted across two harnesses is not a measurement.
A COMMENT-ONLY commit is not a new harness for the purpose of that rule: if the diff touches only comments and the
commit message says so, a cell measured on either side of it stands, and re-running the corpus for it is work spent
to obey a rule that was never about text. Measured example: 3e60689f -> 1b14b107 (d53d9747, +6 lines, all comment,
the flip op's route measurement); every cell measured on 3e60689f stands.

## LOC: "field" is 0 and "st" is 5

`const LOC` (`duel_harness.gd:12`) maps `field` to 0, `st` to 5, `fspell` to 10, `hand` 11, `fusion` 12, `deck` 13,
`grave` 14, `banish` 15. Passing 5 for a field zone resolves in the Spell/Trap zone, finds nothing, and
`resolve_chain_link` returns TRUE having done nothing - so the cell goes red for a reason that has nothing to do with the
card, and the red gets attributed to the thing under test.

A function that reports success on a no-op is worse than one that fails: two runs of red that read exactly like a join
defect were that one constant. Check the LOC value before believing a chain-link red.

## Which pump owns which picker

Two facts that cannot be inferred from a cell that passes, reported by the corpus lane against the merged driver (the
line numbers are that tree's and were not re-derived here):

- A prompt raised INSIDE an attack declaration is answered by `_pump_live` (`duel_harness.gd:13961-14127`, which owns the
  declare picker), not by `_pump_choices`. Answered with `_pump_choices` the log shows no window at all and the effect is
  silently never written (`hermos_copy_cid` stays unset), so the card reads as failing to copy when in fact nobody
  answered its prompt.
- One declaration can open TWO windows in sequence: a Yes/No ("...take the name of an Effect Monster in your GY?") and
  then the pick of which monster. A caller that answers only the first leaves the effect unwritten. The pump has to run
  until no window is left; the log shows `LIVE_CHOICE dialog 1: ...` and then `LIVE_CHOICE list row 0 of 1 kind=custom`.
- `record_only` together with an `expect` is rejected outright as "FIXTURE REJECTED (nothing measured)". That is
  intended: a record-only cell may not also claim an outcome, and the rejection is how the two are kept apart.
  READ THE rc AND THE REJECTION LINES, NOT THE MASK OUTPUT. A key added to a record-only cell does not measure it, it
  DISABLES it: the cell prints no verdict at all, so a sweep over many files reads it as a clean file. Ten cells
  vanished that way in one sweep on 2026-12-10 before anyone noticed the rejections.

## The mask keys: three readers, three states, and a trap that eats cells

A `core_hand_action` calls `f53a400` directly and never reads the hand-menu mask (`duel_harness.gd:7046`), so a cell
that normal-summons a card asserts nothing about whether the menu would have offered it. `expect_mask_has` /
`expect_mask_not` state that separately.

THREE READERS, THREE PRINT LABELS. Grep all three or a file's mask output reads as absent:

- `CMENU` - the hand menu, acts `core_hand_action` and `core_menu`.
- `ZMENU` - the zone menu, act `fmenu_zone` (print and assert around `:7310`).
- `JZMENU` - the Joey zone menu, act `joey_menu` (`:7432`).

The hand-menu bits: `0x1` Normal Summon, `0x10` Set, `0xc00` Special Summon. The zone menu uses its own bits (`0x8` is
the ignition bit the Reactor Slime cells assert).

THREE STATES FOR A CELL YOU ARE ABOUT TO KEY, and only the first belongs in a patch:

- KEY - the cell already asserts something the act moves, and the mask states the summonability the act needs to happen
  at all. This is the whole population worth adding.
- STATIC - the mask is already what it must be when the cell starts, so no mask key can measure anything there. A
  `expect_mask_not` on such a cell is NOT a claim: the harness reports UNMEASURED with "every asserted key already held
  its expected value before the act". Measured on `ss_banish_cost`'s "cost only in opp gy" cell - UNMEASURED with no
  mask key at all, UNMEASURED with `expect_mask_not`, and RED with the wrong `expect_mask_has`. The wrong key did not
  measure the cell, it manufactured a red. The repair for a STATIC cell is never a flipped key; it is a key on
  something the act moves.
- NO KEY - the claim lives elsewhere (a `record_only` print, or another assertion shape). Leave it alone.

A key placed by the act's action number rather than by what the cell claims is the same defect as a green that tests
nothing, pointing the other way: `action 0 -> [1]` on a cell whose act card is a distractor asserts a bit the cell
never needed, and reads a mask the distractor's own card produces.

## A single legal candidate means no prompt, so a pick test needs two

Two different helpers sit behind "the card chooses something", and they behave differently:

- `choose_pile_card` (hand, Deck, GY) takes the only legal card silently and opens a window only when there is more than
  one candidate (`custom_effects_monsters_2.gd:159`). A cell that wants to measure a pick must therefore give the card
  TWO legal candidates and declare `list_picks`; with one candidate there is nothing to measure and a declared `answers`
  will be left unused, which is a PUMP GAP.
- `choose_zone` (`custom_duel_ops.gd:3330`) never prompts at all. It scores the candidates (`eff_atk + level*10`) and
  takes the best, so a targeting card that uses it picks for the player no matter how many candidates exist. Measured on
  Inferno Fire Blast with two Red-Eyes B. Dragons on the field: no window, no answer consumed, damage dealt, cell green.

`list_picks` takes a ROW INDEX, not a card id; a card id is refused as "row 81 is outside the list".

Two cells in `redeyes.json` are load-bearing controls and must not be tidied away: "Cards of the Red Stone" and
"Black Meteor Dragon (SS from hand)" each declare an answer that IS consumed - remove it and the cell goes red on
"custom prompt ... opened with no declared answer". They are the file's proof that the instrument can see a custom prompt,
consume a declared answer, and complain when the answer is missing.

## Four rig facts, 2026-12-08 (read these before believing a log)

**1. A fresh worktree cannot run until it is imported.** With no `.godot/global_script_class_cache.cfg`, every autoload
that references a `class_name` fails to parse (BuildInfo, Layout, NativeClock, ArabicDialogs, NetLatencyTrace come back
undeclared), `platform_input.gd:155` then emits tens of thousands of error lines (50,716 in the measured case) and the
harness never prints a single line of its own. That looks exactly like a broken cell and is not one. Fix: one import
pass, `--headless --editor --quit`, 13.5 s, which writes `.godot/global_script_class_cache.cfg` (24,204 bytes) and is
byte-comparable to a known-good tree; the same slice then ran in 11.8 s with zero script errors. Three lanes hit this
independently on the same afternoon.

**2. The audio driver was tested and is NOT the cause; do not re-test it.** 16.6 s without the flag and 15.4 s with it,
both runs complete and green. `--audio-driver Dummy` stays on invocations only because it costs nothing. The real rule
is the one that matters: a log that ends at the OpenGL banner is a STARTUP failure, not a run that produced no
verdicts, and the RUN-minus-DONE check cannot see it because neither line was ever printed. Read the last line of the
log before reading the counts.

**3. `c: 0` is face-UP and `c: 1` is face-DOWN.** A "face-up continuous trap" written with `c: 1` places a face-down
card and measures nothing while coming back green for the wrong reason. The mask agrees: 0x20 face-up ATTACK, 0x40
face-up DEFENSE, 0x2 face-down.

**4. The zflag reader returns `false`, not `0`, for a key that was never written.** A cell asserting that a flag is
UNSET therefore cannot tell "the effect correctly did not set it" from "this key does not exist on this board". Any
cell whose claim is a negative flag read is unmeasured unless the same run shows the key being written somewhere.

**5. The engine's help ids are a fixed table, and the port comments agree with it.** Read from the game's own data,
`yugi/duel/help/help.txt`, one line per image, `index = helpNN - 1`:

```
0  help01 a Tribute is needed (hand monster)
1  help02 set this turn, cannot activate (trap-speed spell)
2  help03 already Normal Summoned this turn
3  help04 position already changed this turn
4  help05 cannot activate (generic, all cards)
5  help06 no Normal Spell in the Battle Phase
6  help07 no summon during the Battle Phase
7  help08 no position change during the Battle Phase
8  help09 already attacked
9  help10 cannot be targeted
10 help11 no equip target
11 help12 monster zones full
12 help13 magic/trap zones full
13 help14 special summon impossible
14 help15 fusion materials not assembled
```

The port comments checked against it agree: help03 at `duel_port_l.gd:263` ("Ya invoco este turno: ayuda 2 (help03)"),
help05 at `duel_port_m.gd:1106` ("carta con efecto que ahora no se puede usar -> ayuda 4 (help05)") and help09 at
`duel_port_m.gd:1138`. So the mapping is not in doubt, and a probe that reads a different id is reading a different
refusal. `help.txt` itself is not in this repo - it lives in the game's data.

**6. `help_index` is reset every frame, so a probe that reads it after the frame always gets -1.**
`duel_help.gd:33-34` takes the value into `wanted` and writes `-1` straight back, whatever the engine asked for. The
observable that means something is the help node's own `_shown` (`duel_help.gd:16`). That is the field the player's frame would be drawn from, and a probe reads it with no
frame drawn, so a green here says the field was set, not that anything was seen.

**7. An attack step opens the engine's own dialog, and a cell that does not credit that answer is refused, not measured.**
Measured 2026-12-11 on 96403783 with harness 861a979e17959bf3c703c09e2499f1d0: the three attack arms of
`zz_adusted_3218.json` (3218 Evil HERO Adusted Gold) each opened an engine dialog - msg 229 in the ATTACK CLAIM cell
and msg 230 in the MUTANT-CONTROL and ATTACK REFUSED cells, literal `''` - and the harness answered it. All three came
back `REFUSED [R-AA]` ("declared answers=0, consumed dlg=0 list=0") while the boards showed exactly the behaviour they
were written for: the claim read p1.lp 6900 and p1.field.0 0, the refused arm read `attack expect_refused=true`,
p1.lp 8000 and p1.field.0 2555. An attack arm with no verdict is therefore the instrument, not a card finding, and the
ask is not the card's to move. The route that opens no dialog is the `canatk` reader (`duel_harness.gd:12750`) with a
mutation control that goes RED: `zz_adusted_3218_atk.json` measures the same printed restriction that way, with no
prompt and no declared answer.

## The allowance floor

An allowance that can cover the harness's own statement that nothing was measured is an allowance with no floor.

Four rules, learned the hard way, in the order they bite:

1. A declaration or a guard that changes what is charged must be COUNTED and NAMED. If a fixture can silence a
   charge, the trailer must say how many cells did it and which ones. The file counter (`preflight_skipped=`) was
   introduced for exactly this reason one level up; a declaration that turns a rejection into a skip needs the same.
2. A guard that states the test did not happen must NEVER be absorbable. `expect_guards: N` covers guards that
   could not prove a claim; it must not cover the harness saying the question was never asked. Such guards are
   subtracted from the absorbable count before the allowance is applied, and the cell fails in every mode, not only
   under `--strict`.
3. A fix applied only to the declared path leaves the default path unfixed. Every commit that changes a charge says
   which path it covers: declared, default, or both.
4. Say which MODE the green lives in. A defect that only bites under `--lenient` is still a defect, but a corpus run
   in strict mode is not tainted by it - and nobody learns that from a single-mode run. Every before/after for this
   class of fix runs in both modes and names the one where the cell changes colour.

WHAT AN UNREAD KEY AND AN UNNAMED GUARD COST (2026-12-16). Both are now charged at the cell, not at the run:

- An unread key is an INSTRUMENT guard at BOTH levels. A top-level key no code reads prints `!! UNKNOWN SCENARIO KEY`
  and charges a guard; a key buried in `act` or in a step prints `!! UNKNOWN ACT KEY` / `!! UNKNOWN STEP KEY` and
  charges the same kind of guard. Neither can be absorbed by `expect_guards` (measured 2026-12-16, one cell, five
  runs: unmodified GREEN, plus either key RED, plus either key with `expect_guards: 1` still RED).
- An allowance must NAME the guard it covers. `expect_guards: N` is a ceiling; a guard is absorbed only when the
  cell lists its name in `expect_guard_names`. A count alone absorbs nothing and the cell is charged - the same mute
  button, one notch narrower, closed 2026-12-16.
- A control must name the claim that must fail. `expect_fail: true` on a cell that declares no `expect` key anywhere
  is charged "CONTROL NAMES NO CLAIM": it absorbed a failure it never named.
- An absence claim's `red_witness` must be a cell that went RED earlier in the same file. A witness that ran and did
  not go red leaves the claim UNMEASURED, and a GREEN claim named as a witness proves the opposite of what an absence
  witness must prove (god_slime_2554_clauses B2554-0C, 2026-12-16).

AND EVERY NEW `expect*` KEY HAS THREE PLACES TO GO, NOT ONE. The runtime registry derives its keys from this file's
own `.get("...")` and `["..."]` reads, so a key that is read is registered for free. The audit guard at :5687 keeps
its OWN hardcoded list of expect* keys, and a key missing there is stopped with "assertion would never run" and
charged a guard - measured on `expect_guard_names` on the first attempt, 2026-12-16. Add each new key to KNOWN_KEYS
(:585) and to the list at :5687, or the key will be treated as a typo by the one place that is meant to catch typos.

Measured cases behind each rule: the declared `allow_open_prompt` exemption (invisible until a9e1a97c), the PF12
id-existence declaration (counted from 5910f8c3), the suppressed-prompt guard (absorbable in lenient mode only,
fixed in d28dddc2), and the port-answered windows (`AUTO_SCRIPT`), which are the one class still uncounted.

## Expect-reader names

The reader vocabulary is derived from `_query`'s own match arms, so a multi-name match arm is INVISIBLE to it and
a cell naming one of those readers is refused before it runs. One reader name per match arm.

### The setup clear: this lineage was the outlier, and it produced the false green

2026-12-08. The engine raises its own opening-phase response message (type 1, msg 204, response_prompt true)
while the board is dealt. Three harnesses clear it once per scenario before any act dispatches; this one did
not:

| harness | setup clear |
| --- | --- |
| a1d935b4 (build-100, ships) | present, :2792 |
| 537a1b57 (consolidated sweep) | present, :2795-2805 (reported by that lane) |
| 5d0f5845 (corpus lane) | present, :2776-2794 (reported by that lane) |
| aad0dbac (this lineage, before entry 63) | ABSENT |

This lineage was the only one of the four without it and the only one that produced a false green on a
prompt-shaped cell. That is not a coincidence. Entry 63 carries the block at the same place and with the same
identity predicate. The fix is a correction, not a precaution.

**Why it stayed invisible, and why the display fix is the same finding.** For as long as the display did not
name the dialog it answered, the absence of this block was unobservable from a result line. A cell whose
declared answer was eaten by the setup message still printed GREEN with the same asserted count as a cell that
reached its own prompt, so no run, no diff and no reviewer could see the difference. Entry 62 (every consumed
answer names its dialog: type, msg, response_prompt, custom_yes and whether the answer was declared or a
fallback) and entry 63 (clear the setup dialog) are one finding seen from two sides: the block was missing, and
the log could not say so. The display is the half that stops it happening again, because it is the half that
makes the next occurrence of this shape visible on the line rather than in a code review. Measured as a 2x2 on
one tree (368f6aaf) and one mound TARGETING cell that declares `answers:[0]`: with the block absent the cell is
GREEN and the answer line reads `ANSWERED DIALOG ... msg=204 ... src=declared` (the setup message was the
dialog that answered, and the cell's declared answer was never used); with the block present the run prints
`HARNESS cleared the setup's engine response dialog (type 1 msg 204)` and the cell is RED with
`PUMP GAP 1 of 1 declared answers were never used`. The old green was wrong and the new red is the truth.

## When two call sites disagree, measure the mapping before making them match

Two places in this file resolve a card against a player index, and on the joey path they do not use the same
index. The tempting fix is to make them match - the disagreement looks like one of them forgot a `1 - p`. It is
not: the shared `activate` resolution (`find_pile_index_by_id(eng, p, loc, cid)`) is already consistent with the
declaration, and the odd one out is `jplay`'s own default. Measured on one board, `hand: [[], [2654]]`, act kind
activate, card 2654, loc hand, on joey: `p: 0` gives `card 2654 is not in that pile` and RED, `p: 1` gives GREEN.
So `p` indexes the engine player directly there, and flipping it would have moved every correct joey activate cell
to the other side - a false-red generator of exactly the kind that teaches a lane to distrust its own fixture.

The rule: a disagreement between two call sites tells you they differ, never which one is wrong, and the cheaper
fix can be the one that breaks the working path. Declare a different card in `hand[0]` and `hand[1]` on the same
board and read which pile index holds which declaration, so the mapping is a fact before either line changes.

## card_action: the print is the protection - do not add a lookup

`card_action` resolves nothing by id. It acts on the declared zone, reads the zone word's index, and prints both
index and id (`CARDACT before ... idx=%d id=%d`). That is why it cannot act on a same-id copy on the other side of
the field, and why a cell that declares the wrong zone shows it in the log instead of turning green. Adding an id
lookup to "make it consistent" with the other act kinds would remove that protection.

## A plant the loader neutralizes is not a control

When a cell or the card-list gate needs a card made unreachable on purpose, the plant has to be a
property of the data the loader keeps, not of the file that was edited. `CardDB.load_db` refills
`pack` and `image` from `extra_cards.json`'s `original_rows` for any base row whose `pack` is 0 and
whose `image` is null (card_db.gd:257-259), so clearing either field on such a row is undone at load
and the run reports the unchanged verdict. Two plants on base 211 read PASS for exactly that reason.

A plant that holds needs a card that is NOT in `original_rows` and that carries its own image and
pack in the base table. Base 212 (image LOB027.bmp, pack 1, index 12) is the worked example; base
211 is the trap, because its base row is empty and is refilled. Verify the plant by the instrument
naming the id (`GATE ... unexpected_unreachable=[212] ... verdict=FAIL`), never by the file diff,
and restore the file and delete `card_db.cache` before the revert run.

## Traps that read as a card defect

Three things that cost a run each on 2026-12-08 and that look like a card bug from the outside.

**`choose_pile_card` passes the ENGINE index first and the PILE index second** (custom_duel_ops.gd:5709-5712:
`filter.call(duel, idx, i)` where `idx = pile_idx(...)`). A filter that compares the first argument against a
pile index - the obvious `idx != my_pile_index` self-exclusion - is therefore ALWAYS TRUE, the card excludes
nothing, and the symptom is an effect that is offered when it should be refused and then banishes nothing,
because the pick it returns is read back as the wrong id space. Self-exclusion uses the second argument;
`choose_pile_then`'s `on_pick` receives a PILE index, so read the id with `raw_id(duel, pile_idx(duel, p, loc, i))`.

**An empty starting hand is `clear_hand` with a PLAYER INDEX** (`"clear_hand": 0`), not `true`. `true` parses as
`int(true) == 1`, clears the OPPONENT's hand, and the cell then reads hand=6 from the opening deal and looks
like the card's own hand gate is broken.

**A deny cell declares no answers, no `list_picks` and no `block_screen`.** If the effect is correctly not
offered, a declared answer is never used and the harness reports a PUMP GAP, so the cell goes RED for a
declaration the fixture never needed. That is a false red and it reads exactly like a finding. The shape that
works is `"act": {"p": 0, "card": <id>, "loc": "grave", "kind": "activate"}` with `expect_can: false` and
nothing else declared.

## Known gap: no way to activate a card from the GY after sending it in the same turn

3641 Destiny HERO - Celestial clause 2 is gated on "except the turn this card was sent to the GY", which reads
`sent_gy_this_turn`. That gate HAS CODE AND NO CELL, and the reason is the harness, not the card:

- the `st_native` step op `activate` accepts only S/T zones (z in 5..9), so it cannot activate a card in the GY
  (duel_harness.gd:7889-7905);
- no scenario key writes `sent_gy_this_turn` (zero references in duel_harness.gd), so no setup can mark a card
  as sent this turn;
- `two_step` sets a zone and re-activates a HAND card, which is a different thing;
- and the `grave` declaration does not record it, proven by the clause-2 positive cell passing with 3641
  declared in the GY - that cell only passes if the key is empty.

MINIMAL FIX, for whoever owns the harness line: let the `st_native` `activate` op take `loc: "grave"` with a
pile index and build the activation request the way the top-level grave act already does. The request-building
path exists; it is simply not reachable from inside a step sequence. With that, the cell is: 3641 on the field,
op `send_gy` z=0, then activate from the grave in the same turn, assert 3641 stays in the GY, nothing banished,
nothing drawn.

## Known gap: an st_native act cannot assert that NO dialog opened

A cell that wants to prove an effect did NOT offer its optional prompt has no green shape today, and this was
measured twice on 3628 clause 2 (logs /tmp/c_dc2_e.log and /tmp/c_dc2_f.log):

- declare the answer the window would have taken, and with the effect correctly suppressed the answer goes
  unused. An unused declaration is a hard PUMP GAP red (`_pump_gap` charges `failures += 1`), and
  `expect_guards` cannot absorb it, because the guard is deliberately taken back out of the guard count once it
  has already failed the cell. Measured: `guards=1`, cell RED, asserts all passing.
- declare `expect_no_dialog` with no answer instead, and the harness prints `UNREAD DECLARATION:
  'expect_no_dialog' is set but act kind 'st_native' never charges a dialog answer, so the declaration was never
  consulted and proved nothing`. Also RED.

So "no window opened" is only ever visible as a red, and a control built that way cannot be shipped green.

MINIMAL FIX: track whether any dialog was raised during the act independently of the answer pass, and consult
`expect_no_dialog` for that fact rather than for "did the act charge a dialog answer". Then a suppression
control is: flag pre-set, `expect_no_dialog: true`, no declared answer, assert the effect's own outcome.

Until then the honest shape is the one 3628 uses: prove the limit with a second activation on a LATER turn whose
log carries a dialog for the first activation and none for the second, and record that the flag-pre-set control
was measured but not shipped.

## Trap: `answers: 0` DECLINES an optional prompt, so every optional-effect cell reads as a card that does nothing

Measured 2026-12-08 on 3628 clause 2, where three cells came back red and none of them was about the card. An act
carrying `"answers": [0, 0]` answered the optional "Activate the effect of ...?" window with NO, the effect body
never ran, and the board looked exactly like a card with no implementation. The log line that settles it is
`PUMP ANSWERS ... dialog#1=0` next to `LIVE_CHOICE dialog 1: Activate the effect of ...`, and the second
declared answer shows up as `PUMP GAP ... 1 of 1 declared answers were never used` because only one window ever
opened.

For an optional effect the answer is 1. 0 is a decline and it is silent: no error, no warning, just a card that
appears to do nothing. Before reporting a card as unimplemented, check the answers array first - and if a cell
declares two answers for one window, the unused one is telling you the count is wrong, not that the card failed.

## Known gap: a list window cannot be closed with NO selection

Measured 2026-12-08 on 3614 Hero Kid, whose printed text is "you can Special Summon ANY NUMBER of Hero Kid from
your Deck". The number is the player's choice at the trigger, so the cell that proves it must take one copy and
refuse the next. There is no way to refuse:

- `list_picks: [0, -1]` is refused by the pre-flight: `list_picks row -1 is outside the list (2 rows)`.
- the engine's own cancel path is unreachable: custom_duel_ops.gd:5643 `on_list` handles `i < 0` ("the player
  was asked and closed the list without selecting: the engine never chooses for him"), but no harness key
  closes a list with no selection.

Consequence: every fixture takes the maximum, so a card that asks the player for a number and a card that loops
until the pile is empty produce the SAME board. A max-choice cell passes for both and cannot be the control for
this. It also blocks every "up to N" card in the HERO 97 list, not just Hero Kid.

MINIMAL FIX: a list-window key that closes with no selection (the list-window twin of `answers: 0` declining a
dialog), so `list_picks: [0, DECLINE]` reaches `on_list(-1)` and the effect sees a declined pick. Until then,
the honest shape is the one Hero Kid uses: a green max-choice cell, a separate red cell in
hero97_hero_kid_defect.json that records the defect, and the note in each saying which one is which.

NOTE for whoever takes this: the sequential-decline primitive already exists in the tree as
`_pick_n_piles` in custom_effects_spells.gd:115 (ask one at a time, a declined pick ends the sequence). It does
not need to be invented; it needs a caller and a way to decline.

## 3703 on the AI side: the branch IS reached, and it is the dialogs that stall it

Instrumented, not inferred: one print in the card's own arm of `on_summon_or_flip`
(custom_effects_monsters_2.gd, the `cid == 3703` block) plus `hero97_knuckle_ai_branch.json` - the AI holds 3703 in
hand and already controls 3638 Double Lance, a Level 4 Warrior, so the target predicate has a legal hit, and the run
is `auto_turn` p:1 under xvfb with no answer declared.

What it printed, twice, in this order: `hook reached p=1 kind=normal drain=false hopt=true`, then the same line with
`hopt=false`. The second reading is the load-bearing one: `mark_hopt` sits INSIDE the effect body, so a false hopt on
a second pass means the AI's own optional confirm resolved and the body ran. The AI did Normal Summon the card
(p1 field at f97 is `{0: "3638@1700", 1: "3703@600"}`), and the hook saw it with kind normal.

Then it stalls on dialogs, not on reachability: `DIALOGS answered=417`, every one of them message 235, and one prompt
still open at the end. So the earlier "silence" was the AI opening a prompt chain that this configuration never
finishes answering, not the hook being missed. The print is reverted; the fixture is record-only and is the probe of
record.

THE CONTROL IS ALREADY IN HAND and it makes the 417 a difference, not just a number: the 3638 AI control run
(hero97_ai_prompt_control.json, same xvfb display mode, same harness md5, AI seat, optional trigger) reports
`DIALOGS answered=0, msgs=[]`. So on the AI side 3638's optional effect resolved with zero dialogs while 3703's opens
417 of message 235 and leaves one open. Same seat, same configuration, different card: 3703's direction prompt is the
thing that does not settle for the AI, and that is the card's own effect, not the engine's optional policy.

## The 417, settled: the card asks once, the prompt layer answers 417 times

Second instrumented run on the same fixture, one print inside the direction callback (immediately before the
`optional_one_of` call in 3703's arm), print reverted after. Result: the callback is entered ONCE
(`[PROBE 3703/one_of] direction callback entered p=1 t=1 tz=0`, grep count 1), and the run still reports
`DIALOGS answered=417`, every one message 235, with one prompt open at the end.

So the card is not re-asking. It asks for a direction exactly once, and something in the prompt layer then opens the
same dialog id 417 times while the harness answers it. That is a prompt-machinery note, not a 3703 card defect, and
the human-side direction cells are unaffected. Not identified in this pass: what message 235 is (it is not defined in
the card layer; it appears in the harness's own dialog-dump lists as a known id). One cheap follow-up if anyone wants
it closed: dump the text of 235 with the existing dump_dialogs scene on this board.

## 3703 AI seat, plain summary (read this instead of the older note above)

THE AI PATH IS CLEAN. The hook is reached with kind normal, the optional confirm resolves without a dialog, the body
runs, and the direction is asked exactly once (instrumented: the callback prints once). There is no open card defect
on 3703's AI path.

THE 417 IS A PROMPT-LAYER ARTIFACT. After that single ask, dialog id 235 is opened and the harness answers it 417
times with one still open at scenario end. Two facts narrow it: 235 appears in NO other run on this tree (3638 AI
control, the two CPU probes and the real-summon cell all report `DIALOGS answered=0, msgs=[]`), so it belongs to this
prompt and not to the AI's turn loop; and its text cannot be read from here, because dialog text lives in the data
pack's `common/db/dlg_eng.json` and neither this tree nor /tmp/pckdata carries it (the dump_dialogs scene returns
`n=0` for that reason).

NAMED UNKNOWN, recorded so nobody re-opens it: the TEXT of dialog 235 is not established. Route, one line, on a
machine that has the data pack: `DATA=<shipping data dir> xvfb-run -a <godot> --path game
res://tests/duel_harness/dump_dialogs.tscn` prints the text for ids 259, 260, 8, 101, 251, 258, 204, 235, 7 and 9.
Where it comes from is already established (it appears only when this prompt is reached), which is what the sentence
needed; the text changes nothing about it and is not worth a ship-lane run.

WHAT THAT MEANS IN A REAL GAME, stated carefully: on the human seat the dialog resolves - the direction cells are
green with a declared answer. On an AI seat nothing answers a two-option choice, and `optional_one_of` does not
auto-resolve the way a yes/no optional does, so the prompt is left waiting. The harness's 417 answers are its own
pump, not the game's behaviour; the game's behaviour is the wait. That is the sentence worth carrying to the CPU
optional-policy row: a card whose effect asks a CHOICE cannot be driven by an AI seat yet.

## Expect-key forms, paid for twice

A pile assertion names the card INSIDE the key and takes a boolean:

    "p0.banish.has:3705": true

NOT `"p0.banish.has": 3705`. The second form is silently a different key, the reader returns nothing for it, and the
failure reads as "the card was never banished" - which cost a full cycle on 3645, where `banish_zone` had in fact
worked and the print inside it showed the right card leaving the right zone. Counts use the other shape:
`"p1.banish.count": 1`. Zone flags are `p0.zflag.<zone>.<key>` with the value inline, and the reader's default is
false, so "the flag is gone" is asserted as `false` rather than as a missing key.

## Two more instrument facts, both paid for on 3645's clear cell

1. THE PILE IS CALLED `grave`, NOT `gy`. `"p0.gy.has:3705"` is refused by PF22 with "gy has no pile to read"; the
   readers are hand, grave, deck, banish, fusion, st, fspell, delayed.
2. `p16_steps` CHAINS ACTS IN ONE SCENARIO, and its step vocabulary is not the same as the act vocabulary. Steps that
   exist include `activate`, `destroy`, `send_zone`, `ss`, `source`, `position`, `counter`, `probe`, `battleend`,
   `damagecalc`, `turn`, `trim`, `change_control`. A step's `can` defaults to TRUE, so an `activate` step that cannot
   activate fails the cell loudly ("STEP can mismatch") instead of silently doing nothing - which is what makes a
   two-step cell a real measurement rather than two wishes.
3. THE RACE IS IN THE ROW'S PROP, NOT IN type_id. `ctype(duel, idx)` is `(prop >> 20) & 0x1f`, and that is what every
   race predicate reads. A row built with a constant `15 << 20` is a WARRIOR to the engine no matter what `type_id`
   says, so a Fiend-only target predicate refuses it and the card cannot target itself or its own copies. 3705 was
   built that way and shipped in 505239d5; the clear cell caught it because the only legal target was a second copy.

## When the only claim available cannot catch a defect: `weak_claim`

When a cell's only available claim cannot catch a defect in the card it names, it says so with
`weak_claim: "<why>"`. The cell still runs and still asserts - a red stays a red - but the trailer
buckets it WEAK and prints the reason, and the census counts it in its own bucket, never as a pass.
The sweep family is the case it exists for: 848 cells whose single claim is that the set card is
still in field zone 5 after the turn. That passes for any card that can be set, so it says nothing
about the card's effect, and a green there is a green about the board.

## A cell's name must be done by its steps, and a control declares itself with `role: "control"`

If a cell's name claims an action - activate, summon, destroy, add - there must be a step that performs it.
A name that promises an action the steps never take is worse than no name: the cell reads green on
something else and the green carries the name's claim. The sweep family is the case that forced this rule:
848 cells named `set-then-activate`, not one of them with an `activate` step. They are named `set only`
now, which is what they do.

`role: "control"` marks a cell whose expects are DESIGNED to fail: a red is the expected outcome (bucketed
CONTROL, and its failure events never make the run exit non-zero) and a green is the defect (CONTROL
BROKEN - a control that passes proves nothing, and it does fail the run). A control must assert on a state
that exists: a control that asserts on an empty player reads green while measuring nothing, which is worse
than a red control because it covers for the cell beside it.

The defect `role: "control"` exists for is not that `expect_fail` is broken - it works, and the cell it
marks does fail. The defect is that **its verdict is indistinguishable in the counts**: a cell that fails
as designed under `expect_fail` lands in `judged_passed`, and the trailer prints `control=off controls=0`,
so a census cannot tell a control from a card that passed. Measured on this tree (harness md5
`33ebfc16b9450625255bc5cd84bf14ed`, 14,331 lines): the sweep family's own control cell, with `role` removed
and `expect_fail: true` set, read `GREEN (failure_events+0 asserted+4)` with `== DONE ... control-ok` and
`CENSUS executed=1 judged_passed=1`, exit 0. The cell did fail; the count called it a pass. `role: "control"`
exists to make that visible: its own bucket, its own reason printed, and its failure events kept out of the
exit code.

So: any NEW control cell declares `role: "control"`. The controls already written with `expect_fail` stay as
they are until each is measured one by one - 315 cells across 203 fixture files declare it today, some of them
red-before cells rather than controls, so it is a work item of its own and not a bulk edit.

A cell that stops before reaching all of its declared claims must print how many it reached, and the claims
it never reached are not asserted ones. For a deliberately failing control stopping early is expected; for
any other cell, reporting two claims while exercising one is the same shape as every other defect here.

## The cell contract: what a verdict has to satisfy before anyone quotes it (2026-12-13)

This list was paid for one wrong card report at a time, most of them in the last day. It lives here, in one
place, because the rules
were scattered across `INSTRUMENT_GAPS.md`, `RIG-NOTES.md`, the harness trap register and individual
lanes' reports, and a lane writing a new cell reads the README first. The trap register itself now lives in
the private `yogiu7-internal` repo (`docs/harness-trap-register.md`), not in this tree.

**Read at** `main` `cc6b62a`: `duel_harness.gd` md5 `f67b7fbd4e2b8e99b160e5bc3ffe6df1`, 20,529 lines.
Every line number is that driver's. When the driver moves, re-read the line: a rule whose line no longer
says what is written here is a rule to re-measure, not to quote. This README's own line count is not quoted
beside them, because editing this section changes it.

Each entry: the rule, the failure that bought it, and the check that shows whether a cell satisfies it.
One of them, C2, is the first defect in this contract that can corrupt a GREEN rather than produce a red:
the declaration is seen and spent, on the wrong target.

### A. The shape of the cell

**A1. A green needs a must-fail twin that is earlier in the same file, declares `expect_fail`, and goes red on a key this cell asserts.**

*Bought by:* 179 cells at `579622de` that declared `allow_static_expect` and named a twin that could not
witness them (172 named no twin, 4 named one after them, 2 named themselves, 1 named one not in the file;
`RIG-NOTES.md` entry 34 states the population and the reproduction). A twin that names
itself is the sharpest case: it is in the file, it is red, and it is the cell.

*Check:* the pre-flight phase `PF-STATIC-WITNESS` (`duel_harness.gd:2342-2418`) prints one line per cell;
the run-time guard (`:3900-3910`) marks the cell UNMEASURED rather than GREEN. The twin's redness must
include a key this cell asserts (`:3885-3900`): a twin that died on its attack step while all three claimed
keys still held witnesses nothing. The twin does not need a memory mutation; inverting the claim on the same
board is the shape the corpus uses (`yubel_battle.json`, the 3232 pair).

**A2. A declared pile or list pick needs at least two legal candidates. With one, the engine auto-resolves and the declaration is left unused.**

*Why:* the number of legal candidates decides whether a player choice exists at all. Three helpers take a
single candidate silently and never open a window: `ask_pick` returns false for one label
(`custom_duel_ops.gd:7292-7296`), `ask_pile_card` decides cardinality before the engine list is touched and
calls the pick directly for zero or one (`custom_duel_ops.gd:7682-7692`), and `discard_cost` does the same for
a one-card cost (`custom_duel_ops.gd:7402-7404`). A `cancelable` ask still opens, as a yes/no confirm that
names the candidate.

*Measured three ways, 3612 Vyon, same activate route, same board, same `list_picks: [0]`, same expectation
(2026-12-13):*
- ONE legal GY target, no drive: the board still changes (2555 banished, 1003 in hand), and the cell is
  REFUSED R-UA/R-DU with `windows=0` and the pick unused.
- TWO legal GY targets, no drive: a real list window (`list:loc=14`), `LIVE_CHOICE row 0/2 = 2555`, 2555
  banished, 2556 remains, 1003 in hand, GREEN.
- ONE legal GY target with `act.drive: 120`: the same board change, and STILL REFUSED R-UA/R-DU,
  `windows=0`, pick unused.

*What that settles:* the EFFECT works with one candidate. It is the VERDICT ACCOUNTING that refuses the
unused declaration, so a one-candidate cell is not a broken card, it is a cell that declared something it
could not spend. And `drive` neither creates a choice nor cures an unused declaration: it pumps a window that
has already opened, which is a separate mechanism (C1).

*Bought by (earlier):* five cards (Man-Eater Bug, Hane-Hane, Cyber Jar, 4-Starred Ladybug, Invader of the
Throne) whose cells declared a dialog on a one-candidate board and read RED on the guard alone; a
one-candidate board cannot tell "the engine auto-picks" from "the engine never asks" (trap register entry
55). 3209 refused until a second S/T was on the board.

*Check:* count the rows the window opened with (`LIST ENTRIES`), and the declared row must appear in
`PUMP ANSWERS`. A declared row no window consumed comes back as R-DU (C4).

**A3. A declared pick that equals the engine's default proves nothing.**

*Bought by:* 2621 Obliterate!!!, where `choose_pile_then` falls back to a scored pick (`prefer_highest`): a
cell naming the card that fallback would have taken is green against a picker that was never called.

*Check:* change the declaration to the default's value. If the cell stays green, the declaration is not what
is being measured.

**A4. A control that shares its claim's failure controls nothing.**

*Bought by:* `hero11_3797_no_battle_damage` CLAIM and CONTROL, which printed the same
`ANSWERS CREDIT WITH NO WINDOW` on the same `windows=0`, so the pair could not separate the card from the
fixture; and `sp2_b12`, whose `answers=[0]` and `answers=[1]` variants both read GREEN through
`WINDOW ANSWERED AT CELL END` on a tree with no answer-tail code.

*Check:* the control must be able to fail in a way the claim cannot. If both cells print the same warning,
the pair is one measurement printed twice.

**A5. `record_only` is not a claim.**

*Bought by:* 217 `record_only` cells at `7673eb1d`, of which nine name a card clause a player would see (2760's attack
gate, 2576 and 2577 Fallen Paradise, 2680 Wedju Temple and others, listed in `INSTRUMENT_GAPS.md`). A record
cell can never go red, so a reader scanning a file for coverage sees a name and stops looking.

*Check:* can the cell go red on the clause? If not, it is a gap entry living in a fixture and its
`record_reason` has to say so.

**A6. A claim that already held before the act is a decoration: activate the card in the act.**

*Bought by:* `group_c_2846_necrovalley_stats.json`, which places Necrovalley in zone 10 and holds, so the ATK
bonus is applied before the baseline is read; all three of its cells are no-delta.
`group_a_2697_stats.json` holds both constructions side by side: two cells that ACTIVATE 2697 from the hand
and read a delta, one that pre-places it and cannot.

*Check:* `.. STEP DELTA` and the no-delta bucket. A subject already doing its job when the baseline is read
has nothing to compare against, and no mutant repairs that.

### B. The board the fixture declares

**B1. `deck_top`: the LAST entry written is pile index 0, and a list row counts only the cards that pass the filter, from the top down.**

*Why:* setup walks the declared ids in order and swaps each one to pile index 0 (`duel_harness.gd:5050-5072`),
so every entry displaces the one before it and the declaration reads backwards. A pile window is then
compacted to the cards the filter accepts (`custom_duel_ops.gd:7692-7712`), and the harness reads the drawn
row as buffer entry k (`duel_harness.gd:13920-13947`). So row 0 is the topmost LEGAL card, not the top card
of the deck.

*Bought by:* the 3504 report where "2631 on top but 2521 added" could only come from the row the cell marked
or from a `deck_top` that did not land on the pile the effect reads.

*Check:* `grep 'deck_top engine'` for the placement print, and `LIST ENTRIES` for the rows the window
actually opened with.

**B2. A Fusion Monster declared in `hand`, `deck_top` or `deck_only` is moved to the Extra Deck at load.**

*Bought by:* 3281 Polymerization, withdrawn for "the engine left 2566 in zone 0": 3280 was never in the hand,
so Polymerization had no legal material and the picks landed on leftover hand cards. 21 corpus files at
`a0ea41c` declare
a Fusion Monster in hand/deck_top/banish and are unaudited.

*Check:* the `before:` line, not the fixture. A declared hand card that is not in the printed hand is in
`fusion=[...]`.

**B3. Setup is not frozen: the engine gets up to 4000 frames before the act, and it enters phases there.**

*Bought by:* 3107 Blasting the Ruins, face-down in p1's zone 5, resolving during setup at 30 and 31 grave
cards with p0's LP already at 5000 before the act; and 731, whose first-entry-into-Standby trigger had
already fired, which is what `field-entry-lost-at-setup-s` refuses by name.

*Check:* the `before:` line and the guard. A fixture that pre-Sets anything the CPU will choose to use is
measuring the CPU's play. An effect that depends on the FIRST entry into a phase cannot be measured (its
guard says so); one that COUNTS passes is measurable.

**B4. `first` is the opts bitfield, not a seat, and the deal supplies the hand.**

*Bought by:* a census that read `first` as "who goes first" counted six over-deal cells; the corrected count
is five, all fixed at `b0beff41`. The turn player is whoever draws the sixth card, so a `hand` declaration is
a draw order and the dealt hand printed by the run is the only thing that says which player a cell is.

*Check:* the dealt hand in the run, not the key in the fixture.

**B5. A cell may not encode a known defect in its declared board.**

*Bought by:* `hero_3206_neobubbleman.json` cell 6, which declares card 2644 face-down to reach a face-up
Skill Drain and is green only while the placement bug is present. Keep such a cell and let its break be the
fix's witness; do not write a new one.

*Check:* the cell's `note` says which build its board is true on, or the board is not a board.

### C. Driving it

**C1. `drive` pumps a window that has already opened. It cannot create a choice and it is not a substitute for one.**

*Why:* `drive` runs frames and answers whatever is open. Whether a window opens at all is decided by the
candidate count (A2). The key is read at two levels and nowhere else: `special_summon` from the SCENARIO dict
(`sc.get("drive", 0)`, `duel_harness.gd:12719`), the generic `activate` path from the ACT dict
(`act.get("drive", 0)`, `:13119`). A `drive` anywhere else is a key nothing reads: trap register entry 1,
`{"act": {"kind": "special_summon", "card": 2680, "drive": 60}}`, where the cost pick opened, nothing answered
it, and the same key one level up worked.

*Measured twice and withdrawn the second time (2026-12-13):* the rule "a pile window needs `act.drive`" is
out of the contract. On 3612 Vyon the cell is GREEN on two legal targets with no drive at all, and REFUSED on
one legal target WITH `act.drive: 120`; on 3646 Sinister Necrom a one-candidate cell is green with and without
it, identical after-states. So a drive on a one-candidate cell is a key with nothing to answer, and a
multi-candidate cell does not need one to produce a verdict. What the two legal targets bought was the window
and the spent declaration, not the drive.

*Check:* count the rows the window opened with (A2). If a window opened and the effect did not run, `grep
'DRIVE' log` and check the key is at the level your act kind reads; if there is one candidate, no drive
changes anything and the pick will be refused.

**C2. A zone pick's index does not mean the zone.**

Three mechanisms. The first two disagree about what index 0 means, so a pick declaration is only meaningful
relative to the window shape it answers.

1. **A LIST-window pick on the `activate` act runs REVERSED against zone order.** On one board, 2511 in p1's
   zone 0 and 2609 in p1's zone 1: declaring pick 1 destroys the monster at ZONE 0, and declaring pick 0
   destroys the one at ZONE 1. Measured twice, one sighting in each direction, by the HERO lane on 3666
   Lightning Golem (two cells, two verdicts). Write it as a fact, not a caution: an author who has not met it
   will write index == zone every time, because the name says so.
2. **A DECLARE-DIALOG row is in `cands` order and is NOT reversed.** The label list `choose_zone_then` builds
   from `cands` is read as written: row 0 put +300 on 3618 (p0 zone 0) and row 1 put it on Avian (p1 zone 0),
   each with the other card unchanged, both GREEN on the current tree (pick-list lane, measured in both
   directions). It is cited because a reader who has just learned rule 1 will assume rule 2 has the same
   shape. Both of the HERO lane's sightings are list-window picks on `activate`, which is consistent with the
   split.
3. **On `special_summon` a zone pick cannot be addressed at all.** A zone pick is a `declare_holder` list
   (`choose_zone_then` -> `ask_pick`), and the only code that writes a holder row is `_pump_live`. Its
   callers are the `kh_chain` branch (`:6220`, `:6227`, `:6244`), `p16_steps` (`:12631`) and the generic
   activate path (`:13104`). The `special_summon` branch has none: its only answer route is `_drive_auto`
   with a yes/no `jdlg`, which names the first candidate whatever the cell declares. 3928's Eagle body is
   the worked case, booked AUTO-ANSWERED and refused R-AA (`INSTRUMENT_GAPS.md` entry 20). The `ai_battle`
   loop does not pump either, so a target dialog inside a battle drive has no verdict (trap register entry
   41).

*So a cell must say which window shape it answered.* A `list_picks` row and a declare-dialog row carrying the
same number can name different zones on the same board, so the claim is only readable with its shape
attached. Naming the shape is how you avoid getting it wrong; asserting identity is how you catch it.

*Why this one is worse than a red:* every other defect in this contract leaves the instrument unable to see
a declaration, and that surfaces as a refusal or a red. This one is seen and spent, on the wrong target. A
cell that asserts "something died" or "the field count went down" reads GREEN while measuring the wrong
monster, and nothing in the log says so. It is the first defect found today that can corrupt a green instead
of producing a red, and the corpus is being read for greens.

*So every zone-pick cell asserts the IDENTITY of the change:* which card left, which card arrived, by
passcode (`pN.grave.has:<id>`, `pN.field.<z> == <id>`, `pN.field.any:<id>`). Never a count, and never "a
monster".

*Check:* `CHOICE list row` and `LIVE_CHOICE list row` say which row a LIST window resolved, and `CHOICE
declare row=` is the declare-dialog family: a sweep that greps only one of those two strings counts the other
family as untouched, so count both and keep them apart. `_list_row_card` (`:13920-13947`) says which card the
row showed; `grep declare_holder` says whether the window is a holder list at all.

**C3. Anything that drives a list window waits 300 frames.**

*Why:* the window's `_draw` returns early until `_window_open`, which is true only once the opening
animation has finished and the drawn rect equals the final one (`scenes/duel/duel_list_window.gd:631-636`);
`_visible_slots` requires the same (`:714`). A screenshot or a click taken about 60 frames after the prompt
closes sees nothing.

*Bought by:* `fusion_pick.json`, which waits 30 frames and has been silently wrong since it was written.

*Check:* wait 300, not 30 and not 60. This is rig timing, not game behaviour: never file it as a card defect.

**C4. A declaration nothing consumes is a refusal, not a pass.**

*Why:* R-DU (declared and unconsumed), R-UA (a cpu attack op met a response window it had no declared answer
for) and R-AC (no declaration anywhere and the PORT answered the question) are three refusals with their own
names. A refused cell leaves both denominators and gives back every charge it earned, which the `== CELL`
line prints as `refused_dropped`.

*Bought by:* 2569, whose step-level `list_ans`/`dlg_ans` never reached the harness and which was refused R-DU
for a pick that was not there; and the `zwei`/`erste` deletion arms, where deleting a prompt-gated clause
flips the assertions by name and still yields a refusal, never a RED.

*Check:* `== SUPPLIED` says what the run received; `refused_by_rule` says why it refused. Grep
`ANSWER SPENT ON ANOTHER WINDOW` before repairing an R-AA: if that line is there, the declaration exists and
is aimed at the wrong window, and adding another answer fixes nothing.

**C5. `allow_open_prompt` means "the open window is the thing under test", never "the windows this cell answered do not exist".**

*Why:* the flag used to gate the live-window filing in `_credit_declared`, so a cell that declared it and
answered its own windows had every credit charged as `ANSWERS CREDIT WITH NO WINDOW` and read red with its
assertions holding: 3281 clause 1, and the four cards of 2026-12-13 (3201, 3209, 3256 and a deck-search
window). Filing now happens for every credit (`duel_harness.gd:13356-13360`, landed `ecc38df`).

*And it is no longer an exemption from R-AC either* (`:4115-4125`): a window that reaches the port-answered
block has already taken an answer, so "the open window is the thing under test" cannot be true of it. The
flag's own case, a window still open at cell end, never enters that block. `record_only` and
`allow_port_answered` (a written reason) are the only exemptions there now.

*Check:* `grep 'CREDIT .* landed on'` and `PORT-ANSWERED WINDOWS, EXEMPT`. A cell that declares the flag
and still has its windows answered by the port now reads REFUSED (R-AC), not exempt.

**C6. An act kind that cannot exist on the selected engine is refused by name, not charged as a red.**

*Why:* `st_native` writes the yugi/kaiba memory map; the `joey_*` kinds drive the Joey adapter. R-EK refuses
the cell before the act, in the same words in the census and in the run (`KINDS_JOEY_ONLY` and
`KINDS_CORE_ONLY`, `duel_harness.gd:229-234`), and hands back the charges.

*Bought by:* `_cen_3225set_b.json` on `--game=joey`, which charged 15 guards and read "NOT MEASURABLE ON
THIS ENGINE" as card evidence.

*Check:* `PF-EK` in the pre-flight, and `--game=` on the same line as the verdict.

**C7. `loc: "field"` is the MONSTER field; a Field Spell dispatches under `loc: "st"`.**

*Why:* the harness map is `{"field": 0, "st": 5, "fspell": 10}` (`duel_harness.gd:12`) and the custom Field
Spell arms test `LOC_FIELD_ST` (`custom_duel_ops.gd:13-15`). So `loc: "field"` on a Field Spell means the
gate was never consulted, not that the effect did not fire.

*Check:* a green from such a cell proves nothing about the clause, and a red names a fixture constant.

**C8. A RED whose every failure event was a bookkeeping charge is `RED (ACCOUNTING)`, and it is not a card finding.**

*Why:* a charge for a window the cell answered but the harness could not file says nothing about the card.
The four cards of 2026-12-13 named in C5 read red with their own assertions holding.

*Check:* the verdict line says `RED (ACCOUNTING: n charge(s) ...)` (`duel_harness.gd:4318-4324`) and the run
summary lists the cells (`:4577`). Read the credit lines, not the card.

### What each verdict line means

| line | what it is |
| --- | --- |
| `GREEN` | every declared claim held. Says nothing about the card until A1 is satisfied. |
| `RED` | a declared claim failed, or a guard fired before one was read (`CLAIM NEVER RAN` names that case). |
| `RED (ACCOUNTING)` | every charge was bookkeeping. Not a card finding. |
| `UNMEASURED (...)` | the instrument could not make the measurement: no witness, a guard, a declaration nothing read. Neither a pass nor a card finding. |
| `REFUSED (R-..)` | the cell left both denominators and gave its charges back. `refused_by_rule` names the rule; `refused_dropped` is what it gave back. |
| `NO_DECLARED_CLAIM` | nothing was claimed. Neither a pass nor a finding. |
| `RECORD` | a `record_only` cell. A note, not coverage (A5). |

Two run-level facts that are not verdicts. A refusal exits nonzero while failing nothing, so rc is not a
pass/fail (`INSTRUMENT_GAPS.md` entry 23). And `failure_events=0` does not mean nothing failed in a refused
cell, because a refusal gives back real charges: read `refused_dropped` and the `!!` lines (entry 21). Say
the display mode, `xvfb` or `--headless`, on the same line as any verdict: headless makes
`_local_human_awaiting_pick` false, so every pick takes its automatic branch and a cell about a prompt
measures nothing.

### Before you submit: the checklist

Each line is something to read in the log or the file, not an opinion.

1. **The twin exists, sits earlier, declares `expect_fail`, and fails on a key the claim asserts.** Read `PF-STATIC-WITNESS`, or read the file.
2. **Two legal candidates.** The window prints two or more rows and the declared row appears in `PUMP ANSWERS`.
3. **The declared row is not the default.** Change it to the default value: the cell must go red or refuse.
4. **The control can fail differently.** No `!!` line shared between claim and control.
5. **No `record_only` on a clause a player can see.**
6. **The act moves the key.** No `.. STEP DELTA` used to justify a key it did not move.
7. **`deck_top` landed where you meant.** `grep 'deck_top engine'`.
8. **The `before:` line is the board you declared.** Fusion monsters are in `fusion=[...]`, and nothing resolved during setup.
9. **A declared pick has two or more legal candidates,** and if a window opens and the effect does not run, `grep 'DRIVE'` shows a drive at the level your act kind reads. One candidate plus a drive is still a refusal.
10. **A zone-pick cell names the window shape it answered AND the target it changed, by passcode.** On `activate` a list-window index runs reversed against zone order (pick 1 hits zone 0); a declare-dialog row is in `cands` order and is not reversed; on `special_summon` a holder-list zone pick cannot be addressed at all.
11. **Every list window was waited on for 300 frames.**
12. **`== SUPPLIED` lists every declaration you wrote,** and `refused_by_rule` is empty or explained.
13. **The verdict is `GREEN`.** Not `RED (ACCOUNTING)`, not `UNMEASURED`, not `REFUSED`.
14. **The report carries the harness md5, its line count, the display mode, the pack md5 and the sha it ran on.** A number without them is not quotable.

### Withdrawn, and one rule that got narrower

- **"A pile window needs `act.drive`."** Measured twice on 2026-12-13 and withdrawn: on 3612 Vyon the cell is GREEN on two legal targets with no drive, and REFUSED on one legal target with `act.drive: 120`; 3646 is green with and without it. `drive` pumps a window that opened, and the candidate count decides whether one opens (A2). The two levels the key is read at are still true, and they are in C1.
- **"A list window opens even when exactly ONE card is legal"** (this README, 2026-12-09, measured on 3504). Out of date: `ask_pile_card` now decides cardinality before the engine list is touched and takes a single candidate silently unless the ask is `cancelable` (`custom_duel_ops.gd:7682-7692`). A2 replaces it.
- **"The window lists the whole pile, and the cards that are not legal are present but not selectable"** (same section). Out of date: the buffer is compacted to the cards the filter accepts (`custom_duel_ops.gd:7692-7712`), so a row index counts legal cards only. B1 replaces it.
- **"`deck_top [[2521, 2631]]` puts 2521 at row 0 and 2631 at row 1"** (same section). Not true of this driver: each declared id is swapped to pile index 0 in order (`:5050-5072`), so 2631 is on top. B1 replaces it.
- **"`allow_open_prompt` on a cell that answers its own windows produces an accounting red."** Was true and is fixed (`ecc38df`), and the flag is no longer an R-AC exemption either (`:4115-4125`). C5 says what it means now.

## A fixture's filename is not its coverage

A coverage claim names the file and the cell, and the cell is read to confirm it drives the event. A file
named after a card may not test that card's clause, and a file named after a family may test three cards at
once. The case that forced this: a card-by-card scan matched on filenames and card ids, took
`busy_3230_defer.json` as the cell for 3230 because the file names the card, and concluded the clause was
measured by a deferral test. The file that actually drives the clause is `yubel_battle.json`, named after the
card family, and it holds three cards, two of which the same scan filed elsewhere. The coverage was there the
whole time and the scan reported it missing.

## `list_close_capture` (opt-in, default off)

A scenario key. Off by default, and with it off no existing cell's behaviour changes: the close still makes the
same two `f540d80` calls, no frames are pumped after it, and `closed` is read from the same field it was read
from before (which does not exist, so it prints -1).

With it on, the duel keeps the choice it accepted on the close (`duel_base.gd` `list_close_choice`, read from
`0xa16178` between the answer call and the closing call that zeroes it), the pick line prints that value, and the
harness pumps 120 frames after the close so the engine can open whatever comes next.

What it settled: on 2545 and 2539 the engine does accept the row - `closed=0`, the first row - so the list
machinery is not broken. The spell still stays in hand and the field stays empty, which puts the fault after the
pick, not in it.

## `expect_list_closed` (a claim, and it needs `list_close_capture`)

A scenario key. It asserts the value the list window HANDED BACK when it closed: `duel_base.gd`
`list_close_choice`, taken from `0xa16178` between the answer call and the closing call that zeroes it. It is the
close, not the row the cell asked for - the pick line prints `row=` and `closed=` side by side, and they disagree on
a hit-area offset or on a pick swap.

Measured only under `list_close_capture`. With the flag off the engine never writes the property and it still reads
its `-1` default, so a cell that declares the claim without the flag is charged and told which key is missing: that
`-1` is the absence of a capture, not a close value, and a number compared against a property nobody wrote is
neither a green nor a red about the card. A cell in which no list window closed at all is UNMEASURED (an instrument
guard), because nothing handed a value back.

The pair that shows the flag is doing the work, both cells on one board and one claim, only the flag differing:
`list_close_expect.json` - `lc_expect_list_closed` (flag on) and `lc_expect_list_closed_no_capture`
(`role: control`, flag off).

## Why a unique-pair fusion cell proves nothing about the pick machinery

The reason the unique-pair cells pass is that they never open a window at all: one valid pair resolves with no
list and no dialog, so a green there says nothing about the pick machinery.

## A cell that asserts a defect as expected behaviour, with no answers, is green because it expects the bug (2026-12-09)

Same family as shape 3 under "The four shapes of a false result". A cell whose `expect` describes what the game does today,
and which declares no `answers`, goes green on a board where the game picked for the player. Nothing in the run says so: the
prompt, if one opens, is answered by the pump's default row 0, and the expect was written from that board.

Measured on Spell Shield Type-8 (2932): `shield8.json` has three cells and no `expect` at all, and the two-Spell cell
resolves by the default row 0. Two Spells in hand and answers `[0]` versus `[1]` (leg_ss8_cost_choice.json, commit
1436b20b) is what separates "the player is asked" from "the game picked the first Spell". A cell that cannot be wrong
under either reading is not a measurement of the choice.

Rule: if a card's text says the player chooses, the cell needs two candidates and two answer values, and its expects must
differ between them. One answer value and one board cannot tell a choice from a default.

## jst ready=true writes the mask bit by hand and runs no turn start (2026-12-09)

`jst` with `"ready": true` sets bit 0x400 in the S/T flags word directly (duel_harness.gd ~:3129-3134, printed as
"armed BY HAND", plus a NOTE line). No command 0x01 and no turn start runs. A cell that uses it may claim "the mask bit
reads 0x400" or "the card can be activated now". It may never claim "a turn passed" or "the same-turn rule was met".
Use `joey_st_menu` with `arm=true` for a claim about a turn.

The card must also be declared in the hand of the same player: `jst` sets from the hand and writes the ENGINE side
(scenario p0 is engine p1). Without it the run prints "jst card N is not in engine pK's hand" and the cell takes a guard
and a failure. leg_ss8_cost_choice_joey.json (commit 6f658001) is the working shape: 2932 in the hand, jst {p:0,
card:2932, ready:true}, no `field` entry (a `field` S/T on Joey is refused: "Joey S/T placement is not translated").

## Port entry points are not idempotent

`f53a400` and the functions it dispatches to are not safe to call in a loop. `duel_port_b.gd:174-176` increments the native chain-link counter at `0xa15fc2` (list 0) / `0xa15fc0` (list 1) on every call that reaches it, after writing a 20-byte record at `0xa15c00 + count * 0x14` (`duel_port_b.gd:161-164`). Called once per frame it appends one link per frame, the record address walks past `DuelMem.END`, and `DuelMem.bytes` starts reporting out-of-bounds reads and writes (`duel_mem.gd:110`, `:130`). Measured on build-135 tip 9a9dd696: the same cell with two monsters in the opponent's Graveyard produced 504 out-of-bounds errors in 300 frames; with the Graveyard empty it produced none, because there was no chain to link. The harness idiom is one call per action followed by `_idle` (`duel_harness.gd:5624`). Assume no entry point in `duel_port_*.gd` is safe to call repeatedly until a run shows its state flat.

## Assert the card that arrived

A hand can re-sort between reading a card's rect and pressing it, so a tap can summon a different card than the one whose rect was read. Every cell that taps a hand card should compare the zone id that arrives with the card it pressed, and fail loudly when they differ.

## Where a declared yes/no answer is consumed (2026-12-09)

An optional effect raised during resolution needs its answer declared at the SCENARIO level:

- `"answers": [1]` on the scenario: consumed on the kinds this was measured on (the resolution prompts below and
  every `p16_steps` cell that declares one), and the effect runs. It is NOT the key that answers an `ai_battle`
  battle dialog - there it is `dlg`/`dlg_ans` inside the act, and the scenario-level array is read without deciding
  the window. A blanket "consumed" and a blanket "not consumed" are both false; the population is the fact.
- the same key inside `act`: NOT consumed. The cell reports `PUMP GAP (declared choice not exercised, NOT a PASS
  under --strict)` and reads RED even though the effect ran and the board shows it.
- the same key inside a `steps` entry: same as `act`.

Failure signature to recognise: a PUMP GAP line plus the cell RED, while the state lines show the effect did
happen (measured on hero3182_miracle_pos.json, 3182 Sunrise's Miracle Fusion search). Move the declaration to the
scenario level; do not weaken the assert to get past it.

Two related traps from the same run:
- a custom yes/no answered through the `picks` path sends `_answer(0)`, which is No, whatever the log prints.
- `deck_top` is the only key that names a position in the Deck. `deck_only` is the deck POOL and the opening deal
  draws 5 off it, so a card declared there lands in the hand, not the Deck.

**ai_battle answers through a different key, and `answers` is inert for its window (2026-12-09).** On `ai_battle` the
key that answers a battle dialog is `dlg: true` plus `dlg_ans: <value>` INSIDE the act, with 1 = accept and 0 = decline.
The scenario-level `answers` array is still READ on that path (something that is not the prompt answerer reads it, most
likely the post-act pass), so a cell can look like it declares an answer while the engine answers the window.

Measured on flip_blanks.json cell `1116 Spear Cretin`, which carries both keys: `answers: [1]` at scenario level and
`dlg: true, dlg_ans: 1` in the act. Removing `dlg`/`dlg_ans` and keeping `answers: [1]` makes the harness print
`!! AUTO-ANSWERED PROMPT ... this cell declares no answer, so the ENGINE answers`, and the same cell still reports
`ANSWERS kind=ai_battle declared=1 consumed=1`. Removing `answers` instead leaves `declared=0`.

So a green on this cell does not say which key answered it, and a lane that copies `answers: [1]` from it copies the
key that does nothing on this act kind. A "read" is not "used": until a counter fires where the value decides
something, a declaration that is read and ignored looks exactly like one that was consumed.

## A cell that declares a pick and measures a value that tracks its row owns that window (2026-12-09)

`AUTO-ANSWERED PROMPT` and `UNCONSUMED DECLARATION` are instrument lines, not evidence about a card. When a cell
declares a pick (`declare_picks` / `pick_ids` / `list_picks`) and its measured value tracks the row it declared, the
choice is the cell's, and the flag alone does not prove the engine chose. The counter that decides it is
`_decl_consumed_dlg`, credited where the declaration is written; the declare-picker route credited it AFTER popping the
row, so a cell that declared exactly one row credited nothing and read `credited_dlg=0` with an `AUTO-ANSWERED`
accusation. Measured 2026-12-09 on 2737 with `declare_picks: [0]`: `PUMP ANSWERS declare=row0->0`, `p0.lp 7300` and
`p1.atk.0 1600` both tracking the row, and the accusation printed anyway. Fixed 2026-12-09. If a cell prints the
accusation while its value tracks its declared row, read the `ANSWERS ... consumed=` line first and report the
counter; do not rewrite the cell to satisfy the flag.

## A declared pick that equals the engine's default proves nothing (2026-12-09)

`choose_pile_then` and its relatives fall back to a scored pick (`prefer_highest`) when nobody answers. A cell whose
`list_picks` names the card that fallback would have taken is green on a completely broken pick: the broken code and the
fixed code end in the same hand. Measured on 2621 Obliterate!!! (GY clause): with 2530 and 2573 in the GY, the first
red run showed 2573 in the hand with no pick at all, so a cell that "picked 2573" would have passed against a missing
picker. Declare the value the default would NOT produce (there: index 0, 2530), and confirm it with a red run on the code
without the fix before trusting the green. The same applies to `answers`: a `true` that the unfixed code also reaches by
resolving on its own proves the ask only if the cell also fails when the ask is deleted.

## Draws run before the prompt they opened is answered (2026-12-09)

`draw_standby` with `n` > 1 performs all `n` draws and only then lets the pump answer the prompt the first draw opened.
Two Draw Phase draws that both qualify for an optional card therefore both ask, and the once-per-turn mark, which is
taken inside the Yes callback, is not yet set when the second draw is checked. This is an instrument limit, not a card
defect (3120 Heart of the Underdog): do not write a once-per-turn cell as "n draws, the second must not ask". Seed the
store instead (`hopt_seed`) and assert `pN.canhopt.<id>` after the Yes arm and the No arm.

## sweep_2754.json: not run, on purpose (2026-12-09)

193 set-only cells, about 20 s each (roughly 65 minutes), every one carrying a `weak_claim` that it passes for any card
that can be set. It cannot see a draw or a prompt regression, so a green from it would read as coverage that does not
exist. Replace it with cells that fail when the card's effect is dead; do not run it as a gate.

## The destroy op does not put a card in the graveyard (2026-12-09)

The `destroy` op calls `on_destroyed` and nothing else. A handler that defers until the card is in the grave therefore
dies at the 240-tick cap with `GRAVE WAIT DROPPED`, and any cell that relies on that op landing a card in the GY is
measuring a board the product never reaches. Four of the thirteen cases in `choice_cases.json` had to declare the
destroyed card in `grave` for exactly that reason.

## 1520 Gilasaurus: the box belongs to action 10, not action 11

The cursor menu offers a hand monster two summon actions, and `duel_port_f.gd:265` passes `[1 if action == 10 else 0, 1]` into `f56e6e0`, so `mode` is 1 for action 10 (plain Normal Summon) and 0 for action 11 (the treat-as-Special-Summon entry). Action 11 IS the player's choice, so it revives the opponent's Graveyard monster with no question. The question ("Treat this Normal Summon as a Special Summon?") belongs to action 10 only, and it is raised by `CustomDuelOps.ask_optional` in the 0x5f0 block of `duel_port_l.gd`.

Consequence for cells: `ui_1520.gd` drives action 11 and requires a box, so it is RED by construction and must stay that way unless its expectation changes. The card's cell is `ui_gila.gd` (`--action=10|11 --answer=0|1 --expect=revive|norevive`). Do not "fix" the product to put a box on action 11.

## Rules for a cell that answers a pick window (2026-12-09, both superseded 2026-12-13)

Both rules below were measured on 3504 and both are now false of this driver. They are kept, marked, because
older reports cite this section and a reader who finds it on a branch must not act on it.

1. **"A list window opens even when exactly ONE card is legal."** No longer. `ask_pile_card` decides
   cardinality before the engine list is touched and calls the pick directly for zero or one candidate
   unless the ask is `cancelable` (`custom_duel_ops.gd:7682-7692`), and `ask_pick` returns false for a
   single label (`:7292-7296`). See A2 in the cell contract above.
2. **"The window lists the whole pile, and the cards that are not legal are present but not selectable."**
   No longer. The buffer is compacted to the entries the filter accepts and the tail is cleared
   (`custom_duel_ops.gd:7692-7712`), so a row index counts LEGAL cards from the top of the pile. The
   2026-12-09 measurement that `deck_top [[2521, 2631]]` puts 2521 at row 0 does not hold either: setup
   swaps each declared id to pile index 0 in order (`duel_harness.gd:5050-5072`), so the last one declared
   is on top. See B1 above.

The row-to-card rule that survived: assert on the row you MARK and read what it showed (`_list_row_card`,
`duel_harness.gd:13847-13871`), never on "row 0 is the only option" and never on "row 0 is my card".

### The version a player sees comes from the build, not from the commit

Three commits whose own `config/version` lines all disagree with what shipped: `a6ad0e2e` says `0.1.0-Abdo.135`,
`1b1fea8a` says `0.1.0-Abdo.128`, `ecce7832` says `1.3.5`, and the APK built from `8c738c99` carries
`1.3.6-ʂĦαdow-android`. Anyone reading only the commits gets the wrong number. Quote the build's own version string,
or say which APK you read it from, and name the commit only as the source of the code.

## A card can land and still not be on the board at setup (2026-12-09)

Before repeating a claim about what a fixture does NOT declare, read the fixture's keys and the harness's reader for that window. The same discipline covers a claim about a card: read what the card's own continuous requirement does to it after it is placed.

2667 Toon Cannon Soldier was reported as "does not land" for most of a session. It lands. The 0xf4 placement writes the card into zone 0 (measured: PLACE5422B0 p=0 z=0 zone=0xa1195c written=0xc502, index 1282), and the next continuous-enforce pass destroys it, because the cell declared no Toon World:

    custom_effects_monsters_1.gd:2876  if cid in [2667, 2669, 2670, 2671, 2672] and not has_toon_w:
                                           CustomDuelOps.destroy_zone(duel, pl, z)

2668 Toon Cyber Dragon is deliberately not in that list, which is the whole difference between the two cards and the reason a side-by-side comparison of them looked like a card defect. Declaring 954 keeps 2667 on the field (measured: field={ 0: "2667@1400", 5: "954" }, graveyard empty; Toon World lands at zone 5, not the zone-10 slot).

The hazard is not a Toon fact. The same pass, at the same moment, destroys 2602 Malefic Cyber End with no field spell and 2706 Gradius' Option with no Gradius (both measured: field empty, the card in the graveyard), while 2761 Thunder Nyan Nyan alone stays because its condition holds. Any cell that places a card whose own continuous requirement it does not satisfy measures the card's destruction, not the placement, and nothing in the run says so.

Two rig rules follow:

- Read the before: board line, not the verdict, when a setup cell fails. Two of the three cells in the 2667 comparison came back RED and had placed correctly.
- A stub is not the implementation. duel_decl.gd is a file of stubs and the derived ports override them: f403760 is _unported(0x403760) at duel_decl.gd:126 and a real placement at duel_port_a.gd:337, and the chain (Duel -> DuelCmds -> DuelPortO -> ... -> DuelPortA -> DuelPrims -> DuelDecl -> DuelBase) decides which one runs. f401ad0 is the same trap twice in one function: a stub at duel_decl.gd:12, cards.index_of at duel_prims.gd:58. Reading the stub and stopping produced a wrong report saying the command was unported.

The four ways this cost a report in one week, all paid for:

1. A number needs a base. Every count carries the harness md5, the line count, the invocation (X11 or --headless) and the ref with its sha, and every md5 is taken in the tree that produced the log. A blank field is a defect, not a detail.
2. One claim, two owners. A fact relayed from another lane is a claim to check against your own tree; a lane's description of the instrument is a hypothesis until the act kind, the reader and the call site agree.
3. Instrument the path that runs, not the path you read. The auto-answer line was first placed in the fallback logger, which a real list window never touches, so it was silent on exactly the cells it was built to catch.
4. A stub is not the implementation (above).

## A proof names the instrument that produced it (2026-12-09)

Every measured claim in a commit message or a report carries the harness md5 and line count of the instrument that produced it, next to the result and not only in the trailer. The reason is not bookkeeping: two proof sets stopped reproducing within one day of being written.

- The setup guard's cited firing case was 2667 Toon Cannon Soldier with no Toon World. On 39ff11ec it printed `field={ } gy=[2667]`; on eb2456d9 the same cell prints `field={ 0: "2667@1400" }` because the Toon family fix changed what the continuous-enforce pass does to it. 2602 and 2706 still fire; 2667 does not.
- The auto-answer reporter's negative arm was zzl_one, a cell that opened a list window with no declared answer. On the older pin it printed the line; on eb2456d9 the same fixture opens the window and prints nothing.

A proof that quietly stops reproducing is how a guard gets trusted for something it no longer checks. The md5 on the line is what makes the next reader able to tell.

## Accepted command-line flags (net_client.gd)

Any `--flag` that is not in this list aborts the run at about 6.4 s with
`!! FAIL unknown argument --flag=...`. That fail-fast is deliberate: before it, a typo'd flag fell back
silently to the default path and exited 0, so a cell could pass while measuring nothing. The cost is that
the accepted list has to be written down, which is what this section is for. `--storage`, `--save` and
`--lang` are read by the autoloads (Paths, LauncherSettings, Assets), not by the harness, but they must
still be in the list to get past the gate.

Full accepted list:

`--ans92`, `--answer_`, `--answer_guest`, `--answer_host`, `--assertf`, `--atk_card`, `--atk_clicks_max`, `--atk_menu`, `--atk_retry`, `--atk_zone`, `--atkid`, `--atkid_guest`, `--atkid_host`, `--atkplay`, `--attack_turn`, `--battle`, `--board_every`, `--bp_tab`, `--break_identity`, `--card`, `--click2_at`, `--click2_xy`, `--click_at`, `--click_from`, `--click_gap`, `--click_zone`, `--codefile`, `--data`, `--deckadd`, `--def_card`, `--def_pos`, `--direct_resolve`, `--dlg_ans`, `--dlg_holds`, `--dlgans`, `--dragon`, `--dragonfd`, `--driver`, `--equip_card`, `--extra`, `--fdmon`, `--field`, `--filler`, `--fixture_at`, `--frames`, `--fusion_ids`, `--game`, `--goto`, `--grave`, `--gy`, `--gyadd`, `--gyzombie`, `--ha_frames`, `--ha_turn`, `--hand_action`, `--hand_card`, `--hand_ids`, `--handmon`, `--hc`, `--hc_action`, `--hc_reenter`, `--hold_frames`, `--hov_i`, `--hov_id`, `--hov_zone`, `--jk_card`, `--jk_role`, `--jk_turn`, `--lang`, `--list_ans`, `--list_tap_at`, `--lp0`, `--mats`, `--mats_at`, `--mixdeck`, `--mode`, `--mon_card`, `--nogy`, `--noset`, `--old_client`, `--oppgy`, `--opts`, `--pickhook`, `--pilepick`, `--probe`, `--probe_at`, `--prompt_picks`, `--reenter`, `--relay`, `--reqtest`, `--resolve`, `--resolve_at`, `--resolve_loc`, `--resolve_z`, `--rig`, `--rival_st`, `--role`, `--rp_at`, `--rwatch`, `--save`, `--scenario`, `--scenarios`, `--set_card`, `--shot_frames`, `--sn_at`, `--sn_destroy`, `--sn_zone`, `--ss`, `--ss_loc`, `--st_marks`, `--st_setturn`, `--storage`, `--surrender_at`, `--tag`, `--tap`, `--tm`, `--trace`, `--trap`, `--tribute`, `--tributes`, `--via`, `--wait92`, `--wait_turns`, `--want_action`, `--want_cursor`

### --goto=1

Routes the duel scene through `Game.goto()` instead of `add_child`, so `game.gd:660` applies the saved
`LauncherSettings.gameplay_aspect()` exactly as the real game does. Use it to measure what the settings
file does to the table with no `--aspect` flag in sight: seed the value in
`Paths.storage_dir/content.cfg`, open the duel with `--goto=1`, and read the SCALE line.

`Game.goto()` frees the previous screen and adds the new one with `add_child.call_deferred`, so the scene
is not in the tree when the frame loop starts. The flag waits for `scene.get("_duel")` to appear (up to
300 frames) and logs `goto: duel ready after N frames`. Without that wait the run dies on a Nil `_duel`.

### --scale_probe, --aspect, --mipmap, --probe_shot (dev-only instrument)

These four exist to answer one question: what size does a card actually land at in window pixels, and why.
`--scale_probe=N` at frame N prints the window size, the canvas scaling mode and aspect, the final
transform, every visible card-like texture grouped by (texture size, global scale, filter), the field
card's rect on the canvas and in window pixels, and a sharpness number inside it. `--aspect=` applies what
the game applies on a screen change, for A/B against a value the settings file would have supplied.
`--mipmap=1` regenerates the card textures with mipmaps for an A/B. `--probe_shot=PATH` saves the window.

They are dev-only: no cell, no shipped path and no player ever runs them. They are in the tree because
every measurement of the online table's geometry was made with them, and a measurement whose instrument
is not recorded is a claim with no arm.

`--rig=scene` is required for the probe to fire at all; without it the probe never runs and you get no
shot and no SCALE line.

Working two-client recipe:

    cd relay-server && npm install && PORT=8099 node server.js &
    Xvfb :96 -screen 0 540x960x24 &
    # host first, guest nine seconds later, both with the same flags:
    godot --path game res://tests/duel_harness/net_client.tscn -- --role=host|guest \
      --data=DIR --relay=ws://127.0.0.1:8099 --codefile=/tmp/room.txt --frames=520 \
      --game=yugi --scenario=attack --rig=scene --scale_probe=300 --probe_shot=FILE

### Reading a run: the SCALE line is the evidence

A freed-instance error (`Cannot call method 'get' on a previously freed instance`) is expected after the
probe, when Game.goto tears the screen down. Before the probe it is not harmless: it means the loop was
reading a scene that no longer exists, so the SCALE line you were waiting for may never print while the
run still exits 0.

Two guards now make that visible instead of silent. The frame loop stops with
`HARNESS scene freed at frame N; stopping the loop` instead of erroring on every later frame, and a run
that asked for `--scale_probe` and never printed the SCALE line ends with
`FAIL scale_probe was requested and the SCALE line never printed; this run carries no evidence` and exit 4.
So the rule for a reader is: exit 0 plus a SCALE line, or the run proves nothing, whatever else it printed.

### Reading Arabic labels: NEAREST at 10x, every time

A smoothing filter is a measurement instrument, and it can lie. LANCZOS at 4x merges the three dots
above ق into one blob, and مقفول then reads as مفعول - a word that does not exist in the project. Two
lanes read that crop the same way in one night and one of them filed it as a finding about a second
label table that was never there.

So: any Arabic label shorter than a word or two is cropped and scaled with NEAREST at 10x before it is
quoted, in a report, in a todo, or in a message to the parent. NEAREST keeps every pixel of a dot
discrete; anything that interpolates invents pixels between them. Same family as "an assertion that was
true before the act is not a claim": the instrument has to be able to resolve the thing before the
reading counts.

## The setup guard, and the two states it does not cover (2026-12-09)

A cell whose declared `field` entry is not on the board when the act runs now prints `!! FIELD ENTRY LOST AT SETUP '<cell>': player N zone Z declared <id> (<name>), board now holds <id>` and is charged to the guard count, not to the cell's assertions, so a cell cannot stay green by declaring the empty board it ends up with. It resolves a name through `_id()` (`duel_harness.gd:2805`); a name that resolves to nothing gets its own line, `FIELD ENTRY NAME NOT RESOLVED AT SETUP`, and is not counted as a loss, because "could not check" and "was not there" are different facts.

Two states are outside it:

- A card that landed and was then removed. The continuous-enforce pass runs after the field gate and destroys a card that does not satisfy its own requirement: 2667, 2669, 2670, 2671 and 2672 with no face-up Toon World (2668 is exempt by its own text), 2602 Malefic Cyber End with no field spell, 2706 Gradius' Option with no Gradius. On pins before the Toon family fix the guard caught the Toon family too; now it catches 2602 and 2706 and the Toon cards stay. Declare the requirement the card needs (Toon World 954 goes at zone 5, the S/T row) or the cell measures a destruction.
- A card declared by name whose name resolves but whose id is not what the board holds. The guard compares ids, so a name that resolves to the wrong card is silent.

## Instrument limit: `attack_declare` cannot see a refused declaration (2026-12-09)

`duel_harness.gd:4394` calls `CustomCardEffects.on_attack_declare(...)` as a bare statement and discards its return value, and both shipped ports do the same (`duel_port_m.gd:1488`, `joey_port_t.gd:259`). The refusal is computed and thrown away, so the declaration proceeds.

Measured: 3215 Grandmerge is Level 6 with a printed "cannot attack monsters with an equal or lower Level", the guard exists at `custom_effects_monsters_2.gd:2935-2939` and returns false correctly, and both the direct attack op and the input-declared route let the attack resolve against a Level 4 defender. Until a caller honours that return, `attack_declare` cannot measure any guard in either Monsters layer, and a cell that looks like it tests an attack restriction is testing the engine's own gate rather than the card's.

## What the corpus cannot reach: the clock and the player (2026-12-09)

One sentence, because it explains every entry below at once: **the corpus drives the engine forward and drives the
CPU's responses. It does not drive the player, and it does not drive the clock.** Everything that needs a human
answer or a later turn is unreachable rather than green, and from the outside "untested because unreachable" and
"tested and green" look the same.

The absences below are measured. Each blocks a class of card, not a card:

- **Advance to a later turn.** A single phase CAN be entered by an op that both sets the phase and drives the
  engine: the act kind `draw_standby` with `set_phase 0` is a real Draw Phase, reaching a native draw through
  f54f470 into `CustomCardEffects.on_draw`. Four fixtures already do it - hero8_3120_ask.json,
  sm_lv4_counters.json, sm_lv4_counters_joey.json and oc_3120_lang_ar.json (whose own name says "37 drawn in the
  Draw Phase") - so a reader who doubts the claim can open one and watch it happen. Setting a byte is not the same
  as driving the machine: "Writing the phase byte does not enter a phase" is a statement about the byte, and it is
  not evidence that a phase cannot be reached.
  What the corpus cannot do is advance a TURN. Three drivers were measured and all three fail at that, not at
  entering a phase: `next_turn` writes the turn counter without passing through a phase; `engine_standby` with
  `from_phase 1` sat at phase 1 for 240 frames; `auto_turn` on p0 for 300 frames left the decktop unchanged and
  never fired the prompt it charged. So the class is "three turns later" - every delayed expiry, 615 Hourglass of
  Courage's doubling on a later Standby is one instance - and a single on-draw trigger is NOT in it.
- **Activate a native Spell with a target through the engine's own flow.** `p16_steps`' `source` and `spell` ops
  fire the custom hooks with a synthetic effect source, and `net_spell` runs `CustomEffectsSpells.resolve`, the
  custom module. A cell built there measures the fixture author's synthesis, not the port. Blocks every
  native-targeting negation (1201 Big Shield Gardna against 1023 Tribute to The Doomed and 1211 Thousand Knives is
  one instance).
- **Drive a human defender's response window.** Measured on the shipped 8db49fa9 by the trap lane: p0 owns the set
  card, p1 attacks, the declaration lands (`a114c0=0x31`) and the engine parks at the window byte `win=40` for the
  whole 200 debug frames - the defender's activation prompt exists and nothing answers it. `cpu: true` fails
  earlier: LP unchanged, no attack. Blocks every player-side trap and every optional answer the human would give.
- **A fourth class, if one is found.** This list is what has been measured, not what exists. Add here when an act
  kind turns out to be unable to reach something a card needs, and say which op was tried and how it failed.

Before adding a class to this list, grep the corpus for a cell that already does it. Twice on 2026-12-09 a "cannot be
reached" claim turned out to be "nobody looked in the right fixture" - the Draw Phase was reachable all along through
`draw_standby` + `set_phase 0`, and the class that survived was the narrower one about turns.

Related, and the same failure in the DATA rather than the instrument: base ATK/DEF comes from `card_prop.bin`
indexed through `card_intid.bin`/`card_id.bin`, which covers only the 1115 rows in `card_id.bin`. Cards 2555 and
2620 have no row there at all because they live in a different table, so "no atk/def in the data" for an
extra-deck card describes a lookup that never covered the population, not a missing card.

## `end_phase` and `end_phase_tick` run the hooks, not the phase (2026-12-09)

The harness said this itself, in the comment above the act kind (`duel_harness.gd:4210-4215`), and it is quoted rather
than paraphrased because the wording is the whole point:

> A HANDLER TICK, NOT A PHASE TRANSITION, and the name says so. The engine never advances from M2 into the End Phase
> under the frame pump (measured: engine_end printed phases_seen=[4], ep_entries=0, left_ep=false), so no cell in this
> harness can prove an EP transition. What it can prove is that the product handler does the right thing when the tick
> arrives ... It writes no phase byte.

The `end_phase` STEP OP (`duel_harness.gd:9152-9166`) is the same shape: it calls the four `on_end_phase` hooks, idles
300 frames, and prints the state. It never asks the engine to end a phase and never writes the phase byte. So a cell
using it runs the End Phase hooks while the game is not in an End Phase.

The counter-example sits beside it: the `set_phase` precondition (`duel_harness.gd:3993-4005`) writes the phase byte and
READS IT BACK, failing the cell when the read-back disagrees ("!! SET_PHASE the phase byte reads N after asking for M").
The harness can therefore prove a phase it SET, and cannot advance one under the frame pump. Same distinction as the
Draw Phase entry above: setting a value is not driving the machine.

**The comment is not new. The count is.** 36 cells in the corpus use the `end_phase` op, and NONE of them asserts a
`phase` key - so all 36 are hook claims, which is fine, and their names are the problem: they say "in the End Phase" and
a reader takes that as a claim about a phase. Triage them as two lists, not 36 judgements in prose:

- **List A - the cell asserts a phase transition.** Empty today. If a cell lands here, its claim is broken: nothing in
  this harness can move the phase, so whatever it passes on is something else.
- **List B - the cell asserts an effect the End Phase triggers.** All 36 today, across batch_54_r_yata,
  drift_3138_3142_engine, fd_optional_batch1, heat3615, hero19_ep, mr2610_reborn_chain, ojama_3254_3255,
  probe_airneos, reborn_ra, yubel_3230_ep, yubel_3231_ep, yubel_summon. These are hook claims and only their name and
  comment need to say so.

Do not turn this into "nothing can be in a later phase". The measured statement is about this driver under the frame
pump, and that is the only form it should be written in.

## A headless run does not leave a cell unjudged - it can produce a wrong board (2026-12-09)

Measured on the tip, same cells, two rigs: 3237 Hero Mask is RED headless on two real assertions (grave.has:2558 false,
name_as 2562 instead of 2558) because the deck-send pick auto-resolved to a different card than the cell declared, and
GREEN under xvfb with the pick honoured. 3227 Honest Neos and 3203 Terra Firma are RED headless on the PUMP GAP and
GREEN under xvfb, with their own board lines showing the effects working all along.

So a headless run can emit a plausible red that reads as a card defect, which is the most expensive false signal this
instrument can produce: it sends a lane hunting in a card that is fine. A custom `ask_optional` returns false with no
display (`duel/core/custom_duel_ops.gd:4321`), so the choice is not the player's and the board may be a different board.

The harness now refuses such a file at load instead of running it: rc=2, no FILE START, and every offending cell named
with the key that made it one ("!! FIXTURE REFUSED (nothing ran): ... declares N cell(s) that need a player answer and
this run has no display"). A refused run is not a red - the cell was never executed. With `--only`, the refusal applies
only to the cells that were asked for; without it, the whole file is refused, because a batch must never silently drop
the cells it cannot run.

## Two ways this rig goes silent, and the line that tells them apart (2026-12-09)

Both of these produce rc=124 with no verdict, and they are not the same failure:

- **The project never booted.** Output is the Godot banner followed by autoload parse errors - "Identifier BuildInfo not
  declared" (`autoload/update_feed.gd:34`), "Could not find type Layout" (`autoload/assets.gd:1111`), "Identifier
  NativeClock not declared" - and then nothing until the timeout. Cause, measured twice today: a worktree with no
  `.godot` import cache, or a stale one, and (in the ship lane's case) Godot invoked with `--path .` from the repo root
  instead of from `game/`, so `project.godot` was never found. Fix: run from `game/`, and copy `.godot` in on a fresh
  worktree before the first run.
- **The tree booted and refused the file.** Output is the guard line, the PACK line, then
  `!! HEADLESS PROMPT CELL (file refused, nothing ran): <cell> [<key>]` and `!! FIXTURE REFUSED (nothing ran): ...`,
  exit rc=2 in about seven seconds, no FILE START. That is a working refusal, not a hang.

If a log shows the banner and autoload errors, no harness line will ever print and nothing about the cell can be read
from it. If it shows the guard and PACK lines, the harness is running and the next line tells you what it decided.


## A cache-less worktree can also fail as a script error on Nil, not as an autoload parse error (2026-12-10)

The `.godot` trap above says a fresh tree dies with "Identifier BuildInfo not declared", "Could not find type Layout"
and then nothing. Measured 2026-12-10 in a fresh `git worktree` (detached at 806a8199, then with the mobile-pointer
dispatch patch applied) running a scene rather than a harness cell, the same missing cache failed a different way: the
banner, then twenty-plus repeats of

    SCRIPT ERROR: Invalid access to property or key '_screen_host' on a base object of type 'Nil'.

and no verdict until the timeout, rc=124. The Nil is the `Game` autoload, which had not come up, so the first line that
reads it (`core/mobile_pointer.gd:899`, `Game._screen_host`) failed on every touch the scene dispatched. Nothing in that
log names the cache, and the error points at the file under test, which is what makes it expensive: it reads as the patch
breaking the tree.

Fix, as above: `godot --headless --path . --import` from the directory holding `project.godot` (21 seconds, a 22 MB
`.godot`), then run. Measured on the same patched tree: cold, 20+ errors and rc=124; warm, 12 PASS and rc=0
(`tests/tap_intent/tap_intent_test.tscn`). Distinguishing line: the error names a property on a Nil base object instead
of an identifier, and the tree has not printed a single scene line.

## Two structural traps on the battle-destroy route (2026-12-10)

From the engine-gaps lane, both measured on the release tree:

- The equip link is present at `_m_battle_destroy`'s entry and gone by the 0x7a handler's step 3, because that
  function removes the dying monster's equips before the command runs - so a guard at ANY destroy command handler is
  structurally too late, not merely inconvenient.
- A flow act that consumes the pending-destruction word unconditionally will destroy the card whether or not the
  engine recorded it, so assert the board on the act that does not consume the word - `battle_destroy`, not
  `battle_destroy_flow`. Three instances so far.

## Two fixture traps and one run-cost fact (2026-12-10)

Both traps produce a green that is about the fixture rather than the card, and both cost a lane a run tonight:

- A mutation that deletes the card the act names tests the fixture, not the card. Clearing hand slot 0 (`0xa11fb8`) so
  the named card is gone aborts the step before it runs, and the cell reads NO_DECLARED_CLAIM with two guards instead
  of measuring anything. Mutate the cost, not the card.
- A preequipped board proves a card's effect applies, never that a player can reach it. A fixture that writes the equip
  link directly produces a correct-looking board and a green cell, and the card can still be unactivatable - which is
  what 3275 turned out to be.

Run cost, so nobody reads a cap as a refusal: the 13-cell `probe_627_witchs_apprentice.json` takes about 150 seconds
here, so it does not fit in a single 120-second invocation, and a 115-second cap prints ten cells and no verdict. Start
it detached with its output and its exit code written to files, then read them back. A run killed mid-file is not a
refusal, and a refusal (exit 3) is not a result.

## An assertion that was already true before the act is a decoration (2026-12-10)

An assertion that is true before the act is not a claim, it is a decoration, and the harness only catches it when the
expected value happens to equal the initial one. Two instances of one shape in one night:

- ab2769's `AB2 ALREADY-WORKING effect-destroy without Abacus -> no damage` asserts `p1.lp` 8000, and 8000 is what it
  reads before the act, so the cell cannot tell "nothing happened" from "the act never ran". Pre-existing on the release
  line; the harness says it in its own words, "nothing to fix in the card, something to fix in the cell".
- The engine-gaps lane hit the same shape in its own refusal arm the same night.

A cell asserting a "no change" outcome needs an instrument that can see the act, not a board read. `allow_static_expect`
switches off the no-delta guard, so the value is only a measurement when a cell earlier in the same file declares
`mutant`, the harness applies it after the before-snapshot and before the act, and the static cell names that twin in
`static_expect_mutant`. No mutant, no green: without the twin the cell reports UNMEASURED and the file exits 4, which is
neither a pass nor a card finding. `probe_627_witchs_apprentice.json` is the working pattern, five MUTANT cells named by
the five static probes they license.

ORDER IS THE TRAP: a probe placed ABOVE its own mutant runs green and measures nothing, because the twin has not gone
red yet when the probe is judged. The file looks complete, exits 0, and licenses nothing. Put the MUTANT cells first.

## A card id found in the source is not a clause site: four false-positive classes (2026-12-10)

A card-id grep over a two-layer engine produces hits that are not the card. The 123-id audit behind
`native_sites_read_85.md` (2026-12-10) discarded hits of the four shapes below before it called anything
absent, and each shape had already produced a confident wrong answer at least once. Read this before
treating a grep count as a finding, and before writing "no site" for a card whose id is small.

1. **The id is also a location constant.** `custom_duel_ops.gd:16` is `const LOC_HAND := 11`, and
   `duel_mem.gd:46` is the same value as `0xb`. Card 11 Swamp Battleguard therefore matches every
   hand-pile read and write in the custom layer: 1,008 hits, none of them its own effect. Small card ids
   collide with pile constants (`LOC_DECK 1`, `LOC_HAND 11`, `LOC_GRAVE 16` are the ones hit here).
   Distinguishing line: the hit is an argument to `pile_count` / `find_pile_index_by_id` / `pile_idx`,
   not a card id in a match arm or an id list.
2. **The id is also a type or property constant.** Spell is type 22 (`duel_port_m.gd:1151` is
   `if type == 22:`, and the same value appears as `0x16` throughout `duel_port_l.gd`). Card 22's every
   hit is the spell type. Distinguishing line: the number is compared against a value read from a card's
   header word, never against a literal id.
3. **The id is also a memory offset.** `joey_port_h.gd:574` is
   `f47c4d0(m.u32(_JH_GRAPHICS) + 0xe68 + (p << 6), 0)`, and `0xe68` is 3688. Card 3688 Dusktopia gets a
   hit from a struct offset in the Joey LP block. Distinguishing line: the number is added to a base
   address or passed to `m.u8/u16/u32`. A card that has a real site can also have offset hits - 3688 is
   in `HERO_IDS` and `DESTINY_HERO_IDS` as well - so offset hits do not make the real site go away; they
   only mean the count was never the evidence.
4. **The id is also an op code, message id, or a member of another card's list.** `duel_cmds.gd:192` is
   `0xea: ["f402f70", []]`, an entry in the command table, and `duel_port_m.gd:1426` issues
   `(defender << 15) | 0xea` as a message id; `0xea` is 234, which is why card 234's only hits are
   op-code hits. The list shape is the one that survives a careful read: a card id inside `HERO_IDS`,
   `DESTINY_HERO_IDS`, `ns_ids` or `NEOSPACIAN_IDS` is a membership test for a class, and membership is
   not an implementation of anything the card prints. Distinguishing line: the id sits in a `const [...] :=`
   list or a `has()` / `in` test, and no arm of any match statement branches on it.

The rule that follows: a hit proves only that the number is in the tree. A clause site is a branch that
runs because of the card, and the only test that settles it is a board where the card's printed effect
either happens or does not. See "A clause site is not a green" above.

## A card whose text splits into a reachable half and an engine gap ships the half, with the gap in the cell's name (2026-12-10)

Some cards print two effects where one is a card clause and the other is a facility the engine does not have. 3243 Dark
Panther is the worked case: "this card's name becomes that monster's original name, also replace this effect with that
monster's original effects". The name half is a zone flag that name_matches already reads (the 3502 hermos_copy_cid
pattern); the effect half needs a per-zone redirect consulted by every can_activate, resolve and hook, because dispatch
is by card id through CustomCardEffects.handles(cid). The card ships with the name half and the effect half is a NAMED
GAP written into the cell's own name, so no corpus read can mistake the half for the whole card. The redirect is its own
row (Phantom of Chaos and Copycat are the same shape), not a Dark Panther row.

The rule: do not refuse the whole card because one half is an engine gap, and do not ship the reachable half silently.
Ship it, and put the gap in the cell name where a reader meets it first.

## A phase change is not a cancellation: `end_battle_phase` returns true and the committed attack still resolves (2026-12-10)

Glow Moss (3240) prints "Monster: End the Battle Phase", and the first version of the arm called only
`CustomDuelOps.end_battle_phase` from `on_attack_declare`. Measured: the call returned TRUE with the phase at the Battle
Phase, and the attack still resolved - the defending card destroyed, its controller's LP down - while the draw that proves
the trigger fired landed in the opponent's hand. Ending the phase does not retract a battle the engine has already
committed.

The primitive that does retract it is `negate_attack` (0x35 release the attacker, 0x37 close the battle), and the two
belong together in that order: the facility's own note at custom_duel_ops.gd:2327 says that after `negate_attack` alone
the opponent can declare a second attack in the same Battle Phase, which is why a clause that prints "end the Battle
Phase" has to issue both. Measured on both sides of the battle: with the card defending, the attacker's attack is
released; with the card attacking, its own attack is released. Both are what the text wants.

The rule for cells: a cell asserting that a battle was called off must assert the attacker and the LP, not only the
effect, because the effect can fire on a battle that still resolved. The Glow Moss cells assert the surviving card, both
LP totals and the drawn card's id in the drawer's hand; the mutant that keeps the phase end and drops the negation goes
red on the LP while the draw assertion still passes, and that asymmetry is what makes the green mean something.

## An EOF-anchored README hunk collides with every append made after it was cut (2026-12-10)

Two patches in twenty minutes failed on this and neither one was stale in its code. A section appended at the end of
this file is a hunk whose trailing context is the file's last three lines; every section added after the patch was cut
moves that context out from under it, so on the tip the hunk either fails outright with `patch does not apply` or, worse,
a three-way merge resolves it into a conflict between two sections that both belong in the file. The second shape is the
expensive one, because both sides look right and the resolution is a judgement call the ship lane should not be making
about another lane's words.

Anchor a README hunk to a heading that already exists - "insert immediately before `## X`" - and it survives every
append, because the heading is a stable line rather than a moving end. A lane that cannot see the tip should also say
which heading it anchored to, so the lane holding the tip can grep for that heading before applying rather than after.

## Two rules the pick-mark work produced (2026-12-10)

the presentation frees every child each frame (_render -> _clear), so an overlay held as a node across frames is freed and never draws; build it inside the render pass.

a clear deadline in milliseconds is a bound, not a schedule: 3000 ms cut a legitimate 5.96 s window on the slow rig, so the bound must clear the window at its slowest, not at its nominal 0.57 s.
## Two checks that report an identity they have not computed (2026-12-10)

Both were caught in one morning, and both are the same failure wearing different clothes: a check returns a value and the report calls it proof.

- A POST-IMAGE HASH ONLY COMPARES ON A FILE THAT IS OTHERWISE THE PATCH'S BASE. On a file that has moved since the patch was cut, the hunk applies at an offset and the whole-file hash cannot match even when every added line is right - the check is "every added line present and nothing else changed", and the hash comparison is dropped rather than reported as identical. (Paid for on 0011: the README's added lines were all present and the commit body still claimed a blob match it never computed.)
- A PURE PREDICATE IS JUDGED BY A DECLARED `predicate_mutant`, NOT BY A MEMORY MUTATION. The cell names the function and the argument it flips, the harness runs the cell twice and requires the answer to differ, AND the cell still asserts the predicate's answer - a mutant that only demands a difference is satisfied by a predicate that ignores its input. Folding a predicate into a cell that has a delta is the fallback for when no argument flip is meaningful, not the default: can_normal is answered from cid and is_set with no memory input, and four allow_static_expect cells that tried the fallback read UNMEASURED forever and are being retired.


## Two instrument rules from the coin lane (2026-12-10)

- A VERDICT LINE THAT PRINTS, FOLLOWED BY A TEARDOWN ABORT, IS A COMPLETE READING WITH AN UNUSABLE EXIT CODE. `custom_coin_present_probe` prints all three arms and its verdict, then the process dies at exit with `corrupted size vs. prev_size in fastbins` and rc=134. Discriminated on 9aabb9bf in four readings: a cell that runs no effect exits 0, a non-coin custom trap (2779, activated, resolved) exits 0, a coin cell in that probe exits 134, and `coin_call_2774.json` - the same Fiend Comedian coin cells, the same answer hook, the same tree, driven by the harness's own file loop - exits 0. So the abort is a probe that quits from `_ready` with a coin scenario behind it: the fixture's teardown, not the harness's run and not the coin code, and not a crash a player can reach mid-duel. Read the printed lines as the verdict; never read rc alone when the log is long.
- A CELL ABOUT THE CPU SEAT MUST NOT DECLARE `prompt_pick`. Declaring one installs the harness answer hook by switching the duel to `GAME_NETWORK` with p0 as the local player (`duel_harness.gd:3926-3932`). For p1 that makes `net_role` "remote" with no second machine to answer it, so the question the cell is about is never answered, in every configuration, and the cell silently measures a different game. The CPU seat's shape is "no declared pick": with the ask-pick CPU-row0 change `ask_pick` answers it itself, and without it nothing does.


## Known reds on this line (2026-12-10)

A red that was put here on purpose has to be written down, or the next run on this line looks broken and someone re-diagnoses it
from scratch. One line each: what it asserts, why it is red, what closes it. A red NOT on this list is undiagnosed.

- `zz_3013_payoff.json` cell 1 "RED-BEFORE 3013 collision": asserts the offered GY list contains 1547 (Fusion Gate, internal_id
  1547, a Spell). Red because the list is `LIST ENTRIES [[1003,2984]] rows=2` - the legal target is absent - and the pick then
  takes row 0, so the hand gains 1003. Closes when the 3013 GY-index-0 collision fix lands and that cell goes green; cell 2 is
  its control and is green today with `[[1547,1003,2984]] rows=3`.
- `zz_anki_3248_add.json` cell 2 of 3: asserts 3697 leaves the hand and enters the deck; measured the other way on every tree
  tried. Recorded in NOTES 11.93.3. Undiagnosed - two suspects, no verdict, so nothing closes it yet.
- `zz_3900_cost_window.json`: CLOSED 2026-12-10 - it was RED for instrumentation, not behaviour, because it declared a
  `hand_exact` key this harness did not have, so its board was partly ignored and its own guard printed "UNDECLARED GUARD: 1
  guard past the declared expect_guards=0". `hand_exact` is now a KNOWN_KEY (see the section on it below) and the cell is green
  with the seed in.
- `res://tests/mode_screen_layout_cell.tscn`: 8 failed - the back button starts above the panel bottom for yugi/kaiba/joey in both
  the design and phone layouts, and joey's rows spill -26 past the cut panel's bottom edge. Reproduced with `duel_mode_screen.gd`
  reverted to its pre-patch blob, so it is not from the footer-band or difficulty-label work. Has its own row; nothing here fixes it.


- CLOSED 2026-12-12: measured again on origin/main 488ae459 with the CPU seat owning 2774 on its own turn (`turn_run`, no input): the card is set, activated, the chain closes, the coin IS tossed, and the wrong call mills two - p1 deck 35 -> 33 with p0's Graveyard untouched. `_cpu_seat_answers_pick` (custom_duel_ops.gd:7172, landed 8c96dec) answers row 0 for a CPU seat, so `ask_pick` no longer returns false and `coin_toss_call_then` reaches the toss. The mechanism below is closed; the text stays as the record of what it was.
- Card 2774 Fiend Comedian, CPU seat (`custom_coin_present_probe` arm C, the no-declared-pick shape): on the shipped single-player
  shape a CPU-owned Fiend Comedian resolves to NOTHING - no call-the-face question, no coin, no mill, no banish. Measured on
  9aabb9bf: `last_coin=-1`, p1.deck 36 and p0.gy 5 untouched, where the same board for p0 tosses and either banishes (heads) or
  mills five (tails). Cause: `_ask_optional_ui` declines to draw a question for p1 without `hot_seat` (`local_side_ok`), so
  `ask_pick` returns false and `coin_toss_call_then` never tosses - the card is dropped instead of answered, and the player watches
  the CPU play a card that does not work. Closes with the ask-pick CPU-row0 change, which lands beside this row: arm C's no-pick
  cell is what proves that patch (ask-pick alone moves `last_coin` -1 -> 1 and runs the right-call branch, and the presentation
  patch then adds the coin row `[32992, 1, 1, 0]`).


## hand_exact: declaring a hand of an exact size

`hand_exact: true` trims the dealt hand to exactly the cards the cell declares, moving every undeclared card to the bottom of the deck, and prints `HAND_EXACT hands=[p0=N, p1=N] decks=[...] removed=[...]` so the built hands are visible in the log.

RULE FOR CELL AUTHORS: a cell using `hand_exact` that expects a RESPONSE from a player must declare that player's hand. The key trims every player, so a cell that declares only p0 leaves p1 with no hand, and an empty hand cannot respond - the response assertion would then pass for the wrong reason. If the cell declares a hand the deal cannot honour, the seed refuses, names the cards it could not place, counts a guard and fails the cell rather than dealing fillers.

SELF-TEST, ON DEMAND ONLY: `selftests/hand_exact_refusal.json` checks that the seed REFUSES a declared hand it cannot honour. It is deliberately RED, so it must never enter the corpus: the sweep globs `*.json` in the harness directory only (sweep/sweep.py line 12), which is why it lives in `selftests/`. Run it when you change the seed, with `--scenarios=res://tests/duel_harness/selftests/hand_exact_refusal.json`, and read the "declared card(s) ... are not in player 0's hand" line as the pass condition.

## A guard cell needs a second arm on a pack where nothing is missing (2026-12-10)

A guard for a missing asset can be wrong in the other direction, and the cell that
proves the guard fires cannot see it: hide the element always, and every
missing-asset cell stays green while the screen has quietly lost a working
element. The failure mode of this whole family is a guard that turned the screen
blank.

So a guard cell is two runs, and the second one is not optional:

- on the pack with the asset missing: the guarded element is absent, and the way
  out a player still has (right click, Esc) still works;
- on a pack where NOTHING is missing: the element is still drawn, at the place it
  was drawn before. Assert the element, not the absence of a crash.

`tests/layout_missing_menu_base_cell.gd` and `tests/layout_menu_base_present_cell.gd`
are the pair to copy. The second one fails 3 of 3 against the missing-asset pack,
so it can fail; a "present" arm that cannot fail is another green that tests
nothing.

Two traps that cost a run each on that pair, both silent rather than loud:

- The cells need a display. `texture_card_deferred` and friends return early under
  `DisplayServer` "headless", so a headless run measures nothing.
- Do not pass `--shot=` without `--shot-frames=`. `autoload/debug.gd` reads
  `--shot` itself and quits the tree at its own frame 60 (default), so a plain
  `--shot` run stops after the first instance and prints no verdict at all.


## What a key check means, and what a cell costs

Two derived key checks run on every cell, and BOTH OF THEM CHARGE: `act{}` keys
against what this file reads as an act, and the keys inside each `act.steps[]`
entry. A key nothing reads turns the cell RED with `guards+1` and names the key
in a `!!` line - it is not a warning a lane may read past, and it is not noise.

MEASURED on main at harness e1dd069c, one fixture, four cells on the same board
(`zz_kw_charge_probe.json`): the control GREEN `failure_events+0 guards+0`; an
`act{}` key no code reads RED `failure_events+1 guards+1`; a scenario-level key
no code reads RED `failure_events+1 guards+1`; a `steps[]` key no code reads RED
`failure_events+2 guards+1`. THIS PARAGRAPH USED TO SAY both checks were
PRINT-ONLY and never changed a verdict, and that sentence was the permission
under which a lane would write a key nothing reads and call the `!!` line
noise. It was wrong when it was read.

Both sets are seeded twice - from the literal `act.get("...")` /
`stp.get("...")` reads, and then from EVERY literal key this file names as the
first argument of a `.get(` call or inside a `["..."]` index.

The second pass is an over-approximation, deliberately: a missed key costs one
noise line, an invented one costs the validator. So:

> "No UNKNOWN ACT KEY line" means "no key this file never names".
> It does NOT mean "every declared key is read".

The same seed runs for scenario-level `KNOWN_KEYS`, where a miss used to charge
a real failure event under `--strict`. Measured on `hero97_toxic_bubble.json`:
before the seed, `UNKNOWN SCENARIO KEY 'jdlg'`, cell RED, failure_events+2
guards+1; after, no line, GREEN, failure_events+0 guards+0. The corpus-wide
population of that defect is 4 declarations over 3 keys (`tw_four_keys` in two
files, `tw_idem`, `jdlg`).

A mutation must be proven to MOVE the thing it mutates before its verdict means
anything. Two ways it does not: a value the act does not read (`native_destroy`
takes its target from `z`, not `card`), and the shape rather than the key (a
bogus `op` value, or a key at top level where only `act{}` / `act.steps` are
read). Both print nothing and both look like a dead instrument.

### Cell cost

A cell's wall time is `setup_idle + setup_tail + act`, and the tail is where
fixtures lose their time. Measured on 2026-12-10, one core, xvfb:

| file | cells | wall | setup_tail | act |
| --- | --- | --- | --- | --- |
| `zz_2505_stat` cell 0 | 1 | 45s | 27.7s | 115ms |
| `zz_2505_stat` cell 1 | 1 | 48s | 27.8s | 117ms |
| `zz_2505_stat` cell 2 | 1 | 57s | 27.6s | 12.4s |
| `hero97_ss_lock` | 2 | 28s | - | - |
| `zz_removal_dest` | 3 | 34s | - | - |
| `zz_probe_tick_after` | 2 | 32s | - | - |
| `ab2769` cell 1 | 1 | 16s | - | - |

So a 3-cell file can legitimately need ~150s, and a run that cannot finish one
is a finding about that cell, not a reason to raise the cap. The 2505 tail is
the same board built the same expensive way in all three cells.

## A printed value with no base is two values: `a13406` is HEX and it is a packed pair (2026-12-10)

`a13406` is `m.u16(0xa13406)`, printed with `%x` by the pick trace at `duel_harness.gd:6827`
(`PICK %d fr=%d st %d -> %d a114a8=%x a13408=%x a13406=%x`). It is HEX, and it is two fields in one word:

- **low byte** = the first zone the Tribute window has already been paid for
- **high byte** = the second

So `a13406=100` in a log is `0x0100` - low `0x00` (zone 0), high `0x01` (zone 1) - and **not** decimal 100. A lane
read it as decimal for an hour and concluded that the 0x60 guard was rejecting a legitimate pick. The guard was
rejecting a genuine duplicate: the same board with a third, distinct zone pays, sets 0x61 and summons. A value read
in the wrong base produced a conclusion about the engine from a number that never existed.

**The rule.** Any cell, debug line or README sentence that prints or compares a packed register says which base it
is in and what each field means. Where the line already exists and lanes grep it (as here), the base is named once
in this section and every cell that quotes the value says "hex" beside it. `a114a8` and `a13408` on the same line are
hex too, and `a13408` carries the cursor action in bits 2-5 - read as decimal it is a different number entirely.

### Which claims can only be established inside a run, and what a report carries when it cites one

Outside a run you can establish exactly five things: what the code says at a sha, what a fixture declares, what a cell
would assert, what a data pack contains, and arithmetic over numbers somebody already measured. Everything else in this
repo needs a run. A report that does not say which of those it is doing cannot be checked, and once a code read and a
verdict sit in the same paragraph a reader cannot tell them apart.

There are five classes of claim here. Each carries a different set, and the class is the first line of the report.

**1. THE TREE (a code read).** "The handler at X does Y", "the call site passes Z", "the fixture declares W".
- Carries: `file:line` at the sha you read, and the sha. Line numbers move: on 2026-12-10 a lane quoted 8987-8992 for the
  `auto_turn` dialog branch, and the branch is at 9156-9187 on the current tip, so a line number without its sha is a
  citation to a file that no longer exists.
- Does NOT carry a verdict, and does not carry "the stub says": `duel_decl.gd` is a file of stubs and the derived ports
  override them, so name the port you read. Reading a stub and stopping produced a wrong report saying the command was
  unported.
- Distinguishing line: it names a file and a line, and no cell.

**2. ONE RUN, ONE BOX.** "This card does this", "this cell is green", "the prompt is not raised".
- Carries: tree sha, harness md5 and line count, invocation (X11 or `--headless`), data path, the cell's own DONE line,
  and the must-fail control that went red beside it.
- Does NOT travel. A green from a cell that only works on one machine is a green on one machine: the five
  `*_frame_missing_cell` cells read 5/5 PASS on one box and 3/5 control-FAIL on another, same tree, same intact pack.
- Distinguishing line: `== FILE START` with a matching `== FILE END` and a `DONE` line for the cell. A START with no END
  is TIMEOUT - not a red, not a pass, and not a bucket.

**3. A DIFFERENCE BETWEEN BUILDS.** "Draw is 10 ticks on 1.3.5 and 89 on 1.4.2".
- Carries: each build's commit AND tree sha, the instrument's md5 and line count, the proof that the instrument file was
  identical in every tree (md5 compared, not assumed), the sample and its window (1200 frames, warm 90), and the box's
  renderer line.
- Does NOT come from a commit range. The version a player sees comes from the build, not the commit: three commits whose
  own `config/version` lines disagree with what shipped.
- Distinguishing line: two instrument md5s printed side by side, or it is two different instruments being compared.

**4. WHAT A PLAYER SEES.** "The panel is blank", "the box draws", "it stutters on my phone".
- Carries: the picture and the frame it was taken at, the display it came from (xvfb + Mesa llvmpipe on this box), and a
  sentence saying what that display does not prove.
- Does NOT establish a phone, a phone GPU or a phone frame rate: a capture proves what that display drew, and the render
  arm dies with the sandbox.
- Distinguishing line: a `SCALE` line or a named frame number, plus the renderer string out of the same log.

**5. TWO MACHINES.** "Online behaves like this", "the flag replicates".
- Carries: which relay (the stand-in `rigs/relay` or the real `relay-server`), the two roles, the run id, the `done:`
  line, and whether the driver was `--driver=host` (flaky: about half the runs stall with the trap face-up, and a rerun
  is part of the method, not a retry after a mistake).
- Does NOT survive the sandbox: the relay dies with it (bd28543), so the claim is re-established in the run that cites it.
- Distinguishing line: `done:` with both sides' state, not one side's.

**What every report carries, in this order.** (1) the class; (2) the base - tree sha, instrument md5, line count; (3) the
invocation - X11 or `--headless`, and the data path; (4) the control, and whether it went red; (5) the limit in its own
words, which is what this measurement cannot answer. A number without (2) is not comparable to anything, including
itself tomorrow. A green without (4) is not a result. A claim without (5) is the one that reaches the owner as a defect
and gets retracted an hour later.


## TRAP: the offline Joey duel is not the duel_port_* engine

A print inside any `duel/core/duel_port_*.gd` function stays SILENT on an offline Joey board, and silence reads as
"that function is not called" when the truth is "you are in the wrong engine". Both engines are called "the duel", so
the mistake is invisible: the print simply never appears, and a plausible site in the other engine fits every fact you
have gathered so far.

Measured 2026-12-11 on 1.4.7, offline Joey, `--scenario=route_poly_hand`, real touches through `tests/ui_driver/ui_walk`:
a print at `duel/core/duel_port_k.gd:662` (`_k_fusion_pick`) and one at `duel_base.gd:249` (`dialog_format`) both
produced ZERO lines across a full Polymerization activation, while the prompts were plainly on screen. A print at
`scenes/duel/joey_presentation_adapter.gd:837` produced them, with this stack:

```
joey_native_normal.gd:193  _process
normal_duel.gd:634         _process
replay_viewer.gd:1292      _perf_engine_step
joey_presentation_adapter.gd:469  frame
joey_presentation_adapter.gd:837  _collect_native_events   <- dialog published here
```

So the offline Joey path is `joey_native_normal -> normal_duel -> replay_viewer._perf_engine_step ->
joey_presentation_adapter._collect_native_events`, and it does not run `duel_port_*` at all. Anything written for
"the duel" that must hold on a Joey board has to be measured there, and anything measured there says nothing about
the Core/Yugi port, and the reverse.

Dialogs arrive as native events: `joey_presentation_adapter.gd:829-837` handles event `"5bf800"`, takes `args[0]` as
the message id (`_dialog_msg = int(args[0])`, :830), builds the template and calls `_open_native_dialog()`. Two ids
that matter for fusion, measured on the Polymerization board:

- **msg 91** - "Select from the list a Fusion Monster that you wish to Special Summon" (the fusion-monster list).
- **msg 92** - "Select 2 monsters that you wish to use as Fusion material" (the material pick).

Neither is opened by `f5417e0`. Matching 92 to `0x5c` because the two facts fit was a fit, not a proof: instrument the
raiser and read its stack before naming any site.

## Only the ship lane can push - a patch that sits in /downloads is a lost run

Three lanes discovered this the hard way on 2026-12-11, each of them after losing a run: `git push` from a lane worktree
fails with "could not read Username for 'https://github.com'", and there is no credential helper and no token in the
environment to fix it with. The route for every lane that is not the ship lane is:

1. commit locally, on the tip you measured against;
2. export it with `git format-patch -1 --stdout > /tmp/<what>.patch`;
3. send the patch file to Main, with the md5 and the commit sha it was cut from;
4. Main routes it to the ship lane, which applies it, verifies the md5, runs the proof, commits and pushes.

A finished patch sitting in `/downloads` waiting for a push that will never happen is the failure this section exists to
prevent. If you have committed and cannot push, say so in the same message that carries the patch - not later.

## A confident negative is the dangerous answer - grep the new text back, and name the tree you checked

Two traps, both hit on 2026-12-11, both producing a confident "it is not there" that was wrong:

- **The narrow grep.** A lane reported a fix as missing because it searched for `row_own` and `_row_ara` when the
  variable is called `own`. Search for the text you wrote, not for a name you invented for it, and grep the new text
  back out of the tree after the edit - the same rule as re-reading an applied patch.
- **The wrong tree.** The same lane reported four patches as not applying because it had checked them against
  `tmp-1.4.8-test` at `596a7511`, the previous line, not the one that ships. A patch that "does not apply" on the wrong
  branch says nothing about the right one.

- **Grep for a phrase from the FILE, not from your summary of it.** "Grep the new text back out" is not enough on its
  own: a patch described as adding "BATTLE DESTROY HANDLER RUNS BEFORE THE STATE==1 QUEUE STEP" landed as
  "3. **The battle destroy handler runs BEFORE the state==1 queue step, not after.**", and the all-caps summary form
  grepped zero on a file that had it. Prefer a short distinctive substring over a whole sentence, and no punctuation
  or capitalisation from the summary - the summary is your paraphrase, the file is the evidence.

A confident negative is what gets a landed change re-landed. Say which tree you checked, at which sha, before you say
something is absent.

## `git push` sends every unpushed commit - "hold this one" is not something a push can express

Learned the hard way on 2026-12-11, by pushing a harness commit while a client-side commit sat unpushed behind it and
watching both go out together:

    git push origin refs/heads/tmp-1.4.9-test        # sends EVERYTHING unpushed on that branch

If a commit is deliberately held - waiting on the owner's decision, on a relay deploy, on anything - the push names the
sha and nothing else travels:

    git push origin <sha-to-publish>:refs/heads/tmp-1.4.9-test

Two consequences worth keeping. A held commit is a property of the BRANCH, not of your intention, so the moment one
exists every later push has to be a named-sha push until it lands or is reverted. And on this repo a push that touches
`game/**` outside `game/tests/**` starts a build immediately, so a stray commit is not just history: it is an APK that
replaces the one on the release link. If a held commit does go out, say so within the minute and revert it with a real
revert commit - never a force-push, so the held work stays in history and re-lands when it is approved.

## Grepping a shipped build: the NAME does not survive compilation, the VALUES do (2026-12-11)

Asked whether a constant was in the APK the owner had, the obvious move is to grep the compiled script for its name. That
answer is always "absent", and it is wrong. GDScript exports strip every identifier: `GOD_STANDIN_IDS` appears **zero**
times as ASCII in the shipped `assets/duel/core/extra_card_effects.gdc`, and the ten ids it holds are right there.

The APK does not carry a single `.pck` - it exports loose assets - so there is nothing to grep wholesale. The compiled
script is present by name (`assets/duel/core/extra_card_effects.gdc`, with a `.gd.remap` beside it pointing at it), and
reading that one entry out of the zip is the way in.

What a constant array looks like in there, measured on that file (136,000 bytes): the ten values appear as ONE contiguous
run of 80 bytes at offset 17260, each element encoded as int32 little-endian followed by the four-byte word `02 00 00 00`,
in the array's own order - `c4090000 02000000 c5090000 02000000 c6090000 02000000` is 2500, 2501, 2502.

Two controls make it a match rather than a byte-run coincidence, and both returned zero on the same file: the same ten
values with the first two swapped, and the same nine values with the last replaced by a value not in the list. Without a
control like that, "found a pattern in a 136 KB binary" is not evidence - it is the same class of claim as a green with no
failing arm.

What the method does NOT prove, and say so when you report it: the constant's presence shows the LIST shipped, not that
every call site reads it. Proving a branch compiled needs disassembly, not a grep. Keep the two claims apart - "the
artifact contains it" and "the code uses it" are different questions with different evidence.

## Verify a ref with ls-remote, and never hand over a patch whose base cannot be fetched (2026-12-11)

Two rules and the measurement behind them, from a night when a lane reported that origin's newest ref was hours old while the ship lane was pushing every few minutes.

**1. Verify a ref with `git ls-remote --heads origin | grep <branch>`.** No fetch, no local state, nothing to go stale. It answers the only question worth asking - what is on the remote right now - and it costs one round trip. Never answer it from a fetch, and never from `for-each-ref --sort=-committerdate` over tracking refs.

**2. A patch's base must be pushed before the patch circulates.** Check with `git fetch origin <sha>`. If that fails with "couldn't find remote ref", the patch is not ready to hand over, whatever it does on the lane's own tree. Treat that as "not ready", not as a problem at the receiving end.

**The measurement behind rule 1.** `git config --get-all remote.origin.fetch` in the ship-lane clone returns exactly one line, `+refs/heads/build-135:refs/remotes/origin/build-135`. So a bare `git fetch origin` or `git fetch --all --prune` updates one branch and says nothing about the other 321. `refs/remotes/origin/tmp-1.4.9-test` sat at `3d9474e3` (committed 13:56) while `git ls-remote` showed the real head at `538bebca` (18:28); the tracking ref only moved when that ref was fetched by name. "The newest ref on origin is 09:11" was a true reading of a false instrument.

**The measurement behind rule 2.** Three bases named tonight - `de650c31`, `e0ec56040`, `1388bb12` - all fail `git fetch origin <sha>` with "couldn't find remote ref". They are on no ref and cannot be fetched; those commits exist only in the lanes' own trees. A patch cut against one of them is unverifiable no matter how cleanly it applies.

**Keep the two causes apart.** Stale tracking refs hide pushed work. Unpushed bases make a patch unverifiable. Neither of them is "the remote is different", and the same two commands tell you which one you have.

## Four instrument facts measured on 2026-12-12, and the family they belong to

**1. `p16_steps` `damage` notifies the hooks; it does not change LP.** The step reads `p` (source player, default
the cell's `p`), `z` (SOURCE zone, default 0), `n` (default 100) and `direct` (default true), prints
`STEP damage p=%d z=%d n=%d direct=%s`, and calls `CustomCardEffects.on_battle_damage(eng, sp, sz, 1-sp, n, direct)`.
The victim is hardcoded to `1-sp`: **no key chooses it.** And `on_battle_damage` contains no LP write at all - it
records `union_battle_dmg` and calls the on-damage hooks - so a cell that uses this op to move a life total fails
while the log line reads as if damage happened. Measured on `bf_3708_gy.json` at `fba7ac15`: `STEP damage p=1 z=0
n=1200 direct=true` followed by `STEP damage P0 lp=8000` - the victim is player 0 and its LP did not move. `z` must
hold a monster, or the hooks get an empty source zone and nothing reacts. Two independent ways for this step to do
nothing while looking like it did something: an empty `z`, and an expect on LP.

**2. A declaration the runner cannot consume is a refusal, not a silent skip.** Three instances on this line, one
rule: an answer for a window nothing reads, a display the run cannot show, and a step key no code reads. The SUPPLIED
line near the top of every cell now prints what the run actually RECEIVED (`answers`, `list_picks`, `declare_picks`,
`dlg_ans`, `list_ans`), so a declaration that never reached the harness is visible without reading the fixture.
Measured: `2569` declares `list_ans: 0, dlg_ans: 1, ui_ans: 0` on its `hand_activate` step and the run prints
`== SUPPLIED answers=[1.0] list_picks=[] declare_picks=[] dlg_ans=- list_ans=-`. Either the loader drops those keys
at step level or the op never reads them; either way the fixture and the harness disagree and the cell was refused
`R-DU` for a pick that was not there. **A pick that was never supplied is not the same as a pick with no window** -
the first is a fixture or loader bug, the second is a capability gap.

**3. A mutation twin that names ITSELF survives every check except the index comparison.** Two cells in the corpus
declare `allow_static_expect` with `static_expect_mutant` set to their own name: `bifrost_cells` #2 and
`zz_hero_poison_rose_3272` #0. The twin is in the file, it is RED, it carries `expect_fail`, and it is the cell
itself - so the only test that catches it is "is the twin EARLIER than this cell". The pre-flight now prints
`== PF-STATIC-WITNESS` for a cell whose twin is missing, is itself, sits later, or does not declare `expect_fail`.
It changes no verdict: the run-time guard already marks such a cell UNMEASURED, which is why this is missing
coverage rather than a false green.

**4. `--preflight=<one file>` validates zero cells.** The single-file form reaches the census as a file with
`files=0 (validated) cells=0` and refuses ("A clean verdict over zero cells proves nothing about the corpus"),
while `--preflight=<dir>/` validates the same fixture. Hit twice on 2026-12-12 before switching to a directory.
A pre-flight that silently validates nothing is the same family as the rest of this section.

## Which window a cell can own, and the act kind that owns it (2026-12-12)

A window is ownable when the code path that reaches it reads a declaration. The path decides, not the window: the
same prompt can be unownable from one act kind and ownable from another. Measured rows only; the last row is what
the corpus shows and NOT yet a mapping.

| window | what owns it | evidence |
| --- | --- | --- |
| `msg=229/type=3` (battle prompt) | **no act kind measured by this lane to reach it yet.** A step key on an `attack` step is measured NOT to reach it | two lanes, same night, measured the negative: the `bp_ans` credit in `elif dcurph != 3:` never runs for a board that arrives at phase 3, and `dlg_ans` in the `attack` branch sits behind `elif dcurph == 3`, so a step declaring either key on an attack step is not read when the phase is already 3. That `ai_battle` or `prot` reaches it is a HYPOTHESIS other lanes are testing, not a measurement this row can cite - and an unmeasured row is worse than no row, because the next lane plans around it |
| `msg=101/type=0` (equip designate) | the CELL-level `answers` list | `3076 Morale Boost` refused R-AA on both cells until it declared `answers: [1]`, then ran and passed; the same window refuses a declared `list_picks`, which has nothing to consume |
| `msg=91/type=0`, `msg=92/type=0`, `msg=247/type=6` | not established | 13-14 cells each in the 97-cell dump, all arriving through `st_native` + `hand_activate`; no act kind is assigned yet, and `msg=247/type=6` is the one the 3215 log credits as `CREDIT dlg_ans landed on dlg:msg=247/type=6` |

**The 229 row from the other side: declaring `answers` to get past the 0xdf prompt does not buy you 229.** Measured on
`3248 ... CLAIM` with `answers: [1]` added to its `direct_attack` step, one key and nothing else changed: the declared
answer is consumed by the direct-attack confirmation (msg 223/type=1), and the battle prompt that follows opens with no
declared answer of its own and is charged
`!! ANSWER SPENT ON ANOTHER WINDOW ... this window (dlg:msg=229/type=3) has no declared answer of its own, and a declared
answer landed on dlg:msg=223/type=1 instead`. **The string to grep for is `ANSWER SPENT ON ANOTHER WINDOW` - it does not
contain the words "wrong window"**, which is why the counter reads `wrong_window=1` in the census while the per-cell line
says something else entirely; a reader who greps the counter's name finds nothing and concludes the line was never
printed. The charge is correct and by name (`_accuse_pending` vs `_credit_log` signature matching): the credit names 223,
the accusation names 229, and they do not match.

**And the closure, which is the cleanest result of that night:** the shipped `3248` cells, which declare nothing, read
`declared_any_key=0 credited_any_key=1 wrong_window=1` before the `answers`-credit guard and `0/0` after it, with both
cells REFUSED R-AA either way. **Neither state is a green** - one was an invented credit, the other an honest refusal -
so a reader who sees `0/0` and thinks "fixed" has the wrong reading, and the cell still needs a shape that can own the
window it means to measure.

**The rule the table states:** choose the act kind by which code path can reach the window, then choose the key that
path reads. `dlg_ans` and `ui_ans` are read by exactly one op (`attack`) and only behind `dcurph == 3`; `list_ans` is
read for every op through the common `list_open` block; `answers` and `list_picks` are read by the pre-scan and the
pump. A step declaring a key its op does not read is the same defect as an unknown key: nothing consumes it, and the
only trace is the refusal.

## Four undiagnosed reds, and the rule they taught (2026-12-12)

The known-reds list above says "a red NOT on this list is undiagnosed". These four were not on it and had been red on
every tree measured: `hero11_3248_anki_direct` CLAIM and CONTROL, and `hero11_3797_no_battle_damage` CLAIM and CONTROL.
Same fixture pair, same pack, 115s cap, ~30s wall each: **63aedbf4** (harness `e668bc48` / 19,129 lines),
**0776bf5f** (`d11245ae` / 19,142) and **b271d929** (`fef91f2f` / 19,181) all read **4 RED, four
`ANSWERS CREDIT WITH NO WINDOW`, `judged_passed=0 judged_rejected=2`**. So the red is older than patch 6, older than the
pre-flight work and older than any credit change; it is that pair's steady state, not a regression from any of them.
The warning names the cause: all four declare `bp_ans` on an `attack` step whose board never opens a battle-phase window
(`windows=0`), so the declaration is vacuous and the claim rests on a battle the cell never drove. 3248's repair was to
drop the `bp_ans` declaration; 3797 needs its own.

**The rule this pair teaches, and it is the sharpest thing in the diagnosis: A CONTROL THAT SHARES ITS CLAIM'S FAILURE
IS NOT CONTROLLING ANYTHING.** 3797's control prints the same warning as its claim, on the same window count, so the
pair cannot separate the card's behaviour from the fixture's own defect - a control is only a control when it can fail
in a way the claim does not. The same shape appeared on `sp2_b12`, where the `answers=[0]` and `answers=[1]` variants
both read GREEN through `WINDOW ANSWERED AT CELL END` on a tree with no answer-tail code at all: the greens were the
pump's, not the tail's, and only a baseline on the earlier tree showed it.

## Five instrument traps measured on the Extra Deck mark, and the rules they leave (2026-12-14)

Each of these cost hours and each reads as a card finding if it is not written down. They were found building a shot op
that saves the board's own frame from the cell that measured the state, and a green mark drawn on the Extra Deck pile.

**1. `RenderingServer.force_draw()` DOES NOT DRAW A SUBVIEWPORT.** A frame read straight after it is the clear colour or
an unrendered buffer, whatever the board holds. Measured on a 64x64 SubViewport holding one red ColorRect:
`get_image()` after `force_draw(false)` returned `(0.298, 0.298, 0.298)`, after `force_draw(true)` the same, and after
one awaited `RenderingServer.frame_post_draw` it returned `(1, 0, 0)`. A capture therefore has to `await
RenderingServer.frame_post_draw` before reading, which makes the capturing function a coroutine - and every caller up
the chain has to await it, or the frame is taken at a different moment than the step.

**2. A CENTRED `Sprite2D`'s `get_rect()` STARTS AT `-size/2`.** A crop that takes only `get_rect().size` and pairs it with
`global_position` sits half a sprite off and photographs the neighbour. That is what made a pile crop show a card back
over an EMPTY Extra Deck: the window was 25x36 pixels off and had the deck pile in it. Take the rect's position too:
`Rect2(global_position + rect.position, rect.size)`.

**3. A CAPTURE OP MUST CARRY ITS OWN PRECONDITION, AND SAY SO WHEN IT IS UNMET.** The shot op counts the green sprites on
the board and prints `mark_sprites=N`, then says out loud that the frame proves nothing when N is 0 and names the art
file to check. Same rule as a gate-only cell one level up: an instrument that cannot say whether it measured anything is
not evidence. A blank or single-colour frame must never be read as "the feature is not there".

**4. `_redraw(true)` IS THE LIGHT PATH** (`replay_viewer.gd:1166`, `if light: return` before the board is rebuilt), so a
board child count of zero after `_redraw(true)` is the design, not a defect. Use `_redraw()` when a frame is wanted.

**5. A CELL WHOSE ANSWER IS CONSUMED AT CELL END IS GREEN FOR A REASON THAT IS NOT THE CARD.** `WINDOW ANSWERED AT CELL
END` means the pump applied the answer after the act finished, so the act itself never saw it - the same shape as a
gate-only cell. Two causes, both seen: the act idles without pumping (the `prot` act now pumps a declared answer inside
itself), and the declaration is in a key the op does not read (`answers` on an `attack` step, where the op reads
`dlg_ans`/`win_kinds`, and where `auto_answer` also has to be -1 or the port answers the optional question itself).

## `answers` is ordered by WINDOW, so it can never carry a row window's Yes (2026-12-14)

A pick list (`choose_zone_then` / `ask_pick` with `declare_mode: list`) is a Yes/No dialog whose `declare_holder`
carries the row. The engine reads two things from it: `holder[0]`, the candidate, and the answer that accepts it. The
row has a key (`list_picks`); the Yes is implicit in the row, and a cell that wants to say it declares `pick_yes`
(default 1).

It must NOT be declared through `answers`. `answers` is one ordered array spent window by window, and the row window
is not a window the cell counted: measured on `hero3154_woodsman_location.json`, which declares `answers: [1, 0]` for
two "Activate the effect ...?" prompts beside `list_picks: [1]`. A harness that took the next `answers` entry for the
row window's Yes spent the `0` meant for the second prompt, declined the pick, reopened the dialog ten times and turned
a GREEN cell RED. The array belongs to the prompts; the pick's Yes belongs to the pick.

The general rule this is an instance of: a declaration key is spent by the WINDOW that reads it, in the order the cell
wrote it, and a key borrowed for a different window steals the entry that window needed. When a window needs a value
that no key carries, add a key with a default; do not borrow one.

## THE DISCARD-COST CELL RULE, AND WHERE THE PICK KEY ACTUALLY LIVES (ported 2026-12-14)

The peer lane's single most valuable rule, ported with one correction that our own code forced. Read the correction
before you copy the rule: the peer's version, applied here unchanged, would produce a cell that looks like it declared
its cost and did not.

**The rule.** A cost window is measured only when three things are true together:

1. **The answer is DECLARED.** The cell names the card it pays with. An undeclared cost window is not a measurement:
   the pump prints `PUMP GAP ... type-8 discard window opened with no discard_pick declared; the engine picks the card,
   not the cell` and the engine's own slot 0 becomes the choice the cell reports.
2. **The key sits where the pump READS it.** `discard_pick` is read at CELL level, then ACT level (`duel_harness.gd:5777`,
   `sc.get("discard_pick", _dp_act.get("discard_pick", 0))`) and it **names the card by ID, not by slot** (`:14218-14242`).
   The peer's rule says the pick key goes on the STEP. In this harness it does not: a step-level `discard_pick` earns
   the step "declared" credit at `:13142` (so it suppresses the implicit `auto_answer`) and the pump still uses the
   cell/act value, whose default 0 means undeclared. Measured 2026-12-14: `discard_pick: 40` at act level printed
   `TYPE8 discard p0: card 40 at hand slot 0 of [40, 2521, ...]` - the declaration chose the card. `pick_yes` is the
   same shape with a different fallback: act level, then cell level, default 1 (`:17051`).
3. **The cell runs under xvfb, not headless.** See "Prompts need a display (xvfb), not headless" above: a headless
   refusal is an invocation, not a verdict.

**The pair.** One arm pays the cost and one arm must show the cost NOT paid, and the paid arm asserts the cost in three
places, not one: the card left the hand, it is where a payment goes (the GY), and the effect landed. An arm that
asserts only the effect cannot tell a card that paid from a card that skipped its cost. The peer's worked example is
card 1067 with exactly that pair; 1421 Return of the Doomed is our version of the same board.

**Two things measured here that the rule has to survive, both from `peer_discard_cost_pair.json` (2026-12-14, not
landed: the arms below did not reach a verdict, so the file is an artifact and not coverage).**

- **A hand cannot be made unable to pay.** The unpaid arm's premise - no monster in hand, so the cost cannot be paid -
  is not constructible: the harness fills the hand to five with fillers, and the log for that arm reads
  `TYPE8 discard p0: card 2522 at hand slot 0 of [2522, 2521, 2522, 2521, 2522]`. The window opened, the engine picked a
  filler, and the arm measured the filler policy instead of the card. An unpaid arm has to make the cost unpayable some
  other way, or it is not an unpaid arm.
- **A declared answer that no window reads is a REFUSAL, not a pass.** The paid arm declared `answers: [1]` (scenario
  level) beside its `discard_pick` and was refused `R-AA`: `declared answers=1, consumed dlg=0 list=0 ... the dlg window
  (dlg:msg=235/type=8) was answered by the ENGINE`. The type-8 discard window is answered by `discard_pick`; a separate
  `answers` entry for it is a declaration nothing consumes, and the cell loses its verdict for the privilege.


## THE VERDICT VOCABULARY, AND WHICH OF OUR FIELDS EACH WORD IS (2026-12-14)

Ported from the peer lane, whose five words are tighter than the prose this README has been using. The words are the
ones to use in a report; the field names are what to read in the trailer, so nobody has to invent a sixth.

| word | what it means | our field |
| --- | --- | --- |
| **PASS** | the cell ran, its assertions held, AND a control or second arm could have shown the opposite | `judged_passed` (with `role_control` / `controls_broken` saying whether the control was there and held) |
| **RECORDED** | a note, not a measurement: the cell ran and wrote down what happened, with nothing that could fail | `record` / `record_red` |
| **NOT-APPLICABLE** | the card's own text puts the clause out of reach, and the text is the reason | `not_judgeable`; put the card text in the cell's `note` |
| **BLOCKED** | an instrument wall: the route, the window or the pack cannot answer the question | `refused` (R-AA, R-DU) - never a card finding |
| **UNMEASURED** | not measured, or withdrawn | `unmeasured` / `not_run` |

Three sentences that come with the vocabulary and are worth keeping word for word:

- **The absence of PASS is not a defect.** A card with no cell is unmeasured, not broken.
- **A PASS covers only its row's claim.** The effect landing does not mean the cost was paid, or the target chosen
  correctly, unless the row asserts that.
- **RECORDED is not a measurement**, however green the line looks.
- **A RECORD cell that reads a helper, says so, and names the cell that makes the claim at gate level is an index
  entry, not a hole.** The line: a cell that reads a helper and calls itself a pass is a false green; a cell that
  reads a helper, says so and points at its successor is a label. Do not count the second kind as a gap, and do not
  leave the first kind in the corpus (measured on the three `dark_sanctuary.json` cells that read
  `CustomCardEffects.can_attack_target` and name their `ds_gate_attack.json` successors, 2026-12-16).

Where our vocabulary differs: our "RED" is not one of the five. A red is a `judged_rejected` cell, and it is evidence
only when the cell declared what it measured and a control or a twin was there to fail differently - the tell table
above is how to read one. Nothing in the peer's five words replaces the seven rules a green is judged by; the words say
what a verdict IS, the rules say when it counts.

## A CARD THAT "DOES NOT PAY ITS COST" UNDER THE AUTO PATH IS A STATEMENT ABOUT auto_answer, NOT ABOUT THE CARD (2026-12-15)

When `auto_answer` answers the port's own windows, a summon can complete with `paid=false` and read as a working card.
`zz_bls_cost_probe.gd` is the witness: on ONE board, ARM B (`auto_answer=0`) lands Black Luster Soldier 363 with BOTH
Level-4 Tributes still in hand and `stars` still 8 - "CONTROL port paid=false summoned=true (a summon with paid=false is
the free ritual)" - while ARM A, the same board through the clicks a player makes, pays 2 of 2 and takes stars 8 -> 0.
This is the same family as the eleven refusals closed this afternoon: an instrument measuring its own default and
reporting it as the card's behaviour. The run and its numbers are in `bls_cost_probe_run.log` beside this file.

AND A SHAPE LIMIT THAT LOOKS LIKE A CARD FINDING AND IS NOT: a cell cannot address dialog 2 when dialog 1 is a click
window with no options. The ritual's cost window is type=9 msg=207 with `buttons=0` - its only exit is a click on a board
card - so the pump answers msg 207 with 0, the window re-opens, and the cell is refused R-UW with both answers
unconsumed. That is why the `[0, x]` shape never reached dialog 2; see `bls_harness_answers_run.log`.

## LIMITATION: the damage window holds ONE question per battle (2026-12-13)

`damage_window_ask` returns false as soon as `w["asked"]` is set (`custom_duel_ops.gd:887`), so a battle carries exactly one
damage-window question and the first asker takes it. Any card that needs to ask second in the same battle is silently dropped -
including 2660, which has used the window for days (pre-existing). It is a limitation of the window, not a defect of a card, and
the moment a reader assumes the window queues they write a card that cannot fire. See trap-register entry 64.

## LIMITATION: credit-to-window attribution needs ONE CELL PER INVOCATION (2026-12-13)

The ANSWERS trailer names the window each answer was spent on, and that attribution changes when several fixtures run in
one process: `hero_predicate_arms.json` `HP-1C` credits its own windows when run alone (two drivers) and the engine's
dialogs `msg=94`/`msg=247` when run after another fixture on the same driver. The mechanism is unexplained and only
observed. Any claim about which window an answer landed on must come from one cell per invocation; a grouped run is not
quotable for it. See trap-register entry 70.

## FOUR SENTENCES THE INSTRUMENT USED TO PRINT, AND WHAT EACH SHOULD HAVE SAID (2026-12-15)

Each one named a party or a fact that the code below it never checked - a key table that was incomplete, a key nobody
read, a pick list that was read, a port that was never consulted. Three printed a false sentence and one printed nothing.
The wrong form is recorded because it is what reached the reader, and a reader who quotes the old sentence has to be
able to find it contradicted here.

- **PF13 key table (1a5054a4).** WRONG: "STEP KEY NOT READ BY OP 'hand_activate': dlg_ans, list_ans, ui_ans, max_reenter -
  this op never reads them". RIGHT: the op reads all four through its smulti loop; the per-op row was missing them.
  486 steps across 192 files printed the false sentence.
- **The never-consulted key (e76da9e0).** It printed NOTHING, which is the defect: the corpus wrote
  `allow_static_expect` and the tool's table said it was unread, so a cell could believe it had opted out of a static
  check it had never opted out of. RIGHT: it refuses and names the key.
- **Picks (dbd4d5f4).** WRONG: "STEP KEY NOT READ BY OP 'hand_activate' ... picks - this op never reads it". RIGHT:
  `hand_activate` reaches the shared pick loop at the end of the st_native frame loop; the row omitted the key. 213
  steps carry the key, 209 non-empty.
- **R-AC (97c1f097).** WRONG: "its run opened N question(s) that the PORT answered itself ... the cell measured the
  port's choice, not a player's". RIGHT: "its run had N question(s) ANSWERED BY THE HARNESS ITSELF - windows this cell
  declared no answer against ... the cell measured answers it never declared". The port holds no reference to
  `_dlg_seen` and never could.

Every `_answer` call site, classified with its line, is in `answer_census_2cd076f.md` beside this file: 14 drive, 41
answer, and none of the 14 is a bare `true`, so each still becomes an ANSWER the moment a cell declares the key.

## FOUR VERDICT-WORD RULES FROM THE 2026-12-15 SWEEP (each one measured, none inferred)

- **A key written to opt out of a check is only an opt-out if the check runs. When the act never reaches the check,
  the key is a note to nobody.** Three instances in one afternoon: `erda_cells.json` ERA-A-CONTROL (R-KEY, the key
  consulted by nothing), the RETIRED `exodia_2622_lock.json` twice (the act refused at can_activate, so no window
  opened and the
  static key was never reached), and `probe_horus_lv6_skilldrain.json` against `p1.field.0`, `p0.field.0` and
  `p0.grave.has:1027`. In all four the cell LOOKS like it opted out of a static-expect check. None of them did,
  because the act was refused before the check was due. Read the refusal first, then the key.
- **A card that reads dead through one probe is not a dead card until the probe reaches the reader the engine uses.**
  The retired `exodia_2622_lock.json` recorded 2622's lock as "engine mask 0x18 but custom gate false with both flags
  clear", and that reading was a probe on an UNHANDLED card. The pair that replaced it, `zz_obliterate_2622_lock.json`,
  measures the same lock on 4011 - a handled card - and finds it real, enforced, and read on the path the live menu
  actually asks. So the lock was never dead; the probe was aimed at a card the custom layer never sees. Read the
  handler table before you read a mask: an unhandled card answers every gate with a default, and a default is not a
  measurement.
- **A budget that keeps being raised has stopped being a signal.** When a file still comes back `rc=124` at a larger
  per-file budget, the file does more work than one call should. Split it by cell. Two files in this sweep printed
  zero cells at 80 s and four cells each with a FILE END at 110 s, which is the same rule seen from the other side:
  the exit code was the only thing that said the first run had measured nothing.
- **A table that shortens cell names keeps the role suffix and drops the prose.** The prose a reader can reconstruct
  from the file; the suffix (`[MUTANT ...]`, `CONTROL`, `WITNESS TWIN`) is what decides whether a RED is a failure or
  a control doing its job.
- **A cell named as a mutant WITHOUT `expect_fail` has its polarity inverted.** Measured on one board, both ways,
  same harness (`5d54d77b`), two cells: `answers:[0]` + `expect_fail:true` printed
  `!! expected (CONTROL, must fail) p0.atk.0 == 3500.0, got 1000` and the cell verdict GREEN `control-ok`;
  `answers:[1]` + `expect_fail:true` printed `CONTROL BROKEN (a control that PASSES proves nothing)`. Drop the
  `expect_fail` and the two readings swap their words: a caught mutation prints RED like a card defect, and an
  escaped mutation prints GREEN like a pass. The harness already has the right word for each; a mutant that does not
  declare `expect_fail` opts out of both. Census 2026-12-15: 104 cells carry `MUTANT` in the name, 95 declare
  `expect_fail`, 9 do not.

Two limits that come with the fourth rule, both printed by the harness itself: a must-fail control stops at its first
failing check, so it witnesses only the first claim it falsifies (`COVERAGE CONTROL STOPPED EARLY ... reached 2 of its
3 declared claim(s)`), and a cell NAMED as a mutant whose mutation does not touch its own claim passes under both
answers, so its name claims a test the cell does not perform.


A CELL NAME CUT AT N CHARACTERS CAN EAT THE VERDICT. The verdict word is printed AFTER the cell's name, so truncating
a line to fit a table can turn a REFUSED into a GREEN in the reader's hands - measured on 2026-12-15, where three of
six apparent greens were refusals. Parse the line and print the verdict as its own field; never truncate a whole line.

## A NAME MUST NOT PROMISE A TEST THE CELL DOES NOT PERFORM (2026-12-15)

`zz_obliterate_2622_lock`'s sibling in `zz_lane_hn_mutant.json`, "3227 Honest Neos CONTROL ... [MUTANT answers=0]", is
NAMED as a mutant and is not one. Its mutation is the answer flip, and its claim is `p0.grave.has:3227 == false`,
which the answer does not touch: the cell passes under `answers:[0]` and under `answers:[1]`, so the flip it is named
after cannot change its verdict. That is not inverted polarity and it is not a weak claim. It is A NAME ASSERTING
COVERAGE THAT DOES NOT EXIST, which is the same defect as a census row pointing at the wrong line.

Why it matters more than a mislabel: a name is what a reader greps for and what a report quotes. No counter in this
harness compares a cell's name to its claim, so a cell that is named as a mutant and measures something the mutation
does not reach is invisible in every number, including a mutant census. The two shapes to check when you write one:
does the mutation touch a key the cell actually asserts, and does the cell go to the OTHER verdict when the mutation
is removed. If the second answer is no, the name is claiming a test the cell does not perform.

mfd_book_core (zz_lane_mfd_mutant.json, scenario 0) declares FOUR claims (p1.field.0, p1.field.1, p0.field.0,
p0.field.1) and its expect_fail witnesses ONE of them, the first one the mutation falsifies. Its four declared claims
are not four witnesses, and a report that says mfd_book_core is witnessed is true only of that one key.

## A CELL THAT DRIVES AN ATTACK AND ASSERTS THE OPPONENT'S LP UNCHANGED IS ASSERTING THE ATTACK DID NOT HAPPEN (2026-12-15)

`lane_deadcards_nocell_nine.json` scenario 2 (726 / 727 / 728 Toons, one cell) declares `"expect": {"p1.lp": 8000}`
and its steps are `next_turn`, `next_turn`, `direct_attack p=0`. The direct attack landed and the cell went RED on
`expected p1.lp == 8000.0, got 5800`. Two things are wrong in that one line and only the first is an instrument note:
`direct_attack` has no row in the per-op key table, so its keys are unchecked (see the unread-key scan), and the
cell's own claim is written as if the attack must not happen.

The clause the cell quotes is the Toon payment (500 LP to declare an attack), and that payment lands on the ATTACKING
player's LP, so this is a hypothesis to test rather than a conclusion: the claim key may be aimed at the wrong player.
Either way it must not be left as a red that reads like a card failure. A cell that means "the attack is refused" says
so with `expect_can` or `expect_refused`; a cell that means "the attack costs 500" asserts `p0.lp`.

## A MASK CENSUS WITHOUT THE BOARD MEASURES THE SWEEP (2026-12-15)

`menu_sweep` prints `f570450`'s hand-action mask for a list of ids: bit 0x10 is SET and bit 0x8 is ACTIVATE. It looks
like the instrument that could answer "how many of the 122 card ids used by `hand_activate` steps cannot be activated
from the hand" in one run. It cannot, and the proof is one card measured twice:

| board | Dark Hole 335 | ids at 0x18 | ids at 0x10 | NOT_IN_DECK |
| --- | --- | --- | --- | --- |
| empty field | **0x10, no activate bit** | 12 | 6 | 5 |
| one monster on each field | **0x18, activate bit set** | 13 | 4 | 6 |

Same harness (`cecd5a8f`), same 23-id list, same fixture shape, 19 s each, the only difference the `field` key. So
`f551c40` is answering "is there a legal activation on THIS board", and a boardless sweep answers a question no cell
asks. **Any mask-based census of activatability is impossible without the board.** A number produced by sweeping cards
alone measures the sweep's board, not the cards: the same shape as a green that tests nothing, one level up, a census
that cannot see the state it is asking about. The cause split for those cells comes from the per-cell runs, where each
cell's own board is the state.

A real turn start does NOT fix it: `menu_sweep` was patched to bump the turn counter, make the sweeping player the turn
player and issue command 0x01 (the same three writes `next_turn` makes), the print fired, and 335 still read 0x10. The
phase was not what 335 was missing. That patch was reverted rather than committed.

Two fixture facts a sweep needs, both learned by having the cells rejected first: `menu_sweep` cells must declare
`record_only: true` (with no claim and no marker they are FIXTURE REJECTED, "declares no claim in any counted form"),
and the cards must arrive through `deck_only`, because there is no plain `deck` key - a `deck` list is silently not a
deck, and every id then prints `NOT_IN_DECK`.

## DO NOT RUN gen_step_op_keys.py AND COMMIT ITS OUTPUT (2026-12-15)

DO NOT RUN IT AND COMMIT ITS OUTPUT YET: it emits a table, and a table is trusted only after it is verified identical to
the committed one. The record below - twelve false grants, `want` on 8 rows and `card` on 4 - is why. What is in THIS
tree cannot emit, and the reason is not the tool: the file here is a 223-line PREFIX of a 228-line file, because the
patch's hunk spans the first 223 post-image lines and the file's last five were unchanged, so they sit outside the hunk.
The five missing lines are the pre-image's own unchanged tail - `out.append("}")`, `print("\n".join(out))`, `else:`, and
the two-line else branch under it - and appending them reproduces the lane's generator at 2aed036 byte for byte (228
lines, md5 119885f0). Do not repair it here by hand: the lane that owns the file replaces it, and the replacement is
verified identical to the committed table before this warning changes. When it changes, name the commit that made the
tool safe to run.

The committed `gen_step_op_keys.py` does NOT reproduce the committed `STEP_OP_KEYS`. Run against the current
`duel_harness.gd` it emits 8 differing rows, every one of them ADDING keys: `want` to 8 rows and `card` to 4. The
cause is its hardcoded shared-tail line range (14112..14462), which after one harness commit now captures `expect_fd`'s
branch, so every op that falls through is handed keys it never reads. A tool that produces a wrong table silently is
worse than no tool, and this one is in the tree with a plausible name.

So: do not regenerate the table and commit the result until the rewrite lands. The rewrite replaces all three of its
hand-kept facts with discoveries - the step-op variables (assigned from the step's `"op"` key, which is what separates
a dispatch from any other comparison), each chain's shared tail (from the last branch's end to the loop's end), and a
hard refusal to emit when either discovery comes back empty. Its acceptance is NOT byte-identity with the table above,
because the table itself carries rows this bug produced: each differing row is resolved by reading the branch, and the
row that loses is corrected.

Two things the rewrite has already established about the table as committed, both by reading the branch:
- `destroy` and `send_gy` list `ctx`, `expect_can`, `loc`, `mask_has`, `mask_not` and `turn`. Their branch reads `z`
  and `frames` and nothing else; the six keys belong to the `st_menu` block BELOW them, which the old branch parser
  swallowed because that block is guarded by `if str(stp.get("op", "activate")) == "st_menu":` - a comparison on an
  EXPRESSION, which is not a dispatch variable and so was not treated as a branch boundary.
- `resolve` IS a step op, and an earlier version of this paragraph called it a phantom. The arm is
  `if s_op == "resolve":` at :14833, and `s_op` is assigned at :14818 as `str(stp.get("op", "activate"))` - the step's
  own key - so it is a dispatch like any other; it calls `CustomCardEffects.resolve_chain_link` without the
  `can_activate` gate, which is the thing it exists to measure. The phantom claim came from reading the `cdo ==
  "resolve"` site at :8436 and stopping there, where `cdo` really does come from `stp["do"]`; one site is not a search.
  What stands is the other half: no fixture uses `op: "resolve"`, so its row has no witness. `banish`, `setlang` and
  `cname` are a different finding and unchanged - none of the three has a dispatch arm on any variable.

## BEFORE YOU DECLARE AN ANSWER, ESTABLISH THAT THE ACT OPENS A WINDOW (2026-12-15)

A declared answer is spent by a WINDOW. If the act opens none, the declaration reaches nothing and the cell is refused -
R-UA "the cell declares N answer(s) and 0 pick(s) and opened NO window at all (windows=0)", or R-DU "the declared answer
was never used". Both are REFUSALS, so the cell produces no verdict and the work looks finished while measuring nothing.
That is now the most common way a new cell dies, so establish the window BEFORE you write the declaration:

1. WHICH WINDOW. Name the window the act is supposed to open (a declare picker, a list window, a dialog, the engine's own
   prompt) and the point in the act where it opens.
2. HOW YOU KNOW IT OPENS. Run the cell ONCE with no `answers`/`list_picks`/`pick_yes` declared and read the log for the
   window's own lines - `LIVE_CHOICE`, `DECLARE pick`, `PROMPT`, or the `AUTO-ANSWERED` line that says the ENGINE
   answered. If the log shows no window at all, the act does not open one and no declaration can be consumed.
3. WHAT TO DO WHEN IT OPENS NONE. Two honest answers, and picking the wrong one is how a cell lies:
   - the act shape is wrong for the card, so change the act to the one that reaches the window; or
   - the claim IS that nothing is offered, so drop the declaration and write a NON-OFFER claim instead: a step-level
     `expect_refused` (+ `expect_activate_bit` where the hand mask is the gate), a top-level `expect` that is true on the
     board and false if the gate breaks, and `non_offer_control` naming an OFFERED control that runs first.
     WARNING, MEASURED 2026-12-15 ON THIS TIP: `non_offer_control` IS NOT IMPLEMENTED. The key does not appear in
     duel_harness.gd at 50e15266 and is not in KNOWN_KEYS (:585), so a cell that puts it at TOP LEVEL is charged
     `!! UNKNOWN SCENARIO KEY` (:3950-3956) for following this rule, and one that buries it in `act`/step is caught
     there too: it prints `!! UNKNOWN ACT KEY` / `!! UNKNOWN STEP KEY` and raises the same kind of guard, so the cell
     is charged at BOTH levels (measured 2026-12-16). Until the key lands, name the offered control in the cell's own
     `note` and let a reader check it. The worked example below was measured on a tree that read the key; it does not
     reproduce here.
   Do NOT add `allow_static_expect` to a cell with no top-level expect: it refuses by construction, because the no-delta
   block needs a non-empty expect to run at all.

WORKED EXAMPLE, measured: the god stand-in spellcaster claim declared `answers: [1]` for a fusion prompt. The log shows
that prompt NEVER OPENS, because the activation is refused at the engine's hand-legality mask first (Polymerization 1003
reads mask 0x10, the activate bit 0x8 is absent), so the cell was refused R-UA with windows=0 - and the declaration was
describing the event the cell asserts does not happen. Dropping it and writing the non-offer claim (top-level
`p0.hand.has:1003`, `expect_refused`, `expect_activate_bit: false`, the offered control named in its note) turned
it GREEN with a witness line. The same file's mutant, which still declares an answer for that prompt, is still REFUSED.
The lesson is one line: AN ANSWER DECLARED FOR A WINDOW THAT CANNOT OPEN IS NOT A SMALL MISTAKE, IT IS THE CELL ASKING TO
BE REFUSED.


## A FACT THAT GOES STALE IN PLACE: tables and arms that were right when they were written (2026-12-16)

Two defects found in one afternoon, in two different shapes, and they are the same defect: a statement that was true
of the tree it was written against, kept as if it were true of the tree it sits in. Neither one ever fails. Nothing
crashes, no cell goes red, no log line changes - the clause simply offers nothing, or the arm simply does nothing, and
every cell written about it reads as a refusal or as a pass on an empty board.

**Shape one: a table filled from a pack scan.** `custom_effects_monsters_2.gd`'s `YUBEL_MENTIONING_ST` decides which
Spell/Traps 3232 Spirit of Yubel may offer. It was empty, and the comment above it said so with a measurement:
"MEASURED 2026-12-07: all 816 rows of assets/cards/extra_cards.json were searched and NO Spell or Trap prints it".
That was true of an 816-row pack. The pack is 942 rows, and four Spell/Traps print "Yubel" (3937 Nightmare Pain,
3940 Eternal Favorite, 3941 Nightmare Throne, 3953 Mature Chronicle). The clause had been dead for nine days.

**Shape two: an arm disabled by a premise.** `custom_effects_monsters_1.gd`'s 2563 Neos Kluger arm summoned a fake
2500/2000 token as a stand-in for "Neos Wiseman", and f3bf6cac (2026-11-28) retired it to `pass` with the comment
"(that card is not in the game: nothing to summon)". 3296 Neos Wiseman then arrived in 6896b2ae with its own code.
The premise expired; the `pass` did not.

**The rules that come out of them.**

1. A table filled from a pack scan carries, beside it, the scan's DATE, the pack's ROW COUNT at that scan, and the
   line that re-runs the scan. A date and a count tell a reader the number is old; they do not tell them how to
   refresh it. Something a reader can paste is the point, e.g.
   `python3 -c "import json,re;d=json.load(open('assets/cards/extra_cards.json'));print(len(d),[r['internal_id'] for r in d if str(r.get('category'))in('spell','trap') and re.search(r'\bYubel\b',(r.get('descriptions')or{}).get('eng','') or '')])"`
2. An arm disabled because something did not exist carries the DATE it was disabled and the NAME of what it waits for,
   so that whoever adds the card can find it by grepping the card's name rather than by remembering a lane.
3. When a stand-in is retired, the retirement leaves no call site behind: a `spawn_token` sweep cannot find a stand-in
   that became `pass`, only a `pass` arm and its comment. The instrument for that shape is a grep for the disabling
   premise ("not in the game", "nothing to summon", "does not exist", "no such card"), and the instrument for the
   table shape is a grep for empty or placeholder literals. Neither finds the other, and a retired stand-in is
   invisible to both - so a sweep that reports only what it found is not reporting its own coverage.

4. A COUNT TELLS YOU WHERE TO LOOK, NOT WHAT YOU ARE LOOKING AT. 492 cells name a base-id Spell in an activating
   step and none of them calls `_activate_spell_to_gy`; the reading drawn from that - "so no cell can judge a base
   Spell" - was false, because that helper is not the hand-activation placement path: the port/engine owns placement
   on that route, and the harness only reads the pile afterwards. Two cells in `base_spell_place.json` then put an
   equip Spell in the S/T zone and a Normal Spell in the GY with the engine doing the placing, and both go RED when
   pointed at the wrong pile. The number was right and the conclusion was wrong, because the count came from the
   instrument looking at itself. When a count is the whole argument, run one cell against it before you believe it.

Two instances in one afternoon is the argument: this is not an exotic mistake, it is what happens to any fact that is
written down once and never re-checked. When you fill such a table or clear such a premise, date the change and say
what would have to happen for it to go stale again.

## An accepted key with one read site: `frames_after` (2026-12-16)

`frames_after` is accepted by `STEP_KEYS_READ` (`duel_harness.gd:498`), so nothing flags a fixture that declares it,
and it is READ at exactly one site: `native_flip_summon`'s DESCRIPTOR route (`:8558-8564`). On the default `ui` route,
the route the player takes, it is silently ignored - so a cell can declare it and believe it did something. Zero of
the 74 fixtures that use `native_flip_summon` declare it at all.

MEASURED 2026-12-16 on 3059 Iron Blacksmith Kotetsu (one pick declared, the board from `bf_3059_3065_flip`),
descriptor route, `frames_after` 1, 4 and 16: the handler call leaves `queued=1` immediately after it; after the
act's own idle plus ONE frame, `queued=0`; 4 frames and 16 frames print the same `queued=0`. One frame is enough and
anything above it buys nothing but runtime.

The same sweep shows what the key cannot do. On the descriptor route the position byte `+6` reads `0x3` before and
after at every value of `frames_after`, while on the `ui` route the same board moves `+6` `0x3 -> 0x2` and `+7`
`0x10 -> 0x12`. A cell that declares `frames_after` hoping to see the card come up is buying frames on a route where
it never comes up.

The rule for a cell author: declare `frames_after` only on the descriptor route, declare the number you measured on
the board you measured it on, and never use it to make a face-up happen - if the face-up is the claim, the route is
`ui`, and there the key does not exist.

## The guard rule's own proof lives in `probe_guard_decl.json` (2026-12-16)

Three cells, one key different between them: GUARD A (no `expect_guards`, the guard fires, must be RED), GUARD B (the same act with `expect_guards: 1`, the guard is absorbed, GREEN), GUARD C (`expect_guards: 1` on a board where no guard fires, must be RED for the unused allowance). A and C carry `role: "control"` and read `CONTROL (goes RED as designed: ...)`; they are the rule's own falsification, so ANY future change to the guard rule has to keep them able to fail.

`role: "control"` and NOT `expect_fail` on those two: `expect_fail` means a false EXPECT, and a cell whose expect holds while a guard charges it reads `CONTROL BROKEN - a control that PASSES proves nothing` (measured on both, 2026-12-16). The designed red here is a guard charge, and `role: "control"` alone buckets a red control correctly while its `!!` failure lines still print. Every run's CENSUS carries `role_control=` and `role_control_broken=`, so the count of marked controls is visible and a climb is not silent.

## The gate's own acceptance tests: `gate_falsify.sh` with `gate_stub_engine.sh`

    bash tests/duel_harness/gate_falsify.sh            # against the shipped corpus_gate.sh

The gate's rules are rules about what a LOG means, so they can be tested by feeding it logs. A synthetic `run.log` proves the resume semantics in seconds, where a real corpus pass takes hours and cannot be aimed at one rule. Measured 2026-12-16: three of the gate's own defects were each reproduced here in under a minute, against the shipped file, before any fix was written - a PF21 warning vanishing on resume (`pf21=0` and GREEN), a RED exit whose red list printed nothing, and a cut path reported as `cuts=1` RED instead of a distinct INCOMPLETE.

**THE STUB ENGINE PRINTS CANNED BATCHES AND NEVER RUNS A DUEL.** That is the point of it and it is also its limit: a green from this script says the gate read the log correctly. It says nothing about the corpus, the cards or the harness. Do not read one as the other.

THIRTEEN CASES ARE WIRED, IN THREE GROUPS, AND EVERY ONE RUNS IN ABOUT SEVENTY SECONDS WITH NO ENGINE.

The corpus-phase group (A-E), each run twice - plain, then `--resume` - because the defects live in the boundary between the two invocations: PF21 in batch one with a clean second batch (the run's PF21 must stay nonzero); a cut recovered by the second batch (the path must be FINISHED, not INCOMPLETE); a true RED in batch one with a clean second (the RED cell must be printed AND the exit must be RED); the engine exiting 124 with every path finished (the verdicts decide, not the kill); one path still cut at the end (INCOMPLETE, never GREEN).

The synthetic-log group (F, G, H, K, L) drives `--census-log`, the entry point the corpus-phase cases never touch: a clean one-path log (GREEN, rc 0); two paths with one missing its FILE END (INCOMPLETE, rc 3); the log's path absent from the supplied selection (INCOMPLETE identity, rc 3); a RED in a finished path plus a cut path (rc 1, the red list prints, and `== INCOMPLETE TOO` names the missing path beside it); every path cut with no FILE END anywhere (INCOMPLETE, rc 3 - not the empty-map error). `--census-log` had no case at all until 2026-12-16 and was dead at the RESULT line with an unbound variable while every arm read green.

The selection group (I, J, M) covers what the frozen manifest exists for: a skip in invocation one followed by a resume of a wider list (the skipped path is SKIPPED, the finished path does not run twice, and a path that was never in the run is not adopted); a resume against a different pack (INCOMPLETE identity, rc 3, both identity lines printed); and every selected path skipped (rc 2, "a skip is not a pass and this run measured nothing").

WHAT THIS SUITE IS NOT, YET: it prints each case's rc and lines and leaves the verdict to the reader. It does not assert, so it cannot fail - a case can regress and the script still exits 0. Treat a green from it as a reading, not as a check, until the assertions land. And an asserting suite is blind to a defect no case feeds it: assertions do not create coverage, cases do.

A lane that changes the gate runs this first. A lane that weakens one of these cases to make a patch pass has removed the only thing that tests the rule it is changing.

## The frozen manifest: what it refuses, and why a refusal is the feature (2026-12-16)

Every run freezes `run_manifest.txt` at start: the exact selected paths plus `tree`, `tree_rev`, `driver`, `tree_files`,
`pack`, `selection` and `godot`. A `--resume` compares all of them and refuses when any differs, and it NAMES the
component and, for the project's bytes, the changed paths themselves.

**THE IDENTITY COVERS THE BYTES THE RUN EXECUTES, NOT HEAD (2026-12-17).** It used to name `tree_rev=HEAD` and digest
only the driver and the selected fixtures, so the engine a cell actually runs was covered by HEAD alone - and HEAD does
not move when a file is edited in the working tree. Measured on 580d8b7f: invocation one finished its selection, one
uncommitted line went into `game/duel/core/custom_effects_monsters_1.gd`, invocation two resumed with
`identity_changed=0` and 0 paths pending and went GREEN - a result measured against code invocation one never ran. The
run is `godot --path $GAME`, so the whole project is loadable and the coverage is now the whole project: every file
under `game/` digested by content, 1,756 files / 113 MB / 0.25 s measured, beside a corpus pass measured in hours.

**THE COVERAGE IS DERIVED FROM THE TREE, AND ITS EXCLUSIONS ARE PRINTED WITH THEIR REASON.** Two things are not
digested: the fixture corpus (`tests/duel_harness/*.json`, covered by `selection=`, which digests their contents - an
unselected fixture cannot reach the run because the manifest froze the selection) and Godot's `.godot/` import cache
(derived, rebuilt from files that are covered). Every invocation prints both lines with counts the scan produced, so
the statement cannot drift from the coverage. A hand-written list of what is covered would be the same drift risk as a
hand-maintained per-kind key table.

**THE PACK IS DIGESTED BY CONTENT TOO.** `pack` hashed each top-level file's name and size, so an in-place edit that
kept the length passed: measured, one character changed inside the pack's card data between two invocations,
`identity_changed=0`, GREEN. Subdirectories were not hashed at all. Same class, one component over.

**A DIGEST THAT ONLY SAYS "SOMETHING CHANGED" IS NOT A STATEMENT.** With the whole project covered, a refusal that
prints two md5s and no file is unusable, so the gate prints the component that differs and, for `tree_files`, the
edited, added and removed paths. `gate_falsify.sh` R9 pins both halves: the same run resumed with no edit is GREEN, and
the one-line uncommitted edit refuses.

**A RULE THAT ALWAYS FIRES IS NOT A RULE THAT WORKS (R11).** The census entry point added `selection=` to the identity
AFTER its resume check, so the frozen line always carried one field more than the line it was compared against: every
`--census-log --resume` refused, including with nothing edited, and R4's refusal assertion passed with no control
behind it. The check now takes the selection from the manifest's own paths, and R10 pins the control (nothing changed
-> GREEN).

**A MISSING MANIFEST IS NOT A FRESH START - IT IS IDENTITY UNKNOWN.** Delete the manifest and resume, and the gate exits
3 rather than freezing a new one. It used to re-freeze, which meant a resume against a different pack silently went
green over a log carrying file ends from two packs. To begin a new run, drop `--resume`; there is no flag that makes a
resume ignore identity, and that is deliberate.

**ANY CHANGE UNDER A FROZEN RUN REFUSES THE RESUME, INCLUDING YOUR OWN.** Editing a fixture, rebuilding the driver,
swapping the pack, or landing a commit that touches the tree all move one of the five fields, so an existing `$OUT`
stops being resumable and the answer is a fresh run directory. This is the check working on real changes rather than on
synthetic ones, and the first person to hit it should read it as a feature - a run resumed across two trees is two runs
wearing one result line.

**A SKIP IS A SKIPPED, AND IT IS COUNTED.** A path recorded in `skipped.txt` is read back on every later invocation,
never counted finished, and reported as `skipped=N`; `INCOMPLETE = total - finished - skipped`. A partial skip exits 0
with the skip named - that is by design and a case pins it. A run that skipped its WHOLE selection refuses, because a
skip is not a pass.

## Cutting a patch against a moving main: check the changed lines, not the blob id (2026-12-16)

Two lanes cutting against a moving main is normal here, so a patch regularly arrives whose `index` line names a
pre-image this repo does not have. Two very different things look identical from the blob ids alone:

1. a FUZZY APPLY, where the hunks landed somewhere they do not belong; and
2. a BASE THE PATCH WAS NOT CUT ON, where the hunks are exact but the tree moved underneath.

The procedure that tells them apart:

    git apply --check <patch>          # does it apply at all
    git am <patch>                     # then compare what LANDED against what the patch SAYS
    git diff HEAD~1 HEAD -- <file> > /tmp/applied.diff
    # compare the +/- lines of the patch with the +/- lines of the applied commit

A difference in count or content is the signal. Identical changed lines with a different post-image blob means the base
drifted and the hunks are exact; different changed lines means the patch was applied somewhere it does not belong.

**THE RECOVERY PATH, for a patch that has ALREADY been cut wrong and whose lane is gone.** Take the blob the patch was
cut on, apply that patch's own hunks to a scratch copy of it, hash the result and check it equals the pre-image the
header names; then register that blob (`git hash-object -w`) and three-way merge. The hash check is the whole of what
makes this safe - without it you are guessing at a file, and a guess that happens to merge is indistinguishable from a
correct one until something else breaks. It is the last resort, not the landing procedure: a patch that needs it cannot
be applied by anyone who has not repeated the reconstruction, and the next lane to try it will lose the same hour.

AND THE CONSEQUENCE OF SKIPPING THE CHECK IS WORSE THAN A WRONG SHA. A patch cut on the un-drifted base will not merge
onto the drifted one at all: `git cat-file -t <pre-image>` returns "not a valid object name", `git apply --check` fails,
and `git apply --3way` cannot help because three-way needs the pre-image blob. That is the real cost - not a cosmetic
mismatch in a header, but a patch that has to be re-cut. So: fetch, cut from `origin/main`, and say in the patch header
which sha it was cut on.

**AND THE TWO-CLIENT SHAPE DOES NOT COMPLETE THE TURN HANDOVER (2026-12-16, measured).** State 8's handler branches
on a net bit: clear, it rewinds the state by 6 and the walk continues; set, it waits on a handshake this harness never
performs. With that bit cleared on both machines the same fixture walks all four turns and stops by its own rule. So
every cross-machine number produced here sits on a transport that never passes the turn: a MOVE packet crossing the
wire and its receiving byte following it is a real measurement (the position proof is one), but anything that needs the
turn to actually change hands is measuring a shape the real client does not have. Say which of the two a result is.

## Three ways a patch cut goes wrong, all caught by the file list (2026-12-16)

Three near-misses in one evening, each caught by looking at WHICH FILES a patch touches rather than at the patch:

- **`git format-patch origin/main -3` takes the last three commits BY DATE across the range**, so it packaged two of
  main's own gate commits and dropped the first of the lane's - a patch that would have applied cleanly and landed
  somebody else's work. Use an explicit range: `git format-patch <base>..HEAD`.
- **A post-image HASH is not a commit.** Using one as the range base (`git format-patch <blob>..HEAD`) produced 547
  patches, the whole repository history. The range base is a commit; the post-image in a patch header is a blob, and
  they look alike in a report.
- **A patch whose pre-image is not an object in this repo** is a patch cut on a base that was never here (see the
  base-drift section). `git cat-file -t <pre-image>` answers it in one command.

The check in all three cases is the same one line: does the file list match what the patch is supposed to touch.

## A cross-machine cell must FIND its subject before it reads it (2026-12-16)

Three wrong verdicts in one lane, all from a probe reading a place its subject was not:

- an EMPTY ZONE'S POSITION BYTE READS AS ATTACK, so a card that never arrived reads as "attack position, position lost";
- the ft branch MIRRORS the field for B (`fa[p]` / `fb[1-p]`), so B's copy of a card sits on the other player and a
  zone-index read finds nothing;
- a record-only probe that printed nothing could not be told apart from a cell that ran nothing.

The rule: a cross-machine cell FINDS its subject by id across both players' zones before it reads any field of it, and
"the subject is not there" is its own named charge. A probe that answers a question it cannot reach is worse than no
probe, because its answer looks like a measurement.

## What the gate's own selection and naming cannot tell you (2026-12-16)

Two scope limits found by the review pass, both documentation rather than code, both the kind that get quoted as
coverage if nobody writes them down.

**`--changed` IS SELECTION ASSISTANCE, NOT PROOF OF IMPACT COVERAGE.** It maps the ids in a change onto the fixtures
whose text names them, and a shared engine file has no ids at all, so a change to the harness, a fixture or a shared
effect file can be narrowed by an incidental number rather than by actual reach. A run selected by `--changed` says
"these files name something the change touched"; it does not say the change cannot move anything else. When the
selection is short, say so in the same breath as the result.

**A `CHANGED-` PREFIX COLLIDES WITH THE SELECTION STREAM.** `--changed` writes filename rows and `CHANGED-*` status
tags into one stream, so a fixture whose name began `CHANGED-` would be filtered out as a status line, and
`CHANGED-ERROR` would be read as a failure. No fixture in the root inventory starts with that prefix today, so this
is a hazard and not a bug - but a new file named that way would disappear from a selected run without a word.

**DUPLICATE CELL NAMES ARE CHECKED WITHIN A FILE, NOT ACROSS FILES.** The driver keys its buckets by bare cell name,
and at the default batch size 35 of 89 batches contain cross-file duplicate names - 419 name/batch collisions. Those
are declaration collisions, not proven misbuckets: two cells with one name in one batch can still each be counted
once, and no measurement has shown a wrong bucket. What it means for a reader is narrower than it sounds: a cell name
is not an identity across the corpus, so quote a cell by file and name together or the next lane will find a
different cell with the same name.

## Three sentences this lane keeps having to relearn

1. **A COUNT TELLS YOU WHERE TO LOOK, NOT WHAT YOU ARE LOOKING AT** (rule 4 above, and it keeps arriving from new
   directions). 492 cells named a base-id Spell and none called `_activate_spell_to_gy`; the count was right and the
   conclusion was the instrument looking at itself.
2. **A RED IS A CLAIM: ONE RUN IS A SIGHTING, TWO SHAPES ARE A FINDING.** A single red from a single invocation was
   reported, bisected across four worktrees and explained by an invocation-divergence theory before the real cause
   turned up: the arm that produced it ran AFTER the break it was meant to be measured against. Reproduce a red before
   reporting it, and when a result is surprising, suspect the instrument that just changed first.
3. **A PREFIX MATCH IS NOT A SITE, AND A MESSAGE THAT NAMES NOTHING IS THE SAME DEFECT AS A VERDICT THAT MEASURES
   NOTHING.** Locate code by its exact text and assert exactly one site. "the cell declared  and no window of any kind
   read them" - a refusal with a hole where its subject should be - cost as much as any wrong verdict, because nobody
   can act on it.

## A tree with no import cache does not hang: it throws, and the gate now charges it (2026-12-18)

Measured on a fresh worktree at `09ef7fe6` with no `.godot` directory, running the gate on one fixture
(`hero8_3284_red.json`) to check a change to the gate's own tail. The static pass was clean, the engine started, and the
run never reached a cell. It sat in a runaway `SCRIPT ERROR: Invalid access to property or key '_screen_host' on a base
object of type 'Nil'` at `res://autoload/platform_input.gd:155`: 23,597 of those lines and a 6 MB `run.log` in under two
minutes, with `grep -c '^== CELL '` still 0. That is not a slow import and it is not a hang; it is the scene failing to
build while a `_process` keeps running.

The fix is the one this README already gives elsewhere: one `--headless --editor --quit --path .` in the game directory,
43 s here, which writes a 35 MB `.godot`. The identical run then finished in 68 s with `GATE: GREEN`, `finished=1
incomplete=0 script_errors=0`.

Two consequences worth knowing. With the script-error rule from `70251c64` this state is no longer silent: those lines
are counted and the run is refused as NON-GREEN, so a stale or missing import cache reads as an instrument failure
instead of as a batch that produced nothing. And a run that never reaches `== FILE END` was already INCOMPLETE, so the
two charges agree here rather than one masking the other.

## A declared LABEL is not a declared ROW, and an out-of-range row re-asks the question (2026-12-23)

Two traps found while re-cutting the 3130 Level Up! cells for the one-option rule, both of them the "a cell that reads as
if it ran" shape this file keeps naming.

**`prompt_pick` / `prompt_picks` do not answer an `ask_optional` list window on the card-activation route.** The pump
answers those windows from `list_picks` (and, for the send picker, `declare_picks`), and it never reads the label queue
there: a cell that declares only labels is refused (R-DU, "no window of any kind read them") while the outcome still
arrives from the port's own row-0 default, so the cell looks like it measured a choice nobody made. Measured on
`zz_levelup_pick.json`: the four "relief in hand and Deck" cells declared `prompt_picks: ["from your hand"]` and were
refused on every tree since the send window started asking at one candidate on 2026-12-20, with the hand copy arriving
anyway. Declare the row (`list_picks`) and assert the pile the card actually left; that is what the re-cut does.

**An answer whose row is out of range becomes `closed_without_pick`, and the port asks the same question again.**
`ask_pick`'s Yes handler refuses a row with `hv < 0 or hv >= tokens.size()` and calls `closed_without_pick`, which
re-queues the identical question - by design, so a dialog the engine answers before any row is clicked is not taken as
consent for row 0. A leftover `declare_picks` row is what makes it visible: in `zz_levelup_list_2512.json` the send row
was declared with `declare_picks` and the leftover value 1 fell into a ONE-row pile window, which re-asked and produced
two pile windows in the log ("declared answers=3, consumed dlg=4 list=0"). A player never sees this - a one-row list has
exactly one tappable row, so `holder[0]` is 0 and the guard passes - but a cell that declares the send row outside the
queue the later windows read will show a double window and read as a card defect. Keep every row of one resolution on
`list_picks`.

## A declaration the reverted tree cannot spend: put it at CELL level, not in the step (measured 2026-12-23)

A red arm for a single-option fix has a shape problem that cost one lane a refused run and will cost the next one
the same. The cell declares the answer the FIXED tree consumes; on the tree without the fix that answer has no
window to land on, so the harness refuses the cell (R-DU or R-UA) instead of failing its claim - and a refusal is
not the RED the red arm exists to produce.

`allow_unconsumed: "<reason>"` is the hatch that turns that refusal back into a readable RED: it silences the
refusal, prints the reason, and lets the cell keep whatever verdict its `expect` earns. TWO THINGS HAVE TO HOLD:

- **The declarations must sit at CELL level** (`answers` / `list_picks` on the scenario, not inside `act` or a
  step). The hatch is read against the cell's own declaration; a declaration carried by a step is counted under
  `decl_unused` and refused even when the hatch is present. Measured: `zz_single_option_asks.json`'s 3133 and 3231
  cells refused (R-DU, "1 of 1 declared ... at cell level") with the hatch in place and the answers in the pump
  step; moved to the cell, the same boards read RED on the reverted tree and GREEN on the fixed one.
- **The claim must be a count the fixed tree reaches and the reverted tree does not** - `p0.prompt_opened` is the
  usual one. A board key cannot serve, because on the reverted tree the effect has already resolved and the board
  key holds in BOTH trees.

The same rule explains a red arm that reads GREEN: `2904`'s first board (2556+2566) measured `plans=2`, because
the card's spec asks for 4 Levels and each level-4 monster is its own legal set - so the window opened on both
trees. One level-4 monster in the hand gives exactly one plan, and the cell discriminates. Read the card's own
debug line (`RITUAL RESOLVE cid=N plans=M`) before trusting a one-option board.

## A `special_summon` act's windows ARE answerable: the `plan` key (corrected 2026-12-23)

**This section replaces an earlier one that said there was no drive that pumps inside a `special_summon` act. That
was wrong, and the cost of believing it was a day of workarounds.** The drive exists and has since `hero19_3249`:
declare `"plan": [{"ch": "list_picks", "v": 0}, ...]` on the cell (or in the act) and the drain answers the windows
in the order they open, inside the act, before the board is read. Measured on `3210` Glow Neos, the contact fusion
whose two material windows open inside the special summon: with `_cf_start` asking at one legal material per slot,
`plan` `[list_picks 0, list_picks 0]` and `drain_rounds: 40`, the cell reads GREEN with
`DRAIN plan: answered=2, consumed 2 of 2 declaration(s), 112 frame(s)`, the Fusion on the field and the materials
back in the Deck. Before the change the same board opens no window and the plan is refused as unused.

What that earlier section got right, and what still stands: `settle` does not answer anything, `answers` in the act
are not read by the drain (the plan is), `p16_steps`' `ss` op reaches `CustomCardEffects.special_summon` but not the
contact-fusion handler, and `ss_prims` / `seq ss_by_id` bypass the card's own handler. What it got wrong is the
conclusion: the answer was a key nobody had read, not a missing capability.

**A short `drain_rounds` is a trap in the other direction.** The drain prints how many frames it spent; `8 frame(s)`
with `declarations left, and the windows they name never opened` means it gave up before the window appeared, not
that the card never asks. Give it 40 rounds on a card that asks inside a step.

**What is still genuinely missing (2026-12-23):** the `st_native` step loop has no pump op, so a window that opens
INSIDE a `hand_activate` step (the ritual resolver now opens its Tribute window there) is not answered by either the
drain, which has already run, or the plan, which sees no window yet. A `pump` op was added to that loop on this date
and it does answer one window inside the step (`STEP pump ... answered=1`), but the ritual probe still reports a
second window left open, so that op is UNPROVEN and not landed.

**A plan entry that answers a LIST window is not paid for, and that is why the earlier section looked true**
(measured 2026-12-23, harness `746bb254`, pack `00129527721aa4f71e1d8e5e519029f9`). `plan` IS a declaration channel
(`_declared_key_names` names it, `:16999`) and `DECL_CREDIT_KEYS` has no `plan` row, so a `plan` declaration is paid
only by a credit filed under the literal key `plan`. The two routes file differently: the declare-picker route files
under `plan` when the plan is on (`:22118`), the list route files under `list_picks` whatever the cell declared
(`:19845`, `:19853`). Measured on the `3210` board this section cites: `CREDIT plan landed on dlg:...` twice,
`landed=["plan->dlg:...", "plan->dlg:..."]`, cell GREEN. Measured on `hero19_3249.json` cell 1, whose one plan entry
answers a list: `SPECIAL SUMMON DEFERRED to the window it opened ... the plan's drain answers it before the board is
read`, then `DRAIN plan: answered=1, consumed 1 of 1 declaration(s), 104 frame(s)`, the pick landed, `CREDIT
list_picks landed on list:loc=14/mode=1#1`, and the cell read REFUSED (R-DU) with `consumed=0 ... credited_any_key=1
... DECLARED AND NEVER READ`. So a plan entry that answers a dialog pays for itself and a plan entry that answers a
list does not: the drive works on both routes, the accounting on one. A refusal on a card that was working is how
this section came to be written the wrong way round.

## The credit marker's step-one line (2026-12-27, landed `f54170f5`)

Every cell that declares anything now prints one line: `CREDIT MARKER '<cell>': N declared, M credited[, unread: k1,
k2]`. It names the declared keys that took no credit, and it charges nothing - the marker that charges is still R-DN,
and no verdict moved when the line landed (six of six cell lines byte-identical against the base build on
`alo_2697_summon_level.json`). Its purpose is to make the declared-but-unread population countable BEFORE step two
turns any of it red; the count from the corpus run comes first, and if the population is large the answer is a triage
list, not a mass flip.

Both arms are measured on the landed build, and the witnesses are the point:

- `zz_assailant_pattack.json`, the ai_battle control cell - the case the marker was invented for. Its `dlg_ans` is
  read by nothing while the cell reads GREEN, and the line says so: `2 declared, 1 credited, unread: dlg_ans`. A green
  is not proof that every declaration was consulted, and this is the line that shows it.
- `kitab_joey.json`, "JOEY 2793 Book of Life" - the zero-credit end: `2 declared, 0 credited, unread: prompt_pick,
  prompt_picks`, on a cell REFUSED R-DU.

The marker's population is `_declared_key_names`, which is not the same list as `_declared_any_key`'s count: the two
counters have disagreed before (a step that declares `dlg_answer` was counted and not named, 2026-12-25). When a cell
declares keys and prints no marker line, the first question is which of the two lists the declaration landed in.
