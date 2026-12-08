#!/usr/bin/env python3
"""Generate a board claim for every cell in the five sweep files.

HOW THE FIVE SWEEP SETS WERE MADE (so the pass is reproducible without the lane that ran it):
  python3 gen_sweep_claims.py            # dry run: prints what it would change
  python3 gen_sweep_claims.py --apply    # writes the five files in place
Inputs: game/assets/cards/extra_cards.json (the card table in this tree) and the five
sweep_*.json files already in this directory. No seed: the output is a pure function of
those inputs. Run it on the PRE-CLAIM files only - it appends a control cell each time,
so a second --apply on an already-claimed file adds a duplicate control with the same name.
The cells themselves are not generated here; this only adds the claim step, the Field Zone
correction for Field Spells, and one control per file.

Claim: after the cell sets its card and advances the turn, the card it names is in its own zone.
  Field Spells are Set into the Field Zone (10); every other Spell/Trap into S/T zone 5.
Placed on the next_turn step because that step's expect IS evaluated by the driver
(_check_expect at the next_turn branch); an expect on a sweep_probe step is counted by
_count_declared but never evaluated (measured 2026-12-07).
One control cell per file: the same cell with a deliberately wrong card id, which must go RED.
"""
import json, sys

HARNESS = "/tmp/ship/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness"
CARDS = "/tmp/ship/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/assets/cards/extra_cards.json"
FILES = ["sweep_st_all.json", "sweep_resume.json", "sweep_2754.json", "sweep_2977.json", "sweep_t.json"]

cards = {c["internal_id"]: c for c in json.load(open(CARDS))["cards"]}

def zone_of(cid):
    c = cards[cid]
    return 10 if str(c.get("subcategory", "")) == "field" else 5

def main(apply=False):
    report = []
    for fn in FILES:
        path = f"{HARNESS}/{fn}"
        doc = json.load(open(path))
        scs = doc["scenarios"]
        n_claim = n_field = n_fixed_fd = 0
        for s in scs:
            if str((s.get("act") or {}).get("kind")) != "st_native":
                continue
            cid = int(s["act"]["card"])
            z = zone_of(cid)
            steps = s["act"]["steps"]
            ops = [st.get("op") for st in steps]
            assert ops == ["require_st", "set", "expect_fd", "sweep_probe", "next_turn", "sweep_probe"], (fn, s["name"], ops)
            if z == 10:
                n_field += 1
                if int(steps[2]["z"]) != 10:
                    steps[2]["z"] = 10
                    n_fixed_fd += 1
            steps[4]["expect"] = {f"p0.field.{z}": cid}
            n_claim += 1
        # control: the first cell, same board, claim naming a card that is NOT the one it set
        base = json.loads(json.dumps(scs[0]))
        cid = int(base["act"]["card"])
        z = zone_of(cid)
        wrong = int(scs[1]["act"]["card"]) if len(scs) > 1 else 2521
        base["act"]["steps"][4]["expect"] = {f"p0.field.{z}": wrong}
        base["name"] = ("CONTROL SWEEP S/T %d: claim names card %d in zone %d, so the same cell must go RED"
                        % (cid, wrong, z))
        scs.append(base)
        report.append((fn, n_claim, n_field, n_fixed_fd, len(scs)))
        if apply:
            raw = open(path).read()
            indent = 0 if "\n" in raw.strip() else None
            with open(path, "w") as f:
                f.write(json.dumps(doc, indent=indent))
    for r in report:
        print("%-20s claims=%d field_spells=%d expect_fd_z5->10=%d cells_now=%d" % r)

if __name__ == "__main__":
    main(apply="--apply" in sys.argv)
