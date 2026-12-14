#!/usr/bin/env python3
"""Build a patch .pck from two exports of the same project, and write its manifest.

WHAT IT COMPARES: two exported packs of the same preset, produced at the SAME absolute build path
(see docs/patch-pipeline.md - the export embeds the build path in a few bookkeeping files, so two
builds at different paths differ in 5 files that carry no product change). Every file whose sha256
differs, plus every new file, goes into the patch. Nothing is decided from git: the input is the
artifact.

WHAT IT REFUSES: a target that is missing files the base has. A mounted pack can replace and add
files, it cannot delete one, so a release that drops a resource cannot travel as a patch. That is
reported as an error, not silently skipped.

Usage:
  python3 tools/patch/make_patch.py --base base.pck --target target.pck \
      --base-apk-version 97246675 --target-apk-version 97250233 --patch-version 1 \
      --out /tmp/patch/patch-1.pck --work /tmp/patch/work --godot /path/to/godot \
      [--base-commit 55c461e --target-commit f93e989] [--apk-size 127715645]
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pck import read_pack, rel_path  # noqa: E402

# Files the engine reads BEFORE any patch can be mounted, so shipping a changed copy in a patch
# would be dead weight that looks like it applied. A release that changes project settings (a new
# autoload, a display mode, a feature tag) needs a full APK; the report says so out loud.
NEVER_PATCHABLE = {
    "project.binary": "project settings are read before the patch mounts",
}
CHUNK_SIZE = 256 * 1024


def human(n):
    return f"{n:,}"


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def chunks_of(path, size):
    out = []
    offset = 0
    index = 0
    with open(path, "rb") as f:
        while offset < size:
            blob = f.read(min(CHUNK_SIZE, size - offset))
            if not blob:
                break
            out.append({"index": index, "offset": offset, "size": len(blob),
                        "sha256": hashlib.sha256(blob).hexdigest()})
            offset += len(blob)
            index += 1
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True)
    ap.add_argument("--target", required=True)
    ap.add_argument("--base-apk-version", type=int, required=True)
    ap.add_argument("--target-apk-version", type=int, required=True)
    ap.add_argument("--patch-version", type=int, required=True)
    ap.add_argument("--out", required=True, help="patch .pck to write")
    ap.add_argument("--work", required=True, help="scratch dir, must not exist yet")
    ap.add_argument("--godot", required=True, help="Godot 4.7.2 binary (PCKPacker writer)")
    ap.add_argument("--base-commit", default="")
    ap.add_argument("--target-commit", default="")
    ap.add_argument("--apk-size", type=int, default=0, help="full APK bytes this patch replaces")
    ap.add_argument("--manifest", default="", help="manifest path (default: <out>.json)")
    ap.add_argument("--notes", required=True,
                    help="one line, in Arabic, naming what this update contains. Required: the "
                         "update dialog shows it to the player, and a placeholder in front of every "
                         "player is worse than a build that refuses to publish.")
    args = ap.parse_args()

    base = read_pack(args.base)
    target = read_pack(args.target)
    if base["engine"] != target["engine"]:
        raise SystemExit(f"engine mismatch: base {base['engine']} target {target['engine']}")

    changed, added, skipped = [], [], []
    for name in sorted(target["files"]):
        entry = target["files"][name]
        if name in NEVER_PATCHABLE:
            old = base["files"].get(name)
            if old is None or old["sha256"] != entry["sha256"]:
                skipped.append({"path": name, "reason": NEVER_PATCHABLE[name]})
            continue
        old = base["files"].get(name)
        if old is None:
            added.append(name)
        elif old["sha256"] != entry["sha256"]:
            changed.append(name)
    deleted = sorted(n for n in base["files"] if n not in target["files"])
    if deleted:
        raise SystemExit(
            "target is missing files the base ships, and a mounted pack cannot delete a file:\n  "
            + "\n  ".join(deleted)
            + "\nA release that removes resources needs a full APK (or a tombstone mechanism).")

    if os.path.exists(args.work):
        raise SystemExit(f"work dir must be new: {args.work}")
    res_root = os.path.join(args.work, "res")
    os.makedirs(res_root)
    for name in changed + added:
        dest = os.path.join(res_root, rel_path(name))
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        open(dest, "wb").write(target["files"][name]["data"])
    list_path = os.path.join(args.work, "files.txt")
    with open(list_path, "w", encoding="utf8") as f:
        for name in changed + added:
            f.write(rel_path(name) + "\n")

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    if os.path.exists(args.out):
        os.remove(args.out)
    packer = os.path.join(os.path.dirname(os.path.abspath(__file__)), "pack_dir.gd")
    proc = subprocess.run([args.godot, "--headless", "--script", packer, "--",
                           "--source=" + res_root, "--list=" + list_path, "--out=" + args.out],
                          capture_output=True, text=True)
    print(proc.stdout.strip())
    if proc.returncode != 0 or not os.path.exists(args.out):
        print(proc.stderr.strip(), file=sys.stderr)
        raise SystemExit("packing the patch failed")

    size = os.path.getsize(args.out)
    digest = sha256_file(args.out)
    files = []
    for name in changed + added:
        entry = target["files"][name]
        files.append({
            "path": name,
            "size": entry["size"],
            "sha256": entry["sha256"],
            "kind": "changed" if name in changed else "added",
        })
    manifest = {
        "patch_version": args.patch_version,
        "base_apk_version": args.base_apk_version,
        "target_apk_version": args.target_apk_version,
        "engine": target["engine"],
        "patch_size_bytes": size,
        "patch_sha256": digest,
        "chunk_size": CHUNK_SIZE,
        "chunks": chunks_of(args.out, size),
        "files_count": len(files),
        "files": files,
        "not_patchable": skipped,
        "base_commit": args.base_commit,
        "target_commit": args.target_commit,
        "notes": args.notes.strip(),
        "signature": None,
        "signature_note": "unsigned: Phase 2 signs patch_sha256 with the release key",
    }
    manifest_path = args.manifest or (args.out + ".json")
    with open(manifest_path, "w", encoding="utf8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
        f.write("\n")

    print(f"notes  {manifest['notes']}")
    print(f"base   {args.base}  files={len(base['files'])}")
    print(f"target {args.target}  files={len(target['files'])}")
    print(f"changed={len(changed)} added={len(added)} deleted=0 not_patchable={len(skipped)}")
    for item in files:
        print(f"  {item['kind']:<8} {item['size']:>10} {item['sha256'][:16]} {item['path']}")
    for item in skipped:
        print(f"  SKIP     {item['path']}: {item['reason']}")
    print(f"patch  {args.out}  {human(size)} bytes  sha256={digest}")
    print(f"chunks {len(manifest['chunks'])} x {human(CHUNK_SIZE)}")
    if args.apk_size:
        print(f"vs APK {human(args.apk_size)} bytes -> patch is {100.0 * size / args.apk_size:.2f}%")
    print(f"manifest {manifest_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
