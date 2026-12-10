#!/usr/bin/env python3
"""Verdict consistency for a duel_harness log: a cell whose log carries an engine error is not a green.

The harness cannot do this in process. Measured on Godot 4.7.2: EngineDebugger.is_active() is false in a
plain CLI run, EngineDebugger.register_message_capture("error", ...) accepts the call and never fires, and a
script error goes straight to stderr. So the rule lives here, on the log the run already wrote.

ATTRIBUTION IS BY BLOCK BOUNDARY, not by nearest preceding CELL line: a script error can arrive from a queued
call and land after the next cell has started, so an error is attributed to the block it FELL INSIDE (between
one "=== <name>" header and the next). Anything outside every block is UNATTRIBUTED, and UNATTRIBUTED fails
the run too - an error nobody can place is not a smaller problem than one that is placed.

The corrected line keeps the original verdict visible: "GREEN -> FAIL (engine error)", never a bare FAIL, so a
reader can see that the harness said green and this disagreed with it.

Exit: 0 = no correction, 5 = at least one cell corrected or an unattributed error (a distinct code, so it cannot
be confused with the harness's own 0/1/2/3/4).
"""
import re
import sys

ERR_MARKERS = ("SCRIPT ERROR", "USER ERROR")
CELL_VERDICTS = ("GREEN", "RED", "REFUSED", "UNMEASURED", "WEAK", "RECORD", "CONTROL", "NOT JUDGEABLE")


def blocks(lines):
    cur = None
    for line in lines:
        if line.startswith("=== "):
            if cur is not None:
                yield cur
            cur = {"name": line[4:].strip(), "lines": []}
        elif cur is not None:
            cur["lines"].append(line)
    if cur is not None:
        yield cur


def verdict_of(lines):
    for line in lines:
        if line.startswith("== CELL '"):
            m = re.search(r"' (GREEN|RED|REFUSED|UNMEASURED|WEAK|RECORD|CONTROL|NOT JUDGEABLE)", line)
            return (m.group(1) if m else "OTHER"), line.rstrip()
    return None, ""


def main(path):
    lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    seen_cell = False
    corrections = []
    unattributed = []
    for b in blocks(lines):
        errs = [l.strip() for l in b["lines"] if any(m in l for m in ERR_MARKERS)]
        verd, vline = verdict_of(b["lines"])
        if verd is None:
            if errs:
                unattributed.extend(errs)
            continue
        seen_cell = True
        if errs:
            corrections.append((b["name"], verd, errs[0], len(errs)))
    # errors before the first cell header belong to no block at all
    for line in lines:
        if line.startswith("=== "):
            break
        if any(m in line for m in ERR_MARKERS):
            unattributed.append(line.strip())
    for name, verd, first, n in corrections:
        print("== VERDICT CORRECTION '%s' %s -> FAIL (engine error, %d line(s); first: %s)" % (name, verd, n, first))
    for e in unattributed:
        print("== UNATTRIBUTED ENGINE ERROR (outside every cell block, fails the run): %s" % e)
    if not seen_cell:
        print("== VERDICT CHECK: no cell in this log, so nothing was corrected (this is not a clean run, it is a run with no cells)")
    print("== VERDICT CHECK cells_corrected=%d unattributed=%d (a green whose log carries an engine error is not a green)" % (len(corrections), len(unattributed)))
    return 5 if (corrections or unattributed) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
