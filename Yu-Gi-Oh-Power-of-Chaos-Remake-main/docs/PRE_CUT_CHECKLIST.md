# Pre-cut checklist

What to do, in order, when a build is worth Abdulrahman's download. Written 2026-12-08
against `build-100` at `7f217d59`. Nothing here depends on a conversation: if you are
reading this in the repo, it is the whole procedure.

## How a cut happens

There is no tag convention and there are no `v*` tags on the remote. Every build he has
received came from a push to `main`:

| build | workflow run | head |
| --- | --- | --- |
| `.96` | 47651761045 | `de74e612` |
| `448` | 47990696062 | `2c739d39` |

A cut is: pin a SHA, push that SHA to `main`, let `.github/workflows/build-android.yml`
run, and take the version off the run log. Do not invent a tag for a cut.

## The version, and why nothing in the tree is bumped

The version comes from `GITHUB_RUN_NUMBER`, and three places take it from that one number:

```
version/name = 0.48.<GITHUB_RUN_NUMBER>-custom-android     -> export_presets.cfg (workflow)
the same string                                           -> game/build_version.txt (build_apk.py)
assets/build_info.json "version" = v<that string>          -> build_apk.py
```

`core/build_info.gd` reads `build_version.txt` for the on-screen label and the update dialog,
so the label, the dialog and the APK metadata are one string. `project.godot` and the presets
still say `0.1.0-Abdo.135` / `96592054`; that is only the fallback for a local run with no
stamp.

**This did not work until 2026-12-08, and the checklist used to claim it did.** The workflow
never wrote `build_version.txt`; only the export preset listed it. Build `448` shipped with no
stamp, and so did `449`, which was published to `latest-build` at 07:35Z with
`assets/build_info.json` still reading `v0.1.0-Abdo.135` - the label and the dialog agreed with
each other and both were wrong. Two things now stop that:

- `tools/android/build_apk.py` writes `game/build_version.txt` into the staged project from
  `GITHUB_RUN_NUMBER` before the export, and both presets list it in `include_filter`;
- the same file calls `verify_version_stamp()` on the finished APK and **raises** unless the
  stamp exists, equals the run's string, and `assets/build_info.json` names `v<same string>`.
  A raise fails the Build step, and the workflow's publish step has no `if:`, so a failed gate
  does not publish. `tools/tests/test_version_stamp.py` covers all four cases.

Check it by hand the same way the gate does:

```
unzip -l PowerOfChaos-Android.apk | grep build_version.txt
unzip -p PowerOfChaos-Android.apk assets/build_version.txt   # 0.48.<run>-custom-android
unzip -p PowerOfChaos-Android.apk assets/build_info.json     # "version" must be v<same string>
```

One operational note: a change to `.github/workflows/` needs a token with `workflow` scope,
and the token this lane holds does not have it (the push is rejected with that message). That
is why the stamp and the gate live in `build_apk.py` and not in the workflow.

## Checklist, in the order it is run

1. **Pin the SHA.** `build-100` still moves (rig-notes commits land on it daily), so write
   the SHA down first and use that SHA for every step below. A cut measured on a moving
   branch is not measured.
2. **Clean worktree at the pin.** `git worktree add /tmp/cut <sha>`, then
   `git -C /tmp/cut status --short` must be empty. Copy `game/.godot` in, or run
   `godot --headless --path game --editor --import` twice, before any cell is run.
3. **Product diff against the last build he holds** (`448` = `2c739d39`):
   `git diff --name-only 2c739d39..<sha> -- . ':!game/tests' ':!docs' ':!rig-notes' ':!*.md'`
   Every name in that list is either intended for the notes or it is not cut.
4. **Re-verify every fix already promised to him.** For each fix you have told him is in this build,
   run `git merge-base --is-ancestor <fix> <pinned sha>` and record the exit status. Exit 0 is in;
   anything else is out, and he hears the correction in his own terms before the build goes out rather
   than finding it. A commit id you cannot resolve is unverified, not matching. Record the pinned SHA
   with the answers, because the question will be asked again after the build is out and the only
   cheap answer is one already written down.
   **When the id is not an ancestor, do not call the fix out until you have looked at the content.**
   A fix that came through a landing lane is a different commit - re-cut on that lane's base - so it is
   not on the pinned SHA's path however far you fetch, and it answers non-zero to `--is-ancestor` while
   its change IS in the tree; that flag asks reachability, not whether the change is there. On a non-zero
   exit, re-find the lines the fix added in the pinned tree before saying it is out - `git show <fix> --
   <path>` for the added lines, then grep those lines in the pinned file, or compare the two blobs - and
   record which test settled it, ancestry or content, next to the answer. Measured on this repo
   2026-12-29, over eight distinct changes: six answered by ancestry and two only by content, and a plain
   ancestry check called those two OUT. Both are lane commits that do not resolve in this repo at all
   (exit 128, "not a valid object name") while their changes are in main as 40de6ce7 and f5537b15. A
   false OUT is the worse error here, because it sends somebody to correct him about a fix that is
   already in the build.
5. **Gates**, all of them, on the pinned worktree:
   - `python3 tools/ship_check.py --root <repo>`
   - `PYTHONPATH=tools python3 -m pytest tools/tests` (it needs `pocx` on the path and
     `soundfile` installed; without them the run is a collection error, not a pass). Run it on
     the interpreter the build uses, 3.13: `tools/pocx/android_toolchain.py` calls
     `hashlib.file_digest`, which is 3.11+, so on an older Python the seven Android toolchain
     and builder tests fail with an AttributeError that says nothing about this cut.
   - `python3 tools/scene_load_gate.py --root <repo> --godot <godot>` (below)
   - `python3 tools/version_source_check.py --root <repo> --godot <godot>`, once the
     branch carrying it is in the cut
   - the duel corpus cells for every product file the diff in step 3 touches, run in the
     corpus shape: `xvfb-run -a <godot> --path game --rendering-driver opengl3`, never
     `--headless`.
   A capped or hung run is NOT RUN. Throw its result away and rerun it.

   The pytest suite is **red on `build-100` itself**: 12 failed, 65 passed, 3 skipped at
   `7f217d59`, and none of that comes from this checklist. Take the baseline count on the
   pinned worktree first and read the run as "no new failures against that baseline", never
   as green. One of the standing failures is a duplicate-id check in
   `custom_effects_traps.gd` (132 ids, 116 distinct).
6. **Notes.** Both surfaces, in full: `RELEASE_NOTES.md` and `update_notes.txt`. A short
   paragraph naming what is in it, then a separate and equally short list of what is NOT in
   it and is still open, then the known-red items by name. He reads the "not in it" list
   first. `update_notes.txt` is one Arabic line per item, card names in Latin. The
   `RELEASE_NOTES.md` heading must equal the version exactly (`tools/pocx/release_notes.py`
   checks this).
7. **Push the pinned SHA to `main`.** One push, no tag.
8. **Watch the run.** From the log take `versionName` and `versionCode`; record both with
   the run id. If the run fails, the cut did not happen; nothing is published.
9. **Check the artifact he will download.** The APK asset is `PowerOfChaos-Android.apk` on
   the `latest-build` release. Install it and confirm the title-screen label equals the
   `versionName` from step 8. That label is `BuildInfo` reading `build_version.txt`.
10. **Publish the feed** with the new code (`tools/publish_update_feed.py`), so builds
   already installed see the update.
11. **Report** the run id, the two numbers, and the APK asset URL.

## The scene gate

`tools/scene_load_gate.py` runs `game/tests/scene_load_gate.tscn`, which walks every
`.tscn` the export ships (`res://` minus `tests/`, `unused/`, `temp/`, `artifacts/`,
`addons/`) and asks `load()` and `instantiate()` about each one. The boot scene proves the
game starts; it cannot prove that a scene nobody has opened since it was edited still
builds its node tree.

The shipped set today is three scenes: `scenes/boot/boot.tscn`,
`scenes/duel/joey_native_duel.tscn`, `scenes/card_effect_test/card_effect_test.tscn`. The
gate discovers them at run time, so a new scene is covered without editing the gate.

Beyond load and instantiate it checks two things the loader hides: every `type="Script"`
`ext_resource` path exists, and the root node comes back with its script attached. Both are
red-tested: a scene pointing at a missing `.gd` fails as "declared script is missing", and a
scene whose `.gd` will not compile fails as "root node lost its script". Without those two
checks a scene whose script is gone still instantiates clean and the game shows a blank
screen.

Not covered: `_ready()` bodies. Instantiating `boot.tscn` into the tree starts the real
game (card data, menu, audio), so the gate stops at the node tree.

Two log lines are filtered as expected noise: the ALSA `Condition "status < 0" is true`
line (no sound card) and `Failed to load cached shader` (cold cache). Everything else the
engine prints is shown.

Both wrappers, `scene_load_gate.py` and `version_source_check.py`, resolve the engine before
they run anything. If the binary named by `--godot` (or `GODOT`) is not there they print
`gate NOT RUN` and exit **2**, which is neither green nor red: a gate that cannot find its
engine has not run. Only exit 0 and exit 1 are verdicts. Do not report a cut from an exit 2.

## Known red

`rig-notes/2026-12-07-false-greens.md` carries the measured red set for the harness it names
(75 red cells, 7 must-fail controls, 8 failing must-pass controls). Those numbers belong to
that harness; a green measured on one harness says nothing about another. Quote the harness
hash with any number taken from that file.
