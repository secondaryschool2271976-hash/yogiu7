# Named engine limits (things that are not defects, and the line that proves it)

A limit here is a behaviour of the engine we are emulating, or of the port's bridge to it, that a card of the
right shape will hit. It is not a bug: nothing is broken, and a patch that "fixes" it is usually a patch that
changes a resolution rule. The point of the list is that the next lane reading a card of that shape finds the
limit before writing a cell that cannot see it, or a fix that quietly redefines something.

Each entry: what the limit is, the mechanism with file:line, what it does NOT break, and what a fix would have to
take on.

**Every entry names the tree its line numbers were read on.** A number without its tree sends the reader to the
wrong function: this branch has moved under these entries more than once. Where another lane reported a different
number for the same site, the entry gives the number visible on the tree it names and says which file that is, so
the two readings can be told apart instead of averaged.

---

## 1. A Tribute-then-Summon places the summoned monster in the FIRST FREE zone, not the zone the Tribute vacated

**Read on.** branch `union-work`, tip `de6138e3` (`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`). The finding is the dead-cards lane's; the line numbers below are the ones visible on this tree.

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

**Read on.** branch `union-work`, tip `de6138e3` (`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`).

Measured 2026-12-09 on the Union substitution, and it is the reason the rule is not checked in a destroy handler.

`_m_battle_destroy` (`duel/core/duel_port_m.gd:1330`) removes the dying monster's equips, so the equip link
`{"0:5" -> target 0:0, card 2914}` is present at that function's entry and GONE by the 0x7a handler's step 3. A
guard placed at any destroy command handler is therefore structurally too late; it has to sit at the point that
decides the monster dead - `duel_port_m.gd:1337` for battle, `destroy_zone`'s equip block for the custom route.
The native effect route reaches neither of those two, and that is its own open item rather than something this
doc can cite a line for.

---

## 3. A zone flag cannot carry a "when it leaves the field" rider to the handler

**Read on.** branch `union-work`, tip `de6138e3` (`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`).

Measured 2026-12-09 on 3709. The engine ISSUES its removal message (0x79) and the caller clears the zone state
before the queue drains - `clear_zone_state` runs at `custom_duel_ops.gd:2657` inside `destroy_zone` and at
`duel_port_e.gd:144` inside `f54e250`. With a debug print in the handler, the zone carried
`banish_on_leave: true` when the revive armed it and the handler saw `{"spell_immune": false}` two frames later.

That is why the armed state is `CustomDuelOps.arm_banish_on_leave` - a per-(player, card id) counter that survives
the zone clear because it is keyed by card id and not by zone. A card of this shape whose rider is stored as a zone
flag will read correctly in the cell and fail in play.

---

## 4. A store with one visible writer looks unowned

**Read on.** branch `union-work`, tip `de6138e3` (`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`).

Not a code limit but the trap that produced two wrong readings in one night (2026-12-09 and 2026-12-10). Both times
the conclusion "nothing writes this, so every reader is dead" was wrong, and both times the writer was a named
helper rather than a literal:

- `union_equipped`: the visible writer is `custom_effects_monsters_2.gd:342` inside `_equip_monster_to` (the Black
  Metal Dragon / Red-Eyes path, five callers, none of them a Union monster's own action). The live writer for a real
  Union is `custom_effects_monsters_2.gd:1715`, inside the `UNION_PAIR_IDS` resolve block (`:1697-1715`), reached
  through `can_activate` at `:1155-1157`. A caller count of `_equip_monster_to` cannot see it.
- `banishes_on_leave`: the store is `bol_armed`, armed by `arm_banish_on_leave` - a named function, not a literal.

Before concluding a store has no writer, grep for the function that writes it.

---

## 5. `on_sent_to_gy` does not receive what kind of card sent the card

**Read on.** branch `union-work`, tip `de6138e3` (`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`). The finding is the dead-cards lane's; the line numbers below are the ones visible on this tree.

Found by the dead-cards lane, 2026-08-10 (GY hook), re-read here on the tree.

**The limit.** The hook that tells a card it was sent to the Graveyard carries the player, the card, where it came
from, and whether the opponent's effect did it. It does not carry what KIND of card sent it, so a clause worded
"sent to the GY by a Spell" or "by a monster effect" cannot be written against it.

**The mechanism.** `on_sent_to_gy(duel, p, cid, from_loc, opp_effect := false)` at
`custom_card_effects.gd:1361`, fanning out to `custom_effects_monsters_1.gd:2558` and
`custom_effects_monsters_2.gd:4019`. Callers: the direct call at `custom_duel_ops.gd:2324`, and the two port
callers at `duel_port_e.gd:164` (inside `f54de00`) and `joey_port_o.gd:65`. The fact itself already exists:
`effect_source` holds `"spell"` / `"trap"` / `""`, is set and cleared around each resolution in
`custom_card_effects.gd:480-501`, and is read today by the spell-immunity path in `custom_duel_ops.gd`. So the gap
is a parameter on three signatures and five call sites, not a missing key.

**What it does not break.** Every arm of the hook that exists today works: they gate on `from_loc`, `opp_effect`, or
the card's own identity, and none of them needs the source kind. The spell-immunity path that reads `effect_source`
directly also works. This is a limit on what a NEW clause can be built on.

---

## 6. `on_sent_to_gy` fires before the card reaches the Graveyard and before its zone is free

**Read on.** branch `union-work`, tip `de6138e3` (`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`).

Same lane, same hook. Narrowed by measurement: the primitive for this exists, and the limit is what happens when a
clause ignores it.

**The limit.** At hook time the card is not yet in the GY and its zone is not yet free. A free-zone test inside the
hook reads -1 when the sent card was the only monster on the field, and a "is it in the GY" test reads false.

**The mechanism.** The hook is called from `duel_port_e.gd:164` inside `f54de00`, before the write; the tree already
records the measurement in `custom_effects_monsters_2.gd`'s own comment on the 3709 arm (`grave_count=0` and
`find_pile_index_by_id` returning -1 at hook time). The route for a clause that needs the card in the GY is
`CustomDuelOps.defer_until_grave(duel, p, cid, cb)` (`custom_duel_ops.gd:282`), which parks the callback on a
`grave_wait` list, released by `run_grave_wait` (`:288`) when the card is actually there, with
`GRAVE_WAIT_MAX_TICKS = 240` (`:277`) so a callback whose card never lands cannot sit forever. Its own comment says
why one tick is not enough: a battle destroy occupies several engine ticks and the hook falls on the first one.
Three riders are in the tree today - 3141 (`custom_effects_monsters_2.gd:3877`), 2870 (`:3924`), 2903 (`:3947`).
**And `run_grave_wait` has exactly one call site, `custom_card_effects.gd:850`, inside `_on_phase_tick_inner`** - so
a deferred grave callback is released by a PHASE TICK, not by idling frames. A cell that defers and then idles will
never see the callback run.

**What it does not break.** Every arm that adds a card to the hand needs no zone and works correctly today, and the
arms that already ride `defer_until_grave` work today.

---

## 7. `after_queue` is immediate on yugi and deferred on joey, and yugi's deferred list is a different key

**Read on.** branch `union-work`, tip `de6138e3` (`Yu-Gi-Oh-Power-of-Chaos-Remake-main/game`).

**The limit.** `CustomDuelOps.after_queue(duel, then)` (`custom_duel_ops.gd:265`) calls `then` STRAIGHT AWAY on
core: the first two lines are `if not is_joey(duel): then.call(); return`. Only on joey does it append to a meta
list. So a lane that queues work through `after_queue` and expects it to run later gets that on joey and not on
yugi - and a cell green on yugi says nothing about the joey path, or the reverse.

**The mechanism.** `run_after_queue` (`:314`) sends non-joey to `_run_core_after_queue` (`:350`), which drains a meta
key called `after_queue_core` that `after_queue` never writes. `after_queue_core` has exactly one writer in the
tree - `special_summon_from_pile` at `:3335`, the tribute deferral - and one drain. Both `run_after_queue` and
`run_grave_wait` are called from exactly one place, `custom_card_effects.gd:850-851` inside `_on_phase_tick_inner`,
so every deferred path in this port is drained by a PHASE TICK and by nothing else.

**What it does not break.** Everything that rides the tribute deferral in `special_summon_from_pile` works on both
engines, and the joey-only queue works on joey. What it costs is any claim of the form "this is deferred, so it
happens after the act": on yugi there is no deferral to appeal to unless the queue is the engine's own command queue
(`core_queue_busy`, `:345`), which is processed on the phase tick.

**Correction, measured 2026-12-10 on Liquid Soldier 3271 after this entry was first written.** The optional-effect
ask opens inside the act's own resolution (`resolution_seq=1`) and its dialog is OPEN when the act returns. The
window is not closed there. What is empty at the act return is `ui_pending`, and reading that field is what makes a
window with a live question in it look closed. A phase tick inside the boundary can answer the dialog it finds, and
the deferred lists above are drained by nothing but that tick.

## A monster parked in a Spell/Trap zone changes a monster-zone destroy, link or no link

Measured 2026-12-12 while building the union-substitution NEG arms (2915/2939/2941 and then the five remaining
battle-list unions). With a union card sitting UNEQUIPPED in zone 5, the host monster in zone 0 SURVIVED the
battle-destroy record call. The natural explanation - "the link is still there" - was tested and is wrong: the equip
link was moved to a second monster, the union stayed in zone 5, and the host SURVIVED AGAIN. Two different boards, one
thing in common: a monster in an S/T zone.

**What it costs.** A control that leaves a spare union (or any monster) in an S/T zone is not a clean control for a
monster-zone destroy - the destroy answers differently with that card on the board. The working NEG takes the union
off the board entirely (into the hand) and lets the host die alone. This is the instrument rule one level deeper: it is
not enough to keep the same CARD, the same card has to be in a place the engine does not react to.

**Not established here:** WHY. Nothing on this row instrumented the S/T-zone path; the two runs above are behaviour,
not a mechanism. Whoever needs the mechanism should instrument the destroy at `_m_battle_destroy` with a card in zone 5
before claiming a cause.

