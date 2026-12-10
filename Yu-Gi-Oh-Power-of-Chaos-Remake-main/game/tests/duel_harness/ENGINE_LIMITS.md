# Named engine limits (things that are not defects, and the line that proves it)

A limit here is a behaviour of the engine we are emulating, or of the port's bridge to it, that a card of the
right shape will hit. It is not a bug: nothing is broken, and a patch that "fixes" it is usually a patch that
changes a resolution rule. The point of the list is that the next lane reading a card of that shape finds the
limit before writing a cell that cannot see it, or a fix that quietly redefines something.

Each entry: what the limit is, the mechanism with file:line, what it does NOT break, and what a fix would have to
take on.

---

## 1. A Tribute-then-Summon places the summoned monster in the FIRST FREE zone, not the zone the Tribute vacated

Found and measured by the dead-cards lane while fixing Neo Space Connector (3293), 2026-12-10.

**The limit.** A card that tributes a monster and then summons takes the first free monster zone. It does not take
the zone the Tribute just freed, and it does not ask which zone the player wants. In the real game the player picks
the zone.

**The mechanism.** `tribute_zone` (`duel/core/custom_duel_ops.gd:3139`) does not release the zone. It calls the
engine's tribute command (`duel.f54ea40(p, z)` on yugi, the `f577b90`/`f577b30` pair on joey), clears the port's own
zone flags with `clear_zone_state`, and logs the send - but the engine's zone word keeps the tributed card until its
command queue drains. `monster_zone_usable` (`:1214`) is `zone_idx(duel, p, z) != 0` plus the engine's lock test
(`f543260` yugi, `f569f70` joey), so during that window the freed zone reads NOT usable. `forced_z` cannot rescue it
either: `special_summon_from_pile` (`:3315`) takes `forced_z` only when `monster_zone_usable(forced_z)` is true
(`:3345`), and it is false exactly then, so the call falls through to `free_monster_zone`. `special_summon_by_id`
has the same gate at `:3436`.

**What it does not break.** A Tribute that frees the LAST zone still summons. `special_summon_from_pile` defers
through `after_queue` when `free_monster_zone(duel, target_p) < 0` AND `core_tribute_pending(duel, target_p)`
(`:3331`), and `core_tribute_pending` (`:341`) is a real measurement of the window rather than a guess: it scans the
five zones for the engine's pending-tribute bit (`DuelMem.zone + 0x90 & 4`). So the summon happens a frame later,
in the right zone, when there is only one zone it could be.

**What a fix would have to take on.** Placement only, and it is the command queue. Until the queue is owned, a cell
that asserts a specific zone after a Tribute-then-Summon is asserting the first free zone, and a cell written
against "the zone the tribute freed" will fail on a card that works.

---

## 2. On the destroy routes, the state a rule needs can be gone before the command handler runs

Measured 2026-12-09 on the Union substitution, and it is the reason the rule is not checked in a destroy handler.

`_m_battle_destroy` (`duel/core/duel_port_m.gd:1330`) removes the dying monster's equips, so the equip link
`{"0:5" -> target 0:0, card 2914}` is present at that function's entry and GONE by the 0x7a handler's step 3. A
guard placed at any destroy command handler is therefore structurally too late; it has to sit at the point that
decides the monster dead - `duel_port_m.gd:1337` for battle, `destroy_zone`'s equip block for the custom route.
The native effect route reaches neither of those two, and that is its own open item rather than something this
doc can cite a line for.

---

## 3. A zone flag cannot carry a "when it leaves the field" rider to the handler

Measured 2026-12-09 on 3709. The engine ISSUES its removal message (0x79) and the caller clears the zone state
before the queue drains - `clear_zone_state` runs at `custom_duel_ops.gd:2657` inside `destroy_zone` and at
`duel_port_e.gd:144` inside `f54e250`. With a debug print in the handler, the zone carried
`banish_on_leave: true` when the revive armed it and the handler saw `{"spell_immune": false}` two frames later.

That is why the armed state is `CustomDuelOps.arm_banish_on_leave` - a per-(player, card id) counter that survives
the zone clear because it is keyed by card id and not by zone. A card of this shape whose rider is stored as a zone
flag will read correctly in the cell and fail in play.

---

## 4. A store with one visible writer looks unowned

Not a code limit but the trap that produced two wrong readings in one night (2026-12-09 and 2026-12-10). Both times
the conclusion "nothing writes this, so every reader is dead" was wrong, and both times the writer was a named
helper rather than a literal:

- `union_equipped`: the visible writer is `custom_effects_monsters_2.gd:342` inside `_equip_monster_to` (the Black
  Metal Dragon / Red-Eyes path, five callers, none of them a Union monster's own action). The live writer for a real
  Union is `custom_effects_monsters_2.gd:1715`, inside the `UNION_PAIR_IDS` resolve block (`:1697-1715`), reached
  through `can_activate` at `:1155-1157`. A caller count of `_equip_monster_to` cannot see it.
- `banishes_on_leave`: the store is `bol_armed`, armed by `arm_banish_on_leave` - a named function, not a literal.

Before concluding a store has no writer, grep for the function that writes it.
