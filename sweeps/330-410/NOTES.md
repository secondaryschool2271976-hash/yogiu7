# Sweep 330-410 - state at handover (21:47 EET)

## Resume
    cp -r sweeps/330-410/inputs/* /tmp/s3/ ; cp sweeps/330-410/*.manifest /tmp/s3/ ; cp sweeps/330-410/run.sh /tmp/s3/
    cd /tmp/s3 && ./run.sh 100000
`run.sh` records a batch done ONLY when its log carries `== TRAILER`; a killed batch goes to `unmeasured.txt`
with its exit code and is retried. Paths inside run.sh point at /tmp/yogiu7-slice and /tmp/godot-4.7.2, which
must be restored first (clone at 48eab53; Godot 4.7.2 stable).

## Corrected numbers - these supersede the earlier progress figures
Earlier reports said 83, then 104, then 144 of 174 batches done. Those were wrong: the runner marked a batch
done whether or not its log had a trailer, so every batch killed on the 105s per-batch cap was recorded as
measured. Trust these instead:
- 63 of 174 batches trailer-complete.
- 85 cells judged in trailer-complete logs: 55 GREEN, 17 RED, 13 RECORD.
- 144 cells carry a printed verdict in partial logs: 69 GREEN, 28 RED, 47 RECORD.
- 982 yugi cells remain, re-split into 328 three-cell batches (~24s each, ~2.2h).

## Red classes so far (28), none product
| class | count | cells |
|---|---|---|
| INSTRUMENT GAP, tribute selection not driven | 9 | ss_tribute_full_field #3,#4,#5,#8,#10,#11; ss_tribute_full_field_joey #0,#1,#4 |
| p-key, claim on the wrong player | 9 | 8 above the declaration, 1 below (zd5 #1) |
| designed-to-fail control with no expect_fail | 6 | swap_pr #0, swap_vl #0, swap_wr #0, swap_vl_two_candidates #0, swap_hero3 #0 (double-charged), #1 |
| expect with no act | 2 | sw2_equips #0, #1 |
| table defect, claim arithmetic | 1 | ss_necross_standby #0 (2800 after one tick, claim asks 3500) |
| already repaired and green | 1 | wr3315_joey #0 (p0 -> p1 re-key) |

Vacuity check (zero/false claim on a player with no non-empty declaration) on every green: 0 candidates.
