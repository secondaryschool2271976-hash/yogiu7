#!/bin/bash
# STUB RELAY RUNNER - for testing only. The shipped relay is ../relay-server/server.js and needs ws + pg
# + a Postgres database; this pairs two local clients without any of that. See NOTES.md.
# Two headless Godot clients paired through the STUB relay (no ws, no pg, no database).
# usage: run_pair_stub.sh <tag> <frames> [net_client args...]
G=${G:-/tmp/Godot_v4.7-stable_linux.x86_64}
D=${D:-/tmp/shipped_data}
GAME=${GAME:-/tmp/maina0/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game}
T=$1; F=$2; shift 2
PORT=${PORT:-8099}
pkill -f stub_relay.py 2>/dev/null
pkill -f net_client.tscn 2>/dev/null
sleep 0.5
rm -f /tmp/pair-stub-$T.log /tmp/online-room-$T.txt
PORT=$PORT python3 $(dirname "$0")/stub_relay.py > /tmp/pair-stub-$T.log 2>&1 &
STUB=$!
sleep 1
A="--path $GAME res://tests/duel_harness/net_client.tscn --"
C="--data=$D --codefile=/tmp/online-room-$T.txt --relay=ws://127.0.0.1:$PORT --frames=$F"
timeout ${CLIENT_TIMEOUT:-60} xvfb-run -a "$G" $A --role=host $C "$@" > /tmp/pair-$T-host.log 2>&1 &
H=$!
sleep 3
timeout ${CLIENT_TIMEOUT:-60} xvfb-run -a "$G" $A --role=guest $C "$@" > /tmp/pair-$T-guest.log 2>&1 &
GU=$!
wait $H $GU
kill $STUB 2>/dev/null
wait $STUB 2>/dev/null
echo "== stub"; head -30 /tmp/pair-stub-$T.log
echo "== host"; grep -E "room code|sala online|rival|error|REFUSED|SCRIPT ERROR|conectado" /tmp/pair-$T-host.log | head -10
echo "== guest"; grep -E "room code|sala online|rival|error|REFUSED|SCRIPT ERROR|conectado" /tmp/pair-$T-guest.log | head -10
