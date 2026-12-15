#!/usr/bin/env python3
"""Corpus scan for the per-op step key table.

PRINT ONLY. It reads duel_harness.gd and every fixture in this directory and prints four lists; it changes nothing and
it charges nothing.

WHY IT EXISTS: STEP_OP_KEYS is a table of what each step op READS, and it was built by reading branches. A branch read
can be right about the op and still wrong about the corpus - an op with a row that no fixture uses is a row nobody has
ever exercised, and an op the corpus uses with no row is a step nothing checks at all (the harness prints "STEP OP NOT
IN THE PER-OP KEY TABLE" for it). Those two populations are different defects and they must never be added together.

COLUMN 1 - ops the corpus uses that HAVE a row. Name, cells, steps.
COLUMN 2 - ops the corpus uses that have NO row: the harness's "STEP OP NOT IN THE PER-OP KEY TABLE" population.
COLUMN 3 - rows no fixture exercises. These are not defects; they are rows with no witness.
COLUMN 4 - keys the corpus writes that the op's own row does not list. Each one prints "STEP KEY NOT READ BY OP" at
run time, so this list is the table-versus-corpus disagreement, and every entry is either a thin row or a fixture
declaring something its op never reads.

A CELL here is one scenario (one entry in a fixture's "scenarios" list); a STEP is one dict in a scenario's act.steps
carrying a string "op". A file counts once per op no matter how many cells carry it.
"""
import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
HARNESS = os.path.join(HERE, "duel_harness.gd")

# MEASURED, NOT COMPUTED HERE. The scan does not parse branches: the generator owns that, and a second implementation
# of the same rule is how two tools start disagreeing. This ratio comes from gen_step_op_keys.py, which prints it as
# "ops found: N, of which M fall through to a chain tail". Update the source line when the table is regenerated.
FALL_THROUGH = "44 of 70"
FALL_THROUGH_SOURCE = "gen_step_op_keys.py at 97c190e3: 'ops found: 70, of which 44 fall through to a chain tail'"


def parse_table():
    src = open(HARNESS, encoding="utf-8").read()
    m = re.search(r"const STEP_OP_KEYS := \{(.*?)\n\}", src, re.S)
    if not m:
        sys.exit("STEP_OP_KEYS not found in duel_harness.gd")
    rows = {}
    for line in m.group(1).splitlines():
        line = line.strip()
        if not line.startswith('"'):
            continue
        km = re.match(r'"([^"]+)":\s*\[(.*?)\],?\s*$', line)
        if not km:
            continue
        op, body = km.group(1), km.group(2)
        keys = re.findall(r'"([^"]+)"', body)
        rows[op] = keys
    um = re.search(r"const STEP_UNIVERSAL_KEYS := \[(.*?)\]", src, re.S)
    if not um:
        sys.exit("STEP_UNIVERSAL_KEYS not found in duel_harness.gd")
    universal = re.findall(r'"([^"]+)"', um.group(1))
    return rows, universal, src


def walk_fixtures():
    """Yields (filename, cell_name, step_dict) for every step carrying a string op."""
    files = sorted(f for f in os.listdir(HERE) if f.endswith(".json"))
    used = 0
    for fn in files:
        path = os.path.join(HERE, fn)
        try:
            with open(path, encoding="utf-8") as fh:
                doc = json.load(fh)
        except Exception as exc:  # a fixture that will not parse is a finding, not a crash
            print("  !! UNREADABLE FIXTURE %s: %s" % (fn, exc))
            continue
        if not isinstance(doc, dict) or not isinstance(doc.get("scenarios"), list):
            continue
        used += 1
        for i, sc in enumerate(doc["scenarios"]):
            if not isinstance(sc, dict):
                continue
            name = str(sc.get("name", "cell %d" % i))
            act = sc.get("act")
            if not isinstance(act, dict):
                continue
            steps = act.get("steps")
            if not isinstance(steps, list):
                continue
            for st in steps:
                if isinstance(st, dict) and isinstance(st.get("op"), str):
                    yield fn, name, st
    print("== fixture files scanned: %d, of which %d carry a scenarios list" % (len(files), used))


def main():
    rows, universal, src = parse_table()
    harness_md5 = hashlib.md5(src.encode("utf-8")).hexdigest()
    print("== STEP OP CORPUS SCAN  harness md5 %s  lines %d" % (harness_md5, src.count("\n") + 1))
    print("== TABLE rows=%d universal=%d" % (len(rows), len(universal)))
    print("== FALL THROUGH: %s ops fall through to a chain tail, so for those ops the shared code is effectively part "
          "of the op and their rows are thinner than their length suggests" % FALL_THROUGH)
    print("==   source: %s" % FALL_THROUGH_SOURCE)

    ops = {}          # op -> {"cells": set, "steps": int, "files": set, "keys": set}
    for fn, cell, st in walk_fixtures():
        op = st["op"]
        rec = ops.setdefault(op, {"cells": set(), "steps": 0, "files": set(), "keys": set(),
                                  "key_cells": {}, "key_steps": {}})
        rec["cells"].add((fn, cell))
        rec["steps"] += 1
        rec["files"].add(fn)
        for k in st.keys():
            ks = str(k)
            if ks not in universal:
                rec["keys"].add(ks)
                rec["key_cells"].setdefault(ks, set()).add((fn, cell))
                rec["key_steps"][ks] = rec["key_steps"].get(ks, 0) + 1

    covered = {o: r for o, r in ops.items() if o in rows}
    uncovered = {o: r for o, r in ops.items() if o not in rows}
    dead = [o for o in rows if o not in ops]

    def line(o, r, extra=""):
        return "  %-24s cells=%-5d steps=%-5d files=%-4d%s" % (o, len(r["cells"]), r["steps"], len(r["files"]), extra)

    print()
    print("COLUMN 1 - corpus ops WITH a row: %d ops, %d cells, %d steps"
          % (len(covered), sum(len(r["cells"]) for r in covered.values()),
             sum(r["steps"] for r in covered.values())))
    for o in sorted(covered, key=lambda x: (-len(covered[x]["cells"]), x)):
        print(line(o, covered[o], " keys_written=%d keys_in_row=%d" % (len(covered[o]["keys"]), len(rows[o]))))

    print()
    print("COLUMN 2 - corpus ops with NO row (each step prints STEP OP NOT IN THE PER-OP KEY TABLE): %d ops, %d cells, "
          "%d steps" % (len(uncovered), sum(len(r["cells"]) for r in uncovered.values()),
                        sum(r["steps"] for r in uncovered.values())))
    for o in sorted(uncovered, key=lambda x: (-len(uncovered[x]["cells"]), x)):
        print(line(o, uncovered[o], " keys_written=%d" % len(uncovered[o]["keys"])))

    print()
    print("COLUMN 3 - rows no fixture exercises: %d of %d rows" % (len(dead), len(rows)))
    for o in sorted(dead):
        print("  %-24s keys_in_row=%d" % (o, len(rows[o])))

    print()
    print("COLUMN 4 - keys the corpus writes that the op's row does NOT list (each prints STEP KEY NOT READ BY OP).")
    print("  Counted per KEY, not per op: one step carrying a key is not 1,400 cells carrying it.")
    pairs = []
    for o in covered:
        for k in covered[o]["keys"] - set(rows[o]) - set(universal):
            pairs.append((covered[o]["key_steps"][k], len(covered[o]["key_cells"][k]), o, k))
    pairs.sort(key=lambda x: (-x[0], x[2], x[3]))
    for steps, cells, o, k in pairs:
        print("  %-24s key=%-22s steps=%-4d cells=%-4d" % (o, k, steps, cells))
    print("  TOTAL %d key(s) across %d op(s), %d step(s)"
          % (len(pairs), len(set(p[2] for p in pairs)), sum(p[0] for p in pairs)))
    print()
    print("== nothing above is a verdict: column 2 and column 4 are the table disagreeing with the corpus, column 3 is "
          "the corpus not covering the table. They are separate lists on purpose.")


if __name__ == "__main__":
    main()
