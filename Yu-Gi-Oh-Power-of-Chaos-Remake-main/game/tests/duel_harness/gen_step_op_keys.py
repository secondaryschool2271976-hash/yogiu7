#!/usr/bin/env python3
"""Regenerate STEP_OP_KEYS from the op branches themselves.

Reads duel_harness.gd, finds every `if/elif <var> == "op"` dispatch (var is the step variable: `typ` on the
p16_steps chain, `sop` on the st_native chain), takes each branch body up to the next dispatch at the same
indent, and collects every stp/step key read inside it. A branch that does NOT end in `continue`/`return`
falls through to that chain's shared tail, so the tail's reads are added for it as well.

Union across chains: an op name that exists in both chains gets the union of both bodies, because the table
answers "does the op read this key", not "does this one branch read it".
"""
import re, sys, json

SRC = sys.argv[1] if len(sys.argv) > 1 else "duel_harness.gd"
lines = open(SRC, encoding="utf-8").read().split("\n")

DISP = re.compile(r'^(\s*)(?:el)?if\s+(typ|sop|s_op0|s_op|op)\s*==\s*"(?P<first>[a-z_0-9]+)"(?P<rest>.*)$')
KEY = re.compile(r'\b(?:stp|step)\s*\.\s*(?:get|has)\(\s*"([a-z_0-9]+)"')
KEY2 = re.compile(r'\b(?:stp|step)\s*\[\s*"([a-z_0-9]+)"\s*\]')

def chain_tail(start_marker, end_marker):
    """keys read in the shared tail of a chain, between the two line markers (1-based)."""
    seg = "\n".join(lines[start_marker-1:end_marker])
    return set(KEY.findall(seg)) | set(KEY2.findall(seg))

# chain B (st_native): for stp at 12888, tail from the "drive the handler" comment to the next chain's for
tailB = chain_tail(14112, 14462)
# chain A (p16): the only post-dispatch read is step.get("expect"), which is universal
tailA = set()

disp = []
for i, l in enumerate(lines, 1):
    m = DISP.match(l)
    if not m: continue
    ops = [m.group("first")]
    for extra in re.findall(r'or\s+(?:typ|sop|s_op0|s_op|op)\s*==\s*"([a-z_0-9]+)"', m.group("rest")):
        ops.append(extra)
    disp.append((i, len(m.group(1)), m.group(2), ops))

table = {}
for idx, (ln, indent, var, ops) in enumerate(disp):
    end = len(lines)
    for ln2, indent2, var2, _ in disp[idx+1:]:
        if indent2 <= indent:
            end = ln2 - 1
            break
    body = lines[ln:end]                       # body lines, dispatch line excluded
    keys = set(KEY.findall("\n".join(body))) | set(KEY2.findall("\n".join(body)))
    last = ""
    for b in reversed(body):
        t = b.strip()
        if t and not t.startswith("#"):
            last = t
            break
    falls_through = not (last == "continue" or last == "return" or last.startswith("return"))
    if falls_through:
        keys |= (tailB if var in ("sop",) else tailA)
    for op in ops:
        table.setdefault(op, set()).update(keys)

UNIVERSAL = {"op","p","z","expect","answers","list_picks","list_ans","frames","note"}
rows = {op: sorted(k - UNIVERSAL) for op, k in table.items()}

# ---- acceptance readings from the parent, which the generator must reproduce ----
checks = [
    ("hand_activate lists expect_refused", "expect_refused" in rows.get("hand_activate", [])),
    ("activate lists pick_loc",           "pick_loc" in rows.get("activate", [])),
    ("activate lists pick_i",             "pick_i" in rows.get("activate", [])),
    ("activate lists designate",          "designate" in rows.get("activate", [])),
    ("turn does NOT list tp",             "tp" not in rows.get("turn", [])),
    ("end_turn does NOT list tp",         "tp" not in rows.get("end_turn", [])),
]
print("ops found: %d" % len(rows))
print("tail keys (st_native shared loop): %s" % sorted(tailB - UNIVERSAL))
print()
for name, ok in checks:
    print("  %-38s %s" % (name, "PASS" if ok else "FAIL"))
print()
if len(sys.argv) > 2 and sys.argv[2] == "--emit":
    out = ["const STEP_OP_KEYS := {"]
    for op in sorted(rows):
        out.append('\t"%s": [%s],' % (op, ", ".join('"%s"' % k for k in rows[op])))
    out.append("}")
    print("\n".join(out))
else:
    for op in sorted(rows):
        print("  %-22s %s" % (op, ", ".join(rows[op])))
