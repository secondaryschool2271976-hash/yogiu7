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
import base64
import hashlib
import json
import os
import re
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
    # A PATCH IS NOT A VERSION (2026-12-15). These two files are how the app says which build it is:
    # BuildInfo.text() reads res://build_version.txt first (game/core/build_info.gd:8,14-19) and the
    # update check reads res://build_info.json (autoload/update_feed.gd:34-42). A mounted pack wins
    # over the APK, so a patch that shipped its own stamp made the footer read "v4-patch" instead of
    # the build the player is on, on 27 phones, and nothing on the screen said 1.10.10 any more.
    # They are stamped for the base build (build_export.sh) and skipped here, so a patch can never
    # change what version the player is told they are running. build_info.json's version_code stays
    # the base code in the APK's own copy, which is what patch_boot's gate compares against.
    "build_version.txt": "the version label belongs to the build, not to a patch",
    "build_info.json": "the build identity belongs to the build, not to a patch",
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



# ---------------------------------------------------------------------------------------------------
# La descripcion que ve el jugador. El campo acepta cualquier cosa, asi que lo que se niega a aceptar
# es el trabajo: el 14 Dec un render del dialogo mostro "وضع البطاقة في منطقة 0xaa" dentro de prosa
# arabe. 0xaa es una direccion de memoria. Un jugador no lee eso: lo lee el que copio el asunto de
# un commit en --notes.
HEX_LITERAL = re.compile(r"0[xX][0-9a-fA-F]{2,}")
HEX_RUN = re.compile(r"(?<![0-9a-zA-Z])[0-9a-fA-F]{7,40}(?![0-9a-zA-Z])")
PATHISH = re.compile(r"(/|\\|\b[A-Za-z]:\\)|\.(gd|tscn|tres|res|json|pck|zip|py|sh|cfg|godot|gdshader|import)\b")
UNDERSCORE_IDENT = re.compile(r"(?<![0-9A-Za-z])[A-Za-z][A-Za-z0-9]*_[A-Za-z0-9_]+")
# EL DIALOGO MUESTRA UNA LINEA, Y EL GUARDIA NO LO DICE HASTA DESPUES DEL EXPORT: 18 Dec, patch 21,
# cuatro lineas aprobadas por el dueno llegaron hasta "Build and sign the patch" y ahi murieron con
# "--notes is not publishable: not one line: the dialog shows a single line", despues de gastar el
# export entero. Una nota de cuatro puntos se escribe en una linea, o no se publica.
# DOS LIMITES, Y LOS DOS SE DESCUBREN TARDE SI NO ESTAN AQUI: una linea (18 Dec, cuatro puntos
# aprobados murieron en "not one line") y 200 caracteres (la misma tarde: las mismas cuatro lineas
# unidas con espacios dieron 308 y murieron en "longer than 200 characters"). La nota se escribe para
# caber, no se recorta despues: recortar es cambiarle las palabras al dueno.
NOTES_MAX = 200


def validate_notes(notes):
    """Devuelve el motivo por el que esta descripcion no puede publicarse, o None."""
    text = (notes or "").strip()
    if text == "":
        return "empty"
    if "\n" in text or "\r" in text:
        return "not one line: the dialog shows a single line"
    if len(text) > NOTES_MAX:
        return "longer than %d characters: the dialog shows one line" % NOTES_MAX
    if HEX_LITERAL.search(text):
        return "contains a hex literal (%r): a player reads a memory address" % HEX_LITERAL.search(text).group(0)
    if HEX_RUN.search(text):
        return "contains a commit sha or a long hex run (%r)" % HEX_RUN.search(text).group(0)
    if PATHISH.search(text):
        return "contains a file path or a source file name (%r)" % PATHISH.search(text).group(0)
    if UNDERSCORE_IDENT.search(text):
        return "contains an identifier with underscores (%r): that is a symbol, not a sentence" % UNDERSCORE_IDENT.search(text).group(0)
    if all(ord(ch) < 128 for ch in text):
        return "pure ASCII: the player reads Arabic, this looks like an untranslated note"
    return None


SIGNING_DOMAIN = "patch-pipeline/v1"


def signing_payload(manifest):
    """Los bytes que se firman. El cliente arma el mismo texto (patch_boot.gd): una lista de lineas,
    no el JSON, para que el orden y el formato de los numeros no dependan de nadie."""
    notes_hash = hashlib.sha256(manifest["notes"].encode("utf8")).hexdigest()
    return ("%s\n%d\n%d\n%d\n%d\n%s\n%s\n" % (
        SIGNING_DOMAIN,
        manifest["patch_version"],
        manifest["base_apk_version"],
        manifest["target_apk_version"],
        manifest["patch_size_bytes"],
        manifest["patch_sha256"],
        notes_hash,
    )).encode("utf8")


def sign_manifest(manifest, key_path, work):
    payload_path = os.path.join(work, "signing-payload.txt")
    sig_path = os.path.join(work, "signature.bin")
    open(payload_path, "wb").write(signing_payload(manifest))
    proc = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path,
                           "-out", sig_path, payload_path], capture_output=True, text=True)
    if proc.returncode != 0 or not os.path.exists(sig_path):
        raise SystemExit("signing failed: " + proc.stderr.strip())
    signature = base64.b64encode(open(sig_path, "rb").read()).decode("ascii")
    os.remove(sig_path)
    os.remove(payload_path)
    return signature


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
    ap.add_argument("--platform", default="android", choices=["android", "pc"],
                    help="which client the patch is for; the manifest carries it and the client refuses a mismatch")
    ap.add_argument("--base-commit", default="")
    ap.add_argument("--target-commit", default="")
    ap.add_argument("--apk-size", type=int, default=0, help="full APK bytes this patch replaces")
    ap.add_argument("--manifest", default="", help="manifest path (default: <out>.json)")
    ap.add_argument("--notes", required=True,
                    help="one line, in Arabic, naming what this update contains. Required: the "
                         "update dialog shows it to the player, and a placeholder in front of every "
                         "player is worse than a build that refuses to publish.")
    ap.add_argument("--sign-key", default="",
                    help="private RSA key (PEM) OUTSIDE the repo; signs the manifest. Without it "
                         "the manifest is unsigned and the client refuses to mount it.")
    args = ap.parse_args()

    problem = validate_notes(args.notes)
    if problem is not None:
        raise SystemExit("--notes is not publishable: " + problem + "\nGot: " + repr(args.notes))
    if not args.sign_key:
        raise SystemExit("--sign-key is required: an unsigned manifest cannot be mounted by a "
                         "client that verifies signatures")
    if not os.path.isfile(args.sign_key):
        raise SystemExit("signing key not found: " + args.sign_key)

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

    # EXPORT BOOKKEEPING IS NOT CONTENT (2026-12-18). The staging script strips *.uid and re-imports
    # the tree, so Godot regenerates resource uids on every export and these files differ from the
    # base's even when nothing a player can see changed. Patch 1 on PC shipped seven of them beside
    # its two real ones - four .godot/exported/*.scn, uid_cache.bin and two *.import - and the
    # owner's game crashed after the first screen, so the two could not be told apart. They are
    # dropped here unless an imported artifact changed with them: a real asset or import-setting
    # change always brings its .godot/imported/* file, and then its .import has to travel too.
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
        "platform": args.platform,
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
    }
    manifest["patch_signature"] = sign_manifest(manifest, args.sign_key, args.work)
    manifest["signature_algorithm"] = "RSA-2048 PKCS#1 v1.5, SHA-256, over patch-pipeline/v1 lines"
    manifest["signing_public_key_sha256"] = hashlib.sha256(
        subprocess.run(["openssl", "pkey", "-in", args.sign_key, "-pubout", "-outform", "DER"],
                       capture_output=True, check=True).stdout).hexdigest()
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
