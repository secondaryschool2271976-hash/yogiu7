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

Exit 0 only when both sides measured something and every base cell is paired.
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


def main(argv):
    if len(argv) != 3:
        print("usage: delta_guard.py BASE.tsv PATCHED.tsv")
        return 2
    base_path, patched_path = argv[1], argv[2]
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

    missing = [k for k in b if k not in p]
    if missing:
        print("!! UNPAIRED: %d base cell(s) have no patched verdict, so the identical count is over a smaller "
              "population than the one measured: %s" % (len(missing), ", ".join(missing[:10])))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
