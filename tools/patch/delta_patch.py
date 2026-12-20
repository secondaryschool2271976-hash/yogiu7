#!/usr/bin/env python3
"""Build a patch that carries only what one installed version is missing.

WHY. make_patch.py diffs the target export against the APK, so every release re-sends everything
that ever changed since the APK: patch 55 was 464 files / 18,357,980 bytes while its real change
against patch 54 was 4 files / 1,133,156 bytes. The other 460 files were already on the phone.
This tool diffs the same target export against an INSTALL TABLE (what a given version actually has,
recorded by tools/patch/install_table.py) and ships the difference.

WHAT IT IS NOT. It is not a chain of adjacent deltas. A phone on 50 that skipped 51-54 asks for the
pack built against 50 and gets everything it missed in one download, because the table it is diffed
against is the whole installed tree, not the previous patch.

THE MOUNT IS A STACK, AND THAT IS WHY THE PACK IS SAFE. A client mounts every pack it has, oldest
first, so the tree it ends up with is the APK plus every layer it installed - which is exactly the
install table this pack was built against. A client that mounted this pack alone would fall back to
APK content for every file it does not carry, so the manifest names the installed version it was
built for (base_patch_version) and the client refuses it unless that is the version it reports.

THE SIGNATURE COVERS THE LAYER, NOT JUST THE NUMBERS. patch-pipeline/v1 signs patch_version, base,
target, size, sha256 and the notes hash. A delta that mounted against the wrong base is a wrong
tree that boots, so v2 adds base_patch_version and the layer list (each layer's patch_version and
pack sha256) to the signed lines. The client rebuilds those lines itself; a v1 client never asks for
a v2 manifest, so nothing old breaks.

Usage:
  python3 tools/patch/delta_patch.py --target target-shipping.pck \
      --against tables/97625074-54.json --base-apk-version 97625074 \
      --target-apk-version 97625074 --patch-version 55 --base-patch-version 54 \
      --out patch-55-from-54.pck --work /tmp/work55 --godot /path/to/godot \
      --sign-key /path/to/key.pem --notes "one line, Arabic"
"""
import argparse
import base64
import hashlib
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pck import read_pack, rel_path  # noqa: E402
from make_patch import (CHUNK_SIZE, NEVER_PATCHABLE, chunks_of, human,  # noqa: E402
                        sha256_file, validate_notes)

SIGNING_DOMAIN_V2 = "patch-pipeline/v2"


def signing_payload_v2(manifest):
    """The bytes that get signed. A list of lines, never the JSON: no number formatting, no key
    ordering, nothing that a different language would write differently."""
    notes_hash = hashlib.sha256(manifest["notes"].encode("utf8")).hexdigest()
    lines = [
        SIGNING_DOMAIN_V2,
        str(manifest["patch_version"]),
        str(manifest["base_apk_version"]),
        str(manifest["target_apk_version"]),
        str(manifest["patch_size_bytes"]),
        manifest["patch_sha256"],
        notes_hash,
        str(manifest["base_patch_version"]),
        str(len(manifest["layers"])),
    ]
    for layer in manifest["layers"]:
        lines.append(str(layer["patch_version"]))
        lines.append(layer["patch_sha256"])
    return ("\n".join(lines) + "\n").encode("utf8")


def sign_manifest_v2(manifest, key_path, work):
    payload_path = os.path.join(work, "signing-payload-v2.txt")
    sig_path = os.path.join(work, "signature-v2.bin")
    open(payload_path, "wb").write(signing_payload_v2(manifest))
    proc = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path,
                           "-out", sig_path, payload_path], capture_output=True, text=True)
    if proc.returncode != 0 or not os.path.exists(sig_path):
        raise SystemExit("signing failed: " + proc.stderr.strip())
    signature = base64.b64encode(open(sig_path, "rb").read()).decode("ascii")
    os.remove(sig_path)
    os.remove(payload_path)
    return signature


def select_files(target, against):
    """Which of the target's files the install does not already have, in the same order and with the
    same refusals make_patch.py applies to a patch against the APK."""
    changed, added, skipped = [], [], []
    for name in sorted(target):
        entry = target[name]
        if name in NEVER_PATCHABLE:
            old = against.get(name)
            if old is None or old["sha256"] != entry["sha256"]:
                skipped.append({"path": name, "reason": NEVER_PATCHABLE[name]})
            continue
        old = against.get(name)
        if old is None:
            added.append(name)
        elif old["sha256"] != entry["sha256"]:
            changed.append(name)

    # Export bookkeeping is not content (make_patch.py, 2026-12-18): uid churn and the exported
    # scene cache differ between two exports of the same tree, and shipping them beside real changes
    # is how patch 1 on PC made a crash impossible to attribute. An .import only travels when an
    # imported artifact changed with it.
    imported_changed = any(n.startswith(".godot/imported/") for n in changed + added)
    kept = []
    for name in changed + added:
        if name.startswith(".godot/exported/") or name == ".godot/uid_cache.bin":
            skipped.append({"path": name, "reason": "export cache: regenerated by every export, not content"})
            continue
        if name.endswith(".import") and not imported_changed:
            skipped.append({"path": name, "reason": "import descriptor uid churn, and no imported artifact changed"})
            continue
        kept.append(name)
    changed = [n for n in changed if n in kept]
    added = [n for n in added if n in kept]

    deleted = sorted(n for n in against if n not in target)
    if deleted:
        raise SystemExit(
            "the install has files the target does not, and a mounted pack cannot delete one:\n  "
            + "\n  ".join(deleted[:40])
            + ("\n  ... and %d more" % (len(deleted) - 40) if len(deleted) > 40 else ""))
    return changed, added, skipped


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--target", required=True, help="export of the tree to reach")
    ap.add_argument("--against", required=True, help="install table the pack is built against")
    ap.add_argument("--base-apk-version", type=int, required=True)
    ap.add_argument("--target-apk-version", type=int, required=True)
    ap.add_argument("--patch-version", type=int, required=True)
    ap.add_argument("--base-patch-version", type=int, required=True,
                    help="the installed patch version this pack is for; the client refuses it "
                         "unless that is the version it reports")
    ap.add_argument("--out", required=True)
    ap.add_argument("--work", required=True, help="scratch dir, must not exist yet")
    ap.add_argument("--godot", required=True)
    ap.add_argument("--platform", default="android", choices=["android", "pc"])
    ap.add_argument("--base-commit", default="")
    ap.add_argument("--target-commit", default="")
    ap.add_argument("--manifest", default="")
    ap.add_argument("--notes", required=True)
    ap.add_argument("--sign-key", required=True)
    args = ap.parse_args()

    problem = validate_notes(args.notes)
    if problem is not None:
        raise SystemExit("--notes is not publishable: " + problem + "\nGot: " + repr(args.notes))
    if not os.path.isfile(args.sign_key):
        raise SystemExit("signing key not found: " + args.sign_key)

    table = json.load(open(args.against, encoding="utf8"))
    if int(table["base_apk_version"]) != args.base_apk_version:
        raise SystemExit("install table is for base %s, this patch declares %d" % (
            table["base_apk_version"], args.base_apk_version))
    if int(table["patch_version"]) != args.base_patch_version:
        raise SystemExit("install table is version %s, --base-patch-version is %d" % (
            table["patch_version"], args.base_patch_version))
    against = table["files"]

    target_pack = read_pack(args.target)
    target = target_pack["files"]
    changed, added, skipped = select_files(target, against)
    if not changed and not added:
        raise SystemExit("nothing to ship: this install already has every file the target has")

    if os.path.exists(args.work):
        raise SystemExit("work dir must be new: " + args.work)
    res_root = os.path.join(args.work, "res")
    os.makedirs(res_root)
    for name in changed + added:
        dest = os.path.join(res_root, rel_path(name))
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        open(dest, "wb").write(target[name]["data"])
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
        raise SystemExit("packing the delta failed")

    size = os.path.getsize(args.out)
    digest = sha256_file(args.out)
    files = [{"path": n, "size": target[n]["size"], "sha256": target[n]["sha256"],
              "kind": "changed" if n in changed else "added"} for n in changed + added]
    manifest = {
        "patch_version": args.patch_version,
        "platform": args.platform,
        "base_apk_version": args.base_apk_version,
        "target_apk_version": args.target_apk_version,
        "base_patch_version": args.base_patch_version,
        "engine": target_pack["engine"],
        "patch_size_bytes": size,
        "patch_sha256": digest,
        "chunk_size": CHUNK_SIZE,
        "chunks": chunks_of(args.out, size),
        "files_count": len(files),
        "files": files,
        "layers": [{"patch_version": args.patch_version, "patch_sha256": digest,
                    "patch_size_bytes": size}],
        "not_patchable": skipped,
        "base_commit": args.base_commit,
        "target_commit": args.target_commit,
        "notes": args.notes.strip(),
        "signature": None,
    }
    manifest["patch_signature"] = sign_manifest_v2(manifest, args.sign_key, args.work)
    manifest["signature_algorithm"] = "RSA-2048 PKCS#1 v1.5, SHA-256, over patch-pipeline/v2 lines"
    manifest["signing_public_key_sha256"] = hashlib.sha256(
        subprocess.run(["openssl", "pkey", "-in", args.sign_key, "-pubout", "-outform", "DER"],
                       capture_output=True, check=True).stdout).hexdigest()
    manifest_path = args.manifest or (args.out + ".json")
    with open(manifest_path, "w", encoding="utf8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
        f.write("\n")

    print("against  base=%d patch=%d entries=%d" % (args.base_apk_version,
                                                    args.base_patch_version, len(against)))
    print("changed=%d added=%d not_patchable=%d" % (len(changed), len(added), len(skipped)))
    for item in files:
        print("  %-8s %10d %s %s" % (item["kind"], item["size"], item["sha256"][:16], item["path"]))
    print("delta  %s  %s bytes  sha256=%s" % (args.out, human(size), digest))
    print("manifest %s" % manifest_path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
