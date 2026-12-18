#!/bin/bash
# script_error_scan_selftest.sh - the four cases that make the count trustworthy, on synthetic batch logs.
#   1 a clean run's own log          -> script_errors=0, unreadable=0, exit 0
#   2 a run whose log has a throw    -> script_errors=1, exit 0  (and the gate must not call it GREEN)
#   3 a stale log from ANOTHER run   -> not counted
#   4 an unreadable expected log     -> unreadable=1, exit 1 (never a silent zero)
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=script_error_scan.sh
. "$HERE/script_error_scan.sh"
fail=0
check() { # name expected actual
	if [ "$2" = "$3" ]; then echo "ok   $1 ($3)"; else echo "FAIL $1: expected [$2] got [$3]"; fail=1; fi
}
T=$(mktemp -d) || exit 2
RUN=20261218-120000

: > "$T/batch_${RUN}_1.log"
echo "== CELL 'x' GREEN (failure_events+0)" >> "$T/batch_${RUN}_1.log"
out=$(scan_script_errors "$T" "$RUN"); rc=$?
check "1 clean" "script_errors=0 unreadable=0 logs=1" "$out"; check "1 rc" 0 $rc

echo "SCRIPT ERROR: Invalid operands 'Dictionary' and 'bool' in operator '=='." >> "$T/batch_${RUN}_1.log"
out=$(scan_script_errors "$T" "$RUN"); rc=$?
check "2 throw counted" "script_errors=1 unreadable=0 logs=1" "$out"; check "2 rc" 0 $rc

echo "SCRIPT ERROR: Invalid operands 'float' and 'bool' in operator '!='." > "$T/batch_99999999-000000_1.log"
out=$(scan_script_errors "$T" "$RUN"); rc=$?
check "3 stale run ignored" "script_errors=1 unreadable=0 logs=1" "$out"; check "3 rc" 0 $rc

chmod 000 "$T/batch_${RUN}_1.log"
out=$(scan_script_errors "$T" "$RUN"); rc=$?
check "4 unreadable named" "script_errors=0 unreadable=1 logs=1" "$out"; check "4 rc" 1 $rc
chmod 644 "$T/batch_${RUN}_1.log"
rm -rf "$T"
[ "$fail" = "0" ] && { echo "SELF-TEST PASSED"; exit 0; }
echo "SELF-TEST FAILED"; exit 1
