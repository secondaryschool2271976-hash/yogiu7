#!/bin/bash
# run_cell.sh - one harness cell, one log, one verdict line.
#
#   ./run_cell.sh <tree> <fixture> <yugi|kaiba|joey> [budget_seconds]
#
# <tree> is a directory holding Yu-Gi-Oh-Power-of-Chaos-Remake-main/game. The data pack defaults to
# /downloads/ext/data and can be overridden with DATA=.
#
# READING THE RESULT, because three different failures look alike from the outside:
#   rc=0 or rc=1 with an "== TRAILER" line  -> a real run. rc=1 means at least one cell failed; read the trailer.
#   no "== TRAILER" line at all             -> VOID. Nothing in that log may be quoted as a pass or a failure.
#   rc=124 with "Invalid access to property or key '_screen_host' ... Nil" to the end of the log
#                                           -> the tree was never imported. Run the import pass (this script does it
#                                              when .godot is missing); it is not a hang and not a red.
#   rc=124 with a partial log, no trailer    -> the budget ran out mid-cell. Raise the budget: a Core cell on CUT 20
#                                              costs 13-16s and a joey cell 38-52s, plus ~10s of engine start, so
#                                              never budget under 105s.
#   rc=137                                   -> killed (memory or an external limit). Not a red either.
#
# The import pass is per tree and guarded on .godot, so it costs nothing after the first run. Without it a fresh
# worktree dies with `_screen_host on Nil` and the run reads as a hang - see README trap 12.
set -u
TREE=${1:?usage: run_cell.sh <tree> <fixture> <yugi|kaiba|joey> [budget_seconds]}
FIX=${2:?fixture name, without .json}
GAME=${3:-yugi}
BUDGET=${4:-${TMO:-110}}
DATA=${DATA:-/downloads/ext/data}
GODOT=${GODOT:-/home/sandbox/Godot_v4.7-stable_linux.x86_64}
ROOT="/tmp/$TREE/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game"
LOG="/tmp/t81out/${TREE}_${FIX}_${GAME}.log"
mkdir -p /tmp/t81out
cd "$ROOT" || { echo "no tree at $ROOT"; exit 2; }

if [ ! -d .godot ]; then
  xvfb-run -a "$GODOT" --headless --import --path . > "/tmp/t81out/${TREE}_import.log" 2>&1
  echo "$TREE import pass rc=$? (first run in this tree)"
fi

timeout "$BUDGET" xvfb-run -a "$GODOT" --path . res://tests/duel_harness/duel_harness.tscn -- \
  --data="$DATA" --scenarios="res://tests/duel_harness/${FIX}.json" --game="$GAME" > "$LOG" 2>&1
RC=$?
TRAILER=$(grep -E '^== TRAILER' "$LOG" | head -1)
if [ -z "$TRAILER" ]; then
  if grep -q "_screen_host" "$LOG"; then
    echo "$TREE $FIX $GAME rc=$RC VOID: missing import pass (_screen_host on Nil) - see the header"
  else
    echo "$TREE $FIX $GAME rc=$RC VOID: no TRAILER (budget $BUDGET s exhausted mid-cell, or the run died early)"
  fi
else
  echo "$TREE $FIX $GAME rc=$RC $TRAILER"
fi
echo "log: $LOG"
