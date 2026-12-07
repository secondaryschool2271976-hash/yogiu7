#!/usr/bin/env python3
# Usage: python3 game/tools/audit_custom_effects_ids.py [dir-with-custom_effects_*.gd]
# Default dir is game/duel/core. Prints, per module, the ids its code names but its own handles() cannot route.
# Then prints the cross-module answer: ids no module can route at all. Hook-only arms show up here and are fine;
# an id used in can_activate/resolve/can_special_summon is a real loss (see the RULE in custom_effects_monsters_2.gd).
import re, sys, glob, os
base = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'duel', 'core')
mods = {}
for f in sorted(glob.glob(os.path.join(base, 'custom_effects_*.gd'))):
    name = os.path.basename(f)
    src = open(f, encoding='utf-8').read()
    m = re.search(r'const IDS\s*:\s*Array\[int\]\s*=\s*\[(.*?)\]', src, re.S)
    ids = set(int(x) for x in re.findall(r'\b(\d{3,4})\b', m.group(1))) if m else set()
    h = re.search(r'static func handles\(cid: int\) -> bool:(.*?)\n\n', src, re.S)
    extra = set(int(x) for x in re.findall(r'cid == (\d{3,4})', h.group(1))) if h else set()
    cf = re.search(r'const CONTACT_FUSION_RECIPES\s*:?=\s*\{(.*?)\n\}', src, re.S)
    if cf:
        ids |= set(int(x) for x in re.findall(r'^\s*(\d{3,4})\s*:', cf.group(1), re.M))
    refs = set(int(x) for x in re.findall(r'cid == (\d{3,4})', src))
    for arr in re.findall(r'cid in \[([^\]]*)\]', src):
        refs |= set(int(x) for x in re.findall(r'\b(\d{3,4})\b', arr))
    for lab in re.findall(r'^\t\t(\d{3,4}):', src, re.M):
        refs.add(int(lab))
    mods[name] = {'ids': ids, 'extra': extra, 'refs': refs}

allreach = set()
for d in mods.values():
    allreach |= d['ids'] | d['extra']
total = 0
for name, d in mods.items():
    dead = sorted(d['refs'] - (d['ids'] | d['extra']))
    total += len(dead)
    print(f"{name}: IDS={len(d['ids'])} extra={len(d['extra'])} arm_ids={len(d['refs'])} unroutable={len(dead)}")
    if dead:
        print('   ', dead)
nowhere = sorted(set().union(*[set(d['refs']) for d in mods.values()]) - allreach)
print(f"per-module total: {total}")
print(f"unroutable through every module's handles(): {len(nowhere)} -> {nowhere}")
