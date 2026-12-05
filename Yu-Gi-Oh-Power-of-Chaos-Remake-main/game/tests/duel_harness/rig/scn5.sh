#!/bin/bash
# scn5.sh TAG OPTS_JSON GAP CMDS...  -- scene rig driver, desktop-controls variant, hard cap 110s (the long scene cells: LV8 own-turn negation).
# Proves what the fixture harness cannot reach: a real pointer click inside a dialog's Yes rect answers the box,
# the action-entry list really offers the card's activation bit, and the card click resolves the effect on the live
# scene (screenshots land in /tmp/rig). Reads back the RIG lines only; a run is evidence only if the cap was not hit.
T=$1; O=$2; G=$3; shift 3
GAME_DIR=${GAME_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}
cd "$GAME_DIR" || exit 1
rm -rf /tmp/rig; mkdir -p /tmp/rig
printf '%s' "$O" > /tmp/jopts_$T.json
( sleep 13; for c in "$@"; do echo "$c"; sleep "$G"; done; echo quit; sleep 1 ) >> /tmp/rig/cmd &
xvfb-run -a -s "-screen 0 800x600x24" timeout 110 ${GODOT_BIN:-/tmp/godot/Godot_v4.7-stable_linux.x86_64} --resolution 800x600 --path . res://tests/duel_harness/scene_rig.tscn -- --data=$HOME/data2 --opts=/tmp/jopts_$T.json > /tmp/rig-$T.log 2>&1
echo "== $T rc=$?"
grep -E "^RIG (ALIST|ABTN|WAIT|SHOT|STATE|CLICKED|LOCCLICK)" /tmp/rig-$T.log | cut -c1-200 | tail -10
