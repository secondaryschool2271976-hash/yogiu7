# The harness answer routes, and the cells that were wrong (2026-12-08)

Five routes, not one. A cell that declares the wrong one is either failed as
"declared but never used" or silently takes row 0 and reads green.

| route | answers | example that needed it |
|---|---|---|
| answers            | a yes/no gate, or a one-option custom prompt | 3227 Honest Neos effect 1: `answers: [1]` (0 leaves the prompt open and the ATK unboosted) |
| declare_picks      | a declare dialog with rows (row index) | 3293 Neo Space Connector: the Hand/Deck window, `declare_picks: [1]` = Deck |
| list_picks         | a list window (row index) | 3273 Solid Soldier: the two candidates, `list_picks: [1]` = the second |
| pile_picks         | a pile window | 3315 Wroughtweiler `[0, 0]`, 3201 Voltic `[0]` |
| prompt_pick        | a fixture-answered pick by label (counts as SYNTHETIC QUESTION) | last resort only |

Two cells that were red for this reason and green after the declaration changed,
with no product change:
- 3273 Solid Soldier: `answers: [1, 1]` where the card asks ONE yes/no.
  The surplus entry is reported as "1 of 2 declared answers were never used".
- 3293 Neo Space Connector: wrong act kind as well. `summon_hook` never delivered
  the normal summon to the branch at all (no prompt, no summon, decktop unchanged);
  `summon_trigger` with `"how": "normal"` does. Then three declarations in order:
  `answers: [1,1]` (activate, then confirm), `declare_picks: [1]` (Deck),
  `list_picks: [0]` (the card). Field after: 3293@800 + 3241@600, deck 35.

Lesson: a red that says "declared but never used" or "outside the list" is the
cell, not the card. Read the trailer's PUMP GAP line before reading product code.
