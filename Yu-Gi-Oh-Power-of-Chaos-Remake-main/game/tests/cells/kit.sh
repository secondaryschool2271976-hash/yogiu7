#!/bin/bash
# usage kit.sh <tree> <tag> <extra args...>
T=$1; TAG=$2; shift 2
export GODOT=/home/sandbox/dl/Godot_v4.7.2-stable_linux.x86_64
cd $T/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game
rm -rf /tmp/kit_$TAG; mkdir -p /tmp/kit_$TAG
timeout 100 xvfb-run -a -s "-screen 0 800x600x24" $GODOT --resolution 800x600 --path . res://tests/duel_harness/ui_kitab.tscn -- --data=/tmp/fp/full --game=${GAME:-joey} --out=/tmp/kit_$TAG --tag=$TAG "$@" > /tmp/kit_$TAG.log 2>&1
echo "rc=$?"; grep -E "^BOARD|^RESULT|^DIALOG|^JOEY|!!|hand pos" /tmp/kit_$TAG.log | cut -c1-330 | head -20
