#!/usr/bin/env python3
"""Corpus scan for the per-op step key table.

PRINT ONLY. It reads duel_harness.gd and every fixture in this directory and prints four lists; it changes nothing and
it charges nothing.

WHY IT EXISTS: STEP_OP_KEYS is a table of what each step op READS, and it was built by reading branches. A branch read
can be right about the op and still wrong about the corpus - an op with a row that no fixture uses is a row nobody has
ever exercised, and an op the corpus uses with no row is a step nothing checks at all.

WHAT IT CAN AND CANNOT SEE, stated because the difference decides what a number here means:
- It sees STEP_OP_KEYS (the op's own arm), STEP_OP_FALLS_THROUGH and STEP_SHARED_KEYS (the code every op that falls
  through reaches), and STEP_UNIVERSAL_KEYS.
- It does NOT see a chain's PROLOGUE: keys read between a chain's loop line and its first arm are read for every op in
  that chain, and nothing in the table records them. A key the prologue reads is therefore reported here as unlisted
  when it is in fact read. That class is why this scan cannot call a key "dead" on its own.
- It counts step ops only. Files whose cells drive the engine through `trigger`/`script` carry no steps and are
  reported by name, not silently skipped.

COLUMN 1 - ops the corpus uses that HAVE a row. Name, op-cells, steps.
COLUMN 2 - ops the corpus uses that have NO row: the harness's "STEP OP NOT IN THE PER-OP KEY TABLE" population.
COLUMN 3 - rows no fixture exercises. Not defects: rows with no witness.
COLUMN 4 - keys the corpus writes that neither the op's own row nor the shared set it is allowed to reach lists. Each
of these prints "STEP KEY NOT READ BY OP" at run time. Split by hand before acting: prologue keys and act-level keys
land here too, and only a key read nowhere in the harness is a fixture mistake.

A CELL is one scenario (one entry in a fixture's "scenarios" list, or one entry of its "cases" list). A STEP is one
dict carrying a string "op". An OP-CELL is one (fixture, cell, op) triple, so a cell carrying three ops counts three
times in the per-op columns; distinct cells are printed separately, because a count without its predicate is not a
count.
"""
import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
HARNESS = os.path.join(HERE, "duel_harness.gd")

# MEASURED, NOT COMPUTED HERE. The scan does not parse branches: the generator owns that, and a second implementation
# of the same rule is how two tools start disagreeing. These come from gen_step_op_keys.py, which prints them as
# "ops found: N, of which M fall through to a chain tail" and its acceptance block. Update when the table is regenerated.
GEN_NUMBERS = ("70 ops, 44 fall through, 26 do not, 0 conditional terminators, 16 shared keys")
GEN_SOURCE = "gen_step_op_keys.py at e8c804c3 (post-split), run against harness 50e15266"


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
        rows[km.group(1)] = re.findall(r'"([^"]+)"', km.group(2))
    fm = re.search(r"const STEP_OP_FALLS_THROUGH := \{(.*?)\n\}", src, re.S)
    falls = {}
    if fm:
        for line in fm.group(1).splitlines():
            km = re.match(r'\s*"([^"]+)":\s*(true|false),?', line)
            if km:
                falls[km.group(1)] = (km.group(2) == "true")
    sm = re.search(r"const STEP_SHARED_KEYS := \[(.*?)\]", src, re.S)
    shared = re.findall(r'"([^"]+)"', sm.group(1)) if sm else []
    um = re.search(r"const STEP_UNIVERSAL_KEYS := \[(.*?)\]", src, re.S)
    if not um:
        sys.exit("STEP_UNIVERSAL_KEYS not found in duel_harness.gd")
    universal = re.findall(r'"([^"]+)"', um.group(1))
    return rows, falls, shared, universal, src


def walk_fixtures():
    """Yields (filename, cell_name, step_dict) for every step carrying a string op, and reports the file census."""
    files = sorted(f for f in os.listdir(HERE) if f.endswith(".json"))
    step_files, case_only_files, unreadable = 0, [], []
    distinct_cells = set()
    for fn in files:
        path = os.path.join(HERE, fn)
        try:
            with open(path, encoding="utf-8") as fh:
                doc = json.load(fh)
        except Exception as exc:  # a fixture that will not parse is a finding, not a crash
            unreadable.append((fn, str(exc)))
            continue
        if not isinstance(doc, dict):
            continue
        cells = doc.get("scenarios")
        if not isinstance(cells, list):
            cells = doc.get("cases")
        if not isinstance(cells, list):
            continue
        has_steps = False
        for i, sc in enumerate(cells):
            if not isinstance(sc, dict):
                continue
            act = sc.get("act")
            if not isinstance(act, dict):
                continue
            steps = act.get("steps")
            if not isinstance(steps, list):
                continue
            for st in steps:
                if isinstance(st, dict) and isinstance(st.get("op"), str):
                    has_steps = True
                    yield fn, str(sc.get("name", "cell %d" % i)), st
        if has_steps:
            step_files += 1
        else:
            case_only_files.append(fn)
    print("== fixture files in this directory: %d" % len(files))
    print("==   with step cells: %d | with cells but NO steps: %d | unreadable: %d"
          % (step_files, len(case_only_files), len(unreadable)))
    if case_only_files:
        named = [f for f in case_only_files if f in ("choice_cases.json", "choice_controls.json", "kitab_cases.json")]
        print("==   cells-but-no-steps, counted not skipped: %d file(s); of them the `cases` fixtures are: %s"
              % (len(case_only_files), ", ".join(named) if named else "none present"))
        print("==   a `cases` cell drives the engine through trigger/script/min_prompts and carries no act.steps, so no"
              " step op can come from one. Others (first six): %s" % ", ".join(case_only_files[:6]))
    for fn, exc in unreadable:
        print("==   !! UNREADABLE %s: %s" % (fn, exc))


def main():
    rows, falls, shared, universal, src = parse_table()
    print("== STEP OP CORPUS SCAN  harness md5 %s  lines %d"
          % (hashlib.md5(src.encode("utf-8")).hexdigest(), src.count("\n") + 1))
    print("== TABLE rows=%d  falls_through entries=%d (true=%d false=%d)  shared=%d  universal=%d"
          % (len(rows), len(falls), sum(1 for v in falls.values() if v), sum(1 for v in falls.values() if not v),
             len(shared), len(universal)))
    missing = [o for o in rows if o not in falls]
    if missing:
        print("==   !! %d row(s) with NO falls-through entry (the harness refuses to judge these): %s"
              % (len(missing), ", ".join(sorted(missing))))
    print("== FALL THROUGH: %s - for the ops that fall through, the shared code is effectively part of the op and the"
          % GEN_NUMBERS)
    print("==   per-op rows are thinner than their length suggests. Source: %s" % GEN_SOURCE)
    print("== PROLOGUE: NOT VISIBLE TO THIS SCAN. Keys a chain reads between its loop line and its first arm are read"
          " for every op in that chain and appear in column 4 here as unlisted. Do not call a column-4 key dead"
          " without reading the harness.")

    ops = {}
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
    all_cells = set()
    for r in ops.values():
        all_cells |= r["cells"]

    print()
    print("== CENSUS: %d distinct cells carry at least one step, %d steps in total, %d distinct ops in the corpus"
          % (len(all_cells), sum(r["steps"] for r in ops.values()), len(ops)))

    def line(o, r, extra=""):
        return "  %-24s op-cells=%-5d steps=%-5d files=%-4d%s" % (o, len(r["cells"]), r["steps"], len(r["files"]), extra)

    print()
    print("COLUMN 1 - corpus ops WITH a row: %d ops, %d op-cells, %d steps"
          % (len(covered), sum(len(r["cells"]) for r in covered.values()),
             sum(r["steps"] for r in covered.values())))
    for o in sorted(covered, key=lambda x: (-len(covered[x]["cells"]), x)):
        print(line(o, covered[o], " keys_written=%d row=%d shared_allowed=%s"
                   % (len(covered[o]["keys"]), len(rows[o]), falls.get(o, "NO-ENTRY"))))

    print()
    print("COLUMN 2 - corpus ops with NO row (each step prints STEP OP NOT IN THE PER-OP KEY TABLE): %d ops, %d"
          " op-cells, %d steps"
          % (len(uncovered), sum(len(r["cells"]) for r in uncovered.values()),
             sum(r["steps"] for r in uncovered.values())))
    for o in sorted(uncovered, key=lambda x: (-len(uncovered[x]["cells"]), x)):
        print(line(o, uncovered[o], " keys_written=%d" % len(uncovered[o]["keys"])))

    print()
    print("COLUMN 3 - rows no fixture exercises: %d of %d rows" % (len(dead), len(rows)))
    for o in sorted(dead):
        print("  %-24s row_keys=%d falls=%s" % (o, len(rows[o]), falls.get(o, "NO-ENTRY")))

    print()
    print("COLUMN 4 - keys the corpus writes that the op's row AND its shared set do not list. Each prints STEP KEY NOT"
          " READ BY OP at run time. Counted per KEY, not per op.")
    pairs = []
    for o in covered:
        allowed = set(rows[o]) | set(universal)
        if falls.get(o, False):
            allowed |= set(shared)
        for k in covered[o]["keys"] - allowed:
            pairs.append((covered[o]["key_steps"][k], len(covered[o]["key_cells"][k]), o, k))
    pairs.sort(key=lambda x: (-x[0], x[2], x[3]))
    for steps, cells, o, k in pairs:
        print("  %-24s key=%-22s steps=%-4d op-cells=%-4d" % (o, k, steps, cells))
    print("  TOTAL %d key(s) across %d op(s), %d step(s)"
          % (len(pairs), len(set(p[2] for p in pairs)), sum(p[0] for p in pairs)))
    print()
    print("== nothing above is a verdict. Column 2 and column 4 are the table disagreeing with the corpus, column 3 is"
          " the corpus not covering the table, and column 4 additionally contains every prologue and act-level key this"
          " scan cannot see. Three lists on purpose.")


if __name__ == "__main__":
    main()
