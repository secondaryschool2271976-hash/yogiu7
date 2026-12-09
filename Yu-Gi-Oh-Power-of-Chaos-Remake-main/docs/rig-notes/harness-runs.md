# Running the duel harness on a fresh worktree

Technical notes for anyone who checks the harness out clean. The player-facing
short version lives in `NOTES.md` at the repo root; this file is the commands and
the failure modes behind it.

## 1. A fresh worktree has no import cache, and the harness will not start without it

Godot needs `.godot/` before the project's autoloads resolve. On a clean checkout
the harness loads with `BuildInfo`, `Layout` and `ArabicDialogs` undefined and then
sits in `platform_input.gd:155` until the run times out. It looks like a hang in the
harness; it is a missing import.

    cd game
    godot --headless --path . --import     # once per worktree, ~21s

Then run cells as usual.

## 2. Any cell that opens a prompt refuses under `--headless`

A prompt cell needs a display, because the picker is a real window. Under bare
`--headless` it is refused, which reads as a failed cell rather than a wrong
environment. Use a virtual display:

    xvfb-run -a godot --path . res://tests/duel_harness/duel_harness.tscn -- \
      --data=/tmp/data --scenarios=res://tests/duel_harness/zz_chunk.json

`--headless` is still right for cells with no prompt, and it is faster.

## 3. Measure on the harness the patch will land on

The shipping harness is the one on `build-135`. A number measured on another
tree says nothing about it: same cells, different instrument. Every quoted count
belongs with the harness md5 and line count that produced it.

    md5sum game/tests/duel_harness/duel_harness.gd
    wc -l  game/tests/duel_harness/duel_harness.gd

## 4. `build-135` is both a tag and a branch

`git fetch origin build-135` gets the **tag** (an old commit), not the branch, so
the branch tip can look missing. Fetch the branch explicitly:

    git fetch origin refs/heads/build-135:refs/remotes/origin/build-135

## 5. Chunk files

A run takes `--scenarios=<path to a json with {"scenarios":[...]}>`. Copy the cells
you need into a scratch chunk instead of running a whole family, and keep the
scratch file out of the commit. One cell that shows the change is enough; the
trailer and CENSUS lines are what prove the accounting.

    grep -E '^== CELL |^== CENSUS|^== TRAILER' run.log

## A fresh worktree will not boot until it is imported once

`git worktree add` gives you the files and no `.godot` cache, so the global class registry is empty: every
`class_name` fails to parse (`BuildInfo`, `Layout`), the autoloads fail to instantiate, and `platform_input.gd:155`
then spins on `_screen_host` being Nil - 18,642 error lines in 20 seconds and no harness output at all. Measured
2026-12-09 on a fresh worktree at ed989a6f; it is the worktree, not the tip and not the harness.

Cure, once per worktree, before the first run:

    /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 --headless --path . --import

Seventeen seconds on this box. After it the harness runs normally on that worktree.
