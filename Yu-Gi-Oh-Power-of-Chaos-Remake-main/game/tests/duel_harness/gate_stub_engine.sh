#!/bin/bash
# gate_stub_engine.sh - a synthetic engine for gate_falsify.sh. It prints a canned batch and never runs a duel.
#
# THE CELL NAMES ARE THE FIXTURE'S OWN (2026-12-17): the gate now reconciles a path's cells against the roster the
# fixture declares, so a stub that invents a name (X1) reports a cell that is not a cell of the file it ran, and every
# green case goes red on an identity mismatch that says nothing about the gate. The names are read from the fixture the
# gate handed this batch, and declared/executed are that file's own count, so the stub reports what it ran.
n_state=${STUB_STATE:-/tmp/gate_stub_state}
args="$*"
sc=$(printf '%s\n' "$args" | tr ' ' '\n' | grep '^--scenarios=' | head -1 | cut -d= -f2-)
IFS=',' read -r -a SEL <<< "$sc"
b1=$(basename "${SEL[0]:-none.json}")
p1="res://tests/duel_harness/$b1"
game=$(printf '%s\n' "$args" | sed -n 's/.*--path \([^ ]*\).*/\1/p')
HD="$game/tests/duel_harness"
mapfile -t NAMES < <(python3 - "$HD/$b1" <<'PY'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    print("STUB CELL"); raise SystemExit
for sc in d.get("scenarios", []):
    print(str(sc.get("name", "")))
PY
)
[ "${#NAMES[@]}" -gt 0 ] || NAMES=("STUB CELL")
prev=$(grep -F "$b1 " "$n_state" 2>/dev/null | tail -1 | awk '{print $2}')
prev=${prev:-0}
try=$((prev+1))
grep -v -F "$b1 " "$n_state" > "$n_state.tmp" 2>/dev/null || : > "$n_state.tmp"
echo "$b1 $try" >> "$n_state.tmp"
mv "$n_state.tmp" "$n_state"
sleep 1
start_end() { printf "== FILE START path=%s scenarios=%d\n" "$p1" "${#NAMES[@]}"; for nm in "${NAMES[@]}"; do printf "== CELL '%s' %s (x)\n" "$nm" "$1"; done; printf "== FILE END path=%s declared=%d executed=%d\n" "$p1" "${#NAMES[@]}" "${#NAMES[@]}"; }
start_only() { printf "== FILE START path=%s scenarios=%d\n" "$p1" "${#NAMES[@]}"; for nm in "${NAMES[@]}"; do printf "== CELL '%s' %s (x)\n" "$nm" "$1"; done; }
case "${STUB_CASE:-X}" in
  A) start_end GREEN; if [ "$try" = "1" ]; then printf "== TRAILER pf21_warn=1\n"; else printf "== TRAILER pf21_warn=0\n"; fi;;
  B) if [ "$try" = "1" ]; then start_only GREEN; printf "== TRAILER pf21_warn=0\n"; else start_end GREEN; printf "== TRAILER pf21_warn=0\n"; fi;;
  C) if [ "$try" = "1" ]; then start_end RED; else start_end GREEN; fi; printf "== TRAILER pf21_warn=0\n";;
  D) start_end GREEN; printf "== TRAILER pf21_warn=0\n"; [ "$try" = "1" ] && exit 124;;
  E) if [ -n "${STUB_NEVER:-}" ] && [ "$b1" = "$STUB_NEVER" ]; then start_only GREEN; else start_end GREEN; fi; printf "== TRAILER pf21_warn=0\n";;
  # THE ROSTER CASES (2026-12-17): a path that ENDED is not a path that measured the cells it declares. Each of these
  # prints a FILE END whose own numbers say the file is done, and lies about the cells in exactly one way, so the gate's
  # roster check is the only thing that can catch it. The names are still the fixture's own - the lie is in how many of
  # them appear, or in one that does not belong, never in inventing a whole vocabulary.
  MISS)  printf "== FILE START path=%s scenarios=%d\n" "$p1" "${#NAMES[@]}"
         n_miss=0
         for nm in "${NAMES[@]}"; do
           n_miss=$((n_miss+1))
           [ "$n_miss" = "${#NAMES[@]}" ] && continue
           printf "== CELL '%s' GREEN (x)\n" "$nm"
         done
         printf "== FILE END path=%s declared=%d executed=%d\n" "$p1" "${#NAMES[@]}" "${#NAMES[@]}"
         printf "== TRAILER pf21_warn=0\n";;
  EXTRA) printf "== FILE START path=%s scenarios=%d\n" "$p1" "${#NAMES[@]}"
         for nm in "${NAMES[@]}"; do printf "== CELL '%s' GREEN (x)\n" "$nm"; done
         printf "== CELL 'a cell this fixture never declared' GREEN (x)\n"
         printf "== FILE END path=%s declared=%d executed=%d\n" "$p1" "$(( ${#NAMES[@]} + 1 ))" "$(( ${#NAMES[@]} + 1 ))"
         printf "== TRAILER pf21_warn=0\n";;
  COUNT) printf "== FILE START path=%s declared=%d\n" "$p1" "${#NAMES[@]}"
         for nm in "${NAMES[@]}"; do printf "== CELL '%s' GREEN (x)\n" "$nm"; done
         printf "== FILE END path=%s declared=%d executed=%d\n" "$p1" "$(( ${#NAMES[@]} + 1 ))" "${#NAMES[@]}"
         printf "== TRAILER pf21_warn=0\n";;
  *) start_end GREEN;;
esac
