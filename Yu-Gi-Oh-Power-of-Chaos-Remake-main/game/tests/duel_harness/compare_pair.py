#!/usr/bin/env python3
"""Verdict for a two-client online cell, read from the clients' own XSTATE lines (net_client.gd _xstate), not from field= greps.
usage: compare_pair.py <host.log> <guest.log> [key=value ...]   exit 0 pass, 1 fail.
Checks (each counted): both logs end with a TRAILER failed=0 and RESULT fail=0; both print XSTATE; host XSTATE == guest XSTATE
(role-neutral A=guest, B=host: LP, field cells with ATK and flags, GY, banish). Optional expectations on the shared state:
  A.lp=7000 B.lp=8000 A.field=<substring> B.field=<substring> A.nofield=<substring> ...  (substring of 'field=[...]' text).
Prints one PAIR line with asserted=N failed=M and both values. A missing line is a failure, never a pass."""
import re, sys
def rd(p):
    try: return open(p, errors="replace").read()
    except OSError: return ""
h, g = rd(sys.argv[1]), rd(sys.argv[2])
checks = []
def chk(n, ok, detail=""): checks.append((n, ok, detail))
def last(rx, t):
    m = re.findall(rx, t, re.M); return m[-1] if m else None
xs = {}
for role, t in (("host", h), ("guest", g)):
    tr = last(r"TRAILER role=\S+ executed=1 client_checks=\d+ failed=(\d+)", t)
    rs = last(r"RESULT fail=(\d+)", t)
    chk(role + " trailer present and failed=0", tr == "0", "trailer=%s" % tr)
    chk(role + " RESULT fail=0", rs == "0", "result=%s" % rs)
    xs[role] = last(r"XSTATE role=%s (.*)$" % role, t)
    chk(role + " XSTATE present", xs[role] is not None)
chk("host XSTATE == guest XSTATE", xs["host"] is not None and xs["host"] == xs["guest"], "")
state = xs["host"] or xs["guest"] or ""
side = {}
for m in re.finditer(r"([AB])\{(.*?)\} ?(?=[AB]\{|$)", state):
    side[m.group(1)] = m.group(2)
for a in sys.argv[3:]:
    k, v = a.split("=", 1); who, what = k.split(".", 1)
    txt = side.get(who, "")
    if what == "lp":
        got = last(r"lp=(\d+)", txt); chk(a, got == v, "got %s" % got)
    elif what == "field": chk(a, v in txt, txt)
    elif what == "nofield": chk(a, v not in txt, txt)
    elif what in ("gy", "ban"): chk(a, v in txt, txt)
failed = sum(1 for c in checks if not c[1])
for n, ok, d in checks: print("   %s %s %s" % ("ok  " if ok else "FAIL", n, d))
print("PAIR asserted=%d failed=%d host=%s guest=%s" % (len(checks), failed, xs["host"], xs["guest"]))
sys.exit(1 if failed else 0)
