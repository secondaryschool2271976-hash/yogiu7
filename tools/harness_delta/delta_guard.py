#!/usr/bin/env python3
"""Join base.tsv and patched.tsv, and refuse to call an empty run a delta.

WHY THIS EXISTS (2026-12-14). Run 49270657875 finished green with both tsv files at
zero bytes: the sweep spent its whole budget timing out 600 s per side per batch,
three batches deep, and the delta step then compared two empty files and printed
comparable=0 identical=0 changed=0 as success. The UNPAIRED rule could not fire,
because it looks for base cells with no patched verdict and there were no base
cells at all. An empty population passes every pairing rule there is.

So there are two refusals here, not one:
  - an empty base is not a delta (nothing was measured);
  - a base cell with no patched verdict is not a delta (the identical count would be
    over a smaller population than the one measured).

A THIRD REFUSAL (2026-12-20), because both of those are blind to the worst case. The join
is over the INTERSECTION of the two sides, so a file that never ran on EITHER side writes no
row to either file, is in neither set, and cannot be counted, paired or refused. A run that
covered 10 files and a run that covered 194 then print the same sentence and exit 0, and the
sentence is what licenses a ship. So the caller can now pass the population it ASKED for:

    delta_guard.py BASE.tsv PATCHED.tsv --expected files.txt

and any name in that list which appears on neither side is refused by name. No --expected
means the old behaviour exactly, so nothing that calls this today changes.
"""
import os
import sys


def load(path):
    d = {}
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            f = line.rstrip("\n").split("\t")
            if len(f) >= 4:
                d[f[1]] = tuple(f[2:])
    return d


def load_batches(path):
    """Column 0 of every row: the batch file that produced it, which is the unit --expected names."""
    s = set()
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            f = line.rstrip("\n").split("\t")
            if len(f) >= 4 and f[0]:
                s.add(f[0])
    return s


def load_expected(path):
    """The population the run was ASKED to cover: one batch name per line, blank and # ignored."""
    out = []
    for line in open(path, encoding="utf-8"):
        s = line.strip()
        if s and not s.startswith("#"):
            out.append(s)
    return out


def main(argv):
    expected_path = None
    rest = []
    i = 1
    while i < len(argv):
        a = argv[i]
        if a == "--expected" and i + 1 < len(argv):
            expected_path = argv[i + 1]
            i += 2
            continue
        rest.append(a)
        i += 1
    if len(rest) != 2:
        print("usage: delta_guard.py BASE.tsv PATCHED.tsv [--expected FILES.txt]")
        return 2
    base_path, patched_path = rest
    b, p = load(base_path), load(patched_path)

    if not b:
        print("!! EMPTY BASE: %s has no cell line at all, so this run measured nothing. "
              "An empty population is not a delta and this is not a pass." % base_path)
        return 1

    common = [k for k in b if k in p]
    changed = [(k, b[k], p[k]) for k in common if b[k] != p[k]]
    print("comparable=%d identical=%d changed=%d" % (len(common), len(common) - len(changed), len(changed)))
    for k, x, y in changed:
        print("CHANGED\t%s\t%s -> %s" % (k, x, y))

    if expected_path is not None:
        expected = load_expected(expected_path)
        if not expected:
            print("!! EMPTY POPULATION LIST: %s names no file, so the run cannot say what it was asked to "
                  "cover. An empty list is not a population and this is not a pass." % expected_path)
            return 1
        # BOTH sides, and BOTH columns: a cell name proves the cell ran, a batch name proves the file
        # was handed to the runner at all. Keying on the cell alone was the first version of this check
        # and it refused a population that was fully present - measured, not assumed.
        seen = load_batches(base_path) | load_batches(patched_path)
        for rows in (b, p):
            for k in rows:
                seen.add(k)
        absent = []
        for name in expected:
            base_name = os.path.basename(name)
            if name in seen or base_name in seen:
                continue
            absent.append(name)
        if absent:
            print("!! NOT RUN ON EITHER SIDE: %d of %d file(s) the run was asked to cover appear in neither "
                  "%s nor %s, so the identical count is over a population that mostly did not execute: %s"
                  % (len(absent), len(expected), base_path, patched_path, ", ".join(absent[:20])))
            return 1
        print("population=expected=%d present=%d absent=0" % (len(expected), len(expected)))

    missing = [k for k in b if k not in p]
    if missing:
        print("!! UNPAIRED: %d base cell(s) have no patched verdict, so the identical count is over a smaller "
              "population than the one measured: %s" % (len(missing), ", ".join(missing[:10])))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
