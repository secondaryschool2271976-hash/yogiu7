#!/usr/bin/env python3
"""Version-source check: label, dialog and stamp must be one string.

Writes game/build_version.txt with a sentinel (the same file and shape the CI writes),
runs game/tests/version_source_cell.tscn, and removes the file again. Fails when
BuildInfo.text() and UpdateFeed.current_version disagree, or when either is not the stamp.

    python3 tools/version_source_check.py --root . --godot <godot>
"""
from __future__ import annotations

import argparse
import os
import pathlib
import shutil
import subprocess
import sys

SENTINEL = "9.9.424242-custom-android"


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
    ap.add_argument("--root", default=".")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--timeout", type=int, default=180)
    args = ap.parse_args()

    godot = _engine_path(args.godot)
    game = pathlib.Path(args.root).resolve() / "game"
    stamp = game / "build_version.txt"
    if not (game / "project.godot").is_file():
        print(f"no project.godot under {game}", file=sys.stderr)
        return 2
    if stamp.exists():
        print(f"{stamp} already exists; refusing to overwrite a real stamp", file=sys.stderr)
        return 2

    cmd = [godot, "--path", str(game), "--rendering-driver", "opengl3"]
    if shutil.which("xvfb-run"):
        cmd = ["xvfb-run", "-a"] + cmd
    cmd += ["res://tests/version_source_cell.tscn", "--", f"--expect={SENTINEL}"]

    stamp.write_text(SENTINEL, encoding="utf8")
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=args.timeout)
    except subprocess.TimeoutExpired:
        print(f"version source check TIMEOUT after {args.timeout}s (NOT RUN)", file=sys.stderr)
        return 2
    finally:
        stamp.unlink(missing_ok=True)

    out = (proc.stdout or "") + (proc.stderr or "")
    lines = [line for line in out.splitlines() if line.startswith("VERSION_SOURCE")]
    for line in lines:
        print(line)
    if not any(line.startswith("VERSION_SOURCE OK") for line in lines):
        print("VERSION SOURCE RED: label, dialog and stamp are not one string", file=sys.stderr)
        return 1
    print("VERSION SOURCE GREEN: label, dialog and stamp are the same string")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
