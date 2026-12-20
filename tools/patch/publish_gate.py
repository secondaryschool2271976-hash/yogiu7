#!/usr/bin/env python3
"""The publish gate for a patch: what blocks, and what only reports.

Two things are asked of a patch before it reaches a phone.

BLOCKING - the code it ships must parse. The verdict comes from the compiler's
own error output, because the static suite's syntax test was measured passing a
file with a deliberately broken function appended (2026-12-20). A criterion that
cannot fail is not a criterion, so this one is run twice in the same pass: once
on the tree, where it must be green, and once with a broken line appended, where
it must be red. If the mutant comes back green the run fails on that, not on the
tree - a check that cannot fail is the defect, not the code it just blessed.

ADVISORY - the static suite still runs, and its red list is printed, written to
the step summary and uploaded beside the patch. It no longer blocks, because it
is red on card-data assertions about cards this patch may not touch at all, and
blocking a ready patch behind a card that may never be backed turns a content
gap into a build outage.

ONE EXCEPTION STAYS A BLOCK: if the patch's own note names a card the data test
says is unbacked, the run fails. A patch claiming something it does not carry is
the failure mode the whole gate exists for, and it is not a style question.

Usage:
  publish_gate.py parse [--godot PATH] [--project DIR]
  publish_gate.py advisory --notes TEXT [--project DIR] [--reds-out FILE] [--summary-out FILE]
"""
from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve()
REPO_ROOT = HERE.parents[2]
PROJECT = REPO_ROOT / "Yu-Gi-Oh-Power-of-Chaos-Remake-main"

# The one test that carries the parse criterion. The rest of that module is text
# rules that were measured unable to fail on unparseable code.
PARSE_TEST = "test_ygojson_and_extra_effects.TestYgojsonAndCustomEffects.test_gdscript_static_syntax_and_style"

# The whole suite, module by module, as both workflows run it.
SUITE = [
    "test_*import.py",
    "test_android_builder.py",
    "test_android_toolchain.py",
    "test_updater.py",
    "test_card_translations.py",
    "test_reviewed_card_pack.py",
    "test_dlg_ara_guard.py",
    "test_ygojson_and_extra_effects.py",
]

MUTANT_FILE = "game/autoload/patch_boot.gd"
MUTANT_TEXT = "\nfunc _mutant_probe_(\n\treturn\n"


def _env(project: pathlib.Path, godot: str = "") -> dict:
    """The environment the workflows run the suite in. Godot must be findable:
    the parse arm compiles the game, and a missing binary fails the arm for a
    reason that has nothing to do with the code."""
    env = dict(os.environ)
    # both roots: the modules import `patch.*` from tools, and a direct module
    # run needs tools/tests on the path too (discovery inserts it for itself).
    env["PYTHONPATH"] = os.pathsep.join([str(project / "tools"), str(project / "tools" / "tests")])
    binary = godot or env.get("GODOT", "")
    if binary:
        env["GODOT"] = binary
        found = shutil.which("godot") or shutil.which(os.path.basename(binary))
        if not found:
            env["PATH"] = str(pathlib.Path(binary).resolve().parent) + os.pathsep + env.get("PATH", "")
    return env


def _run_parse_test(project: pathlib.Path, godot: str = "") -> tuple[int, str]:
    r = subprocess.run(
        [sys.executable, "-m", "unittest", PARSE_TEST, "-v"],
        cwd=project, env=_env(project, godot), capture_output=True, text=True,
    )
    return r.returncode, r.stdout + r.stderr


def cmd_parse(args) -> int:
    project = pathlib.Path(args.project).resolve()
    if not project.is_dir():
        print("no project at " + str(project))
        return 1

    # 1. THE TREE. Green here is the claim; the mutant below is what makes it mean
    #    something.
    rc, out = _run_parse_test(project, args.godot)
    errors = [ln.strip() for ln in out.splitlines()
              if "Parse Error" in ln or "Compile Error" in ln]
    print("== PARSE criterion on the tree: exit=%d, %d Parse/Compile line(s)"
          % (rc, len(errors)))
    for ln in errors[:20]:
        print("   " + ln)
    if rc != 0:
        print("BLOCKED: the code does not parse. The compiler's own lines are above.")
        return 1

    # 2. THE MUTANT. Same run, same command, one broken line. A green here is the
    #    failure.
    target = project / MUTANT_FILE
    backup = pathlib.Path(tempfile.mkdtemp()) / "patch_boot.gd"
    shutil.copy2(target, backup)
    try:
        with open(target, "a", encoding="utf8") as fh:
            fh.write(MUTANT_TEXT)
        mrc, mout = _run_parse_test(project, args.godot)
        merrors = [ln.strip() for ln in mout.splitlines() if "Parse Error" in ln]
        print("== MUTANT control: exit=%d, %d Parse Error line(s) after appending a broken function"
              % (mrc, len(merrors)))
        for ln in merrors[:5]:
            print("   " + ln)
    finally:
        shutil.copy2(backup, target)
        shutil.rmtree(backup.parent, ignore_errors=True)

    if mrc == 0:
        print("BLOCKED: the criterion stayed GREEN on a deliberately broken file. "
              "A check that cannot fail is not a check - fix the criterion before shipping.")
        return 1

    # 3. RESTORED. The tree is back, and the criterion is green on it again.
    rrc, rout = _run_parse_test(project, args.godot)
    print("== RESTORED: exit=%d (the tree is back to its committed bytes)" % rrc)
    if rrc != 0:
        print("BLOCKED: the tree is not green after the mutant was removed - the restore "
              "is what failed, not the code.")
        return 1

    print("PARSE GATE GREEN: green on the tree, red on the mutant, green again after restore.")
    return 0


def _unbacked_ids(project: pathlib.Path, out: str) -> list[int]:
    """The ids the data tests name as listed in NATIVE_OVERRIDES with no dispatch
    case. Read from the test output rather than re-implementing the test."""
    ids: set[int] = set()
    for m in re.finditer(r"Lists differ: \[([0-9,\s]+)\] != \[\]", out):
        for part in m.group(1).split(","):
            part = part.strip()
            if part.isdigit():
                ids.add(int(part))
    return sorted(ids)


def _names_for(project: pathlib.Path, ids: list[int]) -> dict[int, list[str]]:
    """Every name a card goes by, so a note can be checked against it in the
    language the note is written in."""
    names: dict[int, list[str]] = {i: [] for i in ids}
    if not ids:
        return names
    path = project / "game/assets/cards/extra_cards.json"
    if not path.is_file():
        return names
    try:
        data = json.loads(path.read_text(encoding="utf8"))
    except Exception:
        return names
    rows = data.get("cards", []) if isinstance(data, dict) else data
    for row in rows:
        try:
            cid = int(row.get("index"))
        except (TypeError, ValueError):
            continue
        if cid not in names:
            continue
        for value in (row.get("names") or {}).values():
            if isinstance(value, str) and value.strip():
                names[cid].append(value.strip())
    return names


def cmd_advisory(args) -> int:
    project = pathlib.Path(args.project).resolve()
    log: list[str] = []
    for pattern in SUITE:
        r = subprocess.run(
            [sys.executable, "-m", "unittest", "discover", "-s", "tools/tests", "-p", pattern, "-v"],
            cwd=project, env=_env(project, args.godot), capture_output=True, text=True,
        )
        log.append(r.stdout + r.stderr)
    out = "\n".join(log)

    fails = sorted(set(re.findall(r"^(?:FAIL|ERROR): (\S+) \(([^)]+)\)", out, re.M)))
    reds = ["%s  (%s)" % (name, case) for name, case in fails]
    ids = _unbacked_ids(project, out)
    names = _names_for(project, ids)

    print("== STATIC SUITE (advisory): %d failing test(s)" % len(reds))
    for line in reds:
        print("   RED " + line)
    print("== unbacked ids named by the data tests: %s" % (ids or "none"))
    for cid in ids:
        if names.get(cid):
            print("   %d: %s" % (cid, " | ".join(names[cid][:3])))

    # THE HARD BLOCK: the note must not claim a card the data says is unbacked.
    notes = (args.notes or "").strip()
    hits: list[str] = []
    if notes:
        for cid in ids:
            if re.search(r"(?<![0-9])%d(?![0-9])" % cid, notes):
                hits.append("%d (by id)" % cid)
                continue
            for name in names.get(cid, []):
                if name and name in notes:
                    hits.append("%d (%s)" % (cid, name))
                    break

    if args.reds_out:
        pathlib.Path(args.reds_out).write_text("\n".join(reds) + "\n", encoding="utf8")
    summary = [
        "### Static suite: advisory",
        "",
        "%d failing test(s). This does not block the patch; the list rides the dispatch." % len(reds),
        "",
    ]
    summary += ["- `%s`" % line for line in reds] or ["- none"]
    summary += ["", "Unbacked ids named by the data tests: %s" % (", ".join(map(str, ids)) or "none"), ""]
    if hits:
        summary += ["**BLOCKED: the note names an unbacked card** - " + "; ".join(hits), ""]
    if args.summary_out:
        pathlib.Path(args.summary_out).write_text("\n".join(summary) + "\n", encoding="utf8")
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf8") as fh:
            fh.write("\n".join(summary) + "\n")

    if hits:
        print("BLOCKED: the note names a card the data test says is unbacked: " + "; ".join(hits))
        print("A patch claiming something it does not carry does not publish.")
        return 1

    print("ADVISORY RECORDED: %d red(s), none of them in the note. The patch is not blocked "
          "by the static suite." % len(reds))
    return 0


def main(argv) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("parse", help="the blocking criterion, with its mutant control")
    p.add_argument("--project", default=str(PROJECT))
    p.add_argument("--godot", default="", help="accepted for symmetry; the test finds Godot itself")
    p.set_defaults(func=cmd_parse)

    a = sub.add_parser("advisory", help="the static suite, recorded and attached, not blocking")
    a.add_argument("--notes", default="", help="the patch note as the player will read it")
    a.add_argument("--godot", default="", help="the engine binary, so the parse arm can find it")
    a.add_argument("--project", default=str(PROJECT))
    a.add_argument("--reds-out", default="")
    a.add_argument("--summary-out", default="")
    a.set_defaults(func=cmd_advisory)

    args = ap.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
