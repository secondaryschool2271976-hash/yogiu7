#!/usr/bin/env python3
"""Build the BASE pack for a patch out of the APK a player actually has.

A patch is a diff against a base, and the only base that matters is the bytes inside the installed
APK. Exporting the base commit ourselves would produce a tree that is *nearly* the same and quietly
wrong: the APK build adds build_info.json, build_version.txt and three Android-only entries, and the
export cache inside the APK was written by that build. So the base is extracted from the artifact.

The three entries the APK build adds and no export ever produces are dropped, because the target
export will not have them and a mounted pack cannot delete a file - they would show up as a
deletion and the patch build would refuse.

Usage:
  python3 tools/patch/base_from_apk.py --apk PowerOfChaos-v1.9.10.apk \
      --assets-out /tmp/base/assets --out /tmp/base.pck --godot /path/to/godot
"""
import argparse
import os
import shutil
import subprocess
import sys
import zipfile

# Entries the Android build adds that no Godot export produces.
APK_ONLY = {"_cl_", "assets.sparsepck"}
APK_ONLY_PREFIXES = ("dexopt/",)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apk", required=True)
    ap.add_argument("--assets-out", required=True, help="where to extract assets/ (must not exist)")
    ap.add_argument("--out", required=True, help="base .pck to write")
    ap.add_argument("--godot", required=True, help="Godot 4.7.2 binary (PCKPacker writer)")
    args = ap.parse_args()

    if os.path.exists(args.assets_out):
        raise SystemExit("assets-out must be new: " + args.assets_out)
    os.makedirs(args.assets_out)

    with zipfile.ZipFile(args.apk) as apk:
        names = [n for n in apk.namelist() if n.startswith("assets/") and not n.endswith("/")]
        for name in names:
            dest = os.path.join(args.assets_out, name[len("assets/"):])
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with apk.open(name) as src, open(dest, "wb") as out:
                shutil.copyfileobj(src, out)
        info = apk.read("assets/build_info.json").decode("utf8") if "assets/build_info.json" in names else ""
    print(f"extracted {len(names)} files from {args.apk}")
    print(f"build_info: {info.strip()}")

    root = args.assets_out
    rows = []
    for dirpath, _dirnames, filenames in os.walk(root):
        for filename in filenames:
            rel = os.path.relpath(os.path.join(dirpath, filename), root)
            if rel in APK_ONLY or rel.startswith(APK_ONLY_PREFIXES):
                continue
            rows.append(rel)
    rows.sort()
    dropped = len(names) - len(rows)
    list_path = args.out + ".files.txt"
    with open(list_path, "w", encoding="utf8") as f:
        f.write("\n".join(rows) + "\n")

    packer = os.path.join(os.path.dirname(os.path.abspath(__file__)), "pack_dir.gd")
    proc = subprocess.run([args.godot, "--headless", "--script", packer, "--",
                           "--source=" + root, "--list=" + list_path, "--out=" + args.out],
                          capture_output=True, text=True)
    print(proc.stdout.strip())
    if proc.returncode != 0 or not os.path.exists(args.out):
        print(proc.stderr.strip(), file=sys.stderr)
        raise SystemExit("packing the base failed")
    print(f"packed {len(rows)} files ({dropped} APK-only entries dropped) -> {args.out} "
          f"{os.path.getsize(args.out):,} bytes")


if __name__ == "__main__":
    main()
