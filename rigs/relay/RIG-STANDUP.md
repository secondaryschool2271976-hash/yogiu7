# Stand-up: the two-process online duel rig

Everything here is small text; the only large thing is the game data pack, which is rebuilt, not shipped.

## 1. Relay (port 8111)

`relay.js` is the relay as it was RUN tonight: its first line required the `ws` module by absolute
path (`/tmp/base/relay-server/node_modules/ws`), which is why it worked with no setup. That copy is
kept as `relay-as-run.js` for the record.

`relay.js` here is the same file with that one line changed to `require("ws")`, so it runs from any
directory:

    npm install                 # installs ws ^8.18.0, node >= 18 (ran on v22.23.5)
    node relay.js               # listens on 8111, no output on start

It is a single WebSocket server, no other dependencies, no database, no auth. Protocol: the client
sends `{type:"host"}` and gets `{type:"hosted", code}` (codes are `T1001`, `T1002`, ...); a second
client sends `{type:"join", code}` and both sides get `{type:"ready"}`; `{type:"ping"}` gets
`{type:"pong"}`; anything else is forwarded verbatim to the other peer in the room; a disconnect
sends `{type:"peer_left"}` to the peer. Binary frames are forwarded as binary.

## 2. Pointing the game at it

The client takes the relay URL as a probe argument and defaults to the local relay:

    --relay=ws://127.0.0.1:8111

`Lan.host_online(relay, "Host", game, "competitive")` and `Lan.join_online(relay, code, "Guest", ...)`
are what the probe calls (game/autoload/lan.gd). The host writes the room code to `--codefile=` and
the guest reads it, so the two processes pair without a human typing the code.

## 3. Data pack (not in this archive)

The duel scene needs the game data as a FOLDER, about 313 MB extracted. Source and extraction are in
`README.md` section 2; `extract.gd` does the extraction. Pass the folder as `--data=/tmp/data`.

## 4. Running the pair

Both processes must start inside ONE shell call - a backgrounded process dies when the call returns:

    node relay.js &
    sleep 1
    xvfb-run -a godot --path game res://tests/duel_harness/online_anim_trace.tscn -- \
        --role=host  --data=/tmp/data --relay=ws://127.0.0.1:8111 \
        --codefile=/tmp/onanim-room.txt --frames=175 --out=/tmp/run1 &
    sleep 8
    xvfb-run -a godot --path game res://tests/duel_harness/online_anim_trace.tscn -- \
        --role=guest --data=/tmp/data --relay=ws://127.0.0.1:8111 \
        --codefile=/tmp/onanim-room.txt --frames=175 --filler=531 --out=/tmp/run1

Godot 4.7.2 stable, Linux x86_64. Import the checkout once first:
`godot --headless --path game --import` (about 20 s). Software GL under xvfb runs about 7.5 fps,
so frame counts from this rig are not comparable to a 60 fps device: quote seconds.

Kill the relay with `pkill -f '^node /tmp/rela'` - a bare `pkill -f relay.js` matches and kills the
running shell call itself.

## 5. How this was proven (2026-12-10, the night it was written)

The portable `relay.js` was not assumed to work after the require line changed. It was copied to a
clean directory and run with only the ws module on NODE_PATH, then driven by a throwaway two-client
script:

    NODE_PATH=<dir with ws> node relay.js &
    # client A: {"type":"host"}  -> {"type":"hosted","code":"T1001","pool":""}
    # client B: {"type":"join","code":"T1001"} -> {"type":"ready","code":"T1001","opponent":"host"}
    # client A received                     -> {"type":"ready","code":"T1001","opponent":"guest"}

Relay printed "relay on 8111"; both peers got `ready` with the right opponent field; the client
exited 0. No other dependency, no database, no config file. If the relay is rebuilt, repeat exactly
that: host, join, ready on both sides, clean exit.
