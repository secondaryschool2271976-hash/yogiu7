#!/usr/bin/env python3
"""Append the staple-batch rows to game/assets/cards/extra_cards.json, idempotently.

Why this is a script and not a patch hunk: the rows are APPENDED at the end of the "cards" array, and
another lane appends to the same place. A diff hunk there fails the moment that lane's rows land first,
which is exactly what happened at 46560 on 2026-12-14. Appending by internal_id cannot conflict: it is a
no-op if the rows are already present, and it numbers `index` from the file it is run on.

    python3 append_staples_rows.py --rows staples_rows.json --cards game/assets/cards/extra_cards.json
"""
import argparse
import json
import sys
from pathlib import Path


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rows", type=Path, required=True)
    ap.add_argument("--cards", type=Path, default=Path("game/assets/cards/extra_cards.json"))
    args = ap.parse_args()
    payload = json.loads(args.rows.read_text(encoding="utf8"))
    want = payload["rows"]
    cards = json.loads(args.cards.read_text(encoding="utf8"))
    have = {int(c["internal_id"]) for c in cards["cards"]}
    idx = max(int(c.get("index", 0)) for c in cards["cards"])
    added, skipped = [], []
    for row in want:
        iid = int(row["internal_id"])
        if iid in have:
            skipped.append(iid)
            continue
        idx += 1
        row = dict(row)
        row["index"] = idx
        cards["cards"].append(row)
        added.append(iid)
    if added:
        args.cards.write_text(json.dumps(cards, ensure_ascii=False, indent=1) + "\n", encoding="utf8")
    print("appended %d %s" % (len(added), added))
    print("already present %d %s" % (len(skipped), skipped))
    print("rows now %d, index range %d..%d" % (
        len(cards["cards"]),
        min(int(c["index"]) for c in cards["cards"]),
        max(int(c["index"]) for c in cards["cards"])))
    ids = [int(c["internal_id"]) for c in cards["cards"]]
    dupes = sorted({i for i in ids if ids.count(i) > 1})
    if dupes:
        sys.exit("duplicate internal_id after append: %s" % dupes)


if __name__ == "__main__":
    main()
