#!/usr/bin/env python3
"""Refuse a patch dispatch whose declared base is not the code the published APK carries.

WHY THIS EXISTS (measured 2026-12-19). The Android build does not take its version code from
export_presets.cfg: build-android.yml:121-122 computes it from the clock and rewrites the preset
before the build (`Max(1000 + run_number, UtcNow - 1700000000)`), so 2.3.8's 97625074 is
2026-12-18T20:17:54Z minus 1700000000. Every full APK build therefore moves the base. The patch
release workflow already checks that the base PACK matches the number the dispatch declares, which
is internal consistency only: a dispatch that declares yesterday's base passes that check and then
every player who installs the new APK is refused with base_version_mismatch, silently, because
patch_fetch does not retry that reason and the status panel has no line for it.

So this reads the code out of the published APK's own assets/build_info.json - the file the client
reads (game/core/build_info.gd:10,24-32) - and compares it with what the dispatch declares and with
what the feed already offers.

  python3 tools/patch/check_feed_base.py --apk base.apk --declared 97625074 \
      --manifest-url https://raw.githubusercontent.com/<owner>/<repo>/update-feed/patch_manifest.json

Exit 0 only when every number present agrees. Exit 1 names the operands that disagree.
--selftest proves both directions offline with throwaway zips and manifests.
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

BUILD_INFO_ENTRIES = ("assets/build_info.json", "build_info.json")


def apk_code(apk_path: str) -> tuple[int, str, str]:
    """(android_version_code, version string, apk sha256) read from the APK's own bytes."""
    raw = Path(apk_path).read_bytes()
    sha = hashlib.sha256(raw).hexdigest()
    with zipfile.ZipFile(io.BytesIO(raw)) as archive:
        entry = next((n for n in BUILD_INFO_ENTRIES if n in archive.namelist()), None)
        if entry is None:
            raise SystemExit(f"{apk_path}: no build_info.json inside the APK (looked for {', '.join(BUILD_INFO_ENTRIES)})")
        info = json.loads(archive.read(entry).decode("utf8"))
    code = int(info.get("android_version_code", 0))
    if code <= 0:
        raise SystemExit(f"{apk_path}: {entry} carries android_version_code={info.get('android_version_code')!r}")
    return code, str(info.get("version", "?")), sha


def feed_base(manifest_path: str | None, manifest_url: str | None) -> tuple[int, int]:
    """(base_apk_version, patch_version) from the feed manifest, on disk or over HTTP."""
    if manifest_path:
        text = Path(manifest_path).read_text(encoding="utf8")
    elif manifest_url:
        request = urllib.request.Request(manifest_url, headers={"User-Agent": "check-feed-base"})
        with urllib.request.urlopen(request, timeout=60) as response:
            text = response.read().decode("utf8")
    else:
        raise SystemExit("no manifest given: pass --manifest or --manifest-url")
    manifest = json.loads(text)
    if not isinstance(manifest, dict):
        raise SystemExit("feed manifest is not a JSON object")
    return int(manifest.get("base_apk_version", 0)), int(manifest.get("patch_version", 0))


def check(apk: str, declared: int | None, manifest_path: str | None, manifest_url: str | None,
          release_json: str | None) -> int:
    code, version, sha = apk_code(apk)
    bad: list[str] = []
    print(f"published APK: version_code={code} version={version} sha256={sha}")
    if release_json:
        meta = json.loads(Path(release_json).read_text(encoding="utf8"))
        meta_code = int(meta.get("version_code", 0))
        meta_sha = str(meta.get("sha256", ""))
        print(f"release metadata: version_code={meta_code} sha256={meta_sha}")
        if meta_sha and meta_sha != sha:
            bad.append(f"the APK's bytes are {sha}, the release metadata says {meta_sha}")
        if meta_code and meta_code != code:
            bad.append(f"the APK carries {code}, the release metadata says {meta_code}")
    if manifest_path or manifest_url:
        base, patch = feed_base(manifest_path, manifest_url)
        print(f"feed manifest: patch_version={patch} base_apk_version={base}")
        if base != code:
            bad.append(f"the feed offers patch {patch} for base {base}, but this APK carries {code}: "
                       f"a player on this APK is refused with base_version_mismatch and told nothing")
    if declared is not None:
        print(f"this dispatch declares base_apk_version_code={declared}")
        if declared != code:
            bad.append(f"this dispatch declares base {declared}, the published APK carries {code}: "
                       f"the patch would be cut for a base the feed no longer serves")
    if bad:
        for line in bad:
            print("::error::" + line, file=sys.stderr)
        print("REFUSED", file=sys.stderr)
        return 1
    print(f"OK every number agrees on {code}")
    return 0


def _fake_apk(path: Path, code: int, version: str) -> str:
    with zipfile.ZipFile(path, "w") as archive:
        archive.writestr("assets/build_info.json",
                         json.dumps({"version": version, "android_version_code": code}))
        archive.writestr("assets/build_version.txt", version + "\n")
    return str(path)


def selftest() -> int:
    failures = 0
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        apk = _fake_apk(root / "base.apk", 97625074, "2.3.8-test")
        same = root / "manifest_same.json"
        same.write_text(json.dumps({"patch_version": 36, "base_apk_version": 97625074}), encoding="utf8")
        older = root / "manifest_older.json"
        older.write_text(json.dumps({"patch_version": 36, "base_apk_version": 96981611}), encoding="utf8")
        release_ok = root / "release_ok.json"
        release_ok.write_text(json.dumps({"version_code": 97625074,
                                          "sha256": hashlib.sha256(Path(apk).read_bytes()).hexdigest()}), encoding="utf8")
        release_bad = root / "release_bad.json"
        release_bad.write_text(json.dumps({"version_code": 97625074, "sha256": "0" * 64}), encoding="utf8")

        cases = [
            ("GREEN apk, declared base and feed all agree", 0,
             dict(apk=apk, declared=97625074, manifest_path=str(same), manifest_url=None, release_json=str(release_ok))),
            ("RED the feed still offers a patch for an older base", 1,
             dict(apk=apk, declared=97625074, manifest_path=str(older), manifest_url=None, release_json=None)),
            ("RED the dispatch declares the older base", 1,
             dict(apk=apk, declared=96981611, manifest_path=str(same), manifest_url=None, release_json=None)),
            ("RED the release metadata describes other bytes", 1,
             dict(apk=apk, declared=97625074, manifest_path=None, manifest_url=None, release_json=str(release_bad))),
        ]
        for name, want, kwargs in cases:
            got = check(**kwargs)
            ok = got == want
            failures += 0 if ok else 1
            print(f"{'ok  ' if ok else 'FAIL'} {name}: exit {got}, wanted {want}")
            print()
    print("SELFTEST", "OK" if failures == 0 else f"FAILED ({failures})")
    return 0 if failures == 0 else 1


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apk", help="path to the published APK (PowerOfChaos-Android.apk)")
    parser.add_argument("--declared", type=int, help="base_apk_version_code this dispatch declares")
    parser.add_argument("--manifest", help="feed manifest on disk")
    parser.add_argument("--manifest-url", help="feed manifest URL")
    parser.add_argument("--release-json", help="ANDROID_RELEASE.json published next to the APK")
    parser.add_argument("--selftest", action="store_true", help="prove both directions offline, then exit")
    args = parser.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.apk:
        parser.error("--apk is required (or --selftest)")
    return check(args.apk, args.declared, args.manifest, args.manifest_url, args.release_json)


if __name__ == "__main__":
    sys.exit(main())
