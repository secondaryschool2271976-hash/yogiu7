#!/bin/bash
# usage: runscene.sh <tag> <frames> <probe> [tap]
T=$1; F=$2; PR=$3; TAP=${4:-1}
cd /tmp/repo/Yu-Gi-Oh-Power-of-Chaos-Remake-main
G=$(ls /tmp/g/Godot*x86_64); PORT=8099
if ! (echo > /dev/tcp/127.0.0.1/$PORT) 2>/dev/null; then
  (cd ../relay-server && PORT=$PORT setsid nohup node server.js > /tmp/online-relay.log 2>&1 &)
  sleep 2
fi
pkill -f net_client.tscn; rm -f /tmp/online-room.txt
A="--path game res://tests/duel_harness/net_client.tscn --"
C="--data=/tmp/g/data/data --codefile=/tmp/online-room.txt --relay=ws://127.0.0.1:$PORT --frames=$F --rig=scene --probe=$PR --tap=$TAP $EXTRA"
xvfb-run -a -s "-screen 0 1280x720x24" bash -c "
timeout 110 $G $A --role=host $C > /tmp/scene-$T-host.log 2>&1 &
sleep 3
timeout 110 $G $A --role=guest $C > /tmp/scene-$T-guest.log 2>&1 &
wait"
