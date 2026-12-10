# The online duel timer: rig, traps, and what it measured

## Timer rig: two full clients, the real duel scene, no input (proven 2026-12-09)

The online turn timer lives in `scenes/duel/normal_duel.gd` (`_step_online_timer`), so the headless harness
cannot see it: the harness drives `Duel` directly and never builds the scene. The timer is proven headless at
the rule level (`tests/online_turn_timer_test.gd`), and at the wire level only with this rig.

- Driver: `game/tests/duel_harness/timer_pair.gd` / `.tscn`. It connects through the real `Lan` autoload, then
  builds the real scene exactly as `net_client.gd --rig=scene` does (`Game.duel_mode = 3`, `Game.lan_*_deck`,
  `Game.lan_seed`, `load("res://scenes/duel/normal_duel.gd").new(game, 1 if host else 0)`), and then presses
  nothing. Two idle clients is the reported condition.
- Every 2 s it prints one line per client: turn byte, winner, LP, `Lan.state`, `Lan.received_packets`,
  `peer_forfeited`, `peer_left_reason`, the scene's `_finished`/`_forfeit_handled`/`_text`, and the timer's own
  fields (`turn_left`, `opponent_turn_left`, `turn_owner`, `auto_ending`, `auto_ends`, `opponent_auto_ends`,
  `local_conceded`, `opponent_conceded`, `draw`, `stall_elapsed`, `wait_stuck`, `opponent_stalled`).

```
# one-time per box: Godot 4.7.2 + the data pack, as above; npm install once in relay-server
cd Yu-Gi-Oh-Power-of-Chaos-Remake-main && /path/Godot --headless --path game --import
(cd relay-server && PORT=8111 setsid nohup node server.js > /tmp/relay.log 2>&1 &)
G=/path/Godot; rm -f /tmp/tp-room.txt
setsid nohup $G --headless --path game res://tests/duel_harness/timer_pair.tscn -- --role=host \
  --data=$HOME/data2 --relay=ws://127.0.0.1:8111 --codefile=/tmp/tp-room.txt --seconds=580 > /tmp/h.log 2>&1 &
sleep 4
setsid nohup $G --headless --path game res://tests/duel_harness/timer_pair.tscn -- --role=guest \
  --data=$HOME/data2 --relay=ws://127.0.0.1:8111 --codefile=/tmp/tp-room.txt --seconds=560 > /tmp/g.log 2>&1 &
```

- The guest moves first, so an idle guest is the one whose clock expires first.
- `--freeze_at=SEC [--freeze_for=SEC]` stops the SCENE on that client (no engine step, no timer, no packet)
  while the `Lan` autoload keeps polling and pinging. That is a player who is connected, waiting, and sending
  nothing. Do not freeze with `Engine.time_scale = 0`: that also stops `Lan._process`, so the ping clock stops,
  the peer's socket goes quiet, and the peer declares `local_timeout` before any timer outcome can happen.
- Budget wall clock, not frames: the turn is 120 s and the stall 130 s, so one auto-end cycle is 2 minutes and a
  two-sided run needs 8-10 minutes. `--seconds` is wall clock.
- **Run one Godot job at a time on a 2 GB box.** A starved client stops sending, the other one hits the 35 s
  socket timeout (`lan.gd:985-990`, `peer_left_reason = "local_timeout"`), and the duel ends with no winner
  ("Duel ended: draw") instead of exercising the timer. That is what a starved run looks like in the log: the
  clock columns freeze and then one side reports `left=local_timeout finished=true`.
- Worktrees do not belong in `/tmp` on this box: `/tmp` is wiped between sessions, which is what cost the
  earlier timer lane its rig. Clone or worktree under the workspace and re-run `--import` per checkout.

## What this pair cannot measure

- **The prompt-grace arm of the concession.** `PROMPT_GRACE_SEC` (100 s, `core/online_turn_timer.gd`)
  only counts while `turn_owner == 1` and a local prompt is open, so it needs a side holding an open
  window on the opponent's turn. A pair where both clients idle never opens one: the idle side reaches
  zero on its own clock and concedes through `must_concede()` (`auto_fail`), and the run prints the same
  `FORFEIT reason=timeout` line as the grace arm would. Separating the two arms needs a fixture that
  opens a prompt and holds it, which is the online-hang lane's instrument, not this pair.
- **A screen-level fix.** A probe proves a function; only a run proves the screen, because the notice,
  the band and the result panel are three different layers. When a change lands on the end-of-duel
  screen, re-run this pair and read the text in both screenshots rather than trusting the probe. That is
  how the loss notice went from "Points: 0 (+0)" to "Points: 0" (59cd750c) and how the timeout band was
  placed at the bottom, under the replay prompt, instead of behind the points notice.
