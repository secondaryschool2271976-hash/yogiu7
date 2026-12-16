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
#
# CASES F-H DRIVE --census-log, THE ENTRY POINT THE CASES ABOVE NEVER TOUCHED. A, B, C, D and E all go through the
# corpus phase with the stub engine, so when `--census-log` was broken - it died at the RESULT line with
# "RUN_TOTAL: unbound variable", because that branch skips the block that defines it - every case here passed and the
# self-test stayed green. A test surface the test does not enter is the same defect as a cell that measures nothing.
#   F  a clean one-path synthetic log                   -> GREEN, rc 0
#   G  two paths, one with no FILE END                  -> INCOMPLETE, rc 3
#   H  the log's path is not in the supplied selection  -> INCOMPLETE identity, rc 3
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
FIX3=$HERE/exodia_2660_atk_lp.json
[ -f "$FIX1" ] && [ -f "$FIX2" ] || { echo "falsify ERROR: the two fixtures this script selects are not in $HERE" >&2; exit 2; }

one() {
  local case=$1 dir=/tmp/gate_falsify_$1 rc1 rc2
  rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list.txt"
  # CASE E IS THE ONE CASE THAT MUST STAY CUT: the first fixture is the path that never reaches FILE END, on any
  # attempt. The stub needs the name, because a counter cannot tell "the same path retried" from "the next path".
  local never=""
  [ "$case" = "E" ] && never=$(basename "$FIX1")
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=$case STUB_STATE=$dir/stub_state STUB_NEVER=$never \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/run1.log" 2>&1
  rc1=$?
  # THE STUB COUNTER IS NOT RESET between the two invocations: the resumed run must get the SECOND batch, which is
  # the whole point of running the pair. Resetting it fed batch one to both runs and made a recovered cut look
  # unrecovered (measured 2026-12-16).
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=$case STUB_STATE=$dir/stub_state STUB_NEVER=$never \
    timeout 25 bash "$GATE" "$TREE" --resume --batch 1 --files "$dir/list.txt" > "$dir/run2.log" 2>&1
  rc2=$?
  echo "--- case $case  rc1=$rc1 rc2=$rc2"
  grep -h "GATE RESULT\|GATE:\|NO JUDGED CLAIMS" "$dir/run2.log" | sed 's/^/    /'
  grep -h -A1 "== RED - the list" "$dir/run2.log" | head -2 | sed 's/^/    /'
}
for c in A B C D E; do one "$c"; done

# THE CENSUS ENTRY POINT: no engine, no fixtures, no stub - the gate reads a log written here.
census() {
  local case=$1 dir=/tmp/gate_falsify_census_$1 rc
  rm -rf "$dir"; mkdir -p "$dir"
  case "$case" in
    F) printf "== FILE START path=res://tests/duel_harness/one.json scenarios=1\n== CELL 'one A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/one.json declared=1 executed=1\n== TRAILER pf21_warn=0\n" > "$dir/in.log";;
    G) printf "== FILE START path=res://tests/duel_harness/a.json scenarios=1\n== CELL 'a A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/a.json declared=1 executed=1\n== FILE START path=res://tests/duel_harness/b.json scenarios=1\n== CELL 'b B1' GREEN (x)\n== TRAILER pf21_warn=0\n" > "$dir/in.log";;
    H) printf "== FILE START path=res://tests/duel_harness/one.json scenarios=1\n== CELL 'one A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/one.json declared=1 executed=1\n== TRAILER pf21_warn=0\n" > "$dir/in.log"
       printf "res://tests/duel_harness/other.json\n" > "$dir/sel.txt";;
    K) printf "== FILE START path=res://tests/duel_harness/a.json scenarios=1\n== CELL 'a A1' RED (x)\n== FILE END path=res://tests/duel_harness/a.json declared=1 executed=1\n== FILE START path=res://tests/duel_harness/b.json scenarios=1\n== CELL 'b B1' GREEN (x)\n== TRAILER pf21_warn=0\n" > "$dir/in.log";;
    L) printf "== FILE START path=res://tests/duel_harness/a.json scenarios=1\n== CELL 'a A1' GREEN (x)\n== TRAILER pf21_warn=0\n" > "$dir/in.log";;
  esac
  local extra=""
  [ "$case" = "H" ] && extra="--census-files $dir/sel.txt"
  OUT=$dir/out DATA=$DATA GODOT=/bin/true \
    timeout 25 bash "$GATE" "$TREE" --census-log "$dir/in.log" $extra > "$dir/run.log" 2>&1
  rc=$?
  echo "--- case $case  rc=$rc"
  grep -h "GATE RESULT\|GATE:\|CENSUS-LOG\|unbound" "$dir/run.log" | sed 's/^/    /'
}
for c in F G H K L; do census "$c"; done

# CASE M - EVERY PATH SKIPPED. A skip is not a pass: a run that skipped its whole selection measured nothing, and it
# must say so rather than report a green over a total it no longer counts.
skipall() {
  local dir=/tmp/gate_falsify_skipall rc
  rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=M STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" --skip-first 2 > "$dir/run.log" 2>&1
  rc=$?
  echo "--- case M  rc=$rc"
  grep -h "SKIPPED\|GATE RESULT\|GATE:\|GATE ERROR" "$dir/run.log" | sed 's/^/    /'
}
skipall

# CASE I - THE SKIP/RESUME DEFECT, VERBATIM. Invocation one skips A and finishes B; invocation two resumes a WIDER
# list [A,B,C]. The old gate sliced the remaining paths by the count of past FILE ENDs, so invocation two dropped A
# (never ran) and ran B a second time, and the run read complete. The frozen manifest makes A SKIPPED (named, never
# finished), B finished, and C - which was never in the run - not silently adopted.
skipcase() {
  local dir=/tmp/gate_falsify_skip rc1 rc2
  rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list1.txt"
  printf '%s\n' "$FIX1" "$FIX2" "$FIX3" > "$dir/list2.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=I STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list1.txt" --skip-first 1 > "$dir/run1.log" 2>&1
  rc1=$?
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=I STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --resume --batch 1 --files "$dir/list2.txt" > "$dir/run2.log" 2>&1
  rc2=$?
  echo "--- case I  rc1=$rc1 rc2=$rc2"
  grep -h "SKIPPED\|RESUME\|GATE RESULT\|GATE:" "$dir/run2.log" | sed 's/^/    /'
  echo "    file ends in the whole run: $(grep -c '^== FILE END path=' "$dir/out/run.log") (B once, A never - a second END for B is the old defect)"
  echo "    paths with an END: $(grep '^== FILE END path=' "$dir/out/run.log" | sed 's/.*path=//' | sort -u | tr '\n' ' ')"
}

# CASE J - IDENTITY. The manifest carries tree, driver and pack; a resume against a different pack must stop before
# it runs, with identity named as the reason, instead of reconciling two worlds into one green.
idcase() {
  local dir=/tmp/gate_falsify_identity rc1 rc2
  rm -rf "$dir"; mkdir -p "$dir" "$dir/pack2"; echo 0 > "$dir/stub_state"
  printf 'not the pack the run froze\n' > "$dir/pack2/dummy.bin"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=J STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/run1.log" 2>&1
  rc1=$?
  OUT=$dir/out DATA=$dir/pack2 GODOT=$STUB STUB_CASE=J STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --resume --batch 1 --files "$dir/list.txt" > "$dir/run2.log" 2>&1
  rc2=$?
  echo "--- case J  rc1=$rc1 rc2=$rc2"
  grep -h "GATE RESULT\|GATE:\|frozen:\|now:" "$dir/run2.log" | sed 's/^/    /'
}
skipcase
idcase
