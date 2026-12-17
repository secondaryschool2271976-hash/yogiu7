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
  local case=$1 dir=/tmp/gate_falsify_$1.$$ rc1 rc2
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
  local case=$1 dir=/tmp/gate_falsify_census_$1.$$ rc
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
  local dir=/tmp/gate_falsify_skipall.$$ rc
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
  local dir=/tmp/gate_falsify_skip.$$ rc1 rc2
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
  local dir=/tmp/gate_falsify_identity.$$ rc1 rc2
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

# ============================ THE RESIDUAL CASES: SEVEN DEFECTS THE SUITE COULD NOT SEE ============================
# WRITTEN TO FAIL FIRST (parent order 2026-12-16). Each of these names a defect the acceptance review reproduced on the
# shipped gate, so on a tree that still has it the case must go red. A case that passes on a tree with the defect is
# itself the finding: either the defect is not what we think, or the case cannot see it.
#
# THESE ASSERT, UNLIKE A-M. Each case declares an expected exit code and the substrings its log must carry, and a
# mismatch is counted and named at the end with a non-zero exit. The older cases still print and leave the verdict to
# the reader; converting them is separate work, and until it happens this suite is two halves with different
# guarantees - which is said here rather than left for someone to discover.
R_PASS=0; R_FAIL=0; R_NAMES=""
r_assert() { # name expected_rc log needle...
  local name=$1 want=$2 got=$3 log=$4; shift 4
  local why="" n
  if [ "$want" = "!0" ]; then
    [ "$got" != "0" ] || why="rc 0, expected NON-ZERO"
  else
    [ "$want" = "$got" ] || why="rc $got, expected $want"
  fi
  for n in "$@"; do
    grep -qF -- "$n" "$log" || why="$why${why:+; }missing: $n"
  done
  if [ -z "$why" ]; then
    echo "    PASS $name"; R_PASS=$((R_PASS+1))
  else
    echo "    FAIL $name ($why)"; R_FAIL=$((R_FAIL+1)); R_NAMES="$R_NAMES $name"
  fi
}

# R1 SUBSTITUTION: an absolute --files entry whose basename matches a fixture, pointing at a DIFFERENT file. The gate
# normalises it to res://.../<basename> before freezing, so the manifest records a path that was not selected and the
# run measures the tree's file. Identity by exact path cannot see a substitution the gate made itself.
r1() {
  local dir=/tmp/gate_resid_r1.$$ rc
  rm -rf "$dir"; mkdir -p "$dir/other"; echo 0 > "$dir/stub_state"
  { cat "$FIX1"; echo " "; } > "$dir/other/$(basename "$FIX1")"
  printf '%s\n' "$dir/other/$(basename "$FIX1")" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=R1 STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/run.log" 2>&1
  rc=$?
  echo "--- R1 substitution  rc=$rc"
  grep -h "GATE RESULT\|GATE:" "$dir/run.log" | sed 's/^/    /'
  echo "    manifest holds: $(grep -v '^#' "$dir/out/run_manifest.txt" 2>/dev/null | tr '\n' ' ')"
  r_assert "R1 substitution refused or recorded" "!0" "$rc" "$dir/run.log"
}

# R2 WORKING TREE: a fixture edited between the invocations. Identity binds HEAD, not the bytes that were selected, so
# the resume passes and the edited fixture is never re-run.
r2() {
  local dir=/tmp/gate_resid_r2.$$ rc1 rc2 fix
  rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
  fix="$HERE/$(basename "$FIX2")"
  cp "$fix" "$dir/orig.json"
  printf '%s\n' "$FIX2" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=R2 STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/run1.log" 2>&1
  rc1=$?
  printf '\n' >> "$fix"   # the tree's bytes change; HEAD does not
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=R2 STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --resume --batch 1 --files "$dir/list.txt" > "$dir/run2.log" 2>&1
  rc2=$?
  cp "$dir/orig.json" "$fix"   # restored before anything else can read it
  echo "--- R2 working tree  rc1=$rc1 rc2=$rc2  (fixture restored)"
  grep -h "GATE RESULT\|GATE:" "$dir/run2.log" | sed 's/^/    /'
  r_assert "R2 edited fixture refused on resume" "3" "$rc2" "$dir/run2.log" "INCOMPLETE - identity"
}

# R3 MANIFEST MISSING: the manifest deleted, then a resume against a DIFFERENT pack. A missing manifest is identity
# UNKNOWN, not a fresh start, and today it re-freezes to the new pack and goes green over a log from two packs.
r3() {
  local dir=/tmp/gate_resid_r3.$$ rc2
  rm -rf "$dir"; mkdir -p "$dir" "$dir/pack2"; echo 0 > "$dir/stub_state"
  echo "not the pack the run froze" > "$dir/pack2/dummy.bin"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=R3 STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/run1.log" 2>&1
  rm -f "$dir/out/run_manifest.txt"
  OUT=$dir/out DATA=$dir/pack2 GODOT=$STUB STUB_CASE=R3 STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --resume --batch 1 --files "$dir/list.txt" > "$dir/run2.log" 2>&1
  rc2=$?
  echo "--- R3 manifest missing  rc2=$rc2"
  grep -h "GATE RESULT\|GATE:" "$dir/run2.log" | sed 's/^/    /'
  r_assert "R3 missing manifest refused" "3" "$rc2" "$dir/run2.log" "INCOMPLETE - identity"
}

# R4 CENSUS RESUME: the census entry point re-freezes its selection on every invocation, so a resume with a wider log
# adopts a path the run never selected. The two entry points are supposed to share one selection story.
r4() {
  local dir=/tmp/gate_resid_r4.$$ rc1 rc2 before after
  rm -rf "$dir"; mkdir -p "$dir"
  printf "== FILE START path=res://tests/duel_harness/one.json scenarios=1\n== CELL 'one A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/one.json declared=1 executed=1\n== TRAILER pf21_warn=0\n" > "$dir/in1.log"
  printf "== FILE START path=res://tests/duel_harness/one.json scenarios=1\n== CELL 'one A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/one.json declared=1 executed=1\n== FILE START path=res://tests/duel_harness/two.json scenarios=1\n== CELL 'two B1' GREEN (x)\n== FILE END path=res://tests/duel_harness/two.json declared=1 executed=1\n== TRAILER pf21_warn=0\n" > "$dir/in2.log"
  OUT=$dir/out DATA=$DATA GODOT=/bin/true timeout 25 bash "$GATE" "$TREE" --census-log "$dir/in1.log" > "$dir/run1.log" 2>&1
  rc1=$?
  before=$(grep -v '^#' "$dir/out/run_manifest.txt" | tr '\n' ' ')
  OUT=$dir/out DATA=$DATA GODOT=/bin/true timeout 25 bash "$GATE" "$TREE" --resume --census-log "$dir/in2.log" > "$dir/run2.log" 2>&1
  rc2=$?
  after=$(grep -v '^#' "$dir/out/run_manifest.txt" | tr '\n' ' ')
  echo "--- R4 census resume  rc1=$rc1 rc2=$rc2"
  echo "    manifest before: $before"
  echo "    manifest after:  $after"
  grep -h "GATE RESULT\|GATE:" "$dir/run2.log" | sed 's/^/    /'
  r_assert "R4 census resume keeps the frozen selection" "3" "$rc2" "$dir/run2.log" "INCOMPLETE - identity"
}

# R5 PF21 vs CUT: a charge the run DID make, plus one path that never finished. PF21 is charged and printed, and the
# exit belongs to the missing path - the same masking the RED case had before it was fixed.
r5() {
  local dir=/tmp/gate_resid_r5.$$ rc
  rm -rf "$dir"; mkdir -p "$dir"
  printf "== FILE START path=res://tests/duel_harness/a.json scenarios=1\n== CELL 'a A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/a.json declared=1 executed=1\n== TRAILER pf21_warn=1\n== FILE START path=res://tests/duel_harness/b.json scenarios=1\n== CELL 'b B1' GREEN (x)\n" > "$dir/in.log"
  OUT=$dir/out DATA=$DATA GODOT=/bin/true timeout 25 bash "$GATE" "$TREE" --census-log "$dir/in.log" > "$dir/run.log" 2>&1
  rc=$?
  echo "--- R5 pf21 vs cut  rc=$rc"
  grep -h "GATE RESULT\|GATE:\|PF21" "$dir/run.log" | sed 's/^/    /'
  # PARENT RULING 2026-12-16: the case was wrong and the gate was right. PF21 is a charge against the RUN, not a
  # finding about a cell, so it does not win the exit the way a RED does - the run exits 3 for the missing path and
  # pf21 is NAMED on the INCOMPLETE line. The earlier assertion of rc 1 encoded the opposite precedence, and it was
  # changed on the record rather than quietly.
  r_assert "R5 pf21 is named on the INCOMPLETE line, not given the exit" "3" "$rc" "$dir/run.log" "pf21=1" "PF21 charge(s)"
}

# R6 GREEN TOKEN: every green must say so. Restored in 9ffa998a, so this case PASSES today - it is here to keep it so.
r6() {
  local dir=/tmp/gate_resid_r6.$$ rc
  rm -rf "$dir"; mkdir -p "$dir"
  printf "== FILE START path=res://tests/duel_harness/one.json scenarios=1\n== CELL 'one A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/one.json declared=1 executed=1\n== TRAILER pf21_warn=0\n" > "$dir/in.log"
  OUT=$dir/out DATA=$DATA GODOT=/bin/true timeout 25 bash "$GATE" "$TREE" --census-log "$dir/in.log" > "$dir/run.log" 2>&1
  rc=$?
  echo "--- R6 green token  rc=$rc"
  r_assert "R6 a green announces itself" "0" "$rc" "$dir/run.log" "GATE: GREEN"
}

# R7 PARTIAL SKIP: a skip beside a finished path exits 0 with skipped=1. This is BY DESIGN, so the case PINS it - the
# only one of the seven written to hold a behaviour still rather than to catch a defect.
r7() {
  local dir=/tmp/gate_resid_r7.$$ rc
  rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=R7 STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" --skip-first 1 > "$dir/run.log" 2>&1
  rc=$?
  echo "--- R7 partial skip  rc=$rc"
  grep -h "GATE RESULT\|GATE:" "$dir/run.log" | sed 's/^/    /'
  r_assert "R7 partial skip stays green and says skipped=1" "0" "$rc" "$dir/run.log" "skipped=1" "GATE: GREEN"
}

# R8 SKIP-THEN-RESUME, SAME SELECTION (the review lane's case, 2026-12-16): coverage that case I lost when the
# selection's bytes entered the identity. Invocation one skips A and finishes B; invocation two resumes the SAME list.
# A must stay SKIPPED and never run, B must run exactly once, and nothing may be adopted. Measured on the pre-manifest
# gate e6d3ec87 this reports TWO FILE ENDs - B running twice - which is the defect it was written for.
r8() {
  local dir=/tmp/gate_resid_r8.$$ rc1 rc2 ends a_ran a
  rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
  printf '%s\n' "$FIX1" "$FIX2" > "$dir/list.txt"
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=X STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" --skip-first 1 > "$dir/run1.log" 2>&1
  rc1=$?
  OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=X STUB_STATE=$dir/stub_state \
    timeout 25 bash "$GATE" "$TREE" --resume --batch 1 --files "$dir/list.txt" > "$dir/run2.log" 2>&1
  rc2=$?
  a=$(basename "$FIX1")
  ends=$(grep -c '^== FILE END path=' "$dir/out/run.log" 2>/dev/null); ends=${ends:-0}
  a_ran=$(grep -c "path=res://tests/duel_harness/$a" "$dir/out/run.log" 2>/dev/null); a_ran=${a_ran:-0}
  echo "--- R8 skip-then-resume  rc1=$rc1 rc2=$rc2  file_ends=$ends  A_mentions_in_log=$a_ran"
  grep -h 'RESUME\|GATE RESULT\|GATE:' "$dir/run2.log" | sed 's/^/    /'
  r_assert "R8 resume of the same selection is green" "0" "$rc2" "$dir/run2.log" "GATE: GREEN"
  r_assert "R8 nothing pending" "0" "$rc2" "$dir/run2.log" "RESUME 0 path(s) pending"
  r_assert "R8 B finished once, A counted skipped" "0" "$rc2" "$dir/run2.log" "finished=1" "skipped=1"
  if [ "$ends" = "1" ]; then
    echo "    PASS R8 exactly one FILE END"; R_PASS=$((R_PASS+1))
  else
    echo "    FAIL R8 exactly one FILE END (got $ends - B ran twice or A ran)"; R_FAIL=$((R_FAIL+1)); R_NAMES="$R_NAMES R8-one-FILE-END"
  fi
  if [ "$a_ran" = "0" ]; then
    echo "    PASS R8 A never ran"; R_PASS=$((R_PASS+1))
  else
    echo "    FAIL R8 A never ran (found $a_ran line(s) naming A)"; R_FAIL=$((R_FAIL+1)); R_NAMES="$R_NAMES R8-A-never-ran"
  fi
}


# R9 THE CELL ROSTER (parent order 2026-12-17). A path is FINISHED when its FILE END appears, and that says the file
# ended - not that every cell it declares produced a verdict. Until the roster landed, a fixture could declare three
# cells, run two, and finish GREEN; the suite was green through all of it, because nothing here ever fed the gate a log
# that was complete by its own numbers and wrong about its cells.
#
# EACH SUB-CASE IS RUN TWICE, ON TWO GATES: the pre-roster blob b0b4a44a (taken out of git by its object id, so the
# "before" can never rot) must be rc 0 GREEN on the same log - that IS the defect - and the gate in the tree must be
# rc 3 with the cell named. Without that pair this would be a regression test that could pass for the wrong reason.
#
# EMPTY IS NOT HERE, and it is not an oversight: charging a fixture that declares no cell needs a fixture with
# "scenarios": [] living inside tests/duel_harness/, and the static pass globs that directory, so a tracked empty
# fixture would make every full corpus run exit 2 on ROSTER-EMPTY. Expressing it means either a permanent exception in
# the static pass or a file created and removed around the case - both are changes to the gate or to the tree's
# contents to make a test convenient, and neither is worth it for a charge the code already makes at corpus_gate.sh:922.
roster_cases() {
  local c dir rc rc_pre pre_gate
  pre_gate=/tmp/gate_pre_roster.sh.$$
  pre_stub=/tmp/gate_stub_pre_roster.sh.$$
  if git -C "$TREE" cat-file -e b0b4a44a64383c2cc3e39e1f26f9159187a7d23b 2>/dev/null; then
    git -C "$TREE" show b0b4a44a64383c2cc3e39e1f26f9159187a7d23b > "$pre_gate" || pre_gate=""
    git -C "$TREE" show 5d32057429cee4b9fe6a4da4895530a47bc4da9a > "$pre_stub" || pre_stub=""
    [ -n "$pre_stub" ] && chmod +x "$pre_stub"
  else
    pre_gate=""
  fi
  for c in MISS EXTRA COUNT; do
    dir=/tmp/gate_roster_$c.$$
    rm -rf "$dir"; mkdir -p "$dir"; echo 0 > "$dir/stub_state"
    printf '%s\n' "$FIX3" > "$dir/list.txt"
    OUT=$dir/out DATA=$DATA GODOT=$STUB STUB_CASE=$c STUB_STATE=$dir/stub_state \
      timeout 25 bash "$GATE" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/run.log" 2>&1
    rc=$?
    echo "--- R9 roster $c  rc=$rc   after: gate=tree stub=fixture-named(186b730)"
    grep -h 'GATE RESULT\|GATE:\|MISSING \|EXTRA \|COUNT ' "$dir/run.log" | sed 's/^/    /'
    case $c in
      MISS)  r_assert "R9 a path that ended without measuring a declared cell is INCOMPLETE" "3" "$rc" "$dir/run.log" "GATE: INCOMPLETE - roster" "MISSING";;
      EXTRA) r_assert "R9 a verdict for a cell the fixture does not declare is an identity failure" "3" "$rc" "$dir/run.log" "not a cell of the frozen fixture" "EXTRA";;
      COUNT) r_assert "R9 declared != executed is INCOMPLETE" "3" "$rc" "$dir/run.log" "did not run the cells they declare" "COUNT";;
    esac
    if [ -n "$pre_gate" ] && [ -n "$pre_stub" ]; then
      # THE BEFORE ARM IS THE OLD GATE WITH THE OLD STUB, deliberately: the pre-roster gate does not look at cell
      # names at all, so it comes out GREEN for the plain reason that nothing checks them - and the original stub,
      # which prints canned names, is what that gate had in front of it in that world. Pairing the old gate with the
      # new fixture-named stub would make the before arm a run the old gate never actually saw.
      rm -rf "$dir/pre"; mkdir -p "$dir/pre"; echo 0 > "$dir/pre/stub_state"
      echo "    before: gate=pre-roster(b0b4a44a) stub=original(5d32057) case=$c"
      OUT=$dir/pre/out DATA=$DATA GODOT=$pre_stub STUB_CASE=$c STUB_STATE=$dir/pre/stub_state \
        timeout 25 bash "$pre_gate" "$TREE" --batch 1 --files "$dir/list.txt" > "$dir/pre/run.log" 2>&1
      rc_pre=$?
      echo "    before: rc=$rc_pre"
      r_assert "R9 the same walk is GREEN before the roster ($c)" "0" "$rc_pre" "$dir/pre/run.log" "GATE: GREEN"
    else
      echo "    SKIP R9 pre-roster arm for $c: b0b4a44a or 5d32057 is not in this clone, so the pair cannot be shown"
    fi
  done
}

# R9 THE PROJECT'S OWN BYTES (residual R10, parent order 2026-12-17). The identity named HEAD, the driver, the pack
# and the selection, so the engine a cell actually executes was covered only by HEAD - and HEAD does not move when a
# file is edited in the working tree. Measured on 580d8b7f before the fix: one uncommitted line in
# game/duel/core/custom_effects_monsters_1.gd, resume, identity_changed=0, 0 paths pending, GREEN. The case runs on a
# COPY of the tree so the edit cannot touch the checkout, and it carries its own control: the same pair with no edit
# must be GREEN, or the refusal proves nothing about the edit.
r9() {
  local dir=/tmp/gate_resid_r9.$$ rc0 rc1 rc2
  rm -rf "$dir"; mkdir -p "$dir/tree" "$dir/pack"; echo 0 > "$dir/stub_state"
  printf 'carddata\n' > "$dir/pack/cards.tsv"
  cp -a "$TREE/Yu-Gi-Oh-Power-of-Chaos-Remake-main" "$dir/tree/" 2>/dev/null || { echo "--- R9 SKIP: could not copy the tree"; return; }
  # RES:// NAMES, NOT ABSOLUTE PATHS: R1 refuses an absolute entry that is another tree's copy of the fixture, and
  # this case runs a COPY of the tree on purpose.
  printf 'res://tests/duel_harness/%s\nres://tests/duel_harness/%s\n' "$(basename "$FIX1")" "$(basename "$FIX2")" > "$dir/list.txt"
  OUT=$dir/out DATA=$dir/pack GODOT=$STUB STUB_CASE=R9 STUB_STATE=$dir/stub_state \
    timeout 60 bash "$GATE" "$dir/tree" --batch 1 --files "$dir/list.txt" > "$dir/run1.log" 2>&1
  rc0=$?
  OUT=$dir/out DATA=$dir/pack GODOT=$STUB STUB_CASE=R9 STUB_STATE=$dir/stub_state \
    timeout 60 bash "$GATE" "$dir/tree" --resume --batch 1 --files "$dir/list.txt" > "$dir/run2.log" 2>&1
  rc1=$?
  # THE EDIT IS UNCOMMITTED AND ONE CHARACTER LONG, the shape that passed the old identity.
  printf '\n' >> "$dir/tree/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/duel/core/custom_effects_monsters_1.gd"
  OUT=$dir/out DATA=$dir/pack GODOT=$STUB STUB_CASE=R9 STUB_STATE=$dir/stub_state \
    timeout 60 bash "$GATE" "$dir/tree" --resume --batch 1 --files "$dir/list.txt" > "$dir/run3.log" 2>&1
  rc2=$?
  echo "--- R9 project bytes  rc_fresh=$rc0 rc_resume=$rc1 rc_after_edit=$rc2"
  grep -h "GATE RESULT\|GATE:\|changed:\|edited:" "$dir/run3.log" | sed 's/^/    /'
  r_assert "R9 the same run resumed with no edit is GREEN (the control)" "0" "$rc1" "$dir/run2.log" "GATE: GREEN"
  r_assert "R9 an uncommitted engine edit between invocations refuses the resume" "3" "$rc2" "$dir/run3.log" "INCOMPLETE - identity" "duel/core/custom_effects_monsters_1.gd"
}

# R10 THE CENSUS RESUME'S OWN CONTROL. R4 asserts that a census resume with a WIDER log refuses, and that assertion
# passed while the entry point refused EVERY census resume: the selection component was added to IDENT after the
# check, so the frozen line always carried one field more than the line it was compared against (measured on
# 580d8b7f: nothing edited, identity_changed=1). A rule that always fires is not a rule that works, so the same log
# resumed with nothing changed must come out GREEN.
r10() {
  local dir=/tmp/gate_resid_r10.$$ rc1 rc2
  rm -rf "$dir"; mkdir -p "$dir"
  printf "== FILE START path=res://tests/duel_harness/one.json scenarios=1\n== CELL 'one A1' GREEN (x)\n== FILE END path=res://tests/duel_harness/one.json declared=1 executed=1\n== TRAILER pf21_warn=0\n" > "$dir/in.log"
  OUT=$dir/out DATA=$DATA GODOT=/bin/true timeout 25 bash "$GATE" "$TREE" --census-log "$dir/in.log" > "$dir/run1.log" 2>&1
  rc1=$?
  OUT=$dir/out DATA=$DATA GODOT=/bin/true timeout 25 bash "$GATE" "$TREE" --resume --census-log "$dir/in.log" > "$dir/run2.log" 2>&1
  rc2=$?
  echo "--- R10 census resume control  rc1=$rc1 rc2=$rc2"
  grep -h "GATE RESULT\|GATE:\|CENSUS-RESUME" "$dir/run2.log" | sed 's/^/    /'
  r_assert "R10 a census resume with nothing changed is GREEN, so R4's refusal means the change and not the entry point" "0" "$rc2" "$dir/run2.log" "GATE: GREEN" "CENSUS-RESUME"
}

r1; r2; r3; r4; r5; r6; r7; r8; roster_cases; r9; r10
echo
echo "== RESIDUAL CASES: $R_PASS passed, $R_FAIL failed${R_NAMES:+ - failing:$R_NAMES}"
[ "$R_FAIL" = "0" ] || exit 1
