#!/usr/bin/env python3
"""Read a saved harness log and say whether every cell it declared actually got a verdict.

WHY. A run stopped by a clock reads as a verdict. The cap that bites is EXTERNAL - timeout(1), xvfb-run, a
lane's own wrapper - so the harness is killed and can print nothing afterwards: no "NO CELL LINE", no trailer,
no exit code of its own. Three instances on 2026-12-14: a 415-line six-cell fixture killed mid-file; a four-cell
file that printed RED for its TRUE cell at the wall clock and GREEN when the pair ran alone; a batch killed at
9 of 10. In every case the missing cells were simply ABSENT from the output, and an absence in this harness
reads as a pass.

This checker is the piece that works on a run nobody controlled, because it reads the log afterwards and the
FIXTURE, not the process. It needs no harness change: `== FILE START ... scenarios=N` carries the declared count
and the fixture carries the names, so a missing verdict can be NAMED.

WHAT IT REPORTS, per file: how many cells the fixture holds and which of them never printed a verdict. And two
states that must never be confused with "0 truncated":
  - "no FILE START line in this log"  -> the log is not a harness log, or stdout was buffered away (Godot
                                         block-buffers on a pipe: a run without `stdbuf -o0 -e0` can lose the tail
                                         it needed), so the log cannot say anything either way;
  - "no EXIT line"                    -> the run was killed or crashed; every cell without a verdict is truncated.

KNOWN LIMIT, stated rather than hidden: verdicts are matched by CELL NAME across the whole log, so two fixtures in
one run that share a cell name are counted once. Duplicated names across fixtures are already 235 in this corpus
(the census-by-copy problem); a run that mixes two of them cannot be resolved by this tool, and it says so when it
sees the same name twice.

USAGE
    python3 check_run_complete.py <log> [<log> ...]

EXIT
    0 = every declared cell has a verdict and the run printed an EXIT line
    1 = at least one cell is truncated, or the log cannot answer the question
    2 = usage
"""
import json
import os
import re
import sys

FILE_START = re.compile(r"^== FILE START path=(\S+) scenarios=(\d+)")
FILE_START_GROUP = re.compile(r"^== FILE START GROUP paths=(\d+) scenarios=(\d+) files=(\S+)")
CELL = re.compile(r"^== CELL '(.*)' ([A-Z][A-Z_ ()/:.\-]*)")
CELLS_TRAILER = re.compile(r"^== CELLS declared=(\d+) executed=(\d+) filter_skipped=(\d+)")
EXIT_LINE = re.compile(r"^== EXIT code=(\d+)")

HARNESS_DIR = os.path.dirname(os.path.abspath(__file__))


def fixture_names(path):
    """Cell names in file order, or None when the fixture cannot be read."""
    try:
        doc = json.load(open(path, encoding="utf-8"))
    except Exception:
        return None
    scs = doc.get("scenarios") if isinstance(doc, dict) else doc
    if not isinstance(scs, list):
        return None
    return [str(c.get("name", "")) for c in scs if isinstance(c, dict)]


def check(log_path):
    try:
        lines = open(log_path, encoding="utf-8", errors="replace").read().splitlines()
    except OSError as exc:
        print("CANNOT READ %s: %s" % (log_path, exc))
        return 1

    files = []            # fixture paths in the order the log named them
    verdicts = []         # every CELL name the log gave a verdict
    declared_sum = 0
    exit_code = None
    trailer = None
    for line in lines:
        m = FILE_START_GROUP.match(line)
        if m:
            files.extend(m.group(3).split(","))
            declared_sum += int(m.group(2))
            continue
        m = FILE_START.match(line)
        if m:
            files.extend(m.group(1).split(","))
            declared_sum += int(m.group(2))
            continue
        m = CELL.match(line)
        if m:
            verdicts.append(m.group(1))
            continue
        m = CELLS_TRAILER.match(line)
        if m:
            trailer = tuple(int(x) for x in m.groups())
            continue
        m = EXIT_LINE.match(line)
        if m:
            exit_code = int(m.group(1))

    print("LOG %s" % log_path)
    if not files:
        print("  !! NO FILE START LINE IN THIS LOG: it is not a harness log, or stdout was buffered away")
        print("     (Godot block-buffers on a pipe - a run without stdbuf -o0 -e0 can lose the tail).")
        print("     This log cannot say whether the run completed. That is NOT the same answer as 0 truncated.")
        return 1

    seen = set(verdicts)
    dupes = sorted({v for v in verdicts if verdicts.count(v) > 1})
    if dupes:
        print("  NOTE: %d cell name(s) printed more than once - name matching cannot tell which file they belong"
              " to, so a shared name is counted once: %s" % (len(dupes), ", ".join(d[:50] for d in dupes[:3])))

    uniq = []
    for f in files:
        if f not in uniq:
            uniq.append(f)
    files = uniq

    missing_total = 0
    for path in files:
        local = path.replace("res://", "")
        local = local if os.path.isabs(local) else os.path.join(HARNESS_DIR, os.path.basename(local))
        names = fixture_names(local)
        if names is None:
            print("  %-50s cells_in_fixture=?  (fixture not readable - cannot name what is missing)"
                  % os.path.basename(path))
            continue
        miss = [n for n in names if n not in seen]
        print("  %-50s cells_in_fixture=%-3d missing=%-3d" % (os.path.basename(path), len(names), len(miss)))
        for n in miss:
            print("     NO CELL LINE: %s" % n[:100])
        missing_total += len(miss)

    print("  run: declared_in_log=%d verdicts=%d" % (declared_sum, len(verdicts)))
    if trailer:
        d, e, f = trailer
        print("  trailer: declared=%d executed=%d filter_skipped=%d" % (d, e, f))
        if f:
            print("  NOTE: %d cell(s) were skipped on purpose (--only / filter), so a partial run here is by"
                  " request, not truncation." % f)
            missing_total = max(0, missing_total - f)
    if exit_code is None:
        print("  !! NO EXIT LINE: the run was killed or crashed before its trailer. Every cell above with no")
        print("     verdict is truncated, not passed. Re-run longer, or split the file.")
        return 1
    print("  exit code=%d" % exit_code)
    if missing_total:
        print("== RUN INCOMPLETE: %d cell(s) declared and never given a verdict. Absence is not a pass."
              % missing_total)
        return 1
    print("== RUN COMPLETE: every declared cell printed a verdict.")
    return 0


def main(argv):
    if len(argv) < 2:
        print("usage: check_run_complete.py <log> [<log> ...]")
        return 2
    rc = 0
    for p in argv[1:]:
        rc |= check(p)
        print()
    return 0 if rc == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
