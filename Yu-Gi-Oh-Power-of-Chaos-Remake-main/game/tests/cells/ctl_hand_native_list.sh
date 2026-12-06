#!/bin/bash
# A hand Spell, activated from the hand, opens the engine's own selection list and a real tap answers it.
# Card 1008 Monster Reborn with one monster in the graveyard: the harness clicks the card in its own hand rect
# (scene._hit_cards), the card's effect opens the list (duel_port_a.gd f407580, mode 1, no custom_pick), and the
# act taps the window's slot centre (duel_list_window.gd _slot_pos -> _pick). Nothing here opens the list.
# The control is the same card with an empty graveyard: it offers only Set, so nothing is activated and the cell
# must come back red. That is the red-before for the case above.
# usage: ctl_hand_native_list.sh <tree>
T=${1:-/tmp/y7}
G=${G:-/downloads/Godot_v4.7.2-stable_linux.x86_64}
D=${D:-/tmp/fulldata/data}
cd $T/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game || exit 9
ps -eo pid,etimes,comm | grep -i godot | grep -v grep && echo "!! another Godot is alive: this run's timing is about the machine"
fail=0
run() {  # tag args...
	local tag=$1; shift
	timeout 100 xvfb-run -a -s "-screen 0 800x600x24" $G --resolution 800x600 --path . \
		res://tests/duel_harness/ui_kitab.tscn -- --data=$D --game=yugi --hand_i=0 \
		--out=/tmp/ctl_hnl_$tag --tag=$tag "$@" > /tmp/ctl_hnl_$tag.log 2>&1
	echo "rc($tag)=$?"
}
echo "== 1008 Monster Reborn, graveyard holds 2561: Activate, the engine's list, one tap on slot 0"
run 1008 --card=1008 --activate=1 --grave_p=2561 --list_tap=1 --list_slot=0
grep -E 'ACT cursor action|PROMPT list|LIST TAP|LIST PATH|BOARD before|BOARD after' /tmp/ctl_hnl_1008.log | cut -c1-240
grep -q 'ACT cursor action on hover = 3' /tmp/ctl_hnl_1008.log || { echo "RED 1008: the hand never offered Activate"; fail=1; }
grep -q 'PROMPT list \["p", "loc", "mode"\] custom_pick=\[\]' /tmp/ctl_hnl_1008.log || { echo "RED 1008: the activation did not open the engine's own list"; fail=1; }
grep -q 'LIST TAP A slot=0' /tmp/ctl_hnl_1008.log || { echo "RED 1008: no tap was sent to the window"; fail=1; }
grep -q 'LIST PATH tap (slot 0, the window.s own _pick)' /tmp/ctl_hnl_1008.log || { echo "RED 1008: the tap did not complete the pick"; fail=1; }
after=$(grep -m1 'BOARD after:' /tmp/ctl_hnl_1008.log)
# field has 2561: revived from the graveyard, in defense (the list's own default), on my side.
echo "$after" | grep -q 'field=\["z0:2561D@2500/2000"\]' || { echo "RED 1008: the field does not hold 2561 in defense"; fail=1; }
# grave has 1008: the Spell itself went to the graveyard.
echo "$after" | grep -q 'gy=\[1008\]' || { echo "RED 1008: the graveyard does not hold 1008"; fail=1; }
# hand lacks 1008: it was played, not kept.
hand=$(echo "$after" | sed -E 's/.*P0 hand=\[([^]]*)\].*/\1/')
echo "$hand" | grep -qw 1008 && { echo "RED 1008: the hand still holds 1008"; fail=1; }
echo "P0 hand after = [$hand]"
echo "== control: same card, empty graveyard, nothing legal to revive"
run empty --card=1008 --activate=1 --list_tap=1 --list_slot=0
grep -E 'ACT cursor action|RESULT|BOARD before' /tmp/ctl_hnl_empty.log | cut -c1-240
grep -q 'mask a1340a=0x10' /tmp/ctl_hnl_empty.log || { echo "RED control: the card did not offer Set-only with an empty graveyard"; fail=1; }
grep -q 'RESULT the cursor never reached Activate' /tmp/ctl_hnl_empty.log || { echo "RED control: the empty graveyard did not stop the activation"; fail=1; }
grep -q 'gy=\[\]' /tmp/ctl_hnl_empty.log || { echo "RED control: the graveyard was not empty"; fail=1; }
grep -q 'PROMPT list' /tmp/ctl_hnl_empty.log && { echo "RED control: a list opened with nothing to list"; fail=1; }
echo "RESULT fail=$fail"
exit $fail
