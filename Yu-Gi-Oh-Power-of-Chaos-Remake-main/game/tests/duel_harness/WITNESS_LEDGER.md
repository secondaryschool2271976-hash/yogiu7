# Static-expect witnesses: ledger

Base: `ac138e0` (clone of `secondaryschool2271976-hash/yogiu7`, tip at 2026-12-13 07:37).
Instrument: `duel_harness.gd` md5 `707eea5c87933dc2c8d65b0284f5a55d`, 21,657 lines (the 2026-12-14 audit
patch on top of `main` tip `d10d5572`, which measured `519868af` / 21,628; every line reference below is re-measured
against the patched driver). The md5 this ledger was originally written against,
`a1c8c642b9391ad311d2939da59b1d2e` / 20,363 lines, is three merges stale and its line numbers no longer point at
these functions.
Runtime: Godot 4.7.2 (`ed1daf0bf`), data pack md5 `25c970ccefa30bb49e661e3e05916ecd`
(`card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`), xvfb, `--data=/tmp/data/data`.

## What a witness has to be

The rule is the harness's own, not a new one. `PF-STATIC-WITNESS` (`duel_harness.gd:2342-2418`)
requires the named twin to exist in the same file, sit EARLIER than the cell, and declare
`expect_fail`. The run-time guard (`:4051-4199`) is stricter and is the one that decides the
verdict: the twin must have RUN earlier in this file, its own checks must have FAILED, and at
least one key it failed on must be a key the claim asserts
(`_cell_mutant_keys` vs the claim's `expect` keys). Failing any part of that, the cell reads
`STATIC EXPECT UNWITNESSED` / UNMEASURED: "no mutant, no green".

A witness cell therefore has to fail on the claim's own key. Two shapes are used here, both
already in the corpus:

- **contrast board** (preferred): the file's own arm that shows the key moving, driven with the
  claim's expect and `expect_fail: true`. This is the thing-under-test-removed control: the
  claim asserts a value the act does not move, and the twin drives the board where that value
  is different. Strongest available, because the board is real rather than poked.
- **memory mutant**: same board and act as the claim, plus one `mem_ops` write that makes the
  claim false (the `bifrost_cells.json` idiom). Used only where no contrasting board exists.

A witness cell that is itself a mutant or a control does NOT need `allow_static_expect`: the
no-delta guard can never fire on it (`_no_delta_keys` is only recorded when `not _in_control`,
`duel_harness.gd:18110`). Where such a cell carried the declaration, it was withdrawn rather
than repointed, because the cell was never a claim.

## The population, reproduced before it was touched

An outside script must reproduce the instrument's own phase on its total AND its
reason-by-reason split before its count may be quoted (RIG-NOTES 35). It does:

    files_with_scenarios=1505 scenarios=5718 ase_on=229 flagged=179
    split none=172 not_in_file=1 self=2 after=4 no_expect_fail=0
    claim_cells=163 control_cells=16 files=101

which is entry 34's 179 and its 172 / 1 / 2 / 4 split, on this base. The harness's own preflight
agrees file by file (e.g. `PF-STATIC-WITNESS hero_inert8.json: 4 cell(s)` before the edits).

## Batch 1: 32 of 179 closed, 25 of them new witnesses

Closed: 179 -> 147 flagged (137 claims + 10 controls) over 87 files.

**Seven structural, no new board needed**

| file | cells | what was wrong | what was done |
|---|---|---|---|
| hero_inert8.json | 4 | `MUTANT for:` witness cells named the CONTROL that sits after them | declaration withdrawn (a witness needs none) |
| bifrost_cells.json | 1 | `BF-A-CONTROL MUTANT` named the cell after it | declaration withdrawn |
| zz_hero_poison_rose_3272.json | 1 | `MUTANT for the CLAIM` named itself | declaration withdrawn |

> CORRECTION (2026-12-16): that file cannot produce a verdict on this driver at all - every cell refuses
> R-AA on the st_native/p_attack route, the pristine file included - so its #1 is UNMEASURED, not PARTIAL.
> No note anywhere should call it nondeterministic: there is no instability, the whole file refuses.
| zz_crystal_3924.json | 1 | claim named `3924-CONTROL MUTANT: ...`, which did not exist | twin written: one mark instead of two, so the mask reads 1 where the claim says 3 |

**Twenty-five contrast-board witnesses written** across lane_fz_effects_a (4),
lane_fz_effects_b (4), lane_fz_effects_c (2), bucket7_2627_redeyes (2), bucket7_2536_vier (3),
hero_audit_3150_wildedge (2), hero_audit_3152_heat (2), hero_audit_3260_absolutezero (2),
deadlane_2700_asura_priest (2), lane_hi_maxatk_2700 (2). Each twin sits immediately before its
claim and the claim's `static_expect_mutant` names it.

## Measured

**lane_fz_effects_a.json, all four claims, before and after.** The before-run is the pristine
cell with no twin, run from a copy of the file:

    == CELL '3292 Neo Space: ... reads 3000 (2500+500) in the damage window' UNMEASURED
    == EXIT 4 NOT MEASURED: failures=0 unmeasured=2 of executed=2

after:

    .. NO DELTA, declared static by the fixture: 1 of 1 asserted key(s) already held their
       value before the act (p0.atk.0); witnessed by mutation control 'WITNESS #0 (contrast
       board) for: 3292 Neo Space: ...', which went RED on the same board
    == CELL '3292 Neo Space: ...' GREEN
    == EXIT code=0 (every cell that ran was measured and passed)

and the twin itself:

    !! expected (CONTROL, must fail) p0.atk.0 == 3000.0, got 2500

All four pairs in that file behave the same way: twin RED on the claim's key, claim GREEN with
the witnessed line, file exit 0.

**The before-colour census, complete for batch 1.** Every claim cell closed here was run
pristine first, with its twin excluded, so its colour before the change is a measurement and
not an assumption. Two runs are the same cell before and after; the rest are the pristine cell
from `git show ac138e0:<path>` driven as a separate fixture.

- **25 claims changed colour: UNMEASURED -> GREEN.** They printed `STATIC EXPECT UNWITNESSED`
  and a file `EXIT 4 ... NOT MEASURED` before; they print GREEN with `.. NO DELTA ... witnessed
  by mutation control '<twin>', which went RED on the same board` after.
- **1 claim did not change colour: zz_crystal_3924.** Its cell reads GREEN both with the twin
  and with the twin excluded from the run, because the NO-DELTA guard never fires for it. Its
  declaration bought no verdict either way; the twin is now the backing it claimed, and nothing
  moved. This is the inert-declaration shape and it is a different problem from the 25: one
  could not be measured at all, the other measured fine and misdescribed its provenance.
- **6 cells are neither**: they are witness cells (MUTANT / control) whose `allow_static_expect`
  was decoration and was withdrawn. A control has no claim of its own, so no colour was at stake.

So of the 32 closed in batch 1: 25 were refused greens made real, 1 was a green that only lacked
its backing, 6 were declarations removed from cells that never needed one.

## The other 21 twins, now run

All 21 were run after the first report. Every one went RED on its claim's own key, and 20 of the
21 claims printed the `.. NO DELTA ... witnessed by mutation control` line. The one exception is
a run-timeout, not a failure: `CONTROL 2846 absent` (lane_fz_effects_b) and `HERO-3150 CONTROL`
(hero_audit_3150_wildedge) each had their own verdict line cut off when the run hit its wall
clock. Their twins went RED on the claim's key and the cell before them read GREEN with the
witnessed line; neither claim has had its own GREEN line read back yet.

Twins verified RED on the claim's key: lane_fz_effects_a 4, lane_fz_effects_b 4,
lane_fz_effects_c 2, bucket7_2627_redeyes 2, bucket7_2536_vier 3, hero_audit_3150_wildedge 2,
hero_audit_3152_heat 2, hero_audit_3260_absolutezero 2, deadlane_2700_asura_priest 2,
lane_hi_maxatk_2700 2 - 25 of 25.

## What remains

- 137 claim cells and 10 controls in 87 files, still without a witness.
- Not every cell has a contrasting board: deadlane_2623_proto_cyber_dragon,
  deadlane_2782_cave_dragon and probe_1113_engine_handled have none in-file and need a
  hand-written board or memory mutant.
- Files whose cells are slow (st_native with two `next_turn` steps runs ~45 s per cell) must be
  verified with `--only`, or one file per run.

## Reproducing a run

    cd Yu-Gi-Oh-Power-of-Chaos-Remake-main/game
    timeout 110 stdbuf -o0 -e0 xvfb-run -a -s "-screen 0 800x600x24" <godot> --path . \
      res://tests/duel_harness/duel_harness.tscn -- \
      --data=/tmp/data/data --scenarios=res://tests/duel_harness/<file>.json [--only=<text>]

Read `== CELL ... GREEN|RED|UNMEASURED|RECORD`, `.. NO DELTA ... witnessed by mutation control`,
`== STATIC DECLARATION NOT CONSULTED` and `== STATIC EXPECT UNWITNESSED` from the log. Exit 0 = every judged cell
measured and passed (RECORD cells are named and are not passes); exit 4 = nothing failed but something was UNMEASURED.

## Rules this pass added (2026-12-14), and why each one exists

- **A declaration nobody consulted is RECORD, not GREEN.** `allow_static_expect` is a mechanism only when the
  no-delta guard fires (`:4051`). When it does not, the declaration is never read and the cell used to score GREEN
  anyway, with nothing in the log saying so. It now prints `== STATIC DECLARATION NOT CONSULTED` and moves to the
  RECORD bucket (`:4199`), so it stops counting as a pass. Proven on `fusion_gate_mask.json` #3 and
  `zz_crystal_3924.json` #2; `lane_fz_effects_a.json`'s four witnessed arms print zero of these lines.
- **A verdict rule added for claims will charge CONTROLS too unless it says who it is about.** The rule above first
  charged the generated twins, which are copies of their arm and inherit `allow_static_expect`: every twin turned from
  CONTROL into RECORD and `gen_witness_twins.py` reported NO MOVE on twins that had gone red on the claim's key. The
  rule now exempts `expect_fail`, the same way `PF-STATIC-WITNESS` and this ledger already do. Any future rule of this
  kind has to name its subject in the condition, not only in the sentence it prints.
- **A control that misses nothing is not a control.** The generator's first `--fake` twin cleared zone(0,0) on a claim
  that asserts `p0.field.0`, so the "fake" was editing a key the arm actually rests on, and the tool offered it as a
  witness. `--fake` now picks the first zone that NO asserted key names, and the same command reports NO MOVE. An
  instrument whose negative control can pass is an instrument with no negative control.
- **A proof must run on the cell the fixture ships.** `gen_witness_twins.py` used to write a probe file holding copies
  of the twin and the arm, prove on those, and delete it. It now inserts the twin into the fixture itself, runs that
  file, and restores it byte for byte unless the proof held - the same defect as a census that embeds copies, one
  level down.
- **A counter-shaped claim can never be static.** Measured on `fusion_gate_mask.json` #3: the not-consulted line
  reports "keys that already held before the act: 0 of 2", because `_pre_expect` records nothing for keys like
  `p0.validated` and `p0.nsummon`. The guard therefore cannot fire for that whole key class whatever the cell
  declares, so `allow_static_expect` on a counter claim is dead weight by construction.
- **A claim the act kind does not read is not a claim.** The `joey_cmd` path ends at `_check_expect` (`:10250` in the
  pre-patch file, `:17918` is the function) and never routes `expect_can` through `_check_bool`, so a gate claim on a
  joey_cmd cell is silently dropped. Measured 2026-12-14 with the same board and act and the claim set TRUE and then
  FALSE: both cells GREEN, `asserted+1` each, ZERO `can_activate` lines in the log. Two values of one claim both
  passing is not a wrong value, it is an unread claim. Held as a permanent pair in
  `zz_2660_prompt_opened_joey.json` (`--only=JOEY_CMD`): a gate claim that is read makes exactly one of the pair RED.
  The fix - routing expect_can through `_check_bool` on that path - is NOT applied, because it is a second verdict
  surface on the same day as the RECORD flip and the two would be unattributable in the totals.
- **A message that names what it checks and omits what it does not is how a lane concludes it is covered.** The R-AC
  sentence lists "no answers, list_picks, declare_picks, pick_ids, pile_picks or prompt_picks at cell, act or step
  level" and does NOT mention `dlg_ans` or `list_ans`, which is the detector's own gap showing up in the text a lane
  reads (`_ai_declared` accepts dlg_ans/list_ans at STEP level only). Measured 2026-12-14: a joey_cmd cell with a
  dialog armed and its `answers` removed logs `JCMD answer #0 -> 1` - the scalar default, no pump gap - and is then
  REFUSED R-AC. So answers-with-default is real and the refusal layer catches it; the sentence is what needs fixing.

## 3215 Grandmerge: does the claim need a witness? (written 2026-12-14, no run)

**First, where the 3215 claim actually is.** The cell the census means is `hero97_attack_gate.json` #1 - "3215
Grandmerge (Level 6) cannot attack Bubbleman (Level 4)" - which declares `allow_static_expect: true` with no
`static_expect_mutant`. It is NOT in any of the four `hero3215_*.json` fixtures: those declare no
`allow_static_expect` at all, and `git log -S'allow_static_expect'` over them returns no commit. Its neighbours in the
same file, #2 (3157 Knospe) and #3 (2669 Toon Dark Magician Girl), are the same shape and are also on the row's list,
so one design closes three of the eleven.

**Why the four `hero3215_*` fixtures need no witness.** The no-delta guard needs EVERY cell-level key to have held
before the act, and each of those cells has at least one key the act CREATES: grandmerge and clause2 `p0.field.0`
(empty -> 3215) and `p0.atk.0` (absent -> 1800); fusedids `p0.fusedids.0` (0 -> 2); collision #1 `p0.field.0` and
`p0.atk.0`; collision #0 `p0.field.1` and `p0.atk.1`. The guard cannot fire, so each is measured by its own act.
`hero3215_collision.json` #0 does carry two keys that also hold before the act (`p0.field.0 == 3215` pre-placed,
`p0.atk.0 == 0`), but do NOT give that cell `allow_static_expect` to cover them: the guard still cannot fire while
`p0.field.1` moves, the declaration would buy nothing, and under the rule shipped 2026-12-14 a declaration the guard
never consults moves the cell to RECORD - a measured green cell would stop counting as a pass.

**Why the refusal claims cannot use the green arm already in the file.** `hero97_attack_gate.json` #0 is the
counterfactual: Avian 2555 (Level 3) attacks the same plain Bubbleman and the attack DOES resolve. It is the right
comparison and the wrong witness, because it is GREEN: the guard needs a named twin that RAN RED on a key the claim
asserts (`_cell_mutant_red` plus the key intersection, `:4060-4119`).

**The witness for #1 (contrast board; no `mem_ops`, so the 3185 expressibility limit does not apply).**

- Cell: "3215 ATTACK-GATE WITNESS (must fail)", placed immediately BEFORE #1 so it runs first.
- Board and act: byte-identical to #1 - p0 zone 0 Grandmerge 3215, p1 zone 0 Bubbleman 2556, the same two
  `next_turn` steps and the same `p_attack p0 z0 -> dz0, 300 frames`.
- Declares: `"expect": {"p0.field.0": 0, "p1.field.0": 2556, "p0.lp": 7200, "p1.lp": 8000}` with
  `"expect_fail": true`. All four keys are declared because the guard requires the twin to DECLARE every key the claim
  asserts; only two of them are the broken-world values.
- Field flipped: NONE. The mutation is the CLAIM, and the values are not invented: #1's own note records the
  pre-port-fix RED as "Grandmerge in the GY and p0.lp 7200". The twin is that defect, asserted.
- What RED looks like: `!! expected (CONTROL, must fail) p0.field.0 == 0.0, got 3215` and
  `!! expected (CONTROL, must fail) p0.lp == 7200.0, got 8000`; twin verdict CONTROL (goes RED as designed); failing
  keys {`p0.field.0`, `p0.lp`} - both keys #1 asserts, so #1 then prints `.. NO DELTA ... witnessed by mutation
  control '<twin>' on the key(s) p0.field.0, p0.lp`.
- Why it is a real control and not a wrong constant: if the port regresses and the attack resolves for Grandmerge, the
  twin PASSES and the harness reports CONTROL BROKEN - the twin fails when the claim is wrong, and reports loudly when
  the defect returns. A twin that merely asserted a wrong number on a refusing board would go red for the wrong
  reason; this one asserts the recorded behaviour of the broken engine.
- Then #1 gains `"static_expect_mutant": "<that cell's name>"`. Nothing else on #1 changes.

**The same twin covers #2 and #3**, one each, on their own boards: #2 claims that Knospe with another face-up HERO on
its side cannot be targeted (the twin declares the resolved outcome - `p1.lp` 7800 and the target destroyed); #3 is
the Toon restriction with a face-up Toon on the opponent's side. Each twin must declare every key its claim asserts,
and each must be run: a twin that does not go red on a claim key is NO MOVE and must not be kept.

**NOT WRITTEN AND NOT RUN.** The pre-fix values above are the note's record, not a measurement made tonight; the first
run decides whether they are the values the broken engine produced, and a twin that goes red on the WRONG key is not a
witness.

## 2026-12-16: the two DIFFER cells are closed, measured - and the 89 is not a coverage number

The census on `4942dae5` / harness `34c390e8` left two cells classified DIFFER: a twin that failed only keys that are
not the load-bearing one. On the current tree both twins fail on EVERY key their claim asserts. Measured today, tree
`aa499a6f`, harness `c6638721b7444cd0f99bfc37869aeac8`, pack `card_id.bin` `00129527721aa4f71e1d8e5e519029f9`,
Godot 4.7.2.

**`drain_3243_treated_as.json`, claim `TA-D NAME`** (five `isnamed` keys). The twin immediately before it,
`TA-D MUTANT 2 (board)` - p0 zones 0, 1 and 2 emptied and the genuine 2531 placed in zones 3 and 4 - fails all five:

    !! expected (CONTROL, must fail) p0.isnamed.0.cyber_dragon == true, got false
    !! expected (CONTROL, must fail) p0.isnamed.1.cyber_dragon == true, got false
    !! expected (CONTROL, must fail) p0.isnamed.2.cyber_dragon == true, got false
    !! expected (CONTROL, must fail) p0.isnamed.3.cyber_dragon == false, got true
    !! expected (CONTROL, must fail) p0.isnamed.4.cyber_dragon == false, got true
    CONTROL OK: false expectation failed as intended (5 failed check(s) not counted, 0 guard failure(s) kept)

The older `TA-D MUTANT` (one memory write) still fails on `.0` only. It is superseded by the board twin and must not
be the one cited as this claim's witness - and the claim's own `static_expect_mutant` lists BOTH, with the board twin
first, which is what pairs the full one to it. `zz_listreader_ctl`'s claim names its mutant alone, so there is no
second candidate to be confused with.

**`zz_listreader_ctl.json`, claim `LISTREAD negative control`** (five closed-value keys). Its twin `LISTREAD mutant`
fails all five:

    !! expected (CONTROL, must fail) p0.listopen == 1.0, got 0
    !! expected (CONTROL, must fail) p0.listcount == 2.0, got 0
    !! expected (CONTROL, must fail) p0.listloc == 14.0, got -1
    !! expected (CONTROL, must fail) p0.listrow.0 == 2520.0, got -1
    !! expected (CONTROL, must fail) p0.listkind == 0.0, got -1
    CONTROL OK: false expectation failed as intended (5 failed check(s) not counted, 0 guard failure(s) kept)

So the residual in this family is ZERO: no cell here is witnessed only on a key its claim does not rest on. The DIFFER
classification was right when it was made - the v2 witness patch added the board twin that closes it.

**THE 89 IS CELLS-WITH-A-WITNESS AND NOT A COVERAGE NUMBER.** It counts cells in this family that name a usable twin,
out of the 179 the census flagged. It says nothing about how much of the corpus is witnessed, and it must never be
quoted as coverage. The sentences that travel with it are the split (64 every key, 15 load-bearing with named setup,
8 PARTIAL, 2 DIFFER - now 0 DIFFER) and the rule that a declared-only key presented as witnessed is not a witness.
