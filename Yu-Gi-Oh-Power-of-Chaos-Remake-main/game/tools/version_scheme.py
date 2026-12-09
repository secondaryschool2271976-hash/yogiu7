#!/usr/bin/env python3
"""Version label for the builds: a pure function of tools/build_counter.txt.

The label never comes from GITHUB_RUN_NUMBER. The run counter is shared by every
workflow in the repo, which is how a release once got a number that belonged to a
different workflow's run. The counter in this tree is the only source.

The scheme (given by the user on 2026-12-08):
  - the sequence starts at 1.3.5;
  - each build increments the last component;
  - a component runs 1..10, then resets to 1 and the component to its left
    increments: 1.3.9 -> 1.3.10 -> 1.4.1, 1.4.10 -> 1.5.1, 1.10.10 -> 2.1.1;
  - the leading component has no limit: 10.10.10 -> 11.1.1 (the user restated
    this on 2026-12-09: x grows without a limit, y and z run 1..10);
  - there are no zeros anywhere.

Bumping the counter is a release-commit edit: the tree that gets tagged carries
the counter value that decodes to the version being released. Nothing writes
this file during a build, so a second workflow cannot invent a different number.

The counter table below is the whole thing a human needs to bump it by hand; it
is asserted by --selftest, which CI runs before every build.

    counter  version
    1        1.3.5      (anchor)
    2        1.3.6
    5        1.3.9
    6        1.3.10     last component rolls over
    7        1.4.1
    16       1.4.10
    17       1.5.1
    67       1.10.1
    76       1.10.10    left component rolls over
    77       2.1.1
    177      3.1.1
    877      10.1.1     leading component reaches 10
    976      10.10.10
    977      11.1.1     the leading component keeps growing

Usage:
    python game/tools/version_scheme.py --version          # 1.3.5-custom-android
    python game/tools/version_scheme.py --tag              # v1.3.5
    python game/tools/version_scheme.py --selftest         # table check, exit 1 on drift
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

ANCHOR_COUNTER = 1
ANCHOR_VERSION = (1, 3, 5)
SUFFIX = "\u0282\u0126\u03b1dow-android"
COUNTER_FILE = Path(__file__).resolve().parent / "build_counter.txt"


def increment(parts: tuple[int, ...]) -> tuple[int, ...]:
    """One build forward: z +1; at 10 it resets to 1 and y +1; at 10 y resets to 1 and x +1.

    Only the leading component (x) has no limit: 1.3.9 -> 1.3.10 -> 1.4.1,
    1.10.10 -> 2.1.1, 10.10.10 -> 11.1.1. It is never 1.3.11.
    """
    out = list(parts)
    i = len(out) - 1
    while i > 0:
        if out[i] < 10:
            out[i] += 1
            return tuple(out)
        out[i] = 1
        i -= 1
    out[0] += 1
    return tuple(out)


def decode(counter: int) -> tuple[int, ...]:
    if counter < ANCHOR_COUNTER:
        raise ValueError(f"counter {counter} is below the anchor {ANCHOR_COUNTER}")
    parts = ANCHOR_VERSION
    for _ in range(counter - ANCHOR_COUNTER):
        parts = increment(parts)
    return parts


def read_counter(path: Path = COUNTER_FILE) -> int:
    text = path.read_text(encoding="utf-8").strip()
    if not text.isdigit():
        raise ValueError(f"{path}: expected a whole number, found {text!r}")
    return int(text)


def version_name(counter: int) -> str:
    return ".".join(str(n) for n in decode(counter)) + "-" + SUFFIX


def tag_name(counter: int) -> str:
    return "v" + ".".join(str(n) for n in decode(counter))


def numeric_name(counter: int) -> str:
    """x.y.z with no suffix: ASCII only, the part a file name or an Android versionName can carry."""
    return ".".join(str(n) for n in decode(counter))


def apk_name(counter: int) -> str:
    """File name of the versioned APK the builder writes (the public asset stays PowerOfChaos-Android.apk)."""
    return f"PowerOfChaos-v{numeric_name(counter)}.apk"


GAME = Path(__file__).resolve().parent.parent
# Every file that carries a copy of the version, and the exact line that holds it. The copies are
# generated from the counter by --write and checked by --check (and by --selftest, which CI runs):
# nobody types a version into these files, and a tree whose copy disagrees with the counter fails.
SYNC_TARGETS = (
    (GAME / "project.godot", r'(?m)^config/version="[^"]*"$', lambda c: f'config/version="{version_name(c)}"'),
    (GAME / "export_presets.cfg", r'(?m)^version/name="[^"]*"$', lambda c: f'version/name="{numeric_name(c)}"'),
)


def sync(counter: int, write: bool) -> list[str]:
    """Lines that differ from what the counter says; with write=True the files are rewritten."""
    import re

    drift = []
    for path, pattern, make in SYNC_TARGETS:
        text = path.read_bytes().decode("utf-8")
        want = make(counter)
        found = re.findall(pattern, text)
        if not found:
            drift.append(f"{path.name}: no version line found")
            continue
        if any(line != want for line in found):
            drift.append(f"{path.name}: {sorted(set(found))} != {want}")
            if write:
                path.write_bytes(re.sub(pattern, lambda _m: want, text).encode("utf-8"))
    return drift


TABLE = [
    (1, (1, 3, 5)),
    (2, (1, 3, 6)),
    (5, (1, 3, 9)),
    (6, (1, 3, 10)),
    (7, (1, 4, 1)),
    (16, (1, 4, 10)),
    (17, (1, 5, 1)),
    (67, (1, 10, 1)),
    (76, (1, 10, 10)),
    (77, (2, 1, 1)),
    (177, (3, 1, 1)),
    (877, (10, 1, 1)),
    (976, (10, 10, 10)),
    (977, (11, 1, 1)),
    (1077, (12, 1, 1)),
]


def selftest() -> int:
    bad = 0
    for counter, expected in TABLE:
        got = decode(counter)
        ok = got == expected
        if not ok:
            bad += 1
        print(f"{'ok  ' if ok else 'FAIL'} counter={counter:<4} expected={'.'.join(map(str, expected)):<10} got={'.'.join(map(str, got))}")
    # no zeros anywhere, and strictly increasing labels over the first 2000 counters
    previous: tuple[int, ...] = ()
    for counter in range(ANCHOR_COUNTER, 2001):
        parts = decode(counter)
        if parts[0] < 1 or any(n < 1 or n > 10 for n in parts[1:]):
            print(f"FAIL counter={counter} component out of range (x >= 1 unbounded, y and z in 1..10): {parts}")
            bad += 1
            break
        key = (len(parts),) + parts
        if previous and key <= previous:
            print(f"FAIL counter={counter} does not advance: {previous} -> {key}")
            bad += 1
            break
        previous = key
    try:
        counter = read_counter()
    except Exception as error:  # noqa: BLE001 - reported, not swallowed
        print(f"FAIL counter file: {error}")
        return 1
    print(f"counter file {COUNTER_FILE} = {counter} -> {version_name(counter)} (tag {tag_name(counter)})")
    for line in sync(counter, write=False):
        print(f"FAIL version copy drifts from the counter: {line} (run version_scheme.py --write)")
        bad += 1
    print("SELFTEST", "OK" if bad == 0 else f"FAILED ({bad})")
    return 0 if bad == 0 else 1


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", action="store_true", help="print the version name for the counter in the tree")
    parser.add_argument("--tag", action="store_true", help="print the tag for the counter in the tree")
    parser.add_argument("--selftest", action="store_true", help="check the counter table and the counter file")
    parser.add_argument("--numeric", action="store_true", help="print x.y.z without the suffix")
    parser.add_argument("--apk-name", action="store_true", help="print the versioned APK file name")
    parser.add_argument("--check", action="store_true", help="exit 1 if project.godot or the export preset disagree with the counter")
    parser.add_argument("--write", action="store_true", help="rewrite those copies from the counter")
    parser.add_argument("--counter", type=int, default=None, help="decode this counter instead of the file")
    args = parser.parse_args(argv)

    if args.selftest:
        return selftest()
    counter = args.counter if args.counter is not None else read_counter()
    if args.check or args.write:
        drift = sync(counter, write=args.write)
        for line in drift:
            print(("rewrote " if args.write else "DRIFT ") + line)
        return 0 if args.write or not drift else 1
    if args.version or args.tag or args.numeric or args.apk_name:
        print(version_name(counter) if args.version else tag_name(counter) if args.tag
              else numeric_name(counter) if args.numeric else apk_name(counter))
        return 0
    parser.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main())
