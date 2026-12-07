#!/usr/bin/env python3
"""Measure and re-band the new ladder's decks.

Every number comes from the card files, not from a claim:
  pack db cards.json        -> /tmp/data/... (extracted from the data pack) OR --pack
  assets/cards/extra_cards.json -> the new cards (internal_id >= 2500)
  assets/decks/new_ladder.json  -> the registry (decks + original ladder)

Per deck:
  top3   mean ATK of the three strongest summonable monsters (non-Fusion, non-Ritual)
  atk    mean ATK of all its monsters
  stars  mean level of its monsters
  rem    cards whose effect text destroys, negates, banishes, removes from play or bounces
  big    monsters with ATK >= 2500 that are not Fusion
  DI     difficulty index = top3 + 150*rem + 200*big     (one removal ~ 150 ATK, one big body ~ 200)

usage: new_ladder_curve.py measure [--pack PATH]
"""
import json, sys, statistics, os

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REG = os.path.join(HERE, "assets/decks/new_ladder.json")
EXTRA = os.path.join(HERE, "assets/cards/extra_cards.json")
DEFAULT_PACK = "/tmp/data/data/common/db/cards.json"
GAMES = ["yugi", "kaiba", "joey"]
LEVELS = [str(i) for i in range(1, 9)]
REMOVE = ("destroy", "negate", "banish", "remove from play", "remove from the field")
BOUNCE = ("return", "to the hand")


def load_pack(path):
    cards = {}
    for c in json.load(open(path)):
        cards[int(c["internal_id"])] = c
    for c in json.load(open(EXTRA))["cards"]:
        cards[int(c["internal_id"])] = c
    return cards


def summonable(c):
    kind = (c.get("monster_kind") or "").lower()
    if c.get("category") != "monster":
        return False
    if kind in ("fusion", "ritual"):
        return False
    return True


def is_removal(c):
    d = ((c.get("descriptions") or {}).get("eng") or "").lower()
    if any(k in d for k in REMOVE):
        return True
    return any(k in d for k in BOUNCE) and "hand" in d


def metrics(cards, ids):
    mon = [cards[i] for i in ids if i in cards and cards[i].get("category") == "monster"]
    bodies = [c for c in mon if summonable(c)]
    atks = sorted((int(c.get("atk") or 0) for c in bodies), reverse=True)
    top3 = statistics.mean(atks[:3]) if atks else 0.0
    atk = statistics.mean([int(c.get("atk") or 0) for c in bodies]) if bodies else 0.0
    stars = statistics.mean([int(c.get("level") or 0) for c in bodies]) if bodies else 0.0
    rem = sum(1 for i in ids if i in cards and is_removal(cards[i]))
    big = sum(1 for c in bodies if int(c.get("atk") or 0) >= 2500)
    di = top3 + 150 * rem + 200 * big
    return {"top3": round(top3, 1), "atk": round(atk, 1), "stars": round(stars, 1),
            "rem": rem, "big": big, "di": round(di, 1), "n": len(ids)}


def measure(cards, reg):
    out = {}
    for g in GAMES:
        out[g] = {}
        for lv in LEVELS:
            rows = []
            for e in reg["characters"][g]["groups"][lv]:
                m = metrics(cards, [int(x) for x in e["cards"]])
                m["key"] = e.get("key", "")
                m["path"] = e.get("path", "")
                m["engine"] = e.get("engine", "")
                rows.append(m)
            out[g][lv] = rows
    return out


def table(meas, label):
    print(f"\n{label}")
    for g in GAMES:
        print(f"  {g}")
        print("   lvl  n   top3   atk  stars  rem  big     DI    step")
        prev = None
        for lv in LEVELS:
            rows = meas[g][lv]
            top3 = statistics.mean(r["top3"] for r in rows)
            atk = statistics.mean(r["atk"] for r in rows)
            stars = statistics.mean(r["stars"] for r in rows)
            rem = statistics.mean(r["rem"] for r in rows)
            big = statistics.mean(r["big"] for r in rows)
            di = statistics.mean(r["di"] for r in rows)
            step = "" if prev is None else f"{di - prev:+7.0f} ({(di - prev) / prev * 100:+.1f}%)"
            print(f"   L{lv}   {len(rows)}  {top3:5.0f} {atk:5.0f}  {stars:5.1f} {rem:4.1f} {big:4.1f} {di:7.0f}  {step}")
            prev = di


def main():
    pack = DEFAULT_PACK
    if "--pack" in sys.argv:
        pack = sys.argv[sys.argv.index("--pack") + 1]
    cards = load_pack(pack)
    reg = json.load(open(REG))
    meas = measure(cards, reg)
    table(meas, "CURRENT new ladder (from the registry's card lists, scored from the card files)")
    # the registry's own claimed numbers, for the record
    print("\n  registry-claimed score vs measured top3, level means")
    for g in GAMES:
        for lv in LEVELS:
            rows = meas[g][lv]
            claimed = statistics.mean(e["score"] for e in reg["characters"][g]["groups"][lv])
            got = statistics.mean(r["top3"] for r in rows)
            if abs(claimed - got) > 1:
                print(f"   MISMATCH {g} L{lv}: registry {claimed:.0f} measured {got:.0f}")


if __name__ == "__main__":
    main()
