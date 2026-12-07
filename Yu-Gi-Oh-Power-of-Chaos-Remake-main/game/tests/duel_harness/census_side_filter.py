#!/usr/bin/env python3
"""Which target searches respect the side their printed text names?

Every choose_zone / choose_zone_then / pick_zones_then call site in duel/core/custom_*.gd is
classified three ways:

  A  the card's printed text names the controller ("you control", "your opponent controls",
     "your side of the field") AND the filter passed to the picker compares the side
  B  the text names the controller AND the filter does not compare the side
     -> this is the wrong-side destroy class: choose_zone always walks both sides
        (custom_duel_ops.gd:3335) and only penalises the disfavoured one (:3366), so a
        missing controller check means the other side is the fallback
  C  the text names no side ("on the field"), so searching both sides is correct

Usage:
  python3 game/tests/duel_harness/census_side_filter.py \
      --data /path/to/data            # the folder holding common/db/cards.json
      [--game game] [--json OUT] [--verbose]

READ THE FAILURE MODES BEFORE TRUSTING A NUMBER
  1. The card id comes from the nearest case label above the call. A card with several
     clauses can be paired with the wrong one: that is how Raviel, Lord of Phantasms -
     Shimmering Scraper 2625 lands in B at custom_effects_monsters_1.gd:525, where the
     matched clause belongs to a different effect of the same card.
  2. The filter is resolved one level only: an inline lambda, "var x := func", or a
     "static func x". A predicate assembled inside an if/elif chain, or a call such as
     "_pred(arg)", cannot be read from the call site and is reported as undecidable.
  3. It judges against the text WE SHIP, not the real card text. Where our text drops a
     "you control" the census cannot see the defect (Raviel's summon line is the example).
  4. Buckets do not include the picker's own internals as card effects; the undecidable
     list has to be read by hand. Measured 2026-12-08 on this tree: 243 sites,
     A 88, B 1 (Raviel, see 1), C 128, undecidable 26 (hand-read to zero more defects).
"""
import argparse
import glob
import json
import os
import re
import sys

SIDE = (r"(you control|your opponent controls|on your side of the field"
        r"|on your opponent's side of the field|your opponent's side of the field|opponent controls)")
TARGETED = re.compile(r"(target|select)[^.;]{0,90}?" + SIDE, re.I)
MASS = re.compile(r"(destroy|banish|return|take control of|send)[^.;]{0,90}?" + SIDE, re.I)
COST = re.compile(r"\bby (banishing|sending|tributing|discarding)", re.I)
CODE_SIDE = re.compile(r"\b(?:pl|_pl|p2)\s*[!=]=|\bpl\s+in\b|\bp2\s+in\b")
CARD_PATS = [re.compile(r"^\s*(?:if cid ==\s*)?(\d{1,4})(?:,\s*\d+)*\s*:\s*#"),
             re.compile(r"^\s*(\d{1,4})(?:,\s*\d+)*\s*:\s*$"),
             re.compile(r"^\s*(\d{1,4})(?:,\s*\d+)*:\s"),
             re.compile(r"\bcid ==\s*(\d{1,4})")]


def load_cards(path):
    d = json.load(open(path, encoding="utf-8"))
    if isinstance(d, dict):
        for k in ("cards", "rows", "data"):
            if k in d and isinstance(d[k], list):
                return d[k]
        return list(d.values())
    return d


def card_texts(data_dir, game_dir):
    out = {}
    for path in (os.path.join(data_dir, "common/db/cards.json"),
                 os.path.join(game_dir, "assets/cards/extra_cards.json")):
        if not os.path.exists(path):
            continue
        for c in load_cards(path):
            if not isinstance(c, dict):
                continue
            try:
                iid = int(c.get("internal_id", 0))
            except Exception:
                continue
            out[iid] = ((c.get("names") or {}).get("eng", ""),
                        (c.get("descriptions") or {}).get("eng", "") or "")
    return out


def balanced(s, start):
    depth = 0
    for i in range(start, len(s)):
        if s[i] in "([{":
            depth += 1
        elif s[i] in ")]}":
            depth -= 1
            if depth == 0:
                return s[start:i + 1]
    return s[start:]


def split_args(s):
    """s starts at the call's '(' ; returns the top-level arguments."""
    depth = 0
    parts, cur = [], ""
    for ch in s:
        if ch in "([{":
            depth += 1
            if depth == 1:
                continue
        elif ch in ")]}":
            depth -= 1
            if depth == 0:
                parts.append(cur)
                return parts
        if ch == "," and depth == 1:
            parts.append(cur)
            cur = ""
            continue
        cur += ch
    parts.append(cur)
    return parts


def card_above(lines, li):
    for j in range(li, max(-1, li - 120), -1):
        for p in CARD_PATS:
            m = p.search(lines[j])
            if m:
                return int(m.group(1))
    return None


def text_side(txt):
    """True when the printed text names the controller of the thing being targeted."""
    if not txt:
        return None, ""
    for pat in (TARGETED, MASS):
        for m in pat.finditer(txt):
            g = m.group(0)
            # "by banishing ... you control" is a cost; "equal to the number of X you control"
            # is a count, not the side of the target
            if not COST.search(g) and "number of" not in g:
                return True, g.strip()
    return False, ""


def resolve_filter(src, lines, li, col):
    buf = "\n".join(lines[li:li + 40])
    call = balanced(buf, col)
    args = split_args(call)
    filt = args[2] if len(args) > 2 else ""
    if "func(" in filt:
        return filt, "inline"
    name = filt.strip()
    if not re.match(r"^[A-Za-z_][A-Za-z_0-9]*$", name):
        return "", "unresolved-arg:" + name[:40]
    m = re.search(r"\bvar\s+" + re.escape(name) + r"\s*:?=\s*func", src)
    if m:
        dl = src.rfind("\n", 0, m.start()) + 1
        indent = len(src[dl:m.start()]) - len(src[dl:m.start()].lstrip())
        rest = src[m.start():].split("\n")
        body = [rest[0]]
        for ln in rest[1:22]:
            if ln.strip() and (len(ln) - len(ln.lstrip())) <= indent:
                break
            body.append(ln)
        return "\n".join(body), "named:" + name
    m = re.search(r"\n(?:static )?func\s+" + re.escape(name) + r"\s*\(", src)
    if m:
        start = m.start() + 1
        nxt = [e for e in (src.find("\nstatic func ", start + 5), src.find("\nfunc ", start + 5)) if e > 0]
        return src[start:(min(nxt) if nxt else len(src))], "named:" + name
    return "", "named-unresolved:" + name


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", required=True, help="folder holding common/db/cards.json")
    ap.add_argument("--game", default="game", help="the Godot project folder (default: game)")
    ap.add_argument("--json", help="write every row as JSON to this path")
    ap.add_argument("--verbose", action="store_true", help="print the A and C samples too")
    args = ap.parse_args()

    texts = card_texts(args.data, args.game)
    rows = []
    for f in sorted(glob.glob(os.path.join(args.game, "duel/core/custom_*.gd"))):
        src = open(f, encoding="utf-8").read()
        lines = src.split("\n")
        for li, l in enumerate(lines):
            m = re.search(r"(choose_zone(?:_then)?|pick_zones_then)\s*\(", l)
            if not m or "static func" in l:
                continue
            cid = card_above(lines, li)
            body, kind = resolve_filter(src, lines, li, m.end() - 1)
            name, txt = texts.get(cid, ("", "")) if cid else ("", "")
            code_side = bool(CODE_SIDE.search(body)) if body else None
            tside, clause = text_side(txt)
            rows.append(dict(file=os.path.basename(f), line=li + 1, cid=cid, card=name,
                             clause=clause, kind=kind, text_side=tside, code_side=code_side,
                             filter=" ".join(body.split())[:300]))

    dec = [r for r in rows if r["text_side"] is not None and r["code_side"] is not None]
    A = [r for r in dec if r["text_side"] and r["code_side"]]
    B = [r for r in dec if r["text_side"] and not r["code_side"]]
    C = [r for r in dec if not r["text_side"]]
    D = [r for r in rows if r["text_side"] is None or r["code_side"] is None]

    print("call sites: %d" % len(rows))
    print("  A text names the controller AND the filter checks it : %d" % len(A))
    print("  B text names the controller AND the filter does NOT  : %d" % len(B))
    print("  C text names no side (both sides correct)            : %d" % len(C))
    print("  - undecidable, read by hand                          : %d" % len(D))
    print()
    print("B - every one of these needs a human read (see failure mode 1):")
    for r in B:
        print("  %s:%d  %s (%s)\n    text: %s\n    filter (%s): %s" %
              (r["file"], r["line"], r["card"], r["cid"], r["clause"], r["kind"], r["filter"][:200]))
    print()
    print("undecidable:")
    for r in D:
        print("  %s:%d  %s (%s)  kind=%s  text_side=%s code_side=%s" %
              (r["file"], r["line"], r["card"], r["cid"], r["kind"], r["text_side"], r["code_side"]))
    if args.verbose:
        print()
        print("A sample:")
        for r in A[:10]:
            print("  %s:%d  %s | %s | %s" % (r["file"], r["line"], r["card"], r["clause"], r["filter"][:130]))
    if args.json:
        json.dump(rows, open(args.json, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main())
