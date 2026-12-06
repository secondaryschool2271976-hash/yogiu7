#!/usr/bin/env python3
"""Build the new ladder's 150 CPU decks (3 characters x 50 groups) from the cards the
game actually ships: the pack's cards.json (classic) plus extra_cards.json (new pool)."""
import json, os, random, statistics, sys

REPO = "/tmp/b97/Yu-Gi-Oh-Power-of-Chaos-Remake-main"
PACK_DB = "/tmp/data/data/common/db/cards.json"
EXTRA = os.path.join(REPO, "game/assets/cards/extra_cards.json")
OUT = os.path.join(REPO, "game/assets/decks/new_ladder.json")

LEVEL_COUNTS = [4, 5, 5, 6, 6, 7, 8, 9]

# ---------------------------------------------------------------- card pools
pack = json.load(open(PACK_DB))
extra = json.load(open(EXTRA))["cards"]

def norm(c):
    name = (c.get("names") or {}).get("eng") or ""
    desc = (c.get("descriptions") or {}).get("eng") or ""
    return {
        "id": int(c["internal_id"]),
        "name": name,
        "desc": desc,
        "cat": (c.get("category") or "").lower(),
        "type": int(c.get("type_id") or 0),
        "atk": int(c.get("atk") or 0),
        "def": int(c.get("defense") or 0),
        "level": int(c.get("level") or 0),
        "attr": (c.get("attribute") or ""),
        "pack": int(c.get("pack") or 0),
        "image": (c.get("image") or ""),
    }

classic = [norm(c) for c in pack]
newpool = []
for c in extra:
    n = norm(c)
    # playable extra card: the game grants extras with pack != 0 and real art (Ojama Token skipped)
    if n["id"] >= 2500 and n["pack"] != 0 and n["image"]:
        newpool.append(n)

REMOVAL_WORDS = ("destroy", "negate", "return", "remove", "tribute", "discard", "banish",
                 "cannot attack", "cannot be targeted", "destroy all")

def is_monster(c):
    return c["cat"].startswith("monster") or c["atk"] or c["def"]

def is_removal(c):
    if is_monster(c):
        return False
    d = c["desc"].lower()
    return any(w in d for w in REMOVAL_WORDS)

def power(c):
    """Crude strength score, used only to order decks from weak to strong."""
    if is_monster(c):
        p = c["atk"] + c["def"] * 0.35 + c["level"] * 60
        if "effect" in c["cat"] or c["desc"]:
            p += 150
        if c["atk"] == 0:
            p -= 400
        return p
    p = 260.0
    if is_removal(c):
        p += 320
    if "draw" in c["desc"].lower():
        p += 120
    return p

# ---------------------------------------------------------------- themes
THEMES = {
    "yugi": {
        "kw": ("hero", "elemental", "destiny", "dark magician", "magician", "silent", "kuriboh",
               "obelisk", "slifer", "ra ", "gods", "spellcaster", "black luster", "gaia", "buster blader"),
        "types": (18, 17, 15),
    },
    "kaiba": {
        "kw": ("blue-eyes", "blue eyes", "cyber", "armed dragon", "chaos", "xyz", "machine",
               "dragon", "kaiser", "lord of d", "virus", "virus", "white"),
        "types": (1, 7, 16),
    },
    "joey": {
        "kw": ("red-eyes", "red eyes", "warrior", "jinzo", "time wizard", "baby dragon", "gear",
               "landstar", "flame swordsman", "alligator", "gamble", "dice", "skull"),
        "types": (15, 12, 11),
    },
}

def themed(c, theme):
    n = c["name"].lower()
    if any(k in n for k in theme["kw"]):
        return True
    return c["type"] in theme["types"]

def pool_for(theme, cards, want_theme):
    if want_theme:
        t = [c for c in cards if themed(c, theme)]
        if len(t) >= 30:
            return t
    return list(cards)

# ---------------------------------------------------------------- deck building
def build_deck(rng, theme, level, slot, used_signatures, new_target, removal_target,
               max_copies, band):
    """One 40-card deck aimed at `band` (target power). Returns dict or None if it repeats."""
    monsters_new = pool_for(theme, [c for c in newpool if is_monster(c)], True)
    spells_new = pool_for(theme, [c for c in newpool if not is_monster(c)], True)
    monsters_old = pool_for(theme, [c for c in classic if is_monster(c)], True)
    spells_old = pool_for(theme, [c for c in classic if not is_monster(c)], True)

    def pick(pool, count, lo, hi, chosen, allow_repeat=True):
        # cards near the target band, drifting upward with the band itself
        cand = [c for c in pool if lo <= power(c) <= hi]
        if len(cand) < count:
            cand = sorted(pool, key=lambda c: abs(power(c) - (lo + hi) / 2))[:max(count, 8)]
        rng.shuffle(cand)
        out = []
        i = 0
        while len(out) < count and i < len(cand) * 4:
            c = cand[i % len(cand)]
            i += 1
            if c["id"] in chosen and not allow_repeat:
                continue
            out.append(c)
        return out

    lo, hi = band * 0.55, band * 1.7
    chosen_ids = set()
    deck = []

    # new cards first: the ladder exists so the offline copies play the new pool
    new_mon = pick(monsters_new, max(3, new_target - 2), lo, hi, chosen_ids)
    new_spl = pick(spells_new, max(1, new_target - len(new_mon)), lo, hi, chosen_ids)
    if len(new_mon) + len(new_spl) < new_target:
        extra_new = pick([c for c in newpool if is_monster(c)], new_target - len(new_mon) - len(new_spl), lo, hi, chosen_ids)
        new_mon += extra_new
    for c in new_mon + new_spl:
        chosen_ids.add(c["id"])
        deck.append(c)

    # removal / interaction from both pools
    rem_new = [c for c in newpool if is_removal(c)]
    rem_old = [c for c in classic if is_removal(c)]
    removals = pick(pool_for(theme, rem_new, False), max(1, removal_target // 2), 0, 9999, chosen_ids)
    removals += pick(pool_for(theme, rem_old, False), removal_target - len(removals), 0, 9999, chosen_ids)
    for c in removals:
        chosen_ids.add(c["id"])
        deck.append(c)

    # the rest: classic monsters and spells, weakest first at low levels
    fill_mon = 24 - len([c for c in deck if is_monster(c)])
    fill = pick(monsters_old, max(4, fill_mon), lo * 0.8, hi, chosen_ids)
    for c in fill:
        chosen_ids.add(c["id"])
        deck.append(c)
    fill2 = pick(spells_old, 40 - len(deck), 0, 9999, chosen_ids)
    for c in fill2:
        chosen_ids.add(c["id"])
        deck.append(c)

    # top up to exactly 40 with copies (never more than max_copies of a card)
    while len(deck) < 40:
        cands = [c for c in deck if sum(1 for x in deck if x["id"] == c["id"]) < max_copies]
        if not cands:
            break
        cands.sort(key=lambda c: -power(c))
        deck.append(cands[rng.randrange(min(6, len(cands)))])

    if len(deck) != 40:
        return None

    sig = tuple(sorted(c["id"] for c in deck))
    if sig in used_signatures:
        return None

    # cap copies strictly at max_copies
    counts = {}
    final = []
    for c in deck:
        counts[c["id"]] = counts.get(c["id"], 0) + 1
        if counts[c["id"]] <= max_copies:
            final.append(c)
    while len(final) < 40:
        cands = [c for c in deck if counts.get(c["id"], 0) < max_copies]
        if not cands:
            return None
        c = cands[rng.randrange(len(cands))]
        counts[c["id"]] = counts.get(c["id"], 0) + 1
        final.append(c)
    final = final[:40]

    used_signatures.add(sig)
    monsters = [c for c in final if is_monster(c)]
    new_cards = [c for c in final if c["id"] >= 2500]
    return {
        "cards": [c["id"] for c in final],
        "new_cards": len(new_cards),
        "removal": len([c for c in final if is_removal(c)]),
        "avg_atk": round(statistics.mean([c["atk"] for c in monsters]), 1) if monsters else 0,
        "max_atk": max([c["atk"] for c in monsters]) if monsters else 0,
        "distinct": len({c["id"] for c in final}),
    }

# level 1 weak -> level 8 strong
BANDS = [700, 950, 1200, 1450, 1700, 1950, 2200, 2500]
NEW_TARGET = [8, 9, 10, 11, 12, 13, 14, 16]
REMOVAL = [2, 3, 4, 5, 6, 7, 8, 9]
MAX_COPIES = [2, 2, 2, 3, 3, 3, 3, 3]

out = {"format": 1, "source": "generated: /tmp/gen_decks.py",
       "note": "new ladder decks; ids >= 2500 are the new pool (extra_cards.json), below that the shipped pack",
       "level_counts": LEVEL_COUNTS, "characters": {}}

for game, theme in THEMES.items():
    rng = random.Random("newladder-" + game)
    used = set()
    groups = {}
    total = 0
    for li, count in enumerate(LEVEL_COUNTS):
        level = li + 1
        entries = []
        for gi in range(count):
            # slot power inside the level: later groups are a bit stronger
            band = BANDS[li] * (0.92 + 0.05 * gi)
            deck = None
            for attempt in range(40):
                deck = build_deck(rng, theme, level, gi, used, NEW_TARGET[li], REMOVAL[li],
                                  MAX_COPIES[li], band + attempt * 25)
                if deck:
                    break
            if not deck:
                print("FAILED", game, level, gi, file=sys.stderr)
                sys.exit(1)
            deck.update({"key": "NL%dG%d" % (level, gi), "index": gi,
                         "path": "newladder:%s:%d:%d" % (game, level, gi)})
            entries.append(deck)
            total += 1
        groups[str(level)] = entries
    out["characters"][game] = {"level_counts": LEVEL_COUNTS, "groups": groups, "decks": total}
    print(game, "decks", total)

# ---------------------------------------------------------------- validation
ids_ok = {c["id"] for c in classic} | {c["id"] for c in newpool}
problems = []
seen_global = {}
for game, data in out["characters"].items():
    for level, entries in data["groups"].items():
        sigs = set()
        for e in entries:
            if len(e["cards"]) != 40:
                problems.append(("size", game, level, e["key"], len(e["cards"])))
            missing = [i for i in e["cards"] if i not in ids_ok]
            if missing:
                problems.append(("missing", game, level, e["key"], missing[:5]))
            counts = {}
            for i in e["cards"]:
                counts[i] = counts.get(i, 0) + 1
            over = [i for i, n in counts.items() if n > 3]
            if over:
                problems.append(("copies", game, level, e["key"], over[:5]))
            sig = tuple(sorted(e["cards"]))
            if sig in sigs:
                problems.append(("dup-in-level", game, level, e["key"], 0))
            sigs.add(sig)
            if sig in seen_global:
                problems.append(("dup-global", game, level, e["key"], seen_global[sig]))
            seen_global[sig] = e["key"]
            if e["new_cards"] < 1:
                problems.append(("no-new", game, level, e["key"], 0))

print("problems:", len(problems))
for p in problems[:20]:
    print(" ", p)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
json.dump(out, open(OUT, "w"), ensure_ascii=False)
print("wrote", OUT, os.path.getsize(OUT), "bytes")
for game, data in out["characters"].items():
    print(game, "per level new/removal/avg_atk:")
    for level in sorted(data["groups"], key=int):
        es = data["groups"][level]
        print("  L%s n=%d new=%s removal=%s avg_atk=%s max_atk=%s distinct=%s" % (
            level, len(es), [e["new_cards"] for e in es], [e["removal"] for e in es],
            [e["avg_atk"] for e in es], [e["max_atk"] for e in es], [e["distinct"] for e in es]))
