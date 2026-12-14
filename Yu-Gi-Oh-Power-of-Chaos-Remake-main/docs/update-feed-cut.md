# The update feed, and how a cut publishes it

The game checks for a new version by fetching one small JSON file. Nothing about the
version or the download link lives in the APK, so both can change without a build.

- Feed file: `android_update.json` on branch `update-feed` of this repository.
- URL the game fetches: `https://raw.githubusercontent.com/secondaryschool2271976-hash/yogiu7/update-feed/android_update.json`
  (the code is `DEFAULT_FEED_URL` in `game/autoload/update_feed.gd`).
- Shape: `{"version": "0.1.0-Abdo.98", "version_code": 96589869, "url": "<apk url>", "notes": "one line per change", "sha256": "<64 hex>", "size": 127649166}`.
  Extra keys are ignored; `_edit` is a note to whoever opens the file.
- `sha256` and `size` are what an installed build verifies a downloaded APK against before
  it hands anything to Android's installer. The publisher writes both from the release;
  they are not hand-edited. A feed without them (or with them out of date after a hand
  edited `url`) is treated by the app as unverifiable: it refuses to install and sends the
  player to the browser download with an explicit line instead of going silent.

`version_code` is the number a build compares against. A shipped APK carries it in
`assets/build_info.json` as `android_version_code`, which is the export preset's
`version/code` after CI rewrites it - a number in the tens of millions. It is **not**
the `98` in `application/config/version`. The feed must carry the shipped number, or a
build will offer itself an update (or miss a real one).

## The cut's last step

After the APK is published to the release, run:

    python tools/publish_update_feed.py \
        --notes-file /path/to/update_notes.txt \
        --token-file /path/to/token \
        --installed-code <code of the build before this one>

The notes file is plain text, one changelog line per line, blank lines dropped; those
lines are what the player reads in the notice. The token needs `contents:write` on the
repository.

The script reads `ANDROID_RELEASE.json` from the release it just published, writes
`version`, `version_code` and `url` into the feed, and then checks the things that
decide whether the notice points at something real:

1. the raw URL serves the JSON it just wrote;
2. the feed's `version_code` equals the release JSON's and the APK's own
   `assets/build_info.json`;
3. the feed's `url` serves the APK whose sha256 is the release's;
4. with `--installed-code`, the state that installed build will read.

It exits non-zero if any of them fails. That is deliberate: a build that publishes and
leaves the feed pointing at the old version is worse than no build, because the notice
either never appears or leads nowhere.

Check-only runs: `--dry-run` never writes; `--skip-apk` skips the ~100 MB download;
`--release-json FILE` reads a local release file instead of the published one.
