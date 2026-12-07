#!/usr/bin/env python3
"""Point a sweep cell's expect_fd at the zone the engine actually uses.

A Field Spell is SET into the Field Spell zone (10), not into an S/T zone 5-9:
duel_cmds.gd:611 and custom_duel_ops.gd:15 (LOC_FIELD_SPELL := 10) both say 10, and the
native set handler is measured placing 2576 at zone 10 ("ST_NATIVE set id=2576 ... field=
{..., 10: 2576(fd)}", cell "SWEEP S/T 2576 set-then-activate").

gen_sweep_claims.py, which wrote the sweep_*.json files, is not on this tree (absent from
48eab53 and from all 251 branches), so the rule it needs lives here instead. Re-run this
after any regeneration. Idempotent: it rewrites an expect_fd step only when its z is 5 and
the card's subcategory in assets/cards/extra_cards.json is "field".

    python3 fix_expect_fd_zone.py            # report
    python3 fix_expect_fd_zone.py --apply    # rewrite in place
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))   # .../game
CATALOG = os.path.join(GAME, "assets", "cards", "extra_cards.json")
FILES = ["sweep_st_all.json", "sweep_resume.json", "sweep_2754.json",
         "sweep_2977.json", "sweep_t.json"]
STEP = re.compile(r'("op":\s*"expect_fd",\s*"z":\s*)5(,\s*"card":\s*(\d+))')


def main() -> int:
    apply = "--apply" in sys.argv
    with open(CATALOG) as fh:
        sub = {c["internal_id"]: c.get("subcategory") for c in json.load(fh)["cards"]}
    total = 0
    for name in FILES:
        path = os.path.join(os.path.dirname(HERE), name)
        text = open(path).read()
        hits = [0]

        def repl(m):
            if sub.get(int(m.group(3))) == "field":
                hits[0] += 1
                return m.group(1) + "10" + m.group(2)
            return m.group(0)

        fixed = STEP.sub(repl, text)
        total += hits[0]
        print("%-20s field expect_fd z=5 -> %d" % (name, hits[0]))
        if apply and hits[0]:
            with open(path, "w") as fh:
                fh.write(fixed)
    print("TOTAL %d %s" % (total, "applied" if apply else "dry run"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
