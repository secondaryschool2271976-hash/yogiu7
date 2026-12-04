m=$1; rm -rf /tmp/rig; mkdir -p /tmp/rig
( sleep 12; echo quit >> /tmp/rig/cmd ) &
xvfb-run -a -s "-screen 0 800x600x24" timeout 60 $G --path . res://tests/duel_harness/scene_rig.tscn -- --data=/home/sandbox/datapack/data --opts=/tmp/jopts.json --break_identity=$m > /tmp/rig-j$m.log 2>&1; echo "break=$m rc=$?"; grep -E 'RIG (engine_loaded|!!)' /tmp/rig-j$m.log | head -3
