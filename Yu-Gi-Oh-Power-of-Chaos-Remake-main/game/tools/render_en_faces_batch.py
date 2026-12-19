#!/usr/bin/env python3
"""Render the loose English faces for the parked cards, in one reproducible pass.

WHAT IT DOES
For every card in the parked list (an ad_ face exists and no en_ face does), it draws the English
face with render_en_faces.py and writes it as game/assets/cards/faces/en_<passcode>.webpbin.

WHY WEBP INSIDE A .webpbin NAME
The loader (autoload/assets.gd _load_card_pack_texture) sniffs magic bytes, so it does not care
what the extension says. Loose faces exist so a card batch stops costing 30 MB, and raw PNG of a
200x290 photographic scan averages 91 KB - 38 MB for 424 faces, worse than the zip it replaces.
WebP at quality 85 measures 16.6 KB per face here, against the pack's own mean of 13.4 KB, so the
container matches what the pack already ships. build_card_faces.py writes WebP bytes into
.webpbin for the same reason.

WHY EXACTLY 200x290
The loader bilinear-resizes any other size, which would blur a face rendered sharp.

WHY 3912 IS SKIPPED
3912 Nibelung's Treasure has an English scan in its ad_ slot (LDON-EN151), so a player reads it in
English today and it needs no face. The job is 424 cards, not 425.

TEXT
--short is the face-only shortened table (face_short_en.json). A card absent from it is drawn with
its full descriptions.eng, unchanged. A card whose text does not fit any size is REPORTED and not
written: a clipped line hides an effect, so it is left for a rewrite instead.

Usage:
  python3 tools/render_en_faces_batch.py --repo . [--ids 2503,2504] [--dry-run]
"""
import argparse
import io
import json
import os
import sys
import zipfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import render_en_faces as rf  # noqa: E402

SKIP_IDS = {3912}  # already an English scan in the ad_ slot - see the docstring


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=os.path.dirname(HERE), help="the game/ directory")
    ap.add_argument("--short", default=os.path.join(HERE, "face_short_en.json"))
    ap.add_argument("--ids", default="", help="comma separated internal_ids; default every parked card")
    ap.add_argument("--dry-run", action="store_true", help="report what fits, write nothing")
    args = ap.parse_args()

    cards = {c["internal_id"]: c for c in json.load(open(os.path.join(args.repo, "assets/cards/extra_cards.json")))["cards"]}
    short = json.load(open(args.short)) if os.path.exists(args.short) else {}
    short = short.get("cards", short)
    zf = zipfile.ZipFile(os.path.join(args.repo, "assets/cards/arabic_cards.zip"))
    out_dir = os.path.join(args.repo, "assets/cards/faces")
    os.makedirs(out_dir, exist_ok=True)

    if args.ids:
        ids = [int(x) for x in args.ids.split(",") if x.strip()]
    else:
        have = {f.split(".")[0] for f in os.listdir(out_dir)}
        names = set(zf.namelist())
        ids = []
        for cid, c in cards.items():
            stem = rf.stem(c["password"])
            # A face that already ships in the pack (en_<stem>.webp) is not ours to redraw, and a
            # card with no ad_ scan has no base to draw over: the parked set is both, exactly.
            if cid in SKIP_IDS or "en_%s" % stem in have or "en_%s.webp" % stem in names:
                continue
            if "ad_%s.webp" % stem in names:
                ids.append(cid)
        ids.sort()

    written, fits, fails = 0, [], []
    for cid in ids:
        c = cards[cid]
        text = short.get(str(cid)) or c["descriptions"]["eng"]
        try:
            raw = zf.read("ad_%s.webp" % rf.stem(c["password"]))
        except KeyError:
            fails.append((cid, "no ad_ face"))
            continue
        img = Image.open(io.BytesIO(raw)).convert("RGB")
        if img.size != (200, 290):
            img = img.resize((200, 290), Image.LANCZOS)
        try:
            face = rf.render(img, c, text)
        except SystemExit as e:
            fails.append((cid, str(e)))
            continue
        fits.append(cid)
        if args.dry_run:
            continue
        buf = io.BytesIO()
        face.save(buf, "WEBP", quality=85, method=4)
        with open(os.path.join(out_dir, "en_%s.webpbin" % rf.stem(c["password"])), "wb") as fh:
            fh.write(buf.getvalue())
        written += 1

    print("candidates %d, fit %d, written %d, do not fit %d" % (len(ids), len(fits), written, len(fails)))
    for cid, why in fails:
        print("  %d  %s" % (cid, why))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
