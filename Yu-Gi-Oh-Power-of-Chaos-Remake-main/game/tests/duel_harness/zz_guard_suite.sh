#!/bin/sh
# zz_guard_suite.sh - THE REFUSAL SUITE, one command.
#
# Every guard this harness relies on gets a cell in zz_guard_refusal_suite.json whose PASS
# condition is that the harness REFUSES it. This script runs that file and checks that each
# cell was refused (or left unmeasured) by the rule it names. A guard that is deleted, or a
# refusal that stops firing, turns this script red - instead of quietly turning a cell green.
#
#   sh game/tests/duel_harness/zz_guard_suite.sh --data /path/to/data [--godot /path/to/godot]
#
# exit 0 : every guard refused its cell and the headless arm refused the file.
# exit 1 : something moved. The diff against zz_guard_suite.expected names it.
# exit 2 : the script could not run the harness at all (no godot, no pack).
#
# Both arms need a Godot 4.7.2 binary and the game data pack (see README "PROVISIONING A
# FRESH BOX"). The display arm runs under xvfb-run when it is installed; the harness needs a
# display for the cells that own a prompt.

set -u

HERE=$(cd "$(dirname "$0")" && pwd)
GAME=$(cd "$HERE/../.." && pwd)
FIXTURE=res://tests/duel_harness/zz_guard_refusal_suite.json
EXPECTED="$HERE/zz_guard_suite.expected"
SCENE=res://tests/duel_harness/duel_harness.tscn

DATA=${DATA:-}
GODOT=${GODOT:-godot}
while [ $# -gt 0 ]; do
  case "$1" in
    --data) DATA=$2; shift 2 ;;
    --godot) GODOT=$2; shift 2 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done
if [ -z "$DATA" ]; then
  echo "zz_guard_suite: --data is required (the folder holding common/bin/card_id.bin)" >&2
  exit 2
fi
if ! command -v "$GODOT" >/dev/null 2>&1 && [ ! -x "$GODOT" ]; then
  echo "zz_guard_suite: no godot binary at '$GODOT' (Godot 4.7.2)" >&2
  exit 2
fi

TMP=${TMPDIR:-/tmp}/zz_guard_suite.$$
mkdir -p "$TMP" || exit 2
LOG1="$TMP/arm1.log"
LOG2="$TMP/arm2.log"
OBS="$TMP/observed.txt"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

run_display() {
  if command -v xvfb-run >/dev/null 2>&1; then
    stdbuf -o0 -e0 xvfb-run -a "$GODOT" --path "$GAME" "$SCENE" -- \
      --data="$DATA" --scenarios="$FIXTURE"
  else
    stdbuf -o0 -e0 "$GODOT" --path "$GAME" "$SCENE" -- \
      --data="$DATA" --scenarios="$FIXTURE"
  fi
}

echo "zz_guard_suite: arm 1 (display) - the five refusals"
run_display > "$LOG1" 2>&1
RC1=$?
echo "zz_guard_suite: arm 1 rc=$RC1"

echo "zz_guard_suite: arm 2 (headless) - the file must be refused, nothing may run"
stdbuf -o0 -e0 "$GODOT" --headless --path "$GAME" "$SCENE" -- \
  --data="$DATA" --scenarios="$FIXTURE" > "$LOG2" 2>&1
RC2=$?
echo "zz_guard_suite: arm 2 rc=$RC2"

# ---- what is expected, one fact per line, in the same shape as the observed file ----
{
  echo "arm1 rc=$RC1"
  grep -o '== HASHES harness=[0-9a-f]*' "$LOG1" | head -1 | sed 's/^== HASHES /arm1 /'
  grep -o '== PACK card_id.bin md5=[0-9a-f]*' "$LOG1" | head -1 | sed 's/^== PACK /arm1 pack /'
  while IFS='|' read -r name want; do
    line=$(grep -F "== CELL '$name" "$LOG1" | head -1)
    if [ -z "$line" ]; then
      echo "cell $name MISSING - no verdict line at all"
    elif printf '%s' "$line" | grep -qF "$want"; then
      echo "cell $name $want"
    else
      echo "cell $name WRONG-VERDICT :: $line"
    fi
  done <<'PAIRS'
GUARD-RUA|REFUSED (R-UA
GUARD-RDU|REFUSED (R-DU
GUARD-RAA|REFUSED (R-AA
GUARD-STATIC|UNMEASURED (allow_static_expect with no mutation control
GUARD-ACCT|RED (failure_events+1
PAIRS
  grep -o 'refused_by_rule=[^ ]*' "$LOG1" | head -1 | sed 's/^/arm1 /'
  echo "arm2 rc=$RC2"
  echo "arm2 headless_cells=$(grep -c 'HEADLESS PROMPT CELL (file refused' "$LOG2")"
  echo "arm2 ran_cells=$(grep -c '^== CELL ' "$LOG2")"
} > "$OBS"

echo
echo "zz_guard_suite: observed"
sed 's/^/  /' "$OBS"

if [ -f "$EXPECTED" ]; then
  grep -v "^#" "$EXPECTED" > "$TMP/expected.txt"
  if diff -u "$TMP/expected.txt" "$OBS" > "$TMP/diff.txt"; then
    echo
    echo "zz_guard_suite: OK - every guard refused the cell that names it, and the headless arm refused the file."
    exit 0
  fi
  echo
  echo "zz_guard_suite: THE SUITE MOVED (expected vs observed)"
  sed 's/^/  /' "$TMP/diff.txt"
  echo
  echo "zz_guard_suite: a guard was deleted, a refusal stopped firing, or the harness changed."
  echo "  Re-run by hand to read the reason:"
  echo "  $GODOT --path $GAME $SCENE -- --data=$DATA --scenarios=$FIXTURE"
  exit 1
fi

echo
echo "zz_guard_suite: no $EXPECTED yet - writing the observed file there. Read it before you commit it." >&2
cp "$OBS" "$EXPECTED"
exit 1
