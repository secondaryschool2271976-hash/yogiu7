#!/bin/bash
# Run a slice of a file list through run_scenarios.sh, foreground and resumable, and report
# completed / excluded / not-run as three separate numbers.
#
# WHY THIS IS IN THE TREE (2026-12-20). The 194-file at-risk sweep that produced "zero differing
# failed= counts" was driven by a script living in /tmp, so the number that licenses a ship
# statement had no file in the repository to audit. A report is not a runner.
#
# THE ATTEMPT RULE, which is the whole reason this is not a three-line loop: an ATTEMPT is counted
# only for a file the run actually STARTED, proved by a line prefixed with that file's own name
# appearing in this chunk's slice of the log. A file the chunk timeout cut off before it ran is
# NOT an attempt, and a file that hangs is excluded BY NAME after two attempts rather than
# silently disappearing into a timeout. Measured 2026-12-20: a shared attempts file and an
# attempt counted for a file that never started made the patch look like it hung nine files.
#
# THE TIMEOUT IS AT BATCH LEVEL. One file alone takes about 24 s and completes; a batch of four
# can hit CHUNK_SECS with two of them not started. Those are NOT-RUN, which is a failure of the
# run and must never be reported as a passing or a failing cell.
#
# Env:
#   TREE     tree to run in            (required: the directory holding the game checkout)
#   LOG      log to append to          (required; also names the state files)
#   LIST     file with one fixture per line (required)
#   N        files per chunk           (default 1: the safe pace, one file per call)
#   OUT      state dir                 (default: the log's directory)
#   GODOT    Godot 4.7.2 binary        (default /tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64)
#   DATA     data pack root            (default /tmp/data/data)
#   PER_RUN  per-file timeout, seconds (default 60)
#   CHUNK    whole-chunk timeout, s    (default 100)
set -u
TREE=${TREE:?set TREE to the tree to run in}
LOG=${LOG:?set LOG to the log file}
LIST=${LIST:?set LIST to the file list}
N=${N:-1}
OUT=${OUT:-$(dirname "$LOG")}
GODOT=${GODOT:-/tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64}
DATA=${DATA:-/tmp/data/data}
PER_RUN=${PER_RUN:-60}
CHUNK=${CHUNK:-100}

TAG=$(basename "$LOG" .log)
ATT="$OUT/${TAG}_attempts.txt"
EXC="$OUT/${TAG}_excluded.txt"
DON="$OUT/${TAG}_done.txt"
BAT="$OUT/${TAG}_batch.txt"
D="$TREE/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness"
cd "$D" || { echo "!! no harness dir at $D"; exit 2; }
touch "$LOG" "$ATT" "$EXC"

# completed = files with their own EXIT line in the log, ever. Not "cells that passed".
grep -o '^[^:]*\.json: == EXIT' "$LOG" | sed 's/: == EXIT$//' | sort -u > "$DON"
# THE EXCLUDED LIST CARRIES A REASON AFTER THE NAME, so it must be cut down to names before it is used
# as an exact-match filter. Measured 2026-12-20 by running it: filtering the raw file left
# "chick.json # KNOWN HANGER: ..." matching nothing, so no exclusion ever applied, an excluded file was
# re-attempted every chunk, and three consecutive chunks completed zero files while the list grew by a
# line each time. The reason stays in the file for a reader; only the name is used for the filter.
EXN="$OUT/${TAG}_excluded_names.txt"
cut -d' ' -f1 "$EXC" | grep -v '^$' | sort -u > "$EXN"
grep -vxF -f "$DON" "$LIST" | grep -vxF -f "$EXN" | head -n "$N" > "$BAT"
if [ ! -s "$BAT" ]; then
  total=$(grep -c . "$LIST"); done_n=$(wc -l < "$DON"); exc_n=$(grep -c . "$EXC" 2>/dev/null || true); exc_n=${exc_n:-0}
  echo "NOTHING LEFT completed=$done_n excluded=$exc_n not_run=$((total - done_n - exc_n)) of $total"
  exit 0
fi

before=$(wc -l < "$LOG")
GODOT="$GODOT" DATA="$DATA" TIMEOUT="$PER_RUN" timeout "$CHUNK" ./run_scenarios.sh $(cat "$BAT") >> "$LOG" 2>&1
rc=$?

# an attempt is a file whose own name appears in THIS chunk's slice - nothing else counts
for f in $(cat "$BAT"); do
  if tail -n +$((before + 1)) "$LOG" | grep -q "^$f: "; then echo "$f" >> "$ATT"; fi
done
grep -o '^[^:]*\.json: == EXIT' "$LOG" | sed 's/: == EXIT$//' | sort -u > "$DON"
for f in $(cat "$BAT"); do
  if ! grep -qxF "$f" "$DON" && [ "$(grep -cxF "$f" "$ATT")" -ge 2 ]; then
    echo "$f # timed out twice at ${PER_RUN}s, not measured" >> "$EXC"
    echo "EXCLUDED: $f"
  fi
done

total=$(grep -c . "$LIST"); done_n=$(wc -l < "$DON"); exc_n=$(grep -c . "$EXC" 2>/dev/null || true); exc_n=${exc_n:-0}
echo "chunk rc=$rc wall_budget=${CHUNK}s completed=$done_n excluded=$exc_n not_run=$((total - done_n - exc_n)) of $total"
