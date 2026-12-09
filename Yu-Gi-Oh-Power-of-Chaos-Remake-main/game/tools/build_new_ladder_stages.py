#!/usr/bin/env python3
"""Rebuild the new progression's decks as four stages per level, each one archetype deck.

The old table was forty decks per duelist, assembled to an ATK/removal curve: level 1 was
twenty-two unrelated weak monsters plus ten unrelated removal spells, and level 8 was five
unrelated 3000-ATK bosses in one deck. The curve was met and the decks were not decks.

This builder keeps the measurement and changes the rule: every stage is ONE archetype with ONE
boss, the boss is the card its label names, and nothing in the deck is stronger than the boss.
The power levers are the boss's own ATK, the removal count, and how much support the archetype
gets, so a level still steps up without stacking bosses.

Per deck, guaranteed:
  40 distinct cards, 20 to 24 monsters, at least 8 monsters of level 4 or lower,
  at least 8 original pack cards and at least 8 pool cards (the registry rule),
  exactly one monster at or above 2500 ATK (only where the level calls for a boss that big),
  no monster stronger than the boss, the archetype's own cards in the deck,
  the archetype's fusions in the fusion list, never in the main deck.

usage: build_new_ladder_stages.py [--apply] [--pack PATH]
"""
import json, os, sys, statistics, importlib.util, re

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("curve", os.path.join(HERE, "new_ladder_curve.py"))
curve = importlib.util.module_from_spec(spec)
spec.loader.exec_module(curve)

STAGES = 4
LEVELS = [str(i) for i in range(1, 9)]
# boss ATK the level aims at, removal cards the level carries
BAND = {1: (1450, 7), 2: (1650, 9), 3: (1850, 10), 4: (2050, 11),
        5: (2350, 12), 6: (2600, 13), 7: (2850, 15), 8: (3100, 17)}
DECK_SIZE = 40
MONSTERS = 22
LOW_LEVEL_MONSTERS = 8
LOW_LEVEL_MAX = 4
MAX_FUSION = 8

# name prefixes that make an archetype; the ones with a name and a plan
FAMILIES = [
    "Elemental HERO", "Destiny HERO", "Evil HERO", "Masked HERO", "Neo-Spacian",
    "Blue-Eyes", "Red-Eyes", "Cyber", "Horus", "Ancient Gear", "VWXYZ", "V-to-Z",
    "Dark Magician", "Silent", "Gravekeeper", "Exodia", "Gandora", "Yubel",
    "Toon", "Amazoness", "Harpie", "Dark Scorpion", "Ojama", "Batteryman",
    "Valkyrie", "Heroic", "Archfiend", "D.D.", "Sacred Beast", "Crystal Beast",
]
# what each duelist reaches for first, strongest preference first
AFFINITY = {
    "yugi": ["Dark Magician", "Silent", "Gravekeeper", "Exodia", "Gandora", "Yubel",
             "Elemental HERO", "Destiny HERO", "Masked HERO", "Evil HERO", "Toon",
             "Valkyrie", "Heroic", "Amazoness", "Harpie", "Dark Scorpion"],
    "kaiba": ["Blue-Eyes", "Cyber", "Horus", "Red-Eyes", "Ancient Gear", "VWXYZ",
              "V-to-Z", "Archfiend", "Toon", "D.D.", "Elemental HERO", "Destiny HERO",
              "Heroic", "Gravekeeper", "Amazoness", "Harpie"],
    "joey": ["Red-Eyes", "Amazoness", "Heroic", "Dark Scorpion", "Harpie", "Ojama",
             "Batteryman", "Archfiend", "Elemental HERO", "D.D.", "Gravekeeper",
             "Cyber", "Ancient Gear", "Valkyrie", "Toon", "Blue-Eyes"],
}
# generic staples, split so a low level does not carry a high level's answers
DRAW = ["Pot of Greed", "Graceful Charity", "Upstart Goblin", "Jar of Greed", "Dark World Dealings"]
SEARCH = ["Reinforcement of the Army", "Sangan", "Witch of the Black Forest", "Mystic Tomato"]
SWAP = ["Change of Heart", "Brain Control", "Enemy Controller", "Book of Moon"]


def name(c):
    return ((c.get("names") or {}).get("eng") or c.get("english_name") or "")


def family_of(c):
    n = name(c)
    for tag in FAMILIES:
        if n.startswith(tag):
            return tag
    return ""


def load(pack):
    cards = curve.load_pack(pack)
    for c in cards.values():
        c["_name"] = name(c)
        c["_fam"] = family_of(c)
        c["_atk"] = int(c.get("atk") or 0)
        c["_lvl"] = int(c.get("level") or 0)
        c["_kind"] = (c.get("monster_kind") or "").lower()
        c["_desc"] = ((c.get("descriptions") or {}).get("eng") or "").lower()
        c["_rem"] = curve.is_removal(c)
    return cards


def usable(c, game):
    if c.get("category") != "monster":
        return True
    return game in (c.get("games") or []) or int(c["internal_id"]) >= 2500


def body(c):
    """A monster a normal summon can put on the field: not fusion, not ritual."""
    return c.get("category") == "monster" and c["_kind"] not in ("fusion", "ritual")


def candidates(cards, game):
    """(family, boss card) for every archetype boss that could headline a deck."""
    out = []
    for c in cards.values():
        if not c["_fam"] or not body(c) or c["_atk"] <= 0:
            continue
        if not usable(c, game):
            continue
        # the boss needs company: a weaker monster of its own family, or the family's fusions in
        # the extra deck (a Blue-Eyes deck's partner is Blue-Eyes Ultimate Dragon, not a second
        # 3000 body, which would be a second boss)
        partner = any(o["_fam"] == c["_fam"] and body(o) and usable(o, game)
                      and 0 < o["_atk"] <= c["_atk"] * 0.88 for o in cards.values())
        fusion = any(o["_fam"] == c["_fam"] and o["_kind"] == "fusion" and usable(o, game)
                     for o in cards.values())
        if not (partner or fusion):
            continue
        out.append((c["_fam"], c))
    return out


def assign(cards, game):
    """Eight levels x four stages: an archetype and a boss for each slot."""
    cand = candidates(cards, game)
    pref = {f: i for i, f in enumerate(AFFINITY[game])}
    used_fam = {}
    plan = {lv: [] for lv in range(1, 9)}
    for level in range(1, 9):
        target, _ = BAND[level]
        scored = []
        for fam, boss in cand:
            gap = abs(boss["_atk"] - target)
            if gap > target * 0.30:
                continue
            # a family this duelist leads with is worth up to 400 ATK of fit; the cap keeps a
            # weak family out of level 8 and a 3000 boss out of level 1
            bonus = max(0, 400 - 25 * pref.get(fam, len(AFFINITY[game])))
            score = gap - bonus + 120 * used_fam.get(fam, 0)
            scored.append((score, fam, boss))
        scored.sort(key=lambda x: (x[0], x[2]["_atk"], x[2]["internal_id"]))
        taken = set()
        for score, fam, boss in scored:
            if len(plan[level]) >= STAGES:
                break
            if fam in taken:
                continue
            if used_fam.get(fam, 0) >= 5:
                continue
            plan[level].append((fam, boss))
            taken.add(fam)
            used_fam[fam] = used_fam.get(fam, 0) + 1
        if len(plan[level]) < STAGES:
            raise SystemExit("level %d only found %d archetypes" % (level, len(plan[level])))
    return plan


def build(cards, game, level, stage, fam, boss):
    target, rem_target = BAND[level]
    ceiling = boss["_atk"]
    ids = [int(boss["internal_id"])]
    seen = {int(boss["internal_id"])}

    def take(pool, n, cap=None, floor=None, key=None):
        got = 0
        for c in pool:
            if got >= n:
                break
            i = int(c["internal_id"])
            if i in seen:
                continue
            if cap is not None and c["_atk"] > cap:
                continue
            if floor is not None and c["_atk"] < floor:
                continue
            ids.append(i)
            seen.add(i)
            got += 1
        return got

    fam_mon = sorted([c for c in cards.values() if c["_fam"] == fam and body(c)
                      and usable(c, game) and c["_atk"] > 0],
                     key=lambda c: (-c["_atk"], c["internal_id"]))
    fam_st = sorted([c for c in cards.values() if c["_fam"] == fam and c.get("category") != "monster"],
                    key=lambda c: c["internal_id"])
    # 1. the archetype's own monsters under the boss: the deck's body
    take(fam_mon, 6, cap=int(ceiling * 0.88))
    # 2. the archetype's own spells and traps: the deck's plan
    take(fam_st, 4)
    # 3. monsters a normal summon reaches, from the archetype first
    low_fam = [c for c in fam_mon if c["_lvl"] <= LOW_LEVEL_MAX]
    low_gen = sorted([c for c in cards.values() if body(c) and usable(c, game)
                      and c["_lvl"] <= LOW_LEVEL_MAX and c["_atk"] <= int(target * 0.62)],
                     key=lambda c: (-c["_atk"], c["internal_id"]))
    have_low = sum(1 for i in ids if cards[i]["_lvl"] <= LOW_LEVEL_MAX and body(cards[i]))
    take(low_fam, LOW_LEVEL_MONSTERS - have_low, cap=int(target * 0.62))
    have_low = sum(1 for i in ids if cards[i]["_lvl"] <= LOW_LEVEL_MAX and body(cards[i]))
    take(low_gen, LOW_LEVEL_MONSTERS - have_low, cap=int(target * 0.62))
    # 4. fill the monster slots, nothing above the boss and nothing near it
    mon_now = sum(1 for i in ids if body(cards[i]))
    fill_mon = sorted([c for c in cards.values() if body(c) and usable(c, game)
                       and c["_atk"] <= int(ceiling * 0.80)],
                      key=lambda c: (-c["_atk"], c["internal_id"]))
    take(fill_mon, MONSTERS - mon_now, cap=int(ceiling * 0.80))
    # 5. removal, then the staples that make a deck run
    def removal_now() -> int:
        return sum(1 for i in ids if cards[i]["_rem"])

    rem_pool = sorted([c for c in cards.values() if c["_rem"] and c.get("category") != "monster"],
                      key=lambda c: (c["internal_id"] * 7919 + stage * 104729) % 9973)
    take(rem_pool, rem_target - removal_now())
    for group in (DRAW, SEARCH, SWAP):
        pool = [c for c in cards.values() if c["_name"] in group]
        take(sorted(pool, key=lambda c: c["internal_id"]), 2)
    # 6. the rest: plain spells and traps that answer nothing, then bodies under the boss. A deck
    # carries the removal its level calls for, not whatever the filler happened to include.
    plain = sorted([c for c in cards.values() if c.get("category") in ("spell", "trap")
                    and not c["_rem"]],
                   key=lambda c: (c["internal_id"] * 31 + stage * 17) % 4093)
    take(plain, DECK_SIZE - len(ids))
    if len(ids) < DECK_SIZE:
        take(fill_mon, DECK_SIZE - len(ids), cap=int(ceiling * 0.95))
    if len(ids) < DECK_SIZE:
        plain_all = sorted([c for c in cards.values() if c.get("category") in ("spell", "trap")],
                           key=lambda c: (c["internal_id"] * 53 + stage * 29) % 4093)
        take(plain_all, DECK_SIZE - len(ids))
    if len(ids) < DECK_SIZE:
        raise SystemExit("deck short: %s L%d s%d %d cards" % (game, level, stage, len(ids)))
    # the level's removal count is a target, not a suggestion: trade extras for plain spells
    while removal_now() > rem_target:
        spare = [i for i in ids if cards[i]["_rem"] and i != int(boss["internal_id"])]
        plain_all = [c for c in cards.values() if c.get("category") in ("spell", "trap")
                     and not c["_rem"] and int(c["internal_id"]) not in seen]
        if not spare or not plain_all:
            break
        plain_all.sort(key=lambda c: (c["internal_id"] * 37 + stage) % 2003)
        ids.remove(spare[-1])
        seen.discard(spare[-1])
        ids.append(int(plain_all[0]["internal_id"]))
        seen.add(int(plain_all[0]["internal_id"]))

    fusion = sorted([c for c in cards.values() if c["_fam"] == fam and c["_kind"] == "fusion"],
                    key=lambda c: (-c["_atk"], c["internal_id"]))[:MAX_FUSION]
    m = curve.metrics(cards, ids)
    label = "%s · الزعيم %s · إزالة %d" % (fam, boss["_name"], m["rem"])
    return {"cards": ids, "fusion": [int(c["internal_id"]) for c in fusion],
            "new_cards": sum(1 for i in ids if i >= 2500), "removal": m["rem"],
            "avg_atk": m["atk"], "max_atk": ceiling,
            "distinct": len(set(ids)), "key": "", "index": stage, "path": "",
            "score": m["top3"], "bodies2500": m["big"], "engine": label,
            "boss": int(boss["internal_id"]), "boss_atk": ceiling}


def check(cards, game, level, entry):
    ids = [int(i) for i in entry["cards"]]
    boss = int(entry["boss"])
    errs = []
    if len(ids) != DECK_SIZE or len(set(ids)) != DECK_SIZE:
        errs.append("size/distinct %d/%d" % (len(ids), len(set(ids))))
    mon = [cards[i] for i in ids if body(cards[i])]
    if not (20 <= len(mon) <= 24):
        errs.append("monsters %d" % len(mon))
    low = [c for c in mon if c["_lvl"] <= LOW_LEVEL_MAX]
    if len(low) < LOW_LEVEL_MONSTERS:
        errs.append("low monsters %d" % len(low))
    orig = sum(1 for i in ids if i < 1924)
    pool = sum(1 for i in ids if i >= 1924)
    if orig < 8 or pool < 8:
        errs.append("mix orig=%d pool=%d" % (orig, pool))
    big = [c for c in mon if c["_atk"] >= 2500]
    if len(big) > 1:
        errs.append("big bodies %d" % len(big))
    above = [c for c in mon if c["_atk"] > cards[boss]["_atk"]]
    if above:
        errs.append("above boss: %s" % ", ".join(c["_name"] for c in above))
    if boss not in ids:
        errs.append("boss missing")
    if cards[boss]["_fam"] == "":
        errs.append("boss has no archetype")
    if entry["removal"] > BAND[level][1] + 1 or entry["removal"] < BAND[level][1] - 1:
        errs.append("removal %d want %d" % (entry["removal"], BAND[level][1]))
    partner = any(c["_fam"] == cards[boss]["_fam"] for c in mon if int(c["internal_id"]) != boss)
    fusion_partner = any(cards[int(i)]["_fam"] == cards[boss]["_fam"] for i in entry["fusion"])
    if not (partner or fusion_partner):
        errs.append("no archetype partner")
    if errs:
        print("FAIL %s L%d %s: %s" % (game, level, entry["key"], "; ".join(errs)))
    return not errs


def main():
    apply = "--apply" in sys.argv
    pack = curve.DEFAULT_PACK
    if "--pack" in sys.argv:
        pack = sys.argv[sys.argv.index("--pack") + 1]
    cards = load(pack)
    reg = json.load(open(curve.REG))
    reg["format"] = 3
    reg["level_counts"] = [STAGES] * 8
    reg["note"] = (
        "Two ladders. 'original': eight authentic pack decks per character, one per level, none reused. "
        "'characters': the new progression, four stages per level (32 per character). Every stage is one "
        "archetype with one boss: the label names the family and the boss card, no monster in the deck is "
        "stronger than the boss, and exactly one monster is at or above 2500 ATK. Levels step up on the "
        "boss's own ATK (1450/1650/1850/2050/2350/2600/2850/3100), the removal count (7/9/10/11/12/13/15/17) "
        "and the support around it. Every deck keeps 40 distinct cards, 20-24 monsters, at least 8 monsters "
        "of level 4 or lower, and at least 8 original and 8 pool cards. Rebuild with "
        "tools/build_new_ladder_stages.py --apply; measure with tools/new_ladder_curve.py.")

    fails = 0
    rows = {}
    for game in curve.GAMES:
        plan = assign(cards, game)
        groups = {}
        for level in range(1, 9):
            entries = []
            for stage, (fam, boss) in enumerate(plan[level]):
                e = build(cards, game, level, stage, fam, boss)
                entries.append(e)
            entries.sort(key=lambda e: (e["score"], e["boss_atk"]))
            for i, e in enumerate(entries):
                e["index"] = i
                e["key"] = "NL%dG%d" % (level, i)
                e["path"] = "newladder:%s:%d:%d" % (game, level, i)
            groups[str(level)] = entries
            rows.setdefault(game, {})[level] = entries
        reg["characters"][game]["groups"] = groups
        reg["characters"][game]["level_counts"] = [STAGES] * 8

    # measured table, from the card files
    print("\n  new ladder, four stages per level (measured from the card files)")
    for game in curve.GAMES:
        print("  %s" % game)
        print("   lvl  boss  top3  atk  rem  big   DI    identity")
        prev = None
        for level in range(1, 9):
            es = rows[game][level]
            boss = statistics.mean(e["boss_atk"] for e in es)
            top3 = statistics.mean(e["score"] for e in es)
            atk = statistics.mean(e["avg_atk"] for e in es)
            rem = statistics.mean(e["removal"] for e in es)
            big = statistics.mean(e["bodies2500"] for e in es)
            di = top3 + 150 * rem + 200 * big
            step = "" if prev is None else "  %+0.0f" % (di - prev)
            print("   L%d  %4.0f  %4.0f %4.0f %4.1f %4.1f %6.0f%s" % (level, boss, top3, atk, rem, big, di, step))
            prev = di
            for e in es:
                print("        %s  %s" % (e["key"], e["engine"]))

    # the rules, checked on what was built
    sigs = {}
    for game in curve.GAMES:
        for level in range(1, 9):
            if len(rows[game][level]) != STAGES:
                print("FAIL %s L%d has %d stages" % (game, level, len(rows[game][level])))
                fails += 1
            for e in rows[game][level]:
                if not check(cards, game, level, e):
                    fails += 1
                sig = str(sorted(e["cards"]))
                if sig in sigs:
                    print("FAIL %s repeats %s" % (e["key"], sigs[sig]))
                    fails += 1
                sigs[sig] = "%s %s" % (game, e["key"])
    print("\nCHECK fails=%d decks=%d" % (fails, len(sigs)))

    if apply and fails == 0:
        json.dump(reg, open(curve.REG, "w"), ensure_ascii=False, indent=1)
        print("wrote %s" % curve.REG)
    elif apply:
        print("not written: %d rule failures" % fails)
        sys.exit(1)


if __name__ == "__main__":
    main()
