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

## 6. A fresh worktree with no `.godot` does not hang quietly, it fills the log

Same cause as the missing-`.godot` face above, different shape, and this is the one that reads as an engine defect
rather than as a cache problem.

Symptom, measured 2026-12-07 on a `git worktree add` of `build-100`: not a quiet hang. A 50,548-line log, no cell
ever starting, and the first thirty lines are a cascade:

    SCRIPT ERROR: Parse Error: Could not find type "Layout" in the current scope.
    SCRIPT ERROR: Parse Error: Identifier "ArabicDialogs" not declared in the current scope.
    ERROR: Failed to load script "res://autoload/assets.gd" with error "Parse error".
    ERROR: Failed to instantiate an autoload, script 'res://autoload/assets.gd' does not inherit from 'Node'.
    ... SystemDat, Ydc, NativeClock, NetLatencyTrace, the same for card_db and audio ...

and then, for the rest of the timeout, one line per frame:

    SCRIPT ERROR: Invalid access to property or key '_screen_host' on a base object of type 'Nil'.
              [0] _process (res://autoload/platform_input.gd:155)

rc=124. Zero `== RUN` lines. Every one of those parse errors names a real class in a real file, so the log looks like
a tree that cannot compile - and the tree is fine, it is a worktree that has never been imported.

Fix: import in the worktree that will run (`--import`, or `--editor --quit` for a cold tree). Copying `.godot` from a
worktree that has already imported also got this run moving in one step, and both declared cards resolved
(`FIELD CHECK p0 z0 declared=37 got=37`, `declared=2592 got=2592`) and were destroyed, which is placement doing real
work - but section 4's warning stands: the import cache carries absolute paths from the tree it was built in, so a
copy is a shortcut that can go quiet instead of loud. Import when the run matters.

Telling it apart from a real break: `ls .godot`. Absent means nothing has been measured yet. The tell is that the
first errors are about TYPES in files that exist, and that `_screen_host` repeats once per frame - an engine defect
does not usually repeat on a fixed period.

Extend the table in "One cause, four symptoms" with this row:

| symptom | shape |
| --- | --- |
| `.godot` absent in a fresh worktree | autoload parse errors for real types, then `_screen_host` Nil every frame, rc=124, no CELL lines |

## A zone flag set by the enforce loop can be gone six lines later

Measured 2026-12-07 on `build-100` at 84f27726, Dark Hole 335 against Horus LV6 2592, with the two instrument patches
applied and removed after the run. `on_continuous_enforce` runs continuously, not once: 73,000 print lines for one
cell, 10,600 of them with `cid=2592` in the zone and the line-2789 condition true. Six lines before the destroy the
last of those passes still reads `match2789=true`, and at the destroy `native_spell_immune` reads the SAME zone key
(`zidx=1207`, `"1:0"`) and finds `spell_immune` **absent** - not `false`, absent - while the neighbouring Warrior
reads a present `false`.

Absent and false are different findings and the difference is the whole search:

- a present `false` is a value some pass wrote (the Warrior/Wiseman loop writes `= has_wiseman` for every face-up
  race 15, which is an overwrite, not a set - see the note below);
- absent means the zone's `zone_flags` entry was erased or never reached the store the resolution reads.

`clear_zone_state` erases `zone_flags["p:z"]` outright, and `state()` is a static dictionary keyed by
`duel.get_instance_id()`, so a port object and a duel object that are not the same instance read different stores
while sharing the same memory. Both are in the window. The next probe is a print inside `zflags()` and
`clear_zone_state` for the one key, not another print in the destroy path - that path has now been printed twice and
is not where the value is lost.

## Line 2824 overwrites `spell_immune` instead of setting it

`custom_effects_monsters_1.gd`, the Wiseman loop at the end of `on_continuous_enforce`:

    CustomDuelOps.zflags(duel, pl, zz)["spell_immune"] = has_wiseman

It runs for EVERY face-up monster of race 15 (Warrior) and assigns, so a Warrior whose immunity was set earlier in
the same pass has it cleared again. Nothing in the pool hits that today - Horus LV6 2592 decodes to race 1
(`(prop >> 20) & 0x1f`), so the loop never touches it - but one Warrior with a Spell immunity would be silently
un-immune, and the symptom would look exactly like the flag never being written. Any write to `spell_immune` after
2789 should be an `or`, never an assignment.

## Cells and fixtures are different numbers

Three times in one evening a count differed because one lane counted cells and another counted fixtures: "eight
cells" was nine (`hero19_3259` carries three), and "the LV6 fixture" is four arms across two cards. When reporting a
count, say which one it is and give the per-fixture breakdown - the next reader compares the two numbers and cannot
tell which is wrong.
