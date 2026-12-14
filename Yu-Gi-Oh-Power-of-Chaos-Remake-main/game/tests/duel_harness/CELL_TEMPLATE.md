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
      "note": "The twin the claim below needs. Same board, same act, the opposite expectation. It must be RED on every tree where the clause works, and the key it fails on must be a key the claim asserts (duel_harness.gd:3885-3900)."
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
  `:7682-7692`, `:7402-7404`). The exception is a `cancelable` ask, which still opens as a yes/no confirm.
- **A claim the act moves.** A cell whose every key already held before the act is a decoration; activate the
  card in the act rather than placing it in the fixture (README A6).
- **A control that can fail differently.** If your control prints the same `!!` line as the claim, it is the
  same measurement twice (README A4).

## Where each key is read

| key | level | who reads it |
| --- | --- | --- |
| `drive` | `act` | the generic `activate` path only (`duel_harness.gd:13119`) |
| `drive` | scenario, beside `act` | the `special_summon` branch only (`duel_harness.gd:12719`) |
| `answers`, `list_picks` | cell, act or step | the pump and the pre-scan; a window consumes one entry in the order it opens |
| `expect_fail` | cell | marks a must-fail arm; a control that shares its claim's failure controls nothing |
| `allow_static_expect` + `static_expect_mutant` | cell | the twin must exist, sit EARLIER in the same file, declare `expect_fail`, and fail on a key this cell asserts (`:2321-2368`, `:3900-3910`) |
| `record_only` | cell | a note, never a claim; do not use it on a clause a player can see |
| `deck_top` | cell | the LAST id written ends at pile index 0; a list row counts only the cards that pass the filter (`:5050-5072`, `custom_duel_ops.gd:7692-7712`) |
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

## Four ways a witness silently does nothing (2026-12-14)

Each of these has cost a real cell this week. None of them produces a red; the run comes back **EXIT code=4**
with the cell `UNMEASURED`, which reads like a pass to anyone skimming for a non-zero exit.

1. **A static claim's witness must sit EARLIER in the file than the claim it witnesses.** Later in the file is
   too late: the claim is evaluated first and is UNMEASURED by the time its witness runs.
2. **The witness must declare THE key the claim asserts** - not a sibling key, not a general state.
3. **The witness must declare EVERY key the claim asserts.** A witness covering two of three leaves the third
   unwitnessed and the cell still reads as witnessed, which is worse than having no witness at all.
4. **`allow_static_expect` requires all of the above.** Declared on a cell whose delta is live, or with a
   witness that fails any of 1-3, the harness holds the cell as a RECORD - a non-pass sitting in a file people
   quote as coverage. A control with a live delta of its own should not carry the declaration at all; dropping
   it has turned a RECORD into a pass five times in one week.

The rule that falls out: **a static claim asserts ONE key, the discriminating one, and its twin asserts that
same key and fails.** If a claim needs three keys, it wants three claims or one key plus a witness.

## What a witness has to be built from

- **When the claim's effect is "adds / summons / sets / opens something", the witness must be the CLAIM's own
  cell with the condition removed - not the control's cell with the act added.** The control's act has nothing
  to add, so a twin built from it passes and witnesses nothing. 3159 and 3205 both hit this in one file.
- **A twin for an ACTIVATION needs the claim's whole setup copied** - fusion, `deck_top`, the answered prompt -
  not just its act, or the activation has no material and the twin passes as a broken control.
- **A before/baseline cell is its own cell** and needs the witness named on it too, even when it asserts the
  same keys as the control above it.
- **A claim that declares fewer answers than the engine opens windows is under-declared.** 3158 declares two
  answers and the engine opens three, so the third is answered 0 by default and the cell could go green on an
  answer nobody gave it. That is not a card failure and not a gap: the cell is describing a board the engine
  did not build.
- **A one-candidate board never opens the pick window.** 2635/2639 ate a Tribute and summoned nothing whenever
  two or more candidates existed, and every cell in the corpus had a one-candidate board - so the defect was
  invisible for as long as it existed. Build the two-candidate board.

## Naming a zone in a pick

Zone-pick labels read `Zone N (<occupant>)`, with the literal word `empty` for an unoccupied zone, plus a
terminal row that ends the list. Name the zone by NUMBER in the assertion, and declare one `prompt_picks` entry
per window the engine opens - see the under-declared-answers rule above, which is the same mistake in a
different place.

A continuous trap whose resolve branch is a bare `return true` is not a stub: assert the standing effect on a
LATER event rather than a resolve delta, and grep the card id across `duel/core` for a `has_faceup_id` read
before calling the card unimplemented. The four cards and the three read sites are named in the README
(2734 at custom_duel_ops.gd:1155, 2745 at custom_card_effects.gd:1965, 2769/2860 at custom_card_effects.gd:3294).

## Which key answers which window

Three different keys for three different window kinds, and a cell that names the wrong one comes back REFUSED
rather than RED - which is why a card problem and a declaration problem look identical from outside.

- **A DECLARE dialog is answered by `list_picks`** (rows).
- **`pick_ids` / `pick_names` answer a name/id declare.**
- **`declare_picks` is ONLY the pre-Yes row for a one-candidate picker** and never reaches the declare window.

Measured window order from 3293 A, as the example to read against: Yes/No activate, then the two-row declare
dialog TWICE (one row each), then the Yes/No confirm.

### The evidence, in the lane's own words

The measured window order for 3293 A, which any declaration for a card of that shape has to match:
"Activate the effect of Neo Space Connector?" (Yes/No), then the two-row declare dialog TWICE, one row each, then
"Summon Neo-Spacian Air Hummingbird? Yes = confirm, No = change pile" (Yes/No). `answers: [1, 1]` plus
`list_picks: [0, 1]` goes green with no pump gap.

The other side of the same fact: a PUMP GAP ("dialog #N opened with no declared answer; answered 0 by default") is
often a picker nobody declared a row for, and the row key for a declare dialog is `list_picks`. A cell that declares
fewer answers than the engine opens windows is an UNDER-DECLARED CLAIM - not a card finding and not a gap, and its
green was never measured.

## list_picks rows are consumed IN ORDER, across mixed window kinds

One `list_picks` list feeds every picker the cell opens, in the order the windows appear - even when the windows are
different kinds. Measured on 3293 B: `answers: [1,1]` plus `list_picks: [1,0]`, where the fourth window is a LIST
window picking card 3244 out of the deck, so a single list carries both the declare rows and the deck pick. The
ORDER is part of the declaration, not decoration.

And the decline path, settled 2026-12-14: the port HAS one - `normal_duel.gd _show_declare_picker` does
`holder[0] = value; _answer_dialog(1 if value >= 0 else 0)` and its own comment says every negative value means
closed-without-choosing - so a player can back out and there is no trap. What is missing is the HARNESS:
`_answer_open_picker` refuses to fall through to a scalar on a declare window, so no declaration can send the
cancel value. That is a harness capability row, not a player-facing defect - do not go looking for a bug in a card.

## The default filler deck contains cards, so a `has:` key about one of them can never be false

A control whose premise is "this card is not available" has to DECLARE ITS OWN DECK. The default filler deck
holds real cards - 3697 among them, and 2555 before it - so `hand.has:3697` came back TRUE on a board that
declared no deck at all, and a control built on that premise can never fail. Measured on 3256 on 2026-12-14: its
control said "with no Mask Change in the deck the activation is refused", and re-keyed to the claim's key it
failed because the filler supplied the card.

Same class as the `allow_static_expect` trap: a cell that can only pass, sitting in a file people quote as
coverage.

**AND THE HAND, the same way.** The hand is padded to six, so `hand.count` is never a fixed count. `flip_j2`'s pair
for 539 Skelengel goes red on "draw 1 card, hand 4 to 5" and on its own control, and neither is a card defect - the
assertion is about the wrong quantity, and the right one is the pile the card ends in.

So the general rule covers both: **ANY ASSERTION ABOUT A COUNT, OR ABOUT A CARD BEING ABSENT, HAS TO DECLARE ITS
OWN BOARD.** Neither the deck nor the hand is empty when a cell starts, so a cell that reasons from absence is
reasoning about filler.

**AND THE OUTCOME CLASS, because this is the fourth thing that wears the word "red": CLAIM-SHAPE.** Not a card
bug, not a wrong-side board, not a dead control - an assertion about the wrong quantity. A reader who sees two reds
will assume a card defect unless the note says otherwise, so say it.

## A pick label is a claim about what the window offers

A pick label is a claim about what the window OFFERS, not a choice among whatever happens to be there. Until the
pick-list refusal landed, a label matching nothing was answered with ROW 0 and the cell looked like it ran.

Three cells were found doing exactly that on 2026-12-14 - all RED before and after the refusal patch, so none is a
regression, but none was measuring what it claimed:

- `zz_assailant_necro.json` declares "Beast of Gilfer" where the window offers two of the OPPONENT's monsters.
- `lane_fz_2649_diag.json` declares "Cyber" where the window offers Elemental HERO Flame Wingman and Red-Eyes B.
  Dragon.
- `pick_2585_gigarays_joey.json` declares "Blue-Eyes White Dragon (hand)" for a SECOND window that by then offers
  only Gravekeeper's Spy and Opticlops - the label was available in the first window and SPENT.

The third adds a second rule: when a file has TWO windows, the label for the second has to be an option that is
still offered after the first pick is spent. The order of the declarations is part of the setup, not decoration.

Same family as the filler-deck trap and the empty-expect control: something that reads as a cell that ran.

## The placement helpers write the ENGINE side, and the reader flips back - so fixture p0 IS expect p0

Measured on 2026-12-14: "jfield 2616 -> engine p1 zone 0" and "jfield 5 -> engine p1 zone 1". The placement
helpers write the engine side (1-p) and the reader flips back, so a cell that reasons about the RAW ENGINE FIELD
will assert the mirror image and read RED as if it were a card finding - which is exactly what `mfd_book_joey` did:
"expected p0.field.0 == 0, got 2616" while it had just placed 2616 on p0.

The rule: **WRITE THE EXPECT FROM THE PLAYER YOU PLACED IT ON, NOT FROM THE ENGINE FIELD YOU SAW IN A LOG.** If a
cell's expect contradicts its own placement, the cell is wrong before the card is.

Same family as the filler deck and the padded hand, with one difference worth naming: those two are about CONTENT
the fixture adds, and this one is about a COORDINATE the fixture flips. Same outcome - a red that is not a card
defect.

The four outcome classes, so a reader knows which one they are looking at: **RIGHT-SIDE GREEN, WRONG-SIDE RED,
DEAD CONTROL, CLAIM-SHAPE.** `mfd` was WRONG-SIDE.

## A claim that only asserts an ABSENCE reads unmeasured, and an empty zone is not "nothing happened" (2026-12-14)

Two shapes from the God stand-in cells, and both are about the same thing: a claim that could be true on a board
where the act never ran.

**ASSERT THE SPEND, NOT ONLY THE ABSENCE.** "The fusion monster is not on the field" is satisfied by a cell whose
act did nothing at all. The stand-in claims are measurable because they assert both halves in one place: the
material is in the graveyard (`p0.grave.has:1003` true) *and* the fusion monster is absent. The spend is what
proves the act happened; the absence alone is a statement about a board that may never have moved.

**`p0.field.0 == 0` IS THE WRONG SHAPE FOR "no fusion happened".** A zone holds the last material, so asserting an
empty zone is a claim about one slot, not about the outcome - and it fails for the wrong reason the moment the
material lands there. Assert the ABSENCE OF THE MONSTER ANYWHERE, which is a statement about the board rather than
about a slot.

Same family as the padded hand and the filler deck: something that reads as a cell that ran, on a board where the
thing it is about never happened.
