#!/usr/bin/env bash
# Run the duel harness and check that every printed verdict agrees with the log it wrote.
#
#   run_checked.sh --log /tmp/run.log -- xvfb-run -a <godot> --path . res://tests/duel_harness/duel_harness.tscn -- --scenarios=...
#
# The harness cannot see an engine script error in process (EngineDebugger is inactive in a CLI run and its
# message capture never fires), so this wrapper owns the check: it tees the log, then check_verdicts.py
# attributes every engine error to the cell block it fell inside and prints a corrected verdict line.
#
# Exit codes: the harness's own rc is kept unless the check finds something, in which case 5 is returned
# (0 measured, 1 failed, 2 refused to start, 3 refused, 4 not measured, 5 verdict corrected by an engine error).
set -uo pipefail
LOG=""
if [ "${1:-}" = "--log" ]; then LOG="$2"; shift 2; fi
if [ "${1:-}" = "--" ]; then shift; fi
HERE="$(cd "$(dirname "$0")" && pwd)"
if [ -z "$LOG" ]; then LOG="$(mktemp /tmp/duel_harness.XXXXXX.log)"; fi
if [ "$#" -eq 0 ]; then
  echo "usage: run_checked.sh --log PATH -- <command...>" >&2
  exit 2
fi
"$@" 2>&1 | tee "$LOG"
rc="${PIPESTATUS[0]}"
python3 "$HERE/check_verdicts.py" "$LOG"
chk=$?
if [ "$chk" -ne 0 ]; then
  echo "== RUN CHECK: the harness exited rc=$rc, and the verdict check disagreed with at least one cell (rc=5)" >&2
  exit 5
fi
exit "$rc"
