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
# AN UNIMPORTED WORKTREE REGISTERS NO class_name, so the autoloads that use them never load and every cell in the run is
# void (register entry 38). Import once here, before a single cell is measured, and refuse the run if the tree still has
# no class cache. The card lane's worktree had no game/.godot at all, which is what this catches.
bash "$(dirname "$0")/bootstrap_class_cache.sh" "$GODOT" "$GAME_DIR" || exit 4
rc=0
for f in "$@"; do
	out="$(cd "$GAME_DIR" && timeout "${TIMEOUT:-300}" xvfb-run -a "$GODOT" --path . res://tests/duel_harness/duel_harness.tscn -- \
		--data="$DATA" --scenarios="res://tests/duel_harness/$(basename "$f")" --game="$GAME" 2>&1)"
	echo "$out" | grep -E '^(== |  !!)' | sed "s|^|$(basename "$f"): |"
	echo "$out" | grep -q 'failed=0' || rc=1
	# THE OTHER WAY A RUN IS VOID: the tree did not register its classes. A log that carries any of these lines measured
	# nothing, whatever verdict word it ends with, so it can never be counted green (entry 38).
	if echo "$out" | grep -qE 'Identifier [A-Za-z_]+ not declared in the current scope|Failed to instantiate an autoload|Failed to load script res://autoload'; then
		echo "$(basename "$f"): VOID - the tree did not register its class_name globals or its autoloads (register entry 38): run bootstrap_class_cache.sh and run this file again"
		rc=1
	fi
done
exit $rc
