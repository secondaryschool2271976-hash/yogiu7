# Where a destroyed card actually leaves the field (engine map)

Branch `hero97-drawhand`. Line numbers read on the tree that carries this file.
The card-additions lane keeps its own measured map in `DESTRUCTION_ROUTES.md`; this file is the
engine side and the two are deliberately separate.

## The two writes

| destination | function | file:line | what it does |
|---|---|---|---|
| Graveyard | `f544300(entry_addr)` | `duel/core/duel_prims.gd:480` | writes the entry into the owner's GY array at `0xa12238 + n*4 + q`, bumps the count at `0xa11948 + q`. Early-returns for Tokens (`0x780..0x7cf`). |
| Banish | `f5443a0(entry_addr)` | `duel/core/duel_prims.gd:498` | same shape, into `0xa124b8` and the banish count at `0xa1194a`. |

These are the only two places a field entry becomes a pile entry.

## Removal wrappers (the destination is chosen here)

| function | file:line | destination |
|---|---|---|
| `f543610(p, z, banish)` | `duel_port_b.gd:551` | GY when `banish == 0`, banish otherwise, then `f542c40` clears the zone |
| `f543740(p, z)` | `duel_port_b.gd:585` | GY (`f544300`) |
| `f543780(p, z)` | `duel_port_b.gd:591` | banish (`f5443a0`) |
| `f5437c0(p, z)` | `duel_port_b.gd:599` | hand / fusion deck |
| `f543840(p, z)` | `duel_port_b.gd:613` | deck |

## Routes and the handler each one ends in

| route | entry | path to the write |
|---|---|---|
| 1. native effect destruction | `f54e250` `duel_port_e.gd:147`, after `native_effect_destroy_blocked` / `native_spell_immune` / `replace_destruction` | `f54de00` `duel_port_e.gd:56` -> `issue(0x79)` -> `f4052b0` `duel_port_a.gd:550` step 2 -> `f543740` -> `f544300` |
| 2. custom `destroy_zone` | `custom_duel_ops.gd:2516` | `duel.f54de00` at `:2646` -> same as route 1 |
| 3. battle destruction | `f54cf50` `duel_port_g.gd:425` | sets `0x200000`, `issue(0x7a)` -> `f4054b0` `duel_port_a.gd:594`; the destruction it schedules resolves through the same `f4052b0` -> `f544300` |
| 4. custom `send_zone_to_gy` | `custom_duel_ops.gd:2107` | `duel.f544300` at `:2124` directly. Never passes `f4052b0`. |

Command table: `duel_cmds.gd:97` maps `0x79 -> f4052b0`, `:98` maps `0x7a -> f4054b0`.
`f54ca50` (`duel_port_d.gd:1175`) is not a mover: it walks equip/link relationships and destroys
linked cards. `f54de00` and `f54cf50` do not write a pile either; they flag the zone and issue a message.

## The banish-on-leave rider

Implemented at `f4052b0` step 2 (`duel_port_a.gd:550`): a copy that `CustomDuelOps.banishes_on_leave`
answers true for is diverted to `f543610(p, z, 1)` instead of `f543740(p, z)`. That is one site covering
routes 1, 2 and 3, and it is a diversion through a function that already takes the destination as a
parameter rather than a second removal path.

Route 4 is a NAMED GAP: `custom_duel_ops.gd:2124` calls `f544300` directly and never passes the handler.
Neither of the two consumers today is removed that way.

### Why the armed state is not a zone flag (measured)

A zone flag cannot carry the rider to the handler. The engine issues `0x79` and the caller clears the
zone state before the queue drains: `clear_zone_state` runs at `custom_duel_ops.gd:2657` (inside
`destroy_zone`, right after `f54de00`) and at `duel_port_e.gd:144` (inside `f54e250`). Measured on 3709
with a debug print in the handler: the zone carried `banish_on_leave: true` when the revive armed it and
the handler saw `{"spell_immune": false}` two frames later.

So the armed state is `CustomDuelOps.arm_banish_on_leave(duel, p, cid)`, a per-(player, card id) counter
in the custom state, consumed once by `banishes_on_leave` when a copy of that id leaves the field. It
survives the zone clear because it is keyed by card id and not by zone.
