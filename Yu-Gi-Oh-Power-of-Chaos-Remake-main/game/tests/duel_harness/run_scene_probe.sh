#!/bin/bash
# Real-scene two-client rig (xvfb 800x600, LOCAL relay). Run from the folder that holds game/ (relay-server is one level up).
# usage: GODOT=/path/godot DATA=/path/data [EXTRA="--resolve=2650 ..."] run_scene_probe.sh <tag> <frames> <probe> [tap list]
# Logs: /tmp/scene-<tag>-{host,guest}.log ; screenshots land via the rig's _shot (see net_client.gd).
T=$1; F=$2; PR=$3; TAP=${4:-1}
G=${GODOT:?set GODOT}; D=${DATA:?set DATA}; PORT=${PORT:-8099}
if ! (echo > /dev/tcp/127.0.0.1/$PORT) 2>/dev/null; then
  (cd ../relay-server && PORT=$PORT setsid nohup node server.js > /tmp/online-relay.log 2>&1 &)
  sleep 2
fi
pkill -f net_client.tscn; rm -f /tmp/online-room.txt
A="--path game res://tests/duel_harness/net_client.tscn --"
C="--data=$D --codefile=/tmp/online-room.txt --relay=ws://127.0.0.1:$PORT --frames=$F --rig=scene --probe=$PR --tap=$TAP $EXTRA"
xvfb-run -a -s "-screen 0 800x600x24" bash -c "
timeout 110 $G --resolution 800x600 $A --role=host $C > /tmp/scene-$T-host.log 2>&1 &
sleep 3
timeout 110 $G --resolution 800x600 $A --role=guest $C > /tmp/scene-$T-guest.log 2>&1 &
wait"
