#!/bin/bash
# gate_stub_engine.sh - a synthetic engine for gate_falsify.sh. It prints a canned batch and never runs a duel.
#
# The gate calls it exactly the way it calls Godot (same argv, output appended to run.log), so the gate's own
# parsing, batching and resume logic run unchanged. STUB_CASE picks the script and STUB_STATE counts invocations,
# so batch one and batch two can differ - which is the only way to test what a resume does with what the first
# invocation left behind.
#
# THE PATHS IT PRINTS ARE THE PATHS IT WAS GIVEN. An earlier version printed res://a.json and res://b.json, which
# made the gate's frozen-selection identity check report scope_changed=1 in every case: the check was right and the
# stub was lying about which files it had measured.
n=$(cat "${STUB_STATE:-/tmp/gate_stub_state}" 2>/dev/null || echo 0); n=$((n+1)); echo "$n" > "${STUB_STATE:-/tmp/gate_stub_state}"
args="$*"
sc=$(printf '%s\n' "$args" | tr ' ' '\n' | grep '^--scenarios=' | head -1 | cut -d= -f2-)
IFS=',' read -r -a SEL <<< "$sc"
b1=$(basename "${SEL[0]:-none.json}")
b2=$(basename "${SEL[1]:-${SEL[0]:-none.json}}")
p1="res://tests/duel_harness/$b1"
p2="res://tests/duel_harness/$b2"
sleep 1
case "${STUB_CASE:-X}:$n" in
  A:1) printf "== FILE START path=%s scenarios=1\n== CELL 'A1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n== TRAILER pf21_warn=1\n" "$p1" "$p1";;
  A:2) printf "== FILE START path=%s scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n== TRAILER pf21_warn=0\n" "$p2" "$p2";;
  C:1) printf "== FILE START path=%s scenarios=1\n== CELL 'A1' RED (x)\n== FILE END path=%s declared=1 executed=1\n== TRAILER pf21_warn=0\n" "$p1" "$p1";;
  C:2) printf "== FILE START path=%s scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n== TRAILER pf21_warn=0\n" "$p2" "$p2";;
  D:1) printf "== FILE START path=%s scenarios=1\n== CELL 'A1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n== TRAILER pf21_warn=0\n" "$p1" "$p1"; exit 124;;
  E:1) printf "== FILE START path=%s scenarios=1\n== CELL 'A1' GREEN (x)\n== TRAILER pf21_warn=0\n" "$p1";;
  E:2) printf "== FILE START path=%s scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n== TRAILER pf21_warn=0\n" "$p2" "$p2";;
  B:1) printf "== FILE START path=%s scenarios=1\n== CELL 'A1' GREEN (x)\n== TRAILER pf21_warn=0\n" "$p1";;
  B:2) printf "== FILE START path=%s scenarios=1\n== CELL 'A1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n== FILE START path=%s scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n== TRAILER pf21_warn=0\n" "$p1" "$p1" "$p2" "$p2";;
  *) printf "== FILE START path=%s scenarios=1\n== CELL 'X1' GREEN (x)\n== FILE END path=%s declared=1 executed=1\n" "$p1" "$p1";;
esac
