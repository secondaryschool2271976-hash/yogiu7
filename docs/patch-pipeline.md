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
7. **A patch REPLACES the previous patch; it does not layer on it.** A client mounts exactly one
   patch over the base, so every patch must be a FULL DIFF FROM THE BASE - which is why the target is
   always a full export of the tree and never a diff against the last patch. The obvious assumption,
   that patch 11 sits on top of patch 10, would produce a patch that silently removes everything
   patch 10 added: the files patch 10 carried are absent from a diff taken against it, and the mount
   has no memory of them. Measured 2026-12-16: patch 10 is live on base 97361034 with 38 files, and
   patch 11, built as a full diff of the tree against that same base, covers ALL 38 of them - checked
   path by path against the live manifest, not assumed from the file count.
   The corollary for the reader: never hand-edit `current.pck` to "add" a fix on top of an installed
   patch, and never build a patch whose base is a patched install rather than the shipped base.

8. **A patch ships the WHOLE delta from the base, so any commit that lands between verification and
   dispatch is in the patch.** The base is fixed; the target is a ref, and a ref moves. `--ref main`
   names a branch, not a tree, so a dispatch an hour after the verification builds a tree nobody
   verified. Measured 2026-12-16: a patch verified on target `f5cc339` was 11,111,416 B / 84 files;
   the same build against main 39 commits later was 11,111,704 B, and the only file whose bytes
   moved was `duel/core/custom_duel_ops.gdc` (`2ec397b2`, a special-summon position change, landed
   4h53m after the base was cut) - an engine change reaching a 2.1.6 base inside a patch whose notes
   line is about deck refusal, with nothing in the manifest saying so.
   **The control: pin the target to a tag at verification time, never to a branch that keeps
   moving.** Verify the tree at the tag, dispatch with `--ref <tag>`. GitHub workflow dispatch takes
   a branch or tag name and nothing else - a 40-character commit SHA is not a documented `--ref`
   value and there is no dry run, so the first test of a bad ref is a failed dispatch on the live
   feed. If no tag can be created, re-verify the tree you are actually about to dispatch, and say in
   the report that the target moved.
   Two smaller things this depends on. The base's tree is what the base pack says it is, not the
   commit that was HEAD when the asset was uploaded: the pack carries `build_info.json`, and the
   release asset for `base-97361034.pck` was uploaded at 11:27 while the pack inside it is 2.1.6
   built from `37fbd9ee` - reading the upload time as the base's tree understated the delta by 226
   commits. And the diff cannot be read off `.gdc` bytes across pipelines: inside one build pipeline
   an unchanged script exports byte-identical (measured: `normal_duel.gdc` and `duel.gdc` match
   exactly across two exports), which is what makes a differing file a real signal.

9. **The pack is not byte-reproducible across build machines, so a pack hash is not a build
   identity.** Measured 2026-12-16 on patch 11: the same commit (`f5cc339`) built on CI and built
   here gave 84 files with every one of the 79 under `game/` byte-identical, but five bookkeeping
   entries differed - four `.godot/exported/133200997/export-<hash>-*.scn` files, each differing in a
   single 8-byte node id, and `.godot/uid_cache.bin` (70 bytes, entry ordering) - so the served pack
   hashed `f7c5d33b...` against `0b22bb5d...` built here, at the same 11,111,416 bytes and the same
   43-chunk split. Same tree at the same absolute path, built twice, IS byte-identical (measured
   2026-12-14, sha256 `ec146b93...` twice), so the variance is the build path/machine, not the
   source.
   The consequence for rule 8: pinning the tag pins the tree, not the bytes. Verify the SERVED pack
   by content - compare every file under `game/` path by path against the verified build, and
   confirm the strings or handlers you tested are present in the served bytes - and treat the
   manifest's `patch_sha256` as a transport check (the served file matches its own manifest), never
   as proof that the served pack is the pack you tested. A real build-identity hash would have to be
   a content digest over sorted `(path, sha256)` pairs, which the manifest does not carry today.

10. **A patch for a new base gets its own name; the generic manifest stays on the base it already
   serves** (2026-12-31). The client asks `patch_manifest-<code>.json` first and falls back to
   `patch_manifest.json` ONLY on a confirmed 404 (`patch_fetch.gd:126-132, 184-235`), so a per-code
   file is the way to serve one base without moving what every other base reads. Before this rule,
   the only way to publish a patch was to overwrite `patch_manifest.json`, which moves the base for
   every player at once - and `check_feed_base.py` refuses a dispatch whose declared base is not
   already the feed's, so a new base could not be served at all without that move.
   `patch-release.yml` now takes `publish_targets`: `single` (the old behaviour, generic manifest,
   the base-agreement rule unchanged) or `per-code` (writes only
   `patch_manifest-<base_apk_version_code>.json`, and its publish step proves the generic manifest is
   byte-identical to `origin/update-feed` before it commits).
   What this costs the reader: a published per-code file is AUTHORITATIVE for that one base with no
   fallback afterwards - a per-code manifest that is malformed, wrongly based or stale stops that
   base from being offered anything else, silently, because a rejected manifest looks exactly like
   "no update" in the UI. Publish per-code files only from the run that cut them, never by hand, and
   remember the number is per base: the same patch number on two bases is two different deliveries.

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

**The writer is a hand append, and that matters.** `HTTPRequest.download_file` truncates its target
file instead of appending (measured by another lane on 2026-12-14: a 500-byte file, then
`Range: bytes=0-2047` through `download_file`, ended at exactly 2048 bytes with the 500 gone). A
resume built on `download_file` would look like a resume - right final bytes, right request count -
while re-downloading everything from zero. This fetch never uses it: `_get_bytes()` issues
`HTTPRequest.request()` with a `Range` header and `_append()` writes with `FileAccess` +
`seek_end()` + `store_buffer()`. The test now asserts bytes served by the server, not requests:
resuming an 878,440-byte patch from a 524,288-byte partial served **354,152 bytes** (878,440 -
524,288) in 2 requests, and the installed file has the same sha256 as a fresh download. A truncating
writer would have served 878,440. Do not "simplify" that writer to `download_file`.

**Range survives the release redirect on the real host.** Measured by another lane on Godot 4.7.2
against `github.com/.../releases/download/latest-build/...`: `RESULT_SUCCESS`, HTTP 206, 1024 bytes,
`accept-ranges: bytes`, `content-range: bytes 0-1023/127649166`. The header is carried across the
302 - and the redirect target is signed and expires in about an hour. So a resuming client must
re-request the **stable** `github.com` URL on every attempt and never cache the resolved target; this
fetch always uses `manifest.patch_url`, which is the stable URL, so a resume an hour later is still
valid.

`raw.githubusercontent` itself has not been exercised by this pipeline: the fallback exists because
it is the documented risk, not because it was observed there.

### Card art is a separate decision

Making a card-art release cheap is **not** a pipeline change: the art is one 24,965,158-byte zip and
a mounted pack replaces whole files, so the fix is to stop shipping the art as a single archive (or
to diff inside it), and that is a decision for the owner, not something this builder can paper over.

## Not built yet (Phase 2)

Wiring the fetch to the real `update-feed` URL (the code path is proven against a local server),
publishing the manifest and the patch to that branch, storing the private key as the GitHub Actions
secret, and running any of this on a phone.

# Runbook: running this pipeline

Written for someone who has never seen the pipeline. Everything here was measured on 2026-12-14
unless it says otherwise.

## What is in the branch

Branch `patch-pipeline`, three commits off `main` at `90795a0`:

| commit | what it adds |
|---|---|
| `116587813b` | the mechanism: `game/autoload/patch_boot.gd` (mount, version gate, sha256, boot watchdog), `tools/patch/` (diff two exports, write a patch pck and its manifest, stage and export at a fixed path), `game/tests/patch_probe/` (measures a mounted patch by gesture), `docs/patch-pipeline.md` |
| `f44d06c0` | boot confirmation on the launcher's ready signal instead of a timer, `game/scenes/launcher/update_dialog.gd`, the asset-week measurements |
| `72555aa7` | signed manifest, `game/core/patch_public_key.gd`, `game/autoload/patch_fetch.gd` (chunked download with resume and fallback), the notes guard |

Nothing here changes an existing build file except one line in `game/project.godot` (two autoloads).
The Android/Windows export presets, the workflows and `tools/android/build_apk.py` are untouched.

## One-time setup

1. **The signing key.** RSA-2048. The private half becomes the GitHub Actions secret
   `PATCH_SIGNING_KEY`; the public half is `game/core/patch_public_key.gd`, which ships in the APK.
   The public half must match the secret, or every patch is refused with `signature_invalid`.
   Generating it: `openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out
   patch_signing_key.pem` then `openssl pkey -in patch_signing_key.pem -pubout -out
   patch_signing_public.pem`. Paste the private PEM into the secret field as-is, including the
   `-----BEGIN PRIVATE KEY-----` lines. Check the fingerprint of what landed in the secret against
   `openssl pkey -pubin -in patch_signing_public.pem -outform DER | sha256sum`.
2. **The host.** The manifest and the patch live on the `update-feed` branch, the same branch the
   version check reads `android_update.json` from. Nothing to set up: it is a branch in this repo.
3. **One full APK carrying the two autoloads and the public key.** No patch can be mounted by a
   build that does not have `PatchBoot`, and no patch can bring a new public key. The first APK
   after this lands is a known test: if it does not boot, revert the commits.

## Two traps that cost a key each

- **The vault cannot carry this key.** `tools vault create --password-path` refuses a value over
  128 characters, and a PKCS#8 RSA-2048 PEM is 1700 bytes (its DER base64 is ~1624). No encoding
  fits.
- **`tools vault create --password-path` deletes the file it was given even when it refuses it.**
  Measured twice on 2026-12-14: it destroyed a 1704-byte key, and on the retry with four parts it
  destroyed the whole directory including the parts. Two key pairs were lost that way. Do not use
  the vault as the hand-off path for a private key without testing on a throwaway file first.
- Godot trap: `CryptoKey.load_from_string(pem, true)` needs the `true`. Without it Godot parses the
  PEM as a private key, fails, and every patch is refused.

## Making a release

1. **Build both ends at the same absolute path.** `tools/patch/build_export.sh <worktree> <fixed-path>
   <out-dir> <version-name> <version-code> <shipping|proof>` for the base commit and for the target
   commit, both with the same `<fixed-path>`. Different paths change 5 bookkeeping files and add
   ~22 KB of noise to every patch.
2. **Write the note.** One line, Arabic, what the player gets. `make_patch.py` refuses an empty note,
   a second line, more than 200 characters, a hex literal (`0xaa`), a commit sha, a file path or
   source file name, an identifier with underscores (`custom_card_effects`), and a note with no
   non-ASCII character. The reason is simple: this string is rendered in front of every player, and
   the first commit subject pasted into it shows a memory address to a child.
3. **Build the patch:**
   `python3 tools/patch/make_patch.py --base <base.pck> --target <target.pck>
   --base-apk-version <code of the installed APK> --target-apk-version <code of the new APK>
   --patch-version <n> --out patch-<n>.pck --work <new dir> --godot <godot 4.7.2>
   --sign-key <private.pem> --notes "<the line>"`
   It prints the changed files, the size, the chunk count and the share of the APK, and writes
   `patch-<n>.pck.json`. It refuses to ship `project.binary` (project settings are read before a
   patch can mount) and refuses a target that is missing files the base has (a mounted pack cannot
   delete a file).
4. **Publish** `patch-<n>.pck` and `patch-<n>.pck.json` (renamed to `patch_manifest.json`) to the
   `update-feed` branch, and set `patch_url` in the manifest to the patch's raw URL. Do not publish
   the manifest before the patch: a client that reads a manifest whose patch is missing fails the
   download and keeps playing the base.
5. **Check from the client side**, not from the publishing script: read the manifest URL back and
   compare `patch_version`, `patch_sha256` and `patch_size_bytes` with the files you uploaded.

## Promoting a full APK, and the base it moves

A full APK build does not take its version code from `export_presets.cfg`. `build-android.yml`
computes it from the clock (`Max(1000 + run_number, UtcNow - 1700000000)`), so every full build
stamps a new code, and publishing it moves the base every patch in the feed is cut against. A patch
left pointing at the old code is not a stale file: `patch_fetch` refuses it with
`base_version_mismatch`, does not retry that reason, and the status panel has no line for it, so
the player is told «مفيش تحديث جديد مستني.» while nothing will ever mount. That is the outage this
sequence exists to prevent, and it is silent.

The order, and each step is the gate on the next:

1. **The guard is in place.** `patch-release.yml`'s step "The patch base must be the code the
   published APK carries" runs `tools/patch/check_feed_base.py` on every patch dispatch. It reads
   `version_code` out of the published APK's own `assets/build_info.json` - the file the client
   reads, `game/core/build_info.gd` - compares it with `ANDROID_RELEASE.json` beside it, with the
   feed's `base_apk_version`, and with the `base_apk_version_code` the dispatch declares, and exits
   1 naming every operand that disagrees. Measured 2026-12-20 on real artifacts, not on a unit
   test: green on `latest-build`'s APK (bytes 97625074, feed 97625074, declared 97625074, exit 0),
   and red on the 2.3.9 test APK against the same feed (bytes 97693175: "the feed offers patch 55
   for base 97625074, but this APK carries 97693175", exit 1). The PC side reads the same field out
   of the served PC pack's `build_info.json` in `patch-release-pc.yml`.
2. **Promote the build.** Publishing the APK is the step that moves the base. Nothing else does.
3. **Re-cut the patch line against the NEW code as part of publishing that APK**, not as a later
   chore: take the code out of the promoted APK's `build_info.json` and build the patch whose
   `--base-apk-version` and `--target-apk-version` are that code, published as `patch_version` + 1.
   A patch does not advance `version_code` (see the KNOWN SIMPLIFICATION at the top of
   `patch-release.yml`), so the code stays put until the next full APK.
4. **Do not publish a per-code manifest that points at a patch built for a different APK.** The
   client asks for `patch_manifest-<code>.json` first (`patch_fetch.gd`), and an install served a
   patch for a base it does not have is the same silent refusal with a friendlier filename.

Skipping step 3 is the outage. Skipping step 1 means nobody finds out until a player does.

## A patch cannot delete a file, so every exclusion has a one-release delay

A mounted pack can add and replace files; it cannot remove one, and `make_patch.py` enforces that -
it refuses a target that is missing files the base ships, with "a release that removes resources
needs a full APK (or a tombstone mechanism)". Measured 2026-12-20: adding `tools/*` to both export
presets made the next patch uncuttable, because every 2.3.8 APK carries `tools/extract_cards.gd.remap`
and `tools/extract_cards.gdc` and the pack no longer did. The exclusion had to be narrowed to the
two data files the base does not have, and the full one can only take effect once a full APK built
from the excluding tree replaces the base.

So anything we stop shipping has a one-release delay: it leaves the pack on the next full APK, not
on the next patch. Plan an exclusion and an APK promotion in the same breath, or expect the patch
line to refuse - and expect the other direction too, because with no filter at all the pack carries
the private tree into a patch, which is how `tools/face_short_en.json` reached patch 55.

## What the client does at boot, in order

`PatchBoot` is the first autoload and mounts in `_init` (mounting in `_ready` mounts the patch and
then runs the old cached script - measured). With no manifest in `user://patch` it does nothing at
all: no file, no timer, no log line.

1. Boot counter: two consecutive unconfirmed boots -> the patch is moved to
   `user://patch/quarantine/<stamp>/` and the base boots. This check runs **before** mounting.
2. Manifest readable.
3. `base_apk_version` equals this build's `android_version_code` (read from `res://build_info.json`).
4. Signature over the manifest verifies with the shipped public key.
5. `patch_sha256` equals the file's sha256.
6. `ProjectSettings.load_resource_pack(pck, true)`.
7. Confirmation: the first boot screen finishing its `_ready` clears the counter.

`PatchFetch` runs separately: manifest from `update-feed`, 256 KiB Range requests with a per-chunk
sha256, resume from a partial file, full-download fallback when the host ignores Range, whole-file
hash with one restart then refusal, and an atomic rename into `user://patch/current.pck`.

### The call site: when the check runs, and what the player sees

Wired 2026-12-14. The check starts from `PatchBoot._ready()` with `call_deferred("_begin_update")`,
so it runs after the first frame and never in front of the boot. It does **not** hang off
`_confirm_boot`: that confirmation only exists when a patch is already mounted (with no patch,
`_mount()` returns before arming the watchdog), so hanging the check there left the first patch with
nobody to ask for it. That was a real bug, found by testing the fresh-install path.

- The dialog is created **hidden**. A `Control` is born visible, so without that the player saw an
  empty box before there was anything to say.
- The dialog appears only when the manifest carries `notes`. No note, no dialog; the download still
  happens silently.
- `skip_pressed` calls `PatchFetch.cancel()`: the download stops, the temp file is removed, nothing
  is installed, and the player keeps playing the base build. The button declines an update; it does
  not unmount an installed patch.
- `installed_version` is read from `user://patch/current.json` at the start of every check. Without
  that the client re-downloaded the patch it already had on every launch.

Measured 2026-12-14, headless 4.7.2, patch mounted so the boot confirmation actually fires,
`boot_confirmed at_ms` = ms since process start:

| feed | boots | `at_ms` |
| --- | --- | --- |
| fast local server | 3 | 5302, 5307, 5338 |
| blackholed (connect hangs) | 3 | 5301, 5332, 5386 |

The boot does not wait for the network. The 30 s HTTP timeout can delay the download, never the
launcher. Also measured in the same run: fresh install shows the dialog and installs 241,240 B in one
Range request, the next boot mounts it, the boot after that says `already_current` and serves no
bytes; corrupt bytes under a valid signature end in `sha256_mismatch` with the patch dir empty; skip
1.5 s into a slow download ends in `cancelled_by_player` with no patch dir; the shipped public key
against a foreign signature gives `mounted=0 reason=signature_invalid`. In every failure case the
game kept running.

## When a client refuses a patch

Nothing breaks and nothing needs a support call. The refusal is one log line and one
`user://patch/state.json`:

| `reason=` | what it means | what to do |
|---|---|---|
| `base_version_mismatch` | the patch was built for a different APK | rebuild it against the installed code |
| `signature_invalid` | the manifest was edited after signing, or signed with another key | re-sign; check the secret matches `patch_public_key.gd` |
| `sha256_mismatch` | the downloaded file is not the one in the manifest | re-upload the patch, or let the client re-download |
| `quarantined` | the patch failed to boot twice | the client is on the base; publish a fixed patch with a higher `patch_version` |
| `patch_missing` | the manifest points at nothing | publish the patch first, then the manifest |

The player is always on a working game: a refused, missing or quarantined patch all boot the base
build, and the offline path depends on nothing in this pipeline.

**The gate that matters is the one before the hand-off, not the one after it.** Android's installer
refuses a truncated APK, and nothing upstream of the installer checks the bytes: a cut download
surfaces as "the game lands broken and will not install", not as a download error. That is why the
whole-file sha256 runs before anything is installed, and why it stays even as the per-chunk
verification gets better: a per-chunk hash cannot catch a whole-file-level defect - right bytes,
wrong build. The whole-file hash plus the `base_apk_version` gate are what catch that, and both run
before the patch is ever mounted.

## Rolling back a bad patch release

- **If it breaks the boot**: do nothing. Two unconfirmed boots quarantine it and the client boots
  the base. This is proven by killing a boot on purpose.
- **If it boots but breaks the game**: publish a **rollback patch** with a higher `patch_version`
  whose target is the content you want back. `make_patch.py` does not care that the target is
  older: build the *base* APK as `--base` and the last good content as `--target`, sign it, publish
  it with `patch_version` = current + 1. Clients download it and mount it over the base, replacing
  the bad files. This works because a client mounts exactly one patch over the base, not a chain.
- **If the client cannot reach the host**: nothing happens. The installed patch stays mounted, which
  is the point: an unreachable feed is not an incident.
- **If you need a patch removed from installs today**: there is no in-app "remove patch" button yet
  (the dialog's skip button declines an update; it does not unmount one). The options are a
  rollback patch as above, or a full APK.
- **If the signing key is exposed**: new key pair, new public half in a full APK, both signatures
  until every install is on the new public key. A patch cannot deliver the new public key.

## What is not proven

- Nothing has run on a phone. Every measurement above is headless on desktop against the exported
  Android pack.
- `raw.githubusercontent.com` has **not** been exercised. The Range-ignored fallback is built for the
  risk that host carries, and was measured against a local server that ignores Range; it was not
  measured against the real host, because publishing to `update-feed` is the owner's decision.
- The update dialog is wired to `PatchFetch` in the boot flow and was exercised end to end headless
  (show on progress, hide on finish, skip cancels). What was not checked on this run is how it looks
  on a phone screen: the only pixel check is the render of the dialog made before the wiring.
- The manifest and the patch are not published to `update-feed` yet. The `PATCH_SIGNING_KEY` secret
  is reported in place by the owner, who says the self-test workflow that proves it is the private
  half of the shipped public key passed (run 49306853483); this document was not written from that
  run's log, so read the run before relying on it.
- The APK that is currently shipped (1.10.1) was built **before** the call site landed, so it carries
  `patch_boot` without the update check. Validating on a phone needs a build from the commit that
  adds it, plus a patch built against that build's `version_code`.

## What the client asks for, and what the feed publishes (state, 2026-12-20)

This is the state of the routing, written down because the next person to debug a
missing patch will read the code, see two manifest names, and assume both are live.

- The Android client asks `patch_manifest-<android_version_code>.json` first, and falls
  back to `patch_manifest.json` only on a confirmed 404 (`game/autoload/patch_fetch.gd`,
  `base_specific_url` and `route_for_status`).
- Nothing publishes the per-base name. `patch-release.yml`'s publish step writes
  `patch_manifest.json` only, and the `update-feed` branch carries exactly two manifests:
  `patch_manifest.json` (Android) and `patch_manifest_pc.json` (PC). There is no
  `patch_manifest-<code>.json` for any code; `patch_manifest-97625074.json` answers 404.
- So every Android client 404s on the specific name and reads the plain one, and the
  per-base routing has never been exercised in production. Measured 2026-12-20: the plain
  file serves patch_version 55, base_apk_version 97625074, 464 files, read both with and
  without a cache-buster.
- The plain Android manifest is therefore the LIVE one, not legacy. It becomes a fallback
  the day per-base manifests start being published, and a stale copy of it will still look
  live to anyone who reads it without a cache-buster. Whoever adds per-base publishing
  should decide in the same change what the plain name means from then on.
