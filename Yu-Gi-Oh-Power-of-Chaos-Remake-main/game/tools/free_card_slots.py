#!/usr/bin/env python3
"""Print the authoritative free index set and the next free internal id, from the merged card file.

Run this at commit time, on the tree you are about to push. It reads
game/assets/cards/extra_cards.json and game/duel/core/card_tables.gd, so it answers for THAT tree
and cannot go stale the way a list pasted into a message can.

    python3 game/tools/free_card_slots.py
    python3 game/tools/free_card_slots.py --held 3900:1905 --held 3901-3914:1928-1941
    python3 game/tools/free_card_slots.py --json

Output, in the order a lane needs it:
  - rows, the index range in use, and the next free internal_id (highest present + 1),
  - the free index runs inside the addable window, with a count,
  - the runs you passed as --held removed from the free list and printed separately.

What it does NOT do: it does not decide whether a row is legal. check_pool_indices.py owns that and
fails on a duplicate index or a duplicate internal_id. This script only answers "what is free".
"""
import argparse
import json
import re
import sys
from pathlib import Path

# Lowest index used by extra_cards.json today: below it the duel table is filled from card_id.bin
# (the content pack's base cards), so a row placed there would overwrite a base card. That range is
# not offered as free.
BASE_TABLE_FLOOR = 1115

ROOT = Path(__file__).resolve().parents[2]
CARDS = ROOT / "game/assets/cards/extra_cards.json"
TABLES = ROOT / "game/duel/core/card_tables.gd"


def max_index_from_source(tables):
    text = tables.read_text(encoding="utf8")
    match = re.search(r"^const MAX_INDEX := (0x[0-9a-fA-F]+|\d+)$", text, re.M)
    if not match:
        raise SystemExit("free_card_slots: MAX_INDEX not found in %s" % tables)
    return int(match.group(1), 0)


def runs_of(values):
    out = []
    for i in values:
        if out and i == out[-1][1] + 1:
            out[-1][1] = i
        else:
            out.append([i, i])
    return out


def parse_held(spec):
    """'3900:1905' or '3901-3914:1928-1941' -> ([ids], [indexes])."""
    ids, idxs = [], []
    if ":" not in spec:
        raise SystemExit("free_card_slots: --held wants id:index or idlo-idhi:idxlo-idxhi, got %r" % spec)
    id_part, idx_part = spec.split(":", 1)
    for part, sink in ((id_part, ids), (idx_part, idxs)):
        if "-" in part:
            a, b = part.split("-", 1)
            sink.extend(range(int(a), int(b) + 1))
        else:
            sink.append(int(part))
    return ids, idxs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cards", type=Path, default=CARDS)
    parser.add_argument("--tables", type=Path, default=TABLES)
    parser.add_argument("--held", action="append", default=[],
                        help="a reservation to exclude, id:index or idlo-idhi:idxlo-idxhi (repeatable)")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()

    cap = max_index_from_source(args.tables)
    pool = json.loads(args.cards.read_text(encoding="utf8")).get("cards", [])
    indexes, internal_ids = set(), []
    for row in pool:
        if isinstance(row, dict) and isinstance(row.get("index"), int):
            indexes.add(row["index"])
        if isinstance(row, dict) and isinstance(row.get("internal_id"), int):
            internal_ids.append(row["internal_id"])
    if not internal_ids:
        raise SystemExit("free_card_slots: no integer internal_id in %s" % args.cards)

    held_ids, held_idx = set(), set()
    for spec in args.held:
        i, x = parse_held(spec)
        held_ids.update(i)
        held_idx.update(x)

    free = [i for i in range(BASE_TABLE_FLOOR, cap + 1) if i not in indexes]
    free_runs = runs_of(free)
    held_runs = runs_of(sorted(set(free) & held_idx))
    open_runs = runs_of([i for i in free if i not in held_idx])
    next_id = max(internal_ids) + 1
    while next_id in held_ids:
        next_id += 1

    def fmt(runs):
        return ", ".join("%d" % a if a == b else "%d-%d" % (a, b) for a, b in runs) or "none"

    if args.json:
        print(json.dumps({
            "rows": len(pool),
            "index_min": min(indexes) if indexes else None,
            "index_max": max(indexes) if indexes else None,
            "cap": cap,
            "internal_id_max": max(internal_ids),
            "next_free_internal_id": next_id,
            "free_count": len(free),
            "free_runs": ["%d" % a if a == b else "%d-%d" % (a, b) for a, b in free_runs],
            "held_runs": ["%d" % a if a == b else "%d-%d" % (a, b) for a, b in held_runs],
            "open_runs_after_held": ["%d" % a if a == b else "%d-%d" % (a, b) for a, b in open_runs],
            "held_internal_ids": sorted(held_ids),
        }, indent=2))
        return 0

    print("free_card_slots: rows=%d index=%d..%d cap=%d internal_id_max=%d next_free_internal_id=%d"
          % (len(pool), min(indexes), max(indexes), cap, max(internal_ids), next_id))
    print("free_card_slots: free=%d run(s) inside %d..%d: %s"
          % (len(free), BASE_TABLE_FLOOR, cap, fmt(free_runs)))
    if held_idx or held_ids:
        still_free = len(set(free) & held_idx)
        print("free_card_slots: held=%d index(es) declared, %d of them still free: %s | held ids: %s"
              % (len(held_idx), still_free, fmt(held_runs), ", ".join(str(i) for i in sorted(held_ids)) or "none"))
        if len(held_idx) != still_free:
            print("free_card_slots: note - %d declared held index(es) are already occupied, so a lane"
                  " re-reading this list cannot tell them from taken" % (len(held_idx) - still_free))
        print("free_card_slots: open after held: %s" % fmt(open_runs))
    print("free_card_slots: this answers for %s only - re-run it on the tree you are about to push"
          % args.cards)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
