#!/usr/bin/env python3
"""Card-list gate for a lane that adds rows to extra_cards.json.

Two ways a landed row can be a lie, and this gate fails on both:
  1. a row the lane added is not reachable in the engine's card table (the deal drops it, so every
     cell that names the card measures air);
  2. the reachable count moves by more than the rows the lane added (a row was lost, or one row
     silently displaced another).

It measures by running the harness's own card_table_census in two trees - the base and the lane's
tree - and comparing what each engine's card table actually carries. Nothing here trusts a count
that was written down; both numbers come from the engine in this run.

Usage:
  python3 tests/card_list_gate.py --godot /path/to/godot --data /path/to/extracted_pack \
      --before /path/to/base/game --after /path/to/lane/game --added 3653,3657,3659,3660
Exit 0 = pass, 1 = fail, 2 = the gate could not measure.
"""
import argparse
import json
import os
import re
import subprocess
import sys

CENSUS = {"scenarios": [{
    "name": "card-table census",
    "hand": [[], []],
    "field": [[], []],
    "act": {"kind": "card_table_census"},
    "expect": {"p0.lp": 8000},
}]}
SCENARIO_REL = "tests/duel_harness/card_list_gate_census.json"
LINE = re.compile(r"CARDTABLE extra=(\S+) ids_in_table=(\d+) carried=(\d+) missing=(\d+)(?: \| missing_ids=(\S*))?")


def census(game, godot, data):
    path = os.path.join(game, SCENARIO_REL)
    with open(path, "w") as fh:
        json.dump(CENSUS, fh, indent=1)
    cmd = ["xvfb-run", "-a", godot, "--path", ".", "res://tests/duel_harness/duel_harness.tscn",
           "--", "--data=" + data, "--scenarios=res://" + SCENARIO_REL]
    proc = subprocess.run(cmd, cwd=game, capture_output=True, text=True, timeout=600)
    out = proc.stdout + proc.stderr
    for line in out.splitlines():
        hit = LINE.search(line)
        if hit:
            return {
                "tree": game,
                "ids_in_table": int(hit.group(2)),
                "carried": int(hit.group(3)),
                "missing": int(hit.group(4)),
                "missing_ids": [int(x) for x in (hit.group(5) or "").split(",") if x.strip().isdigit()],
            }
    print("GATE ERROR: no CARDTABLE line from %s (rc=%d). The gate measured nothing." % (game, proc.returncode))
    print(out[-2000:])
    sys.exit(2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--godot", required=True)
    ap.add_argument("--data", required=True)
    ap.add_argument("--before", required=True, help="game/ directory of the base tree")
    ap.add_argument("--after", required=True, help="game/ directory of the lane tree")
    ap.add_argument("--added", required=True, help="comma-separated internal_ids the lane added")
    args = ap.parse_args()
    added = [int(x) for x in args.added.split(",") if x.strip()]
    before = census(args.before, args.godot, args.data)
    after = census(args.after, args.godot, args.data)
    rows_added = after["ids_in_table"] - before["ids_in_table"]
    carried_added = after["carried"] - before["carried"]
    unreachable = sorted(set(added) & set(after["missing_ids"]))
    print("GATE base   %s rows=%d carried=%d missing=%d" % (before["tree"], before["ids_in_table"], before["carried"], before["missing"]))
    print("GATE lane   %s rows=%d carried=%d missing=%d" % (after["tree"], after["ids_in_table"], after["carried"], after["missing"]))
    print("GATE added=%s rows_moved=%d carried_moved=%d" % (added, rows_added, carried_added))
    failures = []
    if rows_added != len(added):
        failures.append("the row count moved by %d, not by the %d rows this lane added" % (rows_added, len(added)))
    if carried_added != len(added):
        failures.append("the reachable count moved by %d, not by the %d rows added (%d added row(s) are not in the card table)"
                        % (carried_added, len(added), len(added) - carried_added))
    if unreachable:
        failures.append("added row(s) reported unreachable by the census: %s" % unreachable)
    if failures:
        for f in failures:
            print("GATE FAIL: " + f)
        sys.exit(1)
    print("GATE PASS: %d row(s) added, all %d reachable, reachable count moved by exactly %d" % (len(added), len(added), len(added)))


if __name__ == "__main__":
    main()
