#!/bin/bash
# run_pick_rig.sh - assert BOTH doors of the pick list in one command, and fail if either one loses the pick.
#
# WHY: the defect reproduces on the mouse path as well as the touch path (control_scheme="mobile" swallows the press
# whichever door it comes through). A rig that is green on touch and red on mouse is a half-fixed rig, so the two are
# run together and the command exits non-zero when either door fails.
#
# usage: run_pick_rig.sh [--scheme=mobile|pc] [extra rig args...]
# --no-patch-update is passed for you: without it some boxes hang in the patch-fetch retry loop and never reach the pick.
# exit: 0 both doors delivered the row pressed; 7 one or both did not (each is named); 2 the rig could not run.
set -u
GODOT=${GODOT:-/tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64}
DATA=${DATA:-/tmp/data/data}
HERE=$(cd "$(dirname "$0")" && pwd)
GAME=$(cd "$HERE/../.." && pwd)
OUT=${OUT:-/tmp/pick_rig}
mkdir -p "$OUT"
[ -x "$GODOT" ] || { echo "run_pick_rig: no engine at $GODOT"; exit 2; }
# --window=pile (default, duel_list_window), --window=ask (card_name_picker, HIS window) or --window=ask_cancel (the
# same window's bottom button). The three are different measurements: a green on one is not a green on another, so the
# door matrix runs against whichever you name. Anything else falls back to the pile window and says so.
WINDOW=1
for a in "$@"; do case "$a" in --window=*) WINDOW="${a#--window=}";; esac; done
case "$WINDOW" in
  ask|ask_cancel) ;;
  1|pile|"") WINDOW="1" ;;
  *) echo "run_pick_rig: unknown --window=$WINDOW, running the pile window instead (ask | ask_cancel | pile)"; WINDOW="1" ;;
esac
rc_all=0
for door in mouse touch; do
  extra=""
  [ "$door" = "touch" ] && extra="--touch=1"
  log="$OUT/pick_$door.log"
  timeout "${CAP:-120}" xvfb-run -a "$GODOT" --path "$GAME" res://tests/duel_harness/ui_kitab.tscn -- \
    --data="$DATA" --no-patch-update --open_pick=${WINDOW} --pick_verdict=1 --mobile-controls=true $extra "$@" > "$log" 2>&1
  rc=$?
  line=$(grep -E "PICK VERDICT|PICK DEFECT|ASK CANCEL VERDICT|SCHEME |EMULATE " "$log" | tr '\n' ' | ')
  printf 'DOOR %-5s rc=%-3s %s\n' "$door" "$rc" "$line"
  if grep -q "signal 11" "$log"; then
    echo "DOOR $door: the process crashed (signal 11) - that is the rig, not the game; report it"
    rc=11
  fi
  [ "$rc" != "0" ] && rc_all=7
done
if [ "$rc_all" = "0" ]; then
  echo "== PICK RIG: both doors delivered the row pressed"
else
  echo "== PICK RIG RED: at least one door did not deliver the row pressed (see DOOR lines above)"
fi
exit $rc_all
