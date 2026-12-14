#!/usr/bin/env python3
"""Run the duel corpus pre-flight walk and report a number that is about the TREE.

The walk itself reads res://, so it counts whatever is sitting in the worktree. A
landing worktree that still holds a lane's untracked zz_* probes therefore reports
a bigger corpus than the repo has, and that number has been quoted as the repo's
three times (2026-12-14: 1,664 files / 6,205 cells reported, 1,632 / 6,124 real,
the difference being 39 untracked probes).

So this wrapper refuses to hand over a headline that contains untracked fixtures,
and says how many there are and which. --allow-untracked runs anyway and marks the
headline WORKTREE so a reader cannot mistake it for the tree's number.

    python3 tools/corpus_walk.py --godot /path/to/godot
    python3 tools/corpus_walk.py --godot ... --data /path/to/data --allow-untracked

Exit: 0 the walk ran and its headline is about the tree; 2 refused to quote a
headline (untracked fixtures present, or the harness dir is not a git checkout);
1 the walk itself failed or reported rejects.
"""
from __future__ import annotations

import argparse
import pathlib
import re
import subprocess
import sys

HARNESS = "game/tests/duel_harness"
WALK_LINE = re.compile(r"^== PRE-FLIGHT WALK complete files=(\d+) cells=(\d+) rejects=(\d+)", re.M)
VERDICT_LINE = re.compile(r"^== PRE-FLIGHT VERDICT.*?files=(\d+) \(validated\) cells=(\d+) skipped_files=(\d+).*?record=(\d+)", re.M)


def _git(repo: pathlib.Path, *args: str) -> str | None:
    try:
        out = subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        return None
    if out.returncode != 0:
        return None
    return out.stdout


def fixture_state(repo: pathlib.Path) -> tuple[int, list[str]] | None:
    """(number of on-disk fixtures that git does not track, their names).

    None when the repo is not a git checkout, so the caller can refuse rather than
    guess - an instrument that cannot tell a tree from a worktree must not report.
    """
    tracked = _git(repo, "ls-files", "--", HARNESS)
    if tracked is None:
        return None
    tracked_json = {line for line in tracked.splitlines() if line.endswith(".json")}
    on_disk = {str(p.relative_to(repo)) for p in (repo / HARNESS).glob("*.json")}
    untracked = sorted(on_disk - tracked_json)
    return len(untracked), untracked


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--godot", required=True, help="Godot 4.7.2 binary")
    ap.add_argument("--root", default=".", help="repo root (holds game/)")
    ap.add_argument("--data", default="", help="--data value passed to the harness")
    ap.add_argument("--game", default="yugi")
    ap.add_argument("--allow-untracked", action="store_true", help="run anyway; the headline is marked WORKTREE")
    ap.add_argument("--timeout", type=int, default=600)
    args = ap.parse_args(argv)

    repo = pathlib.Path(args.root).resolve()
    state = fixture_state(repo)
    if state is None:
        print("CORPUS WALK REFUSED: %s is not a git checkout, so this instrument cannot tell the tree "
              "from a worktree. Run it inside the repo." % repo, file=sys.stderr)
        return 2
    untracked_count, untracked = state
    if untracked_count:
        print("CORPUS WALK REFUSED: %d untracked fixture(s) under %s. The walk reads res://, so it would "
              "count these as if they were the repo's:" % (untracked_count, HARNESS), file=sys.stderr)
        for name in untracked:
            print("  %s" % name, file=sys.stderr)
        if not args.allow_untracked:
            print("Move them out of the tree, or pass --allow-untracked to get a WORKTREE number instead of "
                  "the tree's.", file=sys.stderr)
            return 2

    cmd = [
        "xvfb-run", "-a", "-s", "-screen 0 800x600x24", args.godot,
        "--path", str(repo / "game"), "--audio-driver", "Dummy",
        "res://tests/duel_harness/duel_harness.tscn", "--",
    ]
    if args.data:
        cmd.append("--data=%s" % args.data)
    cmd += ["--game=%s" % args.game, "--preflight=res://tests/duel_harness"]

    try:
        run = subprocess.run(cmd, capture_output=True, text=True, timeout=args.timeout)
    except subprocess.TimeoutExpired:
        print("CORPUS WALK NOT RUN: the walk hit --timeout=%d. A capped run is not a result." % args.timeout,
              file=sys.stderr)
        return 1
    log = run.stdout + run.stderr
    walk = WALK_LINE.search(log)
    verdict = VERDICT_LINE.search(log)
    if not walk:
        print("CORPUS WALK NOT RUN: no 'PRE-FLIGHT WALK complete' line in the log (rc=%d). The walk stopped "
              "before its end, so it produced no number." % run.returncode, file=sys.stderr)
        return 1
    files, cells, rejects = (int(x) for x in walk.groups())
    scope = "TREE"
    if untracked_count:
        scope = "WORKTREE (%d untracked fixture(s) included, NOT the repo's number)" % untracked_count
    print("CORPUS WALK %s files=%d cells=%d rejects=%d rc=%d" % (scope, files, cells, rejects, run.returncode))
    if verdict:
        f, c, skipped, record = (int(x) for x in verdict.groups())
        print("CORPUS WALK %s record=%d skipped_files=%d (validated files=%d cells=%d)" % (scope, record, skipped, f, c))
    if rejects:
        print("CORPUS WALK FAILED: rejects=%d. A rejected cell never ran, so this is not a pass." % rejects,
              file=sys.stderr)
        return 1
    return 0 if run.returncode == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
