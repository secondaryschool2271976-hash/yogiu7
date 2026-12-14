"""Publish the in-game update feed for a build that has just been published.

Run this as the last step of a cut, after the APK is on the release. It reads the
release's ANDROID_RELEASE.json, writes version / version_code / url into
android_update.json on the update-feed branch (the file the game fetches at launch),
and then verifies that the notice really points at something:

  1. the raw URL serves the JSON we just wrote,
  2. the feed's version_code equals the release JSON's and the APK's own
     assets/build_info.json (they must agree),
  3. the feed's url serves the APK whose sha256 is the release's,
  4. optional: the state an installed build with --installed-code would read.

Any failure exits non-zero. A published build whose feed still points at the old
version is worse than no build: the notice either never appears or leads nowhere.

Notes come from a file, one changelog line per line, blank lines dropped. They are
editorial and nothing can generate them, which is why they are an input here.

Usage:
    python tools/publish_update_feed.py --notes-file ../update_notes.txt \
        --token-file /path/to/token            # token with contents:write on the repo

    # verify without writing (feed already published):
    python tools/publish_update_feed.py --notes-file ... --dry-run --skip-apk
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import os
import pathlib
import sys
import time
import urllib.error
import urllib.request
import zipfile

DEFAULT_REPO = "secondaryschool2271976-hash/yogiu7"
DEFAULT_TAG = "latest-build"
FEED_BRANCH = "update-feed"
FEED_PATH = "android_update.json"
APK_ASSET = "PowerOfChaos-Android.apk"   # the rolling name; NEVER named by a feed entry
VERSIONED_APK_PREFIX = "PowerOfChaos-v"
RELEASE_JSON_ASSET = "ANDROID_RELEASE.json"
EDIT_HINT = (
    "عدّل version و version_code و url و notes هنا فقط. لا حاجة لبناء جديد: "
    "التطبيق يقرأ هذا الملف عند كل فتح. sha256 و size يكتبهما "
    "tools/publish_update_feed.py وحدهما من الـrelease؛ لو غيّرت url بيدك لازم "
    "تحدّثهما معه، وإلا فالتطبيق لا يثبّت ملفًا لم يتحقق منه ويرجعك إلى المتصفح."
)


def get(url: str, token: str | None = None, timeout: int = 60) -> bytes:
    req = urllib.request.Request(url)
    req.add_header("Cache-Control", "no-cache")
    if token:
        req.add_header("Authorization", "Bearer " + token)
    with urllib.request.urlopen(req, timeout=timeout) as response:
        return response.read()


def release_asset_url(repo: str, tag: str, asset: str) -> str:
    return f"https://github.com/{repo}/releases/download/{tag}/{asset}"


def list_release_assets(repo: str, tag: str, token: str | None = None) -> list[dict]:
    body = get(f"https://api.github.com/repos/{repo}/releases/tags/{tag}", token)
    return json.loads(body.decode("utf-8")).get("assets", [])


def stream_sha256(url: str) -> tuple[str, int]:
    digest = hashlib.sha256()
    size = 0
    with urllib.request.urlopen(urllib.request.Request(url), timeout=300) as response:
        if response.status != 200:
            raise SystemExit(f"{url} answered HTTP {response.status}")
        while True:
            chunk = response.read(1 << 20)
            if not chunk:
                break
            digest.update(chunk)
            size += len(chunk)
    return digest.hexdigest(), size


def pick_versioned_apk(repo: str, tag: str, release: dict, token: str | None = None) -> tuple[str, str]:
    """The asset NAME and URL a feed entry must point at: version-named AND byte-identical to the release.

    A feed entry must never name the rolling asset. The rolling name is overwritten by the next build, so an
    entry that names it keeps declaring one version while serving another - which is exactly how a held entry
    handed out an unapproved build. The name is never derived from release["version"]: that string carries the
    suffix, and the suffix is not ours to parse. The bytes decide.
    """
    want = str(release.get("sha256", "")).strip().lower()
    assets = list_release_assets(repo, tag, token)
    candidates = [a for a in assets
                  if str(a.get("name", "")).startswith(VERSIONED_APK_PREFIX) and str(a.get("name", "")).endswith(".apk")]
    if not candidates:
        raise SystemExit(
            "REFUSING TO PUBLISH: the release has no %s*.apk asset, so there is no version-named file to point the "
            "feed at. The feed must never name the rolling %s. Publish a build first (the Android workflow writes "
            "both names)." % (VERSIONED_APK_PREFIX, APK_ASSET))
    matches = []
    for a in candidates:
        name = str(a.get("name"))
        url = release_asset_url(repo, tag, name)
        # GitHub's own digest is the hash of the stored bytes, so it settles a candidate
        # without pulling 127 MB per old build; only an asset without one is downloaded.
        digest = str(a.get("digest") or "").lower()
        if digest.startswith("sha256:"):
            sha, size = digest[len("sha256:"):], int(a.get("size", 0))
        else:
            try:
                sha, size = stream_sha256(url)
            except Exception as error:  # noqa: BLE001 - reported, not swallowed
                print(f"  skip {name}: {error}")
                continue
        if sha == want:
            matches.append((name, url, size))
    if len(matches) != 1:
        listed = ", ".join("%s (%d bytes)" % (a.get("name"), int(a.get("size", 0))) for a in candidates)
        raise SystemExit(
            "REFUSING TO PUBLISH: %d version-named APK(s) match the release's sha256 %s; exactly one must. "
            "Assets on the release: %s. Nothing was written. Fix the release (or the release JSON) and re-run - "
            "there is no fallback to the rolling name, because a fallback would hand out whatever the last build "
            "left there." % (len(matches), want, listed))
    return matches[0][0], matches[0][1]


def read_release(repo: str, tag: str, path: pathlib.Path | None = None) -> dict:
    body = path.read_bytes() if path else get(release_asset_url(repo, tag, RELEASE_JSON_ASSET))
    info = json.loads(body.decode("utf-8"))
    for key in ("version", "version_code", "sha256"):
        if key not in info:
            raise SystemExit(f"release JSON has no {key}: {info}")
    return info


def read_notes(path: pathlib.Path) -> str:
    lines = [line.strip() for line in path.read_text(encoding="utf-8").splitlines()]
    return "\n".join(line for line in lines if line)


def build_feed(version: str, version_code: int, url: str, notes: str, sha256: str, size: int) -> dict:
    return {
        "version": version.lstrip("v"),
        "version_code": int(version_code),
        "url": url,
        "notes": notes,
        "sha256": str(sha256).lower(),
        "size": int(size),
        "_edit": EDIT_HINT,
    }


def render(feed: dict) -> str:
    return json.dumps(feed, ensure_ascii=False, indent=2) + "\n"


def current_feed(repo: str) -> str | None:
    url = f"https://raw.githubusercontent.com/{repo}/{FEED_BRANCH}/{FEED_PATH}?t={int(time.time())}"
    try:
        return get(url).decode("utf-8")
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        raise


def put_feed(repo: str, token: str, text: str, message: str) -> str:
    api = f"https://api.github.com/repos/{repo}/contents/{FEED_PATH}"
    existing = None
    try:
        existing = json.loads(get(api + f"?ref={FEED_BRANCH}", token=token).decode("utf-8"))
    except urllib.error.HTTPError as error:
        if error.code != 404:
            raise
    import base64

    payload = {
        "message": message,
        "branch": FEED_BRANCH,
        "content": base64.b64encode(text.encode("utf-8")).decode("ascii"),
    }
    if existing:
        payload["sha"] = existing["sha"]
    body = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(api, data=body, method="PUT")
    req.add_header("Authorization", "Bearer " + token)
    req.add_header("Content-Type", "application/json")
    with urllib.request.urlopen(req, timeout=60) as response:
        return json.loads(response.read().decode("utf-8"))["commit"]["sha"]


def read_feed_branch(repo: str, token: str | None = None) -> str | None:
    """What the FEED_BRANCH file actually holds, straight from the contents API.

    This is the authoritative read: no CDN in front of it, so it is the one that answers "did the
    write land as the candidate". current_feed() reads the raw URL the app reads, which lags a write.
    """
    import base64
    api = f"https://api.github.com/repos/{repo}/contents/{FEED_PATH}?ref={FEED_BRANCH}"
    try:
        body = json.loads(get(api, token).decode("utf-8"))
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        raise
    return base64.b64decode(body["content"]).decode("utf-8")


def check_raw(repo: str, expected: dict, attempts: int = 4, wait: int = 8) -> list[str]:
    """Compare what the raw URL serves with the candidate, retrying: raw lags a write by a CDN.

    One read right after a commit measures the cache, not the feed, so a single-shot comparison
    reports a healthy publish as a failure. Four reads over ~24 s still catches a feed that is
    genuinely wrong, which the caller must treat differently from a cache that is merely behind.
    """
    served: dict = {}
    keys = ("version", "version_code", "url", "notes", "sha256", "size")
    for attempt in range(attempts):
        served = json.loads(current_feed(repo) or "{}")
        if all(served.get(key) == expected.get(key) for key in keys):
            return []
        if attempt + 1 < attempts:
            time.sleep(wait)
    return [f"raw URL serves {key}={served.get(key)!r}, expected {expected.get(key)!r}"
            for key in keys if served.get(key) != expected.get(key)]


def check_apk(url: str, release: dict, verify_bytes: bool) -> tuple[list[str], int]:
    """Check the published APK and return (problems, size in bytes).

    The size is what the feed publishes so an installed build can verify a download
    without a second request, so this function hands it back instead of only printing it.
    """
    problems: list[str] = []
    req = urllib.request.Request(url)
    with urllib.request.urlopen(req, timeout=300) as response:
        status = response.status
        if status != 200:
            return [f"APK url answered HTTP {status}"], 0
        if not verify_bytes:
            declared = response.headers.get("Content-Length")
            return [], int(declared) if declared else 0
        digest = hashlib.sha256()
        buffer = io.BytesIO()
        while True:
            chunk = response.read(1 << 20)
            if not chunk:
                break
            digest.update(chunk)
            buffer.write(chunk)
    size = buffer.tell()
    if digest.hexdigest() != release["sha256"]:
        problems.append(f"APK sha256 {digest.hexdigest()} != release {release['sha256']}")
    buffer.seek(0)
    with zipfile.ZipFile(buffer) as apk:
        try:
            info = json.loads(apk.read("assets/build_info.json").decode("utf-8"))
        except KeyError:
            problems.append("APK has no assets/build_info.json")
        else:
            if int(info.get("android_version_code", -1)) != int(release["version_code"]):
                problems.append(
                    f"APK build_info android_version_code {info.get('android_version_code')} "
                    f"!= release {release['version_code']}"
                )
    print(f"APK: {size} bytes, sha256 {digest.hexdigest()}")
    return problems, size


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", default=DEFAULT_REPO)
    parser.add_argument("--release-tag", default=DEFAULT_TAG)
    parser.add_argument("--notes-file", type=pathlib.Path, required=True)
    parser.add_argument("--release-json", type=pathlib.Path,
                        help="use this ANDROID_RELEASE.json instead of downloading it (tests)")
    parser.add_argument("--token-file", type=pathlib.Path,
                        help="file holding a token with contents:write; omit for a check-only run")
    parser.add_argument("--dry-run", action="store_true", help="verify only, never write")
    parser.add_argument("--skip-apk", action="store_true", help="skip the APK download and byte check")
    parser.add_argument("--installed-code", type=int, help="also report the state a build with this code reads")
    args = parser.parse_args()

    release = read_release(args.repo, args.release_tag, args.release_json)
    token_hint = None
    if args.token_file is not None:
        token_hint = args.token_file.read_text(encoding="utf-8").strip()
    apk_asset, apk_url = pick_versioned_apk(args.repo, args.release_tag, release, token_hint)
    print(f"feed will name: {apk_asset} (version-named, bytes matched to the release sha256)")
    notes = read_notes(args.notes_file)
    if not notes:
        raise SystemExit(f"notes file {args.notes_file} is empty")
    # The APK is measured before the feed is written: the feed carries its size and
    # sha256, so a build that cannot read them has nothing verifiable to publish.
    problems = []
    apk_problems, apk_size = check_apk(apk_url, release, verify_bytes=not args.skip_apk)
    problems += apk_problems
    if apk_size <= 0:
        raise SystemExit("could not read the APK size, and the feed must carry it (run without --skip-apk)")
    feed = build_feed(release["version"], release["version_code"], apk_url, notes,
                      release["sha256"], apk_size)
    text = render(feed)
    print(f"release: {release['version']} code {release['version_code']} size {apk_size}")

    wrote_ok = False
    if args.dry_run or args.token_file is None:
        if not args.dry_run:
            print("no --token-file: verifying only, not writing", file=sys.stderr)
        served = json.loads(current_feed(args.repo) or "{}")
        print(f"DRY RUN: nothing written. The live feed still declares {served.get('version')!r} code "
              f"{served.get('version_code')!r} url {served.get('url')!r} - that is the feed as it is, "
              f"not a check against this candidate.")
    else:
        token = args.token_file.read_text(encoding="utf-8").strip()
        if read_feed_branch(args.repo, token) == text:
            print("the branch already holds exactly this feed; no commit")
            wrote_ok = True
        else:
            sha = put_feed(args.repo, token, text, f"feed: {feed['version']}, version_code {feed['version_code']}, {args.release_tag} APK")
            print(f"feed committed: {sha}")
            if read_feed_branch(args.repo, token) == text:
                print("feed read back from the branch: matches the candidate exactly")
                wrote_ok = True
            else:
                problems.append("the feed file on the branch does not read back as the candidate that was written")

    # The raw URL is what the app reads, so it is still checked - but a cache that is behind a
    # correct commit is not a failed publish, and saying so is the difference between a human
    # re-publishing (a second commit) and a human waiting.
    stale = check_raw(args.repo, feed) if wrote_ok else []
    stale_warned = bool(stale) and wrote_ok
    if stale_warned:
        print("WARNING: the commit is correct but the raw URL the app reads still serves the older feed "
              "after ~24 s of retries. The CDN is behind, not the feed. Do NOT re-publish.", file=sys.stderr)
        for problem in stale:
            print("  - " + problem, file=sys.stderr)
    elif stale:
        problems += stale
    if args.installed_code is not None:
        state = "available" if int(release["version_code"]) > args.installed_code else "current"
        print(f"an install with code {args.installed_code} reads: {state}")

    if problems:
        print("FAILED:", file=sys.stderr)
        for problem in problems:
            print("  - " + problem, file=sys.stderr)
        return 1
    if stale_warned:
        print("OK: the feed commit is correct, but the raw URL the app reads is still catching up")
    else:
        print("OK: feed, release and APK agree")
    return 0


if __name__ == "__main__":
    sys.exit(main())
