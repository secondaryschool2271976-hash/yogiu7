#!/bin/bash
# Clean-drop rig cell: the production duel scene on two clients over a LOCAL relay, where the HOST
# exits on its own at frame HF (a clean close) and the GUEST keeps running to frame GF, so the
# remaining player's grace window and forfeit can be read from the guest log.
# NOTE: --surrender_at is pinned to 999999 here; net_client defaults it to 300, which makes the guest driver surrender at f=300 (Yugi then ends winner=2 with no grace). Override via extra args.
# usage: HF=300 GF=4000 TO=75 PR= GAME=kaiba run_drop.sh <tag> [net_client args...]
#   HF  host frames (host quits at this frame: the clean drop)
#   GF  guest frames
#   TO  per-client timeout in seconds
#   PR  probe scenario name (empty by default: the drop cell needs no probe)
#   GAME yugi | kaiba | joey
# Env: GODOT, DATA, PORT. Logs: /tmp/drop-<tag>-{host,guest}.log
# Run from the folder that holds game/ (relay-server/ is one level up).
T=${1:?tag}; shift
G=${GODOT:?set GODOT}; D=${DATA:?set DATA}; PORT=${PORT:-8099}
HF=${HF:-300}; GF=${GF:-4000}; TO=${TO:-75}; PR=${PR:-}
GAME=${GAME:-kaiba}
XARGS="$*"
if ! (echo > /dev/tcp/127.0.0.1/$PORT) 2>/dev/null; then
  (cd ../relay-server && PORT=$PORT setsid nohup node server.js > /tmp/drop-relay.log 2>&1 &)
  sleep 2
fi
pkill -f net_client.tscn; rm -f /tmp/drop-room.txt
A="--path game res://tests/duel_harness/net_client.tscn --"
C="--data=$D --codefile=/tmp/drop-room.txt --relay=ws://127.0.0.1:$PORT --rig=scene --game=$GAME --probe=$PR --probe_at=250 --board_every=100 --hand_ids=1068 --hc=1068 --tap=0 --surrender_at=${SURR:-999999} $XARGS"
xvfb-run -a -s "-screen 0 800x600x24" bash -c "
timeout $TO $G --resolution 800x600 $A --role=host --frames=$HF $C > /tmp/drop-$T-host.log 2>&1 &
sleep 3
timeout $TO $G --resolution 800x600 $A --role=guest --frames=$GF $C > /tmp/drop-$T-guest.log 2>&1 &
wait"
