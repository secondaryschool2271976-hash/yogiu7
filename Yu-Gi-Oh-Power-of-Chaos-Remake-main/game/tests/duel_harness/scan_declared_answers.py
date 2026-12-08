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

Usage: scan_declared_answers.py LOG [LOG ...]        (batch logs from bench_harness_corpus.sh work unchanged)
"""
import re
import sys

CELL_START = re.compile(r"^== RUN \d+/\d+ '(.*)'")
CELL_END = re.compile(r"^== CELL '(.*)'")
SUPPLIED = re.compile(r"^== SUPPLIED ")
DLG = re.compile(r"dlg_ans=([^ ]+)")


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


def scan(path):
    out = []
    with open(path, encoding="utf-8", errors="replace") as fh:
        for cell in cells(fh.read().splitlines()):
            body = cell["lines"]
            sup = [ln for ln in body if SUPPLIED.match(ln)]
            declared = None
            for ln in sup:
                m = DLG.search(ln)
                if m and m.group(1) not in ("-", "null", ""):
                    declared = m.group(1)
            if declared is None:
                continue
            has_dialog = any("DIALOG" in ln for ln in body)
            has_list = any("LIST PICK" in ln for ln in body)
            if has_dialog:
                continue
            out.append((("WEAK" if has_list else "STRONG"), cell["name"], declared))
    return out


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    total = strong = weak = 0
    for path in argv[1:]:
        hits = scan(path)
        if not hits:
            continue
        for tier, name, val in hits:
            total += 1
            strong += 1 if tier == "STRONG" else 0
            weak += 1 if tier == "WEAK" else 0
            print("%-8s %s :: %s (declares dlg_ans=%s)" % (tier, path.split("/")[-1], name, val))
    print("== SCAN cells_declaring_an_unopened_dialog=%d strong=%d weak=%d (files=%d)" % (total, strong, weak, len(argv) - 1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
