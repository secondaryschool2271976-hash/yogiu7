#!/usr/bin/env python3
"""Refuse to call a result shippable unless it was measured on a tree the build contains.

Every lane measures on its own branch. Three lanes in one morning reported work that was careful and
correct and had been measured against a tree one release behind the one that ships, so the result
could not transfer. In every case the number was right and the address was wrong.

Ancestry alone does not catch this. The 1.4.7 release commit is a perfectly good ancestor of the
1.4.8 tip, and a lane anchored on it still measured a launcher.gd 128 lines shorter than the one
that ships. So the gate asks two questions:

  1. Is the base an ancestor of the release tip?           (are you on the release line at all)
  2. Is every file the result depends on identical at the tip?  (has that file changed since)

    python3 game/tools/lane_base_gate.py --base <commit> --paths <file>[,<file>...]

    BASE     <sha> <subject>
    TIP      <sha> <subject>   (<ref>)
    GATE     ANCESTOR
    FILE     <path>  IDENTICAL | DIFFERS (<base blob> -> <tip blob>)
    VERDICT  MEASURED ON THE RELEASE TREE
          or MEASURED ON A TREE THE BUILD DOES NOT CONTAIN

Exit code 0 only when the base is an ancestor AND every named file is identical at the tip. Quote the
whole block in the report, or at least the VERDICT line and the BASE line: a result without its base
commit is a result nobody can place.

Without --paths the gate answers only the ancestry question and says so, because a tree that is on
the release line can still have moved under a file. Nothing is fetched unless --fetch is passed.
"""
from __future__ import annotations

import argparse
import subprocess
import sys

DEFAULT_TIP = "origin/tmp-1.4.8-test"


def git(*args: str) -> tuple[int, str]:
    proc = subprocess.run(("git",) + args, capture_output=True, text=True)
    return proc.returncode, (proc.stdout or proc.stderr).strip()


def describe(rev: str) -> str:
    code, out = git("log", "-1", "--format=%h %s", rev)
    return out if code == 0 else f"{rev} (cannot describe: {out})"


def full(rev: str) -> str | None:
    code, out = git("rev-parse", "--verify", rev + "^{commit}")
    return out if code == 0 else None


def blob_at(rev: str, path: str) -> str:
    code, out = git("rev-parse", "--verify", f"{rev}:{path}")
    return out if code == 0 else ""


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--base", default="HEAD", help="the commit the measurement ran on (default HEAD)")
    parser.add_argument("--tip", default=DEFAULT_TIP, help=f"the release tip (default {DEFAULT_TIP})")
    parser.add_argument("--paths", default="", help="comma-separated files the result depends on")
    parser.add_argument("--fetch", action="store_true", help="fetch origin before answering (changes refs, never the worktree)")
    args = parser.parse_args(argv)

    if args.fetch:
        code, out = git("fetch", "origin", "--quiet")
        if code != 0:
            print(f"GATE     FETCH FAILED: {out}")
            return 2

    base = full(args.base)
    tip = full(args.tip)
    if base is None or tip is None:
        print(f"GATE     CANNOT RESOLVE {'base' if base is None else 'tip'} {args.base if base is None else args.tip}")
        return 2
    print(f"BASE     {describe(base)}")
    print(f"TIP      {describe(tip)}   ({args.tip})")

    code, _ = git("merge-base", "--is-ancestor", base, tip)
    ancestor = code == 0
    print(f"GATE     {'ANCESTOR' if ancestor else 'NOT-ANCESTOR'}")

    paths = [p.strip() for p in args.paths.split(",") if p.strip()]
    moved: list[str] = []
    for path in paths:
        a, b = blob_at(base, path), blob_at(tip, path)
        if a and a == b:
            print(f"FILE     {path}  IDENTICAL")
        else:
            print(f"FILE     {path}  DIFFERS ({(a or 'absent')[:8]} -> {(b or 'absent')[:8]})")
            moved.append(path)

    if ancestor and not moved:
        print("VERDICT  MEASURED ON THE RELEASE TREE")
        if not paths:
            print("         (no --paths given: ancestry only - a file can still have moved under it)")
        return 0

    print("VERDICT  MEASURED ON A TREE THE BUILD DOES NOT CONTAIN")
    if not ancestor:
        print("         The base is not on the release line at all.")
    for path in moved:
        print(f"         {path} has changed since the base: re-measure on the tip, or name the other tree.")
    print("         Do not put this result in a bundle until it is re-measured or labelled with its tree.")
    return 1


if __name__ == "__main__":
    sys.exit(main())
