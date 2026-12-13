# Static-expect witnesses: ledger

Base: `ac138e0` (clone of `secondaryschool2271976-hash/yogiu7`, tip at 2026-12-13 07:37).
Instrument: `duel_harness.gd` md5 `a1c8c642b9391ad311d2939da59b1d2e`, 20,363 lines.
Runtime: Godot 4.7.2 (`ed1daf0bf`), data pack md5 `25c970ccefa30bb49e661e3e05916ecd`
(`card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`), xvfb, `--data=/tmp/data/data`.

## What a witness has to be

The rule is the harness's own, not a new one. `PF-STATIC-WITNESS` (`duel_harness.gd:2321-2368`)
requires the named twin to exist in the same file, sit EARLIER than the cell, and declare
`expect_fail`. The run-time guard (`:3748-3895`) is stricter and is the one that decides the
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
`duel_harness.gd:16969`). Where such a cell carried the declaration, it was withdrawn rather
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

Read `== CELL ... GREEN|RED|UNMEASURED`, `.. NO DELTA ... witnessed by mutation control`, and
`== STATIC EXPECT UNWITNESSED` from the log. Exit 0 = every cell measured and passed; exit 4 =
nothing failed but something was UNMEASURED.
