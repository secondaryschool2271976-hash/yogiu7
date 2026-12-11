# Lane: online branches vs the shipping line (2026-12-09)

Lane: online audit. Base: `notes/coin-call-hero-audit` (`cd955421`). Shipping line compared against:
`origin/build-135` = **`d1d791c4`**. Nothing here is published, merged or pushed to `main`/`build-135`.

Environment (measured): Godot `4.7.2.stable.official.ed1daf0bf` from `godot-builds`; data pack
`YU_GI_OH_DATA.pck` 307,552,788 bytes (MediaFire `640fin16327b9l3`), mounted with
`ProjectSettings.load_resource_pack` and copied to `/tmp/rig/data`;
`common/bin/card_id.bin` md5 `00129527721aa4f71e1d8e5e519029f9` and
`common/duel/yugi_image.bin` md5 `e7c4a51257d1382cf6342e4c1aae3e8d` (the pack NOTES section 11.10 calls
correct). `godot --headless --path game --import` = 18 s. Node v22.23.5, npm 10.9.9,
`ws` 8.23.0 + `pg` 8.23.1 installed from `relay-server/package-lock.json` (15 packages, 0.5 s).
Every row below says **measured** with the command that produced it, or **not measured** and why.

## 1. Branch by branch against `build-135`

All five online branches are ancestors of `build-135` (`git merge-base --is-ancestor` = YES for each),
so "merged" is true. Merged is not the same as "the change is still there", so each one was checked by
content.

| branch | tip | merged in | what it changed | still on the line? |
| --- | --- | --- | --- | --- |
| `net-engine` | `683b8d6b` | `e99e4f06` (PR #81) | online Joey engine ticks 4x while commands are queued | **yes, verbatim.** `net_burst()` at `scenes/duel/joey_presentation_adapter.gd:483`, used at `scenes/duel/normal_duel.gd:460-463` (`engine_scale`). Reverse-applies clean on `d1d791c4`; `git log -S net_burst` shows no later commit. |
| `net-fast` | `2903137a` | `7c7ae67e` (PR #80) | `net_fast` flag, `NET_FAST_FACTOR` 8.0, `NET_FAST_MODES`, field-resync thresholds 30/4 | **flag and thresholds yes, the 8x no.** `duel_presentation.gd:22-25` keeps `net_fast`/`NET_FAST_MODES`; the resync cuts are at `:1822` (`30 if net_fast else 600`) and `:1852` (`4 else 90`). `NET_FAST_FACTOR` is **1.0** now, walked back on purpose twice: `3c67d825` (8 -> 3) and `d1132723` (3 -> 1, "draws/flips/moves/summons back to native speed", effects/chain/confirm stay `NET_EFFECT_RATE` 4.0). This is a design change, not a regression, but it means "net-fast is merged" does not mean "online animations run 8x". |
| `net-prompts` | `eab81f0b` | `f5cd5c36` (PR #65) | 0xf0c4 "ask the opponent" request + 0xf0c0 answer, 90 s timeout, `net_remote_auto` test switch, Joey/remote `ask_pile_card`, `has_attacked`, god-card fixes | **yes.** `custom_duel_ops.gd:5499-5648` (`NET_REQUEST_KIND`, `net_send_request`, `net_req_receive`, `net_req_tick`, called from `net_wait_tick` at `:5648`), dispatch at `duel_port_f.gd:311`, `has_attacked` at `:6240`. `tests/net_req_cancel_flag_test` green (6 checks). |
| `online-speed-fixes` | `3f5aa432` | `808d6d69` (PR #86) | connect auto-retry (3 attempts, 2 s), click buffering, `net_fast` in all games | **yes.** `lan.gd:939` `_retry_ws_connect` used at `:972` and `:1017`; `normal_duel.gd:24` `PRESS_BUFFER_MS := 1000` used at `:527`; `normal_duel.gd:367-369` sets `_visual.net_fast = true` for every network duel. |
| `fix-online-duel-timer` | `386934a6` | `3505407e` (PR #4) | `core/online_turn_timer.gd`, scene wiring, unit test | **yes.** `online_turn_timer.gd` + `tests/online_turn_timer_test.gd` on the line, and the test is green there (section 3). |
| `tests/online-regression` | `6f6db694` | **not merged** | two-client rig: `net_client.gd` (675 lines), `net_client.tscn`, `online_regression.sh`, `run_online_pair.sh`, `st_650_apply.json`, `st_attack_650pick.json` | **no.** Not on the line. Its commit message says it "needs unmerged patches 0010/0011"; that prerequisite is **stale**: `9fc4c54f` on `build-135` mirrors the attacker's battle record to the defender (`battle_lo`, in `NET_FLAG_KEYS` at `custom_duel_ops.gd:4665`, handled at `:5146`) and reveals the hand-activated equip id (op 9). So the rig only needs a re-cut and a first run; nothing blocks it but the rebase. **Not measured:** I did not run the two-client rig. |
| `lane/anticheat-design` | `01ee25b8` | **not merged** | docs only: 7 files, 1,089 lines (`docs/anticheat/`), parked by the owner 5 Dec | **no, and both patches are stale.** `relay-gate.patch` fails `git apply --check` on `d1d791c4` at `relay-server/db.js:48`; `client-gate.patch` fails in all four of its files. They applied on `7b590da`. Re-cut needed before any of it can be used. |

## 2. NOTES section 1, item by item

**Item 1 — "the spectator relay returns 4/4 fail because `ws`/`pg` are not installed. Unconfirmed: the
environment, not the code."** Resolved. With `ws`/`pg` installed the suite is green on `build-135`
(**measured**):

| file | result |
| --- | --- |
| `node --test test/spectator_seat.test.js` | **4/4 pass** (3.7 s) — this is the "4/4" in NOTES |
| `node --test test/collection_sync.test.js` | 2/2 pass |
| `node --test test/ranked_match.test.js` | 20/20 pass |
| `npm test` (after this lane's script change) | **26/26 pass, 0 fail, 4.5 s** |

The old note was right that it was the environment: no test failed on its assertions, they failed on
`Cannot find module 'ws'`/`'pg'`.

**New defect found while closing it.** `node --test` with no path argument also sweeps
`test/live_pair.js`, which is not a test: it starts a relay, prints `URL=…`/`ROOM=…` and never exits.
**Measured:** the command was still running at 110 s having reported only the two `collection_sync`
subtests, then printed `URL=ws://127.0.0.1:44313` / `ROOM=549679`. So "run the relay tests" from the
folder hangs, which is how a suite that is green gets read as broken. Fixed in `06eacd90` by adding
`"test": "node --test test/*.test.js"` to `relay-server/package.json`; `npm test` is now 26/26 in 4.5 s.

**Item 2 — "any green on the relay must come from a working test suite, not from an audit that says
the files are allowed."** The rule now has a working suite behind it: 26/26 measured above. Nothing in
this lane reports green from an audit.

## 3. Godot-side online tests on the shipping line (**measured**, Godot 4.7.2, `xvfb-run -a`, `--data=/tmp/rig/data` where needed)

Green on `build-135`:

| test | result |
| --- | --- |
| `online_turn_timer_test` | 40 checks, all pass, exit 0 |
| `net_req_cancel_flag_test` | 6 checks OK (0xf0c4 trailer, old and new receiver) |
| `anim_pace_test` | PASS |
| `netflash_test` | PASS, fails=0 |
| `net_pipeline_seq_test` | 17 checks, 0 failed |
| `net_resolve_gate_test` | ok |
| `net_turn_norm_gate` | 8 cases, 0 failures (its own words: "arithmetic half only - the echo half is NOT covered") |
| `net_trace_setting_test` | fails=0 |
| `online_dump_flush_test` | 0 failed |
| `lan_gate_test` | 12 checks, **0 fails** — but only with `--data`; without it the same run reads 15 checks with 3 `join_*_prompt_shown` failures, i.e. the data-less path is a different test, not a product bug |

Red on `build-135`, and fixed in this lane:

- `net_pacing_rate_test`: **2 of 29 checks FAIL** on `d1d791c4` ("online move = 0.48, want 0.80" and
  "active move, pending card_effect = 0.48, want 0.80"). The code is right and the test was stale: the
  duel scene multiplies the online frame delta by `ONLINE_MOVE_DELTA` 1.65 (`normal_duel.gd:438`,
  `vis_delta := _delta * (1.65 if _lan else 1.0)`), so the presentation divides the move scale by the
  same constant to cancel it, and the wall-clock speed is the offline one. `anim_pace_test` already
  modelled that; `net_pacing_rate_test` did not. Fixed in `06eacd90` by expecting the cancelled scale
  and adding the wall-clock product as the real assertion.
  - After: **38 checks, 0 failed, PASS, exit 0** (same binary, same tree).
  - Red control: with `clock_scale_for(online, …, "move")` forced to `1.0`, the same fixed test reads
    **4 failures** ("wall-clock vs offline = 1.65, want 0.80"), exit 1. So the fixed test still catches
    the rule being broken.

Not measured, and why:

- `net_pipeline_gate_test`: it is a post-processing gate that needs `--log=`, `--control=` and
  `--peers=` from a two-peer rig run. With no arguments it prints two meaningless FAILs
  ("no measured action in  or ", "no command was sent while an ack was still in flight"). **Not a red
  on the product**; nothing measured about the pipeline gate either.
- `online_room_gate_test`: needs a live relay. On `build-135` with `--data` it reads 20 of 30 checks
  failed, needs 39, and the room never opens (`lan_state=CLOSED`), with `Invalid URL scheme: 'ws://'`
  from `online_service.gd:508` — the hub's fetch, not the gate. Unmeasured until a local relay and a
  real `relay_url` are wired.

## 4. What is genuinely undone online

1. **The two-client online regression rig is not on the shipping line** (`tests/online-regression`,
   `6f6db694`). Its blockers are gone (0011 landed as `9fc4c54f`), so this is a re-cut plus a first
   run, not new work. Until it runs, no online card behaviour has a two-client measurement.
2. **Anti-cheat is parked and its patches no longer apply.** `docs/anticheat/` is documentation only;
   `relay-gate.patch` and `client-gate.patch` both fail `git apply --check` on `d1d791c4`. Behind that
   sit the ranked identity gate, bans, the move-packet envelope and the Step 6 reply validation.
3. **The hole the parked gate was written for is still open on the line** (read in
   `relay-server/server.js`, `build-135`): `host` (`:2106`) and `join` (`:2215`) take
   `ws._presenceId || verifyToken(token)`, so a client with no valid token carries on with a null
   player and can host or join a `competitive` room; the only competitive checks at `:2118`/`:2214`
   are the `allCardsUnlocked` flag. There is no `authProvider` gate anywhere. Ranked is not
   identity-bound today. (Code read, not measured by playing a duel.)
4. **`net-engine`'s Joey 4x burst has no cell.** The code is on the line, and no harness cell measures
   the online Joey tick burst. Unmeasured, not "fixed".
5. **Not undone, decided:** the `net-fast` 8x is gone from the line on purpose (`d1132723`). Anyone
   comparing branches will read that as a lost fix; it is a decision, and the flag plus the faster
   field resync are what remain of that branch.

## 5. Commits on this lane

- `06eacd90` — `tests/online`: `net_pacing_rate_test` expects the move scale after the scene's 1.65
  online delta (2/29 FAIL -> 38/38 PASS, red control 4 FAILs); `relay-server`: `npm test` runs the
  `.test.js` files so it does not hang on `test/live_pair.js` (26/26 in 4.5 s).
- this file.
