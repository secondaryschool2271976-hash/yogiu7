#!/usr/bin/env python3
"""Screen every harness cell for a number in its name that is also a card id.

WHY THIS SCREENS INSTEAD OF ANSWERS
A cell name like "3295 CONTROL ... Elemental HERO Neos (3136)" writes two ids and
two names. When the id and the name it sits next to mean different cards, the cell
is measuring something its name does not describe, and every verdict taken on it
is a verdict on the wrong card. But a name is not structured: it mentions other
cards on purpose (the card being interacted with, a material, a control), and it
is full of numbers that are not ids at all (ATK 2000, 3000 LP, "1200/1800").
So the screens below over-report by design. Each one narrows the reading, and the
survivors are read by hand:

  screen 1  any number in the name that is a known id, against any card name in
            the same name. Saturated: a cell that mentions its subject and the
            card it interacts with hits this on purpose. Use it only to see the
            size of the space.
  screen 2  the same pair, but the name and the number are within WINDOW characters
            of each other. Still over-reports: "Blue-Eyes White Dragon 2000" pairs
            the name with the ATK value, which happens to be Blue-Eyes' id.
  screen 3  the number is immediately adjacent to the name ("Name 1234" or
            "1234 Name"). Single digits are skipped: "zone 0" and "p1" are not ids
            even though the DB happens to number cards from 0. This is the only screen whose hits carry a claim, and
            even here a longer card name can contain a shorter one (Cyber Dragon
            inside Cyber Dragon Core, Yubel inside Yubel - Terror Incarnate) and
            two ids can share one name (Polymerization 1003 and 1034).

The pass that found the problem was ad hoc and measured 146 pairs, then 176, then
39 on tree 3bb03360 (harness md5 9c7718216843, 13573 lines), of which 3 were
genuine after reading. This script is the reproducible version of the same three
screens; it prints its own counts on every run and they are close but not identical
to that pass, because the window and the parenthetical allowance are written down
here instead of implied. Trust the reader, not the count: 39 hits and 3 kept is the
honest shape of this check.

Usage:  python3 tools/name_id_screen.py [--fixtures DIR] [--data DIR] [--all]
        --all prints every screen-3 pair, not only the first 40.
"""
import argparse, json, os, re, sys

WINDOW = 32


def load_names(data_dir):
    """Base rows come from the data export the harness is pointed at; the 848-card
    extra pack lives in the repo, so it is found relative to this script."""
    ids = {}
    base = os.path.join(data_dir, "common/db/cards.json")
    with open(base) as f:
        for row in json.load(f):
            n = (row.get("names") or {}).get("eng")
            if n:
                ids[row["internal_id"]] = n
    here = os.path.dirname(os.path.abspath(__file__))
    for cand in (os.path.join(here, "..", "assets/cards/extra_cards.json"),
                 os.path.join(data_dir, "assets/cards/extra_cards.json")):
        if os.path.exists(cand):
            with open(cand) as f:
                d = json.load(f)
            for row in d.get("cards", d if isinstance(d, list) else []):
                n = (row.get("names") or {}).get("eng")
                if n:
                    ids[row["internal_id"]] = n
            break
    return ids


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--fixtures", default="tests/duel_harness")
    ap.add_argument("--data", default="/tmp/data",
                    help="the directory the harness gets as --data (holds common/db/cards.json)")
    ap.add_argument("--all", action="store_true")
    a = ap.parse_args()

    ids = load_names(a.data)
    # longest names first so "Cyber Dragon Core" is not shadowed by "Cyber Dragon"
    by_len = sorted(((n, i) for i, n in ids.items() if len(n) >= 5), key=lambda t: -len(t[0]))

    names = sorted((n for n in ids.values() if len(n) >= 5), key=len, reverse=True)
    name2id = {}
    for i, n in ids.items():
        if len(n) >= 5:
            name2id.setdefault(n, i)
    pattern = re.compile("|".join(re.escape(n) for n in names))

    s1 = s2 = 0
    cells = 0
    pairs3 = []
    for fn in sorted(os.listdir(a.fixtures)):
        if not fn.endswith(".json") or fn.startswith("zz_"):
            continue
        try:
            with open(os.path.join(a.fixtures, fn)) as f:
                d = json.load(f)
        except Exception:
            continue
        for idx, sc in enumerate(d.get("scenarios") or []):
            text = sc.get("name") or ""
            if not text:
                continue
            cells += 1
            nums = [(m.start(), m.end(), int(m.group()))
                    for m in re.finditer(r"(?<!\d)\d{2,5}(?!\d)", text)]
            seen = set()
            for m in pattern.finditer(text):
                name = m.group()
                nid = name2id[name]
                for nstart, nend, num in nums:
                    if num == nid or num not in ids:
                        continue
                    if (name, num) in seen:
                        continue
                    seen.add((name, num))
                    s1 += 1
                    near = abs(nstart - m.end()) <= WINDOW or abs(nend - m.start()) <= WINDOW
                    if near:
                        s2 += 1
                    before = text[:nstart]
                    after = text[nend:]
                    if re.search(re.escape(name) + r"\s*\(?\s*$", before):
                        pairs3.append((fn, idx, name, nid, num, ids[num]))
                    elif re.match(r"\s*\)?\s*" + re.escape(name), after):
                        pairs3.append((fn, idx, name, nid, num, ids[num]))
    print("cells with a name: %d" % cells)
    print("screen 1 (any name + any id in the same name): %d pairs" % s1)
    print("screen 2 (name and id within %d chars): %d pairs" % (WINDOW, s2))
    print("screen 3 (id immediately adjacent to a name): %d pairs" % len(pairs3))
    print("")
    shown = pairs3 if a.all else pairs3[:40]
    for fn, idx, name, name_id, num, num_name in shown:
        print("%-28s [%d] name says %r (id %s) next to %d = %r"
              % (fn, idx, name, name_id, num, num_name))
    print("")
    print("A screen-3 hit is a question, not a verdict. Read the cell: if act.card is the")
    print("card the name is about and the id is another card the cell legitimately touches,")
    print("it is not a mismatch. If the id is doing the work and the name calls it something")
    print("else, the cell is measuring a card its name does not describe.")


if __name__ == "__main__":
    sys.exit(main())
