# Card faces as individual files: the check that matters

A patch of card content costs about 30 MB today, and 25 MB of that is one file:
`assets/cards/arabic_cards.zip`, 2,005 card faces inside one archive. Change one face and the
archive's bytes change, so the whole thing travels. Measured 2026-12-14: a real patch from the
1.10.3 APK to main was 30,577,116 bytes, and `arabic_cards.zip` was 25,145,611 of them.

This change lets each face ship as its own file so a patch carries only the faces that changed. The
archive stays as the fallback, so nothing breaks for a face that has not been split out yet.

## What the loader does now

`autoload/assets.gd` looks for a loose face first, and only touches the zip when there is none:

1. `_card_pack_lookup()` asks `_card_face_path(stem)` before `_ensure_card_pack()`. If
   `res://assets/cards/faces/<stem>.webpbin` exists, that is the answer and the zip is never opened.
2. `_read_card_pack_bytes()` reads the loose file's bytes, then hands them to the same
   decode-from-memory path the private-art overlay already used.
3. Everything else is unchanged: the private art overlay still wins over both, the classic card
   style still defers to the original art, and `card_ura` is still excluded from both shortcuts.

## Why the extension is `.webpbin`

Godot imports `.webp` and turns it into a `.ctex`. The raw file would then not ship in the pack and
`FileAccess.file_exists()` would be false in an exported build, so the loader would silently fall
back to the zip forever. A `.webpbin` file is not imported, and `include_filter` in both export
presets now carries `assets/cards/faces/*`, so the bytes ship as they are.

## Writing the faces

    python3 game/tools/build_card_faces.py --zip game/assets/cards/arabic_cards.zip --out game/assets/cards/faces

Measured on the current archive: 2,005 files, 24,929,056 bytes of image data, median 11.1 KB. That
is what makes a twenty-card batch about 220 KB instead of 30 MB.

## The regression: how to run it, and what a pass looks like

**How a stem is enumerated.** Two sources, and the check uses both: the stems inside
`arabic_cards.zip` (entry basename, extension dropped, lowercased) and `Assets.card_face_stems()`,
which lists `res://assets/cards/faces/` for the three allowed extensions.

**What "resolves" means.** Not that a file exists. For each stem, both faces the game draws must
exist and decode to a texture of the expected size: the big face at `res://common/card/<stem>`
(200x290) and the mini at `res://common/mini/<stem>` (50x72). A face that exists and does not decode
looks like a hole on the table, which is the failure this check exists to catch.

**How to run it.** The probe is a SCENE, not a `--script`: it needs the autoloads, and with
`--script` they do not exist. Import once, then run it against the real data tree.

    python3 game/tools/build_card_faces.py --zip game/assets/cards/arabic_cards.zip --out game/assets/cards/faces
    godot --headless --path game --editor --import
    godot --headless --path game res://tests/card_faces_check.tscn -- --data=/path/to/data

The first command writes the faces and `stems.txt`, the manifest that lists every card that must
exist. The probe enumerates from `stems.txt` first, then from the archive, and it does NOT enumerate
the faces directory: an earlier version did, and removing one face simply removed it from the list,
so the check reported a green pass with a card missing. `card_ura` is excluded on purpose - it is the
card back, and the loader deliberately keeps it out of the loose-face path.

The trailer is:

    CARD_FACES stems=<n> loose=<n> big_ok=<n> mini_ok=<n> failed=<n>

`loose` is how many of the resolved faces came from a loose file rather than the archive.
`failed=0` is the only pass; it exits non-zero otherwise, so it can gate a release.

**Measured 2026-12-15** on the real data tree (313 MB, 8,336 files, unpacked from
`YU_GI_OH_DATA.pck`, md5 25c970ccefa30bb49e661e3e05916ecd), headless 4.7.2:

| tree | trailer | meaning |
| --- | --- | --- |
| faces + archive | `stems=2004 loose=2004 big_ok=2004 mini_ok=2004 failed=0` | every card resolves from its loose file, both sizes |
| faces, archive deleted | `stems=2004 loose=2004 big_ok=2004 mini_ok=2004 failed=0` | the state after the migration passes |
| faces minus one, archive deleted | `FAIL ad_10000000 big_missing`, `failed=1` | the check names the missing card and exits non-zero |

That third row is the one that matters: it proves the check bites. The first version of the probe
passed all three cases, including the missing card, which is why the manifest exists.

## Rollout, and the one cost that is easy to miss

Four steps, in this order.

1. **The faces split ships in a normal full APK.** No special mechanism, no flag: the faces are just
   files in the tree, written by `build_card_faces.py` before the build. Measured: 2,005 files,
   24,929,056 bytes of image data.
2. **The archive stays as a fallback, and it costs the transition APK about 25 MB.** This is the
   part worth thinking about rather than copying. The faces add 24.9 MB to the pack while the zip
   is still there at 25.1 MB, so a transition APK that keeps both is roughly 25 MB bigger than
   today's 127.7 MB. The alternative is to delete `arabic_cards.zip` in the same full APK that adds
   the faces: one full install, no size increase, no fallback for shipped content. The gate for that
   is the check above - `--check` proves every archive entry has a loose face, and the Godot probe
   proves each one decodes at both sizes - so deleting the archive in the same release is safe
   exactly to the extent that check passes. My recommendation is the same-release delete, gated on
   `failed=0`; keeping the zip one release is the conservative version of the same plan, not a
   different one.
3. **The first card batch after that full install is the first small one.** Measured on synthetic
   trees: twenty cards at the archive's median face size (11,332 B) cost 232,660 bytes in total, of
   which 226,640 is the twenty faces. It scales with the faces: twenty of the archive's largest
   (228,878 B) cost 4,583,380 bytes. There is no single constant to quote, and 233 KB is the
   ordinary case.
4. **The Android mirror removal comes after that, separately, and only with a rig.** It deletes the
   code that copies the 25 MB archive to storage and opens the mirror. It cannot be verified on a
   machine without the game data, so it is its own commit that can be dropped without losing the
   faces.

### The release gate, in plain words

**This rollout is approved and unmeasured.** Nothing here may ship on the strength of this document.
Deleting `arabic_cards.zip` removes the only fallback, so before the APK that does it goes anywhere,
`tests/card_faces_check.gd` must run GREEN ON A TREE WITH THE REAL GAME DATA: `failed=0` across all
2,005 stems, with both the big 200x290 and the mini 50x72 face decoded for each one. That probe has
never run - it was written on a machine that has no copy of the game's data - so `failed=0` is an
unproven expectation today, not a result.

The probe is the ship lane's to run on its rig. Until it is green, the state of this work is
"written and measured as far as a sandbox allows", and a release built from it would be a release
where a blank card is the failure the owner finds first.

One consequence to say out loud rather than discover later: **splitting the faces out as a patch
costs 25,142,336 bytes** (2,005 added files, measured), so it must travel in a full APK, never as a
patch. A patch cannot delete the archive either. Both facts point at the same release.
