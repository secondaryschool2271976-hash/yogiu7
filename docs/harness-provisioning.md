# Harness data pack

The duel harness will not reach a duel without these files, and they are on this branch at the
paths the engine expects:

```
common/bin/card_id.bin        2,230 bytes  md5 00129527721aa4f71e1d8e5e519029f9
common/bin/card_intid.bin     4,096 bytes  md5 2738c5a0ed9c0447f139fa52b13997f1
common/bin/card_prop.bin      4,460 bytes  md5 3fc4c541323668fbaa27c77395b18c85
common/bin/card_pack.bin      2,230 bytes  md5 dbdaa61dd2ec726bc85e8cbfc567b9eb
common/duel/yugi_image.bin   86,016 bytes  md5 e7c4a51257d1382cf6342e4c1aae3e8d
common/duel/kaiba_image.bin  86,016 bytes  md5 16d254231f52472e1a1f747810873a42
common/duel/joey_image.bin 4,734,976 bytes md5 45816925c5c3295b7836ed0bf0f16364
                           ------------
                           4,920,024 bytes total
```

`yugi_image.bin` is provably the image the engine loads: every run prints
`== ENGINE IMAGE common/duel/yugi_image.bin md5=e7c4a512...` and
`== ENGINE loaded_md5=e7c4a512...`. The three images were extracted from the pck's own
`data/common/duel/` and are byte-identical to what the shipped pack carries; the yugi image
already on this branch was the control that all three come from the same extraction. An
earlier version of this note claimed none of these files was inside `PowerOfChaos.pck`. That
was wrong for the images, which are.

There is a second, independent source for an engine image: `tools/pocx/executable.py` builds one
from a game executable - `duel_image(raw, game)` slices `PROFILES` spans for yugi, calls
`kaiba_image.build(pe)` for kaiba (a module that re-addresses that executable's own tables;
`FUNCTIONS` maps 0x53de80 -> 0x53b790 and hundreds more), and appends `canonical_resources` for
joey. That is an alternative route, not the only one.

## Fetch them

Two commands, from a clone of this repository, into the data directory you pass as `--data`:

```sh
git fetch origin data/harness-data-pack
mkdir -p /tmp/pckdata && git archive FETCH_HEAD common | tar -x -C /tmp/pckdata
```

Or, with no clone:

```sh
git clone --depth 1 --branch data/harness-data-pack --filter=blob:none --sparse \
  <repo-url> /tmp/datapack && cd /tmp/datapack && git sparse-checkout set common \
  && cp -r common /tmp/pckdata/
```

Then run the harness with `--data=/tmp/pckdata`.

## What a fresh box needs

`--data` must point at the pack's `data/` root, not at `common/` plus these files. A box given
only `common/` runs `duel_harness` fine and fails the scene rig with a missing starter deck -
`open_card_effect_test` -> `normal_duel` builds both decks from the game's own deck files, logs
`Mazo original no encontrado: yugi/file/starter_deck.json`, takes `_deck_error_dialog(-1)` and
returns, which reads like a frozen duel rather than a missing file. Nothing in the product is
wrong. The pck's root holds a `data/` directory with the whole tree - `common/`, `yugi/`,
`kaiba/`, `joey/`, `color_keys.json`, `optimization.json`, `voice_manifest.json` and a real
`inventory.json` listing all three games. So: point `--data` at that root, and do not hand-write
`inventory.json` - the pack ships a real one, and a hand-written stub is a way to hide the fact
that the rest of the tree is missing.

The harness scene itself does not need the deck files; that is why cells can run clean while the
scene rig cannot deal a hand.

## Why this file exists

The data is the original game's own files. It lives on a branch of this private repository and
is deliberately **not** published as a public release asset.

## Message-id prompts cannot be measured in the harness

A duel prompt that names a message id renders as an empty box here, and the pack cannot fix
that: `pocx dialogs` needs `common/bin/dlg_indx<E>.bin` + `dlg_text<E>.bin` for E in (spa, eng,
fra, ger, ita, jpn) to write `common/db/dlg_<lang>.json`, and this pack carries only
`common/bin/card_id|card_intid|card_pack|card_prop.bin` plus the three duel images. The shipped
APK's `assets.sparsepck` carries no data tree at all (0 hits for `dlg_indx`, `dlg_text` and
`common/bin/`), so the two binaries per language are only recoverable from the original import
that produced the card bins. Until they land on this branch, read the dialog struct instead of
its text (`dialog_open["msg"]`, `dialog_open["tribs"]`); literal prompts render fine.
