#!/usr/bin/env bash
# Run a harness pre-flight and COUNT the script errors in the log.
#
# The pre-flight is a static walk inside the Godot process, and GDScript has no error handler: a runtime error in the
# walk prints "SCRIPT ERROR" to the log and evaluation of that statement stops, while the walk carries on and the
# census reports a clean verdict. There is no way to catch it from inside the script, so it is caught here - the only
# place that sees both the log and the exit code.
#
# usage: run_preflight.sh <godot-binary> <data-dir> <preflight-dir> [extra harness args...]
# exit: 0 no SCRIPT ERROR in the log (the harness's own rc is echoed); 3 script errors found, counted and named by line.
set -uo pipefail
GODOT="${1:?godot binary}"; DATA="${2:?data dir}"; PFDIR="${3:?preflight dir}"; shift 3
LOG="${PREFLIGHT_LOG:-/tmp/preflight_census.log}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
xvfb-run -a "$GODOT" --path "$HERE/../.." res://tests/duel_harness/duel_harness.tscn -- \
	--data="$DATA" --preflight="$PFDIR" "$@" >"$LOG" 2>&1
rc=$?
n=$(grep -c 'SCRIPT ERROR' "$LOG" || true)
if [ "$n" -gt 0 ]; then
	echo "!! PRE-FLIGHT SCRIPT ERRORS: $n in the walk (log $LOG) - each one is a check that stopped mid-statement:"
	grep -A1 'SCRIPT ERROR' "$LOG" | grep -oE 'at: [a-z_]+ \(res://[^)]+:[0-9]+\)' | sort | uniq -c
	exit 3
fi
echo "pre-flight walk clean: no SCRIPT ERROR in $LOG (harness rc=$rc)"
exit "$rc"
