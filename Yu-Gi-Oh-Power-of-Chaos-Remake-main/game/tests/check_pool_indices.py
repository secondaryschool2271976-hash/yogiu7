#!/usr/bin/env python3
"""Assert that every row in extra_cards.json can reach the duel engine.

The engine keeps a card INDEX in 12 bits and CardTables.MAX_INDEX (duel/core/card_tables.gd,
read from that file by regex so this number cannot go stale; 0xffe = 4094 since the 2026-12-09
widening, 0x7fe = 2046 before it) is the last slot it accepts. A row above that cap is dropped by
CardTables._merge_extra_cards() while CardDB still lists it, so the collection screen shows a card
the duel resolves as UNKNOWN CARD and plays as a filler Trap. Nothing validated that before this
script: the loader skipped such a row silently and the card-list gate only asked index >= 1.

Checked invariants:
  1. every index is between 1 and MAX_INDEX, read from card_tables.gd rather than copied here,
  2. indices are unique - two rows on one index means one of them is unreachable, and which one
     wins depends on file order,
  3. internal_ids are unique - CardDB keys its pool by internal_id and keeps only the first row,
     so a repeated id leaves the later row out of the collection while the engine still fills its
     index slot, and index_of() then disagrees with the screen,
  4. a row's English description does not name an attribute or a race by a word the game does not
     use (a warning, not a failure: see vocabulary_warnings).

MAX_INDEX is also the ceiling on the pool's size, so the index counter cannot keep counting
upward: every future card takes a free gap, and this script prints the gaps that are left.

Two counts are printed, because they answer different questions: free_addable is how many more rows
fit in the window above the base table (cap minus the reserved 1..BASE_TABLE_FLOOR-1 range minus the
rows present), and free_slots_incl_reserved is cap minus rows, which counts the reserved range and
therefore overstates what a lane can add.

Exit 0 when the pool is sound, 1 with every offending row named otherwise. Run before a build.

  python3 game/tests/check_pool_indices.py
  python3 game/tests/check_pool_indices.py --allow-duplicate-internal-id   # warn, do not block
  python3 game/tests/check_pool_indices.py --strict-vocabulary             # a description
                                          # naming an unknown attribute/type fails the run
"""
import argparse
import json
import re
import sys
from pathlib import Path

# Lowest index used by extra_cards.json today. Below it the duel table is populated from
# card_id.bin (the content pack's base cards), so an extra row down there can overwrite a base card
# without any error. That range cannot be checked from this repository alone: card_id.bin ships in
# the pack, so rows below the floor are reported for a human to confirm rather than failed.
BASE_TABLE_FLOOR = 1115

ROOT = Path(__file__).resolve().parents[2]
CARDS = ROOT / "game/assets/cards/extra_cards.json"
TABLES = ROOT / "game/duel/core/card_tables.gd"
OPS = ROOT / "game/duel/core/custom_duel_ops.gd"

# --- description vocabulary ---------------------------------------------------------------------
# A description that names an attribute or a type by a word the game does not use reads as a
# different card. The vocabulary below is the game's own, not this script's idea of the terms:
#   attributes - custom_effects_traps.gd:1696, the engine's prop bits 29-31 in that order
#   races      - the port's race table in custom_duel_ops.gd, the English of each triple
ATTRIBUTES = ("LIGHT", "DARK", "WATER", "FIRE", "EARTH", "WIND", "DIVINE")
# ALL-CAPS words the pool's English text uses that are not attributes or races. One reason per entry:
#   ATK, DEF  the stat abbreviations every card prints
#   HERO      archetype names ("Elemental HERO Avian")
#   FLIP      the FLIP: keyword
#   MAX       the card name "Soul Energy MAX!!!"
#   DRAW      the game's own word for a drawn Duel ("results in a DRAW")
#   NEX       the card name "NEX", quoted in Neo-Spacian Marine Dolphin's text
#   NEXT      the card name "NEXT"
# A new entry needs its reason on the line above it. That is the point of this list staying short.
CAPS_ALLOWED = {"ATK", "DEF", "HERO", "FLIP", "MAX", "DRAW", "NEX", "NEXT"}
# Words that stand before "monster" in the pool's text without naming a type: articles and pronouns,
# the attack/defense positions, and the summon/tribute wording. None of them is a type word, so none
# of them is something this check could catch anything with.
PHRASE_STOP = {"ALL", "ANY", "OTHER", "THAT", "THE", "THIS", "THOSE", "ATTACK", "DEFENSE",
               "POSITION", "SPECIAL", "SUMMON", "SUMMONED", "TRIBUTE", "TRIBUTED", "TYPE"}
# Monster types that are keywords rather than races in the port's table.
PHRASE_KEYWORDS = {"FUSION", "RITUAL", "SYNCHRO", "XYZ", "LINK", "EFFECT", "NORMAL", "TOKEN",
                   "FLIP", "UNION", "SPIRIT", "GEMINI", "TUNER", "PENDULUM", "TOON"}


def max_index_from_source(tables):
    text = tables.read_text(encoding="utf8")
    match = re.search(r"^const MAX_INDEX := (0x[0-9a-fA-F]+|\d+)$", text, re.M)
    if not match:
        print("check_pool_indices: MAX_INDEX not found in %s" % tables, file=sys.stderr)
        raise SystemExit(2)
    return int(match.group(1), 0)


def name_of(row):
    names = row.get("names")
    if isinstance(names, dict):
        return str(names.get("eng") or names.get("ara") or "?")
    return "?"


def describe(row):
    return "internal_id=%s index=%s name=%r" % (
        row.get("internal_id", "?"), row.get("index", "?"), name_of(row))


def race_names(ops=OPS):
    """The port's race table: the English of each ["ar", "es", "English"] triple."""
    try:
        text = ops.read_text(encoding="utf8")
    except OSError:
        return []
    found = []
    for match in re.finditer(r'\["[^"]*",\s*"[^"]*",\s*"([A-Z][A-Za-z \-]+)"\]', text):
        name = match.group(1).strip()
        if name not in found:
            found.append(name)
    return found


def vocabulary_warnings(pool):
    """Descriptions naming an attribute or a race by a word the game does not use.

    Narrow on purpose: every ALL-CAPS token and every "<Word> monster" phrase in each row's
    English description, checked against the game's own attribute and race words. It is not a
    spell checker and it has nothing to say about wording that is merely odd."""
    races = race_names()
    known = set(ATTRIBUTES) | set(race.upper() for race in races)
    out = []
    if len(races) < 5:
        out.append("the race table could not be read from %s, so the type half of this check did "
                   "not run" % OPS)
    for row in pool:
        if not isinstance(row, dict):
            continue
        text = (row.get("descriptions") or {}).get("eng") or ""
        if not isinstance(text, str) or not text:
            continue
        bad = []
        for token in re.findall(r"\b[A-Z]{3,}\b", text):
            if token not in known and token not in CAPS_ALLOWED and token not in bad:
                bad.append(token)
        for match in re.finditer(r"\b([A-Z][a-z]+(?: [A-Z][a-z]+)?) monsters?\b", text):
            for word in match.group(1).split():
                upper = word.upper()
                if (upper not in known and upper not in PHRASE_STOP
                        and upper not in PHRASE_KEYWORDS and word not in bad):
                    bad.append(word)
        if bad:
            out.append("English description names %s, which is neither an attribute (%s) nor one of "
                       "the %d races in custom_duel_ops.gd: %s"
                       % (", ".join(repr(word) for word in bad), " ".join(ATTRIBUTES),
                          len(races), describe(row)))
    return out


def gaps(indexes, cap):
    """Free slots inside the pool's own range. Below min(indexes) sits the base table
    (card_id.bin from the content pack): an extra row placed there would overwrite a base card,
    so those indices are not offered as free."""
    free = [i for i in range(BASE_TABLE_FLOOR, cap + 1) if i not in indexes]
    runs = []
    for i in free:
        if runs and i == runs[-1][1] + 1:
            runs[-1][1] = i
        else:
            runs.append([i, i])
    return ["%d" % a if a == b else "%d-%d" % (a, b) for a, b in runs]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cards", type=Path, default=CARDS)
    parser.add_argument("--tables", type=Path, default=TABLES)
    parser.add_argument("--allow-duplicate-internal-id", action="store_true",
                        help="report repeated internal_ids as warnings instead of failing the run")
    parser.add_argument("--strict-vocabulary", action="store_true",
                        help="fail on a description that names an attribute or a race by a word the "
                             "game does not use; off by default so a false positive cannot block a "
                             "build until the check has been clean for a few of them")
    args = parser.parse_args()
    cap = max_index_from_source(args.tables)
    pool = json.loads(args.cards.read_text(encoding="utf8")).get("cards", [])
    failures = []
    warnings = []
    by_index = {}
    by_internal = {}
    out_of_range = []
    for row in pool:
        if not isinstance(row, dict):
            failures.append("a row is not an object: %r" % (row,))
            continue
        index = row.get("index")
        internal_id = row.get("internal_id")
        if not isinstance(index, int) or not isinstance(internal_id, int):
            failures.append("row with a non-integer index/internal_id: %s" % describe(row))
            continue
        if index < BASE_TABLE_FLOOR:
            warnings.append("index %d is below %d, inside the base table's range (card_id.bin); "
                            "confirm that slot is empty before trusting it: %s"
                            % (index, BASE_TABLE_FLOOR, describe(row)))
        if index < 1 or index > cap:
            out_of_range.append(row)
            failures.append("index outside 1..%d (the engine drops the row, the card list still shows it): %s"
                            % (cap, describe(row)))
        by_index.setdefault(index, []).append(row)
        by_internal.setdefault(internal_id, []).append(row)
    for index, rows in sorted(by_index.items()):
        if len(rows) > 1:
            failures.append("index %d shared by %d rows: %s"
                            % (index, len(rows), "; ".join(describe(r) for r in rows)))
    for internal_id, rows in sorted(by_internal.items()):
        if len(rows) > 1:
            line = ("internal_id %d shared by %d rows (CardDB keeps the first, the engine fills both "
                    "index slots): %s" % (internal_id, len(rows), "; ".join(describe(r) for r in rows)))
            (warnings if args.allow_duplicate_internal_id else failures).append(line)
    vocabulary = vocabulary_warnings(pool)
    if args.strict_vocabulary:
        failures.extend(vocabulary)
    else:
        warnings.extend(vocabulary)
    for line in warnings:
        print("  WARN " + line, file=sys.stderr)
    if failures:
        print("check_pool_indices: %d problem(s) in %s" % (len(failures), args.cards), file=sys.stderr)
        for line in failures:
            print("  FAIL " + line, file=sys.stderr)
        if out_of_range:
            print("  note: %d is the last usable index, so the pool cannot grow by counting upward." % cap,
                  file=sys.stderr)
            print("  note: free slots under the cap, inside %d..%d: %s"
                  % (BASE_TABLE_FLOOR, cap, ", ".join(gaps(set(by_index), cap)) or "none"), file=sys.stderr)
        return 1
    indexes = set(by_index)
    # cap - rows counts the reserved base range as free: slots 1..BASE_TABLE_FLOOR-1 are populated from
    # card_id.bin, so an extra row cannot take them. The number a lane needs is the addable one.
    addable = cap - (BASE_TABLE_FLOOR - 1) - len(indexes)
    print("check_pool_indices: OK rows=%d index=%d..%d internal_id=%d..%d cap=%d free_addable=%d "
          "free_slots_incl_reserved=%d reserved=%d..%d warnings=%d"
          % (len(pool), min(indexes), max(indexes), min(by_internal), max(by_internal), cap,
             addable, cap - len(indexes), 1, BASE_TABLE_FLOOR - 1, len(warnings)))
    print("check_pool_indices: free slots under the cap, inside %d..%d: %s"
          % (BASE_TABLE_FLOOR, cap, ", ".join(gaps(indexes, cap)) or "none"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
