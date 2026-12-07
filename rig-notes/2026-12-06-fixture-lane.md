# Fixture-measurement lane, 2026-12-06 (notes only, no corpus edits)

Base: 48eab53 + record_only_review_154_full-b80c4320.patch (md5 e7497b0b...). Lane tree HEAD b43dd45 (fixtures branch origin/record-only-fixtures; patches carried as message attachments).

## Counts at head b43dd45 - one set, a read and not a memory

The bounded set is the 42 claim cells of the 147-row table (19 verified GREEN + 1 measured RED + 22 decided-not-applied at the 154 cut). Read taken 2026-12-07 at b43dd45: all 147 table rows parsed, and each of the 42 claim rows checked against its own fixture at that same commit.

**29 GREEN / 2 RED / 11 held / 42 total.**

- GREEN: the 19 at the cut, plus 10 of the 22 decided rows now applied and measured green.
- RED: row 116 (2626 Reactor Slime, product finding, red at the cut) and row 7 (bth answer-yes, measured red: 77 stays on the field).
- Held, 11: rows 36, 37 (god_bth_core, instrument), 59 (jam, driver gap), 102 (ss_3046_3071_joey, table defect), and 109, 117, 118, 124, 126, 127, 132 (not yet measured).

Correction, 2026-12-07: an earlier version of this note said "29 GREEN / 2 RED / 8 held / 3 closed". That line double-counted the three closed cells (2882, god1, god1s) inside the 29 GREEN and left rows 36, 37 and 102 out of the held bucket, so it summed to 42 only by that double count. The read above replaces it; quote that.

## Per-cell evidence and its limits

- Row 35 (god1s): own run. AFTER P1 field {0: "2500@4000"} gy=[81,81,81]; CELL GREEN asserted+4; census executed=1 judged_passed=1.
- Row 38 (god_bth_joey Obelisk): own run. AFTER P1 field {0: "2500@4000"} gy=[81,81,81]; CELL GREEN asserted+1. As written the cell returned a clean RECORD with 2500 still in hand - no prompt, no guard - because the act carried no position and joey_hand_action defaults to a Set, which a god card cannot do.
- Row 39 (god_bth_joey Slifer 2502): judged in the same file run as row 38. That run's own exit line reads judged=2 record_only=0 failed=0 cells_read=2 record_red=0, exit 0, so both cells were judged and neither failed; row 39's individual AFTER line was cut from the captured output.
- Row 46 (god_ra_joey): own run. AFTER P1 field {0: "2501@15100"} gy=[81,81,81] lp=100; CELL GREEN asserted+1. Ra measured: 15100 ATK and P1 paying 7900 LP for the summon.
- Row 47 (god_set_joey): GREEN is a claim correction against the same run's board, not a second run. The run measured field 0 = 81 with 2500 still in hand; the table's claim (field 0 = 0) contradicted the fixture's own jplace of three 81s, so the claim was corrected to 81 and the run was not repeated at the corrected claim.
- Row 59 (jam tribute-via-tokens): HELD, driver gap. The act returns with the board unchanged (21 in hand, field 1923/1923, grave empty) and a two-button summon dialog left open, so the tribute summon never happens; answering the dialog changes nothing.

## Commit hygiene

2882 (ss_c16_e.json) has no commit of its own. That file's only lane commit is 6868a915 "patch baseline", the single commit that applied the whole patch. The cell's green is a run of this lane (P0 field {0: 2882, 1: 1920}), but the fixture delta never got a named commit.

## Battle probes

Temp copies, read at JB f29, turn_hi 2, ui_target true, frames 40, claims flipped to the declared owner:
ojama_plain_joey [1],[2],[4],[5] and ojama_plain_joey_dlg [0],[1]: all GREEN, 4 asserts each, none vacuous. _dlg identical to plain.
The four ojama_joey_battle repairs are a judged-file repair and change no review-table count.
Frame cap: 40 frames measure the same board as 200 (about 40s vs about 2 min).

Patch md5s: notes4 73efe72e..., atk fe1d85b5..., flip 0fb02679..., 107 apply 981b10bb..., notes5 be6ad8bee287f2d9a7f10ea323cc8e81.
