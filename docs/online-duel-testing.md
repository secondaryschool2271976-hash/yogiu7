# Testing online duels without the user

When an online problem is reported (a card does nothing online, a prompt is missing, the two screens disagree), reproduce it
with the headless harness first. Do not ask the user to test before the receiver-level repro and the patched run are done.
This file records what was actually run and what is not proven.

## Standing rule for card fixes (from the project owner)

Every card fix must be actually tested after it is made, not only parse-checked. Test it in 5 modes, in this order:
1. Joey, 2. Yugi, 3. Kaiba, 4. Online, 5. the Test screen. Report for each mode whether it was run, how (harness scenario,
full client, or not possible in the environment) and the result. The harness covers parts of modes 1, 2, 3 and 4 at the
rules/receiver level only (see "Not proven"); the Test screen needs the real UI.

## Setup (proven)

- Godot 4.7.2 stable, linux x86_64: `https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip`
- Game data: the pack linked in the root README (`YU_GI_OH_DATA.pck`, MediaFire page, about 307 MB). Resolve the page's
  `download*.mediafire.com/.../YU_GI_OH_DATA.pck` link and fetch it with curl. The pack starts with `GDPC` and holds
  `res://data/` with `inventory.json` (yugi, kaiba, joey; 1114 cards), `common/bin/card_id|card_intid|card_prop|card_pack|card_pass.bin`
  and `common/duel/yugi_image.bin|kaiba_image.bin|joey_image.bin`. That is everything the harness needs.
- The harness wants a folder, not a pack. Extract the non-media files (about 17 MB; skip .webp and audio) with a small script
  run through Godot (`ProjectSettings.load_resource_pack(pck, false)`, then copy each file under `res://data` to disk with
  `FileAccess`). Use `path.substr("res://data".length())` for the relative path. Pass the folder as `--data=`.
- Clone the repo; run `godot --headless --path <game dir> --import` once per checkout or worktree (about 20 s).

## Running scenarios (proven)

```
godot --headless --path Yu-Gi-Oh-Power-of-Chaos-Remake-main/game res://tests/duel_harness/duel_harness.tscn -- \
    --data=/path/to/extracted/data --scenarios=res://tests/duel_harness/<file>.json [--only=<name text>] [--game=yugi|joey]
```

Exit code 1 means a check failed. Output lines to read: `CHECK`, `=>`, `!!`, and the `== N scenarios, M failed` summary.
Run long jobs in the background with a log file and a timeout; a single tool call can be killed at about 2 minutes.

Scenario kinds in `tests/duel_harness/duel_harness.gd` (see `tests/duel_harness/README.md` for the plain card scenarios):

| kind | engine | what it checks |
|---|---|---|
| (none) | Core or Joey | `can_activate` / `resolve_chain_link` against a real duel state |
| `core_link` | Core | the 0xf062 chain-entry receiver: target player bytes as seen by the non-turn machine; options `card`, `dragon`, `hand`, `fix_target_flip` |
| `core_resp` | Core | the 0xf072 response-link receiver, target perspective |
| `net_negate` | two Joey engines, in-process link | Dragon's Bead (2780) chain link, suppress bit on both machines |
| `net_mrs`, `dna_net` | two Joey engines, in-process link | custom-card state and a type request staying in sync across the packet exchange |

## Baseline versus patched (proven)

Use a git worktree of the same commit for the baseline and revert only the production files under test
(for example `git checkout main -- .../duel/core/duel_port_f.gd`), keep the scenario files identical in both, run the same
scenario file in each, and compare. Example on the Core target-flip fix: `core_link.json` fails on the unpatched
`duel_port_f.gd` (the receiver's Dragon's Bead and Dramatic Rescue report `can_activate=false` because `ctx.target_p` is the
sender's side) and passes with the flip.

## Limits (proven)

- RAM: a 2 GB machine gets OOM-killed (exit 137) when several Godot jobs run at once. Run one job at a time.
- Joey native engine pairs are heavy; allow up to about 100 s per `net_negate` or `dna_net` file.

## Not proven

- The harness links two engines with an in-process transport (`LoopT`) or feeds one engine a crafted packet (`StubNet`).
  It does not run the launcher scenes, the prompt UI, the relay or real network time. A passing harness run is evidence
  about the receiver logic only; say so in the report, and still ask for a real two-device check of the final build.
- Prompts: in headless mode the custom-effect code takes its no-screen branches (`DisplayServer.get_name() == "headless"`,
  `CustomDuelOps.net_test_hook`). A "no prompt online" report is reproduced through the receiver and `can_activate`, not by
  seeing a dialog.
- Not covered by a scenario yet: other cards that read `ctx.target_p` / `target_z` (for example 2799, 2932, 2965, 3108, 2542).

## Latency trace

`core/net_latency_trace.gd` (from the latency change, commit 352b269 on main when merged) is switched on with the environment
variable `YOGIU7_NET_TRACE=1` or an empty file `net_trace.flag` in the user data folder. It is wired into the real duel scene
(`scenes/duel/normal_duel.gd`), so it produces numbers only in a full client, not in the harness.

## Relay and full-client rig

- `relay-server/server.js` (node 18+, packages `ws` and `pg`) runs locally with JSON storage when `DATABASE_URL` is empty.
  Clients take the relay address from `project.godot` `[online_duel] relay_url` or `Lan.default_relay_url()`.
  A local relay is the preferred test target. Do not create accounts on external services for testing without asking.
- Proven (local relay, two headless Godot processes, real `Lan` autoload, Core engine, game `yugi`): the host gets a room
  code, the guest joins, `Lan.state` is CONNECTED with 2 players, both start `Duel.start_network(decks, first, seed, Lan)`
  (first = 1 on the host, 0 on the guest) and deal consistent mirrored hands (host 5/6, guest 6/5 cards). Lan RTT on
  localhost was 16 ms. Driver: `tests/duel_harness/net_client.gd` / `.tscn` (patch "net_client").
  Run: start `PORT=8099 node server.js` in `relay-server` (after `npm install`), then one process with `--role=host` and, 3 s
  later, one with `--role=guest` (same `--codefile`, `--data`, `--relay=ws://127.0.0.1:8099`). Run both from the same game dir.
- NOT proven: any scripted play after the deal (summon, set, activate, chain). The driver stops in Main Phase waiting for input.
  Driving actions needs the UI-to-engine input path (`submit_original_input`, the hand action handler `f53a400` and the
  menu masks) wired into the driver. The Joey native engine over the relay, the janken start, the real launcher scenes, and
  latency numbers from `YOGIU7_NET_TRACE` (these come from `scenes/duel/normal_duel.gd`) are also not proven.
- Do not use the public relay (`poc-online-relay.onrender.com`) for tests without the owner's say-so.
