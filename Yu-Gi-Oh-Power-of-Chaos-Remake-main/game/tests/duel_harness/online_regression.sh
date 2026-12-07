#!/bin/bash
# Online (Core engine, two headless clients, LOCAL relay) regression suite. One command, from the folder that holds game/:
#   GODOT=/path/to/godot DATA=/path/to/data bash game/tests/duel_harness/online_regression.sh [case-name ...]
# Prints PASS/FAIL per case with the values read from both clients' logs, exits 1 if any case fails. ~60 s per case.
# Logs: /tmp/online-reg-<case>-{host,guest}.log. Never uses the public relay (run_online_pair.sh starts ../relay-server locally).
# What it drives: the packet driver on the Core engine (Yugi/Kaiba path). It does NOT cover Joey, the offline UI, the Test screen or
# the UI tribute-selection path (summons call f57c800 directly, the engine's own step machine finishes them).
G=${GODOT:-/tmp/rig/Godot_v4.7.2-stable_linux.x86_64}; D=${DATA:-/tmp/rig/data}
HERE=$(dirname "$0"); FAILS=0
# lastlp <case> <role>: "<lp_me> <lp_rival>" from the last LP line;  fld <case> <role>: the last field=[...] text.
lastlp() { grep "LP f=" /tmp/online-reg-$1-$2.log | tail -1 | sed -E 's/.*lp_me=([0-9]+) lp_rival=([0-9]+).*/\1 \2/'; }
fld() { grep "LP f=" /tmp/online-reg-$1-$2.log | tail -1 | sed -E 's/.*field=//'; }
prompts() { grep -c "DEF PROMPT" /tmp/online-reg-$1-$2.log; }
# expect <case> <what> <got> <want>
expect() { if [ "$3" == "$4" ]; then echo "    ok   $2: $3"; else echo "    FAIL $2: got '$3' want '$4'"; CASE_FAIL=1; fi; }
has() { if [[ "$3" == *"$4"* ]]; then echo "    ok   $2 contains $4"; else echo "    FAIL $2: '$3' lacks '$4'"; CASE_FAIL=1; fi; }
hasnt() { if [[ "$3" != *"$4"* ]]; then echo "    ok   $2 has no $4"; else echo "    FAIL $2: '$3' has '$4'"; CASE_FAIL=1; fi; }
run() { local c=$1; shift; echo "== $c"; CASE_FAIL=0
  bash $HERE/run_online_pair.sh $G $D reg-$c ${FRAMES:-750} --scenario=attack --attack_turn=2 --ha_turn=2 --ha_frames=120 "$@" > /tmp/online-reg-$c-run.log 2>&1
  # Harness verdict: both clients' own XSTATE (host == guest) plus trailers. A missing line fails. Extra key=value args = shared-state expectations.
  python3 $HERE/compare_pair.py /tmp/online-reg-$c-host.log /tmp/online-reg-$c-guest.log $PAIR_EXPECT > /tmp/online-reg-$c-pair.log 2>&1 || { CASE_FAIL=1; sed "s/^/    /" /tmp/online-reg-$c-pair.log | grep -v "^    PAIR" ; }
  grep "^PAIR" /tmp/online-reg-$c-pair.log | cut -c1-400 | sed "s/^/    /"; }
done_case() { if [ $CASE_FAIL == 0 ]; then echo "  PASS $1"; else echo "  FAIL $1"; FAILS=$((FAILS+1)); fi; }
sel() { [ ${#SELECT[@]} == 0 ] && return 0; for s in "${SELECT[@]}"; do [ "$s" == "$1" ] && return 0; done; return 1; }
SELECT=("$@")
SUM="--hand_card=2511 --hand_ids=2511 --tributes=128 --atk_zone=1"   # real tribute summon of Armed Dragon LV5 (2400 ATK), then it attacks
NSUM="--hand_card=2705 --hand_ids=2705 --tributes=0 --atk_zone=1"    # false control: plain Normal Summon of a 900 ATK monster, then it attacks

# --- 1. Blast Held by a Tribute (3073), B holds it set. A = guest attacker, B = host defender.
if sel blast_yes; then run blast_yes --atk_card=2557 --rival_st=3073 --answer_host=1 $SUM
  expect x "A lp (me rival)" "$(lastlp blast_yes guest)" "7000 8000"   # attacker takes 1000
  expect x "B lp (me rival)" "$(lastlp blast_yes host)" "8000 7000"
  expect x "B prompts" "$(prompts blast_yes host)" "1"
  expect x "A field (attacker destroyed)" "$(fld blast_yes guest)" "[]"; done_case blast_yes; fi
if sel blast_decline; then run blast_decline --atk_card=2557 --rival_st=3073 --answer_host=0 $SUM
  expect x "A lp" "$(lastlp blast_decline guest)" "8000 5600"          # 2400 goes through
  expect x "B lp" "$(lastlp blast_decline host)" "5600 8000"
  expect x "B prompts" "$(prompts blast_decline host)" "1"
  has x "A field" "$(fld blast_decline guest)" "2511@2400[TRIB]"
  has x "B field (flag replicated)" "$(fld blast_decline host)" "[TRIB]"
  has x "B keeps 3073 set" "$(fld blast_decline host)" "3073(fd)"; done_case blast_decline; fi
if sel blast_control; then run blast_control --atk_card=2557 --rival_st=3073 --answer_host=1 $NSUM
  expect x "A lp" "$(lastlp blast_control guest)" "8000 7100"          # 900, no window
  expect x "B lp" "$(lastlp blast_control host)" "7100 8000"
  expect x "B prompts (false control)" "$(prompts blast_control host)" "0"
  hasnt x "B field" "$(fld blast_control host)" "[TRIB]"; done_case blast_control; fi
if sel blast_host_attacks; then run blast_host_attacks --driver=host --atk_card=2557 --rival_st=3073 --answer_guest=1 $SUM
  expect x "host lp (attacker)" "$(lastlp blast_host_attacks host)" "7000 8000"
  expect x "guest lp" "$(lastlp blast_host_attacks guest)" "8000 7000"
  expect x "guest prompts" "$(prompts blast_host_attacks guest)" "1"; done_case blast_host_attacks; fi

# --- 2. Attack-trap window for the defender (the 0011 battle_lo fix). Hero Barrier 3163 set by B.
if sel trap_window; then run trap_window --atk_card=2557 --rival_st=3163 --answer_host=1 $NSUM
  expect x "B prompts" "$(prompts trap_window host)" "1"
  hasnt x "B field (trap used)" "$(fld trap_window host)" "p0z5=3163"; done_case trap_window; fi
if sel trap_window_control; then run trap_window_control --atk_card=2557 $NSUM
  expect x "B prompts (no trap set)" "$(prompts trap_window_control host)" "0"
  expect x "A lp" "$(lastlp trap_window_control guest)" "8000 7100"; done_case trap_window_control; fi

# --- 3. Hand-activated equip ATK on the defender's client (3054 +300 on 2705: 900 -> 1200 on BOTH clients, direct attack costs 1200).
if sel equip_3054; then run equip_3054 --atk_card=2705 --hand_ids=3054 --hand_card=3054 --hand_action=3 --ans92=1
  has x "A field" "$(fld equip_3054 guest)" "2705@1200"
  has x "B field (was 900 before the fix)" "$(fld equip_3054 host)" "2705@1200"
  expect x "A lp" "$(lastlp equip_3054 guest)" "8000 6800"
  expect x "B lp" "$(lastlp equip_3054 host)" "6800 8000"; done_case equip_3054; fi
if sel equip_control; then run equip_control --atk_card=2705
  has x "A field" "$(fld equip_control guest)" "2705@900"
  has x "B field" "$(fld equip_control host)" "2705@900"
  expect x "A lp" "$(lastlp equip_control guest)" "8000 7100"; done_case equip_control; fi

echo; [ $FAILS == 0 ] && echo "ALL PASS" || echo "$FAILS case(s) FAILED"; exit $((FAILS>0))
