# Harness operations: two failures that look like something else

Measured 2026-12-07 on `build-100` (tips b56e276f and 097fc3f6), harness `tests/duel_harness/duel_harness.gd`
md5 `e3fb71e0da0584076ddb80f6cfb94421`. Both were hit while landing three fixture cells (2754, 2819, the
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
