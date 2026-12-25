#!/bin/bash
# Launcher card gate check. Runs the launcher lane's probe with the phone's own switches and
# asserts its three printed lines. rc=0 only when all three hold, so a regression is a red rc
# and not a line a reader has to notice.
#   A: the tooltip popup is up (the precondition - if it is 0 the run proves nothing)
#   B: a click at the card's drawn centre with NO motion in between opens the card
#   C: a real ConfirmationDialog still makes has_active_root_dialog() true
G="${GODOT:-godot}"
DATA="${DATA:?set DATA to a directory holding inventory.json, e.g. the game data folder}"
GAME="$(cd "$(dirname "$0")/.." && pwd)"
LOG="${LOG:-/tmp/launcher_card_gate_check.log}"
[ "$G" = "godot" ] && [ -x /tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64 ] && G=/tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64
timeout 50 "$G" --headless --path "$GAME" res://tests/launcher_card_gate_probe.tscn -- --platform=android --data="$DATA" --mobile-controls=true --no-patch-update > "$LOG" 2>&1
rc=$?
A=$(grep -m1 '^A tooltip_popups=' "$LOG"); B=$(grep -m1 '^B click_no_motion' "$LOG"); C=$(grep -m1 '^C real_dialog_gate=' "$LOG")
if [ -z "$A" ] || [ -z "$B" ] || [ -z "$C" ]; then echo "FAIL: the probe did not print all three lines (rc=$rc); last log lines:"; tail -8 "$LOG" | sed "s/^/  /"; exit 1; fi
echo "LAUNCHER_GATE $A | $B | $C"
pops=$(echo "$A" | sed -n 's/.*tooltip_popups=\([0-9]*\).*/\1/p')
game=$(echo "$B" | sed -n 's/.*current_game=\(.*\)$/\1/p')
dlg=$(echo "$C" | sed -n 's/.*real_dialog_gate=\(.*\)$/\1/p')
fail=0
[ "${pops:-0}" = "1" ] || { echo "FAIL A: the tooltip popup was not up (pops=${pops:-none}) - the run proves nothing"; fail=1; }
[ "$game" = "yugi" ] || { echo "FAIL B: the click did not open the card (current_game='$game')"; fail=1; }
[ "$dlg" = "true" ] || { echo "FAIL C: a real ConfirmationDialog no longer makes the gate true (gate='$dlg')"; fail=1; }
[ $rc -ne 0 ] && { echo "NOTE probe rc=$rc"; }
exit $fail
