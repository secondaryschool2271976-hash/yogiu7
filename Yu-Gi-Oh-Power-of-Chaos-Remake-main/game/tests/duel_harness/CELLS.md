# Opponent-choice cells (FLIP lane, b88)

Every number these cells produce carries three things: the harness file's md5 (printed in the run's
own trailer line), the mode (`ENGINE MODE requested=... got=...`), and the process exit code. A run
counts only if rc=0 AND the trailer printed.

## Provenance

- Numbers in `opponent-choice-measured.md` (in the lane's /downloads/flip-line/) were produced on the
  lane's own harness copy, md5 `0e7c35522ceb635cb3dd3a97f8af3c46` (2273 lines), mode yugi, windowed
  under xvfb - never `--headless`.
- `oc_1071_canon.json` was produced on canonical md5 `2dcd2c131c9ace64217ed6b85af3e88b`.
- `oc_canon1.json` is the failed attempt to run three cells on canonical before the answers-array fix.

## What this cut (66bdc43 / 534ac3ff) can field today

- `oc_1071_canon.json` - yes. It carries monster 99 at p0 z1 only because canonical's board guard
  refuses a field that holds only a Spell; the monster cannot affect Delinquent Duo. Remove it once
  the guard is fixed and re-run.
- `oc_1059*`, `oc_1081*`, `oc_1097*`, `oc_1116`, `oc_1520`, `oc_1142*`, `oc_1414` - NOT YET. They need
  act-level answers as an array consumed mid-act (canonical's card_action answers with one scalar
  `answer` before the pump runs), target/zone clicks, `list_marks`, `then_destroy`, `then_discard`,
  and a hand path for `z`/`loc` on card_action. Do not "port" a cell by renaming keys: stripping
  `list_pick`/`targets` from 1059 makes the card resolve not at all (`oc_1059_strip.json`, red), so a
  renamed cell would measure nothing and read as a pass.

## The cells

- `oc_g1.json` (1059A, 1059B, 1071), `oc_g2.json` (1081B, 1097C, 1097D), `oc_g3.json` (1116, 1520):
  the eight scenario readings, 29 expects, all green on 0e7c3552.
- `oc_1059_rc3.json`: the real-choice pair. The tribute follows the click, not the dialog answer; the
  opponent's pick ignores a click offered for it (it takes its zone 0 with nobody asked).
- `oc_1142_faceup.json`: 1142 armed face up + a no-trap control. p0's discard goes through the
  engine's own `f54e680`; the opponent discards nothing and is not prompted. Limit: this fixture does
  not prove the engine registered the trap as an active Continuous Trap.
- `oc_1059_realchoice.json`: VOID. Written with array-form answers, which the lane's copy cannot
  consume (`var answers: Dictionary = act.get("answers", {})` throws at line 1897); the card never
  resolved. Kept as the record of that error. `oc_1059_rc3.json` is the same question done properly.
- `oc_1414.json`: PROBE, no expect. Activation opens dialog msg 73, the card leaves the field, and no
  selection window follows; nothing is summoned and nothing reaches a Graveyard.
