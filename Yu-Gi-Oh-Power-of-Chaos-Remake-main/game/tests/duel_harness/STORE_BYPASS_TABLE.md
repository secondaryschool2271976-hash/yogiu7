# Store table: did the engine reach our writer?

One row per STORE the custom layer reads. Each row names every writer with file:line, the readers, and the route
that reaches a read without passing a writer. Line numbers read 2026-12-11 on the tree that carries this file.

The question each row answers is not "is the store written correctly" - it is. It is **"did the engine reach our
writer, yes or no, and if no, which route did it take instead"**.

Three rules that came out of writing it:

- **A single call site is a hint, not evidence.** Two rows here were opened because a function had exactly one
  caller, and in both cases that caller was the notifier that puts the engine's own route back on the custom path.
  Count call sites to find a suspect; trace the route to convict it.
- **A closure is written here as firmly as a defect.** Rows marked CLOSED are findings: those cards work on those
  routes and must not be "fixed". A reader who finds the class without the closures will re-open them.
- **A custom-layer `can_activate` refusal is not the client's activation gate.** Measured 2026-12-11 in the real
  client on 1.4.7: Cyclon Laser 1540 in hand with Gradius face-up ACTIVATES, goes face-up in the S/T zone and opens
  the engine's own "Designate the monster that you wish to equip" prompt. The custom layer's `can_activate` said no
  for that card. So `can_activate` is a stricter shadow of the client's gate that only the harness asks.

## The general row

**Every custom-layer store is written by the custom layer only.** Counted on the state dictionary: `fused_ids`,
`fused_count`, `fused_normal`, `knight_bonus`, `fused_light`, `union_battle_dmg`, `attack_decision` and
`damage_window` each have exactly ONE writer line; the four `fused_*` writers are four consecutive statements in
one function (`custom_effects_monsters_1.gd:1730`, `:1744`, `:1748`, `:1756`); `underdog_busy` has two.

So a card that depends on one of these stores is correct only when the engine happened to reach the custom path
that fills it. When the engine takes its own route - native effect, engine fusion, engine draw - nothing is
written and every reader sees an empty store. That is the class, and it is one row, not seven card bugs. It
accounts for 3215 Grandmerge and 3183 Wake Up today and it predicts the next one.

## Rows

| # | store | writers (file:line) | readers (file:line) | did the engine reach the writer? |
|---|---|---|---|---|
| 1 | `fused_ids` + `fused_count` / `fused_normal` / `knight_bonus` / `fused_light` | `custom_effects_monsters_1.gd:1748`, `:1744`, `:1730`, `:1756`; erased on leave `custom_duel_ops.gd:1118` | 3215 `custom_effects_monsters_2.gd:5201`; 3183 `:5421`; `custom_card_effects.gd:825` | **NO** - engine-side fusion never reaches `:1730-1756`. At least two cards read an empty store. |
| 2 | native equip link record (`note_native_control_equip`) | `custom_duel_ops.gd:1093`, ONE call site `duel_port_g.gd:720` (the engine's own equip routine) | the equip-cleanup readers that consult it | **NO as a store, CLOSED as a card question.** `custom_duel_ops.gd:1096` returns unless `zone_id(...) == 1068`, so the record exists for Snatch Steal and nothing else. Card 1540 is not a defect: measured in the real client it activates, equips and opens the designate prompt. |
| 3 | Extra Deck summon gate (3915 Seal of Orichalcos) | gate `custom_card_effects.gd:686`; predicate `custom_duel_ops.gd:1690` | same | **CLOSED - the gate gates. Do not "fix" this.** The engine's own fusion summon calls `can_special_summon` at `duel_port_m.gd:1212` with `LOC_FUSION`; `duel_port_f.gd:261` covers the field-fusion route. The gate is on the engine's path, not beside it. |
| 4 | Draw hook (3120 Heart of the Underdog) | `_heart_of_the_underdog` `custom_card_effects.gd:1420`, one caller `:1445` inside `on_draw` | same | **CLOSED - the hook fires. Do not "fix" this.** The engine's normal draw `f54f470` (`duel_port_g.gd:894`) notifies `CustomDuelOps.on_draw_replicated` at `:896` -> `CustomCardEffects.on_draw` -> `_heart_of_the_underdog`. `f54f140`, the raw draw, has exactly one internal caller (`:895`) and that caller is `f54f470`. |
| 5 | Union substitution | `union_substitute` `custom_duel_ops.gd:3169`; consulted `duel_port_e.gd:78`, battle `duel_port_m.gd:1337`, `destroy_zone` equip block | same | **CLOSED** - measured 2026-12-10, both arms green. The stale comment that said otherwise was corrected 2026-12-11. |
| 6 | send-to-GY without the port wrapper | `send_zone_to_gy` `custom_duel_ops.gd:2949` calls `duel.f544300` directly | arrival triggers expecting `f54de00`'s work | **PARTLY** - the banish rider now covers the write; the rest of `f54de00`'s work (`by_battle`, the union call at `:78`) is still skipped on this route. |

## Ordering, not bypass

**2680 Wedju Temple** is a read-before-write ORDERING defect, not a missing writer. The Graveyard write is covered
at the write site (`f544300` `duel_prims.gd:480`, plus the banish rider), so there is no bypass to chase here: the
callback reads the pile before the card arrives. It is listed here so the next reader does not go looking for a
missing writer that is not missing.

## What this table does not say

No card is claimed fixed or broken here. Row 1's verdict is a static read: the next step is one measured cell
(fusion by the engine's route, then read 3215's ATK) to turn it into a finding.
