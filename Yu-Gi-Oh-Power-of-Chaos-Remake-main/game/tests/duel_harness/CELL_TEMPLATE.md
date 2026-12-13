# Cell template: the shape a claim has to have before it counts (2026-12-13)

Copy the block, change the card and the numbers, save it as `yourcell.json`.

**Why this file is `.md` and not `.json`.** The pre-flight walks every `*.json` in this directory that
carries a `scenarios` array. A template saved as a fixture would be counted as coverage for a card nobody
measured, and this corpus has spent a night learning what a count taken over the wrong population costs. A
template is a shape to copy, not a measurement, so it is not a fixture.

**The rules behind every line below are in the README section "The cell contract", A1 to C8.** This file is
the mechanical half: what to write, and where each key is read.

## The block

```json
{
  "scenarios": [
    {
      "name": "<CARD id> MUTANT (must fail): the same board and the same act, with the claim inverted - <what would be true if the clause did nothing>",
      "field": [[{"card": 9999, "zone": 0, "c": 0}], [{"card": 9999, "zone": 0, "c": 0}]],
      "hand": [[], []],
      "act": {"kind": "activate", "card": 9999, "loc": "hand", "drive": 60},
      "expect": {"p0.lp": 8000},
      "expect_fail": true,
      "note": "The twin the claim below needs. Same board, same act, the opposite expectation. It must be RED on every tree where the clause works, and the key it fails on must be a key the claim asserts (duel_harness.gd:3873-3882)."
    },
    {
      "name": "<CARD id> <clause>: <the claim in one sentence, with the numbers in it>",
      "field": [[{"card": 9999, "zone": 0, "c": 0}], [{"card": 9999, "zone": 0, "c": 0}]],
      "hand": [[9999], []],
      "act": {"kind": "activate", "card": 9999, "loc": "hand", "drive": 60},
      "expect": {"p0.lp": 7000, "p0.grave.has:9999": true},
      "allow_static_expect": true,
      "static_expect_mutant": "<the twin's name above, character for character>",
      "note": "What this proves, and what it does not. If a key cannot move during the act, say why an unchanged value is the measured outcome and which other cell moves it."
    }
  ]
}
```

`9999` is a placeholder card id, out of the pack's range on purpose: a copy that forgets to replace it
refuses or reads an empty board loudly instead of quietly measuring a real card. Replace every one of them,
the names included.

Three things the skeleton cannot do for you:

- **Two legal candidates.** If the claim is that the player chose, the board must offer at least two, or
  three helpers take the only one silently and the declared row is never consumed (`custom_duel_ops.gd:7292`,
  `:7684-7694`, `:7395-7399`). The exception is a `cancelable` ask, which still opens as a yes/no confirm.
- **A claim the act moves.** A cell whose every key already held before the act is a decoration; activate the
  card in the act rather than placing it in the fixture (README A6).
- **A control that can fail differently.** If your control prints the same `!!` line as the claim, it is the
  same measurement twice (README A4).

## Where each key is read

| key | level | who reads it |
| --- | --- | --- |
| `drive` | `act` | the generic `activate` path only (`duel_harness.gd:13067`) |
| `drive` | scenario, beside `act` | the `special_summon` branch only (`duel_harness.gd:12667`) |
| `answers`, `list_picks` | cell, act or step | the pump and the pre-scan; a window consumes one entry in the order it opens |
| `expect_fail` | cell | marks a must-fail arm; a control that shares its claim's failure controls nothing |
| `allow_static_expect` + `static_expect_mutant` | cell | the twin must exist, sit EARLIER in the same file, declare `expect_fail`, and fail on a key this cell asserts (`:2321-2365`, `:3866-3892`) |
| `record_only` | cell | a note, never a claim; do not use it on a clause a player can see |
| `deck_top` | cell | the LAST id written ends at pile index 0; a list row counts only the cards that pass the filter (`:5001-5023`, `custom_duel_ops.gd:7695-7713`) |
| `note` | cell | say what the cell does NOT prove. A note that names its own limit is worth more than the fix |

Anything not in `KNOWN_KEYS` (`duel_harness.gd:512`) is refused for the WHOLE file, not ignored for the one
cell, so add a new key to that list in the same change that starts using it.

## The pair to copy when the claim is static

`yubel_battle.json`, the three 3232 cells, is the shape this file describes with real numbers: a MUTANT arm
that asserts the opposite and must fail, a STATIC CLAIM arm with `allow_static_expect` naming that mutant,
and a WITNESS arm that runs the same battle with a plain monster in the same zone so the unchanged board is
a measured outcome rather than an unattacked one. `fusion_gate_mask.json` is the same shape where the twin
is a memory mutation instead of an inverted claim.

## Before you submit

Run the checklist at the end of "The cell contract" in the README. Fourteen lines, each one something to
read in the log: the twin, the two candidates, the non-default row, the control, `record_only`, the step
delta, `deck_top`, the `before:` line, the drive, the zone pick, the 300 frames, `== SUPPLIED`, the verdict,
and the identity of the instrument that produced it.
