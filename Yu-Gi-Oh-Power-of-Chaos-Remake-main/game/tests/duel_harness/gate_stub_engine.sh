#!/bin/bash
# gate_stub_engine.sh - a synthetic engine for gate_falsify.sh. It prints a canned batch and never runs a duel.
#
# The gate calls it exactly the way it calls Godot (same argv, output appended to run.log), so the gate's own
# parsing, batching and resume logic run unchanged. STUB_CASE picks the script and STUB_STATE counts, per path,
# how many times that path has been handed to the engine - which is the only thing that can tell a first attempt
# from a retry once the gate resumes by exact identity rather than by an offset.
#
# IT PRINTS THE PATH IT WAS GIVEN, AND A FILE END ONLY FOR A PATH IT ACTUALLY RAN. An earlier version printed a
# second scenario's FILE END while being handed the first, and after resume became exact-identity that lie was
# enough to turn case E (one path still cut) into a GREEN: the log carried an END for a path no batch had run.
# A stub that reports work it did not do measures nothing, which is the defect this whole gate exists to catch.
n_state=${STUB_STATE:-/tmp/gate_stub_state}
args="$*"
sc=$(printf '%s\n' "$args" | tr ' ' '\n' | grep '^--scenarios=' | head -1 | cut -d= -f2-)
IFS=',' read -r -a SEL <<< "$sc"
b1=$(basename "${SEL[0]:-none.json}")
p1="res://tests/duel_harness/$b1"
# per-path attempt count: "name count" lines
prev=$(grep -F "$b1 " "$n_state" 2>/dev/null | tail -1 | awk '{print $2}')
prev=${prev:-0}
try=$((prev+1))
grep -v -F "$b1 " "$n_state" > "$n_state.tmp" 2>/dev/null || : > "$n_state.tmp"
echo "$b1 $try" >> "$n_state.tmp"
mv "$n_state.tmp" "$n_state"
sleep 1
cell_line() { printf "== CELL '%s' %s (x)\n" "$1" "$2"; }
start_end() { printf "== FILE START path=%s scenarios=1\n" "$p1"; cell_line "$1" "$2"; printf "== FILE END path=%s declared=1 executed=1\n" "$p1"; }
start_only() { printf "== FILE START path=%s scenarios=1\n" "$p1"; cell_line "$1" "$2"; }
case "${STUB_CASE:-X}" in
  A) start_end A1 GREEN; if [ "$try" = "1" ]; then printf "== TRAILER pf21_warn=1\n"; else printf "== TRAILER pf21_warn=0\n"; fi;;
  B) if [ "$try" = "1" ]; then start_only A1 GREEN; printf "== TRAILER pf21_warn=0\n"; else start_end A1 GREEN; printf "== TRAILER pf21_warn=0\n"; fi;;
  C) if [ "$try" = "1" ]; then start_end A1 RED; else start_end A1 GREEN; fi; printf "== TRAILER pf21_warn=0\n";;
  D) start_end A1 GREEN; printf "== TRAILER pf21_warn=0\n"; [ "$try" = "1" ] && exit 124;;
  E) if [ -n "${STUB_NEVER:-}" ] && [ "$b1" = "$STUB_NEVER" ]; then start_only A1 GREEN; else start_end B1 GREEN; fi; printf "== TRAILER pf21_warn=0\n";;
  *) start_end X1 GREEN;;
esac
