# Patch-pack updates: small releases over the shipped base

Written 2026-12-14. Phase 1 (mechanism proven on our own build). Phase 2 (signing, CDN manifest,
chunked download, update dialog) is not built yet.

## The problem, in bytes

Every release ships as a 127,715,645-byte APK (`PowerOfChaos-v1.9.8.apk`, release `latest-build`).
A one-line fix costs a tester the whole download. The reference implementation the owner sent uses a
base content pack plus a patch pack of only what changed: their live update is 3,147,584 bytes over
a 308 MB base.

## What Phase 1 measured

Two real commits: base `55c461e` (release 1.9.7) and target `f93e989` (release 1.9.8). Both built
with the shipping Android preset, both at the same absolute build path, plus the `PatchBoot`
autoload on both sides (it ships in the APK, so it is in the base).

| | bytes |
|---|---|
| full APK the player downloads today | 127,715,645 |
| **patch from 1.9.7 to 1.9.8** | **638,812** (0.50% of the APK) |
| of which compiled scripts (4 `.gdc`) | 615,608 |
| of which engine bookkeeping (uid cache + 4 exported `.scn`) | 21,866 |
| of which version stamp (`build_info.json`, `build_version.txt`) | 267 |

4 files of real code changed in that range (`core/mobile_pointer.gd`,
`duel/core/custom_card_effects.gd`, `duel/core/duel_port_d.gd`, `scenes/duel/replay_viewer.gd`),
all of them compiled scripts, which is what the reference's 82 compiled scripts look like too.

## How a patch is built

`tools/patch/make_patch.py --base <base.pck> --target <target.pck> --base-apk-version N
--patch-version N --notes "<one Arabic line>" ...`

1. Both sides are exported from the tree by `tools/patch/build_export.sh`, which does what
   `tools/android/build_apk.py` does (same ignore list, same Android-only project settings, same
   `build_info.json`).
2. The diff is taken from the two artifacts, never from git: every file whose sha256 differs, plus
   every new file, goes in. `pck.py` reads the pack index.
3. **Both sides must be built at the same absolute path.** The export writes the build path into 5
   bookkeeping files (4 `.godot/exported/*.scn` node ids, `uid_cache.bin`); at the same path the
   export is byte-identical run to run (measured: sha256 `ec146b93...` twice), at different paths
   those 5 differ and every patch would carry ~22 KB of noise.
4. `project.binary` is never patchable: project settings are read before a patch can mount, so a
   release that changes an autoload, the renderer or a feature tag needs a full APK. The tool
   reports it instead of shipping a file that would look applied and do nothing.
5. A release that **removes** a resource cannot travel as a patch (a mounted pack can replace and
   add, not delete). `make_patch.py` refuses and names the files.
6. `--notes` is required and lands in the manifest: it is the one-line Arabic description the update
   dialog shows the player. No placeholder, no default.

## Client side: `game/autoload/patch_boot.gd`

- **First autoload in `project.godot`**, and it mounts in `_init`, not `_ready`. Measured
  2026-12-14: with the mount in `_ready` the patch was mounted (`FileAccess` saw the new `.gdc`) and
  the game ran the **old** script, because every autoload is instantiated before the first `_ready`
  and `game.gd`'s `preload("res://core/mobile_pointer.gd")` had already cached it. A patch that
  mounts and does not change the code is the worst failure mode: the log says yes.
- Reads `user://patch/current.json` (manifest) and `current.pck`. **No manifest, no writes, no
  timer: the base path is untouched.**
- Gates, in order: manifest readable -> `base_apk_version` equals this build's
  `res://build_info.json` `android_version_code` -> pck sha256 equals the manifest -> mount with
  `replace_files=true`.
- **Watchdog**: a counter of consecutive unconfirmed boots. The counter is incremented at mount and
  cleared by a grace timer once the game is still alive (`--patch-grace=` overrides for tests). At
  `MAX_FAILED_BOOTS` (2) the patch is moved to `user://patch/quarantine/<stamp>/` and the game boots
  the base. The check runs **before** mounting, so the boot that retires a bad patch is not another
  broken boot.
- **Skip to offline**: with no patch, a refused patch, or a quarantined patch, the game is exactly
  the base build. Nothing in the offline path depends on a patch existing.

## Proven 2026-12-14 (all headless, Godot 4.7.2, on the exported base pack)

| proof | result |
|---|---|
| base only, no patch | `mobile_pointer.gdc` sha256 `9d2b8d5b…` (147,328 B), no `DRAG_SLOP`, 20 px drift-then-release taps **0** |
| base + patch | `mobile_pointer.gdc` sha256 `71f41d4b…` (147,800 B), `DRAG_SLOP=24.0`, 20 px drift-then-release taps **1** |
| controls on both runs | plain tap and 12 px jitter still tap; a 40 px drag still drags and does not tap |
| patch built for another APK | refused: `base_version_mismatch want=97250233 have=97246675`, boots base |
| one byte flipped in the pck | refused: `sha256_mismatch` |
| a patch that kills the boot | boots 1 and 2 die (`rc=1`, counter 1 then 2), boot 3 quarantines it and boots base (`rc=0`), boot 4 boots base |
| same base + same patch | same bytes: the patch pck sha256 is the manifest's `patch_sha256` |

The probe is `game/tests/patch_probe/patch_probe.gd`, run out of the pack:
`godot --headless --main-pack base.pck res://tests/patch_probe/patch_probe.tscn -- --mobile-controls=true --patch-dir=<dir>`

## Signing key: where it lives, and what to do when it must change

Nothing about the private key is in this repository, and nothing may be:

- **Private half**: a GitHub Actions secret (`PATCH_SIGNING_KEY`, RSA-2048, PEM) used only by the
  workflow step that signs the manifest; the owner keeps an offline copy in his vault. It never
  appears in a commit, a workflow file, an artifact, a log or a build cache.
- **Public half**: `res://patch_public_key.pem`, shipped inside the APK, used by the client to check
  `patch_signature` over the manifest (Phase 2).
- **Rotation**: a new key pair is generated, the new public half ships in the *next full APK*
  (patches cannot carry it: the client reads it before any patch mounts), and from then on manifests
  are signed with the new key. Until every player is on a build carrying the new public key, the
  signing step emits both signatures. A key is retired only after the last install on it is
  unsupported. If a private key is ever exposed, the answer is a new key plus a full APK, and the
  old key stops signing immediately.

## Not built yet (Phase 2)

Signed manifest, CDN fetch, 256 KiB chunks with Range resume and per-chunk sha256, the update
dialog (byte count next to the percentage, skip-to-offline, the per-release description line),
storing the patch in app storage, and marking the boot confirmed from the launcher's ready signal
instead of the grace timer.
