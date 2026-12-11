#!/usr/bin/env python3
"""Refuse a tree whose Android launcher prints an engine ERROR while it is built.

The APK build runs `game/tests/android_engine_bundle_test.gd`, and
`tools/android/build_apk.py` (line 113) treats any log line containing "ERROR:" or
"SCRIPT ERROR" as a build failure. On 2026-12-08 that is exactly how the 465
release died: `release_footer.gd band_height()` asked the viewport for its width
before the footer had entered the tree, and the engine printed
`ERROR: Condition "!is_inside_tree()" is true`. No local gate instantiated the
Android launcher, so CI was the first thing to see it.

This gate runs the same instantiation locally, through
`game/tests/android_launcher_boot_probe.gd`, and applies the same rule the build
applies: a single ERROR line is a red gate, whatever the probe's own exit code.

    python game/tools/android_launcher_gate.py --godot /path/to/godot
    python game/tools/android_launcher_gate.py --godot ... --project game --keep-log /tmp/x.log

Exit 0 only when the probe instantiates the launcher, the footer and the controls,
and the log carries no "ERROR:" and no "SCRIPT ERROR" line.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

PROBE = "res://tests/android_launcher_boot_probe.gd"
BAD_MARKERS = ("ERROR:", "SCRIPT ERROR")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, help="path to the Godot 4 executable")
    parser.add_argument("--project", default="game", help="project directory (default: game)")
    parser.add_argument("--timeout", type=float, default=180.0)
    parser.add_argument("--keep-log", default=None, help="write the probe output here")
    args = parser.parse_args(argv)

    project = Path(args.project).resolve()
    if not (project / "project.godot").is_file():
        print(f"ANDROID LAUNCHER GATE: FAIL project not found at {project}")
        return 2
    if not (project / "tests" / "android_launcher_boot_probe.gd").is_file():
        print("ANDROID LAUNCHER GATE: FAIL probe missing at game/tests/android_launcher_boot_probe.gd")
        return 2

    command = [args.godot, "--headless", "--path", str(project), "--script", PROBE]
    try:
        result = subprocess.run(command, cwd=project, capture_output=True, text=True, timeout=args.timeout)
        output = (result.stdout or "") + (result.stderr or "")
        code = result.returncode
    except subprocess.TimeoutExpired as expired:
        output = ((expired.stdout or b"").decode("utf8", "replace") if isinstance(expired.stdout, bytes) else (expired.stdout or ""))
        code = 124

    if args.keep_log:
        Path(args.keep_log).write_text(output, encoding="utf-8")

    bad = [line.strip() for line in output.splitlines() if any(marker in line for marker in BAD_MARKERS)]
    probe_lines = [line.strip() for line in output.splitlines() if line.startswith("PROBE ")]

    for line in probe_lines:
        print("  " + line)
    if bad:
        print(f"ANDROID LAUNCHER GATE: FAIL errors={len(bad)} rc={code} (the APK build refuses this log)")
        for line in bad[:12]:
            print("  " + line)
        return 1
    if code != 0:
        print(f"ANDROID LAUNCHER GATE: FAIL probe exited rc={code} with no ERROR line")
        for line in output.splitlines()[-12:]:
            print("  " + line.strip())
        return 1
    print(f"ANDROID LAUNCHER GATE: PASS errors=0 rc=0 probes={len(probe_lines)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
