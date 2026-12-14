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

## Phase 2, in progress

### Boot confirmation is the launcher's ready signal, not a clock

`PatchBoot` no longer confirms a boot with a timer. It listens for the boot screen finishing: the
first node whose script is `launcher.gd`, `launcher_android.gd`, `content_setup.gd` or
`android_content_setup.gd` fires `_confirm_boot()`, and `state.json` records which screen it was.
Measured 2026-12-14: a good patch mounts and is confirmed by
`res://scenes/launcher/content_setup.gd` with the counter back to 0; a patch that kills the boot
before the launcher (`scenes/boot/boot.gd` replaced by a script that calls `quit(1)`) dies on boots
1 and 2 (counter 1 then 2) and boot 3 quarantines it and boots base.

The caveat this measurement produced: the launcher ready signal proves "the game reached the
launcher". A patch that breaks something after it (a duel screen, a card list) is not a boot
failure and the watchdog will not see it. `--patch-grace=<seconds>` still exists as a test hook only.

### The dialog

`game/scenes/launcher/update_dialog.gd`. Title, the release's own one-line description, a progress
bar, the byte count next to the percentage (`100%   623.8 KB / 623.8 KB`), a status line and
`تخطي للعب الأوفلاين`. Rendered and inspected 2026-12-14 at 1280x720 (`update-dialog.png`): Arabic
shapes and reads right to left with the game's own UI font, nothing clipped, the bar is full at 100%.

It is not wired to a download yet: there is no host and no signed manifest, and building against a
host nobody has chosen would be inventing a dependency. `present(notes, total_bytes)` and
`set_progress(done, status)` are the whole interface it needs.

### What an asset week costs (measured file sizes, estimated patch)

No release in the history from 1.8.10 to 1.9.8 changed a single file under `game/assets`, so the
638 KB figure is not a best case for this project: it is the actual shape of every recent release.
For a week that does move art, these are the exported sizes inside the real 1.9.7 pack:

| change | what the patch carries | bytes |
|---|---|---|
| one duel background | its `.ctex` (VRAM-compressed at import, bigger than the source) | 2,277,300 (joey) / 1,854,090 (kaiba) / 1,187,860 (yugi) |
| one card back | its `.ctex` | 909,748 to 1,594,364 |
| one voice line | its `.mp3str` | 30 KB to 4.4 MB |
| the card database | `extra_cards.json` | 2,407,029 |
| **any card art** | **`arabic_cards.zip`, because the art is one 24,965,158-byte file** | **24,965,158** |

So: a code week is ~0.6 MB, a texture week is 1-3 MB, and a card-art week is ~25-28 MB. The zip is
the one thing that would make a patch look like a small APK, and the fix is not in this pipeline: the
card art has to stop being a single archive (or the builder has to diff inside it) before a card-art
release is cheap.

Base pack inventory for reference (91,864,742 bytes of file data): textures 28.1 MB, compiled scripts
19.5 MB, card zip 25.0 MB, card JSON 5.1 MB, audio streams 4.6 MB, shaders/fonts/other 9.5 MB.

### Signing the manifest

`make_patch.py --sign-key <private.pem>` signs a fixed line list, not the JSON, so the bytes do not
depend on either language's number or key ordering:

```
patch-pipeline/v1
<patch_version>
<base_apk_version>
<target_apk_version>
<patch_size_bytes>
<patch_sha256>
<sha256 of the notes string, utf-8>
```

RSA-2048, PKCS#1 v1.5, SHA-256. The client rebuilds those lines from the manifest, verifies with the
public key shipped at `game/core/patch_public_key.gd` (`CryptoKey.load_from_string(pem, true)` - the
`true` matters: without it Godot tries to parse the PEM as a private key and fails), and refuses to
mount on any failure. Measured 2026-12-14: a correctly signed manifest mounts and is confirmed by the
launcher; a manifest whose `notes` was edited after signing, a manifest with no signature, and a
manifest with a corrupted signature all give `mounted=0 reason=signature_invalid`.

The public key is read from the base pack before anything is mounted, which is why **a patch cannot
carry a new public key**: rotating means shipping a full APK.

### The notes field refuses jargon

`--notes` is required and validated: it refuses an empty value, more than one line, more than 200
characters, a hex literal (`0xaa`), a commit sha or long hex run, a file path or source file name,
an identifier with underscores (`custom_card_effects`), and a string with no non-ASCII character (an
untranslated note). Measured: the 1.9.8 note passes; `وضع البطاقة في منطقة 0xaa`, `res://core/x.gd`,
a 40-hex sha, `custom_card_effects` and an English-only line are each refused with the reason named.

### The fetch, and the host that will not always resume

`game/autoload/patch_fetch.gd` reads the manifest from the same `update-feed` branch the version
check already uses, then downloads the patch in 256 KiB Range requests, verifying each chunk's
sha256 as it lands, resuming from a partial file, and verifying the whole file at the end. When the
server does not honour Range - raw.githubusercontent is a file host, not a CDN - the chunk comes back
as a plain 200 or short, and the download falls back to one full request in the same turn. A bad
whole-file hash restarts once from zero and then refuses.

Measured against a local server, 2026-12-14 (patch 878,440 bytes, 4 chunks):

| case | what happened |
|---|---|
| fresh download | 4 Range requests 0-262143 … 786432-877515, installed |
| partial file of 2 chunks | resumed at 524288, only 2 requests, installed |
| server ignores Range | chunk got 200, fell back to a full download, installed |
| corrupt bytes on the wire | chunk hash failed, full download, whole-file hash failed, one restart, refused, nothing installed |

`raw.githubusercontent` itself has not been exercised: the fallback exists because it is the
documented risk, not because it was observed there.

### Card art is a separate decision

Making a card-art release cheap is **not** a pipeline change: the art is one 24,965,158-byte zip and
a mounted pack replaces whole files, so the fix is to stop shipping the art as a single archive (or
to diff inside it), and that is a decision for the owner, not something this builder can paper over.

## Not built yet (Phase 2)

Wiring the fetch to the real `update-feed` URL (the code path is proven against a local server),
publishing the manifest and the patch to that branch, storing the private key as the GitHub Actions
secret, and running any of this on a phone.
