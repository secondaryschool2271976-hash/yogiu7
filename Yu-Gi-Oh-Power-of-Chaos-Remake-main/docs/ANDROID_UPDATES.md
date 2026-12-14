# Android release and update contract

The public APK is identical for every user. Its package is
`org.porttesting.powerofchaos`; updates retain the established signing certificate.
Original game resources are never uploaded. GitHub Actions builds and signs the APK;
the Windows launcher downloads it from the release (**Download APK**) and prepares the
separate private PCK locally (**Create .pck**). Android imports
the PCK once into app storage and retains it, saves and preferences across APK updates.
Repacking an APK would invalidate its signature.

## In-app update

Close and reopen the Android launcher to check for an update. Select **Update** and
confirm the installation in Android. Update over your installed copy to keep the
imported resource pack, saves and preferences.

The app downloads the APK itself, into app storage (`user://updates`, exposed by the
FileProvider the package declares), verifies it, and only then opens the system
installer. Android always asks the user to confirm; the first time it also asks to allow
installs from this app (`REQUEST_INSTALL_PACKAGES`, declared in the preset's custom
permissions).

- Download: ranged GETs of 2 MiB appended to `PowerOfChaos-<version code>.apk.part`, so
  the part file's size is the offset for the next request and a connection that dies
  leaves a short file rather than a corrupt one. Range survives the release redirect
  (measured on Godot 4.7.2: `206` with `content-range`), but `HTTPRequest.download_file`
  truncates its target instead of appending (measured: a 500-byte file became exactly
  2048 bytes), which is why the chunks are appended by hand. A host that ignores Range,
  or a `content-range` that does not start at the offset, restarts the file.
- Verify: size and SHA-256 against the feed's `sha256` and `size`, which
  `tools/publish_update_feed.py` writes from `ANDROID_RELEASE.json`. A mismatch discards
  the part and any staged APK and refetches from byte 0 once; after that it reports the
  failure and offers the browser instead of installing. A verified file from an earlier
  run is reused rather than downloaded again.
- Install: only a verified file reaches the installer, through the FileProvider. The
  app never installs silently.
- Unverifiable feed: a feed with no `sha256`/`size` (for example one hand-edited without
  them) sends the player to the browser download with an explicit line, and installs
  nothing.
- Visible state: the notice shows progress, verification and failure. Before this change
  the button handed the URL to the system browser, the game never held the bytes, and an
  interrupted transfer left a truncated APK that Android refused with nothing reported
  in the app. Earlier revisions of this document described that in-app downloader as if
  it already shipped; it did not, and the test it named (`android_updates_test.gd`) has
  never existed in this repository.

Coverage: `game/tests/update_download_cell.gd` driven by
`tools/tests/update_download_cell.py`, which serves the feed and APK from a local
http.server with Range support and fault modes and asserts on the server's request log:
clean, cut (resume from the byte it stopped at), poison (discard and refetch from byte 0),
unverifiable (browser, never the installer). This is desktop coverage with injected
installer and browser; the installer hand-off itself has not been tested on a physical
device.

## Release procedure

1. PC and Android share `main`: game fixes need no port. Check that Android-only
   behaviour stays behind its platform checks or files (`docs/ANDROID.md`) and run the
   Android desktop tests with `--platform=android --mobile-controls=true`, plus
   `desktop_pointer_test` for PC. Local work is code and tests only.
2. Set `config/version` in `game/project.godot` to the release and increment the
   Android Tablet preset's `version/code`; an unchanged versionCode is not offered to
   installed apps.
3. Push to `main` and tag `vX.Y.Z[-alpha.N]`. GitHub Actions builds everything from that
   commit; nothing is built or uploaded by hand:
   - `tools/build_android.py` exports the allowlisted Android source snapshot
     (`tools/prepare_android_public.py`) and builds its engine-only APK with
     `tools/android/build_apk.py --engine-only --release`. The APK is signed with the
     repository secret `ANDROID_SIGNING_KEYSTORE` and `--release` refuses any key whose
     certificate differs from `PUBLIC_SIGNING_CERTIFICATE` (`3ecec96a…`), so installed
     apps can always update. It also verifies 16 KB alignment, ZIP integrity, absence of
     original resources and that a fresh profile boots to the importer.
   - `tools/build_windows.py --android` checks that APK and embeds in the EXE the exact
     source snapshot it came from, so the launcher packs PCKs in the format that APK
     reads; end users neither modify nor sign the APK.
   - Write the release notes in English and describe the tagged version's changes.
     This guide contains the standard Android update instructions.
   - A tag publishes the EXE, the APK and `ANDROID_RELEASE.json` together. A tag build
     without the signing secret fails; other builds without it (forks) use a throwaway
     key as a build check only.

The installed updater only recognizes semantic tags such as `v0.1.0-alpha.19`, and the
metadata `version` must equal that tag. Older `android-vNN` releases were immutable
downloads for the former pinned builder and are no longer created.

The signing key is a single file with Godot's debug-keystore password. Keep the
original outside Git as the backup; losing it means installed apps can only move to a
new key by uninstalling. To (re)install it as the repository secret:
`base64 -w0 debug.keystore | gh secret set ANDROID_SIGNING_KEYSTORE`.

For alpha.18, the compiled updater extracted from the actual alpha.17 APK
(versionCode21) first reproduced the missing notice with only `android-v22`,
then accepted alpha.18/versionCode22 through both the saved release response
and the real GitHub HTTP check. Signature and package checks remain enabled.
Reproducer: Android `game/tests/android_published_update_test.gd`; retained
fixtures, log and result: `artifacts/android/update-alpha18/` in that checkout.
The app checks once per process, so close it completely and reopen it after
a release is published. This check does not claim physical-device testing.

## Runtime behavior

Android checks trusted repository release assets, metadata, package, increasing
versionCode and the installed build's signing certificate before offering an update.
The update button downloads the APK inside the app, resumes an interrupted transfer
from the byte it stopped at, verifies size and SHA-256 before opening the system
installer, and reports progress and failure on screen (see In-app update); the browser
download is only the fallback when the feed carries nothing to verify against. Android asks the user to confirm installation and enforces the APK
signature. The app does not perform silent installation. Do not uninstall
or clear app storage to update. A new device or removed app needs its resource
PCK again. Legacy APKs using another key require that original build process, or
an explicitly chosen fresh installation of the public APK.

Content imports validate the asset-only PCK namespace before mounting, use a worker
for copying/hash verification, preserve an existing valid cache and leave recovery
copies for invalid previous files. No application code is accepted in resource PCKs.
The data format is version 1; resource-contract changes require a separate migration
review rather than assuming every old PCK is compatible.

## Validation scope

Android20's direct importer checks passed with the real three-game PCK, including
second startup, but missed the actual empty-profile boot route: boot displayed an
old missing-data message before the importer could open. A user device screenshot
identified this gap. Android21 routes that startup to the PCK selector and adds a
regression through the configured main scene. Existing resource PCKs remain compatible.
The earlier native regressions, 25 standard and 25 animated replays, touch 1x/2x and
tribute selection remain the baseline; this boot fix requires focused import checks.
The whole workflow has not been tested on a physical Android device. Older tests
retain documented ObjectDB exit warnings and a historical WebP/PNG comparison limit;
these are not presented as clean passes. Sources and reports remain in the private
Android checkout; public exports exclude original assets and native fixtures.
