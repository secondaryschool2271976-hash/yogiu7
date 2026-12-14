#!/usr/bin/env python3
"""Run each merged batch on the base tree and on the patched tree; write one row per cell per side.

Resumable: a batch is skipped when it is named in both <side>.batches files.
Rows: batch, cell name, verdict, refusal rule, failure_events, asserted, decl_unused, pump_at_end,
wrong_window. The delta is a join on cell name (see the workflow's summary step).

Env:
  GODOT          path to the Godot 4.7.2 binary
  BASE_TREE      pristine tree            (default /tmp/base)
  PATCHED_TREE   tree with the patch      (default /tmp/patched)
  OUT            result dir               (default /tmp/delta)
  PER_RUN_SECS   timeout for one side     (default 600)
"""
import glob, os, re, subprocess, sys, time

GODOT = os.environ.get("GODOT", "/tmp/godotbin/Godot_v4.7.2-stable_linux.x86_64")
TREES = {"base": os.environ.get("BASE_TREE", "/tmp/base"),
         "patched": os.environ.get("PATCHED_TREE", "/tmp/patched")}
GAME = "Yu-Gi-Oh-Power-of-Chaos-Remake-main/game"
OUT = os.environ.get("OUT", "/tmp/delta")
PER_RUN = int(os.environ.get("PER_RUN_SECS", "600"))
BATCHES = os.path.join(OUT, "batches")
REL = "tests/duel_harness/zz_delta_batch.json"
CELL_RE = re.compile(r"^== CELL '(.*)' ([A-Z][A-Z_]+)")
RULE_RE = re.compile(r"REFUSED \(([A-Z-]+):")
NUM_RE = {
    "failure_events": re.compile(r"failure_events\+(\d+)"),
    "asserted": re.compile(r"asserted\+(\d+)"),
    "decl_unused": re.compile(r"decl_unused\+(\d+)"),
    "pump_at_end": re.compile(r"pump_at_end\+(\d+)"),
    "wrong_window": re.compile(r"wrong_window\+(\d+)"),
}


def done(side):
    p = os.path.join(OUT, side + ".batches")
    if not os.path.exists(p):
        return set()
    return set(x.strip() for x in open(p) if x.strip())


def run(side, batch):
    tree = TREES[side]
    game = os.path.join(tree, GAME)
    subprocess.run(["cp", batch, os.path.join(game, REL)], check=True)
    # a live Godot from an interrupted run makes the harness refuse (GODOT-GUARD); start clean
    subprocess.run(["pkill", "-f", "Godot_v4.7.2"], check=False)
    time.sleep(0.5)
    log = os.path.join(OUT, "%s.last.log" % side)
    t0 = time.time()
    with open(log, "w", encoding="utf-8") as lf:
        try:
            subprocess.run(["timeout", str(PER_RUN), "xvfb-run", "-a", GODOT, "--path", ".", "res://" + REL,
                            "--", "--data=" + tree, "--scenarios=res://" + REL],
                           cwd=game, stdout=lf, stderr=subprocess.STDOUT, timeout=PER_RUN + 20)
        except subprocess.TimeoutExpired:
            pass
    txt = open(log, encoding="utf-8", errors="replace").read()
    rows = []
    for line in txt.splitlines():
        m = CELL_RE.match(line)
        if not m:
            continue
        name, verdict = m.group(1), m.group(2)
        mr = RULE_RE.search(line)
        rule = mr.group(1) if mr else ""
        nums = [str(int(r.search(line).group(1))) if r.search(line) else "" for r in NUM_RE.values()]
        rows.append([os.path.basename(batch), name, verdict, rule] + nums)
    with open(os.path.join(OUT, side + ".tsv"), "a", encoding="utf-8") as f:
        for r in rows:
            f.write("\t".join(r) + "\n")
    # A SIDE THAT PRODUCED NO CELL LINE IS NOT DONE (2026-12-13): this used to append the batch to <side>.batches
    # anyway, so a timed-out or refused run was recorded as complete and the delta was computed over a population
    # that silently shrank. Only a run that produced at least one cell counts as measured.
    if rows:
        with open(os.path.join(OUT, side + ".batches"), "a") as f:
            f.write(os.path.basename(batch) + "\n")
    else:
        with open(os.path.join(OUT, "missing.tsv"), "a", encoding="utf-8") as f:
            f.write("%s\t%s\tNO CELL LINES (rc/timeout)\n" % (os.path.basename(batch), side))
        print("!! %s SIDE PRODUCED NO CELL LINE for %s - not recorded as done, it will be retried" % (side.upper(), os.path.basename(batch)), flush=True)
    return len(rows), time.time() - t0


def main():
    budget = float(sys.argv[1]) if len(sys.argv) > 1 else 600.0
    files = sorted(glob.glob(os.path.join(BATCHES, "*.json")))
    db, dp = done("base"), done("patched")
    todo = [f for f in files if not (os.path.basename(f) in db and os.path.basename(f) in dp)]
    t0 = time.time()
    n = 0
    failures = []
    for b in todo:
        if time.time() - t0 > budget:
            break
        rb, tb = run("base", b)
        rp, tp = run("patched", b)
        n += 1
        print("%s base %2d cells %5.0fs | patched %2d cells %5.0fs" % (os.path.basename(b), rb, tb, rp, tp), flush=True)
        if rb > 0 and rp == 0:
            # LOUD, AND A NON-ZERO EXIT: a delta over "whatever happened to log" is worse than no delta, because it
            # reports an identical-count over a shrinking population and nothing in the output says so.
            print("!! UNPAIRED BATCH %s: %d base cell(s), 0 patched cell(s) - the delta would silently shrink" % (os.path.basename(b), rb), flush=True)
            failures.append(os.path.basename(b))
    print("DONE_BATCHES %d of %d, elapsed %.0fs" % (n, len(todo), time.time() - t0), flush=True)
    if failures:
        print("!! DELTA INCOMPLETE: %d batch(es) have a base side and no patched side: %s" % (len(failures), ", ".join(failures)), flush=True)
        sys.exit(1)


main()
