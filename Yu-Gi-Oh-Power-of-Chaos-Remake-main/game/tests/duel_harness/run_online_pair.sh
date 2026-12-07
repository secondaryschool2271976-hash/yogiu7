#!/bin/bash
# Two headless Godot clients over a LOCAL relay (never the public one).
# usage: run_online_pair.sh <godot binary> <data dir> <tag> <frames> [net_client args...]
# example (Dramatic Rescue, see docs/online-duel-testing.md):
#   run_online_pair.sh ./godot /tmp/data dr 500 --scenario=link --card=2971 --dragon=2907 --trap=1027 --mode=hand --answer_host=1
# Logs: /tmp/online-<tag>-host.log and /tmp/online-<tag>-guest.log. Run from the folder that holds game/ (relay-server/ is one level up).
G=$1; D=$2; T=$3; F=$4; shift 4
PORT=${PORT:-8099}
if ! (echo > /dev/tcp/127.0.0.1/$PORT) 2>/dev/null; then
  (cd ../relay-server && PORT=$PORT setsid nohup node server.js > /tmp/online-relay.log 2>&1 &)
  sleep 2
fi
pkill -f net_client.tscn; rm -f /tmp/online-room.txt /tmp/online-$T-host /tmp/online-$T-guest
A="--path game res://tests/duel_harness/net_client.tscn --"
C="--data=$D --codefile=/tmp/online-room.txt --relay=ws://127.0.0.1:$PORT --frames=$F --peerdone=/tmp/online-$T"
timeout 110 xvfb-run -a "$G" ${PAIR_GODOT_FLAGS:-} $A --role=host $C "$@" > /tmp/online-$T-host.log 2>&1 &
sleep 3
timeout 110 xvfb-run -a "$G" ${PAIR_GODOT_FLAGS:-} $A --role=guest $C "$@" > /tmp/online-$T-guest.log 2>&1 &
wait
