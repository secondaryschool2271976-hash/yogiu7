# Why an online duel drops, measured 2026-12-20

Asked by the owner ("we are reviewing the connection that cuts, we look at the causes and try to
reduce them"), first pass only: nothing changed in the duel path, the counter below is the one code
change and it is measurement, not behaviour.

## What ends a duel mid-match (main, file:line)

- **There is no rejoin.** `normal_duel.gd:93`, `lan.gd:123`. Every mechanism below is therefore fatal.
- Ping every 10 s (`lan.gd:72`, sent at `:824-833`). Rx watchdog 35 s (`lan.gd:1021`).
- **The 35 s watchdog catches a dead relay and never a dead opponent**, because the stamp at
  `lan.gd:1011` is reset by every packet, including the pong to our own ping. This is the sentence
  that explains why nobody noticed for a month.
- Connect retry only while connecting: `lan.gd:962-964`, 3 attempts, 60 s deadline. Zero mid-duel retry.
- Opponent gone: relay `peer_left`, then a 10 s grace from the rival's last packet (`lan.gd:127`,
  `:1184-1206`, `normal_duel.gd:2394-2445`), then a forfeit win.
- Our own link gone: `normal_duel.gd:2262-2302` (`_show_transport_lost`).
- Duel clocks that end it from the player's seat: `core/online_turn_timer.gd:23-27` (turn 120 s,
  response 25 s, stall 130 s, prompt 100 s).
- **An unknown packet type ends the session** (`duel_port_f.gd:2347`), and a protocol mismatch is
  only a warning (`lan.gd` `_on_hello`), so a mixed-version night is one frame away from a drop.
- Android pause stops the loop (`game.gd:259-261`): no poll, no ping, no pong. No keep-screen-on
  anywhere in the project.
- Relay: room deleted on the first close of either seat (`server.js:1371-1400`), so a reconnect would
  have nothing to attach to. Heartbeat 15 s (`:161`, `:3459-3472`). maxPayload 64 KB (`:114`, `:2685`).

## Measured against the live relay (2026-12-20)

- **The relay has not restarted in 4.7 days** (uptimeSec 406,433 -> 406,530 across the morning), so a
  relay restart is not a cause in that window.
- Text ping RTT 16-21 ms; a binary frame round trip 14 ms.
- Opponent socket killed abruptly -> survivor got `peer_left` reason `disconnected` after **20.0 s**
  (two runs: 20,016 / 20,021 ms). Clean close -> **10.0 s**.
- Opponent frozen (no pong, no traffic) -> **no `peer_left` in 112 s, and zero ws ping frames reached
  the frozen client**. The relay's heartbeat is answered by the edge in front of it, so it cannot
  detect a dead player at all. The only thing that ends that duel is the 130 s stall clock.
- 65 s idle with 10 s pings: open. 65 s with no pings at all: also open.

## What was missing, and the counter that closes it

A dropped duel never reaches the result screen (`Game.lan_lost` -> `open_title`), so it wrote no row
anywhere: not the local match log (`online_service.gd:1054-1074`, no reason field), not the relay,
not `/health`. `NetLatencyTrace` is per-action latency, off by default, and has no drop line. "How
often does it drop" was unanswerable.

Now: `Lan.report_drop()` posts one row on the lost path of `_finish_close` (role, room, build, reason,
ms since pairing, packets sent and received, app focused), the stall clock posts
`reason=opponent_silent`, and the relay counts both by reason and by role on `/health` beside its own
`relayCloses`. Test: `relay-server/test/drop_report.test.js`.

## Parked, and why

Seat hold + rejoin on the relay (the structural fix) needs a relay release while the owner is testing,
so it waits. A "still here" heartbeat packet is the tempting shortcut and it is blocked by the trap
above: gate it on `peer_build` first, or it breaks mixed-version duels instead of fixing drops.
