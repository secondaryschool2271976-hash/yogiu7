#!/bin/bash
# run_dialog_pump.sh - run the dialog pump rig and PROPAGATE ITS VERDICT.
#
# WHY THIS EXISTS: dialog_pump_test.gd ends in quit(1 if _fails > 0 else 0), so it has always had a verdict - and
# nothing ran it. No script, no gate step, no doc named it, so "DIALOG PUMP 5/5 green" was a manual run whose exit
# code nobody read. A verdict that nothing invokes is the same as no verdict.
#
# usage: run_dialog_pump.sh [--freeze=0|1] [--red-selftest=1]
# exit: the rig's own exit code (0 all checks passed, 1 at least one failed, 2 refused before measuring)
set -u
GODOT=${GODOT:-/tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64}
DATA=${DATA:-/tmp/data/data}
HERE=$(cd "$(dirname "$0")" && pwd)
GAME=$(cd "$HERE/../.." && pwd)
OUT=${OUT:-/tmp/dialog_pump}
mkdir -p "$OUT"
LOG="$OUT/dialog_pump.log"
[ -x "$GODOT" ] || { echo "run_dialog_pump: no engine at $GODOT"; exit 2; }
timeout "${CAP:-180}" xvfb-run -a "$GODOT" --path "$GAME" res://tests/duel_harness/dialog_pump_test.tscn -- --data="$DATA" "$@" > "$LOG" 2>&1
rc=$?
tail -20 "$LOG" | sed 's/^/  /'
echo "== DIALOG PUMP RIG rc=$rc log=$LOG"
exit $rc
