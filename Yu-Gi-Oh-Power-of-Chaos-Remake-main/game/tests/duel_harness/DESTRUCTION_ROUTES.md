# Where a destroyed card actually goes

Written 2026-12-09 by the card additions lane, after a hook placed in `destroy_zone` failed to fire for two
routes. Two kinds of statement below and they are labelled: **measured here** (a cell that ran, with the result)
and **reported** (from the lane that owns the engine removal path, not re-measured by me).

## Measured here

| route | how it was driven | cell | result |
|---|---|---|---|
| engine Spell destruction (Dark Hole, 335, from the opponent's hand) | `st_native` + `hand_activate` | `erda_cells.json` ED-B / ED-B-CONTROL | the destroyed monster lands in the **GY**. ED-B (Erda face-up on the caster's side, clause 3 in the tree) reads `p0.grave.has:2561` true, `p0.banish.has:2561` false. Control without Erda is GREEN, so the cell is valid. |
| battle destruction | `st_native` step op `attack` (`{"op":"attack","p":0,"z":1,"dz":0}` after `next_turn`), under `xvfb-run` | `erda_cells.json` ED-A | the destroyed monster lands in the **GY**: `p1.grave.has:2561` true, `p1.banish.has:2561` false. The run prints `ST_NATIVE attack result ... p1field0=0` and LP 8000 -> 7000, so the battle really happened. |

`ai_battle` is NOT a usable battle drive on this tree: with `p`/`card`/`turn_p`/`bp` set it returns with the
attack never happening (both fields intact, LP unchanged), and with a `pick` block it returns the same way. Every
battle cell built on it measured zero. The `st_native` `attack` step is the drive that works.

## What the hook in destroy_zone proved

`destroy_zone` (custom_duel_ops.gd, ~2509) books the destroyed card at `sent_gy_this_turn`, and
`process_pending_gy_banish` at the end of the same function moves anything registered in `pending_gy_banish` from
the GY to the banish pile. A clause registered there is therefore a valid hook for the CUSTOM destruction route
only: it did not fire for either route in the table above. Commit c678bfb8 carries that attempt and is marked
WIP, NOT EFFECTIVE in its subject for that reason.

## Reported by the HERO lane (their map, not re-measured by me)

| route | site | what it calls |
|---|---|---|
| native effect destruction | duel_port_e.gd:147 `f54e250` (after `native_effect_destroy_blocked` / `native_spell_immune` / `replace_destruction`) | `f54de00` at :164 |
| custom `destroy_zone` | custom_duel_ops.gd:2509 | `duel.f54de00` at :2646 - so routes 1 and 2 share this site |
| battle destruction | duel_port_g.gd:425 `f54cf50` | `f54ca50`; never calls `f54de00`, never touches `destroy_zone` |
| custom `send_zone_to_gy` | custom_duel_ops.gd:2107 | `duel.f54ca50` at :2125 |

Neither `f54de00` nor `f54cf50` writes the card into the GY: both issue an engine message (0x79 from f54de00's
token branch, 0x7a from f54cf50) and return. `f54ca50` is equip/link cleanup, not the mover.

## Unknown

**The handler for 0x79 and 0x7a is not located.** That handler is the one site every route above reaches, and it
is where a banish-instead-of-GY rider would have to sit. Until it is named, no card-level hook can cover more
than one route, and a hook in `destroy_zone` covers exactly one of four.

## What this means for a card that needs it

3908 Valkyrie Erda clause 3 ("any card destroyed that would go to the opponent's GY is banished instead") cannot
be implemented honestly from the card side today: the two routes a player will actually meet - a Spell from the
opponent and a battle - both bypass every site a card can reach. The clause is left unwritten rather than written
for one route and called done.
