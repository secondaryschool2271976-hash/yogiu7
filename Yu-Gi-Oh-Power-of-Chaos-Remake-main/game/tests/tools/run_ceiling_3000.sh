#!/usr/bin/env bash
# Run the card-index ceiling duel cells: a probe row at index 3000, Normal Summoned on both engines.
#
# WHY THIS IS A SCRIPT AND NOT A CORPUS CELL
# The harness reads extra rows from CardTables.EXTRA_CARDS_PATH, a res:// constant inside the tree, so a
# temporary DATA pack cannot carry a row. This copies the game/ tree to a scratch directory, appends the probe
# row to that copy's extra_cards.json, and runs the two cells there. The tree you invoke it from is never
# modified, and the shipped pack never carries a row at index 3000.
#
# USAGE
#   game/tests/tools/run_ceiling_3000.sh <data_dir> [godot_binary]
#   GODOT=/path/to/godot game/tests/tools/run_ceiling_3000.sh /path/to/data
# Exit 0 = both cells green on both engines. Non-zero = at least one run failed (read its log).
set -uo pipefail

TREE=$(cd "$(dirname "$0")/../../.." && pwd)
DATA=${1:?usage: run_ceiling_3000.sh <data_dir> [godot_binary]}
GODOT=${2:-${GODOT:-godot}}
WORK=${WORK:-/tmp/ceiling_3000_tree}
LOGS=${LOGS:-/tmp/ceiling_3000_logs}

echo "tree : $TREE"
echo "data : $DATA"
echo "pack : card_id.bin md5 $(md5sum "$DATA/common/bin/card_id.bin" | cut -d' ' -f1) (HARD RULE: name the pack in every run line)"
echo "work : $WORK"

rm -rf "$WORK" && mkdir -p "$WORK" && cp -a "$TREE/game" "$WORK/game"
mkdir -p "$LOGS"

python3 - "$WORK/game/assets/cards/extra_cards.json" <<'PY'
import json, sys
path = sys.argv[1]
d = json.load(open(path))
d['cards'] = [r for r in d['cards'] if int(r.get('index', 0)) != 3000]
word = 120 | (180 << 9) | (17 << 20) | (4 << 25) | (1 << 29)   # DEF 1200, ATK 1800, monster, level 4, light
d['cards'].append({
    "index": 3000, "internal_id": 3999, "password": "13999300", "atk": 1800, "defense": 1200, "level": 4,
    "attribute": "light", "type_id": 1, "kind_bits": 1, "category": "monster", "pack": 7,
    "games": ["yugi", "joey"], "image": "", "prop": word, "monster_kind": "normal", "divine": False,
    "effect_alias": 0, "abilities": [], "classifications": [], "monster_card_types": [], "subcategory": "normal",
    "series": [], "frame_type": "normal", "card_shape": "normal", "custom_effect": False,
    "names": {"eng": "Ceiling Probe 3999"},
    "descriptions": {"eng": "Harness probe row above index 2047. Not a shipped card."}})
json.dump(d, open(path, 'w'), ensure_ascii=False, indent=1)
print("probe row written: internal_id 3999 at index 3000 (%d rows, max index %d)"
      % (len(d['cards']), max(int(r.get('index', 0)) for r in d['cards'])))
PY

fail=0
for g in yugi joey; do
  f=zz_ceiling_3000.json
  [ "$g" = joey ] && f=zz_ceiling_3000_joey.json
  log="$LOGS/ceiling_3000_$g.log"
  echo "== $g"
  ( cd "$WORK/game" && xvfb-run -a "$GODOT" --path . res://tests/duel_harness/duel_harness.tscn \
      -- --data="$DATA" --scenarios="res://tests/duel_harness/pack_probes/$f" --game="$g" ) > "$log" 2>&1
  rc=$?
  grep -E "^== CELL |^== CHUNK " "$log" | sed 's/^/   /'
  [ $rc -ne 0 ] && { echo "   !! $g run failed (exit $rc); log: $log"; fail=1; }
done
[ $fail -eq 0 ] && echo "CEILING 3000 OK: index 3000 summoned and read back on both engines"
exit $fail
