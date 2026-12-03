"""Gate: no effect file may write a flag dict directly.

A direct pflags(duel,p)[k] = v / zflags(duel,p,z)[k] = v write stays on the
machine that made it, so the other client never learns the flag. Effects must
go through CustomDuelOps.set_pflag_net / set_zflag_net, which set locally and
send (legacy op 13/14 plus op 23 by name).

Exit codes: 0 clean, 1 offenders listed, 2 the scan found no files at all
(a gate that examined nothing must never look like a pass).
"""
import re, glob, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))
# game/tests/tools/check_flags.py -> game/
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
CORE = os.path.abspath(os.path.join(ROOT, 'duel/core/custom_duel_ops.gd'))
ALLOW_FUNCS = {'on_continuous_enforce', 'apply_equip_flags'}

def enclosing(lines, idx):
    for i in range(idx, -1, -1):
        m = re.match(r'\s*(?:static\s+)?func\s+([A-Za-z0-9_]+)', lines[i])
        if m:
            return m.group(1)
    return '?'

files = sorted(glob.glob(os.path.join(ROOT, 'duel/**/*.gd'), recursive=True))
if not files:
    print(f"check_flags: NO FILES under {ROOT}/duel - refusing to report a pass", file=sys.stderr)
    sys.exit(2)

offenders = []
for f in files:
    if os.path.abspath(f) == CORE:
        continue
    lines = open(f, errors='ignore').read().split('\n')
    for i, ln in enumerate(lines):
        fn = enclosing(lines, i)
        if fn in ALLOW_FUNCS:
            continue
        if re.search(r'pflags\([^)]*\)\[\s*"[a-z0-9_]+"\s*\]\s*=', ln):
            offenders.append((f, i + 1, fn, ln.strip()))
        elif re.search(r'\bzf\w*\[\s*"[a-z0-9_]+"\s*\]\s*=', ln) or re.search(r'zflags\([^)]*\)\[\s*"[a-z0-9_]+"\s*\]\s*=', ln):
            offenders.append((f, i + 1, fn, ln.strip()))

print(f"check_flags: scanned {len(files)} files under {ROOT}")
print(f"direct flag writes outside custom_duel_ops.gd: {len(offenders)}")
for f, ln, fn, txt in offenders:
    print(f"  {os.path.relpath(f, ROOT)}:{ln} in {fn}()  {txt[:100]}")
sys.exit(1 if offenders else 0)
