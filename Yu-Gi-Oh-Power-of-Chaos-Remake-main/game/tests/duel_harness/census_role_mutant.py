#!/usr/bin/env python3
"""Count role/mutant census cells that produced no failed assertion.

THE POPULATION: every cell in zz_rm_1.json .. zz_rm_4.json that declares a truthy `mutant` (either
`true` or the memory-mutation object) or role == "control" - 84 mutant and 55 control, 139 cells in
88 source files, each carrying its source file in brackets in its own name. A fixture that carries a
cell outside that population is refused, so the fixtures and the predicate cannot drift apart.

THREE BUCKETS, and the third is the one that matters:
  printed            the harness printed a "== CELL" line for it
  asserts_nothing    no non-empty expect* key at all (expect {} or no expect key): such a cell can
                     never print "!! expected", so counting it as a pass is a green that asks nothing.
                     Named individually, and NOT counted as no_expected.
  no_expected        asserts something and no "!! expected" line appeared: the real count.
The literal answer to "how many produce no !! expected line at all" is no_expected + asserts_nothing,
and both numbers are printed so the difference cannot disappear.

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


def declares_something(cell: dict) -> bool:
    """True when the cell carries at least one non-empty expect* key."""
    for key, value in cell.items():
        if key.startswith("expect") and value not in ({}, [], "", None):
            return True
    return False


def in_population(cell: dict) -> bool:
    """True when the cell declares a truthy mutant or role "control"."""
    return bool(cell.get("mutant")) or cell.get("role") == "control"


def main(logdir: str) -> int:
    problems = []
    totals = {"declared": 0, "printed": 0, "asserts_nothing": 0, "asserting": 0, "no_expected": 0}
    for stem in FIXTURES:
        fixture = pathlib.Path(__file__).with_name(stem + ".json")
        cells = json.loads(fixture.read_text())["scenarios"]
        outside = [c["name"] for c in cells if not in_population(c)]
        silent = [c["name"] for c in cells if not declares_something(c)]
        declaring = [c["name"] for c in cells if declares_something(c)]
        log = pathlib.Path(logdir) / (stem + ".log")
        if not log.exists():
            problems.append("%s: no log at %s" % (stem, log))
            continue
        printed, failed, cur = [], set(), None
        for line in log.read_text(errors="replace").splitlines():
            stripped = line.strip()
            match = CELL.match(stripped)
            if match:
                cur = match.group(1).strip()
                printed.append(cur)
            elif stripped.startswith("!! expected") and cur is not None:
                failed.add(cur)
        totals["declared"] += len(cells)
        totals["printed"] += len(printed)
        totals["asserts_nothing"] += len(silent)
        totals["asserting"] += len(declaring)
        if outside:
            problems.append(
                "%s: %d cell(s) outside the population (no truthy mutant, no role control): %s"
                % (stem, len(outside), ", ".join(outside))
            )
        if not printed:
            problems.append(
                "%s: harness printed no == CELL line at all - no cells printed, not a measurement"
                % stem
            )
            continue
        if len(printed) != len(cells):
            problems.append(
                "%s: printed %d cells, fixture declares %d" % (stem, len(printed), len(cells))
            )
        clean = [n for n in declaring if n in printed and n not in failed]
        totals["no_expected"] += len(clean)
        print(
            "%s: declared=%d printed=%d asserts_nothing=%d asserting=%d no_expected=%d"
            % (stem, len(cells), len(printed), len(silent), len(declaring), len(clean))
        )
        for name in silent:
            print("    asserts nothing (not counted as a pass): %s" % name)
        for name in clean:
            print("    no !! expected: %s" % name)
    print(
        "TOTAL declared=%d printed=%d asserts_nothing=%d asserting=%d no_expected=%d"
        % (
            totals["declared"],
            totals["printed"],
            totals["asserts_nothing"],
            totals["asserting"],
            totals["no_expected"],
        )
    )
    print(
        "LITERAL no-!!-expected-at-all = %d (no_expected %d + asserts_nothing %d)"
        % (
            totals["no_expected"] + totals["asserts_nothing"],
            totals["no_expected"],
            totals["asserts_nothing"],
        )
    )
    for problem in problems:
        print("PROBLEM: " + problem)
    if problems:
        print(
            "REFUSED: not every fixture printed its full cell set, so the counts above do not "
            "describe the population."
        )
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "/tmp/census-logs"))
