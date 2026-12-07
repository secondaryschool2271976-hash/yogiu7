#!/usr/bin/env bash
# IMPORT THE GAME TREE ONCE, so Godot registers every class_name, and REFUSE a run from a tree that never was.
#
# Why this exists (register entry 38): a fresh git worktree, or any clone that has never been opened by the editor, has
# no .godot/global_script_class_cache.cfg. Without it every `class_name` global is unregistered, the autoload scripts
# that use them fail to compile, and the run prints before anything executes:
#   Parse Error: Identifier "NewLadder" not declared at autoload/game.gd:1075
#   ERROR: Failed to load script res://autoload/assets.gd with error "Compilation failed"
#   ERROR: Failed to instantiate an autoload, script res://autoload/game.gd does not inherit from Node
# That is not a card bug and not a harness bug: the tree was never imported. A red read from it sends a lane chasing an
# effect that does not exist, and a green read from it is void.
#
# usage: bootstrap_class_cache.sh <godot-binary> <game-dir>
# exit: 0 the cache registers the class every cell needs (already, or after one import)
#       4 the cache still does not register it after an import - the run must not proceed
# Env: NEED_CLASS (default CustomDuelOps), IMPORT_TIMEOUT (default 300s), BOOTSTRAP_LOG (default /tmp/harness_import.log)
set -uo pipefail
GODOT="${1:?usage: bootstrap_class_cache.sh <godot-binary> <game-dir>}"
GAME_DIR="${2:?usage: bootstrap_class_cache.sh <godot-binary> <game-dir>}"
NEED="${NEED_CLASS:-CustomDuelOps}"
CACHE="$GAME_DIR/.godot/global_script_class_cache.cfg"
LOG="${BOOTSTRAP_LOG:-/tmp/harness_import.log}"
# The fast path is a grep, not a run: a tree that is already imported pays nothing for this check.
if [ -f "$CACHE" ] && grep -q "\"$NEED\"" "$CACHE"; then
	exit 0
fi
echo "== BOOTSTRAP: $CACHE does not register $NEED (the tree was never imported); importing once" >&2
rm -f "$CACHE"
( cd "$GAME_DIR" && timeout "${IMPORT_TIMEOUT:-300}" "$GODOT" --headless --path . --import ) >"$LOG" 2>&1
if [ ! -f "$CACHE" ] || ! grep -q "\"$NEED\"" "$CACHE"; then
	echo "!! BOOTSTRAP FAILED: $CACHE still does not register $NEED after --import (log $LOG)." >&2
	echo "!! An unimported worktree boots a dead autoload and every class_name reference fails, so nothing measured in this tree is a result." >&2
	exit 4
fi
echo "== BOOTSTRAP: $NEED registered in $CACHE"
exit 0
