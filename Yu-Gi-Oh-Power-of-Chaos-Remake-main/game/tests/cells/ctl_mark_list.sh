#!/bin/bash
# A marking list (mode 2/3) answered by taps: the list is opened with the engine's own list function
# (duel_port_a.gd f407580 / FUN_00407580, the call a card's effect makes) and every mark comes from a press
# and a release on the window's own slot rect (duel_list_window.gd _slot_pos -> _pick -> duel.f407540).
# Nothing in the act calls f407540, f4073a0 or list_close on this path.
# usage: ctl_mark_list.sh <tree>
T=${1:-/tmp/y7}
G=/tmp/dl/Godot_v4.7.2-stable_linux.x86_64
D=/tmp/pocdata/data/data
cd $T/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game || exit 9
ps -eo pid,etimes,comm | grep -i godot | grep -v grep && echo "!! another Godot is alive: this run's timing is about the machine"
fail=0
run() {  # tag args...
	local tag=$1; shift
	timeout 100 xvfb-run -a -s "-screen 0 800x600x24" $G --resolution 800x600 --path . \
		res://tests/duel_harness/ui_kitab.tscn -- --data=$D --game=yugi --card=2521 --hand_i=0 \
		--out=/tmp/ctl_ml_$tag --tag=$tag "$@" > /tmp/ctl_ml_$tag.log 2>&1
	echo "rc($tag)=$?"
}
echo "== marks 1,2,3; a second tap on an already marked slot; then on to the limit of 5"
run marks --mark_open=1081 --list_marks=0,1,2,1,3,4
grep -E '^MARK (open|A window|tap|after|end)' /tmp/ctl_ml_marks.log | cut -c1-220
grep -q 'MARK after slot 2 marks=3' /tmp/ctl_ml_marks.log || { echo "RED marks: three taps did not record three marks"; fail=1; }
grep -q 'MARK after slot 1 marks=3 marks_arr=\[1, 2, 3' /tmp/ctl_ml_marks.log || { echo "RED marks: a second tap on a marked slot changed the marks"; fail=1; }
grep -q 'MARK after slot 4 marks=5 marks_arr=\[1, 2, 3, 4, 5' /tmp/ctl_ml_marks.log || { echo "RED marks: the fifth mark did not fill the limit in order"; fail=1; }
grep -q 'closing=true answer=1' /tmp/ctl_ml_marks.log || { echo "RED marks: the window did not close on the limit"; fail=1; }
grep -q 'MARK end marks_arr=\[1, 2, 3, 4, 5' /tmp/ctl_ml_marks.log || { echo "RED marks: the engine did not keep the marks"; fail=1; }
echo "== a list longer than the window: three rows down, then a tap on slot 4"
run scroll --mark_open=1081 --list_wheel=3 --list_marks=4
grep -E '^MARK (open|A window|A wheel|tap|after|end)' /tmp/ctl_ml_scroll.log | cut -c1-220
entry=$(grep -m1 '^MARK tap slot=4' /tmp/ctl_ml_scroll.log | sed -E 's/.* entry=([0-9]+) .*/\1/')
after=$(grep -m1 '^MARK after slot 4' /tmp/ctl_ml_scroll.log)
[ -n "$entry" ] || { echo "RED scroll: no tap line"; fail=1; }
[ "${entry:-0}" -gt 4 ] || { echo "RED scroll: the tap did not land past the first row (entry=$entry)"; fail=1; }
prefix=$(awk -v e="$entry" 'BEGIN{s=""; for(i=0;i<e;i++) s=s"0, "; print s"1"}')
echo "$after" | grep -qF "marks_arr=[$prefix" || { echo "RED scroll: the mark did not land on entry $entry (marks_arr=$after)"; fail=1; }
echo "RESULT fail=$fail"
exit $fail
