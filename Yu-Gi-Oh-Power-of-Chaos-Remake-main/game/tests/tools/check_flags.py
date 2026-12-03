import re, glob, sys, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
CORE = os.path.join(ROOT, 'duel/core/custom_duel_ops.gd')
ALLOW_FUNCS = {'on_continuous_enforce', 'apply_equip_flags'}

def enclosing(lines, idx):
    cur = '?'
    for i in range(idx, -1, -1):
        m = re.match(r'\s*(?:static\s+)?func\s+([A-Za-z0-9_]+)', lines[i])
        if m:
            return m.group(1)
    return cur

def zf_binding(lines, idx):
    """find the zflags(duel, A, B) that produced the local dict used at line idx"""
    cur = None
    for i in range(idx, -1, -1):
        m = re.search(r'(?:var\s+)?(\w+)\s*:?=?\s*CustomDuelOps\.zflags\(duel,\s*([^,]+),\s*([^)]+)\)', lines[i])
        if m:
            return m.group(1), m.group(2).strip(), m.group(3).strip()
        if re.match(r'\s*(?:static\s+)?func\s+', lines[i]) and i != idx:
            break
    return None

offenders = []
for f in sorted(glob.glob(os.path.join(ROOT, 'duel/**/*.gd'), recursive=True)):
    if os.path.abspath(f) == os.path.abspath(CORE):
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

print(f"direct flag writes outside custom_duel_ops.gd: {len(offenders)}")
for f, ln, fn, txt in offenders:
    print(f"  {os.path.relpath(f, ROOT)}:{ln} in {fn}()  {txt[:100]}")
sys.exit(1 if offenders else 0)
