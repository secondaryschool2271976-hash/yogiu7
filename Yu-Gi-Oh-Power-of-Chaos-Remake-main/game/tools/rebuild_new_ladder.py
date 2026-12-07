#!/usr/bin/env python3
"""Raise the new ladder's whole curve: rebuild every group's card list to a level target.

Targets are component targets, not a single fudge factor, so the step is visible in the table:
  level   top3(ATK of 3 strongest)   removal   bodies>=2500
    1           1400                    6          0
    2           1700                    8          0
    3           2000                   10          1
    4           2300                   11          2
    5           2600                   12          3
    6           2900                   13          5
    7           3200                   15          7
    8           3500                   17          9

Within a level the groups step up too (+/-3% around the level target), so the last group of a
level is harder than the first, and every deck keeps: 40 distinct cards, at least 8 monsters of
level 4 or lower (a deck you can actually summon from), 20 to 24 monsters, and the group's own
theme name in its engine label.

usage: rebuild_new_ladder.py [--apply] [--pack PATH]
"""
import json, sys, statistics, importlib.util, os

spec = importlib.util.spec_from_file_location("curve", os.path.join(os.path.dirname(os.path.abspath(__file__)), "new_ladder_curve.py"))
curve = importlib.util.module_from_spec(spec)
spec.loader.exec_module(curve)

TARGETS = {
    1: (1400, 9, 0), 2: (1700, 9, 0), 3: (2000, 10, 1), 4: (2300, 11, 2),
    5: (2600, 12, 3), 6: (2900, 13, 5), 7: (3200, 15, 7), 8: (3500, 17, 9),
}
DECK_SIZE = 40
MONSTERS = 22
LOW_LEVEL_MONSTERS = 8
LOW_LEVEL_MAX = 4


def pool_for(cards, game):
    out = []
    for c in cards.values():
        if game in (c.get("games") or []) or int(c["internal_id"]) >= 2500:
            out.append(c)
    return out


def sort_key(c):
    return (-int(c.get("atk") or 0), -int(c.get("level") or 0), int(c["internal_id"]))


def pick(cands, used, n, offset=0, limit=None):
    out = []
    pool = [c for c in cands if int(c["internal_id"]) not in used]
    if not pool:
        return out
    off = offset % len(pool)
    for c in pool[off:] + pool[:off]:
        if len(out) >= n:
            break
        if limit is not None and int(c.get("atk") or 0) > limit:
            continue
        out.append(c)
    return out


MIN_ORIGINAL = 8
MIN_NEW = 8


def ensure_mix(cards, ids, game, ceiling):
    """Every deck keeps both kinds of card: the ladder is the new progression, and a deck that is
    100% new cards stops feeling like a duel with the pack's cards (and fails the registry rule)."""
    def side(i):
        return 0 if i < 2500 else 1
    for _ in range(60):
        orig = [i for i in ids if side(i) == 0]
        new = [i for i in ids if side(i) == 1]
        if len(orig) >= MIN_ORIGINAL and len(new) >= MIN_NEW:
            break
        want = 0 if len(orig) < MIN_ORIGINAL else 1
        have = set(ids)
        # a card to drop: the least useful of the side we have too many of
        def value(i):
            # drop the least useful card, and a card that removes nothing before one that does:
            # the mix rule must not quietly soften the deck's removal
            c = cards[i]
            a = int(c.get("atk") or 0) if c.get("category") == "monster" else 0
            return a + (10000 if curve.is_removal(c) else 0)
        drop_c = [i for i in ids if side(i) != want]
        drop_c.sort(key=value)
        # a card to add: same category first, so the deck keeps its shape
        added = False
        for cand in drop_c:
            cat = cards[cand].get("category")
            pool_c = []
            for c in cards.values():
                i = int(c["internal_id"])
                if i in have or side(i) != want:
                    continue
                if game not in (c.get("games") or []) and i < 2500:
                    continue
                if c.get("category") != cat:
                    continue
                if c.get("category") == "monster":
                    if not curve.summonable(c) or int(c.get("atk") or 0) > ceiling:
                        continue
                pool_c.append(c)
            pool_c.sort(key=sort_key)
            if not pool_c:
                continue
            pick_c = pool_c[0]
            ids[ids.index(cand)] = int(pick_c["internal_id"])
            have.discard(cand)
            have.add(int(pick_c["internal_id"]))
            added = True
            break
        if not added:
            break
    return ids


def build(cards, game, level, index, groups_in_level, theme):
    """One deck per group, built to the level's targets with an explicit budget per component."""
    top3_t, rem_t, big_t = TARGETS[level]
    span = 0.0 if groups_in_level <= 1 else (index / (groups_in_level - 1)) * 2.0 - 1.0
    f = 1.0 + 0.03 * span
    top3_t = round(top3_t * f)
    rem_t = max(1, round(rem_t * f))
    big_t = max(0, round(big_t * f))

    pool = pool_for(cards, game)
    bodies = [c for c in pool if curve.summonable(c)]
    clean = [c for c in bodies if not curve.is_removal(c)]
    low = [c for c in clean if int(c.get("level") or 0) <= LOW_LEVEL_MAX]
    rem_st = [c for c in pool if curve.is_removal(c) and c.get("category") in ("spell", "trap")]
    plain = [c for c in pool if c.get("category") in ("spell", "trap") and not curve.is_removal(c)]
    for lst in (bodies, clean, low, rem_st, plain):
        lst.sort(key=sort_key)
    plain.sort(key=lambda c: (-int(c.get("level") or 0), int(c["internal_id"])))

    used, deck = set(), []

    def take_near(cands, n, target, offset, cap=None, floor=None):
        """Pick the bodies closest to the target ATK: that is what sets the top-3 number."""
        if n <= 0:
            return 0
        pool_c = []
        for c in cands:
            if int(c["internal_id"]) in used:
                continue
            a = int(c.get("atk") or 0)
            if cap is not None and a > cap:
                continue
            if floor is not None and a < floor:
                continue
            pool_c.append(c)
        if not pool_c:
            return 0
        pool_c.sort(key=lambda c: (abs(int(c.get("atk") or 0) - target), int(c["internal_id"])))
        window = pool_c[:max(n * 4, n)]
        off = (offset * 3) % len(window)
        got = 0
        for c in window[off:] + window[:off]:
            if got >= n:
                break
            deck.append(c)
            used.add(int(c["internal_id"]))
            got += 1
        return got

    def take(cands, n, offset, atk_lo=None, atk_hi=None):
        if n <= 0:
            return 0
        pool_c = []
        for c in cands:
            i = int(c["internal_id"])
            if i in used:
                continue
            a = int(c.get("atk") or 0)
            if atk_lo is not None and a < atk_lo:
                continue
            if atk_hi is not None and a > atk_hi:
                continue
            pool_c.append(c)
        if not pool_c:
            return 0
        off = (offset * 7) % len(pool_c)
        got = 0
        for c in pool_c[off:] + pool_c[:off]:
            if got >= n:
                break
            deck.append(c)
            used.add(int(c["internal_id"]))
            got += 1
        return got

    # 1. the three strongest bodies, at the level's top-3 target
    take_near(bodies, 3, top3_t, index, cap=int(top3_t * 1.05), floor=int(top3_t * 0.55))
    have_big = sum(1 for c in deck if int(c.get("atk") or 0) >= 2500)
    # 2. the big bodies the level calls for, none of them above the top-3 band
    take_near(clean, max(0, big_t - have_big), 2500, index + 1, cap=int(top3_t * 0.97), floor=2500)
    # 3. monsters a normal summon can reach
    take(low, LOW_LEVEL_MONSTERS, index + 2, atk_hi=int(top3_t * 0.97))
    # 4. fill the monster slots, weakest-first so the curve does not creep up
    monsters_now = sum(1 for c in deck if c.get("category") == "monster")
    take(clean, max(0, MONSTERS - monsters_now), index + 3, atk_hi=int(top3_t * 0.95))
    # 5. removal spells and traps, then plain spells and traps
    take(rem_st, rem_t, index + 4)
    take(plain, DECK_SIZE - len(deck), index + 5)
    take(rem_st, DECK_SIZE - len(deck), index + 6)
    take(bodies, DECK_SIZE - len(deck), index + 7)

    ids = [int(c["internal_id"]) for c in deck]
    ids = ensure_mix(cards, ids, game, int(top3_t * 1.05))
    m = curve.metrics(cards, ids)
    strongest = max((int(cards[i].get("atk") or 0) for i in ids if cards[i].get("category") == "monster"), default=0)
    engine = f"{theme} · أقوى وحش {strongest}، إزالة {m['rem']}"
    return {
        "cards": ids,
        "new_cards": sum(1 for i in ids if i >= 2500),
        "removal": m["rem"],
        "avg_atk": m["atk"],
        "max_atk": strongest,
        "distinct": len(set(ids)),
        "key": "",
        "index": index,
        "path": "",
        "score": m["top3"],
        "bodies2500": m["big"],
        "engine": engine,
    }


def main():
    apply = "--apply" in sys.argv
    pack = curve.DEFAULT_PACK
    if "--pack" in sys.argv:
        pack = sys.argv[sys.argv.index("--pack") + 1]
    cards = curve.load_pack(pack)
    reg = json.load(open(curve.REG))
    before = curve.measure(cards, reg)
    for game in curve.GAMES:
        groups = reg["characters"][game]["groups"]
        for lv in curve.LEVELS:
            rows = groups[lv]
            n = len(rows)
            for i, entry in enumerate(rows):
                theme = str(entry.get("engine", "")).split(" · ")[0] or "كتيبة"
                fresh = build(cards, game, int(lv), i, n, theme)
                fresh["key"] = entry.get("key", f"NL{lv}G{i}")
                fresh["path"] = entry.get("path", f"newladder:{game}:{lv}:{i}")
                groups[lv][i] = fresh
            # easiest group first: sort by measured score and re-key, so the level ascends by score
            groups[lv].sort(key=lambda e: float(e.get("score", 0)))
            for i, entry in enumerate(groups[lv]):
                entry["index"] = i
                entry["key"] = f"NL{lv}G{i}"
                entry["path"] = f"newladder:{game}:{lv}:{i}"
    after = curve.measure(cards, reg)
    curve.table(before, "BEFORE")
    curve.table(after, "AFTER")
    if apply:
        json.dump(reg, open(curve.REG, "w"), ensure_ascii=False, indent=1)
        print(f"\nwrote {curve.REG}")
    else:
        print("\n(dry run; pass --apply to write)")


if __name__ == "__main__":
    main()
