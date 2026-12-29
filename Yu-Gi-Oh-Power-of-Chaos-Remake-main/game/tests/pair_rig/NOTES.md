# Pair rig — state as of 29 Dec, 11:27

## What exists now
- `stub_relay.py` — WebSocket relay, Python stdlib only (hand-rolled handshake + framing). The shipped
  relay (`relay-server/server.js`) cannot run here: no `node_modules`, and it needs `ws` + `pg` + a
  Postgres database. So the stub is mandatory, not a shortcut. It speaks only what `autoload/lan.gd`
  uses: `host`→`hosted{code}`, `join{code}`→`ready{code,pool,opponent,opponentId}` to both, `ping`→`pong`,
  `peer_left` on disconnect, and verbatim binary forwarding once paired. It logs a relayed-frame counter.
- `run_pair_stub.sh <tag> <frames> [net_client args...]` — starts the stub on 8099, runs
  `tests/duel_harness/net_client.tscn` as host then guest, both through `xvfb-run`, waits, prints the
  stub log plus pairing lines from both client logs. Logs: `/tmp/pair-<tag>-{host,guest}.log`,
  `/tmp/pair-stub-<tag>.log`. Do NOT `pkill -f` a pattern that appears in the invoking command line:
  that killed the whole call twice (the heredoc text matched).

## Measured, tag p2, scenario link (Dragon 2907 / trap 1027 / card 2971, mode hand, answer_host=1)
- Stub: `room R001 hosted by 'Host'`, `room R001 paired: 'Host' + 'Guest'`.
- Both clients: `duel started` (guest 23.9 s, host 26.9 s after launch).
- Relay totals: `host->guest 2 frames 53 bytes, guest->host 1 frames 46 bytes`.
- Host: `my turn #1 starts f=0 turnw=0000`, then one `watch f=0 ... turnw=0001` at 27277 ms, then
  nothing for the rest of the run.
- Guest: `frame 50/100/299 ok=false rx=1 rtt=-1 turnbyte=10 hand0=0 hand1=0 deck0=45 dialog={  }`.

## Where it stalls
`ok` is `duel.frame()`'s return. The guest is the non-turn side, so `ok=false` there is expected while it
waits. The host stops inside its first frame (only one line after `f=0`) and never reaches `f=100`, so the
first frame of the duel is where the pair rig dies. Next: instrument the host around `duel.frame()` and
`_watch()` (enter/exit prints, and what `duel.frame()` blocks on) rather than guessing.

## Practical numbers
~24–27 s from launch to `duel started`, ~6 fps under llvmpipe with two clients, so a 300-frame scenario
needs ~50–70 s per client. Size frame budgets and `CLIENT_TIMEOUT` accordingly (default 75 worked).

## The stall, named 29 Dec (this box)
`nproc` here is 1. Two llvmpipe Godot clients share one core, so a single `duel.frame()` call on the guest
measured 45 s (22626 -> 67594 ms) while the host's own frames cost ~1.5 s each. Every layer on that path is
a non-blocking poll - `CustomDuelOps.net_wait_tick` (custom_duel_ops.gd:7873, returns true while waiting at
7906), `Lan.receive()` -> `_poll()` -> `_ws.poll()` (autoload/lan.gd:739), `DuelPort._net_receive` ->
`net.receive()` (duel_port_f.gd:403) - and `NET_REQUEST_TIMEOUT_MS` is 90000, not 45000. A call that
neither blocks nor computes cannot take 45 s unless the process is not scheduled: this is starvation, not
the game and not the transport. Run the pair on a box with more than one core before reading any per-frame
timing as a defect.
