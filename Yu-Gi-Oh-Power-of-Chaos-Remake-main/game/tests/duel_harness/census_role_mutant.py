#!/usr/bin/env python3
"""Count role/mutant census cells that produced no failed assertion.

THE POPULATION: every cell in zz_rm_1.json .. zz_rm_4.json. Each one declares role:"control" or
mutant:true and carries its source fixture name in brackets in its own name, so a cell that moves
back to its source file is still identifiable here.

THE PREDICATE: a cell counts as "no !! expected line" when the harness printed its "== CELL" line
and no "!! expected" line appeared between it and the next cell.

WHY THE REFUSAL EXISTS: a fixture that printed no "== CELL" line measured nothing, and the naive
count over that log is "every cell passed". harness-delta.yml records the same trap from run
49270657875 - green, both tsv files at zero bytes. This script exits 2 and prints REFUSED rather
than emit a number that describes no measurement.
"""
import json
import pathlib
import re
import sys

FIXTURES = ["zz_rm_1", "zz_rm_2", "zz_rm_3", "zz_rm_4"]
CELL = re.compile(r"^== CELL (.*)$")


def main(logdir: str) -> int:
    total_declared = total_printed = no_expected = 0
    problems = []
    for stem in FIXTURES:
        fixture = pathlib.Path(__file__).with_name(stem + ".json")
        declared = [s["name"] for s in json.loads(fixture.read_text())["scenarios"]]
        log = pathlib.Path(logdir) / (stem + ".log")
        if not log.exists():
            problems.append("%s: no log at %s" % (stem, log))
            continue
        printed, failed, cur = [], set(), None
        for line in log.read_text(errors="replace").splitlines():
            stripped = line.strip()
            m = CELL.match(stripped)
            if m:
                cur = m.group(1).strip()
                printed.append(cur)
            elif stripped.startswith("!! expected") and cur is not None:
                failed.add(cur)
        total_declared += len(declared)
        total_printed += len(printed)
        if not printed:
            problems.append(
                "%s: harness printed no == CELL line at all - no cells printed, not a measurement"
                % stem
            )
            continue
        if len(printed) != len(declared):
            problems.append(
                "%s: printed %d cells, fixture declares %d"
                % (stem, len(printed), len(declared))
            )
        clean = [c for c in printed if c not in failed]
        no_expected += len(clean)
        print(
            "%s: declared=%d printed=%d no_expected=%d"
            % (stem, len(declared), len(printed), len(clean))
        )
        for name in clean:
            print("    no !! expected: %s" % name)
    print(
        "TOTAL declared=%d printed=%d no_expected=%d"
        % (total_declared, total_printed, no_expected)
    )
    for problem in problems:
        print("PROBLEM: " + problem)
    if problems:
        print(
            "REFUSED: not every fixture printed its full cell set, so the no_expected count above "
            "does not describe the population."
        )
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "/tmp/census-logs"))
