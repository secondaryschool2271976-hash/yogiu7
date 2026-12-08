#!/usr/bin/env python3
# Usage: python3 game/tools/audit_custom_effects_ids.py [dir-with-custom_effects_*.gd]
# Default dir is game/duel/core. Prints, per module, the ids its code names but its own handles() cannot route.
# Then prints the cross-module answer: ids no module can route at all. Hook-only arms show up here and are fine;
# an id used in can_activate/resolve/can_special_summon is a real loss (see the RULE in custom_effects_monsters_2.gd).
#
# 2026-12-08: the pass above compares EVERY id a module names against handles(), so hook-only arms (legitimate) and
# routing arms (a clause that never runs) land in one list. 3249 Masked HERO Dusk Crow sat inside that noise: its
# handler was in can_special_summon, its id was missing from IDS, handles() was false, and the card did nothing while
# the file's own header already recorded the trap. The second pass attributes each named id to the FUNCTION that names
# it and reports the routing entry points separately. Those functions are reached only after handles() returns true, so
# an id they name that handles() cannot route is a clause that never runs. This is the check to run after adding a card.
import re, sys, glob, os
ROUTING_FUNCS = {'can_activate', 'resolve', 'can_special_summon', 'special_summon', 'can_normal_summon'}

base = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'duel', 'core')
mods = {}
for f in sorted(glob.glob(os.path.join(base, 'custom_effects_*.gd'))):
    name = os.path.basename(f)
    src = open(f, encoding='utf-8').read()
    m = re.search(r'const IDS\s*:\s*Array\[int\]\s*=\s*\[(.*?)\]', src, re.S)
    # Comments inside the list carry ids of their own (the header prose names 3249, 3212, ...). Counting them inflates
    # the figure this tool exists to report, so strip #... before extracting. The fusion-key merge is printed as its
    # own figure instead of being added in, for the same reason: it is a different population.
    ids_body = re.sub(r'#[^\n]*', '', m.group(1)) if m else ''
    ids = set(int(x) for x in re.findall(r'\b(\d{3,4})\b', ids_body)) if m else set()
    fusion_ids = set()
    h = re.search(r'static func handles\(cid: int\) -> bool:(.*?)\n\n', src, re.S)
    extra = set(int(x) for x in re.findall(r'cid == (\d{3,4})', h.group(1))) if h else set()
    cf = re.search(r'const CONTACT_FUSION_RECIPES\s*:?=\s*\{(.*?)\n\}', src, re.S)
    ids_list = len(ids)   # the const IDS block itself, before the fusion merge
    fusion_new = 0
    if cf:
        fusion_ids = set(int(x) for x in re.findall(r'^\s*(\d{3,4})\s*:', cf.group(1), re.M))
        fusion_new = len(fusion_ids - set(range(0))) - len(fusion_ids & ids) if False else len(fusion_ids - ids)
        ids |= fusion_ids
    refs = set(int(x) for x in re.findall(r'cid == (\d{3,4})', src))
    for arr in re.findall(r'cid in \[([^\]]*)\]', src):
        refs |= set(int(x) for x in re.findall(r'\b(\d{3,4})\b', arr))
    for lab in re.findall(r'^\t\t(\d{3,4}):', src, re.M):
        refs.add(int(lab))
    # Per-function attribution (second pass). Only the functions the router reaches through handles() count as a loss.
    routing = {}
    hooks = set()
    parts = re.split(r'\nstatic func (\w+)\(', src)
    for i in range(1, len(parts), 2):
        fn, body = parts[i], parts[i + 1]
        named = set(int(x) for x in re.findall(r'cid == (\d{3,4})', body))
        for arr in re.findall(r'cid in \[([^\]]*)\]', body):
            named |= set(int(x) for x in re.findall(r'\b(\d{3,4})\b', arr))
        for lab in re.findall(r'^\t\t(\d{3,4}):', body, re.M):
            named.add(int(lab))
        if fn in ROUTING_FUNCS:
            for n in named:
                routing.setdefault(n, set()).add(fn)
        else:
            hooks |= named
    loss = sorted(set(routing) - (ids | extra))
    mods[name] = {'ids': ids, 'extra': extra, 'refs': refs, 'loss': loss, 'routing': routing, 'hooks': hooks,
                  'ids_list': ids_list, 'fusion_new': fusion_new, 'fusion': len(fusion_ids)}


allreach = set()
for d in mods.values():
    allreach |= d['ids'] | d['extra']
total = 0
for name, d in mods.items():
    dead = sorted(d['refs'] - (d['ids'] | d['extra']))
    total += len(dead)
    # list= is the const IDS block itself and fusion keys are reported as NEW keys only. Printing the subtraction
    # (list minus the shared keys) as if it were the list size is how 258 read as 246 in a cut report.
    print(f"{name}: list={d['ids_list']} fusion keys new={d['fusion_new']} union={len(d['ids'])} extra={len(d['extra'])} arm_ids={len(d['refs'])} unroutable={len(dead)}")
    if dead:
        print('   ', dead)
nowhere = sorted(set().union(*[set(d['refs']) for d in mods.values()]) - allreach)
print(f"per-module total: {total}")
print(f"unroutable through every module's handles(): {len(nowhere)} -> {nowhere}")

print("")
print("ROUTING-FUNCTION LOSS (an id named by can_activate / resolve / can_special_summon / special_summon /")
print("can_normal_summon but unroutable by that module's handles(): the clause compiles and never runs):")
loss_total = 0
for name, d in mods.items():
    loss_total += len(d['loss'])
    print(f"{name}: routing-loss={len(d['loss'])}")
    for n in d['loss']:
        print(f"    {n} named in {sorted(d['routing'][n])}")
print(f"routing-loss total: {loss_total}")
hook_only = sorted(set().union(*[d['hooks'] for d in mods.values()]) - set().union(*[set(d['routing']) for d in mods.values()]) - allreach)
print(f"hook-only ids with no route (informational, they dispatch by event): {len(hook_only)}")
