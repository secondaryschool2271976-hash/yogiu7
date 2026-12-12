#!/usr/bin/env python3
"""Generate mutation twins for static arms, and PROVE each one can move the expectation before offering it.

WHY A TOOL. A static arm (allow_static_expect) is only a measurement when a mutant on the same board turns it
red, and the harness already enforces that: `static_expect_mutant` must name a cell that ran earlier in the same
file and failed on a key the arm itself asserts. What the corpus lacks is the mutant cells. For an arm whose
expectation is pure field presence, the twin is a mechanical edit of the arm's own declaration - "the same board
with that card gone" - so a machine can write it, and hand-writing 21 of them would drift from the generated
form with no way to see the drift.

THE ADDRESS IS COMPUTED, NOT TABLED. DuelMem.zone(p, z) = 0xa11944 + (p & 1) * 0xd54 + 0x18 + z * 0x94
(game/duel/core/duel_mem.gd:28-38, zone() at :155). Checked 2026-12-11 against three addresses hardcoded in
existing fixtures and matching all three: zone(1,0)=10561200, zone(1,1)=10561348, zone(0,0)=10557788.
The edit CLEARS the low 12 bits, which is where the card id lives. `["and", 0x00000FFF]` is the trap: it KEEPS
those bits, writes a word, prints a convincing MUTANT line and moves the reader by nothing. Measured on
MAIDEN-2816, 2026-12-11 - the harness answered `CONTROL BROKEN ... no check of its own failed` and left the arm
UNMEASURED, which is the gate doing its job on the tool's first attempt.

THE GATE IS A RUN, NOT AN ASSUMPTION. A candidate twin is written into a two-cell probe file (twin then arm) and
run; it is only reported as OFFERED when the twin's own verdict is a passing control AND the arm flips to GREEN
citing it. Everything else is reported as DID NOT MOVE with the verdicts that say so. A cell whose expectation
the edit cannot move stays UNMEASURED, and that is a result, not a failure of the run.

THIS TOOL DOES NOT EDIT THE CORPUS. `--apply` exists and is off; fixtures and the tool that makes them land in
separate changes, so a reader can tell which one broke.

Exit: 0 = every candidate moved, 6 = at least one did not move, 2 = usage or run failure.
"""
import argparse
import json
import os
import re
import subprocess
import sys

PLAYER = 0xA11944
PLAYER_SIZE = 0xD54
P_ZONES = 0x18
ZONE_SIZE = 0x94

PRESENCE_ZONE = re.compile(r"^p(\d)\.field\.(\d+)$")
PRESENCE_ANY = re.compile(r"^p(\d)\.field\.any:(\d+)$")
CELL_LINE = re.compile(r"^== CELL '(.*)' (GREEN|RED|UNMEASURED|REFUSED|CONTROL[A-Z ]*|RECORD|WEAK|BROKEN CONTROL)")


def zone_addr(p, z):
    return PLAYER + (p & 1) * PLAYER_SIZE + P_ZONES + z * ZONE_SIZE


def field_entries(cell):
    """(p, zone, id) for every declared field card, from both the dict and the bare-int forms."""
    out = []
    fld = cell.get("field")
    if not isinstance(fld, list):
        return out
    for p, side in enumerate(fld):
        if not isinstance(side, list):
            continue
        for k, e in enumerate(side):
            if isinstance(e, dict):
                cid = e.get("card", e.get("id"))
                z = e.get("zone", k)
                if isinstance(cid, int):
                    out.append((p, int(z), cid))
            elif isinstance(e, int):
                out.append((p, k, e))
    return out


def resolve_key(cell, key):
    """(p, z, id) for a presence key, or None. For field.any the zone comes from the cell's own declaration."""
    m = PRESENCE_ZONE.match(key)
    if m:
        p, z = int(m.group(1)), int(m.group(2))
        cid = (cell.get("expect") or {}).get(key)
        return (p, z, cid if isinstance(cid, int) else None)
    m = PRESENCE_ANY.match(key)
    if m:
        p, cid = int(m.group(1)), int(m.group(2))
        for (ep, ez, ecid) in field_entries(cell):
            if ep == p and ecid == cid:
                return (p, ez, cid)
        return (p, None, cid)
    return None


def candidates(scs):
    names = {c.get("name") for c in scs if isinstance(c, dict)}
    out = []
    for c in scs:
        if not isinstance(c, dict) or "allow_static_expect" not in c:
            continue
        twin = c.get("static_expect_mutant")
        if twin and twin in names:
            continue
        exp = c.get("expect") or {}
        if not exp:
            continue
        resolved = [resolve_key(c, k) for k in exp]
        if any(r is None for r in resolved):
            continue                      # a mixed arm: not mechanical, a human decides
        if any(r[1] is None for r in resolved):
            continue                      # a field.any whose id is in no declared field entry
        out.append((c, resolved))
    return out


def build_twin(cell, resolved):
    p, z, cid = resolved[0]
    addr = zone_addr(p, z)
    twin = json.loads(json.dumps(cell))
    twin.pop("static_expect_mutant", None)
    twin["expect_fail"] = True
    twin["mutant"] = {"mem_ops": [[addr, 4, "clear", 0x00000FFF]]}
    twin["name"] = ("GENERATED TWIN for '%s': p%d monster zone %d emptied in memory (DuelMem.zone(%d,%d)=%d, "
                    "low 12 bits cleared), so %s is not on the board" % (cell["name"][:60], p, z, p, z, addr,
                                                                        cid if cid is not None else "the card"))
    return twin


def run_probe(project, data, fixture_dir, slug, twin, arm, godot, timeout):
    probe_name = "zz_gen_probe_%s.json" % slug
    probe_path = os.path.join(fixture_dir, probe_name)
    with open(probe_path, "w", encoding="utf-8") as fh:
        json.dump({"scenarios": [twin, arm]}, fh, indent=1)
    try:
        cmd = ["xvfb-run", "-a", godot, "--path", project,
               "res://tests/duel_harness/duel_harness.tscn", "--",
               "--data=" + data, "--scenarios=res://tests/duel_harness/" + probe_name]
        try:
            proc = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
            log = proc.stdout + proc.stderr
            rc = proc.returncode
        except subprocess.TimeoutExpired as exc:
            # A PROBE THAT DID NOT FINISH IS NOT A VERDICT (the killed-run rule, applied inside the tool). It used
            # to raise out of the loop and kill the whole sweep, so one slow cell hid every cell after it - measured
            # 2026-12-11 on zz_battle_class_sources.json, where the file's five candidates produced no lines at all.
            log = (exc.stdout or b"").decode("utf-8", "replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
            rc = 124
    finally:
        os.unlink(probe_path)
    verdicts = {}
    for line in log.splitlines():
        m = CELL_LINE.match(line)
        if m:
            verdicts[m.group(1)] = (m.group(2), line)
    finished = any(l.startswith("== CELLS ") for l in log.splitlines()) and rc != 124
    # A RUN THAT COULD NOT COMPILE ITS OWN SCRIPT MEASURES NOTHING, AND ITS CELL LINES STILL LOOK NORMAL. A card
    # file with a parse error runs as a file whose every effect does nothing (triage lane, 2026-12-11: 31 compile
    # failures and 22,006 nonexistent-function lines, against a clean run's 99 lines), so a verdict out of such a
    # log is a verdict about a broken build. This tool reads its own log for that before it believes anything in it.
    script_errors = [l for l in log.splitlines() if "Parse Error" in l or "Compile Error" in l]
    return rc, finished, verdicts, log, script_errors


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--file", required=True, help="fixture JSON, relative to the harness dir or absolute")
    ap.add_argument("--apply", action="store_true", help="write the twins into the fixture (off by default)")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--project", required=True, help="path to the game/ project dir")
    ap.add_argument("--data", required=True, help="shipping data dir")
    ap.add_argument("--timeout", type=int, default=120)
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()

    path = args.file
    if not os.path.isabs(path):
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), path)
    doc = json.load(open(path, encoding="utf-8"))
    scs = doc.get("scenarios") or []
    cands = candidates(scs)
    if not cands:
        print("no candidate: no static arm in %s has a purely presence-shaped expectation without a witness" % os.path.basename(path))
        return 0

    fixture_dir = os.path.dirname(path)
    moved, stuck = [], []
    for cell, resolved in cands:
        twin = build_twin(cell, resolved)
        # THE ARM MUST CITE THE TWIN IN THE PROBE, or the run measures a cell that never named a witness and
        # reports UNMEASURED for the wrong reason. Caught on this tool's first run: 2026-12-11, MAIDEN-2816
        # came back NO MOVE with the arm still unwitnessed because only the --apply branch set the key.
        arm = json.loads(json.dumps(cell))
        arm["static_expect_mutant"] = twin["name"]
        slug = re.sub(r"[^a-z0-9]+", "_", cell["name"].lower())[:40]
        rc, finished, verdicts, log, script_errors = run_probe(args.project, args.data, fixture_dir, slug, twin,
                                                               arm, args.godot, args.timeout)
        tverd = verdicts.get(twin["name"], ("<none>", ""))[0]
        averd = verdicts.get(cell["name"], ("<none>", ""))[0]
        witnessed = "witnessed by mutation control" in log
        ok = (finished and not script_errors and tverd in ("GREEN", "CONTROL-OK") and averd == "GREEN"
              and witnessed)
        rec = {"name": cell["name"], "key": list((cell.get("expect") or {}).keys()),
               "edit": "zone(%d,%d) low 12 bits cleared" % (resolved[0][0], resolved[0][1]),
               "twin": tverd, "arm": averd, "witnessed": witnessed, "rc": rc, "finished": finished,
               "script_errors": len(script_errors)}
        (moved if ok else stuck).append(rec)
        tag = "OFFERED  " if ok else ("BAD RUN  " if script_errors else "NO MOVE  ")
        print(tag + json.dumps(rec, ensure_ascii=False))
        if not args.quiet and not ok:
            for line in log.splitlines():
                if "CONTROL BROKEN" in line or "STATIC EXPECT UNWITNESSED" in line or "MUTANT" in line:
                    print("           " + line.strip()[:180])

    print("\n== GENERATOR %s: candidates=%d offered=%d did_not_move=%d" %
          (os.path.basename(path), len(cands), len(moved), len(stuck)))
    if args.apply and moved:
        by_name = {c["name"]: (c, r) for c, r in cands}
        new_scs = []
        for c in scs:
            if c.get("name") in [m["name"] for m in moved]:
                twin = build_twin(*by_name[c["name"]])
                new_scs.append(twin)          # the twin must run BEFORE the arm that cites it
                c["static_expect_mutant"] = twin["name"]
            new_scs.append(c)
        doc["scenarios"] = new_scs
        json.dump(doc, open(path, "w", encoding="utf-8"), indent=1)
        print("APPLIED %d twin(s) to %s" % (len(moved), path))
    return 0 if not stuck else 6


if __name__ == "__main__":
    sys.exit(main())
