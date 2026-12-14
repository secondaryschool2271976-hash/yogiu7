# Declaration channels: what actually feeds a window

Written 2026-12-14 on base 94efed54. Every row below is either proven by a run or marked unknown.
A row proven by a FAILURE is worth more than one proven by a success: the failure is the one that
would otherwise have been read as a card defect.

The reason this file exists: on 2026-12-14 three cells were read as "the card did not fire" when the
truth was that their declaration never reached the window. Two runs on 3293 cell B and one on 2737
would have been one run each with this table in hand.

## The table

| channel | where it is read | what it feeds | proven by | proven how |
| --- | --- | --- | --- | --- |
| `answers: [...]` (cell level) | the pump, in order | confirm dialogs (Yes / No) | nsc3293 joey A | success: "Summon Neo-Spacian Air Hummingbird? Yes = confirm" consumed, cell GREEN |
| `declare_picks: [...]` (act) | the pump | the ROWS of a declare dialog | nsc3293 joey A | success: "Activate the effect of Neo Space Connector?" rows 0 and 1 both declared |
| `prompt_pick: "Label"` (cell level) | the prompt hook | a target / option window, matched BY LABEL | hero3223 joey | success: `prompt_pick "Heat"` selected Heat and the negation paid |
| `prompt_pick: [0]` (index list) | nowhere | nothing: an index list matches no label | hero3223 joey | FAILURE: PUMP GAP, "declared but the engine never opened a picker window" |
| `list_picks: [row]` | not this window | fed 3293 B's "Choose a card"? NO | nsc3293 B | FAILURE: R-UW, "a window opened with no declared answer and the pump answered it" |
| `pick_ids: [card]` | not this window | fed 3293 B's "Choose a card"? NO | nsc3293 B | FAILURE: PUMP GAP, window invisible |
| `pick_names: ["name"]` | not this window | fed 3293 B's "Choose a card"? NO | nsc3293 B | FAILURE: PUMP GAP, window invisible |
| `act.pick` (a CLICK DICT) + `act.auto_dlg: true` | `_drive_auto` (duel_harness.gd:15048) | `joey_flip`'s windows only | zz_actkind joey | mechanism read in the handler; no window opened in that run |
| `joey_flip` and cell-level picks | nothing | reads NO cell-level pick at all | zz_actkind joey | FAILURE: PICK_IDS UNUSED, "the cell measured the engine's own choice" |

`act.pick` is a dictionary with keys `click_at, len, p, loc, idx, natural, hz`. A card id in that
field is silently ignored.

| channel | where it is read | what it feeds | proven by | proven how |
| --- | --- | --- | --- | --- |
| `ctx.chain_cid` | the curated-list gate | the gate that decides whether a responding card is even a candidate | the staples lane (ship, 2026-12-14) | FAILURE, then two greens: with `chain_cid` absent the gate tests against 0 and the cell reads like a dead card; adding the single key turned two of that lane's own reds green |

A `ctx` that names the responding card must carry `chain_cid`. This is the same family as the
`ctx.target_p` rule (a ctx that names a monster must carry the ENGINE player): the ctx is not
decorated by the harness, and a missing key is not an error, it is a zero.

## The signature of a stolen choice

Two harness messages, and a cell that shows either one did not measure what it claims:

- `declared but the engine never opened a picker window` (PUMP GAP): the cell declared a choice the
  window never saw. The window was invisible to the declaration.
- `a window opened with no declared answer and the pump answered it` (R-UW): the window opened, the
  declaration did not reach it, and the default answered for the cell.

The same card can show BOTH on the same board, depending on which channel the cell declares:

- 2737: declared `prompt_pick "700"` -> PUMP GAP. Declared nothing -> the window opened and the pump
  answered it (EXEMPT / record_only, `msg -1`), and the effect resolved with the pump's answer
  (LP 8000 -> 7900). So a cell can only see this window when it does not declare it, and cannot
  steer it when it does.
- 3293 cell B: `list_picks` -> R-UW, `pick_ids` -> PUMP GAP, `pick_names` -> PUMP GAP.

This is route-independent: the same core-keyed probe reproduces it on yugi and kaiba. It is not a
Joey port, not a mode difference. It is the harness's own pump answering a cell that said nothing.

Blast radius: no green was silently produced, because a green needs a CONSUMED declaration. A cell
that declares nothing lands in EXEMPT and cannot count as a pass. The exposure is limited to cells
that declared a pick and were read as "did not fire".

## act.p is not one numbering across act kinds

- `activate`: `act.p` is SCENARIO-numbered, flipped the same way the `pN.field` readers are.
  Proof: 3223 with act.p 1 gave `can_activate: true`, no window, claim RED; act.p 0 opened the window
  and the negation paid. Same board, same keys, one number.
- `joey_flip`: `act.p` is passed RAW to the engine primitive with no reader flip, so it is the
  ENGINE player. Proof: jfield p1 lands the face-down monster on engine p0, so act.p 1 found nothing
  (rc=1, board unchanged) and act.p 0 flipped the card (2508 face-down -> face-up).

The two rules are contradictory. They cannot be remembered as one rule.

## jfield moves a card, it does not place one

`jfield` MOVES a card from the hand or fusion pile onto the field. A recut that does not seed the
hand raises `GUARD 'jfield-card'` ("jfield card 3293.0 not in hand or fusion pile"), after which the
cell cannot prove its claim and the red reads like a card failure. The core `field` key placed cards
directly and needed no seeding, so every core -> joey recut must add the hand entry.

Hit on three files on 2026-12-14: nsc3293_joey_recut, hero_3212_attack_joey_recut,
p17_placement_probe2.

## The corpus keeps no per-cell outcome record

There is no file that says what a fixture read when it last ran. Every number ever quoted from a
fixture run is reconstructible only from a log someone happened to keep. That is the same class of
hole as a cell whose control cannot fail: the result exists only if someone was watching.

Counted on 2026-12-14: 365 fixture files (818 cells) declare a pick channel. About a quarter of the
corpus depends on a channel that turns out to be fragile, and none of those results is recorded
anywhere but in logs.

## ## joey_flip cannot produce a clean judged cell

Three shapes tried on 2026-12-14, all on base 94efed54:

- `auto_dlg: true, jdlg: 1` -> the flip happens, then `NO AUTO DIALOG ... never met a dialog`
  (GUARD: the act declared an answer and no window opened).
- `auto_dlg: true`, no `jdlg` -> `HARNESS: act kind 'joey_flip' drives auto dialogs with no 'jdlg'
  declared` (GUARD).
- `auto_dlg` off -> no guards, but the flip returns rc=1 and no judged verdict is produced; a twin
  built the same way reports CONTROL BROKEN.

So the flip itself is observable (`2508(fd)@3000` -> `2508@3000` with `act.p 0`, `auto_dlg: true`),
but a controlled claim cannot be expressed through this act kind. A cell that needs 2754's flip
judged needs a different act kind, not a different declaration.

The one-line summary for a cell author

A declaration that misses its window does not fail loudly. It produces PUMP GAP or R-UW, and both
of those read, at a glance, exactly like a card that does not work. Check which channel the act kind
actually reads before reading a red as a card.
