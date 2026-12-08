#!/usr/bin/env python3
"""Pre-cut scene gate: every shipped .tscn must load and instantiate.

Runs game/tests/scene_load_gate.tscn in the same shape as the duel corpus
(xvfb-run, opengl3), filters the two log lines that are expected noise, and fails
on any SCENE_GATE FAIL line, a missing TOTAL line, or a non-zero engine exit.

    python3 tools/scene_load_gate.py --root .
    python3 tools/scene_load_gate.py --root . --headless   # faster, no display
"""
from __future__ import annotations

import argparse
import os
import pathlib
import re
import shutil
import subprocess
import sys

# Expected noise in this project, not gate failures.
NOISE = (
    re.compile(r'Condition "status < 0" is true'),   # ALSA with no sound card
    re.compile(r'Failed to load cached shader'),     # first run, shader cache cold
)


def _engine_path(requested: str) -> str:
    """Resolve the engine binary, or stop without printing a verdict.

    A gate that cannot find its engine has not run: it must say so and exit 2, never
    report RED, or people learn to ignore the gate.
    """
    if os.sep in requested or (os.altsep and os.altsep in requested):
        if os.path.isfile(requested) and os.access(requested, os.X_OK):
            return requested
        print(f"no Godot binary at {requested}; gate NOT RUN (pass --godot or set GODOT)", file=sys.stderr)
        raise SystemExit(2)
    found = shutil.which(requested)
    if not found:
        print(f"no Godot binary named {requested!r} on PATH; gate NOT RUN (pass --godot or set GODOT)",
              file=sys.stderr)
        raise SystemExit(2)
    return found

def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".", help="repo root (the folder holding game/)")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"), help="Godot 4 binary")
    ap.add_argument("--timeout", type=int, default=300)
    ap.add_argument("--headless", action="store_true", help="no display server instead of xvfb")
    args = ap.parse_args()

    godot = _engine_path(args.godot)
    game = pathlib.Path(args.root).resolve() / "game"
    if not (game / "project.godot").is_file():
        print(f"no project.godot under {game}", file=sys.stderr)
        return 2

    cmd = [godot, "--path", str(game)]
    if args.headless:
        cmd.append("--headless")
    else:
        cmd += ["--rendering-driver", "opengl3"]
        if shutil.which("xvfb-run"):
            cmd = ["xvfb-run", "-a"] + cmd
        else:
            print("xvfb-run not found; pass --headless", file=sys.stderr)
            return 2
    cmd.append("res://tests/scene_load_gate.tscn")

    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=args.timeout)
    except subprocess.TimeoutExpired:
        print(f"scene gate TIMEOUT after {args.timeout}s (counted as NOT RUN)", file=sys.stderr)
        return 2

    out = (proc.stdout or "") + (proc.stderr or "")
    kept = [line for line in out.splitlines() if not any(p.search(line) for p in NOISE)]
    results = [line for line in kept if line.startswith("SCENE_GATE ")]
    fails = [line for line in results if line.startswith("SCENE_GATE FAIL")]
    totals = [line for line in results if line.startswith("SCENE_GATE TOTAL")]

    for line in results:
        print(line)
    unexpected = [
        line for line in kept
        if not line.startswith("SCENE_GATE ")
        and "Godot Engine v" not in line
        and line.strip() != ""
    ]
    if unexpected:
        print("--- other engine output (filtered noise already removed) ---")
        for line in unexpected[:40]:
            print(line)

    if not totals:
        print("no SCENE_GATE TOTAL line: the gate did not run to the end", file=sys.stderr)
        return 1
    if fails or proc.returncode != 0:
        print(f"SCENE GATE RED: {len(fails)} scene(s) failed, engine exit {proc.returncode}", file=sys.stderr)
        return 1
    print(f"SCENE GATE GREEN: {totals[-1].split('TOTAL ')[-1]}, engine exit 0")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
