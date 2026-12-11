# Anti-cheat / integrity design (PARKED, documentation only)

Status: parked by the owner on 5 Dec 2026 ("first make sure every card works, then come back"). Nothing here is applied to the game or the relay. The two .patch files are NOT applied to any code in this branch.

- anticheat-plan-ar.md: the step-by-step plan for the owner (Arabic).
- anticheat-design-en.md: the technical design behind it (starts with the framing and the hard rule about the early return in custom_duel_ops.gd).
- anticheat-design-en-v2-changes.md: v2 (ranked requires an account, ban per account), v3 (modified network peer) and the parked state.
- anticheat-gate-diff-plan.md: the ranked gate diff plan and its tests.
- relay-gate.patch, client-gate.patch: the gate code, tested against the relay (11 tests), apply clean on 7b590da. The GDScript was not compiled by the author; it was rendered by another lane.
