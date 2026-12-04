#!/bin/bash
# Silent-drop cell: like run_drop.sh, but the host is FROZEN (SIGSTOP) at STOP_AT seconds after launch instead of exiting.
# No close frame is sent; the relay finds out only through its ws heartbeat (15 s) and reports peer_left reason "timeout".
# usage: GAME=kaiba STOP_AT=22 TO=110 run_silent.sh <tag>   Env: GODOT, DATA, PORT. Logs: /tmp/silent-<tag>-{host,guest}.log
T=${1:?tag}; G=${GODOT:?set GODOT}; D=${DATA:?set DATA}; PORT=${PORT:-8099}; GAME=${GAME:-kaiba}; STOP_AT=${STOP_AT:-22}; TO=${TO:-110}
pkill -f net_client.tscn; rm -f /tmp/drop-room.txt
A="--path game res://tests/duel_harness/net_client.tscn --"
C="--data=$D --codefile=/tmp/drop-room.txt --relay=ws://127.0.0.1:$PORT --rig=scene --game=$GAME --probe= --probe_at=250 --board_every=100 --hand_ids=1068 --hc=1068 --tap=0 --surrender_at=100000 --rp_at=150"
xvfb-run -a -s "-screen 0 800x600x24" bash -c "
timeout $TO $G --resolution 800x600 $A --role=host --frames=100000 $C > /tmp/silent-$T-host.log 2>&1 &
sleep 3
timeout $TO $G --resolution 800x600 $A --role=guest --frames=100000 $C > /tmp/silent-$T-guest.log 2>&1 &
sleep $STOP_AT
pkill -STOP -f 'role=host'; echo STOPPED_HOST >> /tmp/silent-$T-host.log
wait"
