#!/bin/bash
# Canonical gate set for the shipping line. Usage: gateset2.sh [root] [out]
# Changes over gateset.sh, asked for 2026-12-08 19:47:
#   * a step whose upstream did not complete prints VOID, not an rc, and the final GATES line is VOID
#     (the IMPORT process gets killed at rc=137 when two Godot runs overlap; everything downstream
#     then looks red for a reason that has nothing to do with the tree)
#   * PREFLIGHT means fixture rejects only: it reports rejected=N parsed from the walk, and the
#     default-scenario verdict that the harness runs afterwards is its own REDEYES line
#   * POOL prints the offending rows when it fails, not just rc
#   * one aggregate GATES line names every step that is not green
#   * CARDGATE declares the rows this branch adds: GATE_ADDED=<ids this branch adds> ./gateset.sh ... (required; the gate refuses to guess)  (the flag is
#     the list of added internal_ids, not a threshold, so a branch that adds two rows must say so)
# A GATE RUN PROVES THE TREE, NOT A COMMIT WHOSE FILES ARE NOT IN THE INDEX YET (2026-12-28). The WINDOWS
# step audits `git ls-files`, so a file that is new and still untracked is invisible to it: a gate run on
# that working tree prints the parent's WINDOWS line and reads as ZERO LINES MOVED for a change it cannot
# see. Measured that evening - a document was added, gated while untracked, reported zero lines, landed,
# and the next gate went red with "El repositorio contiene archivos fuera de la politica publica:
# docs/RELEASE-DAY.md". It cost ten minutes and a document. The same hole with a .gd or a .json in it lands
# player code on a gate that could not see it.
# RULE: for a change that ADDS a file, stage it before gating (`git add -A` then run this), or gate after
# committing and amend the message with the line. A "zero lines moved" for a commit whose files were not in
# the index when the gate ran is not evidence of anything.
# NEVER run two of these at once on this box: see the VOID rule above.
# THE LINE THAT MUST BE IN THE COMMIT (parent ruling, 2026-12-25). Anything that touches the corpus or the
# harness carries this set's line in its commit message - every step, INCLUDING the four CI cannot run
# (LAUNCHERCARDGATE, CELLS, RITUALCELLS, PREFLIGHT: they need a game data folder with inventory.json and the
# pack must not be public). A commit without that line is not a landing. The line names each step and its
# result; "GATES GREEN all steps" alone is not it, because CI runs only part of this set and a green there
# says nothing about the rest. Why the rule exists: on 2026-12-25 internal 4011 and 4015 sat on main with
# subtype bits 0 against a declared 'quickplay', PROPGATE said so on the first run of the day, and CI had no
# opinion because it never ran PROPGATE - .github/workflows/gate-set.yml now runs VERSION, BOOT, PROPGATE and
# LAUNCHERGATE on every push, and the four above are still this script's job.
G=/tmp/Godot_v4.7.2-stable_linux.x86_64
ROOT=${1:-/tmp/wfix}
OUT=${2:-/tmp/gates_run}
GAME=$ROOT/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game
# One game-data folder for every step that needs the pack. ONE variable on purpose: if the path is
# wrong, every step that reads it goes red together instead of one gate quietly testing nothing.
DATA=${DATA:-/tmp/data}
# THE BASE IS A PARAMETER, NOT A MACHINE FACT (2026-12-28). It used to be the literal path below, so every rig
# but the one it was written on either ran CARDGATE against nothing or reproduced a 600 s timeout: card_list_gate.py
# runs Godot on the BASE tree, and a base that has never been imported makes that run do the import inside itself
# with no cap. GATE_BASE overrides the path; the base is imported below before the census, exactly as $GAME is.
BASE=${GATE_BASE:-/tmp/wbase/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game}
mkdir -p "$OUT"
cd "$ROOT" || exit 1
RED=()
NOVERDICT=()
# A HARNESS STEP'S EXIT CODE IS A VERDICT OR IT IS NOTHING (parent order 2026-12-31). The harness
# exits 0 (every cell that ran was measured and passed), 1 (a judged claim failed), 4 (NOT
# MEASURED) or 5 (a record-only oddity). Anything else - 3 the process guard refused to start,
# 124 a timeout, 137 an OOM kill - means the step did not run to a verdict. That is not "not red":
# it is this gate NOT KNOWING whether the tree is good, so it is named in its own line and the
# gate exits 2, distinct from the 1 that means a step ran and found something.
harness_rc() { # name rc
  local n="$1" r="$2"
  case "$r" in
    0) ;;
    1|4|5) RED+=("$n") ;;
    *) NOVERDICT+=("$n(rc=$r)"); RED+=("$n") ;;
  esac
}
echo "TIP $(git log --oneline -1)" | tee "$OUT/timings.txt"
python3 "$GAME/tools/version_scheme.py" --selftest > "$OUT/version.log" 2>&1
rc=$?; [ $rc -ne 0 ] && RED+=(VERSION)
echo "VERSION rc=$rc name=$(python3 "$GAME/tools/version_scheme.py" --version 2>/dev/null) tag=$(python3 "$GAME/tools/version_scheme.py" --tag 2>/dev/null)" | tee -a "$OUT/timings.txt"
"$G" --headless --editor --quit --path "$GAME" > "$OUT/import.log" 2>&1
rc=$?
echo "IMPORT rc=$rc" | tee -a "$OUT/timings.txt"
if [ $rc -ne 0 ]; then
  echo "IMPORT NOT COMPLETE: every step below would read as red for a reason unrelated to the tree." | tee -a "$OUT/timings.txt"
  echo "GATES VOID (IMPORT rc=$rc) - the import did not complete, so nothing after it measured this tree; re-run with no other Godot running" | tee -a "$OUT/timings.txt"
  exit 3
fi
python3 "$GAME/tools/android_launcher_gate.py" --godot "$G" --project "$GAME" --keep-log "$OUT/launchergate.log" > "$OUT/launchergate.out" 2>&1
rc=$?; [ $rc -ne 0 ] && RED+=(LAUNCHERGATE)
echo "LAUNCHERGATE rc=$rc $(tail -1 "$OUT/launchergate.out")" | tee -a "$OUT/timings.txt"
xvfb-run -a "$G" --headless --path "$GAME" --script res://tests/prop_gate.gd -- --pack=res://assets/cards/extra_cards.json > "$OUT/propgate.log" 2>&1
rc=$?; [ $rc -ne 0 ] && RED+=(PROPGATE)
echo "PROPGATE rc=$rc $(grep -E 'PROP GATE (FAIL|OK)|gate: rows=' "$OUT/propgate.log" | tr '\n' ' ')" | tee -a "$OUT/timings.txt"
"$G" --headless --path "$GAME" --quit-after 900 > "$OUT/boot.log" 2>&1
rc=$?
boot_script_errors=$(grep -c 'SCRIPT ERROR' "$OUT/boot.log")
boot_parse_errors=$(grep -c 'Parse Error' "$OUT/boot.log")
[ $rc -ne 0 ] && RED+=(BOOT)
# rc is not the signal. A project whose scripts fail to parse still boots headless and exits 0
# (measured 2026-12-09: script_errors=36 parse_errors=4 rc=0 on a tree that would not compile),
# and PROPGATE / check_pool_indices stay green on it because they read data, not code. The counters
# are the gate, and a compile failure stops the run: a cell measured on code that cannot compile
# is not evidence.
if [ "$boot_script_errors" != "0" ] || [ "$boot_parse_errors" != "0" ]; then
  RED+=(BOOT)
  echo "BOOT RED rc=$rc script_errors=$boot_script_errors parse_errors=$boot_parse_errors - the project did not compile, so no step after this measures the tree" | tee -a "$OUT/timings.txt"
  echo "GATES RED ${RED[*]} (stopped at BOOT: compile failed)" | tee -a "$OUT/timings.txt"
  exit 1
fi
echo "BOOT rc=$rc script_errors=$boot_script_errors parse_errors=$boot_parse_errors" | tee -a "$OUT/timings.txt"
# LAUNCHERCARDGATE is a REQUIRED step: the three edition cards on the launcher must open on a click
# with no mouse motion in between, and a real ConfirmationDialog must still make
# Game.has_active_root_dialog() true. It goes red when 48373f41's tooltip-popup skip is removed
# (measured both ways 2026-12-15: with the fix the click opens card 0 and the gate reads false with
# the tooltip up; with game.gd taken from 48373f41^ the click is dropped and current_game stays empty).
# The probe needs a REAL game data folder with inventory.json inside it - see README, "Game data".
if [ ! -d "$DATA" ]; then
  echo "LAUNCHERCARDGATE VOID: $DATA is not a game data folder - set DATA to one holding the pack plus inventory.json (inventory.json alone makes the launcher not open, and the probe then HANGS instead of failing)" | tee -a "$OUT/timings.txt"
  RED+=(LAUNCHERCARDGATE)
else
  DATA="$DATA" GODOT="$G" LOG="$OUT/launchercardgate.log" bash "$GAME/tests/launcher_card_gate_check.sh" > "$OUT/launchercardgate.out" 2>&1
  rc=$?; [ $rc -ne 0 ] && RED+=(LAUNCHERCARDGATE)
  echo "LAUNCHERCARDGATE rc=$rc $(grep -E '^LAUNCHER_GATE ' "$OUT/launchercardgate.out" | tail -1)" | tee -a "$OUT/timings.txt"
  if [ $rc -ne 0 ]; then grep -E '^(FAIL|NOTE)' "$OUT/launchercardgate.out" | sed 's/^/LAUNCHERCARDGATE /' | tee -a "$OUT/timings.txt"; fi
fi
# BOOTDUELREACH is a RATCHET, not a wall: the tree already compiles part of the duel engine at boot
# (95 scripts, 471.5 MB of static memory on 2026-12-14) and a gate that fails on that would be
# allowlisted within a day. It fails only when the set GROWS, and it prints the file and line that
# reaches each new path. Cutting one edge does not fix this - measured: six cuts, four zeroes, and the
# cascade moved into a launcher screen - so the baseline only ever ratchets DOWN via --update.
python3 "$GAME/tools/boot_duel_reach.py" --selftest > "$OUT/bootduelreach.log" 2>&1
selftest_rc=$?
python3 "$GAME/tools/boot_duel_reach.py" >> "$OUT/bootduelreach.log" 2>&1
rc=$?
[ $rc -ne 0 ] && RED+=(BOOTDUELREACH)
[ $selftest_rc -ne 0 ] && RED+=(BOOTDUELREACH)
echo "BOOTDUELREACH rc=$rc selftest=$selftest_rc $(grep -E 'BOOTDUELREACH (OK|FAIL|VOID)' "$OUT/bootduelreach.log" | tail -1)" | tee -a "$OUT/timings.txt"
if [ $rc -ne 0 ]; then grep -E '^  NEW ' "$OUT/bootduelreach.log" | sed 's/^/BOOTDUELREACH /' | tee -a "$OUT/timings.txt"; fi
# BUCKETS: the harness prints a REFUSED count and an UNMEASURED count in its own
# trailer, and neither is a failure event - so a step can exit non-zero with
# failure_events=0 and not_run=0, and the CHUNK line alone cannot explain the exit
# code. These are the two counts the exit code actually depends on. Printed beside
# the CHUNK line below; no exit code, bucket or threshold is changed here.
buckets() {
  local log="$1" r u e
  # The CENSUS line's own fields are the buckets. Read them first: the UNMEASURED
  # trailer is a FLAG list and counts a cell that is already counted in refused,
  # so on a census that has the partition fields the trailer overstates unmeasured
  # and manufactures a gap. Trailers are the fallback for older census lines only.
  r=$(grep -E '^== CENSUS' "$log" | tail -1 | grep -oE ' refused=[0-9]+' | grep -oE '[0-9]+')
  u=$(grep -E '^== CENSUS' "$log" | tail -1 | grep -oE ' unmeasured=[0-9]+' | grep -oE '[0-9]+')
  [ -z "$r" ] && r=$(grep -oE '^== REFUSED cells=[0-9]+' "$log" | tail -1 | grep -oE '[0-9]+$')
  [ -z "$u" ] && u=$(grep -E '^== UNMEASURED' "$log" | tail -1 | grep -oE ': [0-9]+ cell' | grep -oE '[0-9]+')
  e=$(grep -E '^== CHUNK' "$log" | tail -1 | grep -oE 'executed=[0-9]+' | grep -oE '[0-9]+')
  r=${r:-0}; u=${u:-0}
  # Both counts are the harness's own and are NEVER reconciled: when they sum to
  # more than executed, a cell is in both buckets (refused AND its window went
  # unanswered) and that gap is the signal. buckets= prints the raw sum so the gap
  # is visible on the face of the line; no corrected number is computed here.
  echo "refused=$r unmeasured=$u buckets=$((r+u)) executed=${e:-0}"
}
xvfb-run -a -s "-screen 0 1024x768x24" "$G" --path "$GAME" res://tests/duel_harness/duel_harness.tscn -- --data=$DATA --no-patch-update --scenarios=res://tests/duel_harness/hero3628_clause1.json > "$OUT/cells.log" 2>&1
rc=$?; harness_rc CELLS $rc
echo "CELLS rc=$rc $(buckets "$OUT/cells.log") $(grep -E '== CHUNK' "$OUT/cells.log" | tail -1)" | tee -a "$OUT/timings.txt"
# HARD STOP WHEN THE DUEL NEVER CAME UP (26 Dec). The harness says it in plain words in the log when the
# pack it was pointed at is not a game data folder: "the duel engine never came up, so every cell in this run
# is INSTRUMENT and not one of them is a card finding". Without this stop that sentence scrolled past and the
# gate reported a wall of reds that looked like cards - measured 26 Dec on a box whose data root is
# /tmp/data/data while this script's default is /tmp/data: CELLS, RITUALCELLS and COLOSSEUM all read INSTRUMENT.
# The DATA default is left alone on purpose: the root differs between boxes, so a hardcoded path would be wrong
# in one of them. The stop compares nothing and hardcodes nothing - it reads the harness's own sentence.
if grep -q 'the duel engine never came up' "$OUT/cells.log"; then
  echo "GATESTOP: the duel engine never came up with DATA=$DATA - every harness cell in this run is INSTRUMENT, so this gate measures nothing. Point DATA at the folder that holds inventory.json and the engine tables and re-run. No other step was run and nothing here is a card finding." | tee -a "$OUT/timings.txt"
  echo "GATES RED ${RED[*]} ENGINEDOWN"
  exit 3
fi
xvfb-run -a -s "-screen 0 1024x768x24" "$G" --path "$GAME" res://tests/duel_harness/duel_harness.tscn -- --data=$DATA --no-patch-update --scenarios=res://tests/duel_harness/ritual_tribute_choice.json > "$OUT/ritualcells.log" 2>&1
rc=$?; harness_rc RITUALCELLS $rc
echo "RITUALCELLS rc=$rc $(buckets "$OUT/ritualcells.log") $(grep -E '== CHUNK' "$OUT/ritualcells.log" | tail -1)" | tee -a "$OUT/timings.txt"
# COLOSSEUM: Kaiser Colosseum 2930's placement gate - the claim, the count-mutant that proves the gate reads
# the COUNT and not the card's presence, and a no-card control, all in one file. Added 26 Dec: this gate named
# only two harness fixtures and 2930's only measurement anywhere sat outside it. rc=0 means every cell that ran
# was measured and passed (duel_harness exits 0 only for that).
xvfb-run -a -s "-screen 0 1024x768x24" "$G" --path "$GAME" res://tests/duel_harness/duel_harness.tscn -- --data=$DATA --no-patch-update --scenarios=res://tests/duel_harness/zz_2930_colosseum.json > "$OUT/colosseum.log" 2>&1
rc=$?; harness_rc COLOSSEUM $rc
echo "COLOSSEUM rc=$rc $(buckets "$OUT/colosseum.log") $(grep -E '== CHUNK' "$OUT/colosseum.log" | tail -1)" | tee -a "$OUT/timings.txt"
# PREFLIGHT: fixture rejects only. The harness has no walk-only mode (duel_harness.gd:547 walks, then
# refuses rc=2 on a reject and otherwise falls through to running the default scenarios), so the reject
# count is parsed from the walk line and the fall-through run gets its own REDEYES line below.
xvfb-run -a -s "-screen 0 1024x768x24" "$G" --path "$GAME" res://tests/duel_harness/duel_harness.tscn -- --data=$DATA --preflight=res://tests/duel_harness > "$OUT/pf.log" 2>&1
pf_rc=$?
walk=$(grep -E 'PRE-FLIGHT WALK complete' "$OUT/pf.log" | tail -1)
if [ -z "$walk" ]; then
  RED+=(PREFLIGHT); echo "PREFLIGHT VOID (PREFLIGHT rc=$pf_rc) the walk did not reach its end; absence of the walk line means it stopped early, not that the corpus is clean" | tee -a "$OUT/timings.txt"
else
  rejected=$(echo "$walk" | grep -oE 'rejects=[0-9]+' | grep -oE '[0-9]+')
  [ "${rejected:-1}" != "0" ] && RED+=(PREFLIGHT)
  echo "PREFLIGHT rejected=${rejected:-?} $(grep -E 'PRE-FLIGHT VERDICT' "$OUT/pf.log" | tail -1 | cut -d'|' -f1-2)" | tee -a "$OUT/timings.txt"
fi
# REDEYES: the default scenario file the preflight step falls through into. Its own line, own meaning.
rej=$(grep -E 'judged claims failed=[0-9]+' "$OUT/pf.log" | tail -1)
reds=$(grep -cE "== CELL '.*' RED" "$OUT/pf.log")
grns=$(grep -cE "== CELL '.*' GREEN" "$OUT/pf.log")
redeyes_rc=$(grep -oE 'judged claims failed=[0-9]+' "$OUT/pf.log" | tail -1 | grep -oE '[0-9]+')
[ "${redeyes_rc:-0}" != "0" ] && RED+=(REDEYES)
echo "REDEYES red=$reds green=$grns ${rej:-judged claims not reported}" | tee -a "$OUT/timings.txt"
# GATE_ADDED=none IS THE ANSWER FOR A BRANCH THAT ADDS NO ROWS (2026-12-25). It used to refuse an empty value, so a
# harness-only or docs-only branch could never get a green CARDGATE line and the only way through was to pass a
# single space - a workaround for this script's own check, in a line future landings copy. "none" now runs the gate
# with an empty id list, which is the right question for such a branch: the row count must not move.
ADDED_ARG="${GATE_ADDED:-}"
if [ -z "$ADDED_ARG" ]; then
  RED+=(CARDGATE)
  echo "CARDGATE NOT RUN: this gate will not guess. Pass GATE_ADDED=<comma-separated internal_ids this branch adds>, or GATE_ADDED=none when it adds none." | tee -a "$OUT/timings.txt"
  rc=1
else
  [ "$ADDED_ARG" = "none" ] && ADDED_ARG=""
  # IMPORT THE BASE BEFORE READING IT. card_list_gate.py runs Godot twice, once per tree, and the base tree is
  # usually a fresh worktree with no .godot/ of its own: without this line the census pays for a full import inside
  # its own timeout and a slow machine reads as a gate failure. Its own log, so a base import failure is not
  # mistaken for a card-list finding.
  if [ ! -d "$BASE" ]; then
    RED+=(CARDGATE)
    echo "CARDGATE NOT RUN: the base tree $BASE does not exist - set GATE_BASE to the game/ directory of the tree this branch is measured against." | tee -a "$OUT/timings.txt"
    rc=1
  else
  "$G" --headless --editor --quit --path "$BASE" > "$OUT/base_import.log" 2>&1
  brc=$?
  echo "BASEIMPORT rc=$brc path=$BASE" | tee -a "$OUT/timings.txt"
  if [ $brc -ne 0 ]; then
    RED+=(CARDGATE)
    echo "CARDGATE NOT RUN: the base tree did not import (rc=$brc, see $OUT/base_import.log), so the before side would be measured on a half-imported tree." | tee -a "$OUT/timings.txt"
    rc=1
  else
python3 "$GAME/tests/card_list_gate.py" --godot "$G" --data /tmp/data --before "$BASE" --after "$GAME" --added "$ADDED_ARG" > "$OUT/cardgate.log" 2>&1
rc=$?; [ $rc -ne 0 ] && RED+=(CARDGATE)
  fi
  fi
echo "CARDGATE rc=$rc $(grep -E 'GATE (PASS|FAIL)' "$OUT/cardgate.log" | tail -1)" | tee -a "$OUT/timings.txt"
fi
rm -f "$BASE/tests/duel_harness/card_list_gate_census.json" "$GAME/tests/duel_harness/card_list_gate_census.json"
python3 "$GAME/tools/audit_custom_effects_ids.py" > "$OUT/audit.log" 2>&1
rc=$?; [ $rc -ne 0 ] && RED+=(AUDIT)
echo "AUDIT rc=$rc $(grep -E 'routing-loss total|hook-only' "$OUT/audit.log" | tr '\n' ' ')" | tee -a "$OUT/timings.txt"
python3 "$GAME/tests/check_pool_indices.py" > "$OUT/pool.log" 2>&1
rc=$?; [ $rc -ne 0 ] && RED+=(POOL)
echo "POOL rc=$rc $(grep -m1 'check_pool_indices: OK' "$OUT/pool.log")" | tee -a "$OUT/timings.txt"
if [ $rc -ne 0 ]; then grep -E '  FAIL |  WARN ' "$OUT/pool.log" | sed 's/^/POOL /' | tee -a "$OUT/timings.txt"; fi
python3 "$ROOT/Yu-Gi-Oh-Power-of-Chaos-Remake-main/tools/build_windows.py" --audit > "$OUT/windows.log" 2>&1
rc=$?; [ $rc -ne 0 ] && RED+=(WINDOWS)
echo "WINDOWS rc=$rc $(tail -1 "$OUT/windows.log")" | tee -a "$OUT/timings.txt"
if [ ${#NOVERDICT[@]} -ne 0 ]; then
  echo "GATES NO-VERDICT ${NOVERDICT[*]} - a harness step returned an exit code that is not a verdict (0 ran and passed, 1 a claim failed, 4 not measured, 5 a record oddity). This gate does NOT know whether the tree is good: nothing above may be read as 'not red'. Re-run with no other Godot running and with memory to spare." | tee -a "$OUT/timings.txt"
  exit 2
fi
if [ ${#RED[@]} -eq 0 ]; then
  echo "GATES GREEN all steps" | tee -a "$OUT/timings.txt"
else
  echo "GATES RED ${RED[*]}" | tee -a "$OUT/timings.txt"
  exit 1
fi
