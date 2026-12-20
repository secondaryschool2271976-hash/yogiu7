#!/usr/bin/env python3
"""Record what a phone actually has installed after taking a patch.

WHY THIS EXISTS. A patch is a full diff from the APK, so every release re-sends every file that
differs from the APK - on 2026-12-20 that was 464 files and 18,357,980 bytes for a release whose
real change against the previous patch was four files and 1,133,156 bytes. To build a pack that
carries only what a given install is missing, the builder has to know what that install HAS: the
APK's files overlaid with the patch's files. That set is this table, and it is recorded at publish
time because the pack that produced it is otherwise just a file on a branch.

The table is (path -> sha256, size) for every file the client would see. It is the whole input to
tools/patch/delta_patch.py --against.

Usage:
  python3 tools/patch/install_table.py --base base.pck --patch patch-54.pck \
      --base-apk-version 97625074 --patch-version 54 --out tables/97625074-54.json

  # a phone with no patch installed at all: the APK's own files
  python3 tools/patch/install_table.py --base base.pck \
      --base-apk-version 97625074 --patch-version 0 --out tables/97625074-0.json
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pck import read_pack  # noqa: E402


def table_of(pack_path):
    out = {}
    for name, entry in read_pack(pack_path)["files"].items():
        out[name] = {"sha256": entry["sha256"], "size": entry["size"]}
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True, help="the APK's own exported pack (the install's floor)")
    ap.add_argument("--patch", default="", help="the patch pack installed on top of it, if any")
    ap.add_argument("--base-apk-version", type=int, required=True)
    ap.add_argument("--patch-version", type=int, required=True,
                    help="0 means no patch: the table is the APK's own files")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    files = table_of(args.base)
    if args.patch:
        files.update(table_of(args.patch))
    elif args.patch_version != 0:
        raise SystemExit("--patch-version %d with no --patch would record an install that does not "
                         "exist" % args.patch_version)

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    payload = {
        "base_apk_version": args.base_apk_version,
        "patch_version": args.patch_version,
        "entries": len(files),
        "bytes": sum(v["size"] for v in files.values()),
        "files": files,
    }
    with open(args.out, "w", encoding="utf8") as f:
        json.dump(payload, f, indent=1, sort_keys=True)
        f.write("\n")
    print("install table base=%d patch=%d entries=%d bytes=%d -> %s" % (
        args.base_apk_version, args.patch_version, len(files), payload["bytes"], args.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
