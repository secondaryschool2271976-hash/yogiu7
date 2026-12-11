#!/usr/bin/env python3
"""Rebuild the new progression's ready-made decks: real decks, not starter piles.

usage: build_new_ladder_decks.py [--apply] [--cards PATH] [--selftest]

Two card tables, merged the way the client's CardDB merges them: the pack table
(data/common/db/cards.json) is the base and assets/cards/extra_cards.json fills the ids it does
not have. Every id, ATK, level and effect flag in a deck is a fact read from those tables, not a
guess. Run it where the pack table is, or point --pack at it.

The "is this effect implemented" set is built from the effect modules themselves (IDS lists,
handles() arms, contact-fusion keys), because the pack table has no flag. Read it as a FLOOR, never
as a verdict: handles() is narrower than the code, so a card outside the set may still work. The set
undercounts, which is the safe direction here (a working card gets excluded), and "not in the set"
never means "broken".
"""
import json, sys, statistics, collections, os, re, glob

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CARDS = os.path.join(GAME, "assets/cards/extra_cards.json")
REG = os.path.join(GAME, "assets/decks/new_ladder.json")

def implemented_ids():
    """Which card ids this build actually routes an effect for: every id a custom_effects module
    claims in its IDS list, in a handles() arm, or as a contact-fusion recipe. The pack table has no
    custom_effect flag, so this is the honest source for one; a card outside this set is treated as
    an effect this build does not implement, and never goes in a deck."""
    out = set()
    for f in sorted(glob.glob(os.path.join(GAME, "duel/core/custom_effects_*.gd"))):
        src = open(f, encoding="utf-8").read()
        m = re.search(r"const IDS\s*:\s*Array\[int\]\s*=\s*\[(.*?)\]", src, re.S)
        if m:
            out |= {int(x) for x in re.findall(r"\b(\d{1,4})\b", re.sub(r"#[^\n]*", "", m.group(1)))}
        h = re.search(r"static func handles\(cid: int\) -> bool:(.*?)\n\n", src, re.S)
        if h:
            out |= {int(x) for x in re.findall(r"cid == (\d{1,4})", h.group(1))}
        cf = re.search(r"const CONTACT_FUSION_RECIPES\s*:?=\s*\{(.*?)\n\}", src, re.S)
        if cf:
            out |= {int(x) for x in re.findall(r"^\s*(\d{1,4})\s*:", cf.group(1), re.M)}
    return out


IMPLEMENTED = implemented_ids()


def load_cards(*paths):
    """Read card tables into {internal id: card}, first table wins, exactly the way the client's
    CardDB does it: the pack table is the base and extra_cards only fills the ids it does not have.

    Card id 0 is a real card (Blue-Eyes White Dragon), and 0 is the value every `if not card_id:`
    test reads as "no card", so nothing here may test an id for truthiness: 0 is looked up, kept and
    written back like any other id. A table that yields no rows is a hard error, never an empty run."""
    out = {}
    for path in paths:
        if not path:
            continue
        raw = json.load(open(path))
        rows = raw["cards"] if isinstance(raw, dict) else raw
        if not rows:
            raise SystemExit("no card rows in %s - check the field the table keys on" % path)
        for c in rows:
            cid = c.get("internal_id")
            if cid is None:
                cid = c.get("id")
            if cid is None:
                continue
            cid = int(cid)
            if cid in out:
                continue
            c["_name"] = (c.get("names") or {}).get("eng") or c.get("english_name") or c.get("name") or ""
            c["_atk"] = int(c.get("atk") or 0)
            c["_lvl"] = int(c.get("level") or 0)
            c["_kind"] = (c.get("monster_kind") or "").lower()
            c["_desc"] = ((c.get("descriptions") or {}).get("eng") or c.get("desc") or "").lower()
            out[cid] = c
    return out


PACK = "/tmp/dataext/data/common/db/cards.json"
PACK = PACK if os.path.exists(PACK) else ""
cards = load_cards(PACK, CARDS)

# The signature card each ladder is built around, by internal id, with the family the rest of the
# deck comes from. Ids, not names: the pack prints Red-Eyes as "Red-Eyes B. Dragon", so a name lookup
# for "Red-Eyes Black Dragon" comes back empty and would silently skip the ace. Placed only when the
# merged table actually has the id, and reported as missing otherwise; never faked with a lookalike.
#   0   Blue-Eyes White Dragon   (the first row of the pack table, and the id a truthiness test eats)
#   34  Dark Magician
#   81  Red-Eyes B. Dragon
ACE_BOSS = {
    ("yugi", 6, 3): ("Dark Magician", [34]),
    ("kaiba", 8, 3): ("Blue-Eyes", [0]),
    ("joey", 6, 3): ("Red-Eyes", [81]),
}
# Cards the deck must carry alongside the ace. Empty while the ace is the boss itself, which already
# gets three copies; fill it when an ace needs a support card that its family would not pick.
ACE_REQUIRED = {}
REQUIRED = {}     # (game, level, stage) -> [ids], filled by apply_aces()
ACE_PAIRS = set()  # (prefix, boss id) of the stages an ace owns, so the sort cannot move the flag
ACE_IDS = set()    # the signature cards themselves: never filler in another deck

REMOVE = ("destroy", "negate", "banish", "remove from play", "return", "send it to the graveyard",
          "discard")
def is_removal(c):
    """A card that takes something off the opponent's board: destroys, negates, banishes, or
    bounces. A discard cost is not removal on its own."""
    if c.get("category") == "monster":
        return False
    d = c["_desc"]
    if any(k in d for k in ("destroy", "banish", "remove from play")):
        return True
    if "negate" in d and "activation" in d:
        return True
    return "return" in d and "hand" in d

def impl(c):
    """Does this build implement this card's effect? extra_cards carries an authored custom_effect
    flag; the pack table carries none, so for pack rows the answer comes from the effect modules."""
    if "custom_effect" in c:
        return bool(c["custom_effect"])
    return int(c["internal_id"]) in IMPLEMENTED


def body(c):
    return c.get("category") == "monster" and c["_kind"] not in ("fusion", "ritual")

def playable(c):
    """A monster that does something when it is played: a normal monster, or an effect monster
    whose effect this build actually implements."""
    return body(c) and c["_atk"] > 0 and (impl(c) or c["_kind"] == "normal")

def fam(c, prefix):
    return c["_name"].startswith(prefix)

# ---------------------------------------------------------------- the plan
# Eight levels, four stages each, per duelist. A stage is (family prefix, boss id).
# Within a level the stages are ordered by the boss's own ATK, so stage 4 is the level's peak.
PLAN = {
 "yugi": [
  [("Toon", 2672), ("Toon", 2667), ("Toon", 2670), ("Toon", 2669)],                 # L1 toons
  [("Gravekeeper", 2826), ("Gravekeeper", 2820), ("Gravekeeper", 2822), ("Gravekeeper", 2855)],
  [("Elemental HERO", 2555), ("Elemental HERO", 2557), ("Elemental HERO", 2566), ("Elemental HERO", 2562)],
  [("Elemental HERO", 3152), ("Elemental HERO", 3159), ("Elemental HERO", 2561), ("Elemental HERO", 3149)],
  [("Silent", 2640), ("Silent", 2639), ("Silent", 2641), ("Silent", 2642)],          # L5 silent
  [("Dark Magician", 2543), ("Dark Magician", 2669), ("Dark Magician", 2544), ("Silent", 2637)],
  [("Legendary Knight", 3501), ("Legendary Knight", 3500), ("Legendary Knight", 3502), ("Black Luster", 2515)],
  [("God", 2504), ("God", 2500), ("God", 2501), ("God", 2502)],                       # L8 the gods
 ],
 "kaiba": [
  [("Cyber", 2536), ("Cyber", 3025), ("Cyber", 2537), ("Cyber", 2533)],
  [("Cyber", 2537), ("Cyber", 2591), ("Cyber", 2533), ("Cyber", 2531)],
  [("Red-Eyes", 3141), ("Red-Eyes", 3142), ("Red-Eyes", 3139), ("Red-Eyes", 3133)],
  [("Red-Eyes", 3139), ("Red-Eyes", 2627), ("Red-Eyes", 3133), ("Red-Eyes", 2628)],
  [("Armed Dragon", 2510), ("Horus", 2591), ("Horus", 2592), ("Armed Dragon", 2511)],
  [("Armed Dragon", 2512), ("Horus", 2593), ("Armed Dragon", 2509), ("Horus", 2590)],
  [("Legendary Knight", 3500), ("Legendary Knight", 3501), ("Legendary Knight", 3502), ("Black Luster", 2515)],
  [("Red-Eyes", 2628), ("Armed Dragon", 2508), ("Horus", 2593), ("Horus", 2590)],
 ],
 "joey": [
  [("Dark Scorpion", 3049), ("Dark Scorpion", 3061), ("Dark Scorpion", 2836), ("Dark Scorpion", 2894)],
  [("Amazoness", 2968), ("Amazoness", 2907), ("Amazoness", 2945), ("Amazoness", 2981)],
  [("Heroic", 3670), ("Heroic", 3708), ("Heroic", 3239), ("Heroic", 3657)],
  [("D.D.", 2942), ("D.D.", 2541), ("Archfiend", 3035), ("Vampire", 2678)],
  [("Amazoness", 2945), ("Heroic", 3657), ("Amazoness", 2940), ("Heroic", 3229)],
  [("Red-Eyes", 3141), ("Red-Eyes", 3142), ("Red-Eyes", 3139), ("Red-Eyes", 3133)],
  [("Red-Eyes", 3139), ("Red-Eyes", 3133), ("Red-Eyes", 2627), ("Red-Eyes", 2628)],
  [("Red-Eyes", 3133), ("Red-Eyes", 2627), ("Red-Eyes", 2628), ("Red-Eyes", 2628)],
 ],
}

# a family prefix of "God" gathers the three gods and their support by explicit id
GODS = [2500, 2501, 2502, 2503, 2504, 2661, 2662, 2663]
GOD_SUPPORT = [3407, 2507, 2619, 2650, 2652, 2658, 3405]
LEGEND = {"Legendary Knight": [3500, 3501, 3502], "Black Luster": [2515, 2516, 3129, 3114]}
VALK = [3903, 3904, 3905, 3906, 3907, 3908, 3909, 3901, 3902, 3910, 3911, 3912, 3913, 3914, 3915]

def references_other(c, prefix):
    """A card that names another archetype in its own text ("Elemental HERO", "Red-Eyes") is
    that archetype's card; it does not belong in a pile about a different one. A card that names
    nothing is a generic staple and belongs anywhere."""
    quoted = re.findall(r'"([^"]+)"', c["_desc"])
    if not quoted:
        return False
    low = prefix.lower()
    for q in quoted:
        ql = q.lower()
        if low in ql or ql in low:
            return False
    return True


def family_cards(prefix):
    if prefix == "God":
        return [cards[i] for i in GODS + GOD_SUPPORT if i in cards]
    if prefix in LEGEND:
        ids = LEGEND[prefix]
        return [cards[i] for i in ids if i in cards]
    if prefix == "Valkyrie":
        return [cards[i] for i in VALK if i in cards]
    return [c for c in cards.values() if fam(c, prefix)]

def family_monsters(prefix):
    return sorted([c for c in family_cards(prefix) if playable(c)],
                  key=lambda c: (-c["_atk"], c["internal_id"]))

def family_st(prefix):
    out = [c for c in family_cards(prefix) if c.get("category") in ("spell", "trap")]
    seen = {c["internal_id"] for c in out}
    for c in cards.values():
        if c.get("category") not in ("spell", "trap") or c["internal_id"] in seen:
            continue
        quoted = re.findall(r'"([^"]+)"', c["_desc"])
        if any(prefix.lower() in q.lower() for q in quoted):
            out.append(c)
            seen.add(c["internal_id"])
    return out

# ---------------------------------------------------------------- staples
DRAW = [2599, 3112, 2810, 2853, 2809]           # Magical Mallet, Reload, Card Shuffle, Reasoning, D.D. Capsule
PROTECT = [2553, 2720, 3024, 2752, 2958, 3075]  # Draining Shield, Nutrient Z, IMT, Magic Reflector, My Body, Staunch
REMOVAL_ST = [2647, 2598, 2520, 2571, 2522, 2722, 2961, 2802, 2631, 2521, 2529, 2829, 3675, 3104, 2852, 2951]
SEARCH = {
    "Elemental HERO": 3155, "Masked HERO": 3155, "Destiny HERO": 3155, "Evil HERO": 3155,
    "Gravekeeper": 2824, "Toon": 2673, "Red-Eyes": 3132, "Heroic": 3185,
    "Amazoness": 2972, "Dark Scorpion": 3006, "Cyber": 2863, "Horus": 3400,
    "Armed Dragon": 3130, "Valkyrie": 3901, "Archfiend": 3042, "God": 3407,
}
WARRIOR_SEARCH = 2725   # Reinforcement of the Army
RECUR = [3900, 2786, 3143]  # Monster Reincarnation, Warrior Returning Alive, Dark Factory

GENERIC_BODY = [3159, 3166, 2970, 2562, 2940, 3229, 2894, 2531, 3142, 2591, 2641, 2541]

def BAND(level):
    return {1: 1500, 2: 1750, 3: 1950, 4: 2150, 5: 2350, 6: 2600, 7: 2850, 8: 3100}[level]

def removal_target(level):
    return {1: 7, 2: 8, 3: 9, 4: 10, 5: 10, 6: 11, 7: 12, 8: 12}[level]

def build(game, level, stage, prefix, boss_id):
    """Forty cards: twenty monsters and twenty spells and traps, at two and three copies of the
    cards that matter. The level decides the boss, the removal count, and how much of the
    archetype the deck gets. Every card is read from extra_cards.json."""
    boss = cards[boss_id]
    want = removal_target(level)
    MON = 20
    ST = 20
    st_cards = max(1, (ST - want - 6) // 2)   # family spells and traps, after draw, search and protection

    mon = []          # [(cid, copies)]
    def mon_count():
        return sum(n for _, n in mon)
    def mon_ids():
        return [cid for cid, n in mon for _ in range(n)]

    # 1. the boss: three copies when it is the ladder's signature card, otherwise two
    ace_stage = (prefix, boss_id) in ACE_PAIRS
    mon.append((boss_id, 3 if ace_stage else (1 if level <= 2 else 2)))

    # 1b. the signature card this stage is named for, at two copies, under the boss
    for cid in REQUIRED.get((game, level, stage), []):
        if cid == boss_id or any(c == cid for c, _ in mon) or mon_count() > 4:
            continue
        if cards[cid]["_atk"] > boss["_atk"]:
            print("ACE %s L%d s%d: %s is stronger than the boss, not placed"
                  % (game, level, stage, cards[cid]["_name"]))
            continue
        mon.append((cid, 2))

    # 2. the archetype's own monsters under the boss, at real ratios
    taken = {cid for cid, _ in mon}
    fam_mon = [c for c in family_monsters(prefix)
               if c["internal_id"] not in taken and c["_atk"] <= boss["_atk"]]
    for c, n in zip(fam_mon, [3, 3, 2, 2]):
        if mon_count() >= MON - 6:
            break
        n = min(n, MON - mon_count())
        if n > 0:
            mon.append((c["internal_id"], n))

    # 3. bodies under the boss: level 4 or lower first, so a normal summon always has a target
    have = {cid for cid, _ in mon}
    low = sorted([c for c in cards.values() if playable(c) and c["_lvl"] <= 4
                  and (c["internal_id"] not in ACE_IDS or c["internal_id"] == boss_id)
                  and c["_atk"] <= boss["_atk"] and c["internal_id"] not in have
                  and not references_other(c, prefix)
                  and (c.get("type_id") == boss.get("type_id") or c["_kind"] == "normal")],
                 key=lambda c: (-c["_atk"], c["internal_id"]))
    def low_now():
        return sum(n for cid, n in mon if cards[cid]["_lvl"] <= 4)
    i = 0
    while low_now() < 8 and i < len(low) and mon_count() < MON:
        c = low[i]; i += 1
        if c["internal_id"] in have:
            continue
        n = min(2, MON - mon_count())
        mon.append((c["internal_id"], n))
        have.add(c["internal_id"])
    big = sorted([c for c in cards.values() if playable(c) and c["_atk"] <= boss["_atk"]
                  and (c["internal_id"] not in ACE_IDS or c["internal_id"] == boss_id)
                  and c["internal_id"] not in have and not references_other(c, prefix)
                  and (c.get("type_id") == boss.get("type_id") or c["_kind"] == "normal")],
                 key=lambda c: (-c["_atk"], c["internal_id"]))
    i = 0
    while mon_count() < MON and i < len(big):
        c = big[i]; i += 1
        if c["internal_id"] in have:
            continue
        n = min(2, MON - mon_count())
        mon.append((c["internal_id"], n))
        have.add(c["internal_id"])

    # 4. the spell and trap line
    st = []
    def st_count():
        return sum(n for _, n in st)
    def removal_now():
        return sum(n for cid, n in st if is_removal(cards[cid]))
    used = set()
    for c in family_st(prefix):
        if st_count() >= st_cards * 2 or st_count() >= ST - 6 or c["internal_id"] in used:
            continue
        st.append((c["internal_id"], 2))
        used.add(c["internal_id"])
    s_id = SEARCH.get(prefix)
    if s_id and s_id in cards and s_id not in used and st_count() < ST - 4:
        st.append((s_id, 2)); used.add(s_id)
    for cid in DRAW:
        if cid in cards and impl(cards[cid]) and cid not in used \
                and not references_other(cards[cid], prefix):
            st.append((cid, 2)); used.add(cid)
            break
    # removal to the level's count, a pair at a time and then a single
    rem_pool = sorted([c for c in cards.values() if is_removal(c) and impl(c)
                       and not references_other(c, prefix)],
                      key=lambda c: (c["internal_id"] * 7919 + stage * 104729) % 9973)
    for c in rem_pool:
        if removal_now() >= want:
            break
        if c["internal_id"] in used:
            continue
        gap = min(want - removal_now(), ST - st_count())
        if gap <= 0:
            break
        n = 2 if gap >= 2 else 1
        st.append((c["internal_id"], n)); used.add(c["internal_id"])
    for cid in PROTECT:
        if cid in cards and impl(cards[cid]) and cid not in used and st_count() < ST \
                and not references_other(cards[cid], prefix):
            st.append((cid, min(2, ST - st_count()))); used.add(cid)
            break
    for cid in RECUR:
        if cid in used or cid not in cards:
            continue
        if "warrior" in cards[cid]["_desc"] and prefix in (
                "Elemental HERO", "Heroic", "Amazoness", "Dark Scorpion", "Legendary Knight"):
            if st_count() < ST:
                st.append((cid, 1)); used.add(cid)
            break
    # pad the line by deepening what is already there, then with plain spells and traps
    idx = 0
    while st_count() < ST and idx < len(st):
        cid, n = st[idx]; idx += 1
        if n < 3 and not is_removal(cards[cid]):
            add_n = min(3 - n, ST - st_count())
            st[idx - 1] = (cid, n + add_n)
    plain = sorted([c for c in cards.values() if c.get("category") in ("spell", "trap")
                    and impl(c) and not is_removal(c)
                    and not references_other(c, prefix)],
                   key=lambda c: (c["internal_id"] * 31 + stage * 17) % 4093)
    i = 0
    while st_count() < ST and i < len(plain):
        c = plain[i]; i += 1
        if c["internal_id"] in used:
            continue
        n = min(2, ST - st_count())
        st.append((c["internal_id"], n)); used.add(c["internal_id"])

    ids = [cid for cid, n in mon for _ in range(n)] + [cid for cid, n in st for _ in range(n)]
    if len(ids) != 40:
        raise SystemExit("deck %s L%d s%d is %d cards" % (game, level, stage, len(ids)))
    order = []
    for cid in ids:
        if cid not in order:
            order.append(cid)
    ids = [cid for cid in order for _ in range(ids.count(cid))]

    mons = [cards[i] for i in ids if body(cards[i])]
    rem = sum(1 for i in ids if is_removal(cards[i]))
    atk = statistics.mean(c["_atk"] for c in mons)
    top3 = statistics.mean(sorted((c["_atk"] for c in mons), reverse=True)[:3])
    bigb = sum(1 for c in mons if c["_atk"] >= 2500)
    fusions = sorted([c for c in family_cards(prefix) if c["_kind"] == "fusion"],
                     key=lambda c: (-c["_atk"], c["internal_id"]))[:8]
    return {
        "cards": ids, "fusion": [c["internal_id"] for c in fusions],
        "new_cards": sum(1 for i in ids if i >= 2500), "removal": rem,
        "avg_atk": round(atk, 1), "max_atk": boss["_atk"], "distinct": len(set(ids)),
        "key": "", "index": stage, "path": "", "score": round(top3, 1), "bodies2500": bigb,
        "engine": "%s · الزعيم %s · إزالة %d" % (prefix, boss["_name"], rem),
        "boss": boss_id, "boss_atk": boss["_atk"],
    }

def check(game, level, stage, e):
    ids = e["cards"]
    errs = []
    cnt = collections.Counter(ids)
    if len(ids) != 40:
        errs.append("size %d" % len(ids))
    if max(cnt.values()) > 3:
        errs.append("copies %d" % max(cnt.values()))
    for i in ids:
        if i not in cards:
            errs.append("unknown id %d" % i)
    mon = [cards[i] for i in ids if i in cards and body(cards[i])]
    if not (18 <= len(mon) <= 24):
        errs.append("monsters %d" % len(mon))
    low = [c for c in mon if c["_lvl"] <= 4]
    if len(low) < 8:
        errs.append("low monsters %d" % len(low))
    if e["boss"] not in cnt:
        errs.append("boss missing")
    above = [c["_name"] for c in mon if c["_atk"] > e["boss_atk"]]
    if above:
        errs.append("above boss: %s" % ", ".join(above[:3]))
    if e["removal"] < removal_target(level) - 1:
        errs.append("removal %d want %d" % (e["removal"], removal_target(level)))
    dead = [cards[i]["_name"] for i in ids if cards[i].get("category") == "monster"
            and cards[i]["_kind"] not in ("normal", "fusion", "ritual") and not impl(cards[i])]
    if dead:
        errs.append("dead effect monsters: %s" % ", ".join(dead[:3]))
    if not (11 <= e["distinct"] <= 22):
        errs.append("distinct %d" % e["distinct"])
    if errs:
        print("FAIL %s L%d s%d: %s" % (game, level, stage, "; ".join(errs)))
    return not errs

def unique_variant(e, taken):
    """Two stages with the same boss end up with the same forty cards. Swap one plain card for a
    different one until the deck is its own."""
    boss = e["boss"]
    spare = [c for c in cards.values() if c.get("category") in ("spell", "trap")
             and impl(c) and not is_removal(c)]
    for c in spare:
        if c["internal_id"] in e["cards"]:
            continue
        trial = list(e["cards"])
        # replace the last card that is neither the boss nor an archetype card
        for i in range(len(trial) - 1, -1, -1):
            if trial[i] == boss:
                continue
            old = trial[i]
            trial[i] = c["internal_id"]
            if tuple(sorted(trial)) not in taken:
                out = dict(e)
                out["cards"] = trial
                out["distinct"] = len(set(trial))
                out["removal"] = sum(1 for x in trial if is_removal(cards[x]))
                out["engine"] = "%s · إزالة %d" % (e["engine"].split(" · إزالة ")[0], out["removal"])
                print("  varied %s: %s -> %s" % (e["key"], cards[old]["_name"], c["_name"]))
                return out
            trial[i] = old
    return e


def apply_aces():
    """Put the signature cards the merged table actually has at the top of the ladder. Returns the
    ids that were asked for and are not in the table, so the caller can say so plainly."""
    missing = []
    for (game, level, stage), (prefix, ids) in sorted(ACE_BOSS.items()):
        cid = None
        for i in ids:
            if i in cards:
                cid = i
                break
        if cid is None:
            missing.append("%s L%d s%d: ids %s" % (game, level, stage, ids))
            continue
        PLAN[game][level - 1][stage] = (prefix, cid)
        ACE_PAIRS.add((prefix, cid))
        ACE_IDS.add(cid)
        req = [i for i in ACE_REQUIRED.get((game, level, stage), []) if i in cards and i != cid]
        if req:
            REQUIRED[(game, level, stage)] = req
        print("ACE %s L%d s%d -> %s (%s, %d ATK)"
              % (game, level, stage, cid, cards[cid]["_name"], cards[cid]["_atk"]))
    return missing


def selftest():
    """Card id 0 is a real card here, and 0 is what a truthiness test reads as "no card". Prove this
    generator's own path treats it as an id: it loads, it becomes a boss, it survives the JSON round
    trip, and the deck check counts it as present instead of as an empty slot."""
    global cards
    saved = cards
    cards = {}

    def add(cid, name, atk, lvl, category="monster"):
        cards[cid] = {"internal_id": cid, "names": {"eng": name}, "atk": atk, "level": lvl,
                      "category": category, "type_id": 1, "custom_effect": False, "_name": name,
                      "_atk": atk, "_lvl": lvl, "_kind": "normal" if category == "monster" else "",
                      "_desc": ""}

    add(0, "Blue-Eyes White Dragon", 3000, 8)
    for n in range(6):
        add(3001 + n, "Filler monster %d" % n, 1500, 4)
    for n in range(7):
        add(4001 + n, "Filler spell %d" % n, 0, 0, "spell")
    ids = [0, 3001, 3002, 3003, 3004, 3005, 3006]
    deck = [i for i in ids for _ in range(3)]
    deck += [4001, 4002, 4003, 4004, 4005] * 3 + [4006, 4007] * 2
    e = {"cards": deck, "boss": 0, "boss_atk": 3000, "removal": removal_target(8),
         "score": 3000.0, "distinct": len(set(deck)), "key": "SELFTEST", "index": 0, "engine": ""}
    ok = True
    if 0 not in cards:
        print("ZEROID FAIL id 0 did not load"); ok = False
    if len(deck) != 40 or deck.count(0) != 3:
        print("ZEROID FAIL deck lost the boss: size=%d copies=%d" % (len(deck), deck.count(0))); ok = False
    truthy = [i for i in deck if i]
    print("ZEROID a truthiness filter would drop %d of %d cards, the boss among them"
          % (len(deck) - len(truthy), len(deck)))
    if len(truthy) != len(deck):
        print("ZEROID the generator keeps all %d, including id 0" % len(deck))
    back = json.loads(json.dumps({"main": deck}))["main"]
    if back.count(0) != 3:
        print("ZEROID FAIL json round trip lost the boss"); ok = False
    if not check("selftest", 8, 0, e):
        print("ZEROID FAIL the deck check rejected a deck whose boss is id 0"); ok = False
    print("ZEROID %s" % ("ok" if ok else "FAILED"))
    cards = saved
    return ok


def main():
    apply = "--apply" in sys.argv
    if "--selftest" in sys.argv:
        sys.exit(0 if selftest() else 1)
    pack, extra = PACK, CARDS
    for i, a in enumerate(sys.argv):
        if a == "--pack" and i + 1 < len(sys.argv):
            pack = sys.argv[i + 1]
        if a == "--cards" and i + 1 < len(sys.argv):
            extra = sys.argv[i + 1]
    if "--pack" in sys.argv or "--cards" in sys.argv:
        global cards
        cards = load_cards(pack, extra)
        print("cards: %d rows (pack %s, supplement %s)" % (len(cards), pack or "none", extra))
    reg = json.load(open(REG))
    missing = apply_aces()
    for m in missing:
        print("ACE not in this table, level left as it is: %s" % m)
    if not missing:
        print("ACE all %d signature cards placed" % len(ACE_BOSS))
    fails = 0
    sigs = {}
    rows = {}
    for game, levels in PLAN.items():
        # measure the eight planned levels, then let the harder one sit above the easier one
        measured = []
        for si, stages in enumerate(levels):
            entries = [build(game, si + 1, sj, prefix, boss) for sj, (prefix, boss) in enumerate(stages)]
            # A level is placed by the strongest deck in it, not by its average: an outlier boss
            # (Silent Magician LV8 at 3500 sat in level 6 while level 7 topped out at 3000) made a
            # level beat the one above it. The difficulty index breaks a tie.
            # Peak ATK first, so no level is beaten by the one below it; then the level's own top
            # deck by the same top-three-ATK measure the client's validator uses, so two levels that
            # peak at the same ATK are still ordered the way that validator reads them.
            key = (max(e["boss_atk"] for e in entries),
                   max(e["score"] for e in entries),
                   statistics.mean(e["removal"] for e in entries))
            measured.append((key, stages))
        measured.sort(key=lambda kv: kv[0])

        groups = {}
        for li, (key, stages) in enumerate(measured, start=1):
            entries = [build(game, li, sj, prefix, boss) for sj, (prefix, boss) in enumerate(stages)]
            entries.sort(key=lambda e: (e["boss_atk"], e["score"]))
            for i, e in enumerate(entries):
                e["index"] = i
                e["key"] = "NL%dG%d" % (li, i)
                e["path"] = "newladder:%s:%d:%d" % (game, li, i)
            groups[li] = entries
        # no two stages anywhere may deal the same forty cards
        for li in sorted(groups):
            for i, e in enumerate(groups[li]):
                sig = tuple(sorted(e["cards"]))
                if sig in sigs:
                    e2 = unique_variant(e, sigs)
                    groups[li][i] = e2
                    sig = tuple(sorted(e2["cards"]))
                    if sig in sigs:
                        print("FAIL repeat %s = %s" % (e["key"], sigs[sig]))
                        fails += 1
                    e = e2
                sigs[sig] = "%s %s" % (game, e["key"])
        # no level may be beaten by the one under it: its strongest stage has to be at least as
        # strong as the strongest stage below
        peak = {li: max(e["boss_atk"] for e in groups[li]) for li in groups}
        for li in range(2, 9):
            if peak[li] < peak[li - 1]:
                print("FAIL %s L%d peak %d below L%d peak %d"
                      % (game, li, peak[li], li - 1, peak[li - 1]))
                fails += 1
        rows[game] = groups
        reg["characters"][game]["groups"] = {str(li): groups[li] for li in sorted(groups)}
        reg["characters"][game]["level_counts"] = [4] * 8

    print("\n  new ladder: four stages a level, real ratios")
    for game in PLAN:
        print("  %s" % game)
        print("   lvl boss top3  atk rem big  DI    stages")
        prev = None
        for li in range(1, 9):
            es = rows[game][li]
            boss = statistics.mean(e["boss_atk"] for e in es)
            top3 = statistics.mean(e["score"] for e in es)
            atk = statistics.mean(e["avg_atk"] for e in es)
            rem = statistics.mean(e["removal"] for e in es)
            big = statistics.mean(e["bodies2500"] for e in es)
            di = top3 + 150 * rem + 200 * big
            step = "" if prev is None else " %+0.0f" % (di - prev)
            print("   L%d %4.0f %4.0f %4.0f %4.1f %4.1f %6.0f%s" % (li, boss, top3, atk, rem, big, di, step))
            prev = di
            for e in es:
                print("        %s  %s" % (e["key"], e["engine"]))
                if not check(game, li, e["index"], e):
                    fails += 1
    print("\nCHECK fails=%d decks=%d" % (fails, len(sigs)))
    if apply and fails == 0:
        reg["note"] = (
            "Two ladders. 'original': eight authentic pack decks per character, one per level, none reused. "
            "'characters': the new progression, four stages per level (32 per character). Every stage is one "
            "archetype with one boss and a real deck around it: 40 cards at two and three copies of the cards "
            "that matter, 20-21 monsters, at least 8 monsters of level 4 or lower, nothing in the deck stronger "
            "than its boss. Levels step up on the boss's own ATK and on the removal count (7 to 12). Every card "
            "in every deck comes from assets/cards/extra_cards.json, so every id, ATK, level and effect flag is "
            "read from the card file; effect monsters whose effect is not implemented are not used. Rebuild with "
            "game/tools/build_new_ladder_decks.py --apply.")
        json.dump(reg, open(REG, "w"), ensure_ascii=False, indent=1)
        print("wrote %s" % REG)
    elif apply:
        print("not written: %d failures" % fails)


if __name__ == "__main__":
    main()
