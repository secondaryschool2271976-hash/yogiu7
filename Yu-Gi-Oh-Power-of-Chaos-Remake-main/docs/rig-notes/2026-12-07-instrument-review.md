# Instrument review: what can still go green without testing, and red while testing (2026-12-07)

Base: build-100 tip **b001b60d**, harness md5 **8dd8c3c375db27062be91ae8c65d9a6d**, 12780 lines.
Scope: one question, both directions. **Findings only - nothing in this pass changed the harness.**

The trigger: today produced more ways to be falsely green, and falsely red, than any day since the rig started. Ten
of them are already evidenced. This review asks the same question against the current file, adds what the ten do not
cover, and states the rules that stop each one recurring. The catalogue beside this file
(`2026-12-07-false-green-catalogue.md`) is the register; this is the pass.

---

## Part 1 - Still green without testing anything

**G1. A claim where no code evaluates it.** Confirmed at this tip: `sweep_probe` (:7330) computes the menu mask and
`can_activate` and prints them, and never calls a check, so an `expect` on that step is counted and never read. The
tip now says so (:8906, `NOCLAIM_ST_STEP_OPS` :8930). The general hazard is every step op that prints instead of
checking: a fixture author sees `expect` accepted by the pre-flight and reads the green as a check.

**G2. The green switch is per-branch, and 153 branches hold it.** `_sc_ok = true` appears 153 times. The framework
does not require that a branch asserted anything before it sets the switch: a branch that returns without calling
`_check_expect` produces a green cell with `asserted=0`. Of the 153, 11 have no `_check*` call in the preceding 40
lines; I inspected three of those 11 - :2456 and :5460 are failure paths that charge `failures += 1` before setting
the switch (correct), and :2824 is a `flow` scenario that runs `_flow(duel, flow)`, sets the switch and returns,
comparing no board at all unless the flow's own steps carry checks.
*Rule:* a branch sets the green switch only after a check it can name, and a cell that ends with `asserted=0` is
UNMEASURED, never green. The trailer already counts `asserted`; nothing yet refuses a green at zero.

**G3. Answer keys that nothing consults on a route.** `list_picks` inside `p16_steps` and `pick_ids` on that same
route: the fixture declares a pick, the pre-flight accepts the key, and the route does not read it. At b001b60d the
pump op does read a step-level `list_picks` (:6634), so part of this has moved; `pick_ids` still has no reader on that
route as far as this pass found. Status: partially open, and unmeasured at this tip.
*Rule:* every answer key a fixture accepts needs a cell that shows the key changing the outcome. A key nothing reads
is a promise, not a control.

**G4. Absence as the only evidence.** A YES cell whose claim is "the hand does not have X" passes when nothing happens;
"no prompt appeared" reads as "the card never asked". Both were measured today.
*Rule:* an absence claim needs its positive twin in the same run. The 3230 pair is the model: B's "nothing happened"
means something only because A shows the question opening and Yubel dying.

**G5. An end board that equals a board where nothing happened.** The weakest available fact is often the only one a
cell asserts. A fizzled effect, a card that returns to its starting state and an act kind that never dispatched all
end identically.
*Rule:* a board claim carries a trace claim beside it - `choices_seen`, the prompt literal, the queue depth, the hook
counter. The instrument prints them; a cell that ignores them has chosen not to know.

**G6. Exemptions that convert an unfinished act into a pass.** `allow_open_prompt` turns "PROMPT LEFT OPEN" into a
pass. Correct for a window the instrument itself opened (an injected dialog), wrong for a cell whose act was supposed
to close the window and did not. Measured today: an injected-dialog cell is green with the dialog still open at the
end, which is exactly right for that cell and would be a false green for any other.
*Rule:* an exemption states whose window it is, in the cell's own name.

**G7. The instrument consuming the cell's declared input.** The end-of-scenario pump answers a dialog with no
`custom_yes` by taking one declared `answers` entry on it (measured: `dialog:0:` with an empty literal). A cell can
then pass because the instrument ate the answer its card was supposed to receive.
*Rule:* an artifact that consumes declared inputs is documented at the key that consumes them, and the counter that
shows it (`choices_seen`) is printed every run.

**G8. A green with a reason attached that nobody verified.** The Dian refusal cell was true and its note gave the
wrong reason. Lanes read the note.
*Rule:* the printed reason is part of the result.

## Part 2 - Still red while testing something

**R1. Bookkeeping reds wearing a card's clothes.** At :2022 an open dialog or list at scenario end charges
`guard_failures += 1` and `failures += 1` even when every declared claim passed. This is the mirror of everything in
Part 1 and it is the more expensive direction, because a red gets acted on.
*Rule:* a red names its mechanism. "PROMPT LEFT OPEN" is a statement about the cell, and quoting it as "the effect
failed" is a misreport.

**R2. A counter that increments without attribution.** PF08's call sites passed the bare id, which is in neither
table: two refusals were charged to the reject total while every PF08 id printed 0/0 and the warnings table printed a
zero for two refusals (:976-984). Ten refusals had been happening all along and were uncountable.
*Rule:* print the id at the refusal site and count it where the id is legible.

**R3. Exit 0 read as a verdict.** `--game=yugi` on a joey-dialect fixture gives exit 0 with `not_judgeable` and "3 of
3 claims NEVER RAN", which was read for hours as "ran and said nothing".
*Rule:* the exit code is transport; the TRAILER is the verdict; `executed=0` is UNMEASURED and is counted separately
from both pass and fail.

**R4. A count that confirmed nothing.** "83 cells" was the size of an unrelated family, so comparing counts would
have "verified" an inventory against a set that cannot contain the defect.
*Rule:* a count names its set and the set that could contain the defect; only a comparison is a check.

**R5. A probe measuring its own memory.** A badge probe rebuilt the badge from a hardcoded constant read from a stale
file and reported an overflow that had already been fixed.
*Rule:* a probe reads the live object.

## Part 3 - The claims about artefacts

**A1. An md5 without its tree.** A hash alone is a claim about a file, not a build; the same patch on two tips gives
two hashes.
**A2. A patch cut against a tree where its id was taken.** The duplicate-id gate existed and was not in the recipe,
so it never ran.
**A3. A recipe that omits a gate is the same as no gate.** Both of the above are recipe failures, not tool failures,
which is why the rule is about the command that cuts, not about a checklist beside it.

---

## What is NOT in this review, on purpose

- No harness change, no fixture change, no expect changed. The fixes are queued on other lanes and a review that
  edits what it reviews cannot be trusted about it.
- The two variants that need a measurement to close (G3's `pick_ids` reader, G2's zero-assertion green) are stated as
  open with their status, not as findings with a verdict.
- Nothing here is a card finding. Every entry is about the instrument's ability to tell the truth about a card.

## The three that would catch the most, if only one thing were built

1. Refuse a green at `asserted=0` (G2). It closes the whole class of branches that set the switch without a check.
2. Print `choices_seen` and the queue depth on every act that can raise a question (G4, G5, G7). Absence and end
   boards stop being the only evidence.
3. Make every red print its mechanism as a named token (`PROMPT_LEFT_OPEN`, `PF_REJ`, `NOT_JUDGEABLE`) so a report
   cannot quote a bookkeeping red as a card red (R1, R2, R3).
