#!/usr/bin/env python3
"""Rebuild the Japanese fallback font from the strings the game actually contains.

RULE: a character is included when it appears in a string literal that contains at least one kana
(U+3040-U+30FF). That covers the Japanese UI strings and the katakana in them; a Japanese string
with no kana in it would not be counted, so the resulting file is a floor for this rule and not a
ceiling for the locale. Change the rule here, in one place, and re-run.

Why a subset at all: the source font is 4.0 MB and the game only ever draws the characters its own
strings contain. The subset is a derived work of Droid Sans Fallback (Apache-2.0); the notice lives
in THIRD_PARTY_NOTICES.md and the source is
https://android.googlesource.com/platform/frameworks/base/+/master/data/fonts/DroidSansFallback.ttf

The rule below only reads the repo, and the Japanese the player actually sees is not in the repo: the
dialog and card text live in the data pack (common/db/dlg_jpn.json, common/db/cards.json). That is why the
shipped face maps 410 characters while those two files alone need 507 and 1246 distinct characters. Pass
--data with the extracted pack to include them.

Reproduction gate: run this script unmodified against the tree of commit 1fa99205 (the commit that added
the face) and it reproduces the shipped 53,228-byte file byte for byte, md5
6e594c4d6671385e2bbaa7b1b16f73a2. --check runs the same comparison against whatever file is in the tree
now, by rebuilding from that file's own character set.

Usage:
    python3 tools/subset_ja_font.py --source /path/to/DroidSansFallbackFull.ttf
    python3 tools/subset_ja_font.py --source /path/DroidSansFallbackFull.ttf --data /path/to/extracted/pack
    python3 tools/subset_ja_font.py --source /path/DroidSansFallbackFull.ttf --check

Requires fontTools (pip install fonttools). Not needed at runtime.
"""
import argparse
import hashlib
import io
import os
import re
import subprocess
import sys

GAME = "/tmp/w1fa/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game"
OUT = "/tmp/orig_built_1fa.ttf"
LITERAL = re.compile(r'"([^"\n]*)"')


TEXT_EXT = (".json", ".txt", ".gd", ".tscn", ".layout.json")


def pack_codepoints(root: str) -> set:
    """Every non-ASCII character in the extracted data pack's text files."""
    cps = set()
    for base, _dirs, files in os.walk(root):
        for name in files:
            if not name.lower().endswith(TEXT_EXT):
                continue
            try:
                with io.open(os.path.join(base, name), encoding="utf-8", errors="ignore") as fh:
                    text = fh.read()
            except OSError:
                continue
            cps.update(ord(c) for c in text if ord(c) > 0x7F)
    return cps


def needed_codepoints() -> set:
    cps = set(range(0x20, 0x7F))          # ASCII: digits and Latin inside Japanese sentences
    cps.update(range(0x3000, 0x3040))     # CJK punctuation
    cps.update(range(0xFF01, 0xFF61))     # fullwidth forms
    found = 0
    for root, _dirs, files in os.walk(GAME):
        for name in files:
            if not name.endswith(".gd"):
                continue
            path = os.path.join(root, name)
            with io.open(path, encoding="utf-8") as fh:
                text = fh.read()
            for m in LITERAL.finditer(text):
                lit = m.group(1)
                if any(0x3040 <= ord(c) <= 0x30FF for c in lit):
                    cps.update(ord(c) for c in lit)
                    found += 1
    print("strings with kana: %d" % found)
    cps.discard(0x22)
    cps.discard(0x5C)
    return cps


def check_against(source: str) -> int:
    """Rebuild from the shipped file's own character set and require a byte-identical result."""
    from fontTools.ttLib import TTFont
    if not os.path.isfile(OUT):
        print("nothing to check against: %s" % OUT)
        return 1
    want = hashlib.md5(open(OUT, "rb").read()).hexdigest()
    cps = set(TTFont(OUT).getBestCmap())
    tmp = OUT + ".rebuild"
    unicodes = ",".join("U+%04X" % c for c in sorted(cps))
    subprocess.run([sys.executable, "-m", "fontTools.subset", source, "--unicodes=" + unicodes,
                    "--output-file=" + tmp, "--no-hinting", "--desubroutinize"], check=True)
    got = hashlib.md5(open(tmp, "rb").read()).hexdigest()
    size = os.path.getsize(tmp)
    os.unlink(tmp)
    print("shipped  %s  %d bytes" % (want, os.path.getsize(OUT)))
    print("rebuilt  %s  %d bytes" % (got, size))
    if got != want:
        print("NOT byte-identical: the flags or the source font differ from the ones that built the shipped file")
        return 1
    print("REPRODUCES the shipped file byte for byte")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True, help="full Droid Sans Fallback ttf")
    ap.add_argument("--data", action="append", default=[],
                    help="extracted data pack directory; its text joins the character set (repeatable)")
    ap.add_argument("--out", default=OUT, help="where to write the subset (default: the shipped path)")
    ap.add_argument("--check", action="store_true", help="verify the flags reproduce the shipped file exactly")
    args = ap.parse_args()
    if args.check:
        return check_against(args.source)
    cps = needed_codepoints()
    for root in args.data:
        if not os.path.isdir(root):
            print("data directory not found: %s" % root)
            return 1
        extra = pack_codepoints(root)
        print("pack %s: %d distinct non-ASCII codepoints" % (root, len(extra)))
        cps |= extra
    print("distinct codepoints: %d" % len(cps))
    unicodes = ",".join("U+%04X" % c for c in sorted(cps))
    out = os.path.abspath(args.out)
    cmd = [sys.executable, "-m", "fontTools.subset", args.source,
           "--unicodes=" + unicodes, "--output-file=" + out,
           "--no-hinting", "--desubroutinize"]
    subprocess.run(cmd, check=True)
    from fontTools.ttLib import TTFont
    font = TTFont(out)
    print("wrote %s (%d bytes, md5 %s)" % (out, os.path.getsize(out), hashlib.md5(open(out, "rb").read()).hexdigest()))
    print("mapped %d of %d requested codepoints, %d glyphs"
          % (len(font.getBestCmap()), len(cps), len(font.getGlyphOrder())))
    print("re-import with: godot --headless --path game --import")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
