# Fixture-measurement lane, 2026-12-06 (notes only, no corpus edits)

Base: 48eab53 + record_only_review_154_full-b80c4320.patch (md5 e7497b0b...). Fixtures branch origin/record-only-fixtures, tip 51e0a3d4 (was b43dd45). Driver md5 1a30576981d6dd1ac4ae5da8cb87742e. Table file md5 7361afd58ab907b73e0fd3e057ff1b7a, unchanged from the 154 cut.

## Counts at head 51e0a3d4 - one set, a read and not a memory

The bounded set is the 42 claim cells of the 147-row table (19 verified GREEN + 1 measured RED + 22 decided-not-applied at the 154 cut). Read taken 2026-12-07 at 51e0a3d4: all 147 table rows parsed, and each of the 42 claim rows checked against its own fixture at that commit.

**29 GREEN / 2 RED / 11 held / 42 total.**

- GREEN: the 19 at the cut, plus 10 of the 22 decided rows now applied and measured green.
- RED: row 116 (2626 Reactor Slime, product finding, red at the cut) and row 7 (bth answer-yes, measured red: 77 stays on the field).
- Held, 11: rows 36, 37 (god_bth_core, instrument), 59 (jam, driver gap), 102 (ss_3046_3071_joey, table defect), and 109, 117, 118, 124, 126, 127, 132 (not yet measured).

Correction, 2026-12-07: an earlier version of this note said "29 GREEN / 2 RED / 8 held / 3 closed". That line double-counted the three closed cells (2882, god1, god1s) inside the 29 GREEN and left rows 36, 37 and 102 out of the held bucket, so it summed to 42 only by that double count. The read above replaces it; quote that.

## Per-cell evidence, each line from a run

- Row 35 (god1s): own run 2026-12-06. AFTER P1 field {0: "2500@4000"} gy=[81,81,81]; CELL GREEN asserted+4; census executed=1 judged_passed=1.
- Row 38 (god_bth_joey Obelisk): own run 2026-12-06. AFTER P1 field {0: "2500@4000"} gy=[81,81,81]; CELL GREEN asserted+1. As written the cell had returned a clean RECORD with 2500 still in hand - no prompt, no guard - because the act carried no position and joey_hand_action defaults to a Set, which a god card cannot do.
- Row 39 (god_bth_joey Slifer 2502): own run 2026-12-07 (--only=2502). AFTER P1 field {0: "2502@3000"} gy=[81,81,81]; CELL GREEN asserted+1; exit judged=1 record_only=0 failed=0 cells_read=1 record_red=0, code 0. It had also been judged inside the row-38 file run on 2026-12-06 (exit judged=2 failed=0), but that run's per-cell line was cut from the captured output, so it is re-run here rather than inferred.
- Row 46 (god_ra_joey): own run 2026-12-06. AFTER P1 field {0: "2501@15100"} gy=[81,81,81] lp=100; CELL GREEN asserted+1. Ra measured: 15100 ATK and P1 paying 7900 LP for the summon.
- Row 47 (god_set_joey): run verdict 2026-12-07 at the corrected claim {p1.field.0: 81, p1.hand.has:2500: true}. AFTER P1 hand=[2500, 2522, 2521, 2521] field {0: "81@2400", 1: "81@2400", 2: "81@2400", 5: "2521(fd)"}; CELL GREEN asserted+2; exit code 0. The 2026-12-06 run was at the table's claim (field 0 = 0) and that assert failed; the claim was then corrected to 81, the fixture's own declared jplace. Until this run the GREEN was a re-read of the old board against the new claim; it is now a run.
- Row 59 (jam tribute-via-tokens): HELD, driver gap. The act returns with the board unchanged (21 in hand, field 1923/1923, grave empty) and a two-button summon dialog left open, so the tribute summon never happens; answering the dialog changes nothing.

## Commit hygiene

2882 (ss_c16_e.json) now has its own commit: 51e0a3d4, which names the cell and adds a provenance note to the fixture. Before it, the claim rode inside 6868a915 "patch baseline", the single commit that applied the whole patch, and nothing named the cell. Re-run at 51e0a3d4 with the note in place: CELL GREEN asserted+2, exit code 0.

## Battle probes

Temp copies, read at JB f29, turn_hi 2, ui_target true, frames 40, claims flipped to the declared owner:
ojama_plain_joey [1],[2],[4],[5] and ojama_plain_joey_dlg [0],[1]: all GREEN, 4 asserts each, none vacuous. _dlg identical to plain.
The four ojama_joey_battle repairs are a judged-file repair and change no review-table count.
Frame cap: 40 frames measure the same board as 200 (about 40s vs about 2 min).

Patch md5s: notes4 73efe72e..., atk fe1d85b5..., flip 0fb02679..., 107 apply 981b10bb..., notes5 be6ad8bee287f2d9a7f10ea323cc8e81.
