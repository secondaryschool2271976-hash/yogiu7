# Harness data pack

The duel harness will not reach a duel without five data files, and **they are not inside
`PowerOfChaos.pck`, not inside the edition3 APK, and not in any commit on any branch's
tree.** Four separate lanes have unpacked one or both to prove that, so do not repeat it.

They are on the branch `data/harness-data-pack`, at the paths the engine expects:

```
common/bin/card_id.bin        2,230 bytes  md5 00129527721aa4f71e1d8e5e519029f9
common/bin/card_intid.bin     4,096 bytes  md5 2738c5a0ed9c0447f139fa52b13997f1
common/bin/card_prop.bin      4,460 bytes  md5 3fc4c541323668fbaa27c77395b18c85
common/bin/card_pack.bin      2,230 bytes  md5 dbdaa61dd2ec726bc85e8cbfc567b9eb
common/duel/yugi_image.bin   86,016 bytes  md5 e7c4a51257d1382cf6342e4c1aae3e8d
                            -----------
                            99,032 bytes total
```

`yugi_image.bin` is provably the image the engine loads: every run prints
`== ENGINE IMAGE common/duel/yugi_image.bin md5=e7c4a512...` and
`== ENGINE loaded_md5=e7c4a512...`.

## Fetch them

Two commands, from a clone of this repository, into the data directory you pass as
`--data`:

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

## Why this file exists

The data is the original game's own files. It lives on a branch of this private
repository and is deliberately **not** published as a public release asset.

## What this pack is not

This branch is a **yugi-only** pack: the five files above and nothing else. A box that fetches
only these can still run cells that go green while measuring something nobody asked for. Three
failure modes, each observed in a real run on 2026-12-06, each of which reads like a product
defect and is a missing file:

1. **No `common/db/cards.json`.** The engine card table cannot load, so the pre-flight falls
   back to the JSON catalogs and prints
   `== PRE-FLIGHT CARD SOURCE catalogs, 1572 ids (engine tables not reachable: base (/tmp/pckdata/common/db/cards.json))`.
   Every PF12 reject in that run - 79 of them - comes from that fallback. They are not a
   regression. Ship `common/db/cards.json`, or read the 79 as the fallback they are.

2. **No `inventory.json`.** `Paths.has_data()` is a `file_exists` on it, so the product prints
   `UNKNOWN/UNAVAILABLE GAME ID 'yugi' ... falling back to yugi - this run is NOT yugi` and
   duels something nobody asked for. That line means "missing file", not "broken game".

3. **No `common/duel/kaiba_image.bin`.** Only the yugi image ships. A kaiba run gets
   `== ENGINE IMAGE common/duel/kaiba_image.bin md5=MISSING` and
   `== ENGINE loaded_md5=d41d8cd98f00b204e9800998ecf8427e` (the md5 of an empty file), and the
   harness then reports `!! MODE MISMATCH: requested kaiba but the engine loaded
   yugi_image.bin ... this run is NOT kaiba`. **A kaiba cell run from this pack alone is not a
   kaiba run.** Until the pack carries the kaiba image, treat every kaiba result as unmeasured
   and say so in the report rather than quoting the cell.

One more that is not about the data, but bites the same fresh box: the **scene rig**.
`SaveData.data` is `{}` at `save_data.gd:14` until `load_or_create()` runs, and
`load_or_create` is called from the launcher scenes, not from the harness scene. A rig that
goes straight to `Game.choose_rival_deck` reads `data["collection"]` on the bare dictionary and
throws `Invalid access to property or key 'collection'`. The harness path
(`duel_harness.tscn`) never hits it, which is why cells run clean while the scene rig cannot
deal a hand. The fix belongs in the rig - call `SaveData.load_or_create()` before any deck
choice - not in `save_data.gd`, which is correct as written: `_new_game()` always includes
`"collection"`.
