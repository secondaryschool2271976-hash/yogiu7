#!/usr/bin/env python3
"""Regenerate STEP_OP_KEYS from the op branches themselves.

Nothing in this file is a list of names to keep up to date. Three things are DISCOVERED, and the script refuses to
emit a table when any of them comes back empty:

  1. THE DISPATCH VARIABLES. A step dispatch is an `if/elif <ident> == "<name>"` whose branch body reads the step
     dict (stp.get/step.get/stp[/step[). A comparison that never touches the step dict is not a step dispatch. The
     earlier versions carried typ|sop|s_op0 and then typ|sop|s_op0|s_op, and each time the list missed a chain:
     banish_pile is dispatched on s_op at the SEQ chain and was reported as an op that does not exist.

  2. EACH CHAIN'S SHARED TAIL. A branch that does not end in continue/return falls through to the code after the
     dispatch chain, inside the same `for <var> in ...` loop. So the loop is found by indentation, and the tail is
     everything from the LAST branch's end to the loop's end. The earlier versions hardcoded this as a line range
     (14112..14462), and after one harness commit that range captured expect_fd's branch: the tail grew to include
     `want` and `card`, and every op that falls through silently GRANTED them. That is the exact defect the table
     exists to catch, inside the table's own generator.

  3. THE OP NAMES, from those comparisons, unioned across chains because the table answers "does the op read this
     key", not "does this one branch read it".

ACCEPTANCE FOR THIS SCRIPT: run it against the harness it was last run against and the emitted rows must be
BYTE-IDENTICAL to the committed table. A different table means the generator has changed what the table means.
"""
import re
import sys

SRC = sys.argv[1] if len(sys.argv) > 1 else "duel_harness.gd"
EMIT = "--emit" in sys.argv[2:]

lines = open(SRC, encoding="utf-8").read().split("\n")

STEP_KEY = re.compile(r'\b(?:stp|step)\s*\.\s*(?:get|has)\(\s*"([a-z_0-9]+)"')
STEP_KEY2 = re.compile(r'\b(?:stp|step)\s*\[\s*"([a-z_0-9]+)"\s*\]')
CMP_ANY = re.compile(r'^(\s*)(?:el)?if\s+([A-Za-z_][A-Za-z_0-9]*)\s*==\s*"([a-z_0-9]+)"(.*)$')
FOR_ANY = re.compile(r'^(\s*)for\s+([A-Za-z_][A-Za-z_0-9]*)\s+in\s+')

UNIVERSAL = {"op", "p", "z", "expect", "answers", "list_picks", "list_ans", "frames", "note"}


def indent_of(line):
    return len(line) - len(line.lstrip("\t"))


def reads_step(body):
    return bool(STEP_KEY.search(body) or STEP_KEY2.search(body))


def keys_in(body):
    return set(STEP_KEY.findall(body)) | set(STEP_KEY2.findall(body))


def block_end(start, indent, limit=None):
    """First line at or after start+1 whose indent is <= indent (or the file end)."""
    stop = len(lines) if limit is None else limit
    for j in range(start + 1, stop):
        if lines[j].strip() and indent_of(lines[j]) <= indent:
            return j - 1
    return stop - 1


def branch_end(start, indent):
    """A branch ends at the next if/elif at its own indent, whatever it compares (see BOUNDARY below)."""
    for b in all_cmp:
        if b["line"] > start and b["indent"] <= indent:
            return b["line"] - 1
    return block_end(start, indent)


# ---- 1. the step loops, by indentation ----
loops = []
for i, line in enumerate(lines):
    m = FOR_ANY.match(line)
    if not m:
        continue
    base = len(m.group(1))
    end = block_end(i, base)
    body = "\n".join(lines[i:end + 1])
    if reads_step(body):
        loops.append({"start": i, "end": end, "var": m.group(2)})

if not loops:
    sys.exit("REFUSING TO EMIT: no `for <var> in ...` loop in %s reads the step dict, so no chain was found. "
             "A table emitted from this state would be a plausible table built on nothing." % SRC)

# ---- 2. the dispatch candidates, by indentation ----
# A BRANCH ENDS AT THE NEXT `if`/`elif` AT ITS OWN INDENT, whatever variable that comparison uses. The first version
# only stopped at comparisons on an OP variable, so a block guarded by `if str(stp.get("op", "activate")) == "st_menu":`
# - a comparison on an EXPRESSION, not a variable - was swallowed by the branch above it. That is how destroy and
# send_gy came to be credited with ctx, expect_can, loc, mask_has, mask_not and turn, and how send_gy was given a
# chain tail it never reaches.
BOUNDARY = re.compile(r'^(\s*)(?:(?:el)?if\s+.*==\s*"|else\s*:)')
all_cmp = []
for i, line in enumerate(lines):
    m = BOUNDARY.match(line)
    if m:
        all_cmp.append({"line": i, "indent": len(m.group(1))})

cands = []
for i, line in enumerate(lines):
    m = CMP_ANY.match(line)
    if not m:
        continue
    cands.append({
        "line": i,
        "indent": len(m.group(1)),
        "var": m.group(2),
        "ops": [m.group(3)] + re.findall(r'or\s+[A-Za-z_][A-Za-z_0-9]*\s*==\s*"([a-z_0-9]+)"', m.group(4)),
    })

# WHICH VARIABLE HOLDS THE STEP'S OP. This is the structural fact that separates a step dispatch from any other
# comparison: the variable is ASSIGNED FROM the step's "op" key, e.g. `var sop: String = str(stp["op"])`. A branch
# that merely reads the step dict somewhere is not a dispatch (`if act_kind == "st_native":` contains a whole chain),
# and a branch that reads NOTHING is still an op (`spell`, `enforce`, `probe` have empty rows), so neither "reads the
# step dict" nor "is empty" can decide it. The assignment can.
OP_ASSIGN = re.compile(r'\bvar\s+([A-Za-z_][A-Za-z_0-9]*)\s*:\s*String\s*=\s*str\(\s*(?:stp|step)\s*(?:\[\s*"op"\s*\]|\.get\(\s*"op")')
op_vars = set()
for line in lines:
    m = OP_ASSIGN.search(line)
    if m:
        op_vars.add(m.group(1))

if not op_vars:
    sys.exit("REFUSING TO EMIT: no variable in %s is assigned from the step's \"op\" key, so there is no way to tell "
             "a step dispatch from any other comparison." % SRC)

dispatches = []
for c in cands:
    if c["var"] not in op_vars:
        continue
    c["end"] = branch_end(c["line"], c["indent"])
    dispatches.append(c)

if not dispatches:
    sys.exit("REFUSING TO EMIT: %d `== \"...\"` comparisons were found and NOT ONE of their branch bodies reads "
             "the step dict, so no dispatch was recognised. The pattern has changed or the wrong file was passed."
             % len(cands))

vars_found = sorted({d["var"] for d in dispatches})

# ---- 3. each chain's shared tail, from the last branch's end to the loop's end ----
tail_by_loop = []
for lo in loops:
    inside = [d for d in dispatches if lo["start"] < d["line"] < lo["end"]]
    tail = set()
    if inside:
        tail = keys_in("\n".join(lines[max(d["end"] for d in inside) + 1:lo["end"] + 1]))
    tail_by_loop.append((lo, inside, tail))

# THE TAIL STARTS AFTER THE WHOLE DISPATCH CHAIN, not after the last dispatch branch: the chain ends with an `else`
# (the unknown-op block) and the fall-through code lives after THAT. Taking the last branch's end instead put the else
# inside the tail range and, once branches were bounded properly, produced an empty tail for every chain.
tails = []
OPV = "|".join(sorted(op_vars))
CHAIN_ARM = re.compile(r'\s*(?:(?:el)?if\s+(?:%s)\s*==|else\s*:)' % OPV)
for lo, inside, _t in tail_by_loop:
    if not inside:
        continue
    ind = inside[0]["indent"]
    # THE CHAIN IS THE RUN OF ARMS AT THE DISPATCH INDENT, and its last arm is the `else:` that refuses an unknown op.
    # The tail starts at the first line at that indent AFTER the else arm's body - found by indentation (block_end), not
    # by looking for another comparison, because the shared frame loop that follows starts with `if stp.get("dbg", ...)`
    # and contains no `==` at all. That is why every earlier attempt either ran to the loop end or stopped at the next
    # arm of the same chain.
    tail_start = lo["end"] + 1
    for j in range(inside[0]["line"], lo["end"] + 1):
        if lines[j].strip() and indent_of(lines[j]) == ind and lines[j].strip().startswith("else:"):
            tail_start = block_end(j, ind) + 1
            break
    tails.append((lo, inside, keys_in("\n".join(lines[tail_start:lo["end"] + 1]))))

tail_of = {}
for lo, inside, tail in tails:
    for d in inside:
        tail_of[id(d)] = tail

table = {}
fallthrough_ops = []
for d in dispatches:
    body = lines[d["line"] + 1:d["end"] + 1]
    keys = keys_in("\n".join(body))
    last = ""
    for b in reversed(body):
        t = b.strip()
        if t and not t.startswith("#"):
            last = t
            break
    if not (last == "continue" or last.startswith("return")):
        keys |= tail_of.get(id(d), set())
        fallthrough_ops.extend(d["ops"])
    for op in d["ops"]:
        table.setdefault(op, set()).update(keys)

rows = {op: sorted(k - UNIVERSAL) for op, k in table.items()}

if not rows:
    sys.exit("REFUSING TO EMIT: %d dispatches produced ZERO ops." % len(dispatches))

checks = [
    ("hand_activate lists expect_refused", "expect_refused" in rows.get("hand_activate", [])),
    ("activate lists pick_loc", "pick_loc" in rows.get("activate", [])),
    ("activate lists pick_i", "pick_i" in rows.get("activate", [])),
    ("activate lists designate", "designate" in rows.get("activate", [])),
    # CORRECTED 2026-12-15: this check used to assert the opposite. The turn branch reads step["tp"] in the TURN
    # step write that flips the turn player, so "turn must not list tp" was wrong and is withdrawn.
    ("turn lists tp", "tp" in rows.get("turn", [])),
    ("end_turn does NOT list tp", "tp" not in rows.get("end_turn", [])),
]

print("step-op variables (assigned from the step's \"op\" key): %s" % sorted(op_vars))
print("dispatch variables compared: %s" % vars_found)
print("step loops found: %d, dispatch chains with a tail: %d" % (len(loops), len(tails)))
print("  tails: %s" % [(lo["var"], sorted(t)) for lo, inside, t in tails if t])
print("ops found: %d, of which %d fall through to a chain tail" % (len(rows), len(set(fallthrough_ops))))
print()
for name, ok in checks:
    print("  %-38s %s" % (name, "PASS" if ok else "FAIL"))
print()

if EMIT:
    out = ["const STEP_OP_KEYS := {"]
    for op in sorted(rows):
        out.append('\t"%s": [%s],' % (op, ", ".join('"%s"' % k for k in rows[op])))
    out.append("}")
    print("\n".join(out))
else:
    for op in sorted(rows):
        print("  %-22s %s" % (op, ", ".join(rows[op])))
