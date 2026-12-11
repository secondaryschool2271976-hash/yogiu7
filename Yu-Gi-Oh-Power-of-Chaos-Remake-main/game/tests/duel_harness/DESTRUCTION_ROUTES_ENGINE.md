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

### Union substitution in battle: what is measured, and the order that surprises

Card 2690 (a union monster) equipped to 2555 protects it from destruction. The effect route is fine
(`UNION_EFFECT_SUBSTITUTE_IDS` in `union_substitute`, green). The battle route is not, and the reason is
an ordering that the state numbering gets backwards. Five facts, each with the run that shows it:

1. **The empty-zone sweep eats the equip link before the handler ever looks.** `sweep_empty_zone_state`
   (`custom_duel_ops.gd:1101`, reached from `on_continuous_enforce` on a phase tick) clears the host's
   zone state on a zone whose entry still carries `0xc000`. Measured with a print of the zone entry and
   the caller at the moment of the clear: zone `0:0`, entry `0xc000`, caller `sweep_empty_zone_state`.
2. **With the link preserved, the substitution itself works.** Skip the sweep for that zone and
   `union_substitute` finds the link, destroys 2690 and returns true. The union dies as it should.
3. **The battle destroy handler runs BEFORE the state==1 queue step, not after.** `_m_battle_destroy`
   (state==2) prints `DBG-MDEST seq=0`; the queue step of `f574d20` prints `DBG-PRE seq=1` in the same
   battle. Anyone reading the state numbers will assume the opposite. They are wrong.
4. **The host's Graveyard write is command `0x7d` -> `f548000`** (`duel_port_c.gd:1048`), issued by
   `f54cf50` (`duel_port_g.gd:442`, with `0x7a` at `:440` from `bind_core_battle_grave`).
5. **There is exactly one state==1 pass on this board, and the sweep decides what it carries.** The pass
   is turn 1, `p=1 def=0 src=0 tgt=0`, and it runs once. With the sweep clearing the link its words are
   `w_own=0xffff w_other=0x0`, i.e. a destruction queued for the host, which is how 2555 reaches the
   Graveyard. With the sweep skipped the same single pass reads `w_own=0xffff w_other=0xffff`: nothing is
   queued at all. So the queue word is not a site to gate at. The sweep is upstream of it, and the
   pending mark belongs at the sweep.

### The third removal path, and why the pending mark must never be written

The host leaves the field on the sweep-skipped board through no port code at all. Measured 2026-12-11 with a print
in `destroy_zone` and in `clear_zone_state` (unguarded, so it fires even on an already-empty zone) plus a field
timeline on every phase tick: the host's zone entry goes `0xc492` -> `0xc000` - the card id bits zeroed, the
flags kept. `destroy_zone` is never called for 2555. `clear_zone_state` is never called for it. No pile write is
issued. And no GDScript in the project writes `0xc000` into a zone entry: the only occurrences are reads
(`duel_cmds.gd:338`, `duel_port_a.gd:973`, `duel_port_m.gd:1197`, plus a hash constant in `duel_port_k.gd`).

So the rewrite is the native engine's own battle resolution. That is a fact about the whole port, not about this
card: a port-side reader that only looks at the zone flags will see a card that was never removed.

THE SWEEP IS NOT WHAT KILLS THE HOST. It is what produces the Graveyard write for a host the native side has
already killed. Production is wrong-but-coherent - both cards end in a pile. Skipping the sweep makes it a
ghost: `gy=[2690]` and 2555 nowhere. Gating the sweep would take a coherent board and make it worse, which is
why the pending mark must never be written. It would also rest on a false premise: if the host is not destroyed
in the first place there is no pending destruction for the sweep to honour.

The fix therefore belongs where a true answer prevents the destruction instead of removing its bookkeeping:
`battle_indestructible` (`custom_duel_ops.gd`), the reader the battle ports consult before they commit
(`duel_port_f.gd:535/537`, `duel_port_m.gd:1328`). `union_battle_substitute` is that clause, keyed by
`UNION_BATTLE_SUBSTITUTE_IDS` with each card's printed text quoted beside its id.

Every conditional written on this row before fact 5 existed was written against a guessed site, and all
five of them failed for that reason. That is the row's lesson and it is the reason the row stops at the
measurement until the third path is named.
