#!/usr/bin/env python3
"""Build merged, name-unique batches of every corpus cell that declares an answer or a pick.

Those are the only cells the changed accounting can reach (RIG-NOTES section 50): every plan/drain
rule is gated on `_plan_on`, and the ungated changes (per-open signature, _win_closed, the entry-stamp
read, credit filing on the window just closed) can only move a verdict through the accounting block,
which runs only for a cell that declares something.

Env:
  BASE_TREE   tree the batches are read from (default /tmp/base)
  OUT         output dir for batches/ (default /tmp/delta)
  BATCH_SIZE  cells per batch (default 20)
"""
import glob, json, os

KEYS = {"answers", "list_picks", "declare_picks", "pick_ids", "pile_picks", "dlg_ans", "dlg_answer",
        "answer", "prompt_picks", "prompt_pick_any", "pick_names"}
BASE = os.environ.get("BASE_TREE", "/tmp/base")
OUT = os.environ.get("OUT", "/tmp/delta")
SIZE = int(os.environ.get("BATCH_SIZE", "20"))
GAME = "Yu-Gi-Oh-Power-of-Chaos-Remake-main/game"
D = os.path.join(BASE, GAME, "tests/duel_harness")
BATCHES = os.path.join(OUT, "batches")
os.makedirs(BATCHES, exist_ok=True)

cells = []
for f in sorted(glob.glob(os.path.join(D, "*.json"))):
    if os.path.basename(f).startswith("zz_delta_batch"):
        continue
    try:
        d = json.load(open(f, encoding="utf-8"))
    except Exception:
        continue
    if not isinstance(d, dict) or not isinstance(d.get("scenarios"), list):
        continue
    for sc in d["scenarios"]:
        if not isinstance(sc, dict):
            continue
        act = sc.get("act") if isinstance(sc.get("act"), dict) else {}
        hit = bool(KEYS & set(sc.keys())) or bool(KEYS & set(act.keys()))
        steps = act.get("steps")
        if isinstance(steps, list):
            for st in steps:
                if isinstance(st, dict) and (KEYS & set(st.keys())):
                    hit = True
        if hit:
            c = json.loads(json.dumps(sc))
            c["_src"] = os.path.basename(f)
            cells.append(c)


def prio(c):
    """Worst-first: a cell that declares a LIST/PILE/DECLARE pick can be newly consumed by the drain."""
    act = c.get("act") if isinstance(c.get("act"), dict) else {}
    keys = set(c.keys()) | set(act.keys())
    steps = act.get("steps")
    if isinstance(steps, list):
        for st in steps:
            if isinstance(st, dict):
                keys |= set(st.keys())
    return 0 if (keys & {"list_picks", "pile_picks", "declare_picks", "pick_ids", "pick_names"}) else 1


cells.sort(key=prio)

batches, cur, seen = [], [], set()
for c in cells:
    n = str(c.get("name", ""))
    if len(cur) >= SIZE or (n in seen and cur):
        batches.append(cur)
        cur, seen = [], set()
    cur.append(c)
    seen.add(n)
if cur:
    batches.append(cur)

for i, b in enumerate(batches):
    json.dump({"scenarios": b}, open(os.path.join(BATCHES, "batch_%03d.json" % i), "w", encoding="utf-8"),
              ensure_ascii=False)
print("cells", len(cells), "batches", len(batches), "size", SIZE)
