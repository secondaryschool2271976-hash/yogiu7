#!/usr/bin/env python3
"""Build the new ladder's 150 CPU decks (3 characters x 50 groups) from the cards the game
actually ships: the pack's cards.json (classic) plus extra_cards.json (new pool, id >= 2500).

Order inside the ladder is a hard rule: group by group, in index order, nothing may get easier.
Each slot is built inside a rising ATK window with a rising interaction count, and a slot is only
accepted when its measured max ATK, average ATK and interaction count are all >= the group before
it. The run prints the sequence and the number of order failures.
"""
import json, os, random, statistics, sys

REPO = "/tmp/b97/Yu-Gi-Oh-Power-of-Chaos-Remake-main"
PACK_DB = "/tmp/data/data/common/db/cards.json"
EXTRA = os.path.join(REPO, "game/assets/cards/extra_cards.json")
OUT = os.path.join(REPO, "game/assets/decks/new_ladder.json")

LEVEL_COUNTS = [4, 5, 5, 6, 6, 7, 8, 9]

pack = json.load(open(PACK_DB))
extra = json.load(open(EXTRA))["cards"]


def norm(c):
    return {
        "id": int(c["internal_id"]),
        "name": (c.get("names") or {}).get("eng") or "",
        "desc": (c.get("descriptions") or {}).get("eng") or "",
        "cat": (c.get("category") or "").lower(),
        "type": int(c.get("type_id") or 0),
        "atk": int(c.get("atk") or 0),
        "def": int(c.get("defense") or 0),
        "level": int(c.get("level") or 0),
        "pack": int(c.get("pack") or 0),
        "image": (c.get("image") or ""),
    }


classic = [norm(c) for c in pack]
newpool = [norm(c) for c in extra
           if int(c["internal_id"]) >= 2500 and int(c.get("pack") or 0) != 0 and (c.get("image") or "")]

REMOVAL_WORDS = ("destroy", "negate", "return", "remove", "tribute", "discard", "banish",
                 "cannot attack", "cannot be targeted")


def is_monster(c):
    return c["cat"].startswith("monster") or c["atk"] or c["def"]


def is_removal(c):
    if is_monster(c):
        return False
    d = c["desc"].lower()
    return any(w in d for w in REMOVAL_WORDS)


THEMES = {
    "yugi": {"kw": ("hero", "elemental", "destiny", "dark magician", "magician", "silent", "kuriboh",
                    "obelisk", "slifer", "ra ", "spellcaster", "black luster", "gaia", "buster blader"),
             "types": (18, 17, 15)},
    "kaiba": {"kw": ("blue-eyes", "blue eyes", "cyber", "armed dragon", "chaos", "xyz", "machine",
                     "dragon", "kaiser", "lord of d", "virus", "white"),
              "types": (1, 7, 16)},
    "joey": {"kw": ("red-eyes", "red eyes", "warrior", "jinzo", "time wizard", "baby dragon", "gear",
                    "landstar", "flame swordsman", "alligator", "gamble", "dice", "skull"),
             "types": (15, 12, 11)},
}


def themed(c, theme):
    if any(k in c["name"].lower() for k in theme["kw"]):
        return True
    return c["type"] in theme["types"]


def themed_pool(theme, cards):
    t = [c for c in cards if themed(c, theme)]
    return t if len(t) >= 24 else list(cards)


def build(rng, theme, slot, atk_lo, atk_hi, removal_target, new_target, max_copies):
    """One 40-card deck: new cards first, then interaction, then classic cards in the ATK window."""
    mon_new = themed_pool(theme, [c for c in newpool if is_monster(c)])
    spl_new = themed_pool(theme, [c for c in newpool if not is_monster(c) and not is_removal(c)])
    mon_old = themed_pool(theme, [c for c in classic if is_monster(c)])
    # fill spells never count as interaction: the deck's interaction is exactly removal_target
    spl_old = themed_pool(theme, [c for c in classic if not is_monster(c) and not is_removal(c)])
    rem_pool = themed_pool(theme, [c for c in newpool + classic if is_removal(c)])

    deck, chosen = [], set()

    def take(pool, count, lo, hi):
        out = []
        if lo or hi:
            # never above the slot's ceiling: that is what keeps the ladder rising
            cand = [c for c in pool if lo <= c["atk"] <= hi]
            if len(cand) < count:
                cand = [c for c in pool if c["atk"] <= hi]
                cand.sort(key=lambda c: -c["atk"])
                cand = cand[:max(count * 3, 12)]
            # strongest first inside the window, so the group's strength tracks its ceiling
        else:
            cand = list(pool)
            rng.shuffle(cand)
        for c in cand:
            if len(out) >= count:
                break
            if c["id"] in chosen:
                continue
            out.append(c)
        return out

    # new cards: a share that grows with the slot
    picked = take(mon_new, max(3, new_target - 2), atk_lo, atk_hi)
    picked += take(spl_new, max(1, new_target - len(picked)), 0, 0)
    for c in picked:
        chosen.add(c["id"])
        deck.append(c)

    # interaction, rising with the slot
    for c in take(rem_pool, removal_target, 0, 0):
        chosen.add(c["id"])
        deck.append(c)

    # classic monsters inside the window, then the rest
    monsters_now = len([c for c in deck if is_monster(c)])
    for c in take(mon_old, max(6, 24 - monsters_now), atk_lo, atk_hi):
        chosen.add(c["id"])
        deck.append(c)
    for c in take(spl_old, 40 - len(deck), 0, 0):
        chosen.add(c["id"])
        deck.append(c)

    # fill to 40 with copies, never more than max_copies
    counts = {}
    final = []
    for c in deck:
        counts[c["id"]] = counts.get(c["id"], 0) + 1
        if counts[c["id"]] <= max_copies:
            final.append(c)
    guard = 0
    while len(final) < 40 and guard < 400:
        guard += 1
        pool = [c for c in deck if counts.get(c["id"], 0) < max_copies]
        if not pool:
            break
        pool.sort(key=lambda c: -c["atk"])
        c = pool[rng.randrange(min(8, len(pool)))]
        counts[c["id"]] = counts.get(c["id"], 0) + 1
        final.append(c)
    if len(final) != 40:
        return None

    monsters = [c for c in final if is_monster(c)]
    return {
        "cards": [c["id"] for c in final],
        "new_cards": len([c for c in final if c["id"] >= 2500]),
        "removal": len([c for c in final if is_removal(c)]),
        "avg_atk": round(statistics.mean([c["atk"] for c in monsters]), 1) if monsters else 0,
        "max_atk": max([c["atk"] for c in monsters]) if monsters else 0,
        "distinct": len({c["id"] for c in final}),
    }


out = {"format": 1, "source": "generated: tools/gen_new_ladder_decks.py",
       "note": "new ladder decks; ids >= 2500 are the new pool (extra_cards.json), below that the shipped pack",
       "level_counts": LEVEL_COUNTS, "characters": {}}

for game, theme in THEMES.items():
    rng = random.Random("newladder-" + game)
    used = set()
    slots = []
    prev = {"max_atk": 0, "avg_atk": 0.0, "removal": 0}
    slot = 0
    for li, count in enumerate(LEVEL_COUNTS):
        level = li + 1
        for gi in range(count):
            accepted = None
            for attempt in range(120):
                atk_hi = 700 + slot * 58 + attempt * 45
                atk_lo = int(atk_hi * (0.30 + 0.004 * slot))
                removal_target = 2 + slot // 5
                new_target = 8 + slot // 5
                max_copies = 2 if slot < 12 else 3
                deck = build(rng, theme, slot, atk_lo, atk_hi, removal_target, new_target, max_copies)
                if not deck:
                    continue
                sig = tuple(sorted(deck["cards"]))
                if sig in used:
                    continue
                if (deck["max_atk"] >= prev["max_atk"] and deck["avg_atk"] >= prev["avg_atk"]
                        and deck["removal"] >= prev["removal"]
                        and (deck["max_atk"] > prev["max_atk"] or deck["avg_atk"] > prev["avg_atk"]
                             or deck["removal"] > prev["removal"])):
                    used.add(sig)
                    accepted = deck
                    break
            if not accepted:
                print("NO CANDIDATE", game, slot, file=sys.stderr)
                sys.exit(1)
            accepted.update({"key": "NL%dG%d" % (level, gi), "index": gi,
                             "path": "newladder:%s:%d:%d" % (game, level, gi)})
            slots.append(accepted)
            prev = accepted
            slot += 1
    groups = {}
    i = 0
    for li, count in enumerate(LEVEL_COUNTS):
        groups[str(li + 1)] = slots[i:i + count]
        i += count
    out["characters"][game] = {"level_counts": LEVEL_COUNTS, "groups": groups, "decks": slot}
    print(game, "decks", slot)

# ------------------------------------------------------------------ validation
ids_ok = {c["id"] for c in classic} | {c["id"] for c in newpool}
problems = []
seen = {}
for game, data in out["characters"].items():
    for level, entries in data["groups"].items():
        sigs = set()
        for e in entries:
            if len(e["cards"]) != 40:
                problems.append(("size", game, level, e["key"]))
            missing = [i for i in e["cards"] if i not in ids_ok]
            if missing:
                problems.append(("missing", game, level, e["key"], missing[:4]))
            counts = {}
            for i in e["cards"]:
                counts[i] = counts.get(i, 0) + 1
            if any(n > 3 for n in counts.values()):
                problems.append(("copies", game, level, e["key"]))
            sig = tuple(sorted(e["cards"]))
            if sig in sigs or sig in seen:
                problems.append(("dup", game, level, e["key"]))
            sigs.add(sig)
            seen[sig] = e["key"]
            if e["new_cards"] < 1:
                problems.append(("no-new", game, level, e["key"]))
print("problems:", len(problems))
for p in problems[:15]:
    print(" ", p)

bad = 0
for game, data in out["characters"].items():
    prev = None
    print(game, "groups in index order (max_atk / avg_atk / removal):")
    for level in sorted(data["groups"], key=int):
        es = data["groups"][level]
        line = []
        for e in es:
            line.append("%d/%s/%d" % (e["max_atk"], e["avg_atk"], e["removal"]))
            if prev is not None:
                for key in ("max_atk", "avg_atk", "removal"):
                    if e[key] < prev[key]:
                        bad += 1
                        print("  ORDER FAIL %s L%sG%d %s %s < %s"
                              % (game, level, e["index"], key, e[key], prev[key]))
            prev = e
        print("  L%s n=%d  %s" % (level, len(es), "  ".join(line)))
print("order failures:", bad)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
json.dump(out, open(OUT, "w"), ensure_ascii=False)
print("wrote", OUT, os.path.getsize(OUT), "bytes")
