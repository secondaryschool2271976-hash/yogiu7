#!/usr/bin/env bash
# Phantom-slot regression cell (real window, real mouse, xvfb).
#
# Fixture: O - Oversoul (3298) in hand, GY [1504 Earthbound Spirit, 2555 Avian, 1003 Polymerization, 2557 Burstinatrix].
# Oversoul's list is a custom pick that compacts the engine buffer, so the filtered list has TWO rows ([2555, 2557])
# while the pre-filter entries are still behind the new count. Before d566de1 the window drew those stale entries in
# slots 2 and 3 and made them tappable, so a tap on the card the player sees (1003, slot 2) consumed 2557.
#
# Asserts, in two runs because a tap closes the window:
#   run A (tap slot 2): the slot does not exist and nothing is chosen.
#   run B (tap slot 1): slots drawn are [2555, 2557, 0, 0, 0], slot_exists is [true,true,false,false,false],
#                       and the card consumed is 2557 (board field z0:2557A).
# Fails before d566de1 (slot 2 exists, slot 0..1 draw 2555/2557 and 2..3 draw 1003/2557), passes after.
set -uo pipefail
GODOT=${GODOT:-/tmp/Godot_v4.7.2-stable_linux.x86_64}
HERE=$(cd "$(dirname "$0")" && pwd)
GAME=$(cd "$HERE/../.." && pwd)
DATA=${DATA:-$HOME/data2}
LOG_A=$(mktemp)
LOG_B=$(mktemp)
fail=0

run_cell() {  # $1 = slot, $2 = log
	xvfb-run -a -s "-screen 0 1280x800x24" "$GODOT" --path "$GAME" --rendering-driver opengl3 \
		res://tests/duel_harness/ui_kitab.tscn -- --data="$DATA" --game=yugi --card=3298 \
		--grave_p=1504,2555,1003,2557 --activate=1 --list_tap=1 --list_slot="$1" \
		--out=/tmp/shots --tag=phantom_cell > "$2" 2>&1
}

check() {  # $1 = label, $2 = log, $3 = pattern
	if grep -qF -- "$3" "$2"; then
		echo "  ok   $1"
	else
		echo "  FAIL $1 :: wanted [$3]"
		grep -E "LIST entries|LIST DRAWN|LIST TAP|RESULT|BOARD after" "$2" | sed 's/^/       /'
		fail=1
	fi
}

echo "phantom slot cell: run A, real tap on slot 2"
run_cell 2 "$LOG_A"
check "slot 2 is refused" "$LOG_A" "slot 2 does not exist"
check "slot_exists bounds the list" "$LOG_A" "slot_exists=[true, true, false, false, false]"

echo "phantom slot cell: run B, real tap on slot 1"
run_cell 1 "$LOG_B"
check "two slots drawn, no stale entries" "$LOG_B" "slots=[2555, 2557, 0, 0, 0]"
check "slot_exists bounds the list" "$LOG_B" "slot_exists=[true, true, false, false, false]"
check "the visible card 2557 is the one consumed" "$LOG_B" "z0:2557A"

echo "logs: $LOG_A $LOG_B"
if [ "$fail" -ne 0 ]; then
	echo "PHANTOM CELL: FAIL"
	exit 1
fi
echo "PHANTOM CELL: PASS"
