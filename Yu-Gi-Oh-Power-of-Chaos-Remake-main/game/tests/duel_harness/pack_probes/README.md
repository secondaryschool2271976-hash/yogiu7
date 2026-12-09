# Pack probes: cells that need a card row the shipped pack does not carry

A cell in this folder proves something about the ENGINE'S OWN PATH that a table-level test cannot, so it has to
Normal Summon a real card. That card cannot ship: an index above 2046 is a real slot in the pool, and a probe row
in `extra_cards.json` would be a card in the game.

They are the proof of record for the 2026-12-09 ceiling, not a regression net: no corpus pass runs them,
so do not count them as coverage.

So the cells here run against a temporary pack. They are deliberately OUTSIDE the corpus: the harness preflight
reads this directory's parent with a non-recursive listing, so nothing here is validated or counted in a census
run, and no existing cell's behaviour changes.

## Run them

```
GODOT=/path/to/godot game/tests/tools/run_ceiling_3000.sh /path/to/data
```

The script copies `game/` to a scratch directory (`/tmp/ceiling_3000_tree` by default), appends the probe row to
that copy's `extra_cards.json`, and runs both cells on both engines. The tree you invoke it from is not modified.
It prints the pack's `card_id.bin` md5, because a wrong pack does not fail as a pack problem.

Why a copy of the tree and not a copy of the data pack: the harness reads extra rows from
`CardTables.EXTRA_CARDS_PATH`, a `res://` constant inside the tree. A temporary DATA directory cannot carry a row.

## zz_ceiling_3000*.json: the card index ceiling

The probe row is `internal_id 3999` at `index 3000`, a level 4 / 1800 ATK / 1200 DEF / LIGHT monster
(`prop` word built the way `_merge_extra_cards` reads it: DEF/10, ATK/10 << 9, type 17 << 20, level << 25,
attribute << 29). 3999 is free in both tables (base `card_id.bin` and the pack), so the row cannot collide with a
real card: an id that already exists in the pack makes the merge keep the old row's slot and the cell silently
measures that card instead.

Measured 2026-12-09, pack `card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9`:

| constants | result |
| --- | --- |
| `MAX_INDEX 0xffe`, `PROP_INDEX_MASK 0xfff` (commit 0660e622) | 2/2 GREEN on yugi and 2/2 GREEN on joey: `idx=3000`, board `3999@1800`, ATK 1800 / DEF 1200 / level 4 / attr 1, hand emptied |
| `MAX_INDEX 0x7fe`, `PROP_INDEX_MASK 0x7ff` (the old constants) | all 4 cells RED. The merge refuses the row: `internal_id 3999 con index 3000 no se carga: prop() lee el indice con 12 bits (0x7ff) ... El index mas alto que la tabla puede servir es 2047`. The deal then reports `!! UNKNOWN CARD 3999` and `!! BOARD NOT LOADED`, so nothing is measured. |
| `MAX_INDEX 0x7fe` only, mask left at `0xfff` | all 4 cells RED, with the ceiling branch's own message: `el index maximo de esta tabla es 2046`. |

The two red-before rows separate the guards: the mask check fires first when both are old, and the ceiling check
fires on its own when only `MAX_INDEX` is reverted.

The Core cell summons with `core_hand_action` action 0 (the real Normal Summon, `f570450` + `f53a400`); the Joey
cell summons with `joey_hand_action` kind 10 (`f59df40`), because `core_hand_action` is Core-only by construction
(`duel_harness.gd:5514`). `jplay` (`f57edd0`) was tried first on Joey and refused the play (`ret 0, msg 0x4`),
which is why the cell uses the handler a menu pick reaches instead.

The table-level half of the same proof is `game/tests/index_ceiling_proof_test.gd`, which runs headless in CI and
covers `row_index_refusal` + `prop()` without a duel. This folder covers what that one cannot: the engine carrying
the card reference through its own placement path.
