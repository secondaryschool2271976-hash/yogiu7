# Guard audit: does every guard in the driver fire only on the case it exists to catch?

Driver `14e1419482b8856ee3c63b8e6a9e6c05`, 12,235 lines, branch `record-only-harness`, tip `f3c7dad`.
Godot 4.7.stable (official 5b4e0cb0f), display X11 under xvfb, data folder `/tmp/data/data` (extracted from
`YU_GI_OH_DATA.pck`), yugi unless a row says joey. Every "measured" cell below cites the log in this folder.

Method, per guard: build the honest declaration that must pass and show it passes, then build the case the
guard exists to catch and show it fires. A row with one side only is marked UNPROVEN and is not evidence.

`M` = measured in a log here. `S` = static read of the driver only. `-` = not established.

## A. Load-time and pre-flight guards

| line | claims to catch | honest case | dishonest case | judgement |
|---|---|---|---|---|
| 485-495 + 1717-1721 | a malformed `expect` refuses the file before any cell runs | M: dict-form expects pass in every run here | M: `"expect": []` -> `EXPECT FIELD MALFORMED (file refused, nothing ran)`, rc=2 (empty2.log) | **FALSE-RED SOURCE (file-wide)**. The loader requires an object; `_norm_expect` (9366) still documents and accepts the list form `["p1.lp==7200"]`. **10 corpus cells in 2 files declare the list form and those files never run at all**: `flip_427_own.json` (measured, flip427.log), `p20_flip.json`. One such cell refuses every cell in its file |
| 347 | harness source unreadable, so an act name with no handler cannot be caught | M: registry reads, `ACT_KINDS n=100` in every trailer | - | environmental; both sides unproven |
| 362 | unknown act kind | M: known kinds, no fire | S: unknown kind also refused by name at 3319 | not a false-RED source |
| 382 | key registry unreadable | M: `unknown_keys=0` every run | - | environmental; unproven |
| 412 | an act/step key no code reads | M: known keys, no fire | - | unproven dishonest side |
| 426-427 | 6 keys refused by name on `attack_declare` | S: same keys on other kinds are read | S: fires on `attack_declare` | 0 corpus cells; a cell that declares `turn`/`counters` on `attack_declare` for the board it also asserts would be refused by name. UNPROVEN both ways |
| 1771 | each pre-flight reject becomes a guard and a skip | M: `rejected=0` on the audit files and on hero3 | S: PF27 on `expect: {}` with no marker | 884 corpus cells carry `"expect": {}`; each is refused unless it carries `record_only`. UNPROVEN (my PF27 file was refused earlier for the list-form cell) |
| 1824 / 1894 | unknown scenario key / typo of a real key | M: no fire in these runs | - | unproven dishonest side |
| 1611 + 1601-1626 | a second Godot process alive, so a timing number is about the machine | M: run alone proceeds (every other log) | M: refused with `HARNESS REFUSED ... 1 other Godot process(es) alive`, pid named, rc=3 (empty2.log first attempt) | **proven both ways**; clean |

## B. Setup / board guards in `_scenario` (2401-3140, 3921, 4062, 4077)

| line | claims to catch | honest case | dishonest case | judgement |
|---|---|---|---|---|
| 2419 | a prompt cell under a headless display server | M: `display=X11 headless_prompt_cells=0` in every log here | S: headless -> guard + strict exit 1 | honest side proven; the dishonest side is the register's entry-51 measurement, not mine |
| 2445, 2492, 2497, 2682 | (prints without messages; key/board setup) | M: no fire on the cells that pass | - | unproven |
| 2520 | `seed_deck40` together with `deck_only` | M: no fire | - | unproven |
| 2587 | the 80-card deck cap dropped a declared card | M: no fire on the audit cells | S: fires when the cap drops a declared card | legitimate: names the fixture's own declaration |
| 2596 | a field entry declaring a zone outside 0-10 | M: no fire | - | unproven |
| 2623 / 2635 | a Joey translation that would place a face-down monster face-up | M: no fire (joey run, flip cells) | - | unproven |
| 2695, 2717, 2730, 2745, 2758, 2808, 2834-2921, 2964, 2993, 3132, 3921, 4062, 4077 | the declared card is not on the board / pile / hand / zone the fixture named | M: 3065 field+grave cell GREEN, 328 cell GREEN, hero3 GREEN (placed cards present) | S: fires by name when the card is absent | legitimate fixture-error guards. 3132 (`PROMPT option not found for pick`) is the one label-matching guard here and could fire on an honest pick whose label differs by a space; UNPROVEN |

## C. Act-path / route guards (4373-7786)

| line | claims to catch | honest case | dishonest case | judgement |
|---|---|---|---|---|
| 4603, 5385, 7163 | `NOT MEASURABLE ON THIS ENGINE` (Joey has no native S/T entry) | M: yugi cells never take the Joey branch | S: a Joey cell on that kind fires by name | legitimate; it names the instrument, not the card |
| 5274, 5405, 5463, 5910, 5992, 6672, 6746, 7178, 7200, 7206, 7393, 7398, 7529, 7541, 7591, 7624, 7760, 7786 | the act's precondition (card in hand, zone 5-9, main phase of the right player, step op known, answers declared with `auto_answer` set) | M: green corpus cells in these families pass with no guard | S: fires by name when the precondition is absent | legitimate route guards. 7200 (`ST_NATIVE activate needs z in 5..9`) and 7398 (turn 0 has no Battle Phase) encode engine limits - the entry-42 shape: the route does not exist, and the guard says so |
| 4373 | `IDS CENSUS: cannot read` the id table | M: no fire | - | unproven |

## D. Dialog guards

| line | claims to catch | honest case | dishonest case | judgement |
|---|---|---|---|---|
| 7929 | an act declaring a dialog key its kind does not read (`dlg_ans`, `dlg_answer`, `answers`, `answer` on `auto_dlg` kinds) | M: `AUDIT DLG A` declares `jdlg`, GREEN, guards=0 (audit_a.log) | M: `AUDIT DLG B` declares `dlg_ans`, RED, `does not read 'dlg_ans'`, 2 guards | **proven, but a false-RED source**: `answers` is the end-of-act pump's own key (read at 10576), and a cell that declares `jdlg` correctly AND `answers` is charged anyway. M: `AUDIT DLG C` RED, 2 guards, on an honest declaration. Latent in the corpus: 0 of 64 `auto_dlg` cells declare a wrong-key name today |
| 7933 | `auto_dlg` with no `jdlg` | M: `AUDIT DLG A` no fire | M: `AUDIT DLG D` RED, missing-jdlg guard | proven; with 8116 it closes the honest no-dialog cell from both sides |
| 7961 | a prompt answered with no declaration behind it | M: `ctl_dlg_pair` declared cell GREEN, `dlg_fallbacks=0` (dlgpair.log) | M: same cell undeclared -> `!! DLG GUARD ... (fallback)`, RED, `DLG FALLBACKS cells=1` | **proven both ways**. Two live false-RED sites remain in `_pump_live`: 10544 and 10558/10565 call `_answer(duel, 1)` / `_answer(duel, 0)` with no source, so a declare-picker row that came from `declare_picks`/`answers` is charged as a fallback (entry 51). **Corpus exposure measured as 0**: `hero3_ss2` (2 cells, `declare_picks: [1]`) reads GREEN, guards=0, because the end-of-act pump at 10576 labels the same row `"declared"`. Entry 51's "every one whose prompt is a declare picker carries this guard" is wrong for this corpus |
| 7972 | a `declare_picks` index outside the declared options | M: `hero3` prints `DECLARE pick 1 of 2 option(s)`, no guard | - | honest side proven; dishonest side unproven |
| 8116 | a declared dialog answer that the act never used | M: `AUDIT DLG A`/`C` (dialog opened) no fire | M: `AUDIT NODLG B` (3065, card asks nothing) -> `NO AUTO DIALOG`, RED | **FALSE-RED SOURCE, the biggest one measured.** With 7933 an honest no-dialog flip cell is RED whichever way it declares: M `AUDIT NODLG B` (declares) RED, `AUDIT NODLG C` (does not declare) RED with 2 guards, `AUDIT NODLG A` (no drive, no declaration) GREEN and proving nothing. Live: all 3 armed cells of `flip_j1` are RED on this guard, and the file reads `judged_passed=0 judged_rejected=4 controls_broken=3` (flipj1.log) |
| 9552 | a pump gap: a prompt opened with no declared answer | M: no gap when the answer is declared (dlgpair, hero3) | M: `PUMP GAP ... answered 0 by default` + DLG GUARD (dlgpair.log) | proven both ways |

## E. Expect / verdict guards

| line | claims to catch | honest case | dishonest case | judgement |
|---|---|---|---|---|
| 9740-9752 (verdict-path condition, not a counter) | `expect_space` label swap, armed by the explicit key or by a name fragment | M: `AUDIT SPACE A` plain space, GREEN; `AUDIT SPACE D` explicit key with a wrong expectation, RED | M: `AUDIT SPACE C` name-armed, plain-space expectation that is FALSE, reads GREEN | **false-RED source AND a green machine.** `AUDIT SPACE B` is an honest plain-space cell whose name carries the fragment: RED. The 3 live armed cells (`flip_j1`) are written in flipper space, so the swap is right for them, but **their controls are not armed** (different names) and so compare the other side: all 3 controls read RED, one via `CONTROL BROKEN` (flipj1.log) |
| 1930-1945 | a cell declaring `expect: {}` charged for "declared an expect and returned without checking one" | S: the empty form is skipped by the new check | - | the fix is in the tree; the measurement is blocked because my PF27 file was refused for the list-form cell. UNPROVEN |
| 9377 | a list-form expect item without `==` | unreachable: the loader refuses every list-form expect at scenario level (row A) | - | dead code behind the loader refusal; the two sites disagree about the accepted form |
| 9782 | PARTLY BLOCKED (some keys unreadable on this tree) | M: `blocked_by_engine=0`, no fire | - | honest side proven; dishonest unproven |
| 9809, 9835, 9862 | `--control` hole: a flipped expectation the evaluator accepted | not run with `--control` here | - | unproven both ways |
| 9989 | a claim re-read after the fact (LATE ROUTE) | M: `late=0` every log | - | honest side proven; dishonest unproven |
| 10011-10012 | a cell with no claim at all (UNASSERTED) | M: cells with expects, `unasserted=0` | - | unproven dishonest side |
| 1997 | a prompt still open at scenario end (except msg 22) | M: `open_prompt_charged=0`, `open_prompt_exempt=0` | S: fires with `PROMPT LEFT OPEN, NOT A DEAD CARD` (register measured it on `ctl_0024`) | honest side proven; dishonest side from the register's log, not mine |
| 2069 | UNASSERTED is not absorbable by `expect_guards` | - | - | unproven |
| 2135 / 2146 | nothing ran / nothing asserted | M: `executed=3 asserted=3`, no fire | - | unproven dishonest side |
| 8028 | a cell that never went idle (cell budget) | M: `over_budget=0` | - | unproven dishonest side |
| 8970 | a `field` query whose zone part is not an index | M: no fire | - | unproven |
| 9301-9337 | BOARD NOT LOADED (declared cards only in the deck / wrong zone / empty hand) | M: no fire on placed boards | S: fires by name | legitimate fixture guard |
| 9441 / 9459 | MODE MISMATCH (asked for joey, got yugi) | M: `MODE requested=yugi got=yugi`, and the Joey adapter identity line | - | honest side proven; dishonest unproven |
| 10677 | `extra_cards.json` has no row for the spell | M: no fire | - | unproven |

## What is fixed before what

1. **8116 + 7933 (no-dialog flip family).** Measured: 3 of 3 armed `flip_j1` cells RED on `NO AUTO DIALOG`, `flip_j1` reads 0 passed, 4 rejected, 3 controls broken. Entry 60's fix branch (`f921c89`, driver `5f2dbcdf`) is the intended repair; before/after on `flip_j1` is the next measurement.
2. **9740 (name-armed swap).** Measured: honest plain-space cell RED, false plain-space cell GREEN. Arm on the explicit key only (entry 61's rule), and arm the control with the same key.
3. **485-495 (list-form expect refused, whole file).** Measured: `flip_427_own.json` never runs; 10 cells in 2 files. Either accept the list form the evaluator documents, or remove the form from `_norm_expect` and convert the 10 cells. Never leave the two sites disagreeing.
4. **7929 (`answers` charged on an `auto_dlg` act).** Measured on a purpose-built cell; 0 corpus cells today, so latent, not live.
5. **10544 / 10558 / 10565 (declare-picker row charged as a fallback).** Static + entry 51; corpus exposure measured 0 because the end-of-act pump labels the row. Low priority, same one-argument fix.

## Remaining work

- Before/after on `flip_j1` (and the 34-cell no-dialog population) on entry 60's fix tree `f921c89`.
- A dishonest-side run for: 426, 1824/1894, 9782, 9809, 9989, 10011, 8028, 9301, 9441, 2135/2146.
- A PF27 measurement with a dict-form empty expect and no marker (my file was refused for the list-form cell first).
- A `--control` run for 9809/9835/9862.

## Fixes landed on this branch, with before and after

Driver after the five changes: md5 `8b9636d92b2905d0a2ea004ada3789b3`, 12,280 lines, on top of `f3c7dad`.
"Before" is always the same cells on `14e14194`.

| change | before (14e14194) | after | cells / logs |
|---|---|---|---|
| D. entry 60 cherry-picked (`f921c89`), with one lineage adaptation: it appends `_sc_name` inside `_note_dlg_use`, and on this tree `_sc_name` is a local inside `_run()` - the member is `_sc_cur` (set from the same value at 1793). Without the adaptation the driver does not parse | `flip_j1`: `judged_passed=0 judged_rejected=4 controls_broken=3`, exit 1; `AUDIT NODLG B` RED with `NO AUTO DIALOG` | `flip_j1`: `executed=7 record=7 judged_rejected=0 controls_broken=0`, `DLG UNEXERCISED cells=7`, exit 0; `AUDIT NODLG B` RECORD | flipj1.log -> after_flip_j1.log; audit_a.log -> after_audit_guards_a.log |
| A. `expect_space` armed by the explicit key only | `AUDIT SPACE B` (honest, plain space, name carries the fragment) RED; `AUDIT SPACE C` (false, name carries it) GREEN | B GREEN, C RED; A and D unchanged (GREEN, RED) | audit_a.log -> after_audit_guards_a.log |
| A, fixture side: the 3 `flip_j1` cells and their 4 controls declare `expect_space` | cells armed by their name, controls not armed: all 3 cells RED on their expects when the name no longer arms them (flipj1_after60.log), 2 controls `CONTROL BROKEN` | 3 cells RECORD with `EXPECT SPACE:` printed, 4 controls `CONTROL OK` | flipj1_after60.log -> after_flip_j1.log |
| B. `answers`/`answer` not charged on an `auto_dlg` act that declares `jdlg` | `AUDIT DLG C` 2 guards, one of them `does not read 'answers'` | 1 guard; the wrong-key line is gone. The cell is still RED on a genuine `PUMP GAP` - it also declares `answer_now`, which answers its only dialog, so `answers` really was unused. A cell that proves B's green needs an `auto_dlg` act that also opens a custom prompt; not built | audit_a.log -> after_audit_guards_a.log |
| C. the picker branch names its source at 10544 / 10558 / 10565 | no red-before cell exists in the corpus (the branch is reached only when a declare dialog opens inside a native resolution) | neutral where it can be measured: `hero3_ss2` GREEN, guards=0, same `DECLARE pick 1 of 2` line before and after | hero3.log -> after_hero3_ss2_3273_3271.log |
| 3. the list form of `expect` accepted, not deleted | `flip_427_own.json` refused whole: `EXPECT FIELD MALFORMED`, rc=2, nothing ran | 2 cells executed, both GREEN, exit 0; `p20_flip.json` is the other file in this class | flip427.log -> after_flip_427_own.log |

### What the fixes did not close, and one prediction that did not hold

- **The missing-jdlg guard (7933) still makes an honest no-dialog cell red.** `AUDIT NODLG C` (`auto_dlg`, no `jdlg`) is RED with 2 guards after the fixes. So the inversion is half closed: declare the answer and the cell is RECORD, do not declare it and the cell is RED, and the cheapest green is still to drop `auto_dlg` entirely (`AUDIT NODLG A` GREEN, proving nothing). The open list's item 1 is still open.
- **Entry 60's prediction that the six controls "lose only the guard and read GREEN" does not hold here.** The four `flip_j1` controls read RECORD, because the unexercised-declaration reason applies to a control cell too. They do lose the guard and they do read `CONTROL OK`; they are not counted as passes. That is a finding about entry 60's stated expectation, not a regression: before the fix they were `CONTROL BROKEN`.

## The two doors for an empty declaration (closed on this branch)

`_count_declared` counted a list-form `expect` as one claim whatever its length, and a dict-form one by key, so the same
empty declaration reached two different doors. Measured on `audit_guards_empty.json`:

| cell | before (`8b9636d9`) | after |
|---|---|---|
| `"expect": {}`, no marker | PF27 `FIXTURE REJECTED ... declares no claim in any counted form`, nothing measured | unchanged |
| `"expect": []`, no marker | ran, `UNASSERTED`, bucket `NO_DECLARED_CLAIM`, exit 1 (empty_before.log) | PF27 rejected, the same message as the dict form (after2_audit_guards_empty.log) |
| `"expect": {}` + `record_only` + reason | RECORD, no guard | unchanged |

The list form now counts by item, so `["p1.lp==7200"]` is still one claim and `[]` is none. Neither list-form file moved:
`flip_427_own` 2 of 2 GREEN exit 0, `p20_flip` 7 of 7 GREEN exit 0 (after2_flip_427_own.log, after2_p20_flip.log).

## Open list after the fixes

1. **Driving is punished unless you declare a key the card never uses.** On a flip that asks nothing (3065), all three
   measured on the patched driver:
   - drive + `jdlg` declared -> RECORD (`DLG UNEXERCISED`): the effect resolved, the expect passed, and the cell still
     cannot be a pass;
   - drive + nothing declared -> RED on the missing-jdlg guard (7933), 2 guards, on a cell that drove and measured
     correctly;
   - no drive -> GREEN, and here that green is a **legitimate measurement**: the flip resolved during `_idle`, the GY card
     went back into the deck, and the expect moved with it (`before ... gy=[2901] deck=36` -> `after ... gy=[] deck=37`).
   **Do not delete that no-drive green; it is not the fake one.** What remains is the middle case: an honest driven cell
   can be neither a pass nor green unless it stays undriven, and staying undriven only works for effects that need no
   answer (one that needs one reads `PROMPT LEFT OPEN`). Not closed here.
2. **B's end-to-end cell is not built.** B removes the charge for `answers`/`answer` on an `auto_dlg` act that declares
   `jdlg` (measured: `AUDIT DLG C` 2 guards -> 1, the wrong-key line gone). The green end of B needs an act that opens a
   native dialog and a custom prompt, so both keys are consumed; that shape depends on the adapter work and is deferred.

A correction to an earlier draft of this file: I first wrote the no-drive case as "GREEN and proving nothing". That was a
reading of the cell name, not of the log - the board moved and the expect was earned. The corrected statement is the one
above.
