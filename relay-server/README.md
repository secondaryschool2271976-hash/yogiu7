# Power of Chaos — Online Platform & Relay Server (Render)

Full online backend for **Yu-Gi-Oh! Power of Chaos Remake**:
- Player accounts (Guest with permanent 6-digit Player ID, Username + Password, and Google Sign-In)
- Persistent player profiles & card collection showcase (all owned cards + counts + stats)
- Player directory, search by Player ID, friend requests, friends list, and live online status
- Direct duel invitations + 6-digit room-code WebSocket duel relay

## Render Configuration
- **Root Directory**: `relay-server`
- **Build Command**: `npm install`
- **Start Command**: `npm start`
- **Health Check Path**: `/health`

### Optional Environment Variables (in Render Dashboard → Environment)
1. **Permanent Database (Recommended)**: Add `DATABASE_URL` from a free PostgreSQL database (Render Postgres, Neon, or Supabase) so player accounts, IDs, cards, and friends never reset when Render redeploys. *(Without `DATABASE_URL`, it automatically uses local JSON storage.)*
2. **Google Sign-In**: Add `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` (Web OAuth Client with redirect URI `https://poc-online-relay.onrender.com/auth/google/callback`) and `PUBLIC_BASE_URL=https://poc-online-relay.onrender.com`.
3. **Stable Login Sessions**: Add `SESSION_SECRET` (any long random string) so player tokens remain valid across server restarts.

## Spectators

A match can be watched. Watching is on for every room by default and the host can switch it off for
their own match. A spectator gets the same public snapshot the host emits (`0xfe10`, `PublicView` on
the client) and nothing else: no hands, no face-down cards, no deck order, no chat.

Two rules live in the relay because the relay is the only place that can enforce them:

1. **The snapshot never reaches a player.** `0xfe10` from the host goes to the room's spectators and
   nowhere else. A player client ends its session on a packet type it does not know
   (`duel_port_f.gd:2112`), so one misrouted frame would kill the match it was meant to let someone
   watch.
2. **A spectator's socket is not a player's.** A spectator cannot send a binary frame (it is dropped
   unread), and a spectator disconnecting never touches the room, the players or the match.

Control messages, all JSON:

| from | message | answer |
| --- | --- | --- |
| spectator | `{type:"watch", code, name}` | `{type:"watching", code, game, host, guest, live, count}`, then the current board as a binary `0xfe10` frame when the match is live |
| spectator | `{type:"unwatch"}` | `{type:"watch_ended", reason}` |
| anyone | `{type:"watch_list"}` | `{type:"watch_list", matches:[{code, game, pool, host, guest, watchers, startedAt}]}`, live and watchable rooms only |
| host | `{type:"set_watchable", watchable:false}` | `{type:"watchable", watchable}`; attached spectators get `watch_ended` with reason `watch_disabled` |
| host | - | `{type:"watch_attached", count}` whenever the spectator count changes; `count:0` closes the emitter |

The wire byte order matters: the client writes the type with Godot's `encode_u16`, which is
little-endian, so `0xfe10` arrives as the bytes `10 fe`. The relay matches those bytes.

Tests: `cd relay-server && node --test test/spectator_seat.test.js` drives a real relay with two
players and three spectators. Both rules above have an assertion that fails if they break.

## Tests that drive a real relay

Every suite in `test/` spawns `server.js` on a port of its own and talks to it over HTTP, so each one
proves its subject started before any assertion counts: `test.before` polls `/health` and throws
"relay did not start" instead of letting assertions run against nothing. A suite that cannot start
its subject reports red, not green - a run that never opened a socket and still printed `# pass`
would be worse than no run at all.

`server.js` needs its dependencies present (`npm install`, or a link to a tree that has them). With
`node_modules` missing the process dies at require time, every socket test fails at startup, and
that reads as a broken feature when it is a broken checkout. Read the suite's own startup line
before reading any count.
