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


def prologue_regions(src_lines):
    """LOWER BOUND on chain prologues: the lines between a `for` loop and the first `if <dispatchvar> == "..."` arm
    inside it. The dispatch variables are the four the generator discovered (sop, s_op, s_op0, typ), taken from its
    output rather than re-derived here. A chain that starts AFTER another chain in the same loop is not found by this
    rule, so the set is a floor and the report says so."""
    dvars = {"sop", "s_op", "s_op0", "typ"}
    arm_re = re.compile(r'^\s*(?:el)?if\s+(\w+)\s*==\s*"')
    for_re = re.compile(r'^(\s*)for\s+.*\bin\b.*:\s*$')
    out = []
    for i, l in enumerate(src_lines):
        m = for_re.match(l)
        if not m:
            continue
        ind = len(m.group(1))
        j = i + 1
        while j < len(src_lines) and j < i + 400:
            s = src_lines[j]
            if s.strip() == "":
                j += 1
                continue
            if len(s) - len(s.lstrip("\t")) <= ind:
                break
            am = arm_re.match(s)
            if am and am.group(1) in dvars:
                out.append((i + 1, j + 1))
                break
            j += 1
    return out


def read_sites(src_lines, key, regions):
    """Every line that mentions the key as a literal, labelled by how it is read."""
    sites = []
    needle = '"%s"' % key
    for n, line in enumerate(src_lines, start=1):
        if needle not in line:
            continue
        if re.search(r'\bact\.get\(%s' % re.escape(needle), line) or re.search(r'\bsc\.get\(%s' % re.escape(needle), line):
            label = "act"
        elif any(a <= n <= b for a, b in regions):
            label = "prologue"
        elif "get(%s" % needle in line:
            label = "dict-get"
        else:
            label = "literal"
        sites.append((n, label))
    return sites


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

    lines = src.split("\n")
    regions = prologue_regions(lines)
    print()
    print("COLUMN 4 ANNOTATED - WHERE EACH OF THOSE KEYS IS READ. This is the read that decides whether a column-4"
          " entry is a fixture mistake, a thin row, or an act-level key written on a step.")
    print("  prologue regions found (LOWER BOUND; rule: a for loop up to the first dispatch arm inside it): %s"
          % ", ".join("%d->%d" % r for r in regions))
    print("  a chain that starts after another chain in the same loop is NOT found by that rule, so a key with no"
          " prologue site can still be a prologue key.")
    for steps, cells, o, k in pairs:
        sites = read_sites(lines, k, regions)
        if not sites:
            verdict = "NO READ SITE ANYWHERE (dead key: nothing in this file reads it)"
        else:
            labels = sorted({lab for _, lab in sites})
            where = ",".join(str(n) for n, _ in sites[:6]) + ("..." if len(sites) > 6 else "")
            if labels == ["act"]:
                verdict = "ACT-LEVEL ONLY at line(s) %s" % where
            elif "prologue" in labels:
                verdict = "read in a PROLOGUE at line(s) %s (also: %s)" % (where, ",".join(labels))
            else:
                verdict = "read at line(s) %s (%s)" % (where, ",".join(labels))
        print("  %-22s key=%-20s steps=%-3d %s" % (o, k, steps, verdict))
    print()
    print("== nothing above is a verdict. Column 2 is the table missing an op, column 3 is the corpus not covering the"
          " table, and column 4 is split by the annotation into dead keys, act-level keys written on a step, prologue"
          " keys a row cannot carry, and keys read somewhere else. Four populations, four fixes.")


if __name__ == "__main__":
    main()
