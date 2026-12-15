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

## Reports and bans (the in-game moderation panel)

A player can report any chat message he can see. The report carries a copy of the words, because chat
rows are trimmed and duel chat is never stored at all, plus the id of the reported player.

Storage: a `reports` table (Postgres) or a `reports` array in the JSON store, capped at 2,000 rows.
Both players' names and ids are written at report time, so a later rename does not rewrite history,
and the table has no foreign key on purpose: a report is evidence and outlives the account it names.

**Verified or not.** The relay answers that itself rather than trusting the client:
- `global` / `dm`: the stored row for the message id must carry this sender and this body. A DM report
  also has to come from the receiving side. Verified only when all of that holds, with the reason
  written down when it does not (`message_not_stored`, `sender_mismatch`, `body_mismatch`, ...).
- `duel`: never verified (`duel_chat_not_stored`). Duel chat is a packet between the two clients.
The panel shows which is which, because banning on an unverified report is how a moderation system
gets a reputation.

**Bans** are a separate record from the challenge ladder's counters (`banned_until`,
`ban_permanent`, `ban_reason`, `banned_at` on the player). They are enforced everywhere he could act, and a
banned player is refused there whether or not he reinstalls: `chat_global_send`, `chat_dm_send`,
`invite_duel` (as sender and as target), `matchmaking_join` (so he is never paired with someone he
cannot then play), and both room seats (`host` and `join`). `presence_ok`
carries the ban so a client that just launched can say so before he tries anything.

**The passcode.** `REPORTS_PASSCODE` if it is set, otherwise `ADMIN_PASSCODE`, so the section opens with
the passcode the owner already has; `REPORTS_PASSCODE` is an override for the day he wants a separate
one, and setting it is a pure config change. What either one buys is a token scoped to reports and bans
and nothing else: it is refused by every `/api/admin` route, so the game never holds the gift codes or
the notification admin. Both unset means the panel is closed (503, `reportsConfigured: false`). The
login has its own bucket at 20 attempts per address per five minutes, tighter than the shared 40, so it
is never the cheaper door to the same passcode.

**Routes**, all behind a token from `POST /api/reports/login` (an admin token is accepted too, so the
web panel can read the same list):

| route | what it does |
| --- | --- |
| `GET /api/reports/status` | `{configured}` - whether a reports passcode is set |
| `POST /api/reports/login` | `{passcode}` -> `{token}`, scope `reports` only, 12 h |
| `GET /api/reports/list?status=open\|handled\|all` | the list, each row with `repeatCount` and both players' current ban |
| `POST /api/reports/:id/action` | `{action:"dismiss"}` or `{action:"ban", target:"reported"\|"reporter", duration:"1d"\|"2d"\|"3d"\|"5d"\|"7d"\|"permanent"}` |
| `GET/POST /api/reports/players/:id/ban` | read, place (`duration`), or lift (`{clear:true}`) a ban directly |

The client sends a report over the socket as `{type:"report_send", surface:"global"|"dm"|"duel",
reportedId, messageId, body}` and gets `report_ok` or `report_error`.

Tests: `cd relay-server && node --test test/reports.test.js` - twelve cells that start the relay and
drive it over the wire, including the red side of every one (they all fail against the server without
this change).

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
