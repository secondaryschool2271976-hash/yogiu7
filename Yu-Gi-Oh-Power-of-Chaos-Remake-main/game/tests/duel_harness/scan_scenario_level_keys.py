#!/usr/bin/env python3
"""Find answer keys a fixture declares at SCENARIO level that the harness never reads at that level.

Shape 3 of the declared-answer defect (catalogue 2026-12-07 section 12): a declaration at a level nothing reads, where
the runner's default happens to do what the claim needed. It produces a green that is not evidence, and no run log can
show it, because nothing ever reads the key to log it.

The check is a text match, in two steps:
  1. which keys does this harness read off the SCENARIO dict at all - `sc.get("<key>"` or `sc.has("<key>"`;
  2. which committed cells declare such a key at scenario level.

A key with zero scenario-level reads is DEAD at that level in that harness: any scenario-level declaration of it is
text nothing consumes. A key WITH reads is not judged here - whether a particular act kind reaches the consumer is a
per-act-kind question this scan does not answer, and it must not be reported as if it did.

Usage: scan_scenario_level_keys.py --harness PATH --fixtures DIR
"""
import argparse
import glob
import json
import os
import re
import sys

KEYS = ["answers", "bp_ans", "confirm_answers", "declare_picks", "dlg_ans", "dlg_answer", "end_ans", "list_ans",
        "list_picks", "pick", "picks", "prompt_pick", "prompt_pick_any", "prompt_picks"]


def harness_reads(src):
    out = {}
    for k in KEYS:
        out[k] = len(re.findall(r'sc\.(?:get|has)\("%s"' % re.escape(k), src))
    return out


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--harness", required=True)
    ap.add_argument("--fixtures", required=True)
    a = ap.parse_args(argv[1:])
    src = open(a.harness, encoding="utf-8", errors="replace").read()
    reads = harness_reads(src)
    dead = sorted(k for k, n in reads.items() if n == 0)
    print("== HARNESS %s" % os.path.basename(a.harness))
    print("   scenario-level reads: " + ", ".join("%s=%d" % (k, reads[k]) for k in sorted(reads)))
    print("   DEAD at scenario level (no sc.get/sc.has anywhere): %s" % (", ".join(dead) if dead else "none"))
    cells = 0
    hits = []
    for p in sorted(glob.glob(os.path.join(a.fixtures, "*.json"))):
        try:
            d = json.load(open(p, encoding="utf-8"))
        except Exception:
            continue
        for sc in (d.get("scenarios") or []):
            if not isinstance(sc, dict):
                continue
            bad = {k: sc[k] for k in sc if k in dead}
            if bad:
                cells += 1
                hits.append((os.path.basename(p), str(sc.get("name", "?"))[:70], bad))
    for h in hits:
        print("   SHAPE3 %s :: %s :: %s" % h)
    print("== SCAN dead_scenario_level_cells=%d (dead keys: %s)" % (cells, ",".join(dead) if dead else "none"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
