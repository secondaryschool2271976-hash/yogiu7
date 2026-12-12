# zz_pf28: the PF28 rule's own artefact

`pf28_set_pflags_shape.json` declares `set_pflags` in the `[[p0 flags], [p1 flags]]` shape, which is the placement-key shape and NOT
the shape `set_pflags` takes. PF28 refuses it: the apply loop drops a list element with no print and no state change, so a cell written
that way reads as though the card never set the flag.

**It lives in this subdirectory because the preflight walks the top level of `tests/duel_harness/` and nothing below it.** A walked
fixture whose whole purpose is to be REFUSED is a standing red in the corpus reject list: it can never run, so it measures nothing
there, and it teaches the next reader that the reject list contains rules rather than faults. `zz_pf31/` holds a PF31 probe for the
same reason.

Run it on purpose, from the repo root:

    Godot ... --preflight=res://tests/duel_harness/zz_pf28

and it produces the two PF28 rejects it exists to produce. What it is: an artefact that the rule is still standing, kept where it can
be run deliberately. What it is not: a cell, a measurement, or part of the corpus.
