#!/usr/bin/env python3
"""BOOTDUELREACH: a ratchet on how much of the duel engine boot compiles.

WHY THIS EXISTS, in two facts measured on 2026-12-14 (tree affd3de, Godot 4.7.2 md5 41cc7569):

1. Six cuts, four zeroes. deck_editor.gd:4 (`const NORMAL_DUEL := preload(normal_duel.gd)`) is worth
   8.5 MB and 48 resources of the 471.5 MB boot; stubbing core/duel_resume.gd is worth 187 MB at real
   boot. Making every DuelResume call site lazy, the cursor widget's DuelGeometry reference lazy, the
   mailbox's DuelMem typing lazy and lan.gd's PublicViewFeed typing lazy were each worth ZERO. The two
   that moved took only their own share and the rest still loaded.

2. The cascade MOVES. With all twenty DuelResume call sites made lazy - online_service 2, game 9,
   cloud_sync 8, launcher 1, launcher_android 1 - real boot read 471.7 MB / 243 resources, identical
   to the baseline, and the trace showed why: online_service.gd then initialized at 28 resources with
   no cascade behind it, and duel_mem.gd initialized at 80 instead. The engine was pulled by a
   launcher screen that had been behind it in the order all along.

RED ON MAIN, WITH ITS REASON WRITTEN DOWN (2026-12-14). This gate fails on main since 78cd8414, the
staples landing, and it is an ADDITION, not a dead route:

    BOOTDUELREACH FAIL new=1 reachable=96 baseline=95 latent=148
    NEW res://duel/core/custom_effects_staples.gd via res://duel/core/custom_card_effects.gd:20

custom_card_effects.gd routes to CustomEffectsStaples at 14 sites across 3 files (custom_card_effects.gd
10, duel_port_h.gd, joey_port_y.gd), so the module genuinely compiles at boot and the cost is real. The
line this gate names is only the FIRST of the fourteen: making :20 lazy alone would leave thirteen static
references pulling the same file and the gate would name the next one. The fix is ONE lazy accessor used
at all fourteen sites, in one commit, proven by this gate passing with the baseline UNCHANGED at 95 and
the staples cells (3970/3972/3973/3975/3976/3977, the hand-trap pair) still green - a lazy reference that
stops the boot compile and also stops the effects is worse than the red.

The baseline is NOT widened to match: the number moving up is the thing this gate exists to catch.

So cutting one edge does not fix this and cannot be verified by cutting one edge. What can be verified
is that the set does not GROW. This gate commits today's reachable set as a baseline and fails on any
addition, printing the new path with the file and line that reaches it, so the next lane sees a line
rather than a total.

WHAT IS COUNTED. The compile-time closure from the roots (the fifteen autoloads and the main scene):
`const X := preload(...)`, `preload(...)` anywhere, `extends "res://..."`, `extends SomeClass`, and any
class_name referenced in code. Those are the edges that compile a script whether or not the code that
mentions it ever runs.

WHAT IS NOT COUNTED, and is reported as `latent=`: a literal `load("res://...")` inside a function. It
fires only when that function is called, so it is not boot cost - but it is where a cut usually goes
(a preload turned into a lazy load), which is why the number is printed next to the verdict.

USAGE
  python3 tools/boot_duel_reach.py                 # gate against the committed baseline
  python3 tools/boot_duel_reach.py --update        # rewrite the baseline after a real cut
  python3 tools/boot_duel_reach.py --list          # print the whole reachable set
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from collections import deque

GATED_PREFIXES = ("res://duel/", "res://scenes/duel/")

CLASS_NAME_RE = re.compile(r"^class_name\s+([A-Za-z_][A-Za-z0-9_]*)", re.MULTILINE)
EXTENDS_PATH_RE = re.compile(r'^extends\s+"res://([^"]+)"', re.MULTILINE)
EXTENDS_CLASS_RE = re.compile(r"^extends\s+([A-Za-z_][A-Za-z0-9_]*)", re.MULTILINE)
PRELOAD_RE = re.compile(r'preload\(\s*"res://([^"]+)"')
LOAD_RE = re.compile(r'(?<![_\w])load\(\s*"res://([^"]+)"')
IDENT_RE = re.compile(r"\b([A-Z][A-Za-z0-9_]*)\b")
TSCN_SCRIPT_RE = re.compile(r'\[ext_resource[^\]]*type="Script"[^\]]*path="res://([^"]+)"')
AUTOLOAD_RE = re.compile(r'^([A-Za-z_][A-Za-z0-9_]*)="\*?(res://[^"]+)"', re.MULTILINE)
MAIN_SCENE_RE = re.compile(r'^run/main_scene="(res://[^"]+)"', re.MULTILINE)


def strip_code(line: str) -> str:
    """Drop the comment and the contents of string literals, so a path or a word inside a string is
    never mistaken for an identifier reference."""
    line = line.split("#", 1)[0]
    return re.sub(r'"[^"]*"', '""', line)


def read(path: str) -> str:
    with open(path, "r", encoding="utf-8", errors="replace") as handle:
        return handle.read()


class Graph:
    def __init__(self, project: str) -> None:
        self.project = os.path.abspath(project)
        self.class_names: dict[str, str] = {}
        self.files: dict[str, str] = {}
        self._index()
        self.roots = self._roots()

    # -- indexing -------------------------------------------------------------------------------
    def _index(self) -> None:
        for base, dirs, names in os.walk(self.project):
            dirs[:] = [d for d in dirs if not d.startswith(".")]
            for name in names:
                if not name.endswith(".gd"):
                    continue
                full = os.path.join(base, name)
                rel = "res://" + os.path.relpath(full, self.project).replace(os.sep, "/")
                self.files[rel] = full
        for rel, full in self.files.items():
            match = CLASS_NAME_RE.search(read(full))
            if match:
                self.class_names[match.group(1)] = rel

    def _roots(self) -> list[str]:
        config = read(os.path.join(self.project, "project.godot"))
        roots = [path for _, path in AUTOLOAD_RE.findall(config) if path.endswith(".gd")]
        scene = MAIN_SCENE_RE.search(config)
        if scene:
            roots.extend(self._scene_scripts(scene.group(1)))
        return roots

    def _scene_scripts(self, scene_path: str) -> list[str]:
        full = os.path.join(self.project, scene_path[len("res://"):])
        if not os.path.exists(full):
            return []
        return ["res://" + hit for hit in TSCN_SCRIPT_RE.findall(read(full))]

    # -- edges ----------------------------------------------------------------------------------
    def edges(self, rel: str) -> list[tuple[str, str, int]]:
        """Every outbound edge of one script: (kind, target, line). kind is 'compile' or 'latent'."""
        full = self.files.get(rel)
        if full is None:
            return []
        found: list[tuple[str, str, int]] = []
        for number, raw in enumerate(read(full).split("\n"), 1):
            for hit in PRELOAD_RE.findall(raw):
                found.append(("compile", "res://" + hit, number))
            for hit in LOAD_RE.findall(raw):
                found.append(("latent", "res://" + hit, number))
            if number <= 40:
                hit = EXTENDS_PATH_RE.search(raw)
                if hit:
                    found.append(("compile", "res://" + hit.group(1), number))
                hit = EXTENDS_CLASS_RE.search(raw)
                if hit and hit.group(1) in self.class_names:
                    found.append(("compile", self.class_names[hit.group(1)], number))
            for ident in set(IDENT_RE.findall(strip_code(raw))):
                target = self.class_names.get(ident)
                if target and target != rel:
                    found.append(("compile", target, number))
        return found

    # -- closure --------------------------------------------------------------------------------
    def closure(self, kinds: tuple[str, ...]) -> dict[str, tuple[str, int]]:
        """Map of reachable script -> (parent script, line) for the shortest compile path."""
        seen: dict[str, tuple[str, int]] = {}
        queue: deque[tuple[str, str, int]] = deque((root, "", 0) for root in self.roots)
        while queue:
            node, parent, line = queue.popleft()
            if node in seen or node not in self.files:
                continue
            seen[node] = (parent, line)
            for kind, target, number in self.edges(node):
                if kind in kinds and target not in seen:
                    queue.append((target, node, number))
        return seen


def load_baseline(path: str) -> set[str] | None:
    """None means the file is missing (VOID); an empty set is a legitimate baseline for a clean tree."""
    if not os.path.exists(path):
        return None
    paths = set()
    for raw in read(path).split("\n"):
        line = raw.strip()
        if line and not line.startswith("#"):
            paths.add(line)
    return paths


def write_baseline(path: str, reachable: list[str]) -> None:
    header = [
        "# BOOTDUELREACH baseline: the scripts under res://duel/ and res://scenes/duel/ that boot",
        "# compiles today. The gate fails when this set GROWS; --update rewrites it after a real cut.",
        "#",
        "# WHY THE BASELINE IS NOT EMPTY, and why cutting one edge does not fix it (measured 2026-12-14,",
        "# tree affd3de, Godot 4.7.2 md5 41cc7569):",
        "#",
        "#   six cuts, four zeroes. deck_editor.gd:4 const preload(normal_duel.gd) = 8.5 MB / 48",
        "#   resources of 471.5 MB. duel_resume.gd stubbed = 187 MB at real boot. The cursor widget's",
        "#   DuelGeometry reference, the mailbox's DuelMem typing, lan.gd's PublicViewFeed typing and",
        "#   all twenty DuelResume call sites were each ZERO.",
        "#",
        "#   and the cascade MOVES. With all twenty DuelResume sites lazy - online_service 2, game 9,",
        "#   cloud_sync 8, launcher 1, launcher_android 1 - real boot read 471.7 MB / 243 resources,",
        "#   identical to baseline: online_service then initialized at 28 resources with no cascade",
        "#   behind it and duel_mem initialized at 80 instead, pulled by a launcher screen that had been",
        "#   behind it in the order all along. A cut is only a fix when this set SHRINKS.",
        "#",
        "# Read a failing line as: this file:line compiles a duel script at boot that nothing used to",
        "# compile. Move that reference behind the code that needs it, then --update the baseline down.",
    ]
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(header) + "\n")
        for item in reachable:
            handle.write(item + "\n")


def selftest() -> int:
    """A gate is only a gate if it fails when it should. Builds a throwaway project with one boot
    script that does not reach the duel tree, writes a baseline, then adds the reference and expects
    the gate to refuse it by name and line."""
    import tempfile

    with tempfile.TemporaryDirectory() as root:
        game = os.path.join(root, "game")
        os.makedirs(os.path.join(game, "duel"))
        os.makedirs(os.path.join(game, "tools"))
        with open(os.path.join(game, "project.godot"), "w", encoding="utf-8") as handle:
            handle.write('[application]\n\nrun/main_scene="res://boot.tscn"\n\n[autoload]\n\nBoot="*res://boot.gd"\n')
        with open(os.path.join(game, "boot.gd"), "w", encoding="utf-8") as handle:
            handle.write("extends Node\n")
        with open(os.path.join(game, "duel", "engine.gd"), "w", encoding="utf-8") as handle:
            handle.write("class_name Engine2\nextends RefCounted\n")
        baseline = os.path.join(game, "tools", "boot_duel_reach.baseline.txt")

        quiet = open(os.devnull, "w")
        keep, sys.stdout = sys.stdout, quiet
        try:
            if main(["--project", game, "--baseline", baseline, "--update"]) != 0:
                return 1
            clean = main(["--project", game, "--baseline", baseline])
            with open(os.path.join(game, "boot.gd"), "a", encoding="utf-8") as handle:
                handle.write("\nvar leaked: Engine2 = null\n")
            dirty = main(["--project", game, "--baseline", baseline])
        finally:
            sys.stdout = keep
            quiet.close()

        if clean != 0 or dirty != 1:
            print(f"BOOTDUELREACH SELFTEST FAIL clean={clean} dirty={dirty} (expected 0 and 1)")
            return 1
        print("BOOTDUELREACH SELFTEST OK (clean tree passes, one new reference is refused with its line)")
        return 0


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Ratchet on the duel engine reachable from boot.")
    parser.add_argument("--project", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                        help="Godot project directory (default: the one this tool lives in)")
    parser.add_argument("--baseline", default="",
                        help="baseline file (default: tools/boot_duel_reach.baseline.txt)")
    parser.add_argument("--update", action="store_true", help="rewrite the baseline from this tree")
    parser.add_argument("--list", action="store_true", help="print the whole reachable set and exit")
    parser.add_argument("--selftest", action="store_true", help="prove the gate fails on a new edge")
    args = parser.parse_args(argv)

    if args.selftest:
        return selftest()

    baseline_path = args.baseline or os.path.join(args.project, "tools", "boot_duel_reach.baseline.txt")
    graph = Graph(args.project)
    if not graph.roots:
        print("BOOTDUELREACH VOID: no autoloads and no main scene found - this is not a Godot project root")
        return 2

    compile_closure = graph.closure(("compile",))
    latent_closure = graph.closure(("compile", "latent"))
    reachable = sorted(path for path in compile_closure if path.startswith(GATED_PREFIXES))
    latent = len([p for p in latent_closure if p.startswith(GATED_PREFIXES)])

    if args.update:
        write_baseline(baseline_path, reachable)
        print(f"BOOTDUELREACH baseline written: {len(reachable)} paths -> {baseline_path}")
        return 0

    if args.list:
        for path in reachable:
            parent, line = compile_closure[path]
            print(f"{path}  <- {parent}:{line}" if parent else path)
        print(f"BOOTDUELREACH list reachable={len(reachable)} latent={latent}")
        return 0

    baseline = load_baseline(baseline_path)
    if baseline is None:
        print(f"BOOTDUELREACH VOID: no baseline at {baseline_path} - run --update once on a tree you trust")
        return 2

    added = [path for path in reachable if path not in baseline]
    dropped = [path for path in baseline if path not in reachable]

    if added:
        print(f"BOOTDUELREACH FAIL new={len(added)} reachable={len(reachable)} baseline={len(baseline)} latent={latent}")
        for path in added:
            parent, line = compile_closure[path]
            print(f"  NEW {path} via {parent}:{line}" if parent else f"  NEW {path}")
        print("  boot now compiles a duel script it did not before. Move that reference behind the code")
        print("  that needs it; do not widen the baseline to match.")
        return 1

    print(f"BOOTDUELREACH OK reachable={len(reachable)} baseline={len(baseline)} latent={latent}")
    if dropped:
        print(f"  {len(dropped)} path(s) no longer reachable: run --update to ratchet the baseline down")
        for path in dropped:
            print(f"  DROPPED {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
