#!/usr/bin/env python3
"""Generate mutation twins for static arms, and PROVE each one can move the expectation before offering it.

WHY A TOOL. A static arm (allow_static_expect) is only a measurement when a mutant on the same board turns it
red, and the harness already enforces that: `static_expect_mutant` must name a cell that ran earlier in the same
file and failed on a key the arm itself asserts. What the corpus lacks is the mutant cells. For an arm whose
expectation is pure field presence, the twin is a mechanical edit of the arm's own declaration - "the same board
with that card gone" - so a machine can write it, and hand-writing 21 of them would drift from the generated
form with no way to see the drift.

PROVEN ON THE FIXTURE'S OWN CELLS (2026-12-14). This tool used to write `zz_gen_probe_<slug>.json` holding a COPY
of the twin and a COPY of the arm, run that copy, and delete it. The proof was therefore a measurement of a file
that no longer existed, of cells that were not the cells the fixture ships - the census-by-copy defect, one level
down. It now inserts the twin INTO the fixture itself, immediately before its arm, runs THAT file, and keeps the
twin only when the run proved it. On a failed proof the file is restored byte for byte, so a NO MOVE leaves no
trace and the corpus cannot accumulate half-written twins.

THE ADDRESS IS COMPUTED, NOT TABLED. DuelMem.zone(p, z) = 0xa11944 + (p & 1) * 0xd54 + 0x18 + z * 0x94
(game/duel/core/duel_mem.gd:28-38, zone() at :155). Checked 2026-12-11 against three addresses hardcoded in
existing fixtures and matching all three: zone(1,0)=10561200, zone(1,1)=10561348, zone(0,0)=10557788.
The edit CLEARS the low 12 bits, which is where the card id lives. `["and", 0x00000FFF]` is the trap: it KEEPS
those bits, writes a word, prints a convincing MUTANT line and moves the reader by nothing. Measured on
MAIDEN-2816, 2026-12-11 - the harness answered `CONTROL BROKEN ... no check of its own failed` and left the arm
UNMEASURED, which is the gate doing its job on the tool's first attempt.

THE GATE IS A RUN, NOT AN ASSUMPTION. A candidate is reported OFFERED only when the twin's own verdict is a
passing control AND the arm flips to GREEN citing it. Everything else is reported as DID NOT MOVE with the
verdicts that say so. A cell whose expectation the edit cannot move stays UNMEASURED, and that is a result, not a
failure of the run.

--fake writes a twin that CANNOT move the claim (the address of player 0 zone 0, whatever the arm asserts), so the
tool's own gate can be seen to fail. That is the control for this tool: a generator that reports OFFERED on a fake
twin has replaced a proof with a hope.

Exit: 0 = every candidate moved, 6 = at least one did not move, 2 = usage or run failure.
"""
import argparse
import hashlib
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


def build_twin(cell, resolved, fake=False):
    p, z, cid = resolved[0]
    addr = zone_addr(p, z)
    if fake:
        # THE FAKE MUST MISS EVERY KEY THE CLAIM ASSERTS, or it is not a control at all. Measured 2026-12-14: a fake
        # aimed at zone(0,0) was offered as a witness on MAIDEN-2816, whose claim asserts p0.field.0 - the "fake"
        # edit cleared a key the arm actually rests on. So the zone is chosen from the ones the claim does NOT name.
        asserted = {(r[0], r[1]) for r in resolved}
        addr = None
        for fp in (0, 1):
            for fz in range(11):
                if (fp, fz) not in asserted:
                    addr = zone_addr(fp, fz)
                    break
            if addr is not None:
                break
    twin = json.loads(json.dumps(cell))
    twin.pop("static_expect_mutant", None)
    twin.pop("allow_static_expect", None)   # a control has no claim of its own; the declaration is decoration there
    twin["expect_fail"] = True
    twin["mutant"] = {"mem_ops": [[addr, 4, "clear", 0x00000FFF]]}
    twin["name"] = ("GENERATED TWIN%s for '%s': p%d monster zone %d emptied in memory (DuelMem.zone(%d,%d)=%d, "
                    "low 12 bits cleared), so %s is not on the board"
                    % (" (FAKE, wrong zone on purpose)" if fake else "", cell["name"][:60], p, z, p, z, addr,
                       cid if cid is not None else "the card"))
    return twin


def md5_file(path):
    return hashlib.md5(open(path, "rb").read()).hexdigest()


def run_fixture(project, data, fixture_name, godot, timeout):
    cmd = ["xvfb-run", "-a", godot, "--path", project,
           "res://tests/duel_harness/duel_harness.tscn", "--",
           "--data=" + data, "--scenarios=res://tests/duel_harness/" + fixture_name]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        log = proc.stdout + proc.stderr
        rc = proc.returncode
    except subprocess.TimeoutExpired as exc:
        # A PROBE THAT DID NOT FINISH IS NOT A VERDICT (the killed-run rule, applied inside the tool).
        log = (exc.stdout or b"").decode("utf-8", "replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        rc = 124
    verdicts = {}
    for line in log.splitlines():
        m = CELL_LINE.match(line)
        if m:
            verdicts[m.group(1)] = (m.group(2), line)
    finished = any(l.startswith("== CELLS ") for l in log.splitlines()) and rc != 124
    # A RUN THAT COULD NOT COMPILE ITS OWN SCRIPT MEASURES NOTHING, AND ITS CELL LINES STILL LOOK NORMAL.
    script_errors = [l for l in log.splitlines() if "Parse Error" in l or "Compile Error" in l]
    return rc, finished, verdicts, log, script_errors


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--file", required=True, help="fixture JSON, relative to the harness dir or absolute")
    ap.add_argument("--apply", action="store_true", help="keep a proven twin in the fixture (off by default)")
    ap.add_argument("--fake", action="store_true", help="write a twin that cannot move the claim (the tool's own control)")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--project", required=True, help="path to the game/ project dir")
    ap.add_argument("--data", required=True, help="shipping data dir")
    ap.add_argument("--timeout", type=int, default=120)
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()

    path = args.file
    if not os.path.isabs(path):
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), path)
    original = open(path, encoding="utf-8").read()
    before_md5 = md5_file(path)
    fixture_name = os.path.basename(path)
    doc = json.loads(original)
    scs = doc.get("scenarios") or []
    cands = candidates(scs)
    if not cands:
        print("no candidate: no static arm in %s has a purely presence-shaped expectation without a witness" % fixture_name)
        return 0

    moved, stuck = [], []
    for cell, resolved in cands:
        twin = build_twin(cell, resolved, fake=args.fake)
        work = json.loads(json.dumps(doc))
        wscs = work.get("scenarios") or []
        idx = next((i for i, c in enumerate(wscs)
                    if isinstance(c, dict) and c.get("name") == cell.get("name")), None)
        if idx is None:
            continue
        wscs[idx]["static_expect_mutant"] = twin["name"]
        wscs.insert(idx, twin)            # the twin must run BEFORE the arm that cites it
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(work, fh, indent=1)
        rc, finished, verdicts, log, script_errors = run_fixture(args.project, args.data, fixture_name,
                                                                 args.godot, args.timeout)
        tverd = verdicts.get(twin["name"], ("<none>", ""))[0]
        averd = verdicts.get(cell["name"], ("<none>", ""))[0]
        witnessed = "witnessed by mutation control" in log
        ok = (finished and not script_errors and tverd in ("GREEN", "CONTROL-OK") and averd == "GREEN"
              and witnessed)
        rec = {"name": cell["name"], "key": list((cell.get("expect") or {}).keys()),
               "edit": "zone(%d,%d) low 12 bits cleared" % (resolved[0][0], resolved[0][1]),
               "twin": tverd, "arm": averd, "witnessed": witnessed, "rc": rc, "finished": finished,
               "script_errors": len(script_errors)}
        if ok and args.apply:
            doc = work                    # the proven twin stays in the fixture
        else:
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(original)        # NO TRACE: a failed proof leaves the file exactly as it was
        (moved if ok else stuck).append(rec)
        tag = "OFFERED  " if ok else ("BAD RUN  " if script_errors else "NO MOVE  ")
        print(tag + json.dumps(rec, ensure_ascii=False))
        if not args.quiet and not ok:
            for line in log.splitlines():
                if "CONTROL BROKEN" in line or "STATIC EXPECT UNWITNESSED" in line or "MUTANT" in line:
                    print("           " + line.strip()[:180])

    if args.apply and moved:
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(doc, fh, indent=1)
    after_md5 = md5_file(path)
    print("\n== GENERATOR %s: candidates=%d offered=%d did_not_move=%d applied=%d | fixture md5 %s -> %s%s"
          % (fixture_name, len(cands), len(moved), len(stuck), len(moved) if args.apply else 0,
             before_md5, after_md5, "" if (args.apply and moved) or before_md5 == after_md5
             else "  !! THE FIXTURE CHANGED WITHOUT A PROOF"))
    return 0 if not stuck else 6


if __name__ == "__main__":
    sys.exit(main())
