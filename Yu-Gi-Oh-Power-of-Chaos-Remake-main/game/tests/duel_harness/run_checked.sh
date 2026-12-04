#!/bin/bash
# test-only wrapper: a harness run is green only if exit==0 AND no SCRIPT ERROR / Parse Error /
# unknown card name appears in the log (all of which used to scroll past a green exit code).
# Always runs under xvfb with --strict. Usage:
#   run_checked.sh <scenarios.json> [game] [extra harness args...]
# GODOT and DATA env vars override the binary and data pack paths.
set -u
G=${GODOT:-godot}
D=${DATA:-data}
S=${1:?usage: run_checked.sh <scenarios.json> [game] [extra args]}
GAME_=${2:-yugi}
if [ $# -ge 2 ]; then shift 2; else shift 1; fi
case "$S" in res://*) P="$S";; *) P="res://tests/duel_harness/$S";; esac
out=$(cd "$(dirname "$0")/.." && xvfb-run -a "$G" --path . res://tests/duel_harness/duel_harness.tscn -- --data="$D" --scenarios="$P" --game="$GAME_" --strict "$@" 2>&1); rc=$?
echo "$out"
n=$(echo "$out" | grep -ac 'SCRIPT ERROR\|Parse Error\|unknown card name\|MODE MISMATCH')
[ $rc -eq 0 ] && [ "$n" -eq 0 ] || { echo "RED rc=$rc script_errors=$n"; exit 1; }
