#!/bin/bash
# Real-duel route, measured on build 0.1.0-Abdo.113 (a6a2a070).
# Title (Joey) -> DUEL MODE -> SINGLE DUEL -> intro -> live duel board, LP 8000 both sides.
# The driver is ui_walk.tscn, already in the tree: it injects real mouse/key events, so no
# xdotool, xte or pyautogui is needed.
# usage: run_route_to_duel.sh <game dir> <data dir> <out dir> [godot binary]
GAME_DIR=${1:?game dir}
DATA=${2:?data dir}
OUT=${3:?out dir}
GODOT=${4:-godot}
mkdir -p "$OUT/shots" "$OUT/storage"
cd "$GAME_DIR" || exit 1
# The data dir must carry the duel-list art (list_select*.webp, list_fusion*.webp). The trimmed
# pack has none, and then every selection window renders without a frame image and takes no
# input at all - a cell that picks in a list will measure a dead window.
timeout 120 xvfb-run -a -s "-screen 0 800x600x24" "$GODOT" --resolution 800x600 --path . \
  res://tests/ui_driver/ui_walk.tscn -- \
  --data="$DATA" --storage="$OUT/storage" \
  --ui="$GAME_DIR/tests/ui_driver/route_to_duel_joey.json" --shots="$OUT/shots"
echo "rc=$?"
