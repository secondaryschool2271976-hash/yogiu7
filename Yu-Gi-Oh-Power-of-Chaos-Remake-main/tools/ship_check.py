#!/usr/bin/env python3
"""Fail when a res:// path referenced from a file that SHIPS is not in the publication allowlist.

Two gates decide whether a file ships: the export preset's include_filter in
game/export_presets.cfg, and tools/prepare_public.py's allowed(). This checks the
second, which a source test cannot see: a file referenced by shipping code but
dropped by the allowlist exists on disk, is green in every source test, and is
absent on the device. That is the class that cost .101 to .104.

Rules:
  * only references from a file that itself ships are checked (a test .tscn that
    references a test script is irrelevant: neither ships);
  * a reference with a format placeholder, a trailing slash, or no file suffix is
    reported as dynamic, not as a missing file;
  * an absent path under game/assets/ is a failure (assets are repo content);
    any other absent path is a warning, because the build produces it (data pack,
    bundled/, build_info.json) and a check that cries wolf is the disease here.

Exit 1 on any failure, 0 otherwise. Warnings never fail.

Usage: python3 ship_check.py --root <repo root containing tools/ and game/>
"""
from __future__ import annotations
import argparse, posixpath, re, subprocess, sys
from pathlib import Path

FILE_SUFFIXES = {".json", ".png", ".jpg", ".jpeg", ".ttf", ".otf", ".zip", ".pck", ".bin",
                 ".gd", ".tscn", ".tres", ".sha256", ".txt", ".md", ".cfg", ".gdshader", ".svg", ".ico", ".mp3"}
ASSET_SUFFIXES = {".json", ".png", ".jpg", ".jpeg", ".ttf", ".otf", ".zip", ".pck", ".bin", ".mp3", ".svg", ".ico"}

PATTERNS = [
    ("load", re.compile(r'\b(?:load|preload|ResourceLoader\.load)\s*\(\s*"res://([^"]+)"')),
    ("fileaccess", re.compile(r'FileAccess\.(?:get_file_as_string|get_as_text|open)\s*\(\s*"res://([^"]+)"')),
    ("ext_resource", re.compile(r'\[ext_resource[^\]]*?path="res://([^"]+)"')),
    ("res_literal", re.compile(r'"res://([^"\s]+)"')),
]
DYNAMIC = [re.compile(r'"res://"\s*\+'), re.compile(r'res://%s'), re.compile(r'"res://[^"]*"\s*\.format\(')]


CARD_SLOT_FLOOR = 10


def card_index_gate(root: Path) -> bool:
    """Fail when a card row cannot reach the engine, or when the free index slots run out.

    A row above CardTables.MAX_INDEX is dropped by the merge and then looks exactly like a row that
    was never added: the card is missing from the pool, nothing logs where a lane reads, and the next
    person measures a card that does not exist rather than a row that was refused. The floor exists
    so the card-addition lanes hear about the ceiling before a release runs out of slots, not after.
    The count is printed on every build so it is in the log the lane already reads.
    """
    script = root / "game" / "tests" / "check_pool_indices.py"
    if not script.exists():
        print("== FAIL card index check is missing: %s" % script)
        return False
    proc = subprocess.run([sys.executable, str(script)], cwd=str(root),
                          capture_output=True, text=True)
    for line in (proc.stdout or "").splitlines() + (proc.stderr or "").splitlines():
        print("   " + line)
    if proc.returncode != 0:
        print("== FAIL card index: a row in extra_cards.json cannot reach the engine (rc=%d)" % proc.returncode)
        return False
    found = re.search(r"free_addable=(\d+)", proc.stdout or "")
    if not found:
        print("== FAIL card index: no free_addable count in the output, so this gate cannot judge it")
        return False
    free = int(found.group(1))
    if free < CARD_SLOT_FLOOR:
        print("== FAIL free card index slots: %d left, the floor is %d" % (free, CARD_SLOT_FLOOR))
        return False
    print("== CARD INDEX OK: %d free slot(s) left, floor %d" % (free, CARD_SLOT_FLOOR))
    return True


def norm(res_path: str) -> str:
    return posixpath.normpath("game/" + res_path.lstrip("/"))


def looks_dynamic(res_path: str) -> bool:
    if "%" in res_path or "{" in res_path or res_path.endswith("/"):
        return True
    return posixpath.splitext(res_path)[1].lower() not in FILE_SUFFIXES


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--show-warnings", type=int, default=12)
    args = ap.parse_args()
    root = Path(args.root).resolve()
    sys.path.insert(0, str(root / "tools"))
    try:
        from prepare_public import allowed
    except Exception as exc:
        print("SHIP CHECK ERROR: cannot import prepare_public.allowed from %s/tools: %s" % (root, exc))
        return 2
    game = root / "game"
    if not game.is_dir():
        print("SHIP CHECK ERROR: no game/ under %s" % root)
        return 2

    refs: dict[str, list[tuple[str, int, str]]] = {}
    dynamic: list[tuple[str, int, str]] = []
    scanned = skipped_src = 0
    for f in sorted(list(game.rglob("*.gd")) + list(game.rglob("*.tscn")) + list(game.rglob("*.tres"))):
        try:
            text = f.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        scanned += 1
        rel_src = f.relative_to(root).as_posix()
        if not allowed(Path(rel_src)):
            skipped_src += 1
            continue
        for i, line in enumerate(text.split("\n"), 1):
            for kind, pat in PATTERNS:
                for m in pat.finditer(line):
                    raw = m.group(1).split("?")[0]
                    if looks_dynamic(raw):
                        dynamic.append((rel_src, i, "res://" + raw))
                        continue
                    refs.setdefault(norm(raw), []).append((rel_src, i, kind))
            if any(p.search(line) for p in DYNAMIC):
                dynamic.append((rel_src, i, line.strip()[:110]))

    # The failure condition is exactly the class that cost .101 to .104: a file that is
    # in the repo under game/ and is NOT allowed, or an assets/ path the code expects and
    # the repo does not have. Anything else that is absent is runtime or generated
    # (the data pack, bundled/, build_info.json) and is a warning, because a check that
    # cries wolf is the disease this script exists to cure.
    not_allowed, missing_asset, missing_other = [], [], []
    for target in sorted(refs):
        if not (root / target).exists():
            # Assets are repo content, not build output, so an absent assets/ path is a
            # failure. Everything else absent (data pack, bundled/, build_info.json) is
            # produced by the build and is reported as a warning to be verified once.
            if target.startswith("game/assets/"):
                missing_asset.append((target, refs[target][:3]))
            else:
                missing_other.append((target, refs[target][:3]))
            continue
        if not allowed(Path(target)):
            not_allowed.append((target, refs[target][:3]))

    shipped = [p.relative_to(root).as_posix() for p in sorted(game.rglob("*"))
               if p.is_file() and allowed(p.relative_to(root))]
    unreferenced = [s for s in shipped if s.startswith("game/assets/") and s not in refs]

    print("== SHIP CHECK root=%s files_scanned=%d sources_that_ship=%d res_paths=%d shipped_game_files=%d"
          % (root.name, scanned, scanned - skipped_src, len(refs), len(shipped)))
    if not_allowed:
        print("== FAIL referenced by shipping code but NOT allowed: %d" % len(not_allowed))
        for target, sites in not_allowed:
            src, line, kind = sites[0]
            print("   %s  <- %s:%d (%s)%s" % (target, src, line, kind, "" if len(sites) == 1 else "  +%d more" % (len(sites) - 1)))
    if missing_asset:
        print("== FAIL referenced asset not in the repo: %d" % len(missing_asset))
        for target, sites in missing_asset:
            src, line, kind = sites[0]
            print("   %s  <- %s:%d (%s)" % (target, src, line, kind))
    if missing_other:
        print("== WARN referenced path not in the repo, no asset suffix (runtime or pack): %d" % len(missing_other))
        for target, sites in missing_other[: args.show_warnings]:
            print("   %s  <- %s:%d" % (target, sites[0][0], sites[0][1]))
    if dynamic:
        print("== WARN res:// resolved at run time, not checkable statically: %d" % len(dynamic))
        for src, line, text in dynamic[: args.show_warnings]:
            print("   %s:%d  %s" % (src, line, text))
    if unreferenced:
        print("== WARN shipped assets nothing references statically: %d" % len(unreferenced))
        for s in unreferenced[: args.show_warnings]:
            print("   %s" % s)
    cards_ok = card_index_gate(root)
    if not not_allowed and not missing_asset and cards_ok:
        print("== SHIP CHECK OK: every statically referenced res:// file ships")
        return 0
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
