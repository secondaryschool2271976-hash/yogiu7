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

Usage:
    python3 tools/subset_ja_font.py --source /path/to/DroidSansFallbackFull.ttf

Requires fontTools (pip install fonttools). Not needed at runtime.
"""
import argparse
import io
import os
import re
import subprocess
import sys

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..",
                    "Yu-Gi-Oh-Power-of-Chaos-Remake-main", "game")
OUT = os.path.join(GAME, "assets", "fonts", "DroidSansFallback-ja-subset.ttf")
LITERAL = re.compile(r'"([^"\n]*)"')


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


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True, help="full Droid Sans Fallback ttf")
    args = ap.parse_args()
    cps = needed_codepoints()
    print("distinct codepoints: %d" % len(cps))
    unicodes = ",".join("U+%04X" % c for c in sorted(cps))
    cmd = [sys.executable, "-m", "fontTools.subset", args.source,
           "--unicodes=" + unicodes, "--output-file=" + OUT,
           "--no-hinting", "--desubroutinize"]
    subprocess.run(cmd, check=True)
    print("wrote %s (%d bytes)" % (OUT, os.path.getsize(OUT)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
