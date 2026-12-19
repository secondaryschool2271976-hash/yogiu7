#!/usr/bin/env python3
"""Fail loudly when an English face is missing, orphaned or the wrong size.

WHY
The loose en_ faces are the only faces in assets/cards/faces/ that git tracks (see the exception in
.gitignore): they are authored, not split out of the zip. A card whose face is absent does not
error at runtime - it falls back to the Arabic scan, which is correct behaviour for a card nobody
has drawn yet and exactly the wrong behaviour for one we think we drew. That is a silent regression
with a player-visible symptom and no log line, so it gets a check.

WHAT IT ASSERTS
1. Every parked card (has an ad_ scan, has no en_ entry in the pack, is not skipped) has a face,
   unless it is listed in en_faces_pending.json - the batch that has not been written yet.
2. Every loose en_ face belongs to a parked card: no orphan files left behind by a rename.
3. Every face is exactly 200x290 and carries RIFF (WebP) or PNG magic bytes. Any other size gets
   bilinear-resized by the loader, which would blur a face rendered sharp.

Usage:
  python3 tools/check_en_faces.py --repo .          # exit 1 on any failure
"""
import argparse
import json
import os
import struct
import sys

SKIP_IDS = {3912}  # already an English scan in the ad_ slot


def magic_ok(path):
    head = open(path, "rb").read(12)
    return head[:4] == b"RIFF" or head[:8] == b"\x89PNG\r\n\x1a\n"


def size_of(path):
    head = open(path, "rb").read(64)
    if head[:4] == b"RIFF":
        # RIFF....WEBPVP8[ ] <4 bytes little endian w/h with 2^14 masks
        try:
            chunk = head[12:16]
            if chunk == b"VP8X":
                w = int.from_bytes(head[24:27], "little") + 1
                h = int.from_bytes(head[27:30], "little") + 1
                return (w, h)
            if chunk == b"VP8 ":
                w, h = struct.unpack("<HH", head[26:30])
                return (w & 0x3FFF, h & 0x3FFF)
        except Exception:
            return None
        return None
    if head[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", head[16:24])
    return None


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap.add_argument("--pending", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "en_faces_pending.json"))
    args = ap.parse_args()

    here = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, here)
    import render_en_faces as rf

    cards = json.load(open(os.path.join(args.repo, "assets/cards/extra_cards.json")))["cards"]
    import zipfile
    names = set(zipfile.ZipFile(os.path.join(args.repo, "assets/cards/arabic_cards.zip")).namelist())
    faces_dir = os.path.join(args.repo, "assets/cards/faces")
    pending = set()
    if os.path.exists(args.pending):
        pending = {int(x) for x in json.load(open(args.pending)).get("ids", [])}

    parked, missing, bad, have = {}, [], [], []
    for c in cards:
        cid = c["internal_id"]
        stem = rf.stem(c["password"])
        if cid in SKIP_IDS or "en_%s.webp" % stem in names or "ad_%s.webp" % stem not in names:
            continue
        parked[stem] = cid
        path = os.path.join(faces_dir, "en_%s.webpbin" % stem)
        if not os.path.exists(path):
            if cid not in pending:
                missing.append((cid, "no face and not pending"))
            continue
        have.append(cid)
        if not magic_ok(path):
            bad.append((cid, "not WebP or PNG"))
            continue
        size = size_of(path)
        if size != (200, 290):
            bad.append((cid, "size %r" % (size,)))

    orphans = []
    if os.path.isdir(faces_dir):
        for f in os.listdir(faces_dir):
            if f.startswith("en_") and f.endswith(".webpbin"):
                if f[3:-len(".webpbin")] not in parked:
                    orphans.append(f)

    present = len(have)
    print("EN_FACES parked=%d present=%d pending=%d missing=%d bad=%d orphan=%d"
          % (len(parked), present, len(pending), len(missing), len(bad), len(orphans)))
    for row in missing[:10]:
        print("  MISSING id=%d %s" % row)
    for row in bad[:10]:
        print("  BAD id=%d %s" % row)
    for f in orphans[:10]:
        print("  ORPHAN %s" % f)
    return 1 if (missing or bad or orphans) else 0


if __name__ == "__main__":
    raise SystemExit(main())
