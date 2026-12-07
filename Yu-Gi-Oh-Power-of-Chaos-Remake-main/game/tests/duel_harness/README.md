# Headless duel harness (dev tool)

Runs card effect code against a real duel state without a phone or UI. Lives in `tests/`, which
`export_presets.cfg` already excludes from the APK. It needs the original game data on disk; that data
is never committed.

## Run

```
godot --headless --path game res://tests/duel_harness/duel_harness.tscn -- \
    --data=/path/to/data \
    --scenarios=res://tests/duel_harness/redeyes.json \
    [--only=<text in scenario name>] [--game=yugi|joey]
```

`--data` is the folder that holds `common/bin/card_id.bin`, `card_intid.bin`, `card_prop.bin`,
`card_pack.bin` and `common/duel/yugi_image.bin` (in the bundled pack these live under `res://data/`).
Exit code is 1 if any `expect` check fails.

## Scenario JSON

`hand`, `grave`, `deck_top`, `banish`, `fusion`: `[[player0 cards], [player1 cards]]`.
`field`: `[[{"card":..,"zone":0,"c":0}], []]` (zone 0-4 monsters, 5-9 spells/traps, 10 field; `c` as in DuelScenario).
Cards are numeric internal ids or the English name of an extra card (ids 2500+). Original cards need ids.
`act`: `{"p":0,"card":..,"loc":"hand|field|st|grave|deck|banish","z":..,"kind":"activate|special_summon","ctx":{}}`.
`expect_can`: expected result of `can_activate` (or `can_special_summon`).
`expect`: queries such as `p1.lp`, `p0.field.0` (card id in zone), `p0.grave.has:81`, `p0.hand.count`.
Duels start in Main Phase 1, turn 1; override with `"phase"`.

## What it covers

- `CustomCardEffects.can_activate`, `resolve_chain_link`, `can_special_summon`, `special_summon` on the Core engine,
  with real card tables, hands, field, GY, banish, LP, once-per-turn flags.
- The state after resolution (piles, zones, LP).

## What it does not cover

- The engine's own activation flow: chain building, chain responses, timing windows, triggers firing from real
  summons or battles, UI prompts and animations.

## Prompts need a display (xvfb), not headless

Optional prompts (`ask_optional` -> `optional_text` / `optional_one_of`) are NEVER queued when
`DisplayServer.get_name() == "headless"` (custom_duel_ops.gd): the effect runs its automatic option instead. A
scenario that depends on a prompt therefore proves something else when it runs headless, and it used to pass in
silence. Run prompt scenarios as:

    xvfb-run -a <godot> --path game res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data --scenarios=...

A scenario that needs a prompt declares it (`"needs_prompt": true`, or an act carrying `answers`, `expect_text`
or `dlg_ans`) and now FAILS with its name when the display server is headless. When a scenario carries
`answers` (0 = no, 1 = yes) and/or `list_picks` (row to mark in the engine's list window, default 0), the
harness answers every prompt and list window the act left open BEFORE checking `expect`, so the player-choice
path is exercised instead of the automatic one. The list window has no UI here, so it is closed by calling
`list_gone()` after `list_close()`. `battle_damage` fires
`on_battle_damage`, prints the prompts, answers them in order from `act.answers` and checks `expect_text`; the
opt-in `"carddb": true` key installs a CardDB stub so `display_name()` resolves without the game UI.
- The activated card itself is not moved to the GY by the harness (the engine does that in a real duel).
- Joey native engine: `--game=joey` places cards with `jfield` (monster from hand, `"down":true` for face-down), `jplace`, `jgy`, `jst`/`jst_up` (S/T), and flips with the `joey_flip` act. Joey indexes players the other way round, so `expect` uses engine indices (adapter p0 = engine p1). See `flip_joey_*.json`, `pick_joey_*.json`.
- `summon_post` / `gy_post` (`[[p0],[p1]]`): cards put on the field / in the GY after the deal through the effect ops.

## Special Summon audit scenarios (ss_*.json)

`menu_sweep` (both engines) moves each id from the deck to the hand and prints the hand-menu mask (Normal 0x1, Set 0x10,
Special 0xc00); `ss_menu_sweep_*` lists the custom/base Special-Summon-only cards. Joey uses `--game=joey` (engine player
is 1 - scenario player). `core_menu` / `core_hand_action` drive the Core hand mask and card-action handler,
`zone_probe` prints protection flags, `native_destroy` runs the native destroy primitive (Core). Needs `--data` as above.

## Unified live expects (--control, --strict)

Every scenario kind goes through one `_check_expect` (state queries) and `_check_bool` (`expect_can`). A handler that
returns early without asserting gets a LATE check on the end state. Scenarios with no `expect` are listed as
UNASSERTED and are never a PASS (`--strict` makes them failures). `--control` flips every passing expect to a
deliberately false value and requires the same check to reject it; an accepted flip is a CONTROL HOLE (failure).
The run ends with `== TRAILER executed=N asserted=N unasserted=N late=N | control=on controls=N caught=N holes=N | failed=N`.
Self-test: `unify_selftest.json` (scenarios named `false_control` must fail; `good` ones must pass, also with `--control`).

## Native Spell/Trap Set and activation (act.kind = "st_native", Core engine only)

Drives the card action handler f53a400 (the UI menu entry), not can_activate/resolve_chain_link. Steps in `act.steps`:
`set` (action 4 from hand, re-entered until done), `hand_activate`, `activate` (action 3 on S/T zone z=5..9: flips
face-up, queues the chain entry, real frames resolve it), `next_turn`, `expect_fd`, `mask` (hand menu mask bits,
`mask_has`/`mask_not`), `discard`. Step keys: `frames`, `dlg_ans`, `list_ans`, `ui_ans`, `dbg`, `expect`.
`"expect_fail": true` on a scenario marks a deliberate false-expect control: it must fail, else the run fails.
Joey engine is not supported (no native S/T set entry ported). Use `--game=kaiba` for 686.
Files: st_native.json (default game), st_native_kaiba.json.

### Same-turn rule for set traps (st_native)
The guard against activating a trap on the turn it was set lives in the UI menu
mask (f5710d0 -> f570e50, zone+0x8f bit 1, armed at turn start by command 0x01),
NOT in the activation handler. Observed: mask 0x0 on the set turn, 0x8 after a
real turn start. Forcing the handler (f53a400 action 3) on the set turn is NOT
refused and flips the card face-up. That forced case is in st_characterization.json
(runner marker "characterization": true, excluded from the pass total).

### trap_six.json
Not a hang. 18 scenarios at ~5s each exit with rc=0 in ~91s ("18 scenarios, 0 failed").
Earlier stalls were run timeouts shorter than the file's runtime.

## Two-client rig: trap-over-relay scenario (`net_client.tscn --scenario=link`)

Added for hand/set-trap checks over the relay (host and guest are two processes, `--relay=...`, `--codefile=...`).

- `--mode=field --trap=<id>`: the driver sets a targeting trap (for example Ring of Destruction 939, kaiba) and targets the rival monster at zone 1.
- `--card=<id>`: the holder's set response card (Dragon's Bead 2780, Dramatic Rescue 2971). `--dragon=<id>`: the monster on the holder's field (zone 1) and in its hand. `--handmon=<id>`: an extra monster added to the holder's deck and hand (needed for "special summon from hand" effects).
- `--driver=guest|host`: who drives (default guest, which moves first). With `--driver=host` the host's trap is activated as a response in the guest's turn and the response branch picks the rival Dragon as target. This path is flaky (about half the runs stall with the trap face-up and unresolved); rerun and read `done:` before trusting a result.
- The `done:` line prints field plus hand and GY of both players, so effects that move cards can be asserted from the logs.
- Always run a control with a non-matching target (non-Dragon / non-Amazoness) and check `can_activate(...)=false`.
- Limits: no art, layout or animation timing; Joey is not driven.

Harness query added: `p0.atkpos.<zone>` (true when the monster is in attack position); used by flip_piper.json (Dragon Piper 39, kaiba).
Fixture note: card id 0 (Yugi's Blue-Eyes) is treated as "no card" by scenarios; use 2000 for Blue-Eyes White Dragon. In scenario field entries `c`: 0 face-up attack, 1 face-up defense (S/T: face-down), 11 face-down defense.

### Rig: both sims must hold both hands
`net_client.gd` now places the driver's hand and the holder's hand on both clients (local player is p0 on each side). Before, each client only knew its own hand, so the host's sim saw an empty guest hand and hand-conditioned responses (Dramatic Rescue needs a monster in hand) were never offered. Real play syncs both hands, so the old behaviour was a rig artifact.

## Player card-pick prompts offline (`prompt_pick`, `expect_prompt_options`)

A card effect that lets the player choose one card used to be untestable offline: headless has no list window, so
`ask_pile_card`/`ask_pick` fall back to the automatic pick. The harness can now answer those prompts.

- `"prompt_pick": "<text in the option label>"` installs a prompt hook and sets the duel to the network game mode with
  no second machine, so the Core engine treats player 0 as the local chooser (net role "solo"). Every list prompt is
  printed as `PROMPT options: [...]` and answered with the option whose label contains that text.
- `"expect_prompt_options": ["a", "b"]` asserts the window offers every candidate the card text names, not only the
  one the fixture picks. A missing option is a failure.
- Without the fix, the run shows no `PROMPT` line and the effect applies the automatic pick (highest ATK, or the
  lowest with `prefer_highest=false`), which is exactly what a fixture's false-expect control asserts.
- Fixtures: `pick_2715_disappear.json` (Disappear 2715), `pick_2766_soul_demolition.json` (Soul Demolition 2766).
  Both run with `--control`; the control scenario expects the highest-ATK card to be taken and must fail.
- Limits: only the Core engine. Joey has its own `custom_prompt` path (`prompt_pick` also drives it) and the real
  phone UI list window is not exercised.

## heal_pending_events (presenter self-heal vs uncollected events)

`heal_pending_events.tscn` (run like choice_run: `-- --data=/tmp/gd2 --only="2870 Pyramid Turtle: destroyed"`). Runs the Pyramid Turtle
deck summon, then drives a presenter (yugi, `net_fast = true`) idle for 8 ticks with engine memory ahead of the table. With
`uncollected_events` true (events not yet collected by the scene) zone 1 must stay empty; with it false the heal must fire
(the control). Before the fix the heal painted the summoned monster after 4 idle ticks online (ghost before the summon).

### 1. A timeout kill is void for the caller's patience, and a fixed-frame loop cannot be "waiting"

**Rule one: a run killed by the caller's timeout is void for the caller's patience, not evidence about the code.** Quote the owner of the timeout with the number: `rc=124 (caller timeout 100s)` and `rc=124 (runner gave up)` are different findings, and only the second is about the program.

**Rule two: a loop that runs a fixed frame budget cannot be "waiting" on a state.** Where a flow runs `for f in 360:` with no break, a run that never prints its post-loop marker has run out of wall clock, not out of condition, so a missing marker is not by itself a hang.

**Both earned this morning.** The patched helper passes unpinned at 1280x1024 with all five markers and the same board as the pinned baseline, so the earlier failure was the caller's 100s timeout and the cell was void, not red. One cell now says the patch works unpinned; the other ten are being re-run the same way and are not yet anything.

