#!/bin/sh
# boot_build.sh - make a build tree RUNNABLE, from a clean clone, in one command.
#
# WHY THIS EXISTS: a bare `git worktree add` of a build branch carries no game/.godot/imported and no
# game/.godot/global_script_class_cache.cfg. Godot then cannot resolve the global class names, every autoload
# parse-fails, and the harness dies with "Game being Nil" before a single cell runs. Two lanes hit this on
# 2026-12-06 and each invented its own workaround.
#
# USAGE
#   game/tests/duel_harness/boot_build.sh <repo> <commit> [dest] [--smoke]
#     <repo>    git URL or local path to the project repository
#     <commit>  commit, branch or tag to boot (a sha is best: the BOOT line names what was actually checked out)
#     [dest]    directory to create (default: ./.boot-<short sha>)
#     --smoke   after booting, run one real cell and require a TRAILER line (a boot nobody ran is a claim)
#
#   GODOT=/path/to/godot    the Godot 4 binary (default: `godot` on PATH)
#   DATA=/path/to/data      original game data for --smoke (default: /downloads/ext/data)
#
# WHAT IT DOES
#   1. clone (or reuse) <repo> at <commit> in <dest>, detached, so the tree cannot drift under the run
#   2. `godot --headless --path game --import`, which writes game/.godot/imported and
#      game/.godot/global_script_class_cache.cfg - the two things a worktree is missing
#   3. verify the class cache exists and is non-empty, and that the harness file is there
#   4. print one BOOT line: the tree's own commit, the harness md5, the Godot version, the tree path
#   5. with --smoke, run one cell and require its TRAILER, so "it boots" is measured and not assumed
#
# EXIT: 0 booted (and smoke passed when asked) | 1 boot failed | 2 smoke ran but printed no TRAILER

set -u

REPO=""
COMMIT=""
DEST=""
SMOKE=0
for a in "$@"; do
	case "$a" in
		--smoke) SMOKE=1 ;;
		-*) echo "boot_build: unknown option $a" >&2; exit 1 ;;
		*)
			if [ -z "$REPO" ]; then REPO="$a"
			elif [ -z "$COMMIT" ]; then COMMIT="$a"
			elif [ -z "$DEST" ]; then DEST="$a"
			else echo "boot_build: too many arguments" >&2; exit 1
			fi ;;
	esac
done

if [ -z "$REPO" ] || [ -z "$COMMIT" ]; then
	echo "usage: boot_build.sh <repo> <commit> [dest] [--smoke]" >&2
	exit 1
fi

GODOT="${GODOT:-godot}"
DATA="${DATA:-/downloads/ext/data}"

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "boot_build: godot binary not found ($GODOT); set GODOT=/path/to/godot" >&2
	exit 1
fi

if [ -z "$DEST" ]; then
	DEST="./.boot-$(printf '%s' "$COMMIT" | cut -c1-8)"
fi

# 1. the tree -------------------------------------------------------------------------------------------
if [ -d "$DEST/.git" ]; then
	echo "boot_build: reusing $DEST"
	git -C "$DEST" fetch --quiet origin || true
else
	echo "boot_build: cloning $REPO -> $DEST"
	git clone --quiet --no-checkout "$REPO" "$DEST" || { echo "boot_build: clone failed" >&2; exit 1; }
fi
git -C "$DEST" checkout --quiet --detach "$COMMIT" || { echo "boot_build: checkout $COMMIT failed" >&2; exit 1; }
SHA=$(git -C "$DEST" rev-parse HEAD) || exit 1

# 1b. find the Godot project: the repo may carry it at the root or one level down (the packed release keeps it
# under a single wrapper directory), and a script that assumes one shape fails on the other.
GAMEDIR="$DEST/game"
if [ ! -f "$GAMEDIR/project.godot" ]; then
	GAMEDIR=$(find "$DEST" -maxdepth 3 -name project.godot -not -path "*/.godot/*" 2>/dev/null | head -1)
	GAMEDIR=$(dirname "$GAMEDIR" 2>/dev/null)
fi
if [ ! -f "$GAMEDIR/project.godot" ]; then
	echo "boot_build: FAIL no project.godot found under $DEST (looked at the root, game/, and three levels down)" >&2
	exit 1
fi
echo "boot_build: project at $GAMEDIR"

# 2. import: this is the step a worktree never ran ------------------------------------------------------
# Godot writes .godot/imported/*.scn + .godot/global_script_class_cache.cfg here. Without it the global
# class names (Game, Duel, CustomDuelOps, ...) do not resolve and the first autoload parse-fails.
echo "boot_build: importing assets (godot --headless --path $GAMEDIR --import)"
"$GODOT" --headless --path "$GAMEDIR" --import >"$DEST/.boot-import.log" 2>&1
IMPORT_RC=$?

# 3. verify the two files whose absence produced "Game being Nil" ----------------------------------------
CACHE="$GAMEDIR/.godot/global_script_class_cache.cfg"
HARNESS="$GAMEDIR/tests/duel_harness/duel_harness.gd"
FAIL=0
[ -s "$CACHE" ] || { echo "boot_build: FAIL no class cache at game/.godot/global_script_class_cache.cfg (import rc=$IMPORT_RC; see $DEST/.boot-import.log)" >&2; FAIL=1; }
[ -d "$GAMEDIR/.godot/imported" ] || { echo "boot_build: FAIL no .godot/imported under $GAMEDIR (import rc=$IMPORT_RC)" >&2; FAIL=1; }
[ -f "$HARNESS" ] || { echo "boot_build: FAIL no harness at game/tests/duel_harness/duel_harness.gd" >&2; FAIL=1; }
# The class cache is what a worktree lacks. "Game being Nil" is not a class entry (autoloads live in
# project.godot's [autoload] block), so the check names a real global class from the duel code and the autoload
# block itself: an import that wrote a cache of a dozen editor classes and no duel classes is still a dead tree.
if [ -s "$CACHE" ]; then
	CLS=$(grep -c 'class": &"' "$CACHE" 2>/dev/null || echo 0)
	if [ "$CLS" -lt 20 ] || ! grep -q 'class": &"CustomDuelOps"' "$CACHE"; then
		echo "boot_build: FAIL class cache has $CLS global class(es) and no CustomDuelOps: the duel scripts did not resolve, so the autoloads would parse-fail exactly as before" >&2
		FAIL=1
	fi
	if ! grep -q '^\[autoload\]' "$GAMEDIR/project.godot"; then
		echo "boot_build: FAIL project.godot has no [autoload] block" >&2
		FAIL=1
	fi
fi
[ "$FAIL" -eq 0 ] || exit 1

# 4. the BOOT line: the tree's own identity, so a run can never be attributed to the wrong tree ----------
HMD5=$(md5sum "$HARNESS" | cut -d' ' -f1)
GV=$("$GODOT" --version 2>/dev/null | head -1)
echo "== BOOT commit=$SHA harness_md5=$HMD5 godot=$GV tree=$DEST game=$GAMEDIR import_rc=$IMPORT_RC"

# 5. smoke: a boot nobody ran is a claim, not a measurement ---------------------------------------------
if [ "$SMOKE" -eq 1 ]; then
	if [ ! -d "$DATA" ]; then
		echo "boot_build: FAIL --smoke wants the game data; set DATA=/path/to/data (looked for $DATA)" >&2
		exit 1
	fi
	LOG="$DEST/.boot-smoke.log"
	echo "boot_build: smoke run (one cell, requires a TRAILER)"
	"$GODOT" --headless --path "$GAMEDIR" res://tests/duel_harness/duel_harness.tscn -- \
		--data="$DATA" --scenarios=res://tests/duel_harness/bottomless2521.json >"$LOG" 2>&1
	SMOKE_RC=$?
	if grep -q '^== TRAILER' "$LOG"; then
		echo "== BOOT SMOKE trailer=$(grep -c '^== TRAILER' "$LOG") run_rc=$SMOKE_RC log=$LOG (the cell verdict belongs to the run, not to the boot; a boot is proven by the TRAILER existing)"
	else
		echo "boot_build: FAIL smoke printed no TRAILER (rc=$SMOKE_RC) - a run that prints no trailer is VOID; see $LOG" >&2
		exit 2
	fi
fi

exit 0
