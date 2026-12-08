#!/usr/bin/env python3
"""Scan duel-harness run logs for a cell that declares a dialog answer and never opens a dialog.

Why a scanner and not a harness check (2026-12-08): three designs of an in-harness check were each killed by their own
false positives - the first flagged every cell that picks from a list window, the second collected keys by NAME so
`pick` (tap geometry, a dict of loc/idx/click_at) counted as an answer, the third printed labels it never verified
(act-level keys labelled "step", a scenario-level prompt_pick labelled "ignored by design" while the harness reads it at
three sites). The log already separates the two cases, so the question is answered by reading logs, not by charging a
cell.

WHAT IT LOOKS FOR, per cell:
  the cell's `== SUPPLIED ... dlg_ans=<n> ...` line declares an answer, and
  the cell's own block prints no dialog line.

Tiers, because a list window is not a dialog:
  STRONG  declares dlg_ans, no `DIALOG` line and no `LIST PICK` line in the cell
  WEAK    declares dlg_ans, no `DIALOG` line, but a list window did open (the answer may have been for the list)

It cannot see `end_ans` / `bp_ans`: the SUPPLIED line does not print them. That is a gap in the log line, not in the
scan, and it is the one harness change this scan would justify - print them, do not check them.

SHAPE FIX v2 (2026-12-08, measured): v1 decided "a dialog was met" by looking for the literal string DIALOG, which only
the `DIALOG ` / `DIALOG2 ` print sites emit. Every other driver prints its own shape - `AIB DLG f0 dialog=...`,
`JA DLG`, `JB DLG`, `AT DLG`, `AUTO_DLG` - so v1 read a met dialog as a missing one. On the first two shipped-harness
logs it flagged 6 cells and 3 of them (ab7 barrier / claych / barrier_def) had a dialog line printed in the AIB shape.
That is a 50% false-positive rate, past the one-in-ten stop rule, so v1's numbers were not usable. v1 had the same
defect on lists (`LIST PICK` only, while `LIST f%d body` / `AT LIST` / `AUTO_LIST` / `LIST OFFERED` / `PILE_VIEW row`
are the other shapes), which mis-tiered WEAK as STRONG. v2 matches the shapes by name. Any NEW print shape must be
added here or the scan silently goes blind again: `grep -n 'DLG\|DIALOG\|LIST' duel_harness.gd | grep print`.

Usage: scan_declared_answers.py LOG [LOG ...]        (batch logs from bench_harness_corpus.sh work unchanged)
"""
import re
import sys

CELL_START = re.compile(r"^== RUN \d+/\d+ '(.*)'")
CELL_END = re.compile(r"^== CELL '(.*)'")
SUPPLIED = re.compile(r"^== SUPPLIED ")
DLG = re.compile(r"dlg_ans=([^ ]+)")

# Every print site that means "a dialog was actually met in this cell". Named, not inferred: a bare `dialog=` also
# appears in diagnostics (TR diag, NFS dbg, DNA after open, AIB raw) that fire whether or not a window opened.
DIALOG_SHAPES = (
    re.compile(r"^\s+DIALOG2? "),                 # 5236/5248/5412/5418/5426/5438
    re.compile(r"^\s+AUTO_DLG "),                 # 8309
    re.compile(r"^\s+(?:AIB|JA|JB|AT) DLG f\d+"),  # 5969/6184/6269/7057
)
LIST_SHAPES = (
    re.compile(r"^\s+LIST f\d+ body:"),          # 6276
    re.compile(r"^\s+LIST OFFERED "),             # 6374
    re.compile(r"^\s+AT LIST f\d+ "),            # 7062
    re.compile(r"^\s+AUTO_LIST f\d+ "),          # 8316
    re.compile(r"^\s+LIST PICK "),                # 8464
    re.compile(r"^\s+LIST ENTRIES "),             # 10175/11168
    re.compile(r"^\s+PILE_VIEW row "),            # 3488
)


def _any(patterns, lines):
    return any(p.match(ln) for p in patterns for ln in lines)


def cells(lines):
    cur = None
    for ln in lines:
        m = CELL_START.match(ln)
        if m:
            if cur:
                yield cur
            cur = {"name": m.group(1), "lines": []}
            continue
        if cur is not None:
            cur["lines"].append(ln)
            if CELL_END.match(ln):
                yield cur
                cur = None
    if cur:
        yield cur


def scan(path, tally=None):
    out = []
    with open(path, encoding="utf-8", errors="replace") as fh:
        for cell in cells(fh.read().splitlines()):
            if tally is not None:
                tally["cells"] += 1
            body = cell["lines"]
            sup = [ln for ln in body if SUPPLIED.match(ln)]
            declared = None
            for ln in sup:
                m = DLG.search(ln)
                if m and m.group(1) not in ("-", "null", ""):
                    declared = m.group(1)
            if declared is None:
                continue
            if tally is not None:
                tally["declaring"] += 1
            has_dialog = _any(DIALOG_SHAPES, body)
            has_list = _any(LIST_SHAPES, body)
            if has_dialog:
                if tally is not None:
                    tally["met"] += 1
                continue
            out.append((("WEAK" if has_list else "STRONG"), cell["name"], declared))
    return out


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    total = strong = weak = 0
    tally = {"cells": 0, "declaring": 0, "met": 0}
    for path in argv[1:]:
        hits = scan(path, tally)
        if not hits:
            continue
        for tier, name, val in hits:
            total += 1
            strong += 1 if tier == "STRONG" else 0
            weak += 1 if tier == "WEAK" else 0
            print("%-8s %s :: %s (declares dlg_ans=%s)" % (tier, path.split("/")[-1], name, val))
    print("== SCAN cells_declaring_an_unopened_dialog=%d strong=%d weak=%d (files=%d)" % (total, strong, weak, len(argv) - 1))
    print("== DENOM cells_scanned=%d cells_declaring_dlg_ans=%d cells_where_a_dialog_was_met=%d flagged=%d (files=%d)"
          % (tally["cells"], tally["declaring"], tally["met"], total, len(argv) - 1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
