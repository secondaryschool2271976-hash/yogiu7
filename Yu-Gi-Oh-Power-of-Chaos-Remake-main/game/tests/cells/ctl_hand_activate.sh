#!/bin/bash
# Hand-card activation through the real input path: the cursor is put on the card's own _hit_cards rect by
# ui_kitab and the press is an InputEventMouseButton through Input.parse_input_event. The engine decides what
# the card offers (0xa1340a) and which action the cursor shows (bits 2-5 of 0xa13408); nothing is written.
# usage: ctl_hand_activate.sh <tree>
T=${1:-/tmp/y7}
G=/tmp/dl/Godot_v4.7.2-stable_linux.x86_64
D=/tmp/pocdata/data/data
cd $T/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game || exit 9
ps -eo pid,etimes,comm | grep -i godot | grep -v grep && echo "!! another Godot is alive: this run's timing is about the machine"
fail=0
run() {  # tag card field deck
	timeout 100 xvfb-run -a -s "-screen 0 800x600x24" $G --resolution 800x600 --path . \
		res://tests/duel_harness/ui_kitab.tscn -- --data=$D --game=yugi --card=$2 --hand_i=0 --activate=1 \
		--field_p=$3 ${4:+--deck_p=$4} --out=/tmp/ctl_ha_$1 --tag=$1 > /tmp/ctl_ha_$1.log 2>&1
	echo "rc=$?"
}
echo "== 3237 Hero Mask: face-up Neos, six Neos in the Deck so one is still there to send"
DECK=$(python3 -c "print(','.join(['2561']*6+['2521']*34))")
run 3237 3237 2561:0:0 "$DECK"
grep -E 'ACT cursor action|BOARD before|BOARD after|LIST entries' /tmp/ctl_ha_3237.log | cut -c1-300
grep -q 'ACT cursor action on hover = 3' /tmp/ctl_ha_3237.log || { echo "RED 3237: the hand never offered Activate"; fail=1; }
grep -q 'gy=\[2561, 3237\]' /tmp/ctl_ha_3237.log || { echo "RED 3237: the effect did not resolve (Neos not sent, Hero Mask not in GY)"; fail=1; }
echo "== 3314 Wrath of Neos: a second card, no prompt expected"
run 3314 3314 2561:0:0
grep -E 'ACT cursor action|BOARD before|BOARD after' /tmp/ctl_ha_3314.log | cut -c1-300
grep -q 'ACT cursor action on hover = 3' /tmp/ctl_ha_3314.log || { echo "RED 3314: the hand never offered Activate"; fail=1; }
grep -q 'field=\[\] gy=\[3314\]' /tmp/ctl_ha_3314.log || { echo "RED 3314: the effect did not resolve"; fail=1; }
echo "== 3227 Honest Neos: recorded expectation, the hand offers NOTHING in Main Phase 1"
run 3227 3227 2561:0:0
grep -E 'ACT cursor action|RESULT' /tmp/ctl_ha_3227.log | cut -c1-300
grep -q 'mask a1340a=0x0' /tmp/ctl_ha_3227.log || { echo "RED 3227: the hand offered an action; the note in the report says it offers none in M1"; fail=1; }
echo "RESULT fail=$fail"
exit $fail
