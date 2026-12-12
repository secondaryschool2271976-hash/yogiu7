# God stand-ins: the exclusion covers three of the ten, and level/attribute specs still take the other seven

**PROVENANCE - read this before quoting anything below.** This file is RE-DERIVED from the record on todo `todo-01M9JWBQTZ3RNX7FAYV0KY7PXJ`, not recovered from the original. An earlier version of it was written on 2026-12-11 in a lane tree that no longer exists; it was never committed, and this path was never on main. The measurements below are the lane's, carried over from that record. They were NOT re-run to produce this file, and the sweep was not re-run. What I did check here is the code: the constants and line numbers cited in block 2 were read at this tip and are correct as written, and block 2 notes the one place where a line number has moved since the record was made.

Do not fix anything from this file. `extra_card_effects.gd` was not touched, and nothing in it is a fix order.

---

## 1. The lesson, first

The exclusion was written from a complaint rather than from the mechanism. The list of ten stand-in ids was right; the branches that consulted it were not. So the three cards somebody complained about are refused everywhere, and three of the other seven in the same list are not refused at all.

The next person to touch this should check all ten ids against all spec codes 9001..9059. Not against the cards that got reported.

## 2. The mechanism

`game/duel/core/extra_card_effects.gd:197`:

```
const GOD_STANDIN_IDS := [2500, 2501, 2502, 2503, 2504, 2505, 2664, 2523, 2578, 2601]
```

The list is consulted in exactly two places, and both are inside `spec_match` (`:224`):

- `:235-237`, in the branch that covers the race-shaped specs, spec codes 9004..9010: `if raw_id in GOD_STANDIN_IDS: return 0`.
- `:285`, for `SPEC_WARRIOR`: the subtype test is `... and not (raw_id in GOD_STANDIN_IDS)`.

So the guard reaches race-shaped recipes and warrior-shaped recipes. It does not reach the level-shaped or attribute-shaped ones, which is where block 3 leaks.

`spec_match` has nine call sites at this tip: `extra_card_effects.gd:1657`, `custom_fusion_extra.gd:36`, `custom_fusion_n.gd:12` and `:22`, `custom_effects_spells.gd:3243`, `duel_port_e.gd:264`, `:274` and `:984`, `duel_port_k.gd:733`. The record gives the `duel_port_e` pair as `:239`/`:249`; those two lines have moved to `:264`/`:274` since it was written, and the call is the same one.

## 3. The ten-id sweep: seven clean, three open

Measured on the shipping source with the data pack, all ten ids against every spec code 9001..9059.

Seven of the ten are refused wherever they can be reached by a spec: 2500, 2501, 2502, 2503, 2504, 2505, 2664.

Three are still accepted as material:

- **2523 Brain Controller** - accepted by `SPEC_LV4_EFFECT` (9045), `SPEC_DARK_EFFECT` (9049) and `SPEC_DARK` (9057).
- **2578 Fiend Reflection of the Millennium** - accepted by 9045 and `SPEC_WIND` (9047).
- **2601 Maiden of the Millennium Moon** - accepted by 9045 and `SPEC_LIGHT` (9055).

## 4. The five recipes those specs are live in

- 3262 uses 9045 (`SPEC_LV4_EFFECT`)
- 3250 uses 9047 (`SPEC_WIND`)
- 3258 uses 9049 (`SPEC_DARK_EFFECT`)
- 3204 uses 9055 (`SPEC_LIGHT`)
- 3200 uses 9057 (`SPEC_DARK`)

So a level-shaped or attribute-shaped fusion recipe still accepts a God stand-in as material. The three cards somebody reported (Ra, Obelisk, Slifer) are refused everywhere on this source, which is why that report is most likely from an older build.

## 5. The decision, and why it is this one

Guard once, at the top of `spec_match`, on the incoming material id, before any spec branch runs. Then **delete** the two branch-level refusals at `:235-237` and `:285` rather than leave them alongside the guard.

The reasoning, as decided and dated on the record:

- No spec should be legitimately fillable by a God card.
- The ten exist to stand in for a named card in a named recipe. A recipe that needs one names it, so the match is by explicit id and the guard never fires for it.
- A rule with an exception list grows one.

This is a decision taken, not a design question left open. It was measured rather than argued, which is what block 6 is.

## 6. The two constraints that make the guard safe

Both measured on the shipping source with the data pack, and neither should be re-derived from scratch:

1. **No explicit recipe anywhere names any of the ten.** The material index probe returns an empty source list for all ten. So a guard at the top of `spec_match` cannot break an explicit-id match. This is a measured fact, not an assertion.
2. **The five leaking recipes stay summonable with real cards after the guard.** Pool cards that satisfy each open spec and are not one of the ten: 9045 `SPEC_LV4_EFFECT` **311**, 9047 `SPEC_WIND` **47**, 9049 `SPEC_DARK_EFFECT` **141**, 9055 `SPEC_LIGHT` **136**, 9057 `SPEC_DARK` **176**. The guard removes the stand-in and leaves the recipe reachable; it does not quietly kill five fusions to fix three cards.

The probe written for the second one (`tests/god_spec_supply.tscn`) was a dev probe in `/tmp` and was not committed.

## 7. Definition of done

Both ways, not just must-pass:

- **The Escuridao cell** (3200 out of 2523 Brain Controller plus a HERO) **must be REFUSED** after the guard. A guard only proven to allow things is not proven.
- One cell per leaking recipe, each with its must-fail twin.
- **The nine `spec_match` call sites green**, with the five recipes checked.
- The cell's verdict lines are what gets reported, not the predicate.

## 8. What was not done, plainly

Nothing here was measured through a duel cell. Every claim in blocks 3, 4 and 6 comes through the game's own predicate - `spec_match` called with the same material codes the duel passes - and not through a duel cell. The cells in block 7 are the next step and were not run.

Nothing was fixed. `extra_card_effects.gd` is untouched, the two branch-level refusals are still in place, and the sweep was not re-run for this file.
