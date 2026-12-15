#!/usr/bin/env python3
"""Scan the corpus for step keys the named op does not read.

ONE AUTHORITY FOR THE TABLE: this script does not parse the harness for ops. It runs gen_step_op_keys.py --emit and
uses the rows that come out, then checks those rows against the STEP_OP_KEYS block committed in the harness and prints
whether they agree. If the generator and the committed table disagree, the scan says so FIRST, because every number
below is then a number about a table that is not in force.

TWO COLUMNS, never merged:
  COLUMN 2 - ops used on a step that have NO row: the table cannot say anything about them, so nothing is checked.
  COLUMN 1 - keys present on a step that its op's row does not list (universal keys aside): the op does not read them.

UNITS: cells are distinct (fixture, cell name) pairs; steps are distinct step dicts. A file counts as reached only if
a cell in it was inspected, and this script inspects every fixture it can parse, so it reports files scanned, not
files attempted.
"""
import json
import re
import glob
import subprocess
import sys
from collections import defaultdict

HARNESS = sys.argv[1] if len(sys.argv) > 1 else "duel_harness.gd"
GEN = sys.argv[2] if len(sys.argv) > 2 else "gen_step_op_keys.py"

src = open(HARNESS, encoding="utf-8").read()

# --- the committed table, and the generator's table, compared before anything else ---
m = re.search(r"const STEP_OP_KEYS := \{(.*?)\n\}", src, re.S)
if not m:
    sys.exit("REFUSING TO SCAN: no STEP_OP_KEYS block in %s" % HARNESS)
committed_rows = [l for l in m.group(0).split("\n") if l.startswith('\t"')]

emitted = subprocess.run([sys.executable, GEN, HARNESS, "--emit"], capture_output=True, text=True)
if emitted.returncode != 0:
    sys.exit("REFUSING TO SCAN: the generator refused to emit.\n%s" % emitted.stdout + emitted.stderr)
_eo = emitted.stdout.split("\n")
_gs = next((i for i, l in enumerate(_eo) if l.startswith("const STEP_OP_KEYS :=")), None)
_ge = next((i for i in range(_gs, len(_eo)) if _eo[i] == "}"), None) if _gs is not None else None
if _gs is None or _ge is None:
    sys.exit("REFUSING TO SCAN: the generator's output has no STEP_OP_KEYS block.")
generated_rows = [l for l in _eo[_gs:_ge + 1] if l.startswith('\t"')]

table = {}
for line in generated_rows:
    mm = re.match(r'^\t"([a-z_0-9]+)":\s*\[(.*)\],$', line)
    if mm:
        table[mm.group(1)] = re.findall(r'"([a-z_0-9]+)"', mm.group(2))

mf = re.search(r"const STEP_OP_FALLS_THROUGH := \{(.*?)\n\}", src, re.S)
falls = dict((m.group(1), m.group(2) == "true") for m in re.finditer(r'"(\w+)":\s*(true|false)', mf.group(1))) if mf else {}
mp = re.search(r"const STEP_PROLOGUE_KEYS := \[(.*?)\]", src, re.S)
prologue = set(re.findall(r'"([a-z_0-9]+)"', mp.group(1))) if mp else set()
if not mp:
    sys.exit("REFUSING TO SCAN: STEP_PROLOGUE_KEYS is missing from %s, so the scan would charge the table's own gap "
             "(keys read before the dispatch are read for every op in that chain)." % HARNESS)
ms = re.search(r"const STEP_SHARED_KEYS := \[(.*?)\]", src, re.S)
shared = set(re.findall(r'"([a-z_0-9]+)"', ms.group(1))) if ms else set()
if not falls or not shared:
    sys.exit("REFUSING TO SCAN: STEP_OP_FALLS_THROUGH or STEP_SHARED_KEYS is missing from %s, so the table is not the "
             "three-part shape this scan reads (regenerate it)." % HARNESS)

# WHERE ELSE IS A FLAGGED KEY READ? The classification matters more than the count: a key read at act level while the
# fixture writes it on a step is a LEVEL defect, a key nothing in the file reads is a DEAD declaration, and a key read
# in the shared code is not a defect at all (it is allowed when the op falls through).
STEP_VARS = {"stp", "step"}


def receivers(key):
    """Coarse on purpose: the decision is 'read on a step dict or not'. A long receiver list is noise, not evidence."""
    out = set()
    for m in re.finditer(r'(\w+)\s*(?:\.\s*get\(|\[)\s*"%s"' % key, src):
        out.add(m.group(1))
    if out & STEP_VARS:
        return {"step"}
    return out

mu = re.search(r"const STEP_UNIVERSAL_KEYS := \[(.*?)\]", src, re.S)
universal = set(re.findall(r'"([a-z_0-9]+)"', mu.group(1))) if mu else set()

print("TABLE IN FORCE: generator emits %d rows, committed block has %d rows, identical=%s"
      % (len(generated_rows), len(committed_rows), generated_rows == committed_rows))
if generated_rows != committed_rows:
    print("  !! THE GENERATOR AND THE COMMITTED TABLE DISAGREE - every number below is about the GENERATOR's table,")
    print("  !! not the one the harness runs with. Regenerate or revert the generator before quoting these.")
print("UNIVERSAL KEYS (allowed on every step, whatever the op): %s" % ", ".join(sorted(universal)))
print("SHARED KEYS (allowed only when the op falls through): %s" % ", ".join(sorted(shared)))
print("PROLOGUE KEYS (read before the dispatch, so every op in that chain reads them): %s" % ", ".join(sorted(prologue)))
print("FALLS_THROUGH: %d true, %d false" % (sum(1 for v in falls.values() if v), sum(1 for v in falls.values() if not v)))
print()

files_scanned = 0
files_skipped = 0
cells = 0
steps = 0
col1_cells = defaultdict(set)
col1_keys = defaultdict(lambda: defaultdict(int))
col1_where = defaultdict(lambda: defaultdict(set))
col1_dead = defaultdict(list)
col2_cells = defaultdict(set)

for fn in sorted(glob.glob("*.json")):
    try:
        d = json.load(open(fn, encoding="utf-8"))
    except Exception:
        files_skipped += 1
        continue
    if not isinstance(d, dict):
        files_skipped += 1
        continue
    # `cases` IS A FIXTURE SHAPE TOO: choice_cases/choice_controls/kitab_cases carry it, choice_run.gd:41-45 reads it and
    # duel_harness.gd:2581 accepts it as a fallback. Skipping it silently was a hole in the scan, not in the corpus.
    key = ("scenarios" if isinstance(d.get("scenarios"), list) else
           "cells" if isinstance(d.get("cells"), list) else
           "cases" if isinstance(d.get("cases"), list) else None)
    if not key:
        files_skipped += 1
        continue
    files_scanned += 1
    for sc in d[key]:
        act = sc.get("act") if isinstance(sc, dict) else None
        if not isinstance(act, dict) or not isinstance(act.get("steps"), list):
            continue
        cells += 1
        cid = (fn, str(sc.get("name", "?")))
        for st in act["steps"]:
            if not isinstance(st, dict) or "op" not in st:
                continue
            steps += 1
            op = str(st["op"])
            if op not in table:
                col2_cells[op].add(cid)
                continue
            if op not in falls:
                sys.exit("REFUSING TO SCAN: op '%s' has a row and no falls_through entry." % op)
            allowed = set(table[op]) | universal | prologue | (shared if falls[op] else set())
            bad = [k for k in st.keys() if k not in allowed]
            if bad:
                col1_cells[op].add(cid)
                for b in bad:
                    col1_keys[op][b] += 1
                    r = receivers(b)
                    col1_where[b][op].add(tuple(r))
                    if not r:
                        col1_dead[b].append((fn, str(sc.get("name", "?"))))

print("SCOPE: %d fixture files scanned, %d skipped (unparsable or no scenarios/cells list), %d cells with act.steps,"
      % (files_scanned, files_skipped, cells))
print("       %d steps inspected. Predicate for column 1: a key on the step that its op's row does not list and that" % steps)
print("       is not universal, not a prologue key, and not a shared key the op reaches. Predicate for column 2: an op on a step with no row in the table at all.")
print()

print("COLUMN 2 - OPS WITH NO ROW (named, with their cells):")
if not col2_cells:
    print("  none")
for op in sorted(col2_cells, key=lambda o: -len(col2_cells[o])):
    sample = sorted(col2_cells[op])[0]
    print("  %-20s %3d cell(s)  e.g. %s :: %s" % (op, len(col2_cells[op]), sample[0], sample[1][:60]))
print("  TOTAL: %d op(s), %d cell(s)" % (len(col2_cells), len(set().union(*col2_cells.values())) if col2_cells else 0))
print()

print("COLUMN 1a - DEAD: KEYS NOTHING IN THE HARNESS READS (a declaration that cannot do anything):")
if not col1_dead:
    print("  none")
for k in sorted(col1_dead, key=lambda k: -len(col1_dead[k])):
    print("  %-22s %3d cell(s)  e.g. %s :: %s" % (k, len(col1_dead[k]), col1_dead[k][0][0], col1_dead[k][0][1][:56]))
print("  TOTAL: %d key(s), %d cell(s)" % (len(col1_dead), len({c for v in col1_dead.values() for c in v})))
print()
print("COLUMN 1b - LEVEL: KEYS READ SOMEWHERE ELSE, so the key works but not where this step writes it:")
for k in sorted(col1_where):
    if k in col1_dead:
        continue
    ops = ", ".join("%s->%s" % (o, "/".join(sorted({".".join(sorted(t)) for t in ts}))[:40] or "?") for o, ts in sorted(col1_where[k].items()))
    print("  %-22s %s" % (k, ops))
print()
print("COLUMN 1 - ALL KEYS THE OP DOES NOT READ (named, per op, with cell counts):")
total1 = len(set().union(*col1_cells.values())) if col1_cells else 0
for op in sorted(col1_cells, key=lambda o: -len(col1_cells[o])):
    keys = ", ".join("%s x%d" % (k, v) for k, v in sorted(col1_keys[op].items(), key=lambda kv: -kv[1]))
    print("  %-20s %3d cell(s)  falls_through=%-5s  %s" % (op, len(col1_cells[op]), str(falls[op]), keys))
print("  TOTAL: %d op(s), %d cell(s)" % (len(col1_cells), total1))
print()
both = (set().union(*col1_cells.values()) & set().union(*col2_cells.values())) if (col1_cells and col2_cells) else set()
print("OVERLAP: %d cell(s) appear in both columns (a step with two ops cannot; a cell with two steps can)." % len(both))
