#!/usr/bin/env python3
"""Corpus index and diff selector for the duel harness.

BUILD:  python3 tools/corpus_index.py build [--harness DIR] [--out FILE]
SELECT: python3 tools/corpus_index.py select --index FILE [--rev RANGE | --files a,b]

The index records, per fixture file: cell count, act kinds, the card ids its cells
mention in two confidence tiers, and which cells are controls. It also records the
commit it was built from, so an index on disk cannot be mistaken for one built at a
different tree.

SELECTION RULES (from the row that asked for this tool):
  * a change to duel_harness.gd selects EVERYTHING - the harness is the instrument
    every cell runs through, and a harness change has already moved a cell's verdict;
  * a change to a fixture selects that fixture (its controls are cells inside it);
  * a code change selects the files whose cells mention a card id or an act kind
    that appears in the diff;
  * anything unresolved selects EVERYTHING and says why.

THE GAP IS PRINTED, NOT INFERRED. Three classes of number are named in the output
rather than silently dropped:
  WEAK     a 100-999 id. Cards that low exist (966 JoeyFlute), but so do zone
           numbers, counts and indexes, so these are a second tier: they select,
           and the line says they did.
  LINE-REF a number that came from a "file:1234" reference rather than a value.
           It still selects (over-selection is the safe direction) but the line
           says where it came from, so a surprising selection has a visible cause.
  UNKNOWN  a number the corpus index does not know at all. Printed by name; there
           is nothing to widen to, but a human must be able to see it.
A diff that touches card 966 AND a four-digit card must not report a clean subset
with 966's cells missing: that is a partial selection that looks complete, which is
the worst outcome of the three.
"""
import json, os, re, subprocess, sys

STRONG_MIN, STRONG_MAX = 1000, 9999
WEAK_MIN, WEAK_MAX = 100, 999
YEAR_MIN, YEAR_MAX = 1900, 2100        # "2026" in a note is a date, not a card
SEC_PER_CELL = 10.0                    # measured 7.3-16.7 s/cell on this box, 1 core
TOKEN_RE = re.compile(r'(?<![\w.])(\d{3,4})(?![\w])')
LINE_REF_RE = re.compile(r'[\w./-]+\.(?:gd|json|md):(\d{3,4})')
KIND_RE = re.compile(r'"(?:kind|act)"\s*:\s*"([a-z0-9_]+)"')
# A FALLBACK IS NOT A CHOICE (parent, 2026-12-31). The count alone reads like a decision, so the
# line says what the diff is: it has no card scope, and the full set is the only honest answer.
NO_SCOPE = ("THIS DIFF HAS NO CARD SCOPE - it touches no fixture and no card id, so the corpus "
            "cannot be scoped to it and the full set is the only honest answer. A tooling or "
            "harness change lands on the gate alone; the corpus is not run.")


def is_year(n):
    return YEAR_MIN <= n <= YEAR_MAX


def walk_ints(obj, strong, weak):
    if isinstance(obj, dict):
        for v in obj.values():
            walk_ints(v, strong, weak)
    elif isinstance(obj, list):
        for v in obj:
            walk_ints(v, strong, weak)
    elif isinstance(obj, int) and not isinstance(obj, bool):
        if STRONG_MIN <= obj <= STRONG_MAX and not is_year(obj):
            strong.add(obj)
        elif WEAK_MIN <= obj <= WEAK_MAX:
            weak.add(obj)


def cell_kinds(cell):
    kinds = set()
    act = cell.get("act")
    if isinstance(act, dict):
        if isinstance(act.get("kind"), str):
            kinds.add(act["kind"])
        steps = act.get("steps")
        if isinstance(steps, list):
            for st in steps:
                if isinstance(st, dict) and isinstance(st.get("kind"), str):
                    kinds.add(st["kind"])
    for key in ("kind", "act_kind"):
        if isinstance(cell.get(key), str):
            kinds.add(cell[key])
    return kinds


def is_control(cell):
    if cell.get("expect_fail") is True:
        return True
    if str(cell.get("role", "")).lower() == "control":
        return True
    return "control" in str(cell.get("name", "")).lower()


def build(harness_dir, built_from):
    files = {}
    for name in sorted(os.listdir(harness_dir)):
        if not name.endswith(".json"):
            continue
        try:
            data = json.load(open(os.path.join(harness_dir, name), encoding="utf8"))
        except Exception:
            continue
        if not isinstance(data, dict) or not isinstance(data.get("scenarios"), list):
            continue                      # a `cases` file runs nothing
        strong, weak, kinds, controls = set(), set(), set(), []
        for cell in data["scenarios"]:
            if not isinstance(cell, dict):
                continue
            walk_ints(cell, strong, weak)
            kinds |= cell_kinds(cell)
            if is_control(cell):
                controls.append(str(cell.get("name", ""))[:80])
        files[name] = {"cells": len(data["scenarios"]), "act_kinds": sorted(kinds),
                       "cards": sorted(strong), "weak_cards": sorted(weak), "controls": controls}
    return files


def select(files, names, text, harness_name="duel_harness.gd"):
    notes = []
    if any(os.path.basename(n) == harness_name for n in names):
        return set(files), ["the harness itself changed - every cell runs through it"]

    chosen = set()
    for n in names:
        base = os.path.basename(n)
        if base in files and "/duel_harness/" in n:
            chosen.add(base)
            notes.append(f"fixture changed: {base}")

    code_names = [n for n in names if n.endswith(".gd")]
    if code_names:
        line_refs = {int(m) for m in LINE_REF_RE.findall(text)}
        tokens = {int(m) for m in TOKEN_RE.findall(text)}
        strong = {t for t in tokens if STRONG_MIN <= t <= STRONG_MAX and not is_year(t) and t not in line_refs}
        weak = {t for t in tokens if WEAK_MIN <= t <= WEAK_MAX}
        years = {t for t in tokens if is_year(t)}
        kinds = set(KIND_RE.findall(text))
        known_strong = {c for f in files.values() for c in f["cards"]}
        known_weak = {c for f in files.values() for c in f["weak_cards"]}

        for base, info in files.items():
            if set(info["cards"]) & strong:
                chosen.add(base)
            if set(info["weak_cards"]) & weak:
                chosen.add(base)
            if set(info["act_kinds"]) & kinds:
                chosen.add(base)

        notes.append(f"code change: {len(code_names)} .gd file(s), {len(strong)} strong id(s), "
                     f"{len(weak)} weak id(s), {len(kinds)} act kind(s) in the diff")
        if weak & known_weak:
            notes.append("WEAK IDs used (100-999: could be a card, could be a zone/count): "
                         + ", ".join(str(w) for w in sorted(weak & known_weak)))
        if line_refs:
            notes.append("LINE-REF taken as candidate ids (a file:NNNN reference, not a value): "
                         + ", ".join(str(l) for l in sorted(line_refs)))
        unknown = (tokens - years) - known_strong - known_weak
        if unknown:
            notes.append("UNKNOWN tokens (in the diff, in no fixture): "
                         + ", ".join(str(u) for u in sorted(unknown)))
        if years:
            notes.append(f"ignored as dates: {', '.join(str(y) for y in sorted(years))}")
        if not chosen:
            return set(files), notes + [NO_SCOPE]
    if not chosen:
        return set(files), notes + [NO_SCOPE]
    return chosen, notes


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    args = {k.lstrip("-"): v for k, v in (a.split("=", 1) for a in argv[2:] if "=" in a)}
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for cand in (os.path.join(root, "game"),
                 os.path.join(root, "Yu-Gi-Oh-Power-of-Chaos-Remake-main", "game")):
        if os.path.isdir(os.path.join(cand, "tests", "duel_harness")):
            root_game = cand
            break
    else:
        root_game = os.path.join(root, "game")
    harness = args.get("harness", os.path.join(root_game, "tests", "duel_harness"))

    if argv[1] == "build":
        head = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
        files = build(harness, head)
        out = args.get("out", os.path.join(root, "tools", "corpus_index.json"))
        payload = {"built_from": head, "files": files,
                   "totals": {"files": len(files), "cells": sum(f["cells"] for f in files.values())}}
        json.dump(payload, open(out, "w", encoding="utf8"), sort_keys=True, separators=(",", ":"))
        print(f"index: {payload['totals']['files']} files, {payload['totals']['cells']} cells, "
              f"built from {head[:8]} -> {out}")
        return 0

    if argv[1] == "select":
        idx = json.load(open(args["index"], encoding="utf8"))
        files = idx["files"]
        head = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
        built = idx.get("built_from", "unknown")
        if built != head:
            print(f"!! INDEX STALE: built from {built[:8]}, tree is {head[:8]} - rebuild before trusting a clean subset")
        if "rev" in args:
            names = subprocess.run(["git", "diff", "--name-only", args["rev"]],
                                   capture_output=True, text=True).stdout.split()
            text = subprocess.run(["git", "diff", "-U0", args["rev"]],
                                  capture_output=True, text=True).stdout
        else:
            names = [n.strip() for n in args.get("files", "").split(",") if n.strip()]
            text = ""
            for n in names:
                p = os.path.join(root, n)
                if os.path.exists(p):
                    text += open(p, encoding="utf8", errors="ignore").read()
        chosen, notes = select(files, names, text)
        cells = sum(files[b]["cells"] for b in chosen)
        print(f"changed: {len(names)} path(s)")
        for n in notes:
            print(f"  {n}")
        print(f"selected: {len(chosen)} file(s), {cells} cell(s), "
              f"~{cells * SEC_PER_CELL / 3600:.2f} h at {SEC_PER_CELL:.0f} s/cell")
        for b in sorted(chosen)[:40]:
            print(f"  {b}  ({files[b]['cells']} cells)")
        if len(chosen) > 40:
            print(f"  ... and {len(chosen) - 40} more")
        return 0

    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
