#!/usr/bin/env bash
# Run scenario files through the duel harness under a virtual display (xvfb), never --headless.
# Headless skips every prompt window, so a scenario that needs one (needs_prompt, answers, dlg_ans, drive) cannot run
# there and reports red. Usage: GODOT=/path/to/godot DATA=/path/to/data run_scenarios.sh a.json [b.json ...]
# Exit status is non-zero if any scenario failed.
set -u
GODOT="${GODOT:?set GODOT to the Godot binary}"
DATA="${DATA:?set DATA to the card data dir}"
GAME_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
GAME="${GAME:-yugi}"
rc=0
for f in "$@"; do
	out="$(cd "$GAME_DIR" && timeout "${TIMEOUT:-300}" xvfb-run -a "$GODOT" --path . res://tests/duel_harness/duel_harness.tscn -- \
		--data="$DATA" --scenarios="res://tests/duel_harness/$(basename "$f")" --game="$GAME" 2>&1)"
	echo "$out" | grep -E '^(== |  !!)' | sed "s|^|$(basename "$f"): |"
	echo "$out" | grep -q 'failed=0' || rc=1
done
exit $rc
