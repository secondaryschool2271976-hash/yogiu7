#!/bin/bash
# resumable: a batch is recorded done ONLY when its log carries a TRAILER. No-trailer batches retry.
G=/tmp/yogiu7-slice/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game; BIN=/tmp/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64
start=$(date +%s)
while read nm game; do
  b=$(basename $nm); grep -qx "$b" /tmp/s3/done.txt 2>/dev/null && continue
  [ $(( $(date +%s)-start )) -ge ${1:-100} ] && { echo BUDGET-STOP; exit 0; }
  timeout 105 xvfb-run -a "$BIN" --path "$G" res://tests/duel_harness/duel_harness.tscn -- --data=/home/sandbox/data2 --scenarios=$nm.json --game=$game > /tmp/s3/$b.log 2>&1; rc=$?
  if grep -q '^== TRAILER' /tmp/s3/$b.log; then echo $b >> /tmp/s3/done.txt; else echo "$b NO-TRAILER rc=$rc" >> /tmp/s3/unmeasured.txt; fi
done < /tmp/s3/queue.txt
echo ALLDONE
