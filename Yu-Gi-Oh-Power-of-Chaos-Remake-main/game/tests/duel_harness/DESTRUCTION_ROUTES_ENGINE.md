# Where a destroyed card actually leaves the field (engine map)

Landed on `build-135` (from branch `hero97-drawhand`). Line numbers read on the tree that carries this file.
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
| 3. battle destruction | `f54cf50` `duel_port_g.gd:425` | sets `0x200000`, `issue(0x7a)` -> `f4054b0` `duel_port_a.gd:594`, and reaches `f544300` **without passing `f4052b0`**. Measured, not read: with the diversion only in the 0x79 handler, a copy destroyed in battle went to the Graveyard (hero97_bol_battle2.json, red with the attack landing, lp0 8000 -> 5600) |
| 4. custom `send_zone_to_gy` | `custom_duel_ops.gd:2107` | `duel.f544300` at `:2124` directly. Never passes `f4052b0`. |

Command table: `duel_cmds.gd:97` maps `0x79 -> f4052b0`, `:98` maps `0x7a -> f4054b0`.
`f54ca50` (`duel_port_d.gd:1175`) is not a mover: it walks equip/link relationships and destroys
linked cards. `f54de00` and `f54cf50` do not write a pile either; they flag the zone and issue a message.

## The banish-on-leave rider

Two sites, because one was measured not to be enough.

- `f4052b0` step 2 (`duel_port_a.gd:550`): a copy that `CustomDuelOps.banishes_on_leave` answers true for
  is diverted to `f543610(p, z, 1)` instead of `f543740(p, z)`. This covers routes 1 and 2 and it is also
  where the animation and the zone clear happen for those routes.
- `f544300` (`duel_prims.gd:480`), the Graveyard write itself: `CustomDuelOps.banishes_on_leave_entry`
  sends a covered entry to `f5443a0` (the banish write) instead. Because it is at the write, it covers
  **every** route that reaches the Graveyard - battle (route 3) and the custom `send_zone_to_gy` (route 4)
  included - and it closes the gap this file used to carry for route 4.

An earlier commit message (03baeabf) claimed the diversion was one site covering routes 1, 2 and 3. That
was wrong: battle does not pass `f4052b0`. The correction is measured, not argued - the battle cell is
red on the handler-only build with the attack landing and green once the write is covered.

### The battle cell

`hero97_bol_battle2.json` arms the rider through the 3709 revive (p16_steps: destroy, turn 2, phase, pump
[1,1]) and then destroys the copy **in battle** with the `attack` op in p16_steps. That op is in this tree
as of `830cfc86` (harness md5 `d68ed5583993f8649b22edaa2f89c61d`, 14538 lines). The lane's own copies are
`eac4721a907ebc7e54bd6dae83f87d93` (bol7) and `9d1834e4b31927d3674b73ab8f3fbc01` (bol8, which adds the hover-flag guard);
the build-135 copy differs from the lane's only by the four harness commits build-135 already carried plus the `KNOWN_KEYS`
merge, so the attack op itself is identical on both.

Measured on build-135, display X11 (`xvfb-run -a godot --rendering-driver opengl3`, data pack `/tmp/pk_bd`,
`card_id.bin` `00129527721aa4f71e1d8e5e519029f9`), 2 cells, 4 assertions, 0 guards, 0 late, exit 0:

- the claim: the revived copy dies in battle and ends `banish=[3709] gy=[]`, with lp0 8000 -> 5600, the
  attacker's field slot emptied and the defender still standing - that is what proves a battle ran and not
  a drive that did nothing;
- the control: the same board, the same attacker, the same defender, minus the destroy+revive that arms the
  rider - that copy ends `gy=[3709] banish=[]`.

So the banish is the rider and not a property of battle destruction. This supersedes the sentence in
`f6d2cfb0`'s message that called banish-on-battle covered-by-code and unmeasured. That message is not
rewritten; the correction lives here and in the commit that carries this note.

Run it with a display, not `--headless`. The revive's own prompt needs one: headless prints
`PUMP GAP ... answers/list_picks declared but the display is headless, so no choice was made` and charges a
guard, which reds the claim cell while both of its assertions have already passed (`banish=[3709] gy=[]`,
lp0 5600). That is the instrument, not the card.

### Why the armed state is not a zone flag (measured)

A zone flag cannot carry the rider to the handler. The engine issues `0x79` and the caller clears the
zone state before the queue drains: `clear_zone_state` runs at `custom_duel_ops.gd:2657` (inside
`destroy_zone`, right after `f54de00`) and at `duel_port_e.gd:144` (inside `f54e250`). Measured on 3709
with a debug print in the handler: the zone carried `banish_on_leave: true` when the revive armed it and
the handler saw `{"spell_immune": false}` two frames later.

So the armed state is `CustomDuelOps.arm_banish_on_leave(duel, p, cid)`, a per-(player, card id) counter
in the custom state, consumed once by `banishes_on_leave` when a copy of that id leaves the field. It
survives the zone clear because it is keyed by card id and not by zone.
