# Headless duel harness (dev tool)

## 2026-12-05 cut: Joey fixtures are written in the Core convention now (MIGRATION REQUIRED)

The expect reader used to read the adapter's player while the placement keys wrote the engine's, so a Joey
fixture had to write `1 - p` by hand and remember that its expects read the other side. That is gone: the
reader now applies the same flip as the writer (`field`, `atk` and the `_state` diagnostic), so on Joey the
`p` in `jfield` / `jplace` / `jgy` is the player your `expect` reads, exactly as in every other mode.

**Every existing Joey fixture written before this cut is one player over and must be re-run.** A file whose
numbers do not move has not been re-read. Worked example: `c16j_2902atk.json` reports
`p1.field.1 == 2690 got 0` and `p1.atk.0 == 1800 got 500` with no pre-change baseline, so its Joey numbers
are **unstated**, not green and not red. A fixture that places cards with those keys prints a `NOTE:` line
naming it, so a pre-migration file is visible in its own log.

Cheapest defence against a wrong-side green, from the Ojama lane: re-run each suspect cell twice, once as
written and once with p0 and p1 swapped. A green that survives both readings is vacuous; a green that moves
is reported as moved.

## Ways a green can lie (additions)

- A declared answer or list_pick the effect never asks for is a PUMP GAP and fails under `--strict`. Declare
  only what the effect actually asks for; removing a stale declaration is not weakening a cell.
- A cell whose prompt is still open at scenario end has not proven its claim, even when its expects passed.
- A green read from the wrong player's zone is indistinguishable from a real one by name. See the swap method.
- A cell written before prompts had to be declared (the harness used to answer them itself) stalls now.
  That is fixture debt, not a card defect, and the fix is to declare the prompt.
- An act that declares an expect and registers **none** fails the cell: `!! NO EXPECTATION REGISTERED ... cannot go
  red` is followed by a failure, so an act kind that is unimplemented on an engine cannot report a green. The one
  exception is a scenario that already stopped at setup - the guard that stopped it names the cause and the cell is
  counted once, not twice.
- A joey cell that declares an `field` entry in a Spell/Trap zone (5-10) **fails at build**: the adapter does not
  translate those, and the harness prints `!! HARNESS: ... S/T field entr(ies) ... use jst/jst_up` with a guard and a
  failure. Use `jst` / `jst_up` for S/T on joey. `field` in zones 0-4 is translated and lands.
- A `CONTROL BROKEN` line can be the **correct** result. In a red-before run the `expect_fail` control passes
  because the defect makes its wrong expectation true; in the green run the control fails as designed. A
  reader who starts hunting that "broken control" is hunting the proof. (Vampire Lord 2678, card-fixes lane.)

## Joey costs and chunking

Joey cells run ~21-57s against ~8-13s for a Core cell (a Joey battle cell is the top of that range). Chunk
a Joey file to **three cells** and set the timeout above the arithmetic sum: a five-cell Joey file at ~31s
needs ~160s and dies at a 100s cap, and rc=124 on a Joey file is a scheduling fact until the sum is ruled
out, not a hang. Core batches, Joey runs per card. Measured on this tree: **23.3s per Joey cell plus ~10s of
engine start**, so a one-cell file is ~35s and a four-cell file is ~110s minimum before the sum is even
worth arguing about.
- `jgy` places a GY card by summoning it from hand and sending it to the GY, so the card must ALSO be in that
  player's hand or nothing lands in the GY.
- **A run that prints no TRAILER is VOID.** Two HERO-lane runs produced no trailer because a 50s timeout cut
  them mid-cell, and every number in them had to be re-run at 105s. A lane reading its own earlier output
  cannot tell a timeout from a harness failure, so the rule is: no `== TRAILER` line, no verdict.
- **Before reporting a card missing, check two things: the pack's row count against the shipping number, and
  the id the fixture wrote.** When a cell says `UNKNOWN CARD`, check the id first - a wrong id fails in the shape
  of a missing card, so a typo survives as somebody else's gap. Tonight 3248 was a neighbouring internal_id typed
  by hand and read as a pack gap for a whole night; Ojama Red was in the pack all along at internal_id 3253. Then
  check rows: a 798-row tree reports cards missing that a 800-row pack carries, so quote the row count next to
  the claim or the claim is about your tree, not the pack.
- **A two-sided rig exists elsewhere, and no number in this section is evidence about it.** A `net:true` cell
  here runs ONE engine process and records what the acting client put on the wire. Elsewhere the online lane runs
  two separate Godot processes against a real WebSocket relay with `--role=host` / `--role=guest`, a real LAN
  transport, separate budgets, logs and exit codes - two memory images, one duel - and compares the guest's board
  against the host's. That rig answers a different question: not "did the acting client send the right packets"
  but "did the other side end up with the right board". So an egress cell that passes is not coverage of a
  two-sided run, and `net_picks`/`net_answers` belong to this file only: in the two-process rig the process is
  the key, because each client asks its own local player and the peer answers its own prompts on its own screen.
  Use the egress mode as a census (cheap, deterministic, many cards) and the two-sided rig for the cards that
  matter and for anything where a board reader is suspected.
- **The trailer prints identity as SHA-256, the manifests keep md5.** `== PACK <path> rows=N bytes=B sha256=<16>`
  and `== HARNESS sha256=<16> lines=N` are hashed from the bytes this run opened. Godot's `HashingContext`
  offers no MD5, and an MD5 written into the instrument would be a second hash nobody could check. md5 stays
  the human-facing id in the manifests; the run's job is to prove which bytes it loaded.
- **Timings on CUT 20, measured by the build lane on its box**: a Core cell that ran in 5.5s on CUT 17 takes
  13-16s here; a joey cell is 38s on the fixed handler and 45-52s on the pre-fix one. So a per-cell timeout
  under about 105s silently voids joey cells. On my box the same joey cell is 23.3s plus ~10s of engine start,
  so read the floor from your own run - but never set it below 105s.
- The Joey engine cannot load `field` / `grave` from a scenario in the Core shape for everything; a fixture
  that declares a field card and reads an empty board now prints `!! BOARD NOT LOADED` and stops as a guard.

## This cut also contains

- **One pump per act boundary.** An act that pumped its own prompt (`battle_damage`) consumed the declared
  answer, then `_check_expect` pumped again, found nothing open, and reported the same answer as never used -
  turning greens red. Consumed counts are now cumulative per scenario. `menae.json` is the named regression
  control: on the previous cut it reported `1 of 1 declared answers were never used`; on this cut that line is
  gone and its remaining red is a genuine undeclared `list_picks`. The guard still fires: a cell declaring an
  answer nothing asks for is red (`pump_unused_mutant.json`).
- `pile_picks`: pile prompts (`ask_pile_card`) take a row the way list windows take `list_picks`, row 0 stays
  the default, and an unused declaration is a PUMP GAP. **Unproven** until its green cell and withheld-row
  mutant land - do not rely on it yet.
- `_check_game_image` no longer reads `duel.loaded_image_path` on an adapter that has none, so Joey runs stop
  printing a SCRIPT ERROR on every scenario.
- `!! BOARD NOT LOADED`: a fixture that declares a field card and reads every monster zone empty stops as a
  guard instead of letting its expects produce card verdicts. Proven for the wrong-dialect case only.

## Pack identity: quote both packs, because one of them does not contain the card you are testing

`extra_cards.json` is the custom pack; `translations/arabic-cards.json` is the base catalog. Measured on
this tree: custom pack 798 rows, md5 `e9e0c5ca83c7c234ceebe93431b282ee`; base catalog 1454 rows, md5
`2a862947403876851af93eb545e4dbf2`. A header that quotes only the custom pack cannot say whether a cell's
card exists, because a base card is not in `extra_cards.json` at all, and the two files drift between lanes
independently (the custom pack has been seen at both 729 and 798 rows). Quote the two numbers you measured
on the tree you ran.

The base catalog here stops at id 3181, so any id above that must come from the custom pack. Three are in
neither on this tree: `3247` and `3248` (Ojama Blue / Ojama Red) and `3610` (Dark Sanctuary). The engine
answers `!! UNKNOWN CARD` for them - measured on `ojama_blue_red.json`, all four cells, `3247` and `3248`
absent from the card table - so those cells measure nothing and must not be read as card failures.

## `zflags=0x0` in a `menu_after` line is the native flag word, not the custom flag dict

The `JB menu_after ... zflags=0x%x` field prints `JoeyMem.zone(p, z) + 6`, the engine's own 16-bit flag word
for the zone. Custom flags live in `CustomDuelOps.zflags`, keyed `"p:z"`, and never appear in that word. So
`zflags=0x0` next to `activate=false` does not mean no custom flag was written; the line that says what was
written is `JB zflag engine pN zM <key>=<value>`. The gate that reads the custom flag compares it with the
turn counter, which is why the same line prints `turn=0x%x`.

## `summon_hook` is blind outside Monsters1; `summon_trigger` is the general act

`summon_hook` calls `CustomEffectsMonsters1.on_summon_or_flip` directly (`duel_harness.gd:3245`) and never
reaches the dispatcher `CustomCardEffects.on_summon_or_flip` (`custom_card_effects.gd:605`), which is what
calls Monsters2 (`:628-629`) and what `custom_ojama.gd:320` routes through. `summon_trigger`
(`duel_harness.gd:3744`) is the act that goes through the dispatcher. So `summon_pump_ok.json` and
`summon_pump_withheld.json` (Vier 2536, a Monsters1 card) prove Monsters1 hooks only; a card whose hook
lives in Monsters2 or in an extra-card effect needs `summon_trigger`.

## Instrument traps: the deal, the duplicate, and the hand count

Measured on this tree, with `hand_dup_probe.json`:

- A declared hand is **padded to six**, not replaced. `hand:[[3406]]` prints
  `before: hand=[3406, 2521, 2521, 2522, 2521, 2521]`: one copy of the declared card and five filler. The act's
  card is **not** injected on top of it - the activate path requires the card to already be in the pile and
  says `!! card N is not in that pile` when it is not.
- `summon_post` and `gy_post` ids are **appended to the declared hand** (`duel_harness.gd:628-630`). A fixture
  that names the same card in `hand` AND in `summon_post` therefore carries **two real copies** into the deck:
  measured `hand=[3406, 2521, 2522, 2521, 2522]` with `field={0: "3406@1100"}`, deck 36 against 35 for the
  single-copy run. Two summonable copies is a fabrication, and it reads as a card doing something twice.
- `deck_only` **replaces** the deck, and the opening deal still draws from it. `deck_only:[[3406],[]]` ends
  with `hand=[3406]` and `deck=0`, because a one-card deck is entirely drawn. Use `deck_top` to pin a card on
  top while keeping a stocked deck; `deck_only` is for "this is the whole deck".
- `pN.hand.count` counts the padding. Use `pN.hand.has:<id>`, `pN.grave.has:<id>` or `pN.banish.count` for a
  claim about a card, and read the `handcount_warn` trailer field when a cell does assert a count.

## The Joey S/T mask reads the native zone word, not the custom flag dict

`f5975c0` (joey_port_zb.gd:20) returns bit 8 from `f57e160` (:5), which for a face-down card goes to
`f57e650` (joey_port_y.gd:525). That branch requires the zone's **native** word `+6` to have bit `0x400` set
and bit `2` clear; otherwise the mask is 0 and the zone reads `activate=false`.

A custom zone flag cannot move that mask. `can_activate_set_turn` in particular has **no reader anywhere in
GDScript** - the only writer is `custom_effects_monsters_1.gd:1400` (Reactor Slime's token) - so a fixture
that pre-writes it is asserting a gate it never touched. Measured on `joey_kc`: red with
`zflags=0x0 ... mask=0x0 activate=false`, green with `zflags=0x400 ... mask=0x8 activate=true`.

The key that arms it is `arm: true` on the `joey_st_menu` act: it runs the engine's own turn-start command
(opcode 1), which is what sets `+6` bit `0x400`. Add `arm`, not a `zflag` write.


Runs card effect code against a real duel state without a phone or UI. Lives in `tests/`, which
`export_presets.cfg` already excludes from the APK. It needs the original game data on disk; that data
is never committed.

## known_red.json and check_known_red.py

`known_red.json` lists cells that ship red on purpose, one entry each: fixture, the md5 of the file
when it was listed, a one-line reason, and the date. The md5 is the entry's expiry - if a cell's md5
no longer matches its entry, someone changed the cell and did not update the manifest, and that is
stale by definition. Anyone who edits a listed cell updates or removes its entry in the same commit.

`check_known_red.py` compares each entry against the file beside it and prints OK, STALE or MISSING
per entry, then a count. STALE and MISSING are separate lines on purpose: an edited cell and a
deleted cell need different fixes. It checks one direction only, listed -> file, so it cannot tell
you about a red cell that was never listed - that needs a run.

It exits 0 whether it finds staleness or not: it is a record, not a gate on the build. `--strict`
exits 1 for a human who wants that; nothing in the build calls it, and it is deliberately not wired
into static_checks.py.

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

## Step ops that write a chain entry: the low word is the card INDEX, not the id

`chainlink`, `chainneg` and `window` all write a chain entry the way the engine's own writer does. The entry's
low word holds the card INDEX in the duel's card list (`eng.cards.index_of(id)`), not the card id. `f551a40`
reads the effect type out of that index, so writing an id there makes every answer read as "not a Spell" and
every window/negate cell goes red for the wrong reason. The ops map id -> index themselves and also accept an
explicit `"index"` for fixtures that want the literal value. In the 2660 fixture the numbers 2501/2520/2660 are
indices for that reason.

`window` asserts the thing the scene used to be clicked for: `{"op":"window","p":<responder>,"owner":<entry
owner>,"card":<id>,"zone":<0-4>,"count":<entry n>,"expect":true|false}` writes entry `count-1` and then asks
`f552090(entry, responder)`, the function the chain state machine calls to decide whether to open the response
window at all. Green means the window offers that responder a legal answer; it says nothing about resolution.

## act kind "ids_census": a dispatch case with no IDS entry is a dead card

`{"act":{"kind":"ids_census","files":["spells","traps","monsters_1","monsters_2"]}}` reads each
`res://duel/core/custom_effects_<file>.gd` as text and compares the passcodes it dispatches on against that
file's `IDS` array. A passcode with a dispatch case but no IDS entry is never reached at all, because
`handles()` returns false and the router skips the card (3249 was lost that way). It fails loudly with the list.

Both dispatch shapes count: a `match cid:` case label AND an `if/elif cid == N:` guard. A first version that
read only `match cid:` reported seven false orphans in custom_effects_spells.gd (3155, 3156, 3160, 3161, 3162,
3170, 3171) for exactly that reason. Ids that `handles()` allows outside IDS (1532 in spells) are counted as
handled, not dead. The fixture declares `"expect_ids_dead": 0` so the cell is a real assertion; the reverse
direction (an IDS entry with no case) is printed as a note, not a red. Record the counts per file, not as one
aggregate: ids=162 cases=156 guards=23 specials=1 dead=0 orphan=0 is spells only.

## act kind "standby_tick": one pass per tick, plus the pass the SETUP already ran

A scenario's board is built by `apply_scenario`, and that already puts the engine through one Standby pass.
Measured with act `engine_standby`, which does nothing but read the board on entry: Exodia Necross (2573, +500
ATK in the Standby Phase, base 1800) reads 2300 before any act runs. One `standby_tick` then adds exactly one
more pass (2800). So a standby cell's number is `base + the setup pass + one pass per standby_tick`, and the
cell should say which of the two it is asserting. `engine_standby` is the act that measures the setup pass
alone; it takes an optional `from_phase` to start from an earlier phase.

## act kind "auto_turn": the engine's own turn, driven by the phase panel

This replaces the old "nothing runs a turn under the engine's own state machine" gap. `auto_turn` runs a real
turn: the only inputs are the phase panel (0xa114a8 with `phase_hover` = plate, read by `f461350`) and answers to
the engine's own dialogs and lists. It writes no phase register, calls no `standby_tick` and forces no state. The
engine's own state machine (`f53dbf0`, table at 0xa0faf8 indexed by 0xa16180) does the rest.

Measured (real_turn_standby.json, yugi): entry turn 0 phase 2 state 5, 2573 at 2300; plate 5 ends the turn; the
AI plays turn 1 by itself (phases 0, 1, 2, 5); on turn 2 P0 gets phase 0 (DP) then phase 1 (SP) and 2573 goes
2300 -> 2800 at frame 141. One pass, no double, with no register write. real_turn_phases.json reaches
DP, SP, M1, BP, M2 and EP.

### The contract (a cell writer needs this, not the source)

1. Keys a cell declares.
   - scenario level: `field`, `hand`, `grave`, `deck` as usual, plus `expect_baseline_atk` (the watched card's
     ATK on entry, before any act input).
   - act: `{"kind":"auto_turn","p":0,"frames":N,"dlg_ans":1,"list_ans":0,"watch_p":P,"watch_z":Z}` and,
     optionally, `stop_atk`, `stop_when_phases`, `expect_phases`, `attack`.
   - `watch_z` turns on the per-change ATK print and the `stop_atk` stop; without it the act reports phases and
     turns only.
2. What the act asserts by itself, and what the cell still has to declare.
   - It asserts `expect_baseline_atk` (scenario key) and `expect_phases` (act key: every phase listed must be
     seen). Both land in `asserted`, so do not re-declare them in `expect`.
   - It asserts nothing else. The card's outcome is the cell's `expect` block (`p0.atk.0`, `p1.lp`,
     `p0.grave.has:N`, ...). A cell with only `expect_phases` has asserted the walk, not the card.
   - It never fills in an `expect` for you, so a LATE check means the act returned before the state the `expect`
     describes: fix the stop key, not the expect.
3. New keys and the audit.
   - `expect_baseline_atk` (scenario), `expect_phases` (act), `stop_atk`, `stop_when_phases`, `attack` (act).
   - `expect_phases` must be an ACT key. At scenario level it is flagged `UNKNOWN SCENARIO KEY`, because the
     scenario-level audit whitelists exact names and prefixes only.
   - Any other `expect*` key you invent will be flagged the same way until it is added to the whitelist at
     duel_harness.gd:100 (scenario) and :372 (act).
4. The thing a cell writer gets wrong without reading the source.
   - The phase panel cannot open the Battle Phase while the turn counter `0xa133f0` is 0, because `f571d30`
     (duel_port_m.gd:191) returns 0 there. A scenario's setup leaves the duel on turn 0, so a cell that wants a
     Battle Phase must let `auto_turn` end turn 0 first (it does that automatically) and then look for phase 3 on
     the NEXT turn. A cell that clicks plate 3 on turn 0 sees nothing happen and will blame the card.
   - Phase numbers are the engine's: 0 DP, 1 SP, 2 M1, 3 BP, 4 M2, 5 EP.
   - `stop_atk` stops the run at the moment the number is reached, so the `expect` must describe that moment, not
     a later turn. A cell that also runs three more turns asserts a number it never produced.

### The attack step (measured, works)

`"attack":{"z":0,"target_p":1,"target_z":0}` is the whole input: hover the attacker's zone and hold click+confirm
(0x201), then click the defender. Three things have to be true in that order, and each one was a failure before it
was measured:

1. **The attacker click must be HELD for at least three frames.** Frame 1 the hover arms `0xa1340a` (0x4 for your
   own monster) and bit 0 of `0xa13408`. Frame 2 `f53a1a0` step 0 (duel_port_f.gd:810) picks the first action in
   the 0x59df1c order into bits 2-5 of `0xa13408` and bumps `0xa1340c` to 1 - measured 0x40009, action code
   `(0xa13408 >> 2) & 0xf` = 2, ATTACK. Frame 3 step 1 sets bit 1 only if `f579890() != 0`, and `f579890`
   (duel_port_n.gd:275) is `0xa114a8 & 0x201` - **the click bit itself**. Bit 1 is what makes `f571530` call
   `f53a400`. Release after one frame and `0xa13408` stays 0x40009 with bit 1 clear forever: the action is picked
   and never executed. That is exactly what a single press frame produces.
2. **The battle object must reach state 3.** `0xa133f4` walks 1 -> 2 -> 3 after the commit. State 3 of `f572340`
   (duel_port_m.gd:1595) is the target selection: it calls `f57a060(0xf0 << (((~0xa133f2) & 1) << 4))`, i.e.
   0xf00000 for the opponent's monster zones, and confirms with `f579890() != 0`.
3. **The defender click must carry 0x200 on a frame where `0xa133f4` is ALREADY 3.** Measured: state 3 on the
   first defender frame, `ui_target_selection_mask` = 0xf00000, `0xa114a8` = 0x201, and the next frame
   `0xa133f4` = 4. The hover and the press cannot be in different frames.

What the target is NOT: it is not a `f5713b0` hover. `f5713b0` only asks `f5712b0` for the ACTION mask of the
hovered object, and `f5710d0` (duel_port_m.gd:1200) returns 0 for an object the human does not own unless bits
10-11 of `0xa114b4` are 2 - a mode `f53db10` (duel.gd:263) can write but whose only caller (duel.gd:240) passes
`MODE_HOT_SEAT` or 0. So an opponent's monster never gets a non-zero action mask in a normal duel, the arm falls
back to 0x8, and that 0x8 means "eligible but no action offered", not "not a target".

Zone byte `+6` of a defender, measured with the `zone_bytes` act (probe_z6, asserted=3 failed=0): c=0 -> 0x2,
c=1 -> 0x3, c=2 -> 0x2. Bit 1 is set in all three placements, so `f5713b0`'s `(zone + 6 & 2) != 0` was never the
blocker, and no placement makes a target legal or illegal.

Measured end to end on b92 (yugi, cell_attack_dmg.json): P0 2620 (4500 ATK) attacks P1 2000 (Blue-Eyes, ATTACK
position). The defender is destroyed - P1 graveyard `[2000]`, `0xa114d0` = 0x38 with bit 3 (destroyed) set - and
**P1 LP stays 8000**. With the same defender in DEF position (cell_attack_damage.json) the result is the same:
destroyed, no damage. Neither cell moves LP.

**The DEF cell's expect is wrong, and the damage cell's number was wrong too.** `cell_attack_damage.json` expects
`p1.lp == 6000` for "4500 - 2500 DEF"; attacking a DEFENSE-position monster with higher ATK destroys it and deals
NO damage, so 8000 is the correct result for that board. `cell_attack_dmg.json` is the rules-correct sibling: the
same defender in ATTACK position (3000 ATK), where the rules say 4500-3000 = 1500 to P1, so `p1.lp == 6500`. It
measures 8000. The destruction happens; the damage does not.

That missing damage is NOT an engine defect, and it is the clearest case of the rule below in this file. In the
`ai_battle` rig's own natural pick (`cell_dmg_ai.json`, same board: P0 2620 vs P1 2000 in ATTACK position) the
damage lands: P1 lp 8000 -> 6500, P1 graveyard `[2000]`, trailer executed=1 asserted=2 failed=0. So
`f574420`/`f574d20` ARE reached, and a static search that finds no caller finds nothing about reachability. What
`auto_turn`'s attack step lacks is a stage: after the target click the battle byte `0xa133f4` goes 3 -> 4 -> 1 and
sits at 1 with `0xa114c0` = 0x32, defender destroyed and no damage. The difference between the two paths is the
frame driver, not the engine: `ai_battle` forces the handler state (`0xa16180` = 5), clears `0xa13402` bit 0, sets
`0xa133fc` = 0x15 and runs `run_until_idle(200)` before every frame; `auto_turn` only calls `duel.frame()`.
Adding `run_until_idle(200)` alone was not enough (measured, still 8000), so the missing piece is in that setup,
and it is the next thing to find. **Until it is found, a battle clause that depends on damage is measured through
the `ai_battle` rig, not through `auto_turn`.**

## Three corrections, and the rule they share

Three readings in one afternoon were wrong in the same way, and the next person should read this before trusting
any register in this harness:

- an "arm" I called the defender's was the attacker's (`0xa13408` bit 1 is set by the frame the click lands, and
  the attacker's own zone was still under the cursor);
- a "target test" I called `f5713b0` was the engine refusing an action mask, not testing a target (`f5710d0`
  returns 0 for an opponent-owned object and the arm falls back to 0x8);
- an "action code" I read was in a field nothing had written yet (`(0xa13408 >> 2) & 0xf` before step 0 ran).

**Before reading an arm, a mask or a phase, establish whose state it is.**

## Writing the phase byte does not enter a phase

`0xa133f2` bits 1-3 are the phase the engine REPORTS. Writing 4 or 5 into them does not run the engine's
phase-entry step, so a fixture that sets the byte and then expects an End-Phase trigger to fire looks like a
phase test and silently measures nothing. The engine enters a phase through a step, and the op for it is
`{"op": "end_phase", "p": 0}` driven from act kind `st_native` with steps, the way `reborn_ra.json` does it.
Measured on the HERO census lane, not here: 3153 Lady Heat burns 8000 -> 7600 with two HEROs face up and
7800 with one, through that op. The `dev_scenario_start` flag in normal_duel.gd (scenario keys
`start_phase`/`start_turn`) sets a STARTING state and is the same trap: it puts the panel and the engine in
the Battle Phase on turn 2 for a rendered run, and it does not exercise phase entry.

## act kind "ids_census": what the counts mean and where the method stops

The counts are a CODE READ of the four `custom_effects_<file>.gd` files plus the three shared modules
(`custom_duel_ops.gd`, `extra_card_effects.gd`, `custom_card_effects.gd`), not a run. They do not depend on the
character mode, so one mode (yugi) is enough for the census and Kaiba/Joey would re-read the same files. That is
the reason the census is not run in three modes.

The orphan list is "IDS entry with no dispatch case in that file's router". It is NOT "the card does nothing":
- the same card is often implemented in a shared module (id lists and helpers), which the router read does not
  see;
- an id inside a long `elif` chain or a `const` table is easy for a static search to miss. Two searches here did
  miss them: one matched function boundaries with `^func` while every function in those files is `static func`,
  and one excluded the owning file. A static search is not a reachability test; only a cell is.
- kb3039.json is a broken fixture (asserted=0, unasserted=3, failed=4, guards=4, unknown keys). Do not cite it
  either way. p19_3039_defpos.json is the working Kelbek cell and it is green.

## "Online" cells are EGRESS cells: one process, no peer

What a cell with `"net": true` measures is **what the acting client would send**. The harness installs a
recording transport inside one engine (`_net_arm`, duel_harness.gd:5257: a sink whose `send(pk)` appends to
`.sent`, `game_mode = DuelBase.GAME_NETWORK`, and `net_test_hook` installed). There is no second process, no
port and no role argument. It can prove that a card emits the packets it should, and that it does not emit
them when it should not. It **cannot** prove a peer applied them, and it cannot catch a reader gap on the
other side.

There is no two-sided rig documented or in use. Any number reported as "online" is egress-only unless the
lane says otherwise.

The command line is the same as an offline run, because the switch lives in the cell:

```
xvfb-run -a $GODOT --path . res://tests/duel_harness/duel_harness.tscn -- \
    --data=<datadir> --scenarios=res://tests/duel_harness/<cell>.json --game=yugi --strict
```

with `"net": true` and `"net_picks"` inside the act.

**Two queues, not interchangeable.** `act["net_picks"]` answers the **engine's own** prompts and is consumed
in order; each entry is `{"yes": bool, "val": int}` with optional `"kind"` and `"has"` targeting.
`act["net_answers"]` answers a **peer's** request through the sink's `take_custom`, and is never consumed for
an activate cell. Put your picks in the wrong one and the engine's prompt is answered with the default row 0
while your array sits unused - a green that measured nothing.

**Reading the log.** `NET DRIVE on: game_mode=3 answers=N picks=M` says whether the queue registered at all,
and one `NET HOOK #n kind=... text=... -> yes=... val=...` line per prompt shows the text offered and the
answer given. A wrong queue reads as `picks=0` plus a hook answering `val=0`, and a declared-but-unused queue
raises PUMP GAP under `--strict`.

**Worked example of the limit.** 3309 Righteous Justice sent **zero** packets across netop1..netop80 while
destroying the opponent's set S/T locally - a real egress hole, caught. The same mode would **not** catch
3237's `name_as` or 3276's `trap_hand_turn`, where the packets are fine and the peer may never read them.
Those need a two-sided rig and are unmeasured.

## Network-mode driving: one machine with a recording transport, and the two-machine rigs

Two ways to run a duel in network mode, and they answer different questions.

**One machine, recording transport (`"net": true`).** Inside `act.kind = "ai_battle"` (and the two verbs below) it
sets `duel.game_mode = GAME_NETWORK`, installs a sink as `duel.net` that only collects what the engine sends, and
arms the engine's own prompt hook (`CustomDuelOps.net_test_hook`). It answers no question about the peer; it shows
what this machine computes and what it would put on the wire.
- `act.net_answers`: answers to the peer's own requests, one array per request (`[yes, val]`); default `[1, 0]`.
- `act.net_picks`: scripted answers to the engine's prompts, consumed in order. Each entry is
  `{"yes": bool, "val": int}`, optionally narrowed by `"kind": "opt"|"pile"` or by `"has": "<substring>"` (entries
  whose `has` is not in the prompt text are skipped). `val` is the row index a list prompt reads as the choice.
  When the script runs out the answer is `{"yes": net_val >= 0, "val": net_val}` (default yes/0).
- Prints: `NET DRIVE on`, one `NET HOOK #n kind= text= options= -> yes= val=` per prompt (the candidate rows are in
  `options`, so a scenario can be written from the log), `NET WAITING requests=...` once if the drive stops moving
  while the peer still owes an answer, and `NET sent=N requests=M ops={op:count}` at teardown.
- Queries: `p0.netreq` = peer requests sent, `p0.netop<NN>` = packets with opcode NN.
- `act.kind = "net_attack"`: attack declaration through the real path,
  `CustomCardEffects.on_attack_declare(eng, p, z, 1-p, dz)` with network mode and the sink installed, then frames.
  Fields: `p`, `z`, `dz` (-1 = direct), `frames`, `net_picks`.
- `act.kind = "net_pump"`: frames with the hook armed, answering every prompt (a summon or target pick resolves on
  the owner machine and leaves as a packet). Same fields as above plus `dlg`/`dlg_ans`/`list_ans`.
- There is no `net_battle` verb. A battle driven by writing the battle registers by hand and issuing the engine's
  0x33 command did not resolve (LP unchanged, nothing sent); use the two-machine rig below, where a battle resolves
  and the peer's engine shows the same result.

**Two machines (`kind = "core_net" | "ct_net" | "joey_net"`).** Merged from the harness-r3-net lineage. Two engines
in one process, joined by a relay transport, each set up as its own side (A's P0 is B's P1). This is the only shape
that shows the PEER sees an effect.
- `core_net`: two Core engines over a `LoopT` pair. `ct_net`: two Joey presentation adapters. `joey_net`: Joey
  against the native transport.
- Keys: `card`, `hand`, `field`, `grave`, `deck_extra`, `boot`, `phase`, `phase2`, `frames`, `every`, `clicks`,
  `click_mask`, `targets`, `atk_tgt`, `bp`, `ends`, `picks`, `hook`, `synth`, `gy_post`, `src_zone`, `turn_no`,
  `dump_packets`, `dump_cmds`, `url`, `pool`, `owner`, `settle`, `transport`, `two_step`.
- They are own-check rigs like `net_mrs`: they print their own PASS/FAIL and are listed under `NATIVE-NET`, not
  counted in the shared asserted total. Their fixtures therefore also report "NOTHING ASSERTED" in the trailer,
  which is the rig convention, not a red.
- Fixtures in this directory: `ce_1027.json` (end-phase resolution, mirrored on both engines), `cbat_hunter.json`
  (a battle: attacker survives, defender to the GY, P1 8000 -> 7000, and B shows the same from its own side),
  `cn4.json` (chain).
- `url` is the relay address and is never written here as a literal; the scenario supplies it.

**The prompt hook must be cleared before any quit.** `CustomDuelOps.net_test_hook` is a static Callable into this
harness. If it outlives the run, the process aborts at exit (`corrupted size vs. prev_size in fastbins`, rc=134) or
hangs after a clean trailer (rc=124). Both quit paths in `duel_harness.gd` clear it, and so does the start of every
scenario. A run that exits 134 or 124 is a void run, not a pass.

### The mode trap: a --game flag in front of a hardcoded "yugi"

core_net used to create its two engines with `Duel.create(data, "yugi")` while the harness was launched with
`--game=kaiba`. The run printed green, and the report said "kaiba". It was a yugi measurement wearing a kaiba
label. Three modes of green were one mode.

The rig now takes the mode from `--game` (the scenario's `game` key only as a fallback), prints
`CORE_NET requested=<x> got_A=<a> got_B=<b>` from the engines' own `rules_game` on EVERY run, and turns the cell
red on a mismatch. `engine_game` is the mutation control for that guard (it builds the engines in another game
than the one requested); `net_mode_guard_ctl.json` with `--game=kaiba` proves the red:
`CORE_NET requested=kaiba got_A=yugi got_B=yugi` and `!! CORE_NET MODE MISMATCH`, rc=1, failed=1.

Before this, every core_net cell in this directory had only ever run in Yugi. Any report of a core_net cell names
the mode it actually ran in, and names the modes that were not run.

## Ways a green can lie: run this checklist before trusting a cell

Five defects have produced green cells in this tree that measured something other than what they claimed. Each
one is now guarded, and each guard has a control that has been seen firing. A cell writer should be able to answer
all five for their own cell.

1. **The mode trap.** A `--game` flag in front of a hardcoded engine. Three modes of green that were one mode. See
   "The mode trap" above; the guard prints `CORE_NET requested=/got_A=/got_B=` on every run.
2. **An act that declares an expect and registers none.** `attack_declare` and `can_attack_target` are the two that
   did this, and they are among the most-used acts in the corpus. `_run` now fails the cell with
   `!! NO EXPECTATION REGISTERED: act kind '<kind>' ...` when a scenario declares an expect and the assertion
   counter did not move during the act. Control: `noexpect_guard_ctl.json`.
3. **An act name with no handler.** The name falls through to the generic activate path, that path asserts, and the
   cell reads green for a drive it never ran. `_check_act_kind_known` derives the handled names from this file's own
   `act_kind == "..."` comparisons at runtime (89 of them today) and fails the cell with
   `!! UNKNOWN ACT KIND '<name>'`. Control: `unknown_act_ctl.json`, which names `flip_then_turn` - a real act in
   another lane's copy, absent here - and goes red. Nothing to maintain: add a handler and the name is known.
4. **A print-only or shortcut act.** `field_stats` prints `STATS atk/def/attr` and then calls `_check_expect`, so it
   can go red - but it reaches the state through `CustomDuelOps.resolve_chain_link` called directly, with no chain,
   no prompt and no dispatch. It is a shortcut act: it can tell you what a card's body computes and cannot tell you
   that the card works. `probe_pile` and `direct_flip_body` are in the same family by design (they exist to split a
   broken helper from a broken caller). A green from any of these three is never evidence of a working card.
5. **Fixture debt: a stall is neither a pass nor a defect.** Since prompts must now be declared, a cell written
   when the harness auto-answered stalls: `!! EFFECT STALLED - a prompt opened during resolution and nothing
   answered it ... declare act.drive + act.dlg_ans`, or it opens a custom prompt that is answered 0 by default and
   prints a `PUMP GAP ... with no declared answer`. A stalled cell is VOID: it is not green (nothing was proven) and
   it is not a card defect (the card was never given an answer). The corpus count keeps stalled cells in their own
   bucket for that reason, separate from failed.

## Ending a duel: through the real UI, not the battle table

The honest way to end a duel is the way a player does: press the visible button, click the monster, click the
target, attack, end the turn, repeat until the result screen exists. That needs a conditional step - a "while this
holds, run this body" wrapper over the existing re-queue (`waitfor`) mechanism - and the level-UI lane is defining
it. When it lands here it becomes the preferred path for any cell whose claim is "the duel ends".

Until then, `joey_battle` drives the native battle sub-phase table (`0xa57840` descriptor, confirm slot
`0xa558b4`, `f5a4090` per step) and **never produces a result screen**: no `_result`, no `apply_result`, no panel
anywhere in its body. It can prove a battle resolves at engine level. It cannot prove a duel ends.

## Joey cells: the standard recipe

On the Joey engine `duel` is the presentation adapter and `duel.engine` is the rules engine. The adapter's player
`p` is the engine's player `1 - p`, and the harness does that flip itself in every Joey setup key - **a fixture
never maps a player index by hand**, which is the mistake that produces a board placed on the wrong side.

- `jplace`: `[{p, card, zone}]` - special-summon `card` into `zone` (adapter `p`).
- `jfield`: `[{p, card, down}]` - take `card` from the hand (or the fusion pile) and special-summon it face-up in
  attack position; `down: true` starts it face-down, for flip cells.
- `jst`: `[{p, card}]` - set a Spell/Trap from the hand.
- `jgy`: `[{p, card}]` - summon then send to the GY.
- Monsters only. A Core-shaped `field` entry in a S/T zone (5-9) is NOT translated and prints a named guard rather
  than being dropped.
- Prompts: `act.drive 120` plus `dlg_ans 1`, with engine indices in the act.

Worked example, measured: `cell_dmg_ai.json` run with `--game=joey`. Before the translation the field was dropped,
the act ABORTED and P1 kept `lp=8000`. After it, the log shows `FIELD->JOEY: 2 monster(s) placed by zone`,
`jplace 2620 -> zone 0`, `jplace 2000 -> zone 0`, and the engine holds P1 2620@4500 / P0 2000@3000. The cell is
still red on the battle itself (`ai_battle` does not survive the Joey engine), which is why a Joey battle cell is
written with `joey_battle` or with the UI cycle, not with `ai_battle`.

**Turn advance on Joey: canonical has none.** There is no `end_turn`, `end_phase` or `next_turn` anywhere under
`duel/joey/`, and no act here advances a Joey turn. `JoeyMem.TURN` is a byte a cell can write - bit 0 is the turn
player (engine index), bits 1-3 the phase - and writing it does not enter a phase, the same trap documented under
"Writing the phase byte does not enter a phase". So a cell that needs a Joey turn ends it the way a player does,
through the adapter's own End Turn button, which is the UI cycle above. Two lanes are blocked on this; it is not a
missing key, it is a missing step, and the step is the same one that ends a duel.

## The quit-path hook clear is part of the contract

`CustomDuelOps.net_test_hook` must be cleared before any quit. Both quit sites do it
(`duel_harness.gd`: `net_test_hook = Callable()` before `quit(2)` and before `quit(1 if failures > 0 else 0)`), and
so does the start of every scenario. Without it the process aborts at exit (rc=134) or hangs after a clean trailer
(rc=124) - and a hang eats a whole run and looks like nothing happened, which is worse than a red.

## The pump key: `answers` and `list_picks`, not `dlg_ans`

Two different prompt paths, two different keys, and mixing them costs a run.

- `dlg_ans` answers the game's OWN dialog (`duel.dialog_open`): the confirm/optional boxes with a msg id.
- A **custom prompt** - "Draw 1 card?", "Choose the card to discard", the optional-text and pile prompts raised
  inside an effect - never touches `dialog_open`. It is consumed by `_pump_live`, which reads **`answers`** (a list
  of yes/no answers) and **`list_picks`** (a list of row indices), taken from the act first and the scenario second
  (`act.answers` / `act.list_picks`, else `sc.answers` / `sc.list_picks`).
- Declaring either one sets `duel.auto_answer = -1`, so the prompt really opens instead of being auto-answered 0.
  That is deliberate: a prompt that never opens cannot be measured.
- A cell that declares `answers`/`list_picks` and does not consume them ends on
  `== PUMP GAP (declared choice not exercised, NOT a PASS under --strict)`.

So `act.drive 240` + `act.dlg_ans 1` will not move a custom prompt's counter; `act.answers` is the key that does.

## allow_open_prompt: a prompt that is the thing under test

`allow_open_prompt: true` at scenario level says "expect these, and a prompt may still be open at the end". Without
it, a prompt left open at scenario end is `!! PROMPT LEFT OPEN at scenario end` - which is the right default,
because anything after the prompt never ran. It exists in canonical and the key is in `KNOWN_KEYS`; use it when the
open prompt IS the observation (a Kaiba cell whose prompt opens at the very end of the handler, after its expects
have already passed, is exactly that case). It does not excuse an unanswered prompt inside a resolution: that is
`EFFECT STALLED` and stays a guard.

## A default that changes what the act MEANS must be explicit

`joey_hand_action` defaults `set` to 1, so a cell written as "Normal Summon" was silently performing a Set. A Set
goes through the relocate path and correctly reports "special", so the cell read as a port misclassification and a
lane wrote two port patches that did nothing. With `"set": 0` the summon arrives as "normal" and the port was never
the problem.

The rule: an act key whose default changes the meaning of the act (rather than its cosmetics) must either be
required or printed in the trailer. The semantics-changing defaults in this file today, to check in any cell that
touches them:

- `set` (joey_hand_action) default **1** - a summon is a Set.
- `position` default **1** - face-up attack; a cell that meant defense gets attack.
- `dlg_ans` default **1** (12 sites) - the game's own dialog is answered YES unless the cell says otherwise.
- `jdlg` default **1** (9 sites) - the same on the Joey dialogs.
- `phase` default **2** (11 sites) - Battle Phase unless the cell names another.
- `temp` and `opp_effect` default **true** - effect flags that change what runs.
- `n`, `turns`, `times`, `repeat`, `drawer`, `tp`, `trap_engine_p` default to a count - they decide how many passes
  happened, and "the effect ran once" is a claim a cell usually means to make.

If a cell's claim depends on any of these, write the value out. A cell that is a lie about itself is worse than a
red, because nothing downstream can catch it.

## Packed arrays: the file will not parse, and every lane dies

`PackedInt32Array` has no `push_front`/`pop_front`. One of them in this file is a parse error, the script does not
load, and every run reports rc=124 having executed nothing - a void that looks like a hang. Use `insert(0, x)`.
Before handing this file to anyone, grep it (`grep -nE '\.(push_front|pop_front)\(' duel_harness.gd` must be
empty) and run one cell that should be green and one that should be red on the engine. A harness whose first
execution happens in a lane's run is how a whole lane's window gets spent.

## The pump op: answering a prompt between steps

`{"op": "pump", "answers": [...], "list_picks": [...]}` inside a steps list answers whatever prompt is open at that
point. Without it, a lane driving its own settle loop sits between act boundaries, where nothing pumps: a prompt the
engine opens mid-loop stays open, the cell ends on `PROMPT LEFT OPEN`, and the answers it declared are never
consumed. Declare the pump keys **inside the act** (or the step), not only on the scenario - the act-level
declaration is the one that reaches the pump in practice.

## Traps that make a cell lie

Every one of these was paid for on 5 Dec, most of them more than once. They are one lesson wearing different
clothes: **derive the expectation from the fixture, or do not assert it.** A cell that cannot say why its number is
the number it should be is not measuring the card.

**1. Derive the expectation from the fixture.** A mask, a zone, a player, a count - if the fixture already says what
it should be, the expectation is a restatement of the fixture, not an independent claim. When the two disagree the
cell is wrong, not the product. Measured: a King's zone-lock mask was asserted as 5 while the same cell's
`prompt_picks` said zones 2 and 4 (which OR to 10) - a false red on a correct card, fixed by changing the picks.

**2. The double flip.** `jfield`/`jplace`/`jgy` place at the SCENARIO player and the engine stores the other side;
an `act` block carries its own `p` and is flipped again on the way in. A cell that places at scenario p=0 and acts
at scenario p=1 runs its effect on the opponent's empty zone and can still write a plausible flag - a false green
that looks exactly like a card working. It cost the Ojama lane an evening and produced two retracted greens. Both p
values are known at build time, so a disagreement should fail the cell by name, with an explicit exemption for the
legitimate case.

**3. A question asked inside a closing callback has no window.** On Core, a zone ask raised inside an `Activate`
handler while a native dialog is closing gets `ask_pick == false`, and the fallback then takes `cands[0]` - the
silent first-card pick - with a person sitting in front of the screen. A card that wraps `optional_effect` around
`choose_zone_then` therefore turns a choice back into a scan, and a cell that only checks "the right card died"
calls it green. On Joey the same shape appears as a question raised inside an act that drives the callback
directly: the answer is taken and never resolved because nothing pumps. If the act does not pump, the question does
not exist.

**4. A mask that is not derived from the picks.** See 1, restated because it reads most like a product defect and is
least likely to be one.

**5. An unimplemented act kind turns a cell into a setup assertion.** The cell runs no act, then checks its expects
against the board the fixture built - and reports ok. An unknown-kind rule catches exotic kinds; the common case is
the generic `activate` path, which is why the rule that works is "did the act reach its own check during the act"
(`ACT DID NOT ASSERT`), not "is the kind in a list". Worked example: the Dark Sanctuary column read 16/16 green
with `late=12` and `guards=26`; with its three act kinds implemented it reads 9 pass / 7 named reds on one tree and
16/0 on a tree that also carries the series' engine half. The 16/16 was never real.

**6. An egress zero measures nothing unless the board moved.** A `net:true` cell that reports zero packets while the
board is unchanged has proved nothing about the card - it may not have activated at all. Three conditions make an
egress number real: the act's own print shows the board before and after and they differ, the count is printed per
opcode rather than as a total, and the act kind is implemented on that engine.

**7. An exempted prompt window reads identical to no window.** `open_prompt_exempt` and `allow_open_prompt` stop a
leftover prompt counting against the cell; they do not make it a window that fired. A cell that needs the window
must assert something only the window can produce.

**8. A seeded board must arm what a real placement writes.** `pretm` calls `activate_trap_as_monster`, which does
NOT set the `sanct` mark - only `sanct_summon_from_pile` does. A fixture that seeds the board without arming the
mark makes every protection reader false by construction and every protection cell red, with no defect present.
Cost: two runs of a card that was working the whole time.

**9. A cell whose act line does not support its claim rests on its control.** If the act's own print does not change
the board the cell asserts on, the cell's verdict is the control's verdict. Those cells should print
`CONTROL-DEPENDENT` rather than read as passes.

**10. rc=124 and rc=137 are never reds.** They are the budget running out, not the card failing. No `== TRAILER`
line means the run is VOID: nothing in it may be quoted, and nothing in it may be called a pass or a failure. Budget
at least 105s per run on this engine - CUT 20 costs 13-16s for a Core cell and 38-52s for a joey cell, before the
engine's own ~10s start.

**12a. The runner has to do it, not just the reader.** The run helper must run `--headless --import --path <tree>/game`
once per tree before the first cell; a helper that skips it turns a missing import into an rc=124 that reads as a
hang. Mine did skip it, invisibly, because the tree it ran in had been imported in an earlier session - so the hole
survived every run I made and would have been inherited by anyone who copied the helper. The helper now does it,
guarded on `.godot` not existing, so it costs nothing after the first run.

**12. A fresh worktree needs one import pass before any run, and its failure does not look like a missing
import.** Without `godot --headless --import --path <tree>/game` first, every cell dies with
`Invalid access to property or key '_screen_host' on a base object of type 'Nil'` repeated to the end of the log and
the run exits rc=124 - which reads as a hang or a budget kill. With the import pass the same cell runs in about
20s. So: rc=124 with a wall of `_screen_host on Nil` is a missing import pass, not a budget kill and not a red. It
bit the harness users the same night it bit the rig.

**11. The board is empty before about frame 860, and the two loader lines are cosmetic.** A cell that reads the
board earlier measures a load, not a duel. The loader prints two lines on every run and they mean nothing.
