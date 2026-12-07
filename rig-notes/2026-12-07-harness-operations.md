# Harness operations: one cause family, four symptoms

Measured 2026-12-07 on `build-100` (tips b56e276f and 097fc3f6), harness `tests/duel_harness/duel_harness.gd`
md5 `e3fb71e0da0584076ddb80f6cfb94421`. Most were hit while landing three fixture cells (2754, 2819, the
`moves_to` guard patch). Neither is a card defect and neither is a broken tree.

## 1. "Identifier X not declared" right after a rebase that adds a `class_name` file

Symptom: every cell in the run goes RED, the run finishes in ~15s instead of the usual 40-90s, and the log carries

    SCRIPT ERROR: Parse Error: Identifier "CustomEffectsHeroRemoval" not declared in the current scope
    SCRIPT ERROR: Compile Error: Failed to compile depended scripts

while `duel/core/custom_effects_hero_removal.gd` is present in the tree and its first line is
`class_name CustomEffectsHeroRemoval`. Nothing is wrong with the commit.

Cause: the local `.godot/global_script_class_cache.cfg` predates the file. Measured:
`grep -c CustomEffectsHeroRemoval .godot/global_script_class_cache.cfg` returned `0` before the fix and `1` after.

Fix: `godot --headless --path . --import` (9.6s measured), then re-run. Deleting `.godot` also works but costs a
full reimport; the import alone is enough.

Telling it apart from a real break: run the import. If the identifier resolves afterwards, it was the cache and no
code changed. Any lane that pulls a commit adding a `class_name` file will hit this, and the log says "not declared"
in a way that reads exactly like someone pushed a broken tree.

## 2. `HARNESS REFUSED` after a run that was killed

Symptom: rc=3, no CELL lines at all, and

    !! HARNESS REFUSED: 1 other Godot process(es) alive before the run (table above). Nothing ran, no number produced.

Cause: a run killed by an outer timeout leaves its Godot process alive. The next run refuses rather than taking a
timing number beside a live process - which is the guard working as intended.

Fix: `pkill -f Godot_v4.7.2`, confirm with `pgrep -fl Godot_v4.7.2`, re-run.

What not to do: read it as a red, count it as a cell result, or drop the file from the run. A refused run produced
no verdict, so it neither passes nor fails; the cell has to be run again.

## 3. A missing `.godot` does not fail, it hangs

Symptom: the run prints the banner and the OpenGL line and then nothing. No CELL lines, no trailer, no error. An
outer `timeout` fires and the exit code is 124, which reads as a slow machine rather than as a broken cache.

    Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
    WARNING: Could not set V-Sync mode, as changing V-Sync mode is not supported by the graphics driver.
    OpenGL API 4.5 (Core Profile) Mesa 23.2.1-1ubuntu3.1~22.04.3 - Compatibility - Using Device: llvmpipe

Measured 2026-12-07 on `build-100` at d151f52d with one card patch applied: 108s, zero CELL lines, exit 124, twice
in a row. The same command after one import pass finished in 17.8s with the cell green.

Cause: no `.godot` directory at all, so the first run does a full project import before the harness gets control and
the import outlasts any sane timeout. The harness has no way to say so; it has not started yet.

Fix: `godot --headless --path . --editor --quit` (11s measured), then re-run. `--import` alone is enough for the
class-cache face above but the editor pass is the reliable one for a cold tree.

Telling it apart from a real break: `ls .godot`. If it is absent, nothing about the tree has been measured yet, and
rc=124 is not a red. Three cache faces, one cause family, and only this one looks like what it is.

## A patch filename is not the patch

Two patches landed today whose filenames carried an eight-character hash that was not the file's md5. One named
`...-975fa3b0.patch` had md5 `33daf1b8d4e83d9915dc6cf5a9ce3d9d`; another named `...-95866d62.patch` had
`ea6cfd80cea87ef0c833cc08d360c8a6`. Both contents were exactly what the lane described. So `md5sum` the file on
disk before applying and compare that, and treat a hash quoted from a filename as a label rather than as evidence.

## 4. A `.godot` copied between worktrees places nothing

Symptom: none. No guard, no diagnostic, no warning. Every fixture that declares a field card measures an empty
board, and the cells that read the board come back with a number that looks like an engine bug - a stat read of 0,
an aura that never applies, a control monster that never gets its bonus.

Cause: the import cache in `.godot` carries absolute paths and resource UIDs from the worktree it was built in.
Copying it to another worktree makes the engine resolve the field resources to nothing, silently.

Fix: `godot --headless --path . --import` in the worktree that will run, or `--editor --quit` for a cold tree.
Never copy `.godot` between worktrees.

This is the likely cause of the placement reds chased earlier the same day and never reproduced: the same fixtures,
the same tree contents, a different import cache.

## One cause, four symptoms

All four are the import cache, and only two of them look like anything:

| symptom | shape |
| --- | --- |
| missing `.godot` | hangs past any sane timeout, banner and OpenGL line, no CELL lines, rc=124 |
| stale `global_script_class_cache.cfg` | false "Identifier not declared" on a file that is present |
| killed run | `HARNESS REFUSED`, rc=3, nothing ran |
| `.godot` copied between worktrees | no error at all, every field card measures an empty board |

The fix for every one of them is the same: a fresh import in the worktree that will run. A lane that reads a hang as
a slow machine, or a stat of 0 as an engine defect, will spend an hour on the cache.

## 5. "Identifier not found: Assets" when a static function is reached from `--script`

Symptom: `godot --headless --path . --script res://tests/foo.gd` fails to load with

    SCRIPT ERROR: Compile Error: Identifier not found: Assets
    SCRIPT ERROR: Compile Error: Failed to compile depended scripts.

even though `Assets` is an autoload and exists in the project. Every static function on the class it depends on is
then unreachable - `Invalid call. Nonexistent function '<name>' in base 'GDScript'` - and the script never gets past
load.

Cause: `--script` mode does not register the project's autoloads, so any script that names one fails to compile. The
error names a symbol that really does exist, which is what makes it expensive: it reads like a broken tree or a
missing file.

Fix: run the same assertions from a tiny **scene** instead. A `Node` whose `_ready()` does the work, plus a one-node
`.tscn` that carries it, runs with autoloads registered:

    godot --headless --path . res://tests/<gate>.tscn

`quit(code)` from `_ready` sets the exit code. Gates that only touch self-contained classes (`CardTables`,
`prop_gate`) are fine as `--script`; gates that reach `CustomDuelOps` are not.

Measured 2026-12-07 building `tests/net_turn_norm_gate` against `custom_duel_ops.gd`, where the same seven asserts
went from a load failure under `--script` to six passes and one real finding under the scene.
