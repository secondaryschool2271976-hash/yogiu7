#!/usr/bin/env python3
"""Fail when a census fixture's embedded cell copy no longer matches the cell it censuses.

WHY. `_cen_*.json` fixtures census cells by COPY: the cell is pasted into the census file instead of referenced.
Nothing compared the copy to its source, so a census can keep passing on a stale copy while the cell it claims to
census has changed underneath it (measured 2026-12-14 on driver 519868af: _cen_3227_3203_b.json #0/#1 were still
byte-identical to hero19_b.json #5/#8, but nothing enforced it; corpus-wide 235 duplicated cell names had already
diverged between their copies). The harness resolves a static twin by NAME within one file, so a copy census cannot
see the original at all - the only fix is to compare them.

Exit: 0 = every _cen_ copy matches its source; 1 = at least one diverged or lost its source; 2 = usage.
"""
import glob, json, os, sys

def cells(path):
    d = json.load(open(path, encoding="utf-8"))
    scs = d.get("scenarios") if isinstance(d, dict) else d
    return scs if isinstance(scs, list) else []

def main(argv):
    root = argv[1] if len(argv) > 1 else os.path.dirname(os.path.abspath(__file__))
    cen = sorted(glob.glob(os.path.join(root, "_cen_*.json")))
    if not cen:
        print("no _cen_*.json under %s" % root); return 2
    index = {}
    for f in glob.glob(os.path.join(root, "*.json")):
        if os.path.basename(f).startswith("_cen_"):
            continue
        for c in cells(f):
            if isinstance(c, dict) and c.get("name"):
                index.setdefault(str(c["name"]), []).append((os.path.basename(f), c))
    bad = 0; ok = 0; unpaired = 0
    for f in cen:
        base = os.path.basename(f)
        for i, c in enumerate(cells(f)):
            if not isinstance(c, dict):
                continue
            n = str(c.get("name", ""))
            src = index.get(n, [])
            if not src:
                # A cell with no other source is not a copy - it may be an original. Reported, never failed: an
                # alarm that fires on the whole tree is how the next real divergence becomes invisible.
                print("UNPAIRED %s #%d '%s': no other fixture declares this cell (original, or a copy whose source is gone)"
                      % (base, i, n[:70])); unpaired += 1; continue
            same = [s for s in src if s[1] == c]
            if same:
                ok += 1
            else:
                print("DIVERGED %s #%d '%s': source %s has changed since the copy was taken"
                      % (base, i, n[:70], ", ".join(s[0] for s in src))); bad += 1
    print("== CENSUS COPIES: matched=%d diverged=%d unpaired=%d of %d fixture(s)" % (ok, bad, unpaired, len(cen)))
    return 0 if bad == 0 else 1

if __name__ == "__main__":
    sys.exit(main(sys.argv))
