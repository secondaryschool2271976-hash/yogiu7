#!/usr/bin/env python3
"""Regenerate STEP_OP_KEYS from the op branches themselves.

Nothing in this file is a list of names to keep up to date. Three things are DISCOVERED, and the script refuses to
emit a table when any of them comes back empty:

  1. THE DISPATCH VARIABLES. A step dispatch is an `if/elif <ident> == "<name>"` whose branch body reads the step
     dict (stp.get/step.get/stp[/step[). A comparison that never touches the step dict is not a step dispatch. The
     earlier versions carried typ|sop|s_op0 and then typ|sop|s_op0|s_op, and each time the list missed a chain:
     banish_pile is dispatched on s_op at the SEQ chain and was reported as an op that does not exist.

  2. EACH CHAIN'S SHARED CODE. The shared code is what a falling-through arm reaches AFTER the dispatch chain, and the
     chain's last arm is the `else:` that refuses an unknown op. So the shared code starts at the first line at the
     dispatch indent after that arm's body. IT CANNOT BE FOUND BY LOOKING FOR A COMPARISON: it begins with
     `if stp.get("dbg", false):` and contains no `==` at all, which is why three earlier definitions of "the tail"
     failed in opposite directions - keyed on the next comparison they ran to the loop end, keyed on the last branch
     they stopped at the next ARM of the same chain. Read this before changing anything below that touches `else:`.

     THE SHARED CODE IS ONE FACT AND IS EMITTED ONCE (STEP_SHARED_KEYS), not copied into every op's row, and an op
     may only claim it when that op's arm FALLS THROUGH (STEP_OP_FALLS_THROUGH). An arm that ends in continue/return
     never reaches the shared code, so for it those keys are exactly as dead as any other key the op does not read.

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

# ---- 3. per-arm keys, each arm's own terminator, and each chain's shared code ----
OPV = "|".join(sorted(op_vars))


def last_statement(body, arm_indent):
    """The arm's own last statement, and whether it terminates unconditionally."""
    stmts = [(indent_of(l), l.strip()) for l in body if l.strip() and not l.strip().startswith("#")]
    if not stmts:
        return "", "empty"
    ind, t = stmts[-1]
    terminates = t == "continue" or t.startswith("return")
    if ind == arm_indent:
        return t, ("always" if terminates else "falls")
    # a nested block ends the arm: terminating inside an `if` is a terminator on ONE path only
    return t, ("conditional" if terminates or t.startswith("if ") else "falls")


# THE PROLOGUE: keys read between the loop line and the chain's FIRST arm. They run BEFORE the dispatch, so they are
# read for every op in that chain whatever the arm's terminator - there is no fall-through question to ask, and the
# shared set (which starts after the else arm) cannot cover them. Measured per chain, not assumed.
prologues = {}
for lo in loops:
    inside = [d for d in dispatches if lo["start"] < d["line"] < lo["end"]]
    if not inside:
        continue
    first = min(d["line"] for d in inside)
    pk = keys_in("\n".join(lines[lo["start"]:first]))
    if pk:
        prologues.setdefault(inside[0]["var"], (lo["start"] + 1, set()))[1].update(pk)

arms = []
seen_chains = set()
for lo in loops:
    inside = [d for d in dispatches if lo["start"] < d["line"] < lo["end"]]
    if not inside:
        continue
    # ONE ENTRY PER DISTINCT CHAIN. A nested `for` inside the step body also "reads the step dict", so the same chain
    # is reached through several loops; the outermost one owns it and the rest are the same fact counted again.
    ck = tuple(d["line"] for d in inside)
    if ck in seen_chains:
        continue
    seen_chains.add(ck)
    ind = inside[0]["indent"]
    # THE SHARED CODE STARTS AFTER THE CHAIN'S `else:` ARM, found by indentation (see the docstring).
    shared_start = lo["end"] + 1
    has_else = False
    for j in range(inside[0]["line"], lo["end"] + 1):
        if lines[j].strip() and indent_of(lines[j]) == ind and lines[j].strip().startswith("else:"):
            shared_start = block_end(j, ind) + 1
            has_else = True
            break
    shared = keys_in("\n".join(lines[shared_start:lo["end"] + 1])) if has_else else set()
    for d in inside:
        body = lines[d["line"] + 1:d["end"] + 1]
        last, term = last_statement(body, d["indent"] + 1)
        arms.append({"d": d, "keys": keys_in("\n".join(body)), "term": term, "last": last,
                     "loop": lo["var"], "shared": shared})

if not arms:
    sys.exit("REFUSING TO EMIT: %d dispatch chains were found and not one arm was read, so there is nothing to emit."
             % len(dispatches))

shared_all = set()
for a in arms:
    shared_all |= a["shared"]
if not shared_all:
    sys.exit("REFUSING TO EMIT: no chain's shared code was found (no `else:` arm closed any chain), so the shared key "
             "set would be empty and every op would look like it reads nothing beyond its own branch.")

table = {}
falls = {}
why = {}
for a in arms:
    f = a["term"] != "always"
    for op in a["d"]["ops"]:
        table.setdefault(op, set()).update(a["keys"])
        # an op reached through two arms falls through if EITHER arm does: the shared code runs on that path
        falls[op] = falls.get(op, False) or f
        why.setdefault(op, a["term"] if a["term"] != "always" else "always")

rows = {op: sorted(k - UNIVERSAL) for op, k in table.items()}
missing = sorted(op for op in rows if op not in falls)
if missing:
    sys.exit("REFUSING TO EMIT: %d op(s) have a row and no falls_through entry (%s). A map with holes lets the check "
             "default an op to one answer without saying so." % (len(missing), ", ".join(missing[:8])))

checks = [
    ("hand_activate lists expect_refused", "expect_refused" in rows.get("hand_activate", [])),
    # CORRECTED FOR THE SPLIT (2026-12-15): these three used to assert the key sat in activate's OWN row, which it only
    # ever did because the old generator merged the shared code into every falling-through row. The real fact is that
    # activate can declare them: its row or the shared set it reaches.
    ("activate can declare pick_loc", "pick_loc" in rows.get("activate", []) or (falls.get("activate") and "pick_loc" in shared_all)),
    ("activate can declare pick_i", "pick_i" in rows.get("activate", []) or (falls.get("activate") and "pick_i" in shared_all)),
    ("activate can declare designate", "designate" in rows.get("activate", []) or (falls.get("activate") and "designate" in shared_all)),
    # CORRECTED 2026-12-15: this check used to assert the opposite. The turn branch reads step["tp"] in the TURN
    # step write that flips the turn player, so "turn must not list tp" was wrong and is withdrawn.
    ("turn lists tp", "tp" in rows.get("turn", [])),
    ("end_turn does NOT list tp", "tp" not in rows.get("end_turn", [])),
    # THE SHAPE (parent ruling 2026-12-15): rows are per-op only, the shared code is one fact, and every op says
    # whether it reaches it. A row that still carries a shared key means the split was not applied.
    # THE DEFECT THE SPLIT EXISTS TO STOP: an op that never reaches the shared code must not carry its keys.
    ("expect_fd's row carries no shared key", not (set(rows.get("expect_fd", [])) & shared_all)),
    ("destroy's row carries no shared key", not (set(rows.get("destroy", [])) & shared_all)),
    ("every op has a falls_through entry", all(o in falls for o in rows)),
    ("expect_fd does NOT fall through", falls.get("expect_fd") is False),
    ("send_gy DOES fall through", falls.get("send_gy") is True),
]

print("step-op variables (assigned from the step's \"op\" key): %s" % sorted(op_vars))
print("dispatch variables compared: %s" % vars_found)
print("step loops found: %d, arms read: %d" % (len(loops), len(arms)))
for a in arms:
    if a["shared"]:
        print("  shared code after the else arm, loop over %s: %s" % (a["loop"], sorted(a["shared"] - UNIVERSAL)))
print("ops found: %d; fall through to the shared code: %d; do not: %d"
      % (len(rows), sum(1 for o in rows if falls[o]), sum(1 for o in rows if not falls[o])))
# OPS DISPATCHED BY MORE THAN ONE ARM. The map is per op, so when two arms disagree the op falls through if EITHER
# does - the safe direction, because it never calls a live key dead. The cost is that on the path of an arm that
# continues, the shared keys are still allowed. Print every such op with each arm's own terminator so the cost is
# visible instead of implied.
multi = {}
for a in arms:
    for op in a["d"]["ops"]:
        multi.setdefault(op, []).append((a["d"]["line"] + 1, a["term"]))
for op in sorted(multi):
    if len(multi[op]) > 1:
        print("  MULTI-ARM op '%s': %s -> falls_through=%s"
              % (op, ["line %d: %s" % t for t in multi[op]], falls[op]))
print("  ops dispatched by more than one arm: %d" % sum(1 for o in multi if len(multi[o]) > 1))
print("  conditional terminators (a nested if returns, so the arm still falls through): %s"
      % sorted({o for o in rows if why.get(o) == "conditional"}))
print("  shared keys (one set, %d): %s" % (len(shared_all - UNIVERSAL), sorted(shared_all - UNIVERSAL)))
for _v in sorted(prologues):
    print("  PROLOGUE of the %s chain (loop line %d), read for every op: %s"
          % (_v, prologues[_v][0], sorted(prologues[_v][1] - UNIVERSAL)))
print()
for name, ok in checks:
    print("  %-38s %s" % (name, "PASS" if ok else "FAIL"))
print()

if EMIT:
    out = ["const STEP_OP_KEYS := {"]
    for op in sorted(rows):
        out.append('\t"%s": [%s],' % (op, ", ".join('"%s"' % k for k in rows[op])))
    out.append("}")
    out.append("")
    out.append("## DOES EACH OP'S ARM FALL THROUGH TO THE SHARED CODE BELOW THE CHAIN? Generated from each arm's own")
    out.append("## terminator, never defaulted: `continue`/`return` as the arm's own last statement means the shared code")
    out.append("## never runs for that op, so STEP_SHARED_KEYS are dead keys for it. A nested `if` that returns is NOT a")
    out.append("## terminator - that path only.")
    out.append("const STEP_OP_FALLS_THROUGH := {")
    for op in sorted(falls):
        out.append('\t"%s": %s,' % (op, "true" if falls[op] else "false"))
    out.append("}")
    out.append("")
    out.append("## THE SHARED CODE'S KEYS, ONCE (parent ruling 2026-12-15). Read in the code after the dispatch chain's")
    out.append("## `else:` arm; an op may declare them only when STEP_OP_FALLS_THROUGH says its arm reaches that code.")
    out.append("const STEP_SHARED_KEYS := [%s]" % ", ".join('"%s"' % k for k in sorted(shared_all - UNIVERSAL)))
    out.append("")
    out.append("## THE LOOP PROLOGUE'S KEYS, ONCE (parent ruling 2026-12-15). Read between the loop line and the chain's")
    out.append("## first arm, so they run BEFORE the dispatch: every op in the chain reads them whatever its terminator, and")
    out.append("## STEP_SHARED_KEYS cannot cover them because it starts after the else arm. Per chain, with the loop line the")
    out.append("## measurement came from; the list below is their union, because the check sees an op and not its chain.")
    for _v in sorted(prologues):
        out.append("##   %s (loop line %d): %s" % (_v, prologues[_v][0], ", ".join(sorted(prologues[_v][1] - UNIVERSAL))))
    _allpro = set()
    for _v in prologues:
        _allpro |= prologues[_v][1]
    out.append("const STEP_PROLOGUE_KEYS := [%s]" % ", ".join('"%s"' % k for k in sorted(_allpro - UNIVERSAL)))
    print("\n".join(out))
else:
    for op in sorted(rows):
        print("  %-22s %s" % (op, ", ".join(rows[op])))
