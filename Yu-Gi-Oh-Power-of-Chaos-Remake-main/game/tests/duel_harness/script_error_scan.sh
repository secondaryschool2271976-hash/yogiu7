#!/bin/bash
# script_error_scan.sh - count runtime script errors in ONE run's batch logs, for corpus_gate.sh.
#
# WHY THIS IS ITS OWN FILE: the count is the instrument's own failures, and a count that is wrong in the quiet
# direction is worse than no count - it reports a clean run over a log nobody could read, or over another run's
# stale log. So the rules are here, once, and the gate and its self-test both call this.
#
#   scan_script_errors <out_dir> <run_id>
#     echoes  script_errors=<n> unreadable=<m> logs=<k>
#     exit 0 when every expected log was readable, 1 when one was not (an unreadable log is never a zero)
#
# SCOPE: only batch_<run_id>_*.log in <out_dir>. A batch log from another run id in the same directory is not this
# run's evidence and is not counted.
scan_script_errors() {
	local out="$1" runid="$2"
	local n=0 unread=0 k=0 f
	# an empty run id would glob every run's logs, which is exactly the stale-count defect this function exists for
	if [ -z "$runid" ]; then
		echo "script_errors=0 unreadable=1 logs=0"
		return 1
	fi
	for f in "$out"/batch_"$runid"_*.log; do
		[ -e "$f" ] || continue
		k=$((k + 1))
		if [ ! -r "$f" ]; then
			unread=$((unread + 1))
			continue
		fi
		# the engine's own diagnostic prefix; a line without it is not a script error
		local c
		c=$(grep -cE '^[[:space:]]*SCRIPT ERROR' "$f" 2>/dev/null)
		# grep -c exits 1 when it finds nothing, so its status is not the count - only its output is
		n=$((n + ${c:-0}))
	done
	echo "script_errors=$n unreadable=$unread logs=$k"
	[ "$unread" = "0" ] && return 0
	return 1
}
