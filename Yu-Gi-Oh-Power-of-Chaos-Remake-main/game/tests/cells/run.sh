#!/bin/bash
# usage run.sh <fixture> <tag> [tree]
export GODOT=/home/sandbox/dl/Godot_v4.7.2-stable_linux.x86_64
T=${3:-/home/sandbox/t80s}
cd $T/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game
rm -rf /tmp/fp/sh_$2; mkdir -p /tmp/fp/sh_$2
timeout 400 xvfb-run -a -s "-screen 0 800x600x24" $GODOT --resolution 800x600 --path . res://tests/ui_driver/ui_driver.tscn -- --data=/tmp/fp/full --storage=/tmp/fp/st_$2 --ui=$1 --shots=/tmp/fp/sh_$2 > /tmp/fp/log_$2.log 2>&1
echo "rc=$?"; grep -E '^UI (PASS|FAIL)|^UI: done|waitfor TIMEOUT' /tmp/fp/log_$2.log | cut -c1-200; grep -E '^UI eval: str' /tmp/fp/log_$2.log | sed 's/.*-> /count: /'
