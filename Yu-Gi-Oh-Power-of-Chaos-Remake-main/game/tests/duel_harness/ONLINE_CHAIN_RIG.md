# Online chain rig: the answer script (spec for the next window)

Base measured against: `bd96374`. Every online run must print its base; this rig does (`BASE commit=`).

## What is already proven (do not redo)

- Two real processes on the relay, real `normal_duel` scene on both, real room code and join.
  Relay: `cd relay-server && PORT=8099 node server.js`. Clients: `zz_online_chain_rig.tscn`.
- The rig prints on every change: chain count, dialogs, list pickers, visual mode, presenting,
  `executed`, turn, and the online clock (`paused`, `turn_left`).
- **A card plays online for real.** Guest pressed hand slot 3, Pot of Greed (internal id 1010),
  at (521,584); the chain counter went 0 -> 1 on the acting machine.
- **The hand hit path reads `_pointer_pos`, not the real mouse.** Setting `_pointer_pos` and
  `_press_bits = 0x200` is enough (`normal_duel.gd:1142`, `_hit_card(PointerGlide.hover(_pointer_pos))`).
  No mouse event, no warp. `_phase_hover()` is a separate case and is not covered by this.
- **The local hand is p=0 on BOTH machines**; the engine mirrors the peer into p=1. Pressing p=1 is
  pressing the rival's hand and is correctly refused by the engine. Gate plays on
  `CustomDuelOps.turn_player(d) == 0`, and press `DuelGeometry.hand(0, i, count)`.
- The chain stops at 1 and resolves back to 0 when one machine presses repeatedly. That is not a rig
  limit: an activation resolves before the next press. A long chain needs both players adding links
  inside one window.

## What the answer script has to do

1. **Know that it owes an answer.** `CustomDuelOps.chain_last_player(duel)` gives the player who put
   the last link on the chain; a machine that is not that player owes a response. `chain_depth(duel)`
   gives the depth. Print both every frame the window is open.
2. **Find the window.** Locally the engine's ask is `duel.dialog_open` (non-empty) or
   `duel.list_open` (non-empty, with a `type`). When the question comes from the peer it crosses as
   `NET_REQUEST_KIND` (`0xf0c4`) and lands in `net_req_in`, which is re-presented as its own prompt
   once the screen is free (measured earlier this session: deferred, not mis-attributed).
3. **Answer it.** `scene._answer_dialog(value)` closes a dialog; a list picker needs the index of the
   card in hand, which today the rig only logs. That path is the first thing to add.
4. **Add a link, not just accept.** With the window open, press the answering machine's own hand card
   with the proven pointer path. The engine consumes the press as the response link. Only press while
   a window is open and only when `chain_last_player(duel) != 0`; pressing outside a window just
   resolves an activation and resets the chain to 0 (measured).
5. **Report per link on both machines:** depth, who last added, whether a window is open on each side,
   `presenting`, the online clock (`paused`, `turn_left`), and any `net_fault`. A stall in his report
   would show as the clock stopping with a window open, not as the chain refusing.

## What this means for the player's report (record on the row)

A nine-link chain **cannot** be built by one player pressing repeatedly: every activation resolves and
the chain returns to 0. Nine links require both players adding links inside a single window, so his
board had real interactive responses on both sides. That narrows the freeze: it happened with two
machines actively chaining, which is exactly the shape this rig has to reproduce.

## Open, not measured

- The answer script itself.
- Any long chain online. No stall verdict exists yet.
- Whether the freeze is the presentation layer holding `_phase_gate` while the clock stops.
