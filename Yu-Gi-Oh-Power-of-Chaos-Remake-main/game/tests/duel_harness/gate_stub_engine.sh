#!/bin/bash
# gate_stub_engine.sh - a synthetic engine for gate_falsify.sh. It prints a canned batch and never runs a duel.
#
# The gate calls it exactly the way it calls Godot (same argv, output appended to run.log), so the gate's own
# parsing, batching and resume logic run unchanged. STUB_CASE picks the script, STUB_STATE counts invocations so
# batch one and batch two can differ - which is the only way to test what a resume does with what the first
# invocation left behind.
n=$(cat "${STUB_STATE:-/tmp/gate_stub_state}" 2>/dev/null || echo 0); n=$((n+1)); echo "$n" > "${STUB_STATE:-/tmp/gate_stub_state}"
sleep 1
case "${STUB_CASE:-X}:$n" in
  A:1) printf "== FILE START path=res://a.json scenarios=1\n== CELL 'A1' GREEN (x)\n== FILE END path=res://a.json declared=1 executed=1\n== TRAILER pf21_warn=1\n";;
  A:2) printf "== FILE START path=res://b.json scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=res://b.json declared=1 executed=1\n== TRAILER pf21_warn=0\n";;
  C:1) printf "== FILE START path=res://a.json scenarios=1\n== CELL 'A1' RED (x)\n== FILE END path=res://a.json declared=1 executed=1\n== TRAILER pf21_warn=0\n";;
  C:2) printf "== FILE START path=res://b.json scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=res://b.json declared=1 executed=1\n== TRAILER pf21_warn=0\n";;
  D:1) printf "== FILE START path=res://a.json scenarios=1\n== CELL 'A1' GREEN (x)\n== FILE END path=res://a.json declared=1 executed=1\n== TRAILER pf21_warn=0\n"; exit 124;;
  E:1) printf "== FILE START path=res://a.json scenarios=1\n== CELL 'A1' GREEN (x)\n== TRAILER pf21_warn=0\n";;
  E:2) printf "== FILE START path=res://b.json scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=res://b.json declared=1 executed=1\n== TRAILER pf21_warn=0\n";;
  B:1) printf "== FILE START path=res://a.json scenarios=1\n== CELL 'A1' GREEN (x)\n== TRAILER pf21_warn=0\n";;
  B:2) printf "== FILE START path=res://a.json scenarios=1\n== CELL 'A1' GREEN (x)\n== FILE END path=res://a.json declared=1 executed=1\n== FILE START path=res://b.json scenarios=1\n== CELL 'B1' GREEN (x)\n== FILE END path=res://b.json declared=1 executed=1\n== TRAILER pf21_warn=0\n";;
  *) printf "== FILE START path=res://x.json scenarios=1\n== CELL 'X1' GREEN (x)\n== FILE END path=res://x.json declared=1 executed=1\n";;
esac
