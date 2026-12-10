"""Gate: no binding-reachable effect site may read its OWN zone's card id.

A copy binding (CustomDuelOps.COPY_BINDINGS, read through CustomLegendary.copied_effect_cid) makes one zone hold a
card whose clause belongs to another card. A site that dispatches on the copied id and then re-reads
`zone_id(duel, p, z) == <literal>` is asking "am I still me", gets NO, and silently no-ops: no window, no error, no
effect, which reads to a player as "the copy does nothing". This gate makes that shape visible.

Two classes, because the work is deliberately split:

  TIER1_SITES  continuous sites that MUST consult the binding and therefore MUST have zero self-identity reads.
               Any finding here is a failure (exit 1).
  TIER2_HOOKS  triggered hooks where the redirect is DEFERRED (67 guards at the time of writing, in the arms inlined
               in these functions). They are counted, frozen in BASELINE below, and the gate fails when a count RISES:
               a new guard in a deferred hook is a new silent no-op. A count that FALLS is reported as an improvement
               so the baseline can be lowered with the patch that lowered it.

A comparison is OTHER-ZONE, not self, when it reads a zone that is not the running card's own - the defender, a third
card, a face-up 2603 elsewhere. Those are correct under a borrowed id and the gate lists them only as context, so the
next reader does not "fix" the thirteen in custom_card_effects.gd.

Deliberately NOT reachable, and therefore not gated: on_summon_or_flip (the copier's own summon fires it, and the copy
does not exist until after that summon resolves), on_destroyed, on_sent_to_gy, on_banished, on_battle_damage (the card
has left the zone and the binding went with it), on_draw, on_chain_link_added (no zone).

Exit codes: 0 clean, 1 offenders listed, 2 the scan examined nothing or a listed site no longer exists (a gate that
examined nothing must never look like a pass, and a renamed site must not silently stop being gated).
"""
import re, glob, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))  # game/

TIER1_SITES = {
    'can_attack', 'must_attack_zone', 'can_attack_target', 'battle_damage_blocked',
    'can_direct_attack', 'has_pierce', 'max_attacks', 'compute_stat_bonuses_core', 'apply_own_effect_joey',
}
TIER2_HOOKS = {
    'on_attack_declare', 'on_damage_calc', 'on_battle_end', 'on_standby_tick', 'on_set_card_destroyed',
}
# Frozen 2026-12-10 on release/1.4.1 after the Tier 1 patch: self-identity reads inside deferred hooks, by
# "file:function". Lower a number in the patch that lowers it; a RISE is the failure.
BASELINE = {
    'duel/core/custom_effects_hero_removal.gd:on_damage_calc': 1,
    'duel/core/custom_effects_monsters_1.gd:on_attack_declare': 1,
    'duel/core/custom_effects_monsters_1.gd:on_damage_calc': 2,
    'duel/core/custom_effects_monsters_2.gd:on_attack_declare': 2,
}

ID_COMPARE = re.compile(r'(zone_id|has_faceup_id|find_zone_of_id)\(\s*duel\s*,\s*([^,)]+?)\s*(?:,\s*([^,)]+?)\s*)?\)\s*([!=]=)\s*(\d+)')
FUNC = re.compile(r'^(static\s+)?func\s+([A-Za-z0-9_]+)\s*\(([^)]*)\)')


def params_of(arglist):
    """(player, zone) parameter pairs, in declaration order."""
    names = []
    for part in arglist.split(','):
        part = part.strip()
        if not part:
            continue
        names.append(part.split(':')[0].strip())
    pairs = []
    for i in range(len(names) - 1):
        a, b = names[i], names[i + 1]
        if (a == 'p' or a.endswith('_p')) and (b == 'z' or b.endswith('_z')):
            pairs.append((a, b))
    return pairs


def norm(s):
    return s.replace(' ', '').replace('duel,', '')


def scan(path, names):
    """[(function, lineno, text, is_self)] for every id-vs-literal comparison inside a gated function.

    names collects EVERY function declared in the file, gated or not, so a site that exists but has no comparison
    still counts as found - otherwise a clean Tier 1 site is reported as missing and the gate cries rename on a
    healthy tree.
    """
    out = []
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    cur, pairs, body = None, [], []
    for i, line in enumerate(lines):
        m = FUNC.match(line)
        if m:
            if cur:
                out.extend(_scan_body(path, cur, pairs, body))
            cur, pairs, body = m.group(2), params_of(m.group(3)), []
            names.add(m.group(2))
            continue
        if cur:
            body.append((i + 1, line))
    if cur:
        out.extend(_scan_body(path, cur, pairs, body))
    return out


def _scan_body(path, func, pairs, body):
    if func not in TIER1_SITES and func not in TIER2_HOOKS:
        return []
    found = []
    for lineno, line in body:
        for m in ID_COMPARE.finditer(line):
            reader, a, b, op, lit = m.group(1), norm(m.group(2)), norm(m.group(3) or ''), m.group(4), m.group(5)
            is_self = any(a == norm(pa) and (b == norm(pz) or b == '') for pa, pz in pairs)
            found.append((func, lineno, line.strip(), is_self, f"{reader}({a}{',' + b if b else ''}) {op} {lit}"))
    return found


def main():
    files = sorted(glob.glob(os.path.join(ROOT, 'duel/**/*.gd'), recursive=True))
    if not files:
        print(f"check_copy_binding_identity: NO FILES under {ROOT}/duel - refusing to report a pass", file=sys.stderr)
        return 2
    seen_funcs, tier1_hits, tier2_counts, other_zone = set(), [], {}, 0
    for f in files:
        rel = os.path.relpath(f, ROOT).replace(os.sep, '/')
        for func, lineno, text, is_self, expr in scan(f, seen_funcs):
            if not is_self:
                other_zone += 1
                continue
            if func in TIER1_SITES:
                tier1_hits.append((rel, lineno, func, expr, text))
            else:
                key = f"{rel}:{func}"
                tier2_counts[key] = tier2_counts.get(key, 0) + 1
    missing = sorted((TIER1_SITES | TIER2_HOOKS) - seen_funcs)
    if missing:
        print("check_copy_binding_identity: these gated sites were not found in duel/ - a renamed site would stop "
              "being gated:\n  " + "\n  ".join(missing), file=sys.stderr)
        return 2
    failures = 0
    for rel, lineno, func, expr, text in tier1_hits:
        print(f"  SELF-IDENTITY in a Tier 1 site: {rel}:{lineno} {func}: {expr}\n      {text}")
        failures += 1
    for key, n in sorted(tier2_counts.items()):
        base = BASELINE.get(key, 0)
        if n > base:
            print(f"  NEW SELF-IDENTITY in a deferred hook: {key} has {n}, baseline {base} - a guard added here is a "
                  f"silent no-op under a borrowed id")
            failures += 1
        elif n < base:
            print(f"  .. {key}: {n} self-identity read(s), down from {base} - lower the baseline in the patch that "
                  f"lowered it")
    gated = len(seen_funcs & (TIER1_SITES | TIER2_HOOKS))
    print(f"check_copy_binding_identity: {len(files)} file(s), {len(seen_funcs)} function(s) scanned, {gated} gated site(s), "
          f"{len(tier1_hits)} Tier 1 self-identity read(s), {sum(tier2_counts.values())} in deferred hooks "
          f"(baseline {sum(BASELINE.values())}), {other_zone} other-zone comparison(s) left alone")
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
