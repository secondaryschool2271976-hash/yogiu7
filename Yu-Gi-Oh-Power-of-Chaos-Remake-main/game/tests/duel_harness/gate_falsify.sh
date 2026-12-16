#!/bin/bash
# gate_falsify.sh - the corpus gate's acceptance tests, with no engine and no duel.
#
#   gate_falsify.sh [path-to-corpus_gate.sh] [label]
#
# WHY THIS EXISTS: the gate's rules are rules about what a LOG means, so they can be tested by feeding it logs.
# A synthetic run.log proves the resume semantics in seconds, where a real corpus pass takes hours and cannot be
# aimed at one rule. Measured 2026-12-16: three of the gate's own defects (a PF21 warning vanishing on resume, a RED
# exit with an empty red list, a cut reported as RED instead of INCOMPLETE) were each reproduced here in under a
# minute, against the shipped file, before any fix was written.
#
# THE STUB ENGINE PRINTS CANNED BATCHES AND NEVER RUNS A DUEL. That is the point of it and it is also its limit: a
# green from this script says the GATE read the log correctly. It says nothing whatever about the corpus, the cards
# or the harness. Do not read one as the other.
#
# Cases wired, each run twice - plain, then --resume - because the defects live in the boundary between them:
#   A  PF21 in batch one, clean second batch            -> the run's PF21 must stay nonzero
#   B  a cut in batch one, recovered by the second      -> the path must be FINISHED, not INCOMPLETE
#   C  a true RED in batch one, clean second batch      -> the RED cell must be printed AND the exit must be RED
#   D  the engine exits 124 with every path finished    -> the verdicts decide, not the kill
#   E  one path still cut at the end                    -> INCOMPLETE, never GREEN
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
GATE=${1:-$HERE/corpus_gate.sh}
TREE=$(cd "$HERE/../../../.." && pwd)
STUB=${STUB_ENGINE:-$HERE/gate_stub_engine.sh}
DATA=${DATA:-/tmp/data}
[ -x "$STUB" ] || { echo "falsify ERROR: no stub engine at $STUB" >&2; exit 2; }
[ -f "$GATE" ] || { echo "falsify ERROR: no gate at $GATE" >&2; exit 2; }
FIX1=$HERE/base_spell_place.json
FIX2=$HERE/zz_3696_ep_draw.json
[ -f "$FIX1" ] && [ -f "$FIX2" ] || { echo "falsify ERROR: the two fixtures this script selects are not in $HERE" >&2; exit 2; }

one() {
  local case=$1 dir=/tmp/gate_falsify_$1 rc1 rc2
  rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=$case STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/run1.log" 2>&1
  rc1=$?
  # THE STUB COUNTER IS NOT RESET between the two invocations: the resumed run must get the SECOND batch, which is
  # the whole point of running the pair. Resetting it fed batch one to both runs and made a recovered cut look
  # unrecovered (measured 2026-12-16).
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=$case STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --resume --batch 1 --files "$dir/list.txt" > "$dir/run2.log" 2>&1
  rc2=$?
  echo "--- case $case  rc1=$rc1 rc2=$rc2"
  grep -h "GATE RESULT\|GATE:\|NO JUDGED CLAIMS" "$dir/run2.log" | sed 's/^/    /'
  grep -h -A1 "== RED - the list" "$dir/run2.log" | head -2 | sed 's/^/    /'
}
for c in A B C D E; do one "$c"; done
