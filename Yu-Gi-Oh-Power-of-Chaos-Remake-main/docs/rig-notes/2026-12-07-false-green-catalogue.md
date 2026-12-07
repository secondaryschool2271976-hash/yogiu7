# False-green catalogue: every way this rig has lied about a result (2026-12-07)

Base: build-100 tip **b001b60d**, harness `tests/duel_harness/duel_harness.gd` md5
**8dd8c3c375db27062be91ae8c65d9a6d**, 12780 lines.

This file is the register of ways a cell, a sweep or a report has read as a result when it was not one. Each entry
carries what happened, the evidence, and the **rule** that stops it recurring. A rule is only useful if someone
reading it tomorrow cannot rebuild the mistake, so every entry says where to look and what the line would say.

The two halves matter equally. A **false green** says a thing works when nothing was tested. A **false red** says a
thing is broken when the instrument, not the card, produced the failure. Both cost the same: a lane acts on it.

---

## A. Greens that tested nothing

### 1. An expect on a step op that never evaluates it
`sweep_probe` (harness :7330) computes the menu mask and the `can_activate` verdict and prints them. It never calls a
check, so an `expect` attached to that step is counted and never evaluated: a true claim and a false one both read
GREEN. Found by planting a deliberately false expect before generating 843 cells. The tip now documents it
(:8906, `NOCLAIM_ST_STEP_OPS` at :8930).
**Rule:** a claim exists only where code evaluates it. Before trusting an expect, open the branch that handles that op
and find the call that reads it. "The fixture says expect" is not evidence that anything checked.

### 2. `list_picks` ignored inside a `p16_steps` step
Reported by the corpus lane: the step answers the window without tapping a row, the window re-opens, and six declared
`list_picks` do not close it (2967 multi-candidate). At b001b60d the pump op does read a step-level `list_picks`
(:6634), so part of this has moved; the remaining hole is the step that answers the window itself. **Status at this
tip: unverified.** Treat as open until a cell with a declared `list_picks` inside `p16_steps` is measured.
**Rule:** a fix to one route is not a fix to the family. `pick_ids` is still never consulted on that route, so a
`list_picks` fix alone would leave a cell that declares `pick_ids` exactly as green as before.

### 3. `pick_ids` never consulted on that route
Same family as 2, different key. A fixture can declare `pick_ids`, be read as having declared its pick, and have
nothing consult it.
**Rule:** for every answer key a fixture accepts, there must be a cell that shows the key changing the outcome. A key
nothing reads is a promise, not a control.

### 4. A green produced by an absence
Two measured shapes: a YES cell whose claim ("the hand does not have X") passes when nothing happens at all, and a
"no prompt appeared" reading taken as "the card never asked". Absence is the one result an instrument produces for
free, so it can never be the evidence on its own.
**Rule:** every absence claim needs a positive twin in the same run: the same board where the thing does happen. The
3230 pair is the worked example - cell B's "nothing happened" only means something because cell A shows the question
opening and Yubel dying.

### 5. A cell whose final board equals a board where nothing happened
The end board alone cannot separate "ran and ended where it started" from "never ran". A card that returns to the
same state, an effect that fizzles, and an act kind that never dispatched all end on the same board.
**Rule:** a board claim needs a trace claim beside it. The harness prints `choices_seen`, prompt literals, queue
depths and hook counters for this reason; a cell that ignores them is asserting the weakest of the available facts.

### 6. A green with a false sentence attached
The Dian refusal cell was true and its note gave the wrong reason. The cell passed, the explanation was wrong, and
the explanation is what a lane reads.
**Rule:** the printed reason is part of the result. A line must be true read alone, and a reason nobody verified is a
claim like any other.

### 7. A depth counter read as a hit count
`phase_hook` is a reentrancy depth: +1 on entry, -1 on exit (`custom_card_effects.gd:738-740`). A first draft printed
`hook_before=0 hook_after=0`, which reads as "the hook never fired" while 400 damage proved it did.
**Rule:** name what a counter counts in the line that prints it. The fix is `depth_before -> depth_after` plus a
leak check, not a better reading of a misleading number.

### 8. A probe rebuilt from a hardcoded constant read from a stale file
A badge probe rebuilt the badge from a constant copied out of an old file, so it measured a badge that no longer
existed and reported an overflow that had already been fixed.
**Rule:** a probe reads the live object or it is measuring its own memory. If it must reconstruct, the reconstruction
is the finding, not the result.

### 9. An exemption that hides an unfinished act
`allow_open_prompt` turns "PROMPT LEFT OPEN" into a pass. Used for a dialog the instrument itself injected, that is
correct; used carelessly it converts "the resolution stopped waiting for an answer" into a green. Measured tonight: a
cell with an injected dialog and the exemption is green with the dialog still open at the end.
**Rule:** an exemption is a claim that the open window is the cell's own. Say whose it is in the cell name, and never
grant it to a cell whose act was supposed to close the window.

### 10b. A bare number where a name exists
The phase field, the sub-state byte at 0xa13412 and the turn byte all print as integers by default. A reader who has
not memorised the table cannot tell M1 from BP, and two different phases look like two different values rather than
the same claim. Measured tonight: no line in the harness prints a bare phase number any more - every phase line goes
through `PHASE_FIELD_NAMES`, and a step that never declared one says so.
**Rule:** if a value has a name in the code, the printed line uses the name. A number nobody can read is a line that
will be read as something else.

### 10. The instrument consuming the cell's declared input
The end-of-scenario pump answers a dialog with no `custom_yes` by consuming one declared `answers` entry on it
(measured: `dialog:0:` with an empty literal on an injected dialog). A cell can then pass because its real answer was
eaten by the instrument's own dialog.
**Rule:** an artifact that consumes declared inputs is written at the key that consumes them, not in a README. The
next person hits it at the key.

---

## B. Reds that tested something else

### 11. A window left open at scenario end turns a passing cell RED
Harness :2022: if a dialog or list is still open at the end, the cell takes `guard_failures += 1` and
`failures += 1` even when every declared claim passed. The failure is the instrument's bookkeeping, not the card's.
**Rule:** a red must name the mechanism it is about. "PROMPT LEFT OPEN" is a statement about the cell's bookkeeping
and must never be reported as a card finding; quote the line, do not summarise it as "the effect failed".

### 12. A misplacement refusal charged to the wrong total
PF08's call sites passed the bare id, which is in neither table, so two misplacement refusals were charged to the
reject total while every PF08 id printed 0/0 and the warnings table printed a zero for two refusals. Ten refusals
that had been happening all along were uncountable (:976-984 `_pf_rej`).
**Rule:** a counter that can be incremented without being attributed is a counter that hides its own cause. Print the
id at the refusal site and count it where the id is legible.

### 13. Exit 0 read as a verdict
Under `--game=yugi` a joey-dialect fixture is NOT JUDGEABLE: exit 0, `not_judgeable`, "3 of 3 claims NEVER RAN". That
was read for hours as "we ran it and it said nothing".
**Rule:** the exit code is transport, the TRAILER is the verdict. `executed=0` with `not_judgeable=N` is UNMEASURED
and must be counted separately from a pass and from a failure.

### 14. A count that confirmed nothing
"83 cells" was exactly the size of an unrelated cancel family, so comparing counts would have "verified" an inventory
against a set that cannot contain the defect.
**Rule:** a count must name the set it counts and the set that could contain the defect. A number that matches is not
a check; a comparison is.

---

## C. Claims about the artefact itself

### 15. An md5 without the tree it was taken on
An md5 quoted alone is a claim about a file, not about a build: the same patch applied to two tips produces two
different hashes, and a hash carried over from another tree proves nothing about this one.
**Rule:** every md5 travels with the tip sha it was measured on and the base it was applied to. A hash on its own is
not an artefact; a patch plus its hash plus its base is.

### 16. A patch cut against a tree where its id was already taken
The duplicate-id gate existed and was not in the lane's recipe, so it was never run, and a patch was cut against a
tree where its id was already in use.
**Rule:** a gate that is not in the recipe is not a gate. Anything that must happen before a cut belongs in the same
command that cuts, not in a checklist beside it.

---

## The rules, gathered

1. A claim exists only where code evaluates it.
2. Absence is not evidence without a positive twin in the same run.
3. A board claim needs a trace claim beside it.
4. A printed reason is part of the result.
5. A counter is named for what it counts, in the line that prints it.
6. A probe reads the live object, never its own memory of it.
7. An exemption says whose window it is.
8. An artifact that consumes declared inputs is documented at the key.
9. A red names its mechanism; a bookkeeping red is never a card finding.
10. A counter that can increment without attribution hides its cause.
11. The exit code is transport; the TRAILER is the verdict.
12. A count names its set; only a comparison is a check.
13. An md5 travels with its tip and its base.
14. A gate not in the recipe is not a gate.

---

# Part D - Reds that mean nothing (the mirror audit, 2026-12-07)

Same base: build-100 tip **b001b60d**, harness md5 **8dd8c3c375db27062be91ae8c65d9a6d**, 12780 lines.

The greens above cost a day of work. The reds cost the same and get acted on faster, because a red reads as a
finding. This pass asks the mirror question: **where can a cell go red while the card is fine?**

The map, from the file: **253 sites** charge `failures += 1`. Grouped by the message they print, they include 20
`!! HARNESS`, 14 prompt/pump, 12 unread-key, 8 board-not-loaded, 7 mode-mismatch, 6 not-measurable, 4 nothing-ran,
2 unread-declaration. The groups overlap; the point is that **a large minority of the ways to produce a red fire on
something other than the card**. Every entry below is one of those, with the line that fires it.

### D1. A window left open at scenario end
:2022: a dialog or list still open at the end charges `guard_failures += 1` and `failures += 1` even when every
declared claim passed. Measured today: a cell with all claims true reads RED because a list window the act opened was
never closed.
**Rule:** this is a statement about the cell's bookkeeping. It must print as its own token and never be summarised as
"the effect failed".

### D2. The wrong act kind for the job
`battle_destroy` (:6388) calls `_m_battle_destroy` directly. Where the card's destruction goes through the flow, the
call never reaches the hook, and the cell reports **"2 of 2 declared answers were never used"** - a red that blames
the card for an act that did not take the path the card takes. `battle_destroy_flow` is the kind that reaches it.
**Rule:** an act kind is a claim about the route the product takes. Name the route in the act, and when a cell's
declared answers go unused, suspect the route before the card.

### D3. A control that cannot do the thing it controls for
A "plain normal monster" control was built on Great Moth 56 with menu mask `0x0`: a card with no legal action cannot
show that the drive works when a legal action exists. The control was wrong, not the subject, and it nearly became a
conclusion about the drive.
**Rule:** a control must be shown able to produce the effect it is controlling for. A control that cannot fire is an
absence wearing a control's clothes, and it turns every cell beside it into an unfalsifiable pair.

### D4. Not measurable on this engine, charged as a failure
:4867, :5472, :7262: `!! NOT MEASURABLE ON THIS ENGINE ... this is not a card finding`, followed by
`guard_failures += 1` and `failures += 1`. The message is honest; the counter is not.
**Rule:** a cell that cannot be measured on this engine is UNMEASURED. It belongs in its own trailer bucket, and it
must not move `failed`.

### D5. A mode mismatch read as a card red
:9829 and :9847: `!! MODE MISMATCH: requested joey but engine=... this run is NOT joey`. The run is refused, and a
lane reading `failed=1` sees a card.
**Rule:** a refused run is not a result. `executed=0` plus a mode mismatch is UNMEASURED, counted separately.

### D6. Fixture-shape reds
Each of these is a fixture error charged as a failure: the 80-card deck cap dropping declared cards (:2629), a card
in a zone it cannot occupy (:2638), a Joey field entry declaring face-down (:2665), Joey S/T entries with no
translation (:2677), an unread scenario key (:2534, :2539), an unread declaration (:2074).
**Rule:** a fixture error is named as one, and it stops the cell before any card claim is evaluated. Several of these
already do; the ones that only charge `failures` do not.

### D7. The default answer is No
The pump answers a question with `answers` popped in order; **0 is No and 1 is Yes** (measured tonight: `[1]` took
Yubel's tribute path, `[0]` destroyed Yubel). When a cell declares no answer, the pump answers **0 - No** and charges
a pump gap (`_pump_gap`, :10048, whose own comment records that one declaration is one verdict and repeats are
printed but not counted).
**Rule:** the convention is documented where the key is read, and a missing answer refuses the cell instead of taking
the No branch. A cell that silently took No can read red for a product that works, and green for one that does not.

### D8. Board not loaded
:9685-9713: eight sites report `BOARD NOT LOADED` and charge a failure. The setup did not reach the declared board, so
nothing after it is about the card.
**Rule:** setup failure is UNMEASURED and says so in the trailer's own bucket.

### D9. Nothing ran, nothing asserted
:2156-2163: `NOTHING RAN` and `NOTHING ASSERTED` charge failures. They are correct to refuse, and they are not card
findings.
**Rule:** same bucket as D4 and D8 - the cell produced no verdict, so it gets no verdict.

### D10. A refusal quoted as a result
:1655, :1658, :1694, :1710, :1584: the harness refuses a whole run (another Godot alive, unknown `--game`, unreadable
identity) and says "nothing ran, no number produced". A report that quotes the exit code as a red is quoting a
refusal.
**Rule:** a refusal names itself in the trailer, and no number is published from it.

### D11. A timing number taken beside another process
`timing=CONTENDED` marks a run where another Godot was alive. The number exists and is not comparable.
**Rule:** a contended timing is labelled at the number, not in a footnote.

### D12. The answer convention itself
D7's other half: nothing in the harness names the convention at the point a fixture author writes `answers`. Every
author guesses, and half of them guess wrong first. That is not a card defect and it reads exactly like one.
**Rule:** a key whose values are not self-describing is documented at the key.

---

## What the mirror audit says in one line

The rig has 253 places that can produce a red. Roughly a quarter of them fire on the fixture, the engine, the mode,
the setup or the harness itself, and every one of those prints a message that already admits it is not about the
card while still moving the same `failed` counter a lane reads first. **The fix is not fewer reds; it is that a red
must carry the bucket it belongs to, and only one bucket is "the card".**
