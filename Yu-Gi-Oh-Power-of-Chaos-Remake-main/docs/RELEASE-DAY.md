# Release day, in order

Written 2026-12-28 for the 18 January 2027 release (his last exam is 17 January).
This is the order and the check after each step. It exists because a full APK build
moves the patch base, the feed is the only step that reaches a player, and getting
those two the wrong way round produces a silent refusal rather than a visible error.

Read with `docs/update-feed-cut.md` (the feed tool and what it verifies) and
`docs/PRE_CUT_CHECKLIST.md` (the pre-cut product work). Two corrections to the
checklist as written on 2026-12-08: there ARE `v*` tags now (v2.6.6, v2.6.7), and the
version label no longer comes from `GITHUB_RUN_NUMBER` - it is decoded from
`game/tools/build_counter.txt` by `version_scheme.py`, and only the Android
`version/code` is still taken from the clock.

## The one decision that comes first

Does patch 56 publish on its own base, or does it fold into the release APK?

Both are possible and they are not exclusive. Patch publication does not touch the
feed: `patch_fetch` reads the patch manifest and compares `base_apk_version` with the
`android_version_code` inside the APK, so a patch for base 97625074 reaches everyone
on 2.3.8 without any feed edit. The release APK then carries the same fixes anyway.

What cannot happen is the feed moving to the new APK before that APK's own patch line
exists. Decide this before step 1, not at step 6.

**PLAN OF RECORD (decided 2026-12-28, needs nothing from him while he is in exams).**
The safe default is the default. Publish patches on the EXISTING base: a patch for
97625074 reaches every player on 2.3.8 as a small download with no feed edit at all,
because patch publication does not touch the feed. Make the new APK available for fresh
installs without moving the feed. That ships the fixes with nothing irreversible.

So on 18 January the day is steps 1-7 and 9. **Step 8 does not run.** Moving the feed is
the only step that cannot be reversed, so it stays a separate, later decision, taken only
if he asks for it - and if he does, the APK is already published for that base and the
runbook is unchanged.

The consequence to keep in view: with the feed unmoved, an existing player is not
prompted. He gets the fixes by installing the patch for his base, or by downloading the
APK himself. That is the trade this plan chooses: slower, and undoable.

## Order

1. **Freeze the landing lane.** Queue drained, nothing applied-but-uncommitted,
   no gate running. Record `git log -1 origin/main`.
   *Check:* `git status --short` empty in the cut worktree, and the recorded SHA is
   the one every step below uses.

2. **Stamp the version.** `echo <n> > game/tools/build_counter.txt`, then
   `python3 game/tools/version_scheme.py --write`, then `--check` (must exit 0), then
   `--apk-name` and read the name back. Commit `release: vX.Y.Z, counter <n>`.
   *Check:* the gate against the parent moves exactly one line, `VERSION`, and
   `--apk-name` prints the name the release will carry.

3. **Tag the stamped commit** (annotated) and push the tag.
   *Check:* the tag object exists on origin, it points at the release commit, and
   `dispatch-build.yml` fired for it. The tag must name the stamped commit - a tag on
   an unstamped commit ships an APK whose label disagrees with the tag.

4. **Build for the tag.** `build-android.yml` runs on `windows-latest` and publishes
   to the tag's release, not to the rolling one.
   *Check:* the run is green, and its log carries both new lines:
   `export wrote version/code=N, ANDROID_RELEASE.json version_code=N` and
   `PASS version code: preset N = manifest N = build_info N`. Then the release's APK
   sha256 equals its `.sha256` asset, and `ANDROID_RELEASE.json` reads the new
   `version_code`. If the monotonic step failed, stop: an APK whose code did not move
   forward cannot install over the published one, and every patch cut for the published
   base is orphaned.

5. **Derive the base pack from the published APK's own bytes.**
   `tools/patch/base_from_apk.py` on the APK from step 4, upload the result plus an
   `ANDROID_RELEASE.json` describing exactly those bytes to the `patch-bases` release,
   named `base-<version_code>.pck`.
   *Check:* reading the pack back gives `android_version_code` equal to the APK's, and
   its file count is the APK's asset count minus the entries that are not content
   (`_cl_`, `assets.sparsepck`). A pack derived from a rebuilt APK is not this base,
   even at the same version.

6. **Dispatch the patch for the new base** with the approved note text.
   *Check:* the run is green, the manifest's `base_apk_version` equals the new APK's
   `version_code`, the signature verifies, and the patch asset is on the release the
   manifest names. The pipeline's own step 4 refuses a base pack whose version_code
   disagrees with the declared base, so a green run here means those agree.

7. **Prove the patch mounts**, from a build carrying the previous code.
   On DESKTOP this is `patch-mount-proof.yml`, which has gone green (two successes on
   18 Dec, runs 50341620079 and 50342199568).
   On ANDROID the proof workflow exists - `patch-mount-proof-android.yml`, which pushes the
   patch into the app's own directory and reads the app's PATCHBOOT lines and state.json -
   but it has NEVER gone green: three runs on 18 Dec, one failed waiting for the emulator
   to boot ("Timeout waiting for emulator to boot", emulator-5554 never appeared) and two
   cancelled. So today an Android mount proof means HIS PHONE, and that has to be
   scheduled around him rather than around the pipeline. Either fix the emulator path (a
   self-hosted runner or a real device over adb, since a hosted runner's emulator needs
   hardware acceleration it does not have) or plan the step on his device - but decide
   which, in advance, because "the workflow will cover it" is currently false.
   *Check:* the proof's own verdict, and the footer line moving to the patch level. A
   patch that downloads and does not mount is the failure mode this step exists for.

8. **Publish the feed, last.** `tools/publish_update_feed.py --notes-file <approved
   notes> --token-file <token> --installed-code <previous code>`.
   *Check:* the tool's four internal checks pass (raw URL serves the JSON, feed
   `version_code` equals the release JSON and the APK's `build_info.json`, the feed's
   `url` serves the APK whose sha256 is the release's, and the `--installed-code` state
   is what an installed build reads). Then fetch the feed URL yourself and read
   `version`, `version_code`, `url`, `sha256`, `size`.

9. **Record.** The numbers from steps 4, 6 and 8 into `NOTES.md`, and the artifact
   path for each.

## Orderings that cannot be swapped, and why

- **2 before 3.** A tag on an unstamped commit ships a label that disagrees with the
  tag, and nothing downstream can tell.
- **3 before 4.** The build refuses any ref that is not `main` or `v*`; that refusal is
  what keeps a branch build from replacing the shipped artifact.
- **4 before 5.** The base pack must come from the published APK's bytes. Deriving it
  from a local rebuild produces a pack that is not the base players hold.
- **5 before 6.** The patch pipeline checks the base pack against the declared base
  before it cuts anything, and the mounted pack is built from that pack.
- **6 before 8.** The feed is what tells players to install. If it moves before the
  patch line for the new base exists, every player who installs the new APK is on a
  base with no patch, and any patch offered to them is refused with
  `base_version_mismatch` - which `patch_fetch` does not retry and the status panel has
  no line for. Silent.
- **8 is always last.** It is the only step a player can see. Everything before it is
  reversible; it is the one that is not.

## Traps measured on 28 December, so they are not rediscovered on the day

- The tree's `version/code` in `export_presets.cfg` is a placeholder the build
  overwrites. It is not this build's number and never was.
- `ANDROID_RELEASE.json`'s `version_code` was never read out of the APK: it is the preset's
  own value echoed back, so the metadata could agree with itself while the artifact
  carried something else. That is why step 4's check reads the manifest out of the APK
  (aapt badging) and the packed `build_info.json` rather than trusting the JSON - a value
  nobody reads agreeing with a value nobody checks is the shape of every silent defect
  this project has found.
- The rolling `latest-build` release and the feed served different versions for a while
  (2.3.10 / 97801753 on the page, 2.3.8 / 97625074 in the feed). A build publishes to
  the rolling release and does not touch the feed; only step 8 moves players.
- A build from `main` publishes to the rolling release and replaces the public
  download. A build from a `v*` tag publishes to that tag. For a release, use the tag.
- The `patch-bases` release is where a patch's base metadata is read from, so a new
  base needs its `ANDROID_RELEASE.json` uploaded there beside the pack.
- A base pack rebuilt from an older APK can carry files the current export no longer
  ships (`tools/extract_cards.*` in the 2.3.8 APK). The packer refuses to delete files
  it cannot account for, so such entries must be dropped when the pack is derived, or
  the patch build fails at the pack step with a missing-files refusal.
- Workflow artifacts expire. A build held as an artifact is gone 14 days later; the
  release asset is the durable copy.
