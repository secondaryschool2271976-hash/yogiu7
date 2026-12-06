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
