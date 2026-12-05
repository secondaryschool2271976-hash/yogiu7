#!/bin/bash
# scn3.sh TAG OPTS_JSON GAP CMDS...
T=$1; O=$2; G=$3; shift 3
cd /tmp/yogiu7/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game
rm -rf /tmp/rig; mkdir -p /tmp/rig
printf '%s' "$O" > /tmp/jopts_$T.json
( sleep 13; for c in "$@"; do echo "$c"; sleep "$G"; done; echo quit; sleep 1 ) >> /tmp/rig/cmd &
xvfb-run -a -s "-screen 0 800x600x24" timeout 75 /tmp/godot/Godot_v4.7-stable_linux.x86_64 --resolution 800x600 --path . res://tests/duel_harness/scene_rig.tscn -- --mobile-controls=true --data=$HOME/data2 --opts=/tmp/jopts_$T.json > /tmp/rig-$T.log 2>&1
echo "== $T rc=$?"
grep -E "^RIG (ALIST|ABTN|WAIT|SHOT|STATE|CLICKED|LOCCLICK)" /tmp/rig-$T.log | cut -c1-200 | tail -10
