# des_cov_a.json: designation coverage, batch A

Origin: branch record-only-harness @ f3c7dad, driver as committed there (not edited). Register reference: entry 59 (a
designation effect needs a click route, only `card_action` has one) and open-list item 4.

Cells: 3 cards x (designation cell + control). Each designation cell has p0 flip the card through `card_action`
(action 1), p1 holds 37 (z0) and 195 (z1), and `targets` clicks p1 z1. It asserts the clicked card moved and the
unclicked one stayed. Each control is the same board and the same expects with `targets` removed, `expect_fail: true`.

| card | click cell | control |
| --- | --- | --- |
| 500 Man-Eater Bug | GREEN, mask 15728880 -> 0 | RED as intended, CONTROL OK, 2 failed checks |
| 540 Hane-Hane | GREEN, mask 15728880 -> 0 | RED as intended, CONTROL OK, 2 failed checks |
| 640 Invader of the Throne | GREEN, mask 15728640 -> 0 | RED as intended, CONTROL OK, 2 failed checks |

Run: `--game=yugi --strict`, xvfb, display=X11. Trailer: executed=6 asserted=18 failed=0 guards=0. The 640 cells print
four WRONG PLAYER warnings; they are the control switch the warning text itself names as legitimate.

Not in this file, measured and withheld rather than shipped red: see the report. A cell that the route cannot drive is
not written as a green and not committed as a red.
